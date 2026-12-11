if vim.g.vscode then
  return
end

vim.pack.add {
  { src = 'https://github.com/saghen/blink.cmp', version = vim.version.range '1.*' }, -- tagged release: prebuilt fuzzy binary
  'https://github.com/folke/lazydev.nvim',
}

local ui = require 'lib.ui'

---@module 'blink.cmp'
---@type blink.cmp.Config
require('blink.cmp').setup {
  keymap = {
    preset = 'enter',
    ['<Tab>'] = {
      function()
        if not vim.g.copilot_enabled then
          return
        end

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
    providers = {
      lazydev = {
        name = 'LazyDev',
        module = 'lazydev.integrations.blink',
        score_offset = 100,
      },
    },
    default = { 'lazydev', 'lsp', 'path', 'buffer' },
  },

  -- mini.cmdline owns cmdline completion
  cmdline = { enabled = false },

  fuzzy = { implementation = 'prefer_rust_with_warning' },
  -- Parameter hints while typing a call: opens on `(`, follows `,`.
  -- <C-k> (enter preset) toggles it.
  signature = { enabled = true, window = { border = ui.border_chars_empty } },
}
