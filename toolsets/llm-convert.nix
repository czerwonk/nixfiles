{ pkgs }:

{
  python =
    ps: with ps; [
      gguf
      huggingface-hub
      llama-cpp-python
      torch
      transformers
    ];
}
