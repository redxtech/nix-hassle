{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
  pyroute2,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "mudape";
  domain = "iphonedetect";
  version = "2.5.0";

  src = fetchFromGitHub {
    owner = "mudape";
    repo = "iphonedetect";
    tag = finalAttrs.version;
    hash = "sha256-62xFi18LjnWTZ2OknJKJVR4mnLXBWInGS1MPMsYHr4Q=";
  };

  dependencies = [
    pyroute2
  ];

  # upstream pins pyroute2==0.9.6, nixpkgs ships 0.9.7
  ignoreVersionRequirement = [
    "pyroute2"
  ];

  passthru = {
    minHomeAssistantVersion = "2026.7.0";
    requiredComponents = [
      "network"
    ];
  };

  meta = {
    description = "Custom component for Home Assistant to detect iPhones connected to local LAN even in deep sleep";
    homepage = "https://github.com/mudape/iphonedetect";
    changelog = "https://github.com/mudape/iphonedetect/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
