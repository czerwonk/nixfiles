# Builds a load-env-<backend> loader from the shared contract in common.sh
# and the backend specific script.
{ pkgs, ... }:

{
  name,
  script,
  runtimeInputs ? [ ],
}:

pkgs.writeShellApplication {
  inherit name runtimeInputs;
  text = ''
    PROG=${name}
  ''
  + builtins.readFile ./common.sh
  + builtins.readFile script;
}
