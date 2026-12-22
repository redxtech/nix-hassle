{
  lib,
  buildLovelaceNpmPackage,
  fetchFromGitHub,
}:

buildLovelaceNpmPackage (finalAttrs: {
  pname = "lovelace-layout-card";
  version = "2.4.7";

  src = fetchFromGitHub {
    owner = "thomasloven";
    repo = "lovelace-layout-card";
    tag = "v${finalAttrs.version}";
    hash = "sha256-xni9cTgv5rdpr+Oo4Zh/d/2ERMiqDiTFGAiXEnigqjc=";
  };

  npmDepsHash = "sha256-Nmi51kCj/e9A0PmO/DIvOplgBnQzIEmCbuM5HjmdKGw=";

  entrypoint = "layout-card.js";
  bundlePath = "layout-card.js";

  # ignore legacy integer tags (for example "16") predating semver v2.x releases
  passthru.nixUpdateArgs = [
    "--version-regex"
    "v([0-9]+\\.[0-9]+\\.[0-9]+)"
  ];

  meta = {
    description = "Get more control over the placement of Lovelace cards";
    homepage = "https://github.com/thomasloven/lovelace-layout-card";
    changelog = "https://github.com/thomasloven/lovelace-layout-card/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
