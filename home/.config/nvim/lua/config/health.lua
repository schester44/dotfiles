-- :checkhealth config
-- External tools this config shells out to. Nothing here is fatal: each one
-- only breaks the feature named next to it.
local M = {}

local tools = {
  { 'rg',     ':Todo, grep pickers' },
  { 'zoxide', ':Zcd / :Zlcd' },
  { 'jq',     'jsonl formatter' },
  { 'curl',   'rest.nvim requests' },
  { 'npx',    'formatters, code runner' },
  { 'pi',     'pi-edit (<leader>a)' },
}

function M.check()
  vim.health.start 'External tools'
  for _, tool in ipairs(tools) do
    local name, used_by = tool[1], tool[2]
    if vim.fn.executable(name) == 1 then
      vim.health.ok(('%s: %s'):format(name, vim.fn.exepath(name)))
    else
      vim.health.warn(('%s not found'):format(name), 'Used by: ' .. used_by)
    end
  end

  vim.health.start 'Rex'
  local rex = vim.env.REX_BIN_DIR and (vim.env.REX_BIN_DIR .. '/rex') or 'rex'
  if vim.fn.executable(rex) == 1 then
    vim.health.ok('rex: ' .. vim.fn.exepath(rex))
  elseif vim.env.TERM_PROGRAM == 'rex' then
    vim.health.error('rex not found', 'smart-splits cannot move between nvim and Rex panes')
  else
    vim.health.info 'rex not found (only needed when running inside Rex)'
  end
end

return M
