vim.pack.add {
  'https://github.com/nvim-mini/mini.nvim',
  { src = 'https://github.com/nvim-treesitter/nvim-treesitter-textobjects', version = 'main' }, -- mini.ai treesitter textobjects
}

local setup_starter = function()
  local header = [[
        ║╲  ║
        ║ ╲ ║
        ║  ╲║

     N E O V I M
  ]]
  local footer = [[]]
  local starter = require 'mini.starter'

  local items = {
    starter.sections.recent_files(10, true, false),
  }

  starter.setup {
    header = header,
    footer = footer,
    items = items,
  }

  vim.api.nvim_create_autocmd('User', {
    pattern = 'MiniStarterOpened',
    callback = function(args)
      vim.keymap.set('n', '-', function()
        MiniFiles.open(vim.uv.cwd())
      end, { buffer = args.buf, desc = 'Open mini.files (cwd)' })
    end,
  })
end

if not vim.g.vscode then
  setup_starter()
end

local hipatterns = require 'mini.hipatterns'

-- Markdown-only highlights: { lua pattern, highlight group }
local md_patterns = {
  alert = { '!!!+', 'MdAlert' },
}
local function set_md_hl()
  local err = vim.api.nvim_get_hl(0, { name = 'DiagnosticError', link = false })
  vim.api.nvim_set_hl(0, 'MdAlert', { fg = err.fg or 'Red', bold = true })
end
set_md_hl()
vim.api.nvim_create_autocmd('ColorScheme', { callback = set_md_hl })

local md_highlighters = {}
for name, spec in pairs(md_patterns) do
  md_highlighters['md_' .. name] = {
    pattern = function(buf_id)
      if vim.bo[buf_id].filetype ~= 'markdown' then return nil end
      return spec[1]
    end,
    group = spec[2],
  }
end

hipatterns.setup {
  highlighters = vim.tbl_extend('force', md_highlighters, {
    fixme = { pattern = '%f[%w]()[Ff][Ii][Xx][Mm][Ee]()%f[%W]', group = 'MiniHipatternsFixme' },
    todo = { pattern = '%f[%w]()[Tt][Oo][Dd][Oo]()%f[%W]', group = 'MiniHipatternsTodo' },
    note = { pattern = '%f[%w]()[Nn][Oo][Tt][Ee]()%f[%W]', group = 'MiniHipatternsNote' },
    hex_color = hipatterns.gen_highlighter.hex_color(),
  }),
}

-- Better Around/Inside textobjects
-- Examples:
--  - va)  - [V]isually select [A]round [)]paren
--  - yinq - [Y]ank [I]nside [N]ext [Q]uote
--  - ci'  - [C]hange [I]nside [']quote
local ai = require 'mini.ai'

require('mini.jump').setup()
local ui = require 'lib.ui'

require('mini.bufremove').setup()
require('mini.cmdline').setup()

-- press Enter to enter an auto-completed directory
vim.keymap.set('c', '<CR>', function()
  local picked = vim.fn.wildmenumode() == 1 and vim.fn.cmdcomplete_info().selected >= 0
  if picked and vim.fn.getcmdline():sub(-1) == '/' then
    return '<C-y><Cmd>call wildtrigger()<CR>'
  end
  return '<CR>'
end, { expr = true, desc = 'Descend into selected dir instead of executing' })

require('mini.notify').setup {
  lsp_progress = { enable = false },
  window = {
    config = function()
      return {
        border = ui.border_chars_empty,
        anchor = 'SE',
        col = vim.o.columns,
        row = vim.o.lines - vim.o.cmdheight - 2,
      }
    end,
  },
}

vim.keymap.set('n', '<leader>xn', MiniNotify.clear, { desc = 'Dismiss Notifications' })

require('mini.extra').setup()

require('mini.icons').setup()

if not vim.g.vscode then
  require('mini.pairs').setup()

  -- Outline of the scope under the cursor
  local indentscope = require 'mini.indentscope'
  indentscope.setup {
    symbol = '│',
    draw = { delay = 0, animation = indentscope.gen_animation.none() },
    options = { try_as_border = true },
  }
  vim.api.nvim_create_autocmd('FileType', {
    desc = 'No indent scope outside of file buffers',
    callback = function(args)
      if vim.bo[args.buf].buftype ~= '' then
        vim.b[args.buf].miniindentscope_disable = true
      end
    end,
  })
end

ai.setup {
  n_lines = 500,
  mappings = {
    around_next = '', -- free up 'an' for treesitter node selection
    inside_next = '', -- free up 'in' for treesitter node selection
  },
  custom_textobjects = {
    f = ai.gen_spec.treesitter({ a = '@function.outer', i = '@function.inner' }),
    c = ai.gen_spec.treesitter({ a = '@class.outer', i = '@class.inner' }),
    a = ai.gen_spec.treesitter({ a = '@parameter.outer', i = '@parameter.inner' }),
    o = ai.gen_spec.treesitter({
      a = { '@block.outer', '@conditional.outer', '@loop.outer' },
      i = { '@block.inner', '@conditional.inner', '@loop.inner' },
    }),
  },
}

-- Move lines
require('mini.move').setup {
  mappings = {
    -- visual mode
    left = '<S-h>',
    right = '<S-l>',
    down = '<S-j>',
    up = '<S-k>',
    -- normal mode
    line_left = '<S-h>',
    line_right = '<S-l>',
    line_down = '<S-j>',
    line_up = '<S-k>',
  },
}
-- Add/delete/replace surroundings (brackets, quotes, etc.)
--
-- Prefixed with `gs` so plain `s` (Flash) fires without waiting on timeoutlen.
--
-- - gsaiw) - [S]urround [A]dd [I]nner [W]ord [)]Paren
-- - gsd'   - [S]urround [D]elete [']quotes
-- - gsr)'  - [S]urround [R]eplace [)] [']
require('mini.surround').setup {
  mappings = {
    add = 'gsa',
    delete = 'gsd',
    find = 'gsf',
    find_left = 'gsF',
    highlight = 'gsh',
    replace = 'gsr',
    suffix_last = 'l',
    suffix_next = 'n',
  },
}
