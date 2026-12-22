{
  lib,
  buildBlueprint,
  fetchurl,
}:

buildBlueprint (finalAttrs: {
  pname = "inverted-binary-sensor";
  version = "2026.12.3";

  src = fetchurl {
    url = "https://raw.githubusercontent.com/home-assistant/core/${finalAttrs.version}/homeassistant/components/template/blueprints/inverted_binary_sensor.yaml";
    hash = "sha256-8t+vd4TwofA3tqiHeyIGymQ4GT8Hhi3lnCqTKXI0N7Y=";
  };

  # raw.githubusercontent.com requires an explicit repository URL for nix-update
  passthru.nixUpdateArgs = [
    "--url"
    "https://github.com/home-assistant/core"
  ];

  meta = {
    description = "Home Assistant template blueprint that creates a binary sensor holding the inverted value of a reference binary sensor";
    homepage = "https://github.com/home-assistant/core";
    changelog = "https://github.com/home-assistant/core/releases/tag/${finalAttrs.version}";
    license = lib.licenses.asl20;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
