-- Colors loaded from ~/.dotfiles/colors/theme.json (symlink to active palette)
-- Swap palettes by repointing the symlink: ln -sf cobalt44.json ~/.dotfiles/colors/theme.json

-- grapelean is a local plugin: pack/local/start/grapelean.nvim

if not vim.g.vscode then
  vim.cmd.colorscheme 'grapelean'
end
