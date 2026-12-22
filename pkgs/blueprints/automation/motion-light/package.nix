{
  lib,
  buildBlueprint,
  fetchurl,
}:

buildBlueprint (finalAttrs: {
  pname = "motion-light";
  version = "2026.12.3";

  src = fetchurl {
    url = "https://raw.githubusercontent.com/home-assistant/core/${finalAttrs.version}/homeassistant/components/automation/blueprints/motion_light.yaml";
    hash = "sha256-4HrDX65ycBMfEY2nZ7A25/d3ZnIHdpHZ+80Cblp+P5w=";
  };

  # raw.githubusercontent.com requires an explicit repository URL for nix-update
  passthru.nixUpdateArgs = [
    "--url"
    "https://github.com/home-assistant/core"
  ];

  meta = {
    description = "Home Assistant automation blueprint that turns on a light when motion is detected";
    homepage = "https://github.com/home-assistant/core";
    changelog = "https://github.com/home-assistant/core/releases/tag/${finalAttrs.version}";
    license = lib.licenses.asl20;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
