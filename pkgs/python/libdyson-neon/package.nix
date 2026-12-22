{
  lib,
  buildPythonPackage,
  fetchFromGitHub,
  setuptools,
  attrs,
  cryptography,
  paho-mqtt,
  requests,
  zeroconf,
  pytestCheckHook,
}:

buildPythonPackage (finalAttrs: {
  pname = "libdyson-neon";
  version = "1.6.0";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "libdyson-wg";
    repo = "libdyson-neon";
    tag = "v${finalAttrs.version}";
    hash = "sha256-pGDUglM3Rmd/Rn0ZlsSYiS1GyZMFBHtSY8EfLy6MLdc=";
  };

  build-system = [
    setuptools
  ];

  dependencies = [
    attrs
    cryptography
    paho-mqtt
    requests
    zeroconf
  ];

  nativeCheckInputs = [
    pytestCheckHook
  ];

  pythonImportsCheck = [
    "libdyson"
  ];

  meta = {
    description = "Python library for communicating with Dyson devices";
    homepage = "https://github.com/libdyson-wg/libdyson-neon";
    changelog = "https://github.com/libdyson-wg/libdyson-neon/releases/tag/${finalAttrs.src.tag}";
    # repository LICENSE file is Apache-2.0 while setup.cfg lists MIT
    license = lib.licenses.asl20;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
