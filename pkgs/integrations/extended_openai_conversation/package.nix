{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
  openai,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "jekalmin";
  domain = "extended_openai_conversation";
  version = "2.0.3";

  src = fetchFromGitHub {
    owner = "jekalmin";
    repo = "extended_openai_conversation";
    tag = finalAttrs.version;
    hash = "sha256-jGOL7CmdJzZ/5lW+9aMz5MkiHK8X/9wFYA6tacK1laI=";
  };

  dependencies = [
    openai
  ];

  passthru = {
    # requires openai>=3.10.0 which entered nixpkgs in the 2026.11 cycle
    minHomeAssistantVersion = "2026.11.0";
    requiredComponents = [
      "conversation"
      "energy"
      "history"
      "recorder"
      "rest"
      "scrape"
    ];
  };

  meta = {
    description = "Home Assistant custom conversation agent using OpenAI function calling to control devices";
    homepage = "https://github.com/jekalmin/extended_openai_conversation";
    changelog = "https://github.com/jekalmin/extended_openai_conversation/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
