{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
  croniter,
  watchdog,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "custom-components";
  domain = "pyscript";
  version = "3.0.1";

  src = fetchFromGitHub {
    owner = "custom-components";
    repo = "pyscript";
    tag = finalAttrs.version;
    hash = "sha256-wnBgA18H+F0i0wy0KQm1Zhk/KHeu9lJZKs5iXj8Ey/Y=";
  };

  dependencies = [
    croniter
    watchdog
  ];

  meta = {
    description = "Home Assistant custom integration for writing automations and logic in Python";
    homepage = "https://github.com/custom-components/pyscript";
    changelog = "https://github.com/custom-components/pyscript/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.asl20;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
