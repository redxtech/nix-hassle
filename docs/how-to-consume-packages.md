# how to use nix-hassle packages on nixos

how-to guide for consuming `nix-hassle` packages in a nixos configuration. for option and attribute tables, see [readme.md](../readme.md).

## use standalone mode without overriding `nixpkgs`

use this mode when you want `home-assistant` and all custom packages built from `nix-hassle`'s locked `nixpkgs`.

1. add `nix-hassle` to `inputs` in your `flake.nix`.

   ```nix
   inputs.nix-hassle.url = "github:redxtech/nix-hassle";
   ```

2. import `inputs.nix-hassle.nixosModules.default` in your host module list.
3. enable `services.home-assistant.nix-hassle.usePackage` and select packages from `inputs.nix-hassle.legacyPackages.${pkgs.stdenv.hostPlatform.system}`.

   ```nix
   { inputs, pkgs, ... }:
   let
     hassle = inputs.nix-hassle.legacyPackages.${pkgs.stdenv.hostPlatform.system};
   in
   {
     imports = [ inputs.nix-hassle.nixosModules.default ];

     services.home-assistant = {
       enable = true;
       nix-hassle.usePackage = true;

       customComponents = with hassle.integrations; [
         bermuda
         iphonedetect
         pirateweather
       ];

       customLovelaceModules = with hassle.lovelace; [
         grid-remote-card
         power-flow-card-plus
       ];

       themes = with hassle.themes; [
         graphite
       ];

       blueprints.automation = with hassle.blueprints.automation; [
         bosch-thermostat-sync
       ];
     };
   }
   ```

## follow your host `nixpkgs` with the overlay

use this mode when you want all derivations built against the host `nixpkgs` revision.

1. override `nix-hassle`'s `nixpkgs` input in your `flake.nix`.

   ```nix
   inputs.nix-hassle = {
     url = "github:redxtech/nix-hassle";
     inputs.nixpkgs.follows = "nixpkgs";
   };
   ```

2. import `inputs.nix-hassle.nixosModules.default` in your host module list.
3. set `services.home-assistant.nix-hassle.applyOverlay = true` and reference packages from `pkgs.home-assistant-custom-components`, `pkgs.home-assistant-custom-lovelace-modules`, `pkgs.home-assistant-themes`, or `pkgs.nix-hassle`.

   ```nix
   { inputs, pkgs, ... }:
   {
     imports = [ inputs.nix-hassle.nixosModules.default ];

     services.home-assistant = {
       enable = true;
       nix-hassle.applyOverlay = true;

       customComponents = with pkgs.home-assistant-custom-components; [
         bermuda
         pirateweather
       ];

       customLovelaceModules = with pkgs.home-assistant-custom-lovelace-modules; [
         grid-remote-card
         ha-firemote
       ];

       themes = with pkgs.home-assistant-themes; [
         dracula
       ];
     };
   }
   ```

## enable the cachix binary cache on a host

1. set `services.home-assistant.nix-hassle.binaryCache.enable = true`. the module configures `https://nix-hassle.cachix.org` and its public key by default.

   ```nix
   services.home-assistant.nix-hassle.binaryCache.enable = true;
   ```

2. override `url` and `publicKey` only when pointing at a different cache mirror.
