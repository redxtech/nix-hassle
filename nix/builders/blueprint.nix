{
  lib,
  stdenvNoCC,
}:

lib.extendMkDerivation {
  constructDrv = stdenvNoCC.mkDerivation;
  excludeDrvArgNames = [
    "blueprintPath"
  ];
  extendDrvArgs =
    finalAttrs:
    {
      blueprintPath ? null,
      ...
    }@args:
    let
      hasPatches = (args.patches or [ ]) != [ ] || (args.postPatch or "") != "";
      dontUnpack = args.dontUnpack or (!hasPatches);
      needsSingleFileUnpack = !dontUnpack && blueprintPath == null && !(args ? unpackPhase);
    in
    {
      # nixos derives the blueprint filename from baseNameOf the store path
      name = "${finalAttrs.pname}.yaml";

      inherit dontUnpack;
      dontConfigure = args.dontConfigure or true;
      dontBuild = args.dontBuild or true;

      installPhase =
        args.installPhase or (
          if dontUnpack then
            if blueprintPath != null then
              ''
                runHook preInstall
                install -Dm0644 "$src/${blueprintPath}" "$out"
                runHook postInstall
              ''
            else
              ''
                runHook preInstall
                if [ -d "$src" ]; then
                  echo "buildBlueprint: blueprintPath must be set when src is a directory" >&2
                  exit 1
                fi
                install -Dm0644 "$src" "$out"
                runHook postInstall
              ''
          else if blueprintPath != null then
            ''
              runHook preInstall
              install -Dm0644 "${blueprintPath}" "$out"
              runHook postInstall
            ''
          else
            ''
              runHook preInstall
              install -Dm0644 blueprint.yaml "$out"
              runHook postInstall
            ''
        );

      meta = {
        platforms = lib.platforms.all;
      }
      // (args.meta or { });
    }
    // lib.optionalAttrs needsSingleFileUnpack {
      unpackPhase = ''
        runHook preUnpack
        if [ -d "$src" ]; then
          echo "buildBlueprint: blueprintPath must be set when src is a directory" >&2
          exit 1
        fi
        cp -- "$src" blueprint.yaml
        sourceRoot=.
        runHook postUnpack
      '';
    };
}
