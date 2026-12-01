-- Colors loaded from ~/.dotfiles/system/theme.json (symlink to active palette)
-- Swap palettes with: theme-swap <name> (e.g. theme-swap cobalt44, theme-swap grapelean)

-- Local plugin: always on the runtimepath because other configs require 'grapelean.palette'.
vim.opt.rtp:prepend(require('lib.plugins').custom_path 'grapelean.nvim')

if not vim.g.vscode then
  vim.cmd.colorscheme 'grapelean'
end
