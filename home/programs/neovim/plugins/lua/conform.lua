local conform = require('conform')
conform.setup {
  default_format_opts = {
    timeout_ms = 3000,
    async = false,
    quiet = false,
    lsp_format = 'fallback',
  },
  formatters_by_ft = {
    json = { 'prettierd' },
    lua = { 'stylua' },
    markdown = { 'prettierd' },
    nix = { 'nixfmt' },
    sh = { 'shfmt', 'trim_whitespace' },
    yaml = { 'prettierd' },
    zsh = { 'shfmt', 'trim_whitespace' },
    ['_'] = { 'trim_whitespace', lsp_format = 'first' },
  },
  formatters = {
    stylua = {
      prepend_args = {
        '--indent-type',
        'Spaces',
        '--indent-width',
        '2',
        '--quote-style',
        'AutoPreferSingle',
        '--call-parentheses',
        'NoSingleTable',
      },
    },
    shfmt = {
      prepend_args = {
        '--indent',
        '2',
        '--binary-next-line',
        '--keep-padding',
        '--space-redirects',
      },
    },
  },
}

local format_for_extensions = {
  'bash',
  'json',
  'nix',
  'sh',
  'yaml',
  'yml'
}
vim.api.nvim_create_autocmd('BufWritePre', {
  pattern = '*.' .. table.concat(format_for_extensions, ',*.'),
  callback = function(args)
    conform.format { bufnr = args.buf }
  end,
})

vim.keymap.set('n', '<leader>F', conform.format, { desc = 'Format' })
