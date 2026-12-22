{
  lib,
  stdenvNoCC,
}:

lib.extendMkDerivation {
  constructDrv = stdenvNoCC.mkDerivation;
  excludeDrvArgNames = [
    "entrypoint"
    "passthru"
  ];
  extendDrvArgs =
    finalAttrs:
    {
      entrypoint ? "${finalAttrs.pname}.js",
      ...
    }@args:
    {
      dontUnpack = args.dontUnpack or true;
      dontConfigure = args.dontConfigure or true;
      dontBuild = args.dontBuild or true;

      installPhase =
        args.installPhase or ''
          runHook preInstall
          install -Dm0644 "$src" "$out/${entrypoint}"
          runHook postInstall
        '';

      passthru = {
        inherit entrypoint;
      }
      // (args.passthru or { });

      meta = {
        platforms = lib.platforms.all;
      }
      // (args.meta or { });
    };
}
