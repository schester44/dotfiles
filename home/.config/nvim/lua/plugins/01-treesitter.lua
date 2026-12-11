vim.pack.add {
  {
    src = 'https://github.com/nvim-treesitter/nvim-treesitter',
    version = 'main',
    data = {
      -- Keep installed parsers in sync with the plugin
      build = function()
        require('nvim-treesitter').update()
      end,
    },
  },
  'https://github.com/nvim-treesitter/nvim-treesitter-context',
}

-- On the main branch, nvim-treesitter only manages parser/query installation.
-- Highlighting, indentation, and folding are handled by Neovim builtins (0.12+).
require('nvim-treesitter').setup {
  auto_install = true,
}
require('nvim-treesitter').install {
  'bash',
  'diff',
  'html',
  'lua',
  'luadoc',
  'markdown',
  'markdown_inline',
  'query',
  'vim',
  'vimdoc',
  'regex',
  'typescript',
  'javascript',
  'tsx',
  'prisma',
  'http',
  'css',
}

-- Enable treesitter highlighting for all filetypes that have a parser
vim.api.nvim_create_autocmd('FileType', {
  callback = function(args)
    pcall(vim.treesitter.start, args.buf)
  end,
})

require('treesitter-context').setup {
  max_lines = 10,
  multiline_threshold = 5,
}
