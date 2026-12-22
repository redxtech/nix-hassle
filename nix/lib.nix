{ lib }:

let
  scopePlumbingAttrs = [
    "callPackage"
    "newScope"
    "overrideScope"
    "packages"
  ];

  hasNixFiles =
    dir:
    let
      entries = builtins.readDir dir;
    in
    lib.any (
      name:
      let
        type = entries.${name};
      in
      (type == "regular" && lib.hasSuffix ".nix" name)
      || (type == "directory" && hasNixFiles (dir + "/${name}"))
    ) (builtins.attrNames entries);

  loadDir =
    {
      callPackage,
      directory,
    }:
    if builtins.pathExists directory then
      lib.concatMapAttrs (
        name: type:
        let
          path = directory + "/${name}";
        in
        if type == "directory" && hasNixFiles path then
          {
            ${name} = lib.filesystem.packagesFromDirectoryRecursive {
              inherit callPackage;
              directory = path;
            };
          }
        else if type == "regular" && lib.hasSuffix ".nix" name then
          {
            ${lib.removeSuffix ".nix" name} = callPackage path { };
          }
        else
          { }
      ) (builtins.readDir directory)
    else
      { };

  # reuse nixpkgs meta.unfree so single licenses, lists, and SPDX expressions behave uniformly
  isFree = drv: !(drv.meta.unfree or false);

  mkTargetEntry =
    {
      attrPath,
      subset,
      name,
      drv,
    }:
    {
      inherit attrPath subset name;
      version = drv.version or null;
      minHomeAssistantVersion = drv.minHomeAssistantVersion or null;
      nixUpdateArgs = drv.nixUpdateArgs or [ ];
    };
in
{
  mkHasslePackages =
    pkgs:
    let
      pythonPackageOverrides =
        final: _prev:
        loadDir {
          inherit (final) callPackage;
          directory = ../pkgs/python;
        };

      # disable core pytest suite because packageOverrides changes the drv hash and would otherwise run thousands of upstream core tests on every rebuild
      home-assistant =
        (pkgs.home-assistant.override (old: {
          packageOverrides = lib.composeExtensions (old.packageOverrides or (_: _: { })
          ) pythonPackageOverrides;
        })).overrideAttrs
          (_: {
            doCheck = false;
            doInstallCheck = false;
          });

      customPythonNames = builtins.attrNames (
        pythonPackageOverrides home-assistant.python3Packages home-assistant.python3Packages
      );

      pythonPackages = lib.getAttrs customPythonNames home-assistant.python3Packages;

      buildLovelaceAsset = pkgs.callPackage ./builders/lovelace-asset.nix { };
      buildLovelaceNpmPackage = pkgs.callPackage ./builders/lovelace-npm.nix { };
      buildBlueprint = pkgs.callPackage ./builders/blueprint.nix { };
      rawBuildHomeAssistantComponent = pkgs.buildHomeAssistantComponent.override {
        inherit home-assistant;
      };

      # preserve caller version position because nixpkgs re-inherits version inside its store path, breaking nix-update --flake
      buildHomeAssistantComponent =
        argsOrFn:
        let
          drv = rawBuildHomeAssistantComponent argsOrFn;
          callerAttrs = if lib.isFunction argsOrFn then argsOrFn drv else argsOrFn;
          callerVersion = builtins.removeAttrs callerAttrs (
            builtins.filter (k: k != "version") (builtins.attrNames callerAttrs)
          );
        in
        drv // callerVersion;

      lovelaceScope = lib.makeScope pkgs.newScope (
        self:
        {
          inherit buildLovelaceAsset buildLovelaceNpmPackage;
        }
        // loadDir {
          inherit (self) callPackage;
          directory = ../pkgs/lovelace;
        }
      );

      lovelace = builtins.removeAttrs lovelaceScope (
        scopePlumbingAttrs
        ++ [
          "buildLovelaceAsset"
          "buildLovelaceNpmPackage"
        ]
      );

      themes = loadDir {
        inherit (pkgs) callPackage;
        directory = ../pkgs/themes;
      };

      blueprints = lib.genAttrs [ "automation" "script" "template" ] (
        domain:
        loadDir {
          callPackage = pkgs.newScope { inherit buildBlueprint; };
          directory = ../pkgs/blueprints/${domain};
        }
      );

      integrationBaseNewScope =
        extra:
        home-assistant.python3Packages.newScope (
          {
            inherit
              home-assistant
              buildHomeAssistantComponent
              lovelace
              themes
              blueprints
              ;
          }
          // extra
        );

      integrationsScope = lib.makeScope integrationBaseNewScope (
        self:
        loadDir {
          inherit (self) callPackage;
          directory = ../pkgs/integrations;
        }
      );

      integrations = builtins.removeAttrs integrationsScope scopePlumbingAttrs;
    in
    {
      inherit
        home-assistant
        pythonPackageOverrides
        pythonPackages
        lovelace
        themes
        blueprints
        integrations
        ;
      builders = {
        inherit
          buildLovelaceAsset
          buildLovelaceNpmPackage
          buildBlueprint
          buildHomeAssistantComponent
          ;
      };
    };

  inherit isFree;

  mkUpdateTargets =
    system: hassle:
    let
      targetsFor =
        subset: attrPrefix: set:
        lib.mapAttrsToList (
          name: drv:
          mkTargetEntry {
            inherit subset name drv;
            attrPath = "legacyPackages.${system}.${attrPrefix}.${name}";
          }
        ) (lib.filterAttrs (_: isFree) set);
    in
    targetsFor "pythonPackages" "pythonPackages" hassle.pythonPackages
    ++ targetsFor "lovelace" "lovelace" hassle.lovelace
    ++ targetsFor "themes" "themes" hassle.themes
    ++
      lib.concatMap
        (domain: targetsFor "blueprints.${domain}" "blueprints.${domain}" hassle.blueprints.${domain})
        [
          "automation"
          "script"
          "template"
        ]
    ++ targetsFor "integrations" "integrations" hassle.integrations;
}
