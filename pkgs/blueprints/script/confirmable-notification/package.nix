{
  lib,
  buildBlueprint,
  fetchurl,
}:

buildBlueprint (finalAttrs: {
  pname = "confirmable-notification";
  version = "2026.11.1";

  src = fetchurl {
    url = "https://raw.githubusercontent.com/home-assistant/core/${finalAttrs.version}/homeassistant/components/script/blueprints/confirmable_notification.yaml";
    hash = "sha256-X9dA3V1nMVy7+qnSRkYMe+e20MjAMadx9AJ97d4X/6k=";
  };

  # raw.githubusercontent.com requires an explicit repository URL for nix-update
  passthru.nixUpdateArgs = [
    "--url"
    "https://github.com/home-assistant/core"
  ];

  meta = {
    description = "Home Assistant script blueprint that sends an actionable notification with confirmation before running an action";
    homepage = "https://github.com/home-assistant/core";
    changelog = "https://github.com/home-assistant/core/releases/tag/${finalAttrs.version}";
    license = lib.licenses.asl20;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
