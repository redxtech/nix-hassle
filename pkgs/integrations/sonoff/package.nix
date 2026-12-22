{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "AlexxIT";
  domain = "sonoff";
  version = "3.13.3";

  src = fetchFromGitHub {
    owner = "AlexxIT";
    repo = "SonoffLAN";
    tag = "v${finalAttrs.version}";
    hash = "sha256-W0IdhnEVLkElp5thBwhOvCEdETQQKgPgpgA0/wUbeoc=";
  };

  passthru = {
    minHomeAssistantVersion = "2023.2.0";
    requiredComponents = [
      "http"
      "zeroconf"
    ];
  };

  meta = {
    description = "Control Sonoff devices with eWeLink firmware over LAN and Cloud from Home Assistant";
    homepage = "https://github.com/AlexxIT/SonoffLAN";
    changelog = "https://github.com/AlexxIT/SonoffLAN/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
