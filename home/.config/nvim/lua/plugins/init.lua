-- Plugins managed by the builtin vim.pack. Everything is added to the
-- runtimepath up front, so only the order of the config requires below matters.
local function gh(repo)
  return 'https://github.com/' .. repo
end

-- Local theme first: the statuscolumn needs its palette as soon as anything
-- redraws, including the install prompt below.
require 'plugins.theme'

-- Build hooks. Must be registered before vim.pack.add().
vim.api.nvim_create_autocmd('PackChanged', {
  callback = function(ev)
    local name, kind = ev.data.spec.name, ev.data.kind
    if name == 'nvim-treesitter' and kind == 'update' then
      if not ev.data.active then
        vim.cmd.packadd 'nvim-treesitter'
      end
      vim.cmd 'TSUpdate'
    end
    if name == 'fff.nvim' and (kind == 'install' or kind == 'update') then
      -- Downloads a prebuilt binary, or builds from source with rustup.
      vim.cmd.packadd { 'fff.nvim', bang = true }
      require('fff.download').download_or_build_binary()
    end
  end,
})

vim.pack.add{
  plugin({ src = gh 'nvim-treesitter/nvim-treesitter', setup = () => {
    require('nvim-treesitter')
  }})
}

vim.pack.add {
  -- libraries
  gh 'nvim-lua/plenary.nvim',
  gh 'MunifTanjim/nui.nvim',
  gh 'nvim-tree/nvim-web-devicons',
  gh 'kevinhwang91/promise-async',

  -- treesitter
  { src = gh 'nvim-treesitter/nvim-treesitter', version = 'main' },
  { src = gh 'nvim-treesitter/nvim-treesitter-textobjects', version = 'main' },
  gh 'nvim-treesitter/nvim-treesitter-context',

  -- mini + pickers
  gh 'nvim-mini/mini.nvim',
  gh 'dmtrKovalenko/fff.nvim',

  -- completion + lsp
  gh 'folke/lazydev.nvim',
  gh 'Bilal2453/luvit-meta',
  gh 'chrisgrieser/nvim-scissors',
  { src = gh 'saghen/blink.cmp', version = vim.version.range '1.*' }, -- tagged release: prebuilt fuzzy binary
  gh 'williamboman/mason.nvim',
  gh 'williamboman/mason-lspconfig.nvim',
  gh 'neovim/nvim-lspconfig',
  gh 'j-hui/fidget.nvim',
  gh 'nemanjamalesija/ts-expand-hover.nvim',
  gh 'stevearc/conform.nvim',

  -- git
  gh 'dlyongemallo/diffview-plus.nvim',
  gh 'NeogitOrg/neogit',
  gh 'lewis6991/gitsigns.nvim',
  gh 'trevorhauter/gitportal.nvim',

  -- ui
  gh 'nvim-lualine/lualine.nvim',
  gh 'folke/which-key.nvim',
  gh 'nanozuki/tabby.nvim',
  gh 'folke/trouble.nvim',
  gh 'stevearc/quicker.nvim',
  gh 'shellRaining/hlchunk.nvim',
  gh 'kevinhwang91/nvim-ufo',
  gh 'andersevenrud/nvim_context_vt',
  gh 'NvChad/nvim-colorizer.lua',
  gh 'MeanderingProgrammer/render-markdown.nvim',

  -- editing + navigation
  gh 'tpope/vim-sleuth', -- Detect tabstop and shiftwidth automatically
  gh 'machakann/vim-swap',
  gh 'windwp/nvim-autopairs',
  gh 'folke/flash.nvim',
  gh 'Wansmer/treesj',
  gh 'schester44/timber.nvim',
  gh 'mrjones2014/smart-splits.nvim',
  gh 'smart-splits-nvim/backend-wezterm',

  -- tools
  gh 'CRAG666/code_runner.nvim',
  gh 'vuki656/package-info.nvim',
  { src = gh 'obsidian-nvim/obsidian.nvim', version = vim.version.range '*' }, -- latest release
  -- gh 'zbirenbaum/copilot.lua', -- disabled, see plugins/copilot.lua

  -- rest.nvim and its pure-Lua dependencies (see plugins/rest.lua)
  gh 'rest-nvim/rest.nvim',
  gh 'nvim-neotest/nvim-nio',
  gh 'lunarmodules/lua-mimetypes',
  gh 'manoelcampos/xml2lua',
}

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
end, { desc = 'Delete installed plugins that are no longer in the vim.pack.add list' })

require 'plugins.treesitter'
require 'plugins.mini'
require 'plugins.lazydev'
require 'plugins.blink'
require 'plugins.lsp'
require 'plugins.formatting'
require 'plugins.git'
require 'plugins.lualine'
require 'plugins.which-key'
require 'plugins.tabby'
require 'plugins.trouble'
require 'plugins.quicker'
require 'plugins.hlchunk'
require 'plugins.ufo'
require 'plugins.context-ts'
require 'plugins.nvim-colorizer'
require 'plugins.render-markdown'
require 'plugins.autopairs'
require 'plugins.flash'
require 'plugins.treej'
require 'plugins.timber'
require 'plugins.smart-splits'
require 'plugins.coderunner'
require 'plugins.package-info'
require 'plugins.obsidian'
-- require 'plugins.copilot'
require 'plugins.rest'
