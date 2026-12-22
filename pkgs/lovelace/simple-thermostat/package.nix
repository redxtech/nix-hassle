{
  lib,
  buildLovelaceAsset,
  fetchurl,
}:

buildLovelaceAsset (finalAttrs: {
  pname = "simple-thermostat";
  version = "2.5.0";

  src = fetchurl {
    url = "https://github.com/nervetattoo/simple-thermostat/releases/download/v${finalAttrs.version}/simple-thermostat.js";
    hash = "sha256-mC7/6MsVrLkNgkls6VDAaCgHTzw5noYV+VOeCy6y+Xo=";
  };

  passthru = {
    minHomeAssistantVersion = "0.84.0";
  };

  meta = {
    description = "Different take on the thermostat card for Home Assistant";
    homepage = "https://github.com/nervetattoo/simple-thermostat";
    changelog = "https://github.com/nervetattoo/simple-thermostat/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
