{ pkgs }:

{
  packages = with pkgs; [
    bcc
    bpftrace
    dropwatch
    perf-tools
  ];
}
