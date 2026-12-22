{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "snarky-snark";
  domain = "var";
  version = "0.15.6";

  src = fetchFromGitHub {
    owner = "snarky-snark";
    repo = "home-assistant-variables";
    tag = "v${finalAttrs.version}";
    hash = "sha256-RF9aGSVZ/JZwAfioHFPxFut8U3RNAlk8Q6yumieY0FY=";
  };

  passthru = {
    minHomeAssistantVersion = "2021.5.1";
    requiredComponents = [
      "recorder"
    ];
  };

  meta = {
    description = "Custom Home Assistant component for declaring and setting generic variable entities dynamically";
    homepage = "https://github.com/snarky-snark/home-assistant-variables";
    changelog = "https://github.com/snarky-snark/home-assistant-variables/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.asl20;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
