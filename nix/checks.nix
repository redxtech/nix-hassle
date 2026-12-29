{ self, inputs, ... }:

{
  perSystem =
    {
      pkgs,
      lib,
      system,
      hassle,
      ...
    }:
    let
      hassleLib = import ./lib.nix { inherit lib; };

      isCompatible =
        drv:
        let
          minVer = drv.minHomeAssistantVersion or null;
        in
        (minVer == null || lib.versionAtLeast hassle.home-assistant.version minVer) && hassleLib.isFree drv;

      compatiblePython = lib.filterAttrs (_: isCompatible) hassle.pythonPackages;
      compatibleIntegrations = lib.filterAttrs (_: isCompatible) hassle.integrations;
      compatibleLovelace = lib.filterAttrs (_: isCompatible) hassle.lovelace;
      compatibleThemes = lib.filterAttrs (_: isCompatible) hassle.themes;
      compatibleBlueprints = lib.mapAttrs (_: lib.filterAttrs (_: isCompatible)) hassle.blueprints;

      hassfestTargets = builtins.attrValues (
        lib.filterAttrs (_: drv: !(drv.skipHassfest or false)) compatibleIntegrations
      );

      # hassfest was packaged as a standalone module starting in late 2026
      hassPythonPackages = hassle.home-assistant.python3Packages or hassle.home-assistant.python.pkgs;
      hassfestPython = hassPythonPackages.python.withPackages (
        ps: [ ps.pyyaml ] ++ lib.optionals (ps ? hassfest) [ ps.hassfest ]
      );

      hassfestScript = pkgs.writeText "run-hassfest.py" ''
        import json
        import pathlib
        import sys
        import yaml

        try:
            from hassfest import json as hassfest_json
            from hassfest import runner
            from hassfest.model import Config, IntegrationType
            HAS_HASSFEST = True
            VALID_INTEGRATION_TYPES = {t.value for t in IntegrationType}
        except ImportError:
            HAS_HASSFEST = False
            VALID_INTEGRATION_TYPES = {
                "device",
                "entity",
                "hardware",
                "helper",
                "hub",
                "service",
                "system",
                "virtual",
            }
        VALID_IOT_CLASSES = {
            "assumed_state",
            "calculated",
            "cloud_polling",
            "cloud_push",
            "local_polling",
            "local_push",
        }

        component_roots = [pathlib.Path(arg) for arg in sys.argv[1:]]
        integration_dirs: list[pathlib.Path] = []
        errors: list[str] = []

        for root in component_roots:
            cc_dir = root / "custom_components"
            if not cc_dir.is_dir():
                errors.append(f"{root}: missing custom_components directory")
                continue

            found = [p for p in sorted(cc_dir.iterdir()) if p.is_dir()]
            if not found:
                errors.append(f"{root}: custom_components contains no integration directories")
                continue

            for integration_dir in found:
                integration_dirs.append(integration_dir)
                manifest_path = integration_dir / "manifest.json"
                if not manifest_path.is_file():
                    errors.append(f"{integration_dir.name}: missing manifest.json")
                    continue

                try:
                    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
                except json.JSONDecodeError as exc:
                    errors.append(f"{integration_dir.name}: invalid manifest.json: {exc}")
                    continue

                if not isinstance(manifest, dict):
                    errors.append(f"{integration_dir.name}: manifest.json must be a JSON object")
                    continue

                if manifest.get("domain") != integration_dir.name:
                    errors.append(
                        f"{integration_dir.name}: manifest domain {manifest.get('domain')!r} "
                        f"does not match directory name"
                    )

                if not isinstance(manifest.get("name"), str) or not manifest["name"].strip():
                    errors.append(f"{integration_dir.name}: manifest name must be a non-empty string")

                if not isinstance(manifest.get("version"), str) or not manifest["version"].strip():
                    errors.append(f"{integration_dir.name}: custom integration manifest requires version")

                if "codeowners" in manifest:
                    codeowners = manifest["codeowners"]
                    if not isinstance(codeowners, list) or not all(
                        isinstance(owner, str) and owner.startswith("@") for owner in codeowners
                    ):
                        errors.append(
                            f"{integration_dir.name}: codeowners must be a list of @handles"
                        )

                for list_key in ("requirements", "dependencies", "after_dependencies"):
                    if list_key in manifest:
                        val = manifest[list_key]
                        if not isinstance(val, list) or not all(isinstance(x, str) for x in val):
                            errors.append(f"{integration_dir.name}: {list_key} must be a list of strings")

                if "iot_class" in manifest and manifest["iot_class"] not in VALID_IOT_CLASSES:
                    errors.append(
                        f"{integration_dir.name}: invalid iot_class {manifest['iot_class']!r}"
                    )

                if (
                    "integration_type" in manifest
                    and manifest["integration_type"] not in VALID_INTEGRATION_TYPES
                ):
                    errors.append(
                        f"{integration_dir.name}: invalid integration_type "
                        f"{manifest['integration_type']!r}"
                    )

            for json_file in sorted(root.rglob("*.json")):
                try:
                    json.loads(json_file.read_text(encoding="utf-8"))
                except json.JSONDecodeError as exc:
                    errors.append(f"{json_file.relative_to(root)}: invalid JSON: {exc}")

            for yaml_file in sorted(root.rglob("*.yaml")):
                try:
                    yaml.safe_load(yaml_file.read_text(encoding="utf-8"))
                except yaml.YAMLError as exc:
                    errors.append(f"{yaml_file.relative_to(root)}: invalid YAML: {exc}")

        if HAS_HASSFEST and integration_dirs:
            config = Config(
                specific_integrations=integration_dirs,
                root=pathlib.Path("/"),
                action="validate",
                requirements=False,
                plugins={"json"},
            )
            rc = runner.run(config, [hassfest_json])
            if rc != 0:
                errors.append(f"hassfest runner exited with status {rc}")

        if errors:
            for err in errors:
                print(f"ERROR: {err}", file=sys.stderr)
            sys.exit(1)

        print(f"Validated {len(integration_dirs)} custom integration(s) cleanly.")
      '';

      hassfestCheck =
        pkgs.runCommand "hassfest"
          {
            nativeBuildInputs = [ hassfestPython ];
          }
          ''
            python3 ${hassfestScript} ${lib.escapeShellArgs hassfestTargets} | tee "$out"
          '';

      mockComponent = pkgs.stdenvNoCC.mkDerivation {
        pname = "mock-component";
        version = "0.1.0";
        dontUnpack = true;
        installPhase = ''
          mkdir -p $out/custom_components/mock_comp $out/custom_sentences/en
          cat > $out/custom_components/mock_comp/manifest.json <<'EOF'
          {
            "domain": "mock_comp",
            "name": "Mock Component",
            "version": "0.1.0"
          }
          EOF
          cat > $out/custom_components/mock_comp/__init__.py <<'EOF'
          async def async_setup(hass, config):
              return True
          EOF
          cat > $out/custom_sentences/en/mock_comp.yaml <<'EOF'
          language: "en"
          intents: {}
          EOF
        '';
        passthru = {
          isHomeAssistantComponent = true;
          domain = "mock_comp";
          requiredComponents = [ "mqtt" ];
          hassPermissions = {
            bluetooth = true;
            serial = true;
            packetCapture = true;
            ping = true;
            runtimePackages = [ pkgs.hello ];
            firewallTCPPorts = [ 8124 ];
            firewallUDPPorts = [ 5354 ];
          };
        };
      };

      mockLovelace = hassle.builders.buildLovelaceAsset {
        pname = "mock-card";
        version = "1.0.0";
        src = pkgs.writeText "mock-card.js" "export default {};";
      };

      mockTheme = pkgs.stdenvNoCC.mkDerivation {
        pname = "mock-theme";
        version = "1.0.0";
        dontUnpack = true;
        installPhase = ''
          mkdir -p $out/themes
          cat > $out/themes/mock.yaml <<'EOF'
          mock:
            primary-color: "#000000"
          EOF
        '';
        passthru.isHomeAssistantTheme = true;
      };

      mockBlueprint = hassle.builders.buildBlueprint {
        pname = "mock-blueprint";
        version = "1.0.0";
        src = pkgs.writeText "mock-blueprint-src.yaml" ''
          blueprint:
            name: Mock Blueprint
            domain: automation
        '';
      };

      nixosModuleEval =
        let
          eval = inputs.nixpkgs.lib.nixosSystem {
            modules = [
              {
                nixpkgs.pkgs = pkgs;
                system.stateVersion = "25.05";
                boot.loader.grub.enable = false;
                fileSystems."/" = {
                  device = "/dev/null";
                  fsType = "ext4";
                };
              }
              self.nixosModules.default
              (
                { options, ... }:
                {
                  services.home-assistant = {
                    enable = true;
                    # exclude default_config so bluetooth and packet capture permissions come only from mockComponent
                    extraComponents = [ "met" ];
                    config = {
                      homeassistant.name = "Eval Test";
                      http = { };
                    };
                    customComponents = [ mockComponent ];
                    customLovelaceModules = [ mockLovelace ];
                    blueprints.automation = [ mockBlueprint ];
                    nix-hassle = {
                      enable = true;
                      usePackage = true;
                      binaryCache.enable = true;
                    };
                  }
                  // lib.optionalAttrs (options.services.home-assistant ? themes) {
                    themes = [ mockTheme ];
                  }
                  // (
                    if options.services.home-assistant ? openFirewallForComponents then
                      { openFirewallForComponents = true; }
                    else
                      { openFirewall = true; }
                  );
                }
              )
            ];
          };

          cfg = eval.config;
          svc = cfg.systemd.services.home-assistant;
          sc = svc.serviceConfig;
          failedAssertions = map (a: a.message) (builtins.filter (a: !a.assertion) cfg.assertions);

          checksList = [
            {
              name = "nixos assertions pass";
              ok = failedAssertions == [ ];
            }
            {
              name = "AF_BLUETOOTH added to RestrictAddressFamilies";
              ok = builtins.elem "AF_BLUETOOTH" sc.RestrictAddressFamilies;
            }
            {
              name = "AF_PACKET added to RestrictAddressFamilies";
              ok = builtins.elem "AF_PACKET" sc.RestrictAddressFamilies;
            }
            {
              name = "CAP_NET_ADMIN added to AmbientCapabilities";
              ok = builtins.elem "CAP_NET_ADMIN" sc.AmbientCapabilities;
            }
            {
              name = "CAP_NET_RAW added to AmbientCapabilities";
              ok = builtins.elem "CAP_NET_RAW" sc.AmbientCapabilities;
            }
            {
              name = "char-ttyUSB rw added to DeviceAllow";
              ok = builtins.elem "char-ttyUSB rw" sc.DeviceAllow;
            }
            {
              name = "dialout added to SupplementaryGroups";
              ok = builtins.elem "dialout" sc.SupplementaryGroups;
            }
            {
              name = "capset added to SystemCallFilter";
              ok = builtins.elem "capset" sc.SystemCallFilter;
            }
            {
              name = "custom_sentences handled in preStart";
              ok = lib.hasInfix "custom_sentences" svc.preStart;
            }
            {
              name = "requiredComponents merged into extraComponents";
              ok = builtins.elem "mqtt" cfg.services.home-assistant.extraComponents;
            }
            {
              name = "firewall TCP port opened";
              ok = builtins.elem 8124 cfg.networking.firewall.allowedTCPPorts;
            }
            {
              name = "firewall UDP port opened";
              ok = builtins.elem 5354 cfg.networking.firewall.allowedUDPPorts;
            }
            {
              name = "runtimePackages and ping added to service path";
              ok = builtins.elem pkgs.hello svc.path && builtins.elem pkgs.unixtools.ping svc.path;
            }
            {
              name = "blueprint derivation ends in .yaml and is linked in preStart";
              ok = lib.hasSuffix ".yaml" mockBlueprint.name && lib.hasInfix "mock-blueprint.yaml" svc.preStart;
            }
            {
              name = "binary cache substituter and key configured";
              ok =
                builtins.elem "https://nix-hassle.cachix.org" cfg.nix.settings.extra-substituters
                && builtins.elem "nix-hassle.cachix.org-1:nB8SWtP7EvUCSqCXYilPF52ShRJBWw4WGPHB6LNOyUM=" cfg.nix.settings.extra-trusted-public-keys;
            }
          ];

          failures = map (c: c.name) (builtins.filter (c: !c.ok) checksList);

          overlayResult = self.overlays.default pkgs pkgs;
          overlayOk =
            overlayResult ? home-assistant
            && overlayResult ? nix-hassle
            && overlayResult ? home-assistant-custom-components
            && overlayResult ? home-assistant-custom-lovelace-modules
            && overlayResult ? home-assistant-themes;
        in
        assert lib.assertMsg (failures == [ ]) (
          "nixos-module-eval failed checks: "
          + builtins.concatStringsSep ", " failures
          + lib.optionalString (failedAssertions != [ ]) (
            " (nixos assertions: " + builtins.concatStringsSep "; " failedAssertions + ")"
          )
        );
        assert lib.assertMsg overlayOk "overlay evaluation missing expected attributes";
        pkgs.runCommand "nixos-module-eval" { } ''
          cat > "$out" <<'EOF'
          ${builtins.concatStringsSep "\n" (map (c: "PASS: ${c.name}") checksList)}
          PASS: overlay exposes expected package sets
          EOF
        '';

      prefixAttrs =
        prefix: attrs: lib.mapAttrs' (name: drv: lib.nameValuePair "${prefix}-${name}" drv) attrs;

      blueprintChecks = lib.concatMapAttrs (
        domain: domainBlueprints: prefixAttrs "blueprints-${domain}" domainBlueprints
      ) compatibleBlueprints;

      vmTest = pkgs.testers.runNixOSTest {
        name = "nix-hassle-vm";

        nodes.machine = {
          imports = [ self.nixosModules.default ];

          services.home-assistant = {
            enable = true;
            extraComponents = [ ];
            config = {
              homeassistant.name = "VM Test";
              http = { };
            };
            customComponents = [ mockComponent ];
            customLovelaceModules = [ mockLovelace ];
            themes = [ mockTheme ];
            blueprints.automation = [ mockBlueprint ];
            nix-hassle = {
              enable = true;
              usePackage = true;
            };
          };
        };

        testScript = ''
          machine.wait_for_unit("home-assistant.service")
          machine.wait_for_open_port(8123)
          machine.succeed("test -L /var/lib/hass/custom_components/mock_comp")
          machine.succeed("test -L /var/lib/hass/custom_sentences/en/mock_comp.yaml")
          machine.succeed("test -L /var/lib/hass/blueprints/automation/mock-blueprint.yaml")
          machine.succeed("test -f /var/lib/hass/www/nixos-lovelace-modules/mock-card.js")
        '';
      };
    in
    {
      checks =
        prefixAttrs "python" compatiblePython
        // prefixAttrs "integrations" compatibleIntegrations
        // prefixAttrs "lovelace" compatibleLovelace
        // prefixAttrs "themes" compatibleThemes
        // blueprintChecks
        // {
          hassfest = hassfestCheck;
          nixos-module-eval = nixosModuleEval;
        };

      # keep QEMU VM smoke test out of default flake checks so CI can invoke it selectively
      legacyPackages = lib.optionalAttrs (system == "x86_64-linux" || system == "aarch64-linux") {
        _vmTest = vmTest;
      };
    };
}
