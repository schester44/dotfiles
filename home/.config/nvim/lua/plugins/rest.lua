vim.pack.add {
  'https://github.com/rest-nvim/rest.nvim',
  'https://github.com/nvim-neotest/nvim-nio',
  'https://github.com/j-hui/fidget.nvim',
  'https://github.com/lunarmodules/lua-mimetypes',
  'https://github.com/manoelcampos/xml2lua',
}

-- rest.nvim's rockspec pins `tree-sitter-http == 0.0.35`, which isn't published
-- for Lua 5.1, so a luarocks install fails. Its runtime dependencies are pure
-- Lua, so vim.pack provides them instead: nvim-nio and fidget.nvim are regular
-- plugins, and mimetypes/xml2lua are plain Lua repos with modules at the repo
-- root. The http parser comes from nvim-treesitter.
for _, plug in ipairs(vim.pack.get({ 'lua-mimetypes', 'xml2lua' }, { info = false })) do
  package.path = package.path .. ';' .. plug.path .. '/?.lua'
end

---@type rest.Opts
vim.g.rest_nvim = {}
