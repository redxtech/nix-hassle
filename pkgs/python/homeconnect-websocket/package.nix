{
  lib,
  buildPythonPackage,
  fetchFromGitHub,
  setuptools,
  aiohttp,
  json-repair,
  pycryptodome,
  xmltodict,
  pytest-asyncio,
  pytestCheckHook,
}:

buildPythonPackage (finalAttrs: {
  pname = "homeconnect-websocket";
  version = "1.5.8";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "chris-mc1";
    repo = "homeconnect_websocket";
    tag = finalAttrs.version;
    hash = "sha256-BZ4EWveGa93DekZtV/jVflCV1NuCI/y3ojRzzjaGx+I=";
  };

  # upstream uses versioningit to derive the version from git tags
  postPatch = ''
    substituteInPlace pyproject.toml \
      --replace-fail 'requires = ["setuptools", "versioningit"]' 'requires = ["setuptools"]' \
      --replace-fail 'dynamic = ["version"]' 'version = "${finalAttrs.version}"'
  '';

  build-system = [
    setuptools
  ];

  dependencies = [
    aiohttp
    json-repair
    pycryptodome
    xmltodict
  ];

  nativeCheckInputs = [
    pytest-asyncio
    pytestCheckHook
  ];

  # tests bind privileged ports 80 and 443
  disabledTestPaths = [
    "tests/test_session.py"
    "tests/test_socket.py"
  ];

  pythonImportsCheck = [
    "homeconnect_websocket"
  ];

  meta = {
    description = "Python library for controlling Home Connect appliances over a local WebSocket connection";
    homepage = "https://github.com/chris-mc1/homeconnect_websocket";
    changelog = "https://github.com/chris-mc1/homeconnect_websocket/releases/tag/${finalAttrs.src.tag}";
    # upstream repository and PyPI package declare no license
    license = lib.licenses.unfree;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
