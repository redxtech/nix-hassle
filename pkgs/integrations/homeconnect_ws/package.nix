{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
  homeconnect-websocket,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "chris-mc1";
  domain = "homeconnect_ws";
  version = "1.0.7";

  src = fetchFromGitHub {
    owner = "chris-mc1";
    repo = "homeconnect_local_hass";
    tag = finalAttrs.version;
    hash = "sha256-joG/iiPfiYIm2WvgcAZ4xItJOZvX0HT42DhUDkt5jtE=";
  };

  # upstream git tag leaves version as 0.0.0 and stamps it only in the HACS zip release asset
  postPatch = ''
    substituteInPlace custom_components/homeconnect_ws/manifest.json \
      --replace-fail '"version": "0.0.0"' '"version": "${finalAttrs.version}"'
  '';

  dependencies = [
    homeconnect-websocket
  ];

  passthru = {
    minHomeAssistantVersion = "2026.4.0";
  };

  meta = {
    description = "Home Connect integration for Home Assistant using direct communication over the local network";
    homepage = "https://github.com/chris-mc1/homeconnect_local_hass";
    changelog = "https://github.com/chris-mc1/homeconnect_local_hass/releases/tag/${finalAttrs.src.tag}";
    # integration is MIT-licensed, but runtime dependency homeconnect-websocket declares no license
    license = [
      lib.licenses.mit
      lib.licenses.unfree
    ];
    maintainers = [ lib.maintainers.redxtech ];
  };
})
