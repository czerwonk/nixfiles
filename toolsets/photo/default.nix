{ pkgs }:

{
  packages = with pkgs; [
    gphoto2
    exiftool
    cameractrls
  ];
}
