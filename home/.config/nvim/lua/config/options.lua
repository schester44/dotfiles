vim.g.mapleader = ' '
vim.g.maplocalleader = ' '
vim.g.have_nerd_font = true
-- Single switch for everything copilot (plugin, LSP, statusline, <Tab> accept)
vim.g.copilot_enabled = false
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.mouse = 'a'
vim.opt.showmode = false
vim.opt.breakindent = true
vim.opt.undofile = true
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.signcolumn = 'yes'
vim.opt.updatetime = 250
vim.opt.timeoutlen = 300
vim.opt.splitright = true
vim.opt.splitbelow = true
vim.opt.list = false
vim.opt.listchars = { tab = '· ', trail = '·', nbsp = '␣' }
vim.opt.inccommand = 'split'
vim.opt.scrolloff = 10
vim.opt.expandtab = true
vim.opt.shiftwidth = 2
vim.opt.softtabstop = 2
vim.opt.tabstop = 2
vim.opt.conceallevel = 2
vim.opt.numberwidth = 6

-- Folding: method is picked per window in config/autocmds.lua
vim.opt.foldcolumn = '0'
vim.opt.foldlevel = 99
vim.opt.foldlevelstart = 99
vim.opt.foldenable = true
vim.opt.foldtext = "v:lua.require'lib.folds'.foldtext()"
vim.opt.fillchars:append { fold = ' ' }

vim.o.statuscolumn = "%!v:lua.require('lib/statuscolumn').render()"

vim.lsp.inlay_hint.enable(false)

local icons = require 'lib.icons'
local diagnostics = require 'lib.diagnostics'
local cur_border = { ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ' }

vim.diagnostic.config {
  severity_sort = true,
  update_in_insert = false,
  virtual_lines = {
    current_line = true,
    severity = {
      min = vim.diagnostic.severity.ERROR,
    },
  },
  virtual_text = {
    current_line = true,
    severity = {
      min = vim.diagnostic.severity.HINT,
      max = vim.diagnostic.severity.WARN,
    },
  },

  float = {
    header = ' ',
    border = table.concat(cur_border, ''),
    source = 'if_many',
    title = icons.diagnostics.warn .. ' Diagnostics ',
    prefix = function(diag)
      local lsp_sym = diagnostics.lsp_signs[diag.severity].sym
      local prefix = string.format(' %s  ', lsp_sym)

      local severity = vim.diagnostic.severity[diag.severity]
      local diag_hl_name = severity:sub(1, 1) .. severity:sub(2):lower()
      return prefix, 'Diagnostic' .. diag_hl_name:gsub('^%l', string.upper)
    end,
  },
  signs = {
    text = diagnostics.text,
    linehl = diagnostics.linehl,
  },
}
