{ self, ... }:

let
  nixosModule =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.services.home-assistant;
      nhCfg = cfg.nix-hassle;

      requiredComponents = lib.unique (
        lib.concatMap (c: c.requiredComponents or [ ]) cfg.customComponents
      );

      perms = map (c: c.hassPermissions or { }) cfg.customComponents;
      anyBluetooth = lib.any (p: p.bluetooth or false) perms;
      anySerial = lib.any (p: p.serial or false) perms;
      anyPacketCapture = lib.any (p: p.packetCapture or false) perms;
      anyPing = lib.any (p: p.ping or false) perms;
      runtimePackages = lib.concatMap (p: p.runtimePackages or [ ]) perms;
      tcpPorts = lib.unique (lib.concatMap (p: p.firewallTCPPorts or [ ]) perms);
      udpPorts = lib.unique (lib.concatMap (p: p.firewallUDPPorts or [ ]) perms);

      extraCapabilities = lib.unique (
        lib.optionals anyBluetooth [
          "CAP_NET_ADMIN"
          "CAP_NET_RAW"
        ]
        ++ lib.optionals anyPacketCapture [
          "CAP_NET_RAW"
        ]
      );

      extraAddressFamilies =
        lib.optionals anyBluetooth [ "AF_BLUETOOTH" ] ++ lib.optionals anyPacketCapture [ "AF_PACKET" ];

      extraDeviceAllow = lib.optionals anySerial [
        "char-ttyACM rw"
        "char-ttyAMA rw"
        "char-ttyUSB rw"
      ];

      extraSupplementaryGroups = lib.optionals anySerial [ "dialout" ];

      extraSystemCallFilter = lib.optionals anyPing [
        "capset"
        "setuid"
      ];

      extraPath = runtimePackages ++ lib.optionals anyPing [ pkgs.unixtools.ping ];

      # openFirewallForComponents entered nixpkgs in the 2026.6 cycle, so fall back to openFirewall on older snapshots
      openComponentFirewall = cfg.openFirewallForComponents or cfg.openFirewall;
    in
    {
      options.services.home-assistant.nix-hassle = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether to enable nix-hassle integration helpers for Home Assistant.";
        };

        usePackage = lib.mkEnableOption "the nix-hassle Home Assistant package";

        applyOverlay = lib.mkEnableOption "the nix-hassle nixpkgs overlay";

        binaryCache = {
          enable = lib.mkEnableOption "the nix-hassle binary cache substituter";

          url = lib.mkOption {
            type = lib.types.str;
            default = "https://nix-hassle.cachix.org";
            description = "Substituter URL for the nix-hassle binary cache.";
          };

          publicKey = lib.mkOption {
            type = lib.types.str;
            default = "nix-hassle.cachix.org-1:nB8SWtP7EvUCSqCXYilPF52ShRJBWw4WGPHB6LNOyUM=";
            description = "Trusted public key for the nix-hassle binary cache.";
          };
        };
      };

      config = lib.mkMerge [
        {
          nixpkgs.overlays = lib.mkIf nhCfg.applyOverlay [ self.overlays.default ];

          nix.settings = lib.mkIf (nhCfg.binaryCache.enable && nhCfg.binaryCache.url != "") (
            {
              extra-substituters = [ nhCfg.binaryCache.url ];
            }
            // lib.optionalAttrs (nhCfg.binaryCache.publicKey != "") {
              extra-trusted-public-keys = [ nhCfg.binaryCache.publicKey ];
            }
          );
        }

        (lib.mkIf (cfg.enable && nhCfg.enable) {
          services.home-assistant = {
            package = lib.mkIf nhCfg.usePackage (
              lib.mkDefault (
                self.packages.${pkgs.stdenv.hostPlatform.system}.home-assistant.overrideAttrs (_: {
                  doInstallCheck = false;
                })
              )
            );

            extraComponents = lib.mkIf (requiredComponents != [ ]) requiredComponents;
          };

          networking.firewall = {
            allowedTCPPorts = lib.mkIf (openComponentFirewall && tcpPorts != [ ]) tcpPorts;
            allowedUDPPorts = lib.mkIf (openComponentFirewall && udpPorts != [ ]) udpPorts;
          };

          systemd.services.home-assistant = {
            path = lib.mkIf (extraPath != [ ]) extraPath;

            # append after upstream defaults so empty resets and deny filters do not clobber additions
            serviceConfig = {
              AmbientCapabilities = lib.mkIf (extraCapabilities != [ ]) (lib.mkAfter extraCapabilities);
              CapabilityBoundingSet = lib.mkIf (extraCapabilities != [ ]) (lib.mkAfter extraCapabilities);
              RestrictAddressFamilies = lib.mkIf (extraAddressFamilies != [ ]) (lib.mkAfter extraAddressFamilies);
              DeviceAllow = lib.mkIf (extraDeviceAllow != [ ]) (lib.mkAfter extraDeviceAllow);
              SupplementaryGroups = lib.mkIf (extraSupplementaryGroups != [ ]) (
                lib.mkAfter extraSupplementaryGroups
              );
              SystemCallFilter = lib.mkIf (extraSystemCallFilter != [ ]) (lib.mkAfter extraSystemCallFilter);
            };

            preStart = lib.mkAfter (
              ''
                nh_config_dir=${lib.escapeShellArg cfg.configDir}
                nh_store_prefix=${lib.escapeShellArg "${builtins.storeDir}/"}
                if [ -d "$nh_config_dir/custom_sentences" ]; then
                  readarray -d "" sentences < <(find -H "$nh_config_dir/custom_sentences" -mindepth 1 -maxdepth 2 -type l -print0)
                  for sentence in "''${sentences[@]}"; do
                    if [[ "$(readlink -- "$sentence")" == "$nh_store_prefix"* ]]; then
                      rm -f -- "$sentence"
                    fi
                  done
                fi
              ''
              + lib.optionalString (cfg.customComponents != [ ]) ''
                declare -a nh_components=(${lib.escapeShellArgs cfg.customComponents})
                for component in "''${nh_components[@]}"; do
                  if [ -d "$component/custom_sentences" ]; then
                    for lang_dir in "$component"/custom_sentences/*; do
                      [ -d "$lang_dir" ] || continue
                      lang="$(basename -- "$lang_dir")"
                      mkdir -p -- "$nh_config_dir/custom_sentences/$lang"
                      for sentence_file in "$lang_dir"/*; do
                        [ -e "$sentence_file" ] || continue
                        ln -fns -- "$sentence_file" "$nh_config_dir/custom_sentences/$lang/$(basename -- "$sentence_file")"
                      done
                    done
                  fi
                done
              ''
            );
          };
        })
      ];
    };
in
{
  flake.nixosModules = {
    default = nixosModule;
    nix-hassle = nixosModule;
  };
}
