-- eslint: applies all fixes on save
return {
  flags = {
    debounce_text_changes = 500,
  },
  on_attach = function(_, bufnr)
    vim.api.nvim_create_autocmd('BufWritePre', {
      buffer = bufnr,
      callback = function()
        local clients = vim.lsp.get_clients { bufnr = bufnr, name = 'eslint' }
        if #clients == 0 then
          return
        end
        clients[1]:request_sync('workspace/executeCommand', {
          command = 'eslint.applyAllFixes',
          arguments = {
            {
              uri = vim.uri_from_bufnr(bufnr),
              version = vim.lsp.util.buf_versions[bufnr],
            },
          },
        }, 1000, bufnr)
      end,
    })
  end,
}
