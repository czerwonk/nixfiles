vim.keymap.set('n', 'Y', 'yy', { desc = 'Yank line' })
vim.keymap.set({'n', 'v'}, '<leader>y', [["+y]], { desc = 'Yank to clipbaord' })
vim.keymap.set('n', '<leader>Y', [["+Y]], { desc = 'Yank line to clipbaord' })

vim.keymap.set('n', '<C-d>', '<C-d>zz', { desc = 'Scroll down' }) -- reposition after scrolling down
vim.keymap.set('n', '<C-u>', '<C-u>zz', { desc = 'Scroll up' }) -- reposition after scrolling up
vim.keymap.set('n', 'n', 'nzzzv') -- reposition after junp to match
vim.keymap.set('n', 'N', 'Nzzzv') -- reposition after junp to match


vim.keymap.set('v', 'J', ":m '>+1<CR>gv=gv", { desc = 'Move down' })
vim.keymap.set('v', 'K', ":m '<-2<CR>gv=gv", { desc = 'Move up'})
vim.keymap.set('n', '<c-b>', '<cmd>bnext<CR>', { desc = 'Switch to next buffer' })

vim.keymap.set("n", "<leader>co", ":diffget LOCAL<CR>", { desc = "Get OUR changes" })
vim.keymap.set("n", "<leader>ct", ":diffget REMOTE<CR>", { desc = "Get THEIR changes" })
vim.keymap.set("n", "<leader>cb", ":diffget BASE<CR>", { desc = "Get BASE changes" })

vim.keymap.set('v', 'u', '<nop>', { desc = 'Disabled to prevent accidental lowercase, use gu instead' })
vim.keymap.set('v', 'U', '<nop>', { desc = 'Disabled to prevent accidental uppercase, use gU instead' })

vim.keymap.set('n', '<Esc>', function()
  vim.api.nvim_buf_clear_namespace(0, vim.api.nvim_create_namespace('nvim.multicursor'), 0, -1)
  vim.cmd.nohlsearch()
end, { desc = 'Clear multicursors and search highlight' })
