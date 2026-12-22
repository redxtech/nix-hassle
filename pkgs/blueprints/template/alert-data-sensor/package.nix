{
  lib,
  buildBlueprint,
  fetchFromGitHub,
}:

buildBlueprint (finalAttrs: {
  pname = "alert-data-sensor";
  version = "20261116";

  src = fetchFromGitHub {
    owner = "TheFes";
    repo = "ha-blueprints";
    tag = finalAttrs.version;
    hash = "sha256-LK1eichBrmYvPNdrRc05jof60PLKOXQlyIYVJdkT2eQ=";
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
