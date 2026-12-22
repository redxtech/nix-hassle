{
  lib,
  buildPythonPackage,
  fetchFromGitHub,
  setuptools,
  requests,
  responses,
}:

buildPythonPackage {
  pname = "python-forecastio";
  version = "1.3.4-unstable-2018-03-17";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "ZeevG";
    repo = "python-forecast.io";
    rev = "17bc91b6672b651db013adfae9d4584db56ef49a";
    hash = "sha256-ZINFP7vgyW53bgqpHabBJAKBqY5tHzTBrSoVl9hrmh0=";
  };

  build-system = [
    setuptools
  ];

  dependencies = [
    requests
    responses
  ];

  pythonImportsCheck = [
    "forecastio"
  ];

  # upstream commit after 1.4.0 is untagged
  passthru.nixUpdateArgs = [ "--version=branch" ];

  meta = {
    description = "Thin Python wrapper for the Dark Sky (formerly Forecast.io) weather API";
    homepage = "https://github.com/ZeevG/python-forecast.io";
    changelog = "https://github.com/ZeevG/python-forecast.io/commits/master";
    license = lib.licenses.bsd2;
    maintainers = [ lib.maintainers.redxtech ];
  };
}
