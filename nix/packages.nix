{ lib, ... }:

let
  hassleLib = import ./lib.nix { inherit lib; };
in
{
  perSystem =
    { pkgs, system, ... }:
    let
      hassle = hassleLib.mkHasslePackages pkgs;
    in
    {
      _module.args.hassle = hassle;

      packages = {
        inherit (hassle) home-assistant;
        default = hassle.home-assistant;
      };

      legacyPackages = {
        integrations = lib.recurseIntoAttrs hassle.integrations;
        lovelace = lib.recurseIntoAttrs hassle.lovelace;
        pythonPackages = lib.recurseIntoAttrs hassle.pythonPackages;
        themes = lib.recurseIntoAttrs hassle.themes;
        blueprints = lib.recurseIntoAttrs (lib.mapAttrs (_: lib.recurseIntoAttrs) hassle.blueprints);
        inherit (hassle) builders;
        _updateTargets = hassleLib.mkUpdateTargets system hassle;
      };
    };
}
