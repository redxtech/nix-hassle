{
  lib,
  buildLovelaceAsset,
  fetchurl,
}:

buildLovelaceAsset (finalAttrs: {
  pname = "rgb-light-card";
  version = "1.14.0";

  src = fetchurl {
    url = "https://github.com/bokub/rgb-light-card/releases/download/${finalAttrs.version}/card.js";
    hash = "sha256-73QO3Gdp3OBIJ19MYND4HMZg8wHhqNTGzSbFFuOL+lg=";
  };

  meta = {
    description = "Home Assistant card for RGB lights";
    homepage = "https://github.com/bokub/rgb-light-card";
    changelog = "https://github.com/bokub/rgb-light-card/releases/tag/${finalAttrs.version}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
