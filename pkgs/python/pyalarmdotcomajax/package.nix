{
  lib,
  buildPythonPackage,
  fetchFromGitHub,
  setuptools,
  wheel,
  aiohttp,
  beautifulsoup4,
  python-dateutil,
  termcolor,
}:

buildPythonPackage (finalAttrs: {
  pname = "pyalarmdotcomajax";
  version = "0.5.13";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "pyalarmdotcom";
    repo = "pyalarmdotcomajax";
    tag = "v${finalAttrs.version}";
    hash = "sha256-Ok0oeXLI0/CKL2SpC3x/qKZe3hKoRVnojQgTrtHGM+o=";
  };

  build-system = [
    setuptools
    wheel
  ];

  dependencies = [
    aiohttp
    beautifulsoup4
    python-dateutil
    termcolor
  ];

  pythonImportsCheck = [
    "pyalarmdotcomajax"
  ];

  meta = {
    description = "Python interface for Alarm.com";
    homepage = "https://github.com/pyalarmdotcom/pyalarmdotcomajax";
    changelog = "https://github.com/pyalarmdotcom/pyalarmdotcomajax/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
