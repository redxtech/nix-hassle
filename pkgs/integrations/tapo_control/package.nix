{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
  pytapo,
  python-kasa,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "JurajNyiri";
  domain = "tapo_control";
  version = "7.4.0";

  src = fetchFromGitHub {
    owner = "JurajNyiri";
    repo = "HomeAssistant-Tapo-Control";
    tag = finalAttrs.version;
    hash = "sha256-+cw6oQhRXgA1tmhnhwvkoVDElzGpLEVQycXRpCGwLz8=";
  };

  dependencies = [
    pytapo
    python-kasa
  ]
  ++ python-kasa.optional-dependencies.speedups;

  passthru = {
    minHomeAssistantVersion = "2026.9.0";
    requiredComponents = [
      "ffmpeg"
      "media_source"
      "network"
      "onvif"
      "stream"
    ];
  };

  meta = {
    description = "Control for Tapo cameras as a Home Assistant component";
    homepage = "https://github.com/JurajNyiri/HomeAssistant-Tapo-Control";
    changelog = "https://github.com/JurajNyiri/HomeAssistant-Tapo-Control/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.asl20;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
