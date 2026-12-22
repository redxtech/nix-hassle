{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "custom-components";
  domain = "remote_homeassistant";
  version = "4.7.1";

  src = fetchFromGitHub {
    owner = "custom-components";
    repo = "remote_homeassistant";
    tag = finalAttrs.version;
    hash = "sha256-slpD/YKsVi1joGzYRXdSfRj9HSJEo2sRRB49KN2Hdnk=";
  };

  passthru = {
    minHomeAssistantVersion = "2024.12.0";
    requiredComponents = [
      "http"
    ];
  };

  meta = {
    description = "Custom component to link multiple Home Assistant instances together";
    homepage = "https://github.com/custom-components/remote_homeassistant";
    changelog = "https://github.com/custom-components/remote_homeassistant/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.asl20;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
