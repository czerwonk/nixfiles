let
  # A toolset (toolsets/) is a function `{ pkgs }: { packages = [ … ]; python = ps: [ … ]; }`, `python` optional.
  # Python libraries belong in `python`, not `packages`: every host and shell gets one python3 environment
  # (programs.python), so all toolsets share the same Python version.
  # Unstable packages come from `pkgs.unstable` (overlay), so every toolset takes the same argument.
  importToolset =
    pkgs: path:
    let
      toolset = import path { inherit pkgs; };
      # a misspelled optional attribute would otherwise be dropped silently
      unknown = builtins.attrNames (
        builtins.removeAttrs toolset [
          "packages"
          "python"
        ]
      );
    in
    if unknown != [ ] then
      throw "toolset ${toString path}: unknown attributes ${builtins.concatStringsSep ", " unknown}"
    else
      { python = _: [ ]; } // toolset;

  importToolsets = pkgs: toolsets: map (importToolset pkgs) toolsets;

  toolsetPackages = pkgs: toolsets: builtins.concatMap (t: t.packages) (importToolsets pkgs toolsets);

  toolsetPython =
    pkgs: toolsets: ps:
    builtins.concatMap (t: t.python ps) (importToolsets pkgs toolsets);
in
{
  inherit toolsetPackages toolsetPython;

  mkToolsetShell =
    pkgs: toolsets:
    let
      python = toolsetPython pkgs toolsets;
      pythonEnv = pkgs.lib.optional (python pkgs.python3.pkgs != [ ]) (pkgs.python3.withPackages python);
    in
    pkgs.mkShell { packages = pythonEnv ++ toolsetPackages pkgs toolsets; };

  readDirString =
    dir:
    let
      files = builtins.readDir dir;
      contents = map (file: builtins.readFile "${dir}/${file}") (builtins.attrNames files);
    in
    builtins.concatStringsSep "\n\n" contents;
}
