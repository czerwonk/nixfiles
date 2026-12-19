{ pkgs }:

{
  packages = with pkgs; [
    poppler-utils # pdfunite *.pdf output.pdf
    qpdf # find -name '*.pdf' | xargs -I {} qpdf --decrypt "{}" --replace-input
  ];
}
