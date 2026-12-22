{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "marq24";
  domain = "evcc_intg";
  version = "2026.12.5";

  src = fetchFromGitHub {
    owner = "marq24";
    repo = "ha-evcc";
    tag = finalAttrs.version;
    hash = "sha256-ecIZZkIY9geqMfOMgFV+8E3u82E7u2oqTiuQJG1BfR0=";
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
