{
  lib,
  buildLovelaceAsset,
  fetchurl,
}:

buildLovelaceAsset (finalAttrs: {
  pname = "ha-floorplan";
  version = "1.1.5";

  src = fetchurl {
    url = "https://github.com/ExperienceLovelace/ha-floorplan/releases/download/v${finalAttrs.version}/floorplan.js";
    hash = "sha256-3ysiUqoRMBHuZeUo2t5KLh92mGmySI2u5U96pZ6Zads=";
  };

  entrypoint = "floorplan.js";

  passthru = {
    minHomeAssistantVersion = "2024.6.0";
  };

  meta = {
    description = "Map Home Assistant entities to SVG objects with custom styling";
    homepage = "https://github.com/ExperienceLovelace/ha-floorplan";
    changelog = "https://github.com/ExperienceLovelace/ha-floorplan/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.asl20;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
