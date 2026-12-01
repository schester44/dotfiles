vim.pack.add {
  { src = 'https://github.com/obsidian-nvim/obsidian.nvim', version = vim.version.range '*' }, -- latest release
}

local vault_path = require('lib.paths').vault

-- obsidian.nvim's setup is deferred until it's needed: the first markdown
-- buffer, or one of the keymaps below that runs an :Obsidian command.
local loaded = false
local function load()
  if loaded then
    return
  end
  loaded = true

  ---@module 'obsidian'
  ---@type obsidian.config
  require('obsidian').setup {
    legacy_commands = false, -- this will be removed in the next major release
    picker = {
      name = 'mini.pick',
    },
    completion = {},
    checkbox = {
      order = { ' ', '~', 'x' }, -- <CR> cycles: open -> in progress -> done
    },
    ui = { enable = false }, -- rendering handled by render-markdown.nvim
    daily_notes = {
      folder = 'daily',
    },
    workspaces = {
      {
        name = 'all',
        path = vault_path,
      },
    },
  }
end

vim.api.nvim_create_autocmd('FileType', {
  pattern = 'markdown',
  once = true,
  callback = function(ev)
    load()
    -- obsidian attaches to notes from its own FileType autocmd, which this
    -- buffer has already missed. Replay it.
    vim.api.nvim_buf_call(ev.buf, function()
      vim.api.nvim_exec_autocmds('FileType', { group = 'obsidian_setup', pattern = 'markdown' })
    end)
  end,
})

vim.keymap.set('n', '<leader>on', function()
  load()
  vim.cmd 'Obsidian new'
end, { desc = 'Obsidian New' })
vim.keymap.set('n', '<leader>ot', function()
  load()
  vim.cmd 'Obsidian today'
end, { desc = 'Obsidian Today' })

vim.keymap.set('n', '<leader>oi', function()
  vim.cmd.edit(vim.fn.expand(vault_path) .. '/Index.md')
end, { desc = 'Obsidian Index' })

-- Scratchpad only (launched by platform/macos/scratchpad/toggle.sh with
-- SCRATCHPAD=1): remember the last opened vault file so it can be reopened.
if vim.env.SCRATCHPAD == '1' then
  local state_file = vim.fn.expand '~/.local/state/scratchpad/last-file'
  vim.fn.mkdir(vim.fn.fnamemodify(state_file, ':h'), 'p')
  vim.api.nvim_create_autocmd('BufEnter', {
    callback = function(ev)
      if vim.bo[ev.buf].buftype ~= '' then
        return
      end
      local name = vim.api.nvim_buf_get_name(ev.buf)
      if name ~= '' and vim.startswith(name, vim.fn.expand(vault_path) .. '/') then
        vim.fn.writefile({ name }, state_file)
      end
    end,
  })
end

-- Buffer-local keymaps for obsidian notes only
vim.api.nvim_create_autocmd('User', {
  pattern = 'ObsidianNoteEnter',
  callback = function(ev)
    vim.keymap.set('n', '<leader>ob', '<cmd>Obsidian backlinks<CR>', { buffer = ev.buf, desc = 'Obsidian Backlinks' })
    vim.keymap.set('n', '<leader>ol', '<cmd>Obsidian links<CR>', { buffer = ev.buf, desc = 'Obsidian Links' })
  end,
})

-- Use mini.pick for vault search
-- NOTE: --no-ignore needed because vault .gitignore excludes everything
local vault_resolved = vim.fn.expand(vault_path)
local vault_rg_base = { 'rg', '--no-ignore', '--glob', '!.obsidian', '--glob', '!.git' }

-- Save cwd before picker starts, restore it when picker closes
local function with_cwd_restore(fn)
  return function()
    local original_cwd = vim.fn.getcwd()
    local restore_id
    restore_id = vim.api.nvim_create_autocmd('User', {
      pattern = 'MiniPickStop',
      once = true,
      callback = function()
        vim.cmd.cd(original_cwd)
      end,
    })
    fn()
  end
end

vim.keymap.set('n', '<leader>oo', with_cwd_restore(function()
  local cmd = vim.list_extend(vim.list_extend({}, vault_rg_base), { '--files', '--color=never' })
  MiniPick.builtin.cli(
    { command = cmd },
    { source = { name = 'Obsidian Notes', cwd = vault_resolved } }
  )
end), { desc = 'Obsidian Find Notes' })

vim.keymap.set('n', '<leader>og', with_cwd_restore(function()
  local pattern = vim.fn.input 'Grep Obsidian> '
  if pattern == '' then
    return
  end
  local cmd = vim.list_extend(vim.list_extend({}, vault_rg_base),
    { '--line-number', '--column', '--color=never', '--', pattern })
  MiniPick.builtin.cli(
    { command = cmd },
    { source = { name = 'Obsidian Grep', cwd = vault_resolved } }
  )
end), { desc = 'Obsidian Grep' })

vim.keymap.set('n', '<leader>oa', with_cwd_restore(function()
  local cmd = vim.list_extend(vim.list_extend({}, vault_rg_base),
    { '--line-number', '--column', '--color=never', '--', '#' })
  MiniPick.builtin.cli(
    { command = cmd },
    { source = { name = 'Obsidian Tags', cwd = vault_resolved } }
  )
end), { desc = 'Obsidian Tags' })
