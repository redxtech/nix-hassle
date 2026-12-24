{
  lib,
  buildLovelaceAsset,
  fetchurl,
}:

buildLovelaceAsset (finalAttrs: {
  pname = "lovelace-wallpanel";
  version = "4.71.0";

  src = fetchurl {
    url = "https://github.com/j-a-n/lovelace-wallpanel/releases/download/v${finalAttrs.version}/wallpanel.js";
    hash = "sha256-62E+Z6xaCpGZd5sBDBXPaSu+wvp25TsDISQYy+F1s1Q=";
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
