{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
  tinytuya,
  tuya-device-sharing-sdk,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "make-all";
  domain = "tuya_local";
  version = "2026.12.0";

  src = fetchFromGitHub {
    owner = "make-all";
    repo = "tuya-local";
    tag = finalAttrs.version;
    hash = "sha256-wvZFAoZtCWfIHI9uMy+pj44j9ZVbWtynAOMCFQEWSq0=";
  };

  dependencies = [
    tinytuya
    tuya-device-sharing-sdk
  ];

  # upstream pins tinytuya==1.22.0, nixpkgs ships 1.21.2
  ignoreVersionRequirement = [
    "tinytuya"
  ];

  passthru = {
    minHomeAssistantVersion = "2026.11.0";
    hassPermissions.firewallUDPPorts = [
      6666
      6667
      7000
    ];
  };

  meta = {
    description = "Local support for Tuya devices in Home Assistant";
    homepage = "https://github.com/make-all/tuya-local";
    changelog = "https://github.com/make-all/tuya-local/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
