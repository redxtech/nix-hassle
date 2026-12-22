{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
  colorlog,
  python-forecastio,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "Pirate-Weather";
  domain = "pirateweather";
  version = "1.9.5";

  src = fetchFromGitHub {
    owner = "Pirate-Weather";
    repo = "pirate-weather-ha";
    tag = "v${finalAttrs.version}";
    hash = "sha256-Uxt9IpqgpqTwfQX3qREzUCaxTkVxfuR3OC+9QI662Z4=";
  };

  dependencies = [
    colorlog
    python-forecastio
  ];

  passthru = {
    minHomeAssistantVersion = "2026.10.0";
  };

  meta = {
    description = "Replacement for the default Dark Sky Home Assistant integration using Pirate Weather";
    homepage = "https://github.com/Pirate-Weather/pirate-weather-ha";
    changelog = "https://github.com/Pirate-Weather/pirate-weather-ha/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.asl20;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
