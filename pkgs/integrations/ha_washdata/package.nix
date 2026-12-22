{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
  numpy,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "3dg1luk43";
  domain = "ha_washdata";
  version = "0.6.3";

  src = fetchFromGitHub {
    owner = "3dg1luk43";
    repo = "ha_washdata";
    tag = "v${finalAttrs.version}";
    hash = "sha256-6UTVrkhUz+8kg44XjM0tyib9q7ZmLK8TZUl2nIzlmNY=";
  };

  dependencies = [
    numpy
  ];

  passthru = {
    minHomeAssistantVersion = "2026.5.0";
    requiredComponents = [
      "http"
      "websocket_api"
    ];
  };

  meta = {
    description = "Home Assistant integration for smart-plug appliance monitoring, cycle detection, and time-remaining estimation";
    homepage = "https://github.com/3dg1luk43/ha_washdata";
    changelog = "https://github.com/3dg1luk43/ha_washdata/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.agpl3Plus;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
