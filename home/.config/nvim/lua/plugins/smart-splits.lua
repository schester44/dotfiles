vim.pack.add {
  'https://github.com/mrjones2014/smart-splits.nvim',
  'https://github.com/smart-splits-nvim/backend-wezterm',
}

-- Rex (superlogical.com/rex): at nvim's edge, move focus to the Rex pane
-- beside it with `rex focus <direction>`. Rex's own ctrl+hjkl binding hands
-- the key to nvim when nvim is in the foreground (~/.config/rex/init.lua).
-- No `resize`: Rex resizes by border ratio, so alt+hjkl stays inside nvim.
local rex_backend = {
  name = 'rex',
  protocol_version = '^3.0.0',
  detect = function()
    return vim.env.TERM_PROGRAM == 'rex' and vim.env.REX_BLOCK ~= nil
  end,
  move = function(direction, opts)
    local rex = vim.env.REX_BIN_DIR and (vim.env.REX_BIN_DIR .. '/rex') or 'rex'
    local cmd = { rex, 'focus', direction }
    if opts and opts.at_edge == 'wrap' then
      table.insert(cmd, '--wrap')
    end
    return vim.system(cmd, { text = true }):wait(1000).code == 0
  end,
}

require('smart-splits').setup({
  mux = { backend = { rex_backend, 'smart-splits-backend-wezterm' } },
})

-- these keymaps will also accept a range,
-- for example `10<A-h>` will `resize_left` by `(10 * config.default_amount)`

-- Alt+hjkl matches the wezterm backend plugin, which forwards META+hjkl to nvim.
-- Rift takes Alt+hjkl on macOS, so press Ctrl+Shift+hjkl instead: Rex and
-- WezTerm turn it into Alt+hjkl for nvim (rex/init.lua, wezterm/keymaps/init.lua).
vim.keymap.set('n', '<A-h>', require('smart-splits').resize_left)
vim.keymap.set('n', '<A-j>', require('smart-splits').resize_down)
vim.keymap.set('n', '<A-k>', require('smart-splits').resize_up)
vim.keymap.set('n', '<A-l>', require('smart-splits').resize_right)

vim.keymap.set('n', '<C-h>', require('smart-splits').move_cursor_left)
vim.keymap.set('n', '<C-j>', require('smart-splits').move_cursor_down)
vim.keymap.set('n', '<C-k>', require('smart-splits').move_cursor_up)
vim.keymap.set('n', '<C-l>', require('smart-splits').move_cursor_right)

vim.keymap.set('n', '<leader>bsh', require('smart-splits').swap_buf_left)
vim.keymap.set('n', '<leader>bsj', require('smart-splits').swap_buf_down)
vim.keymap.set('n', '<leader>bsk', require('smart-splits').swap_buf_up)
vim.keymap.set('n', '<leader>bsl', require('smart-splits').swap_buf_right)
