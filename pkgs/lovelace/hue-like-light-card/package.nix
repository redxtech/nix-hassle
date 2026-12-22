{
  lib,
  buildLovelaceAsset,
  fetchurl,
}:

buildLovelaceAsset (finalAttrs: {
  pname = "hue-like-light-card";
  version = "1.12.1";

  src = fetchurl {
    url = "https://github.com/Gh61/lovelace-hue-like-light-card/releases/download/v${finalAttrs.version}/hue-like-light-card.js";
    hash = "sha256-TtBLljeGu2TzBCNo200IScZ16baRRM17tK1r7aDRE1I=";
  };

  meta = {
    description = "Hue-like way to control lights in Home Assistant";
    homepage = "https://github.com/Gh61/lovelace-hue-like-light-card";
    changelog = "https://github.com/Gh61/lovelace-hue-like-light-card/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.lgpl21Only;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
