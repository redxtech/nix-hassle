{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
  bleak,
  paho-mqtt,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "krahabb";
  domain = "meross_lan";
  version = "6.0.4";

  src = fetchFromGitHub {
    owner = "krahabb";
    repo = "meross_lan";
    tag = "v${finalAttrs.version}";
    hash = "sha256-UoTCMOmX++vf57ormdnWDcCKfz7oET0TimeP1wNbvAI=";
  };

  dependencies = [
    bleak
    paho-mqtt
  ];

  passthru = {
    minHomeAssistantVersion = "2024.5.0b0";
    hassPermissions.bluetooth = true;
  };

  meta = {
    description = "Home Assistant integration for Meross devices over local HTTP, MQTT, and Bluetooth";
    homepage = "https://github.com/krahabb/meross_lan";
    changelog = "https://github.com/krahabb/meross_lan/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
