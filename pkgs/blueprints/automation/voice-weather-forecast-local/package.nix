{
  lib,
  buildBlueprint,
  fetchFromGitHub,
}:

buildBlueprint (finalAttrs: {
  pname = "voice-weather-forecast-local";
  version = "20261224";

  src = fetchFromGitHub {
    owner = "TheFes";
    repo = "ha-blueprints";
    tag = finalAttrs.version;
    hash = "sha256-Z5A5NT54fgKvZ8CU9f3USYLrmamaHDknr+jDSg03z5o=";
  };

  blueprintPath = "weather/1_voice_weather_forecast_local.yaml";

  meta = {
    description = "Home Assistant automation blueprint for requesting local weather forecasts via Assist";
    homepage = "https://github.com/TheFes/ha-blueprints";
    changelog = "https://github.com/TheFes/ha-blueprints/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.asl20;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
