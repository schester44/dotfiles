vim.pack.add {
  'https://github.com/nvim-mini/mini.nvim',
}

require('mini.files').setup {
  mappings = {
    go_in = 'l',
    go_out = 'h',
    synchronize = '=',
  },
  windows = {
    max_number = 2,
    preview = false,
  },
}

vim.api.nvim_create_autocmd('User', {
  pattern = 'MiniFilesBufferCreate',
  callback = function(args)
    local buf_id = args.data.buf_id
    vim.keymap.set('n', '<CR>', function()
      MiniFiles.go_in { close_on_file = true }
    end, { buffer = buf_id, desc = 'Go in and close' })
    vim.keymap.set('n', '-', MiniFiles.go_out, { buffer = buf_id, desc = 'Go out' })
    vim.keymap.set('n', '<leader>w', MiniFiles.synchronize, { buffer = buf_id, desc = 'Save filesystem changes' })

    local map_split = function(lhs, direction, desc)
      vim.keymap.set('n', lhs, function()
        local entry = MiniFiles.get_fs_entry()
        if entry == nil or entry.fs_type == 'directory' then
          return
        end
        MiniFiles.close()
        vim.cmd(direction .. ' ' .. vim.fn.fnameescape(entry.path))
      end, { buffer = buf_id, desc = desc })
    end

    map_split('<C-s>', 'split', 'Open in horizontal split')
    map_split('<C-v>', 'vsplit', 'Open in vertical split')
    map_split('<C-t>', 'tabedit', 'Open in new tab')
  end,
})

-- Propagate renames/moves to LSP servers so e.g. tsserver updates imports
vim.api.nvim_create_autocmd('User', {
  pattern = { 'MiniFilesActionRename', 'MiniFilesActionMove' },
  callback = function(args)
    local changes = {
      files = {
        { oldUri = vim.uri_from_fname(args.data.from), newUri = vim.uri_from_fname(args.data.to) },
      },
    }
    for _, client in ipairs(vim.lsp.get_clients()) do
      if client:supports_method 'workspace/willRenameFiles' then
        local resp = client:request_sync('workspace/willRenameFiles', changes, 1000, 0)
        if resp and resp.result then
          vim.lsp.util.apply_workspace_edit(resp.result, client.offset_encoding)
        end
      end
      if client:supports_method 'workspace/didRenameFiles' then
        client:notify('workspace/didRenameFiles', changes)
      end
    end
  end,
})

local function open_mini_files()
  MiniFiles.open(vim.api.nvim_buf_get_name(0))
end

vim.keymap.set('n', '_', open_mini_files, { desc = 'Open mini.files (current file)' })
vim.keymap.set('n', '-', open_mini_files, { desc = 'Open mini.files (current file)' })
