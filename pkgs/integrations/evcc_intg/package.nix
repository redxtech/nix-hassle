{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "marq24";
  domain = "evcc_intg";
  version = "2027.1.0";

  src = fetchFromGitHub {
    owner = "marq24";
    repo = "ha-evcc";
    tag = finalAttrs.version;
    hash = "sha256-jed+rvLctTcb1PHM9/ywOz4ycyx0MHRKIyoSHn/5kkg=";
  };

  passthru = {
    minHomeAssistantVersion = "2026.9.0";
    requiredComponents = [
      "websocket_api"
    ];
  };

  meta = {
    description = "Home Assistant integration for evcc solar and electric vehicle charging";
    homepage = "https://github.com/marq24/ha-evcc";
    changelog = "https://github.com/marq24/ha-evcc/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.asl20;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
