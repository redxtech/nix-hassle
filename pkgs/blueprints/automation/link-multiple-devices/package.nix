{
  lib,
  buildBlueprint,
  fetchFromGitHub,
}:

buildBlueprint (finalAttrs: {
  pname = "link-multiple-devices";
  version = "20261017";

  src = fetchFromGitHub {
    owner = "luuquangvu";
    repo = "tutorials";
    tag = finalAttrs.version;
    hash = "sha256-xZqNVEzrThTAortJj6FJTSpaCQp5rlKC+yEC2OExA+Y=";
  };

  blueprintPath = "link_multiple_devices.yaml";

  meta = {
    description = "Home Assistant automation blueprint to synchronize on/off states across multiple devices";
    homepage = "https://github.com/luuquangvu/tutorials";
    changelog = "https://github.com/luuquangvu/tutorials/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
