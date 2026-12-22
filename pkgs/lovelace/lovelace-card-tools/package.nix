{
  lib,
  buildLovelaceNpmPackage,
  fetchFromGitHub,
}:

buildLovelaceNpmPackage (finalAttrs: {
  pname = "lovelace-card-tools";
  version = "11";

  src = fetchFromGitHub {
    owner = "thomasloven";
    repo = "lovelace-card-tools";
    tag = finalAttrs.version;
    hash = "sha256-QpRSD3aFT12/nGykMnRZt9aLCU1fJ3r+8WPE4681LbA=";
  };

  npmDepsHash = "sha256-hTk8d5sSUlaOWfJ/zh1dXj5gu4dlnMh/AgsVVQge2tE=";

  entrypoint = "card-tools.js";
  bundlePath = "card-tools.js";

  # webpack 4 requires the legacy openssl provider on modern nodejs
  NODE_OPTIONS = "--openssl-legacy-provider";

  meta = {
    description = "Collection of tools for other Lovelace plugins to use";
    homepage = "https://github.com/thomasloven/lovelace-card-tools";
    changelog = "https://github.com/thomasloven/lovelace-card-tools/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
