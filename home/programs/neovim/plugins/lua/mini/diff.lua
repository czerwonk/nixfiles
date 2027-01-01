local mini_diff = require('mini.diff')
mini_diff.setup {
  view = {
    style = 'sign',
    signs = { add = '▎', change = '▎', delete = '' },
  },
}

vim.keymap.set('n', '<leader>go', function() mini_diff.toggle_overlay() end, { desc = 'Toggle diff overlay' })

-- mini.diff compares with the git index, side-by-side diffs need the native jumps
local function goto_hunk(direction, native_key)
  if vim.wo.diff then
    vim.cmd.normal({ vim.v.count1 .. native_key, bang = true })
  else
    mini_diff.goto_hunk(direction)
  end
end

vim.keymap.set('n', ']h', function() goto_hunk('next', ']c') end, { desc = 'Next hunk' })
vim.keymap.set('n', '[h', function() goto_hunk('prev', '[c') end, { desc = 'Previous hunk' })
