let
  # A toolset (toolsets/) is a function `{ pkgs }: [ packages ]`.
  # Unstable packages come from `pkgs.unstable` (overlay), so every toolset takes the same argument.
  importToolsets =
    pkgs: toolsets: builtins.concatMap (toolset: import toolset { inherit pkgs; }) toolsets;
in
{
  inherit importToolsets;

  mkToolsetShell = pkgs: toolsets: pkgs.mkShell { packages = importToolsets pkgs toolsets; };

  readDirString =
    dir:
    let
      files = builtins.readDir dir;
      contents = map (file: builtins.readFile "${dir}/${file}") (builtins.attrNames files);
    in
    builtins.concatStringsSep "\n\n" contents;
}
