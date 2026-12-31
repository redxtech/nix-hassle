{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
  aioproxmox ? null,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "dougiteixeira";
  domain = "proxmoxve_custom";
  version = "7.0.1";

  src = fetchFromGitHub {
    owner = "dougiteixeira";
    repo = "proxmoxve";
    tag = finalAttrs.version;
    hash = "sha256-W1PWNFc1RLwBE35SdDjog1DKbDznZvSdLC8a9g6981Q=";
  };

  dependencies =
    assert lib.assertMsg (
      aioproxmox != null
    ) "proxmoxve_custom requires nixpkgs with python3Packages.aioproxmox";
    [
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
