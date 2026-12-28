{
  lib,
  buildBlueprint,
  fetchFromGitHub,
}:

buildBlueprint (finalAttrs: {
  pname = "alert-data-sensor";
  version = "20261224";

  src = fetchFromGitHub {
    owner = "TheFes";
    repo = "ha-blueprints";
    tag = finalAttrs.version;
    hash = "sha256-Z5A5NT54fgKvZ8CU9f3USYLrmamaHDknr+jDSg03z5o=";
  };

  blueprintPath = "other/alert_data_sensor.yaml";

  meta = {
    description = "Home Assistant template blueprint that creates a sensor storing active alert automation data";
    homepage = "https://github.com/TheFes/ha-blueprints";
    changelog = "https://github.com/TheFes/ha-blueprints/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.asl20;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
