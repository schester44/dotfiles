if vim.g.vscode then
  return
end

local ui = require 'lib.ui'

---@module 'blink.cmp'
---@type blink.cmp.Config
require('blink.cmp').setup {
  keymap = {
    preset = 'enter',
    ['<Tab>'] = {
      function()
        -- copilot.lua is currently disabled (see plugins/copilot.lua)
        local ok, copilot_suggestion = pcall(require, 'copilot.suggestion')

        if ok and copilot_suggestion.is_visible() then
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
  signature = { enabled = false },
}
