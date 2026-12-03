{ pkgs, ... }:

{
  home.packages = [ pkgs.openspec ];

  home.sessionVariables.OPENSPEC_TELEMETRY = "0";
}
