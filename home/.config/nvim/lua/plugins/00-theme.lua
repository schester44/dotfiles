-- Colors loaded from ~/.dotfiles/system/theme.json (symlink to active palette)
-- Swap palettes by repointing the symlink: ln -sf colors/cobalt44.json ~/.dotfiles/system/theme.json

-- grapelean is a local plugin: pack/local/start/grapelean.nvim

if not vim.g.vscode then
  vim.cmd.colorscheme 'grapelean'
end
