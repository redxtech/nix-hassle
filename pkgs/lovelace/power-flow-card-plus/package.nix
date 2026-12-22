{
  lib,
  buildLovelaceAsset,
  fetchurl,
}:

buildLovelaceAsset (finalAttrs: {
  pname = "power-flow-card-plus";
  version = "0.6.2";

  src = fetchurl {
    url = "https://github.com/flixlix/power-flow-card-plus/releases/download/v${finalAttrs.version}/power-flow-card-plus.js";
    hash = "sha256-DJ1jKFzDn4QJ6Bu28PTSUKNDRFP4FvpYrpj6j00lCBY=";
  };

  meta = {
    description = "Power distribution card inspired by the official Energy Distribution card for Home Assistant";
    homepage = "https://github.com/flixlix/power-flow-card-plus";
    changelog = "https://github.com/flixlix/power-flow-card-plus/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
