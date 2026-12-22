{
  lib,
  buildBlueprint,
  fetchFromGitHub,
}:

buildBlueprint (finalAttrs: {
  pname = "camera-snapshot-llm";
  version = "20261017";

  src = fetchFromGitHub {
    owner = "luuquangvu";
    repo = "tutorials";
    tag = finalAttrs.version;
    hash = "sha256-xZqNVEzrThTAortJj6FJTSpaCQp5rlKC+yEC2OExA+Y=";
  };

  blueprintPath = "camera_snapshot_full_llm.yaml";

  meta = {
    description = "Home Assistant script blueprint to capture camera snapshots or record videos for Voice Assistant";
    homepage = "https://github.com/luuquangvu/tutorials";
    changelog = "https://github.com/luuquangvu/tutorials/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
