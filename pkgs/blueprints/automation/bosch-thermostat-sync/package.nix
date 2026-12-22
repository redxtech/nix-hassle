{
  lib,
  buildBlueprint,
  fetchFromGitHub,
}:

buildBlueprint (finalAttrs: {
  pname = "bosch-thermostat-sync";
  version = "1.1.0";

  src = fetchFromGitHub {
    owner = "Landako1";
    repo = "ha-bosch-thermostat-sync";
    tag = "v${finalAttrs.version}";
    hash = "sha256-48QnN6l2SMofqU/KTZW95AR20nagSyti/jJCf4nKt4o=";
  };

  blueprintPath = "blueprints/automation/bosch_thermostat_sync.yaml";

  meta = {
    description = "Home Assistant automation blueprint to sync external temperature sensors with Bosch Radiator Thermostats II";
    homepage = "https://github.com/Landako1/ha-bosch-thermostat-sync";
    changelog = "https://github.com/Landako1/ha-bosch-thermostat-sync/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
