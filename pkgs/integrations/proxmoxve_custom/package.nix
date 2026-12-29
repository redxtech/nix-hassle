{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
  aioproxmox,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "dougiteixeira";
  domain = "proxmoxve_custom";
  version = "7.0.0";

  src = fetchFromGitHub {
    owner = "dougiteixeira";
    repo = "proxmoxve";
    tag = finalAttrs.version;
    hash = "sha256-lKMr79oZ9oUUB5558BK3Mvd7aZYxlJJn6vVy7xRD1vE=";
  };

  dependencies = [
    aioproxmox
  ];

  passthru = {
    minHomeAssistantVersion = "2026.12.1";
  };

  meta = {
    description = "Custom Home Assistant integration for monitoring and controlling Proxmox VE";
    homepage = "https://github.com/dougiteixeira/proxmoxve";
    changelog = "https://github.com/dougiteixeira/proxmoxve/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
