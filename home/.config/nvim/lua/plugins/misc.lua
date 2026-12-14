-- Plugins that need little or no configuration.

-- vim-swap: skip its default `gs` (swap-interactive) so `gs` belongs to
-- mini.surround without a timeoutlen wait. Keep g< / g> for single swaps.
vim.g.swap_no_default_key_mappings = 1

vim.pack.add {
  'https://github.com/tpope/vim-sleuth',
  'https://github.com/machakann/vim-swap',
}

vim.keymap.set('n', 'g<', '<Plug>(swap-prev)', { desc = 'Swap with previous item' })
vim.keymap.set('n', 'g>', '<Plug>(swap-next)', { desc = 'Swap with next item' })
