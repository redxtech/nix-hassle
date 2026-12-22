{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "AlexxIT";
  domain = "webrtc";
  version = "3.7.1";

  src = fetchFromGitHub {
    owner = "AlexxIT";
    repo = "WebRTC";
    tag = "v${finalAttrs.version}";
    hash = "sha256-O7bRCfRq8ox3qEOOcgE+1+oeo7N7T72VndzYgxgKVBU=";
  };

  passthru = {
    minHomeAssistantVersion = "2023.2.0";
    requiredComponents = [
      "http"
      "lovelace"
    ];
  };

  meta = {
    description = "Home Assistant integration and dashboard card for low-latency camera streaming powered by go2rtc";
    homepage = "https://github.com/AlexxIT/WebRTC";
    changelog = "https://github.com/AlexxIT/WebRTC/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
