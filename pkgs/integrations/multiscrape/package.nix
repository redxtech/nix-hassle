{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
  beautifulsoup4,
  lxml,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "danieldotnl";
  domain = "multiscrape";
  version = "9.2.1";

  src = fetchFromGitHub {
    owner = "danieldotnl";
    repo = "ha-multiscrape";
    tag = "v${finalAttrs.version}";
    hash = "sha256-Uo7fQPNX3nktnx9Uv0x4iidTg7wCcawWTtrAfIV+SRQ=";
  };

  dependencies = [
    beautifulsoup4
    lxml
  ];

  passthru = {
    minHomeAssistantVersion = "2023.8.0";
  };

  meta = {
    description = "Home Assistant custom component for scraping multiple values from HTML, XML, or JSON over HTTP with form-submit support";
    homepage = "https://github.com/danieldotnl/ha-multiscrape";
    changelog = "https://github.com/danieldotnl/ha-multiscrape/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
