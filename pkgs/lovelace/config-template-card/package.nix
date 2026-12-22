{
  lib,
  buildLovelaceAsset,
  fetchurl,
}:

buildLovelaceAsset (finalAttrs: {
  pname = "config-template-card";
  version = "2.4.0";

  src = fetchurl {
    url = "https://github.com/iantrich/config-template-card/releases/download/${finalAttrs.version}/config-template-card.js";
    hash = "sha256-XFJ5mcq1saSleKRQe0zrv2jxchqyq+LTQ026e9MMf5o=";
  };

  meta = {
    description = "Templatable Lovelace Configurations";
    homepage = "https://github.com/iantrich/config-template-card";
    changelog = "https://github.com/iantrich/config-template-card/releases/tag/${finalAttrs.version}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
