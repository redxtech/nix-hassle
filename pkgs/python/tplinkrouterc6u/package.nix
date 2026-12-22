{
  lib,
  buildPythonPackage,
  fetchFromGitHub,
  setuptools,
  macaddress,
  pycryptodome,
  requests,
  pytestCheckHook,
}:

buildPythonPackage (finalAttrs: {
  pname = "tplinkrouterc6u";
  version = "5.47.0";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "AlexandrErohin";
    repo = "TP-Link-Archer-C6U";
    tag = "v${finalAttrs.version}";
    hash = "sha256-UA/rXqpPxtV+PsEJD9ilEWOUtcdyfl8/MynrBDz6VoI=";
  };

  build-system = [
    setuptools
  ];

  dependencies = [
    macaddress
    pycryptodome
    requests
  ];

  nativeCheckInputs = [
    pytestCheckHook
  ];

  pythonImportsCheck = [
    "tplinkrouterc6u"
  ];

  meta = {
    description = "Python API client for TP-Link and Mercusys routers";
    homepage = "https://github.com/AlexandrErohin/TP-Link-Archer-C6U";
    changelog = "https://github.com/AlexandrErohin/TP-Link-Archer-C6U/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.gpl3Plus;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
