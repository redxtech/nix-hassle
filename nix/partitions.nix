{
  partitionedAttrs = {
    devShells = "dev";
    formatter = "dev";
  };

  partitions.dev = {
    extraInputsFlake = ../dev;
    module = {
      imports = [ ../dev/flake-module.nix ];
    };
  };
}
