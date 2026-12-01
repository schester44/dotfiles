vim.pack.add {
  'https://github.com/nanozuki/tabby.nvim',
}

require('tabby').setup {
  preset = 'tab_only',
}

local set = vim.api.nvim_set_keymap

set('n', '<leader>tc', ':tabclose<CR>', { noremap = true, desc = "Close tab" })
