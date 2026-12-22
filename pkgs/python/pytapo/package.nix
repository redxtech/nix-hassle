{
  lib,
  buildPythonPackage,
  fetchFromGitHub,
  setuptools,
  aiofiles,
  pycryptodome,
  python-kasa,
  requests,
  rtp,
  urllib3,
}:

buildPythonPackage (finalAttrs: {
  pname = "pytapo";
  version = "3.4.46";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "JurajNyiri";
    repo = "pytapo";
    tag = finalAttrs.version;
    hash = "sha256-OkIX515eT0IKlhIB3Kuu4XV5R6Gfe12eYBq0rd5lyh4=";
  };

  build-system = [
    setuptools
  ];

  dependencies = [
    aiofiles
    pycryptodome
    python-kasa
    requests
    rtp
    urllib3
  ];

  pythonImportsCheck = [
    "pytapo"
  ];

  # tests require actual hardware
  doCheck = false;

  meta = {
    description = "Python library for communication with Tapo Cameras";
    homepage = "https://github.com/JurajNyiri/pytapo";
    changelog = "https://github.com/JurajNyiri/pytapo/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
