{
  lib,
  buildLovelaceAsset,
  fetchurl,
}:

buildLovelaceAsset (finalAttrs: {
  pname = "bar-card";
  version = "3.2.0";

  src = fetchurl {
    url = "https://github.com/custom-cards/bar-card/releases/download/${finalAttrs.version}/bar-card.js";
    hash = "sha256-iN+625qfBCqqkb/IHnT7kZFmruSmFcZD6nkDRvBP/Jo=";
  };

  meta = {
    description = "Customizable animated bar card for Home Assistant";
    homepage = "https://github.com/custom-cards/bar-card";
    changelog = "https://github.com/custom-cards/bar-card/releases/tag/${finalAttrs.version}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
