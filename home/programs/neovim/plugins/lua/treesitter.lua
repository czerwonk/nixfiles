vim.filetype.add { extension = { j2 = 'jinja' } }

vim.api.nvim_create_autocmd('FileType', {
  pattern = '*',
  callback = function(ev)
    pcall(vim.treesitter.start, ev.buf)
  end,
})

vim.api.nvim_create_autocmd('FileType', {
  pattern = '*',
  callback = function(ev)
    local lang = vim.treesitter.language.get_lang(ev.match)
    if lang and vim.treesitter.language.add(lang) and vim.treesitter.query.get(lang, 'indents') then
      vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end
  end,
})

vim.keymap.set('n', '<C-space>', function()
  if vim.treesitter.get_parser(nil, nil, { error = false }) then
    vim.treesitter.select('parent', vim.v.count1)
  end
end, { desc = 'Begin treesitter selection' })

vim.keymap.set({ 'x', 'o' }, '<C-space>', function()
  if vim.treesitter.get_parser(nil, nil, { error = false }) then
    vim.treesitter.select('parent', vim.v.count1)
  else
    vim.lsp.buf.selection_range(vim.v.count1)
  end
end, { desc = 'Expand treesitter selection' })

vim.keymap.set({ 'x', 'o' }, '<bs>', function()
  if vim.treesitter.get_parser(nil, nil, { error = false }) then
    vim.treesitter.select('child', vim.v.count1)
  else
    vim.lsp.buf.selection_range(-vim.v.count1)
  end
end, { desc = 'Shrink treesitter selection' })
