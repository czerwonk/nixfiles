{ pkgs }:

{
  packages = with pkgs; [
    testdisk # contains photorec
    jdupes
  ];
}
