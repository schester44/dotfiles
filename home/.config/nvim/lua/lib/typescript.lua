-- TypeScript: tsgo (TS7, lspconfig's `tsc`) by default, vtsls when the project
-- pins an older TypeScript (<7) in its own node_modules. tsgo rejects legacy
-- tsconfig options (moduleResolution "node", baseUrl, ...).

local M = {}

-- whether the nearest node_modules/typescript above bufnr is older than 7
local function uses_legacy_ts(bufnr)
  for dir in vim.fs.parents(vim.api.nvim_buf_get_name(bufnr)) do
    local pkg = dir .. '/node_modules/typescript/package.json'
    if vim.uv.fs_stat(pkg) then
      local ok, json = pcall(vim.json.decode, table.concat(vim.fn.readfile(pkg), '\n'))
      local major = ok and type(json) == 'table' and tonumber((json.version or ''):match '^(%d+)')
      return major ~= nil and major < 7
    end
  end
  return false -- no local TypeScript: tsgo
end

-- Wrap a server's root_dir so it only attaches when `want_legacy` matches.
local function only_when_legacy_ts(name, want_legacy)
  local base = vim.lsp.config[name]
  vim.lsp.config(name, {
    -- Pin cmd from the same resolved config as root_dir. lspconfig's tsc
    -- root_dir stores the chosen binary (node_modules/.bin/tsc) in a
    -- module-local cache that cmd reads; resolving the config again after
    -- this call reloads the module with an empty cache, and cmd would fall
    -- back to a bare `tsc` that isn't on $PATH.
    cmd = base.cmd,
    root_dir = function(bufnr, on_dir)
      if uses_legacy_ts(bufnr) == want_legacy then
        base.root_dir(bufnr, on_dir)
      end
    end,
  })
end

-- the server names to pass to vim.lsp.enable
function M.setup()
  only_when_legacy_ts('tsc', false)
  only_when_legacy_ts('vtsls', true)
  return { 'tsc', 'vtsls' }
end

return M
