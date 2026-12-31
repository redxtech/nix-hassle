{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "thomasloven";
  domain = "browser_mod";
  version = "3.6.1";

  src = fetchFromGitHub {
    owner = "thomasloven";
    repo = "hass-browser_mod";
    tag = "v${finalAttrs.version}";
    hash = "sha256-sYfQkrVyVtanKtoBitogb/BN3gwIUFCerj2ro9fUvJ4=";
  };

  passthru = {
    minHomeAssistantVersion = "2026.10.0.dev0";
    requiredComponents = [
      "frontend"
      "http"
      "lovelace"
      "panel_custom"
      "websocket_api"
    ];
  };

  meta = {
    description = "Home Assistant integration to turn your browser into a controllable entity and media player";
    homepage = "https://github.com/thomasloven/hass-browser_mod";
    changelog = "https://github.com/thomasloven/hass-browser_mod/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
