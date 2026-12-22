{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
  aiofiles,
  asyncinotify,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "BJReplay";
  domain = "solcast_solar";
  version = "4.7.0";

  src = fetchFromGitHub {
    owner = "BJReplay";
    repo = "ha-solcast-solar";
    tag = "v${finalAttrs.version}";
    hash = "sha256-DHMhDNNeuYv+Z9qhtrL04z4/DcXyuQZ4ReuSsW3KPuo=";
  };

  dependencies = [
    aiofiles
    asyncinotify
  ];

  passthru = {
    minHomeAssistantVersion = "2025.3";
    requiredComponents = [
      "recorder"
    ];
  };

  meta = {
    description = "Solcast PV solar forecasting integration for Home Assistant";
    homepage = "https://github.com/BJReplay/ha-solcast-solar";
    changelog = "https://github.com/BJReplay/ha-solcast-solar/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.asl20;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
