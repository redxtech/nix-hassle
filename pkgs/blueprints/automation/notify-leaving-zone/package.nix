{
  lib,
  buildBlueprint,
  fetchurl,
}:

buildBlueprint (finalAttrs: {
  pname = "notify-leaving-zone";
  version = "2026.12.3";

  src = fetchurl {
    url = "https://raw.githubusercontent.com/home-assistant/core/${finalAttrs.version}/homeassistant/components/automation/blueprints/notify_leaving_zone.yaml";
    hash = "sha256-UTBelDAaVOLNn5mYmrDL/igRQEA7lcIQl9qT0GAxaGE=";
  };

  # raw.githubusercontent.com requires an explicit repository URL for nix-update
  passthru.nixUpdateArgs = [
    "--url"
    "https://github.com/home-assistant/core"
  ];

  meta = {
    description = "Home Assistant automation blueprint that sends a notification when a person leaves a zone";
    homepage = "https://github.com/home-assistant/core";
    changelog = "https://github.com/home-assistant/core/releases/tag/${finalAttrs.version}";
    license = lib.licenses.asl20;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
