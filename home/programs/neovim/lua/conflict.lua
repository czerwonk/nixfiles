-- works on the conflict markers, so it behaves the same in a normal buffer and in the mergetool

-- returns the line numbers of the markers around the cursor
local function find_conflict()
  local first = vim.fn.search('^<<<<<<< ', 'bcnW')
  if first == 0 then
    return nil
  end

  local markers = { ours = first }
  for i, line in ipairs(vim.api.nvim_buf_get_lines(0, first, -1, false)) do
    local lnum = first + i
    if not markers.theirs and not markers.base and (line == '|||||||' or vim.startswith(line, '||||||| ')) then
      markers.base = lnum
    elseif not markers.theirs and line == '=======' then
      markers.theirs = lnum
    elseif line:match('^>>>>>>> ') then
      markers.last = lnum
      break
    end
  end

  if markers.theirs and markers.last and vim.fn.line('.') <= markers.last then
    return markers
  end
end

local function resolve(...)
  local markers = find_conflict()
  if not markers then
    vim.notify('No conflict under cursor', vim.log.levels.WARN)
    return
  end

  local section_end = {
    ours = markers.base or markers.theirs,
    base = markers.theirs,
    theirs = markers.last,
  }
  local lines = {}
  for _, side in ipairs({ ... }) do
    if not markers[side] then
      vim.notify('Conflict has no ' .. side .. ' section', vim.log.levels.WARN)
      return
    end
    vim.list_extend(lines, vim.api.nvim_buf_get_lines(0, markers[side], section_end[side] - 1, false))
  end
  vim.api.nvim_buf_set_lines(0, markers.ours - 1, markers.last, false, lines)
end

vim.keymap.set('n', '<leader>co', function() resolve('ours') end, { desc = 'Take OURS' })
vim.keymap.set('n', '<leader>ct', function() resolve('theirs') end, { desc = 'Take THEIRS' })
vim.keymap.set('n', '<leader>cb', function() resolve('base') end, { desc = 'Take BASE' })
vim.keymap.set('n', '<leader>ca', function() resolve('ours', 'theirs') end, { desc = 'Take both (ours first)' })
