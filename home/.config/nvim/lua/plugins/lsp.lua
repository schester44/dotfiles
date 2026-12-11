vim.pack.add {
  'https://github.com/nemanjamalesija/ts-expand-hover.nvim',
}

---@diagnostic disable: unused-local
require('ts_expand_hover').setup {
  keymaps = { hover = 'gK' },
}

if vim.g.vscode then
  return
end

vim.pack.add {
  'https://github.com/williamboman/mason.nvim',
  'https://github.com/williamboman/mason-lspconfig.nvim',
  'https://github.com/neovim/nvim-lspconfig',
  'https://github.com/j-hui/fidget.nvim',
}

vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('lsp-attach', { clear = true }),
  callback = function(event)
    local map = function(keys, func, desc, mode)
      mode = mode or 'n'
      vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = desc })
    end

    map('grd', vim.lsp.buf.definition, 'Goto Definition')
    map('gk', function()
      -- 1-col padding on sides + bottom (top already has the concealed fence line)
      vim.lsp.buf.hover { border = { '', '', '', ' ', ' ', ' ', ' ', ' ' } }
    end, 'LSP Hover')
    -- these have been remapped under `gr` default prefix
    -- map('gr', vim.lsp.buf.references, 'Goto References')
    -- map('<leader>cr', vim.lsp.buf.rename, 'Code Rename')
    -- map('<leader>ca', vim.lsp.buf.code_action, 'Code Action', { 'n', 'x' })

    -- The following two autocommands are used to highlight references of the
    -- word under your cursor when your cursor rests there for a little while.
    --    See `:help CursorHold` for information about when this is executed
    --
    -- When you move your cursor, the highlights will be cleared (the second autocommand).
    local client = vim.lsp.get_client_by_id(event.data.client_id)

    if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_documentHighlight) then
      local highlight_augroup = vim.api.nvim_create_augroup('lsp-highlight', { clear = false })
      vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
        buffer = event.buf,
        group = highlight_augroup,
        callback = vim.lsp.buf.document_highlight,
      })

      vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
        buffer = event.buf,
        group = highlight_augroup,
        callback = vim.lsp.buf.clear_references,
      })

      vim.api.nvim_create_autocmd('LspDetach', {
        group = vim.api.nvim_create_augroup('lsp-detach', { clear = true }),
        callback = function(event2)
          vim.lsp.buf.clear_references()
          vim.api.nvim_clear_autocmds { group = 'lsp-highlight', buffer = event2.buf }
        end,
      })
    end
  end,
})

require('mason').setup()

require('fidget').setup {
  notification = { window = { winblend = 0, relative = 'editor' } },
}

local ensure_installed = {
  'lua_ls',
  'eslint',
  'jsonls',
  'bashls',
  'prismals',
  'pylsp',
  'tailwindcss',
  'svelte',
  'yamlls',
  'tsgo',
  'vtsls',
  'oxlint',
  'oxfmt',
  'basedpyright'
}

if vim.g.copilot_enabled then
  table.insert(ensure_installed, 'copilot')
end

---@diagnostic disable-next-line: missing-fields
require('mason-lspconfig').setup {
  ensure_installed = ensure_installed,
  automatic_enable = {
    exclude = {
      -- The mason `tsgo` package is run by lspconfig's `tsc` config (enabled
      -- below); `tsgo` is its deprecated alias and would start a second client.
      'tsgo',
      -- enabled below, only in projects that pin TypeScript < 7
      'vtsls',
      -- An already-installed copilot server would otherwise still attach
      not vim.g.copilot_enabled and 'copilot' or nil,
    },
  },
}

-- Advertise file-operation support so servers send workspace edits on
-- file rename/move (consumed by the mini.files ActionRename/Move hook)
vim.lsp.config('*', {
  capabilities = {
    workspace = {
      fileOperations = { willRename = true, didRename = true },
    },
  },
})

-- Per-server settings live in after/lsp/<name>.lua. `after/` so they are
-- merged over nvim-lspconfig's defaults rather than under them.
vim.lsp.enable { 'oxc', 'eslint', 'prismals', 'basedpyright' }
-- tsgo, or vtsls in projects that pin TypeScript < 7 (lib/typescript.lua)
vim.lsp.enable(require('lib.typescript').setup())
-- Rust: the rustup component (`rustup component add rust-analyzer`), not mason's
if vim.fn.executable 'rust-analyzer' == 1 then
  vim.lsp.enable 'rust_analyzer'
end
