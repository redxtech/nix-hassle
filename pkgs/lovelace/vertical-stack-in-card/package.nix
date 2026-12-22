{
  lib,
  buildLovelaceAsset,
  fetchurl,
}:

buildLovelaceAsset (finalAttrs: {
  pname = "vertical-stack-in-card";
  version = "1.1.4";

  src = fetchurl {
    url = "https://github.com/ofekashery/vertical-stack-in-card/releases/download/v${finalAttrs.version}/vertical-stack-in-card.js";
    hash = "sha256-jjd1oZrnlmSs+Ur+Tr+s3HAfcpTTxdokp0+ZsN6znDc=";
  };

  meta = {
    description = "Group multiple Home Assistant Lovelace cards into a single card";
    homepage = "https://github.com/ofekashery/vertical-stack-in-card";
    changelog = "https://github.com/ofekashery/vertical-stack-in-card/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
