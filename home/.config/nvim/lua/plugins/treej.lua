if vim.g.vscode then
  return
end

vim.pack.add {
  'https://github.com/Wansmer/treesj',
}

local tj = require 'treesj'
tj.setup {
  use_default_keymaps = false,
  max_join_length = 999,
}

vim.keymap.set('n', 'gS', function()
  tj.toggle()
end, { desc = 'Treejs - Split/Join', noremap = true, silent = true })
