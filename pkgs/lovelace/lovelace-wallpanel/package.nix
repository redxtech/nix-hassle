{
  lib,
  buildLovelaceAsset,
  fetchurl,
}:

buildLovelaceAsset (finalAttrs: {
  pname = "lovelace-wallpanel";
  version = "4.70.1";

  src = fetchurl {
    url = "https://github.com/j-a-n/lovelace-wallpanel/releases/download/v${finalAttrs.version}/wallpanel.js";
    hash = "sha256-1H+05J6LARf+z2QFUYt/LTFlrIfmDOmcQ6V0TD70GIs=";
  };

  entrypoint = "wallpanel.js";

  meta = {
    description = "Wall panel mode and photo screensaver for Home Assistant dashboards";
    homepage = "https://github.com/j-a-n/lovelace-wallpanel";
    changelog = "https://github.com/j-a-n/lovelace-wallpanel/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Only;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
