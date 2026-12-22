{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
  pillow,
  pybase64,
  pycryptodome,
  python-miio,
  requests,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "PiotrMachowski";
  domain = "xiaomi_cloud_map_extractor";
  version = "2.2.5";

  src = fetchFromGitHub {
    owner = "PiotrMachowski";
    repo = "Home-Assistant-custom-components-Xiaomi-Cloud-Map-Extractor";
    tag = "v${finalAttrs.version}";
    hash = "sha256-On3Qa7CT5pDowCVT10Ry01TDynmy2cQtOcHGVv4FNYc=";
  };

  dependencies = [
    pillow
    pybase64
    pycryptodome
    python-miio
    requests
  ];

  meta = {
    description = "Home Assistant integration to extract and render live vacuum maps from Xiaomi Cloud";
    homepage = "https://github.com/PiotrMachowski/Home-Assistant-custom-components-Xiaomi-Cloud-Map-Extractor";
    changelog = "https://github.com/PiotrMachowski/Home-Assistant-custom-components-Xiaomi-Cloud-Map-Extractor/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
