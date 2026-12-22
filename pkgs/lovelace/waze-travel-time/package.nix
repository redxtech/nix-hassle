{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "waze-travel-time";
  version = "0-unstable-2020-05-15";

  src = fetchFromGitHub {
    owner = "r-renato";
    repo = "ha-card-waze-travel-time";
    rev = "038f2a836f9e002416e8d0fb674de932d1072c3c";
    hash = "sha256-7yyuWKtDQ/vM53S3p1TvLgAJe7w1xrVUoHNBkjHtX+I=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    mkdir -p "$out"
    cp -r dist/. "$out/"

    runHook postInstall
  '';

  passthru = {
    entrypoint = "ha-card-${finalAttrs.pname}.js";
    nixUpdateArgs = [ "--version=branch" ];
  };

  meta = {
    description = "Home Assistant Lovelace card for Waze Travel Time Sensor";
    homepage = "https://github.com/r-renato/ha-card-waze-travel-time";
    changelog = "https://github.com/r-renato/ha-card-waze-travel-time/commits/master";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
    platforms = lib.platforms.all;
  };
})
