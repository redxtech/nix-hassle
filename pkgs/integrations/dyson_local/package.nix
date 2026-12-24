{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
  libdyson-neon,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "libdyson-wg";
  domain = "dyson_local";
  version = "1.5.7";

  src = fetchFromGitHub {
    owner = "libdyson-wg";
    repo = "ha-dyson";
    tag = "v${finalAttrs.version}";
    hash = "sha256-V5RCepikTDrjZwi6MfRislpV2F9jR1MqwWxTq0GPBp4=";
  };

  dependencies = [
    libdyson-neon
  ];

  passthru = {
    minHomeAssistantVersion = "2024.8.0";
    requiredComponents = [
      "mqtt"
      "zeroconf"
    ];
  };

  meta = {
    description = "Home Assistant custom integration for Wi-Fi connected Dyson devices";
    homepage = "https://github.com/libdyson-wg/ha-dyson";
    changelog = "https://github.com/libdyson-wg/ha-dyson/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
