vim.o.timeout = true
vim.o.timeoutlen = 500
local wk = require('which-key')
wk.setup {
  preset = "modern",
  spec = {
    { "<leader>c", group = "Conflict" },
    { "<leader>f", group = "Find" },
    { "<leader>g", group = "Git" },
    { "<leader>m", group = "Marks" },
    { "<leader>q", group = "Quickfix" },
    { "<leader>r", group = "Refactoring" },
    { "<leader>x", group = "Diagnostics" },
  }
}
