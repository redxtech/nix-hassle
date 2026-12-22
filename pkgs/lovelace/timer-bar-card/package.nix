{
  lib,
  buildLovelaceAsset,
  fetchurl,
}:

buildLovelaceAsset (finalAttrs: {
  pname = "timer-bar-card";
  version = "1.32.0";

  src = fetchurl {
    url = "https://github.com/rianadon/timer-bar-card/releases/download/v${finalAttrs.version}/timer-bar-card.js";
    hash = "sha256-ze9eJZVK/oWcp1Ce3YYUZz6CoaSaqSpmtyXApu6tzPU=";
  };

  meta = {
    description = "Progress bar display for Home Assistant timers";
    homepage = "https://github.com/rianadon/timer-bar-card";
    changelog = "https://github.com/rianadon/timer-bar-card/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.asl20;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
