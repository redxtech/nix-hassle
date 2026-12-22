{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
  tplinkrouterc6u,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "AlexandrErohin";
  domain = "tplink_router";
  version = "2.53.0";

  src = fetchFromGitHub {
    owner = "AlexandrErohin";
    repo = "home-assistant-tplink-router";
    tag = "v${finalAttrs.version}";
    hash = "sha256-pfglY23JdQTMCDfWZ5VMf4zCsQiPXj4JEXsLAiMvyt8=";
  };

  dependencies = [
    tplinkrouterc6u
  ];

  passthru = {
    minHomeAssistantVersion = "2026.9.0";
  };

  meta = {
    description = "Home Assistant component for TP-Link and Mercusys router administration with sensors, button reboot, switches, and device tracking";
    homepage = "https://github.com/AlexandrErohin/home-assistant-tplink-router";
    changelog = "https://github.com/AlexandrErohin/home-assistant-tplink-router/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
