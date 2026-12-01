if vim.g.vscode then
  return
end

vim.pack.add {
  'https://github.com/folke/lazydev.nvim',
}

-- `lazydev` configures Lua LSP for your Neovim config, runtime and plugins
-- used for completion, annotations and signatures of Neovim apis
require('lazydev').setup {}
