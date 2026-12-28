{
  lib,
  buildLovelaceNpmPackage,
  fetchFromGitHub,
}:

buildLovelaceNpmPackage (finalAttrs: {
  pname = "calendar-card-pro";
  version = "7.2.0";

  src = fetchFromGitHub {
    owner = "alexpfau";
    repo = "calendar-card-pro";
    tag = "v${finalAttrs.version}";
    hash = "sha256-HLNrIfByQLfI++KbxEoCYo+dlkPKXxZN/mjwQQXcLLk=";
  };

  npmDepsHash = "sha256-/9ncAeB64su+YBcH8yr9pWk61QTOlyLze137//oXkd4=";

  # keep generic runtime chunks (editor.js, todos.js) scoped to avoid buildEnv collisions
  entrypoint = "calendar-card-pro/calendar-card-pro.js";

  installPhase = ''
    runHook preInstall

    install -Dm0644 dist/*.js -t "$out/calendar-card-pro"

    runHook postInstall
  '';

  meta = {
    description = "Customizable calendar card for Home Assistant";
    homepage = "https://github.com/alexpfau/calendar-card-pro";
    changelog = "https://github.com/alexpfau/calendar-card-pro/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
