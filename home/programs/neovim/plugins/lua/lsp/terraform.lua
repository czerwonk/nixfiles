vim.lsp.config['terraformls'] = {
  cmd = { 'terraform-ls', 'serve' },
  filetypes = { 'terraform', 'terraform-vars' },
  root_markers = { '.terraform', '.git' },
  init_options = { terraform = { path = vim.fn.exepath('tofu') } },
}
vim.lsp.enable('terraformls')
