{
  lib,
  buildLovelaceAsset,
  fetchurl,
}:

buildLovelaceAsset (finalAttrs: {
  pname = "lovelace-horizon-card";
  version = "1.5.3";

  src = fetchurl {
    url = "https://github.com/rejuvenate/lovelace-horizon-card/releases/download/v${finalAttrs.version}/lovelace-horizon-card.js";
    hash = "sha256-dl9qDVzIfl6lVhAQr/EVWtYuUxhmZT9QkmBfLOk0VDM=";
  };

  meta = {
    description = "Sun Card successor: Visualize the position of the Sun over the horizon";
    homepage = "https://github.com/rejuvenate/lovelace-horizon-card";
    changelog = "https://github.com/rejuvenate/lovelace-horizon-card/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
