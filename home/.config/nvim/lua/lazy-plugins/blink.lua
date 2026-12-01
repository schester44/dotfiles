local snippets_dir = '~/.dotfiles/nvim/snippets'
local ui = require 'lib.ui'

return {
  'saghen/blink.cmp',
  event = 'VimEnter',
  cond = not vim.g.vscode,
  dependencies = {
    {
      'chrisgrieser/nvim-scissors',
      'folke/lazydev.nvim',
    },
  },

  version = '1.*',

  ---@module 'blink.cmp'
  ---@type blink.cmp.Config
  opts = {
    keymap = {
      preset = 'enter',
      ['<Tab>'] = {
        function()
          local copilot_suggestion = require 'copilot.suggestion'

          if copilot_suggestion.is_visible() then
            copilot_suggestion.accept()
            return true
          end
        end,
        'snippet_forward',
        'fallback',
      },
    },

    appearance = {
      nerd_font_variant = 'mono',
    },

    completion = {
      menu = {
        border = ui.border_chars_empty,
        draw = {
          columns = { { 'kind_icon', 'label', 'label_description', gap = 1 } },
        },
      },
      documentation = { auto_show = false, window = { border = ui.border_chars_empty } },
    },
    sources = {
      per_filetype = {
        sql = { 'snippets', 'buffer', 'dadbod' },
      },
      providers = {
        dadbod = { name = 'Dadbod', module = 'vim_dadbod_completion.blink' },
        snippets = {
          opts = {
            search_paths = { snippets_dir },
          },
        },
        lazydev = {
          name = 'LazyDev',
          module = 'lazydev.integrations.blink',
          score_offset = 100,
        },
      },
      default = { 'lazydev', 'lsp', 'path', 'snippets', 'buffer' },
    },

    -- mini.cmdline owns cmdline completion
    cmdline = { enabled = false },

    fuzzy = { implementation = 'prefer_rust_with_warning' },
    signature = { enabled = false },
  },
  opts_extend = { 'sources.default' },
}
