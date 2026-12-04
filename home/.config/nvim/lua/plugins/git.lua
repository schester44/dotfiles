vim.pack.add {
  'https://github.com/trevorhauter/gitportal.nvim',
  'https://github.com/nvim-lua/plenary.nvim',
  'https://github.com/NeogitOrg/neogit',
}

local set = vim.keymap.set

-- gitportal
local gitportal = require 'gitportal'

gitportal.setup {
  always_include_current_line = true,
}

-- Opens the current file in your browser at the correct branch/commit.
-- When in visual mode, selected lines are included in the permalink.
set('n', '<leader>go', gitportal.open_file_in_browser, { desc = 'Open file in Github' })
set('v', '<leader>go', gitportal.open_file_in_browser, { desc = 'Open file in Github' })

-- Opens a Githost link directly in Neovim, optionally switching to the branch/commit.
set('n', '<leader>ig', gitportal.open_file_in_neovim, { desc = 'Open Github link in Neovim' })

-- neogit
set('n', '<leader>gg', '<cmd>Neogit<cr>', { desc = 'Neogit' })

if vim.g.vscode then
  return
end

vim.pack.add {
  'https://github.com/dlyongemallo/diffview-plus.nvim',
  'https://github.com/lewis6991/gitsigns.nvim',
  'https://github.com/smnatale/remark.nvim',
}

-- diffview
vim.opt.diffopt = {
  'internal',
  'filler',
  'closeoff',
  'context:12',
  'algorithm:histogram',
  'linematch:200',
  'indent-heuristic',
}

require('diffview').setup {
  enhanced_diff_hl = true,
}

set('n', '<leader>gh', '<cmd>:DiffviewFileHistory %<CR>', { desc = 'File history' })

set('n', '<leader>gD', function()
  local ref = vim.fn.input('DiffviewOpen ref/range: ', 'main')
  if ref ~= '' then
    vim.cmd('DiffviewOpen ' .. ref)
  end
end, { desc = 'Diffview ref/range' })

-- Quick single-commit review: tries word under cursor as a ref, falls back to HEAD~1
set('n', '<leader>gc', function()
  local word = vim.fn.expand('<cword>')
  -- If it looks like a commit hash, use it; otherwise default to HEAD~1
  local default = word:match('^%x%x%x%x%x+$') and word or 'HEAD~1'
  local ref = vim.fn.input('Commit: ', default)
  if ref ~= '' then
    vim.cmd('DiffviewOpen ' .. ref .. '^!')
  end
end, { desc = 'Diffview single commit' })

-- Merge conflict resolution: opens 3-way diff when in a merge/rebase state
set('n', '<leader>gd', '<cmd>DiffviewOpen<CR>', { desc = 'Diffview working changes' })
set('n', '<leader>gq', '<cmd>DiffviewClose<CR>', { desc = 'Diffview close' })

set('v', '<leader>gh', ':DiffviewFileHistory %<CR>', { desc = 'File history (selection)' })

-- remark: review comments, exported for an AI agent or as a GitHub PR review.
-- Review with Diffview (<leader>gd / <leader>gD) and comment in the right-hand
-- (working tree) pane. The left pane is a diffview:// buffer and remark rejects it.
require('remark').setup {}

set({ 'n', 'x' }, '<leader>mc', '<cmd>RemarkComment<cr>', { desc = 'Comment line/selection' })
set('n', '<leader>mf', '<cmd>RemarkComment!<cr>', { desc = 'Comment file' })
set('n', '<leader>ml', '<cmd>RemarkComments<cr>', { desc = 'List comments' })
set('n', '<leader>me', '<cmd>RemarkEdit<cr>', { desc = 'Edit comment' })
set('n', '<leader>mx', '<cmd>RemarkDelete<cr>', { desc = 'Delete comment' })
set('n', '<leader>mv', '<cmd>RemarkView<cr>', { desc = 'View review' })
set('n', '<leader>md', '<cmd>RemarkDone<cr>', { desc = 'Copy review to clipboard' })
set('n', '<leader>mg', '<cmd>RemarkExport github<cr>', { desc = 'Export as GitHub review' })
set('n', '<leader>mq', '<cmd>RemarkExport quickfix<cr>', { desc = 'Comments to quickfix' })
set('n', '<leader>mC', '<cmd>RemarkClear<cr>', { desc = 'Clear all comments' })

-- gitsigns
set('n', '<leader>gb', '<cmd>:Gitsigns blame<CR>', { desc = 'Git blame' })

local gs = require 'gitsigns'

set('n', ']c', function()
  if vim.wo.diff then
    vim.cmd.normal { ']c', bang = true }
  else
    gs.nav_hunk 'next'
  end
end, { desc = 'Next hunk' })

set('n', '[c', function()
  if vim.wo.diff then
    vim.cmd.normal { '[c', bang = true }
  else
    gs.nav_hunk 'prev'
  end
end, { desc = 'Prev hunk' })

set('n', '<leader>hs', gs.stage_hunk, { desc = '(Un)/Stage hunk' })
set('n', '<leader>hr', gs.reset_hunk, { desc = 'Reset hunk' })
set('n', '<leader>hp', gs.preview_hunk_inline, { desc = 'Preview hunk' })
set('n', '<leader>hP', gs.preview_hunk, { desc = 'Preview hunk inline' })
set('n', '<leader>tb', gs.toggle_current_line_blame, { desc = 'Toggle line blame' })
