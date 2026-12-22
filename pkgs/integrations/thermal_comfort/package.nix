{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "dolezsa";
  domain = "thermal_comfort";
  version = "3.2.0";

  src = fetchFromGitHub {
    owner = "dolezsa";
    repo = "thermal_comfort";
    tag = finalAttrs.version;
    hash = "sha256-PDpuiP1Nwe8uSLDWWDhIQayRd6GD63Ufh8K3dp1hmiE=";
  };

  passthru = {
    minHomeAssistantVersion = "2025.8.0";
  };

  meta = {
    description = "Thermal comfort sensors for Home Assistant including absolute humidity, heat index, dew point, and thermal perception";
    homepage = "https://github.com/dolezsa/thermal_comfort";
    changelog = "https://github.com/dolezsa/thermal_comfort/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
