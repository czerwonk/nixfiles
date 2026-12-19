{
  pkgs,
  lib,
  config,
  ...
}:

let
  cfg = config.programs.python;

in
{
  options = {
    # One environment per host: separate python3.withPackages environments collide in home.packages (bin/python3)
    programs.python.packages = lib.mkOption {
      type = lib.types.functionTo (lib.types.listOf lib.types.package);
      default = _: [ ];
      example = lib.literalExpression "ps: with ps; [ requests ]";
      description = "Python libraries for the python3 environment, merged from all modules setting it.";
    };
  };

  config = lib.mkIf (cfg.packages pkgs.python3.pkgs != [ ]) {
    home.packages = [
      (pkgs.python3.withPackages cfg.packages)
    ];
  };
}
