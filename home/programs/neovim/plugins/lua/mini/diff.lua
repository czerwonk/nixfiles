require('mini.diff').setup {
  view = {
    style = 'sign',
    signs = { add = '▎', change = '▎', delete = '' },
  },
}

vim.keymap.set('n', '<leader>go', function() MiniDiff.toggle_overlay() end, { desc = 'Toggle diff overlay' })

-- mini.diff compares with the git index, side-by-side diffs need the native jumps
vim.keymap.set('n', ']h', function()
  return vim.wo.diff and ']c' or "<Cmd>lua MiniDiff.goto_hunk('next')<CR>"
end, { expr = true, desc = 'Next hunk' })
vim.keymap.set('n', '[h', function()
  return vim.wo.diff and '[c' or "<Cmd>lua MiniDiff.goto_hunk('prev')<CR>"
end, { expr = true, desc = 'Previous hunk' })
