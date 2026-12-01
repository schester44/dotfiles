-- Colors loaded from ~/.dotfiles/system/theme.json (symlink to active palette)
-- Swap palettes with: theme-swap <name> (e.g. theme-swap cobalt44, theme-swap grapelean)

-- grapelean is a local plugin: pack/local/start/grapelean.nvim

if not vim.g.vscode then
  vim.cmd.colorscheme 'grapelean'
end
