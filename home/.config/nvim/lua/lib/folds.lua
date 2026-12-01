-- Builtin folding: treesitter folds (indent without a parser) and a fold text
-- that keeps the first line's syntax highlighting, then shows the folded line
-- count and the diagnostics hidden inside the fold.
local M = {}

---@param win integer
function M.apply(win)
  local buf = vim.api.nvim_win_get_buf(win)
  if vim.wo[win].diff or vim.bo[buf].buftype ~= '' then
    return
  end
  local ok, parser = pcall(vim.treesitter.get_parser, buf, nil, { error = false })
  if ok and parser then
    vim.wo[win][0].foldmethod = 'expr'
    vim.wo[win][0].foldexpr = 'v:lua.vim.treesitter.foldexpr()'
  else
    vim.wo[win][0].foldmethod = 'indent'
  end
end

--- Treesitter highlight group for each byte of a line
---@return table<integer, string> groups keyed by 0-based byte column
local function line_highlights(buf, row, line)
  local groups = {}
  local ok, parser = pcall(vim.treesitter.get_parser, buf, nil, { error = false })
  if not ok or not parser then
    return groups
  end
  parser:for_each_tree(function(tstree, ltree)
    local lang = ltree:lang()
    local query = vim.treesitter.query.get(lang, 'highlights')
    if not query then
      return
    end
    for id, node in query:iter_captures(tstree:root(), buf, row, row + 1) do
      local name = query.captures[id]
      if name:sub(1, 1) ~= '_' and name ~= 'spell' and name ~= 'nospell' and name ~= 'conceal' then
        local srow, scol, erow, ecol = node:range()
        local from = srow < row and 0 or scol
        local to = erow > row and #line or ecol
        for col = from, to - 1 do
          groups[col] = '@' .. name .. '.' .. lang
        end
      end
    end
  end)
  return groups
end

--- The line as { text, hl } chunks, cut to `max_width` display cells
local function line_chunks(buf, lnum, max_width)
  local line = vim.api.nvim_buf_get_lines(buf, lnum - 1, lnum, false)[1] or ''
  local groups = line_highlights(buf, lnum - 1, line)
  local tab = (' '):rep(vim.bo[buf].tabstop)

  local chunks, width = {}, 0
  local col = 0
  while col < #line and width < max_width do
    local group = groups[col]
    local stop = col + 1
    while stop < #line and groups[stop] == group do
      stop = stop + 1
    end
    local text = line:sub(col + 1, stop):gsub('\t', tab)
    while vim.fn.strdisplaywidth(text) > max_width - width do
      text = vim.fn.strcharpart(text, 0, vim.fn.strchars(text) - 1)
    end
    table.insert(chunks, { text, group or 'Folded' })
    width = width + vim.fn.strdisplaywidth(text)
    col = stop
  end
  return chunks, width
end

--- Diagnostics inside the fold, as { text, hl } chunks
local function diagnostic_chunks(buf, first, last)
  local signs = require 'lib.diagnostics'
  local counts = {}
  for _, diag in ipairs(vim.diagnostic.get(buf)) do
    if diag.lnum >= first - 1 and diag.lnum <= last - 1 then
      counts[diag.severity] = (counts[diag.severity] or 0) + 1
    end
  end

  local chunks, width = {}, 0
  for severity = vim.diagnostic.severity.ERROR, vim.diagnostic.severity.HINT do
    if counts[severity] then
      local text = (' %s %d'):format(signs.text[severity], counts[severity])
      table.insert(chunks, { text, signs.texthl[severity] })
      width = width + vim.fn.strdisplaywidth(text)
    end
  end
  return chunks, width
end

--- 'foldtext': `<first line> 󰘖 <lines> ╱╱╱╱ <diagnostics>`
function M.foldtext()
  local win = vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_win_get_buf(win)
  local first, last = vim.v.foldstart, vim.v.foldend
  local width = vim.api.nvim_win_get_width(win) - vim.fn.getwininfo(win)[1].textoff

  local count = (' 󰘖 %d '):format(last - first)
  local diagnostics, diagnostics_width = diagnostic_chunks(buf, first, last)
  local reserved = vim.fn.strdisplaywidth(count) + diagnostics_width

  local chunks, text_width = line_chunks(buf, first, math.max(width - reserved, 0))
  local fill = math.max(width - reserved - text_width, 0)
  table.insert(chunks, { count .. ('╱'):rep(fill), 'FoldedText' })
  vim.list_extend(chunks, diagnostics)
  return chunks
end

return M
