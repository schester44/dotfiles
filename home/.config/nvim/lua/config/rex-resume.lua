-- Lets Rex bring nvim back after its server restarts (Program Resume Protocol,
-- OSC 7577). Only active in a terminal that sets OSC7577_TOKEN, such as a Rex
-- pane; elsewhere this does nothing.
--
-- Each nvim gets its own session file, which is saved with :mksession whenever
-- the layout or the open buffers change, and reported to Rex as `nvim -S <file>`.
-- After a restart Rex runs that command in the same pane. Rex only trusts
-- session files under SESSION_DIR (resume.trust.nvim in ~/.config/rex/init.lua).
--
-- Quitting nvim normally (:q, :qa) clears the report and deletes the file, so
-- only an nvim that was still open when Rex went down comes back.

local token = vim.env.OSC7577_TOKEN
if not token or token == '' then
  return
end
-- The protocol says programs nvim starts (:terminal, plugins) must not see it.
vim.env.OSC7577_TOKEN = nil

local SESSION_DIR = vim.fn.stdpath 'state' .. '/sessions'
local MAX_AGE = 30 * 24 * 60 * 60 -- remove session files not saved in 30 days

-- This process is nvim's server. The terminal runs its parent, the TUI.
local tui_pid = vim.uv.os_getppid()
local file = ('%s/%d-%d.vim'):format(SESSION_DIR, tui_pid, os.time())

local function report(pairs_)
  local body = ('pid=%d:time=%d:%s'):format(tui_pid, os.time(), pairs_)
  local mac = vim.fn.sha256(body .. ':' .. token)
  local seq = '\27]7577;' .. body .. ':mac=' .. mac .. '\27\\'
  if vim.api.nvim_ui_send then
    vim.api.nvim_ui_send(seq)
  else
    io.stderr:write(seq)
  end
end

-- Real files only: a session of scratch, help or plugin buffers isn't worth restoring.
local function worth_saving()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[buf].buflisted and vim.bo[buf].buftype == '' and vim.api.nvim_buf_get_name(buf) ~= '' then
      return true
    end
  end
  return false
end

local reported = false

local function save()
  if vim.v.exiting ~= vim.NIL or not worth_saving() then
    return
  end
  vim.fn.mkdir(SESSION_DIR, 'p', tonumber('700', 8))
  -- no globals/options: plugins set those up again, and stale ones cause trouble
  local saved = vim.o.sessionoptions
  vim.o.sessionoptions = 'buffers,curdir,folds,help,tabpages,winsize'
  local ok = pcall(vim.cmd.mksession, { vim.fn.fnameescape(file), bang = true })
  vim.o.sessionoptions = saved
  if not ok then
    return
  end
  if not reported then
    local argv = { 'nvim', '-S', file }
    for i, a in ipairs(argv) do
      argv[i] = vim.base64.encode(a)
    end
    report('argv=' .. table.concat(argv, ','))
    reported = true
  end
end

-- Many events fire together (opening a file is BufEnter + WinEnter + ...);
-- save once they settle.
local timer = assert(vim.uv.new_timer())
local function save_soon()
  timer:stop()
  timer:start(500, 0, vim.schedule_wrap(save))
end

local group = vim.api.nvim_create_augroup('rex_resume', { clear = true })

vim.api.nvim_create_autocmd(
  { 'BufAdd', 'BufDelete', 'BufWinEnter', 'WinNew', 'WinClosed', 'TabNew', 'TabClosed', 'DirChanged', 'VimResized' },
  { group = group, callback = save_soon }
)

vim.api.nvim_create_autocmd('VimLeavePre', {
  group = group,
  callback = function()
    timer:stop()
    -- Killed with the terminal (SIGHUP/SIGTERM): keep the report, that's when it's needed.
    if vim.v.dying > 0 then
      return
    end
    if reported then
      report 'clear=1'
    end
    os.remove(file)
  end,
})

-- Resumed from a session file: carry on saving to that one, not a new one.
vim.api.nvim_create_autocmd('SessionLoadPost', {
  group = group,
  callback = function()
    local loaded = vim.v.this_session
    if loaded ~= '' and vim.startswith(loaded, SESSION_DIR .. '/') then
      file = loaded
      reported = false
      save_soon()
    end
  end,
})

-- Remove old session files, once nvim is idle.
vim.defer_fn(function()
  local now = os.time()
  for name, kind in vim.fs.dir(SESSION_DIR) do
    local path = SESSION_DIR .. '/' .. name
    local stat = kind == 'file' and vim.uv.fs_stat(path)
    if stat and now - stat.mtime.sec > MAX_AGE then
      os.remove(path)
    end
  end
end, 5000)
