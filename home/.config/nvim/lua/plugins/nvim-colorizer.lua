-- test: #f299ee

if vim.g.vscode then
  return
end

require('colorizer').setup {
  user_default_options = {
    names = false,
    rgb_fn = true,
  },
}
