{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lovelace-state-switch";
  version = "1.9.6";

  src = fetchFromGitHub {
    owner = "thomasloven";
    repo = "lovelace-state-switch";
    tag = finalAttrs.version;
    hash = "sha256-wxroVhO8yMVFBghDt8d5fSYg1KF/Vy9vUz/YwW3eU3s=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    install -Dm0444 state-switch.js "$out/state-switch.js"
    install -Dm0444 LICENSE.txt "$out/share/doc/${finalAttrs.pname}/LICENSE"

    runHook postInstall
  '';

  passthru = {
    entrypoint = "state-switch.js";
    # ignore legacy integer tags from 2020 (such as 8) that sort above semver 1.x releases
    nixUpdateArgs = [
      "--version-regex"
      "^([0-9]+\\.[0-9]+\\.[0-9]+)$"
    ];
  };

  meta = {
    description = "Dynamically replace Lovelace cards depending on occasion";
    homepage = "https://github.com/thomasloven/lovelace-state-switch";
    changelog = "https://github.com/thomasloven/lovelace-state-switch/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
    platforms = lib.platforms.all;
  };
})
