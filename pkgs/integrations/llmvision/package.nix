{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
  aiofile,
  aiosqlite,
  boto3,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "valentinfrlch";
  domain = "llmvision";
  version = "1.7.2";

  src = fetchFromGitHub {
    owner = "valentinfrlch";
    repo = "ha-llmvision";
    tag = "v${finalAttrs.version}";
    hash = "sha256-3OsqTkX+GBE6tS+14Lqq75PfKrtfiF6RGqpRgQUnwAI=";
  };

  dependencies = [
    aiofile
    aiosqlite
    boto3
  ];

  passthru = {
    # requires aiofile>=3.9.0 which entered nixpkgs in the 2026.8 cycle
    minHomeAssistantVersion = "2026.8.0";
    requiredComponents = [
      "http"
    ];
  };

  meta = {
    description = "Multimodal LLM image and video analysis integration for Home Assistant";
    homepage = "https://github.com/valentinfrlch/ha-llmvision";
    changelog = "https://github.com/valentinfrlch/ha-llmvision/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.asl20;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
