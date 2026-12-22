{
  lib,
  buildLovelaceAsset,
  fetchurl,
}:

buildLovelaceAsset (finalAttrs: {
  pname = "energy-flow-card-plus";
  version = "0.5.2";

  src = fetchurl {
    url = "https://github.com/flixlix/energy-flow-card-plus/releases/download/v${finalAttrs.version}/energy-flow-card-plus.js";
    hash = "sha256-N1SMOEywV3NFBjoNK7WxyzUUXbM5FSXvVfInGu91QzU=";
  };

  passthru = {
    minHomeAssistantVersion = "2023.12.3";
  };

  meta = {
    description = "Upgraded Energy Distribution card for Home Assistant with individual devices and UI enhancements";
    homepage = "https://github.com/flixlix/energy-flow-card-plus";
    changelog = "https://github.com/flixlix/energy-flow-card-plus/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
