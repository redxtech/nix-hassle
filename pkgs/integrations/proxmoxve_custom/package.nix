{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
  proxmoxer,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "dougiteixeira";
  domain = "proxmoxve_custom";
  version = "6.2.0";

  src = fetchFromGitHub {
    owner = "dougiteixeira";
    repo = "proxmoxve";
    tag = finalAttrs.version;
    hash = "sha256-X5EkEzbNbaB2E1oyVQf/0E9WW0WCQj09bkjTup/ymY0=";
  };

  dependencies = [
    proxmoxer
  ];

  passthru = {
    minHomeAssistantVersion = "2026.8.0";
  };

  meta = {
    description = "Custom Home Assistant integration for monitoring and controlling Proxmox VE";
    homepage = "https://github.com/dougiteixeira/proxmoxve";
    changelog = "https://github.com/dougiteixeira/proxmoxve/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
