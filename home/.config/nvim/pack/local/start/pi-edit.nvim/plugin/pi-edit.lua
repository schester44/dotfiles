local set = vim.keymap.set

set({ 'n', 'v' }, '<leader>aa', function()
  require('pi-edit').edit_selection()
end, { desc = 'AI Inline' })

set('n', '<leader>ax', function()
  require('pi-edit').cancel()
end, { desc = 'AI Cancel' })

set('n', '<leader>am', function()
  require('pi-edit').select_model()
end, { desc = 'Pi Select Model' })
