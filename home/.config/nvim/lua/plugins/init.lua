-- Plugins are managed by the builtin vim.pack. Each file in this directory
-- installs its own plugins with vim.pack.add() and then configures them, so
-- adding a plugin means adding one file (or one line to an existing file).

-- Build steps live next to the plugin, in its spec:
--   { src = '...', data = { build = function() ... end } }
-- `build` runs after the plugin is installed or updated, with it on the
-- runtimepath.
local pending = {} ---@type string[]

local function run_build(spec)
  vim.cmd.packadd { spec.name, bang = true }
  local ok, err = pcall(spec.data.build)
  if not ok then
    vim.notify(('vim.pack: build failed for %s\n%s'):format(spec.name, err), vim.log.levels.ERROR)
  end
end

vim.api.nvim_create_autocmd('PackChanged', {
  callback = function(ev)
    local spec, kind = ev.data.spec, ev.data.kind
    if kind ~= 'install' and kind ~= 'update' then
      return
    end
    if type(spec.data) == 'table' and spec.data.build then
      run_build(spec)
    elseif kind == 'install' then
      -- On a fresh machine the first vim.pack.add() installs everything in the
      -- lockfile, before most files have declared their spec. Check again
      -- once they have (below).
      table.insert(pending, spec.name)
    end
  end,
})

-- Files load in name order. Prefix a file with a number to load it early:
--   00-theme       the statuscolumn needs its palette as soon as anything
--                  redraws, including an install prompt
--   01-treesitter  other configs expect treesitter to be set up
local files = vim.fn.readdir(vim.fn.stdpath 'config' .. '/lua/plugins')
table.sort(files)
for _, file in ipairs(files) do
  local name = file:match '^(.+)%.lua$'
  if name and name ~= 'init' then
    require('plugins.' .. name)
  end
end

for _, plug in ipairs(#pending > 0 and vim.pack.get(pending, { info = false }) or {}) do
  if type(plug.spec.data) == 'table' and plug.spec.data.build then
    run_build(plug.spec)
  end
end
pending = {}

vim.api.nvim_create_user_command('PackUpdate', function()
  vim.pack.update()
end, { desc = 'Update plugins (review, then :write to apply)' })

vim.api.nvim_create_user_command('PackClean', function()
  local unused = vim
    .iter(vim.pack.get())
    :filter(function(p)
      return not p.active
    end)
    :map(function(p)
      return p.spec.name
    end)
    :totable()
  if #unused == 0 then
    return vim.notify 'vim.pack: nothing to clean'
  end
  if vim.fn.confirm('Delete ' .. table.concat(unused, ', ') .. '?', '&Yes\n&No', 2) == 1 then
    vim.pack.del(unused)
  end
end, { desc = 'Delete installed plugins that no file adds any more' })
