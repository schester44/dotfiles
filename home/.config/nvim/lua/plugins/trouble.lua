if vim.g.vscode then
  return
end

vim.pack.add {
  'https://github.com/folke/trouble.nvim',
}

require('trouble').setup {}

vim.keymap.set('n', '<leader>dw', '<cmd>Trouble diagnostics toggle<cr>', { desc = 'All Diagnostics (Trouble)' })
vim.keymap.set('n', '<leader>dx', '<cmd>Trouble diagnostics toggle filter.buf=0<cr>', { desc = 'Buffer Diagnostics (Trouble)' })
vim.keymap.set('n', '<leader>dl', '<cmd>Trouble loclist toggle<cr>', { desc = 'Location List (Trouble)' })
vim.keymap.set('n', '<leader>dq', '<cmd>Trouble qflist toggle<cr>', { desc = 'Quickfix List (Trouble)' })
