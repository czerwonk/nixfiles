{ pkgs }:

with pkgs;
[
  php86
  php86Packages.composer
  php86Packages.php-cs-fixer
  phpactor
]
