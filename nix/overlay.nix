let
  overlay =
    _final: prev:
    let
      inherit (prev) lib;
      hassleLib = import ./lib.nix { inherit lib; };
      hassle = hassleLib.mkHasslePackages prev;

      extendPackageSet =
        name: additions:
        if prev ? ${name} && prev.${name} ? extend then
          lib.recurseIntoAttrs (prev.${name}.extend (_: _: additions))
        else
          lib.recurseIntoAttrs ((prev.${name} or { }) // additions);
    in
    {
      inherit (hassle) home-assistant;
      nix-hassle = {
        inherit (hassle)
          integrations
          lovelace
          pythonPackages
          themes
          blueprints
          builders
          home-assistant
          ;
      };
      home-assistant-custom-components = extendPackageSet "home-assistant-custom-components" hassle.integrations;
      home-assistant-custom-lovelace-modules = extendPackageSet "home-assistant-custom-lovelace-modules" hassle.lovelace;
      home-assistant-themes = lib.recurseIntoAttrs ((prev.home-assistant-themes or { }) // hassle.themes);
    };
in
{
  flake.overlays = {
    default = overlay;
    nix-hassle = overlay;
  };
}
