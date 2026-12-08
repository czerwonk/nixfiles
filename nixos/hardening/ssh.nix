let
  algorithms = import ../../lib/ssh-algorithms.nix;
in
{
  # System-wide client policy, e.g. for root's outbound connections (ZFS replication).
  # Users' ~/.ssh/config takes precedence, so the user config in home/programs/ssh mirrors it.
  programs.ssh = {
    kexAlgorithms = algorithms.kexAlgorithms;
    hostKeyAlgorithms = algorithms.keyAlgorithms;
    pubkeyAcceptedKeyTypes = algorithms.keyAlgorithms;
  };
}
