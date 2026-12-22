{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
  huawei-solar,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "wlcrs";
  domain = "huawei_solar";
  version = "2.3.4";

  src = fetchFromGitHub {
    owner = "wlcrs";
    repo = "huawei_solar";
    tag = finalAttrs.version;
    hash = "sha256-O3XhiKGWiC6MDxF+J7HXzc8yulKKASl01a6FPo42MwU=";
  };

  dependencies = [
    huawei-solar
  ];

  # upstream stores the integration at repository root (content_in_root: true); remove repo metadata copied into custom_components
  postInstall = ''
    rm -rf \
      "$out/custom_components/huawei_solar/.github" \
      "$out/custom_components/huawei_solar/.gitignore" \
      "$out/custom_components/huawei_solar/AI_POLICY.md" \
      "$out/custom_components/huawei_solar/crowdin.yml" \
      "$out/custom_components/huawei_solar/hacs.json" \
      "$out/custom_components/huawei_solar/images"
  '';

  passthru = {
    minHomeAssistantVersion = "2026.9.0";
    # supports optional RS485/Modbus RTU connections over USB serial adapters
    hassPermissions.serial = true;
  };

  meta = {
    description = "Home Assistant integration for Huawei Solar inverters via Modbus";
    homepage = "https://github.com/wlcrs/huawei_solar";
    changelog = "https://github.com/wlcrs/huawei_solar/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.agpl3Only;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
