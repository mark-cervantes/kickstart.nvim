-- nvim --headless '+luafile tests/engineering-workflows.lua'
local function run()
  local root = vim.fn.tempname() .. '/project with spaces'
  vim.fn.mkdir(root, 'p')
  local function git(...)
    local result = vim.system({ 'git', '-C', root, ... }, { text = true }):wait()
    assert(result.code == 0, result.stderr)
    return vim.trim(result.stdout)
  end
  git('init', '-q')
  local first = root .. '/example.txt'
  local second = root .. '/second file.txt'
  local third = root .. '/changed later.txt'
  vim.fn.writefile({ 'line one', 'line two', 'line three' }, first)
  vim.fn.writefile({ 'second original' }, second)
  vim.fn.writefile({ 'third original' }, third)
  git('add', 'example.txt')
  git('-c', 'user.name=Test', '-c', 'user.email=test@example.org', '-c', 'commit.gpgsign=false', 'commit', '-qm', 'base')
  vim.cmd.edit(vim.fn.fnameescape(root .. '/example.txt'))
  local function check_done()
    return vim.wait(4000, function() return vim.fn.getqflist({ title = 0 }).title:match('%(exit %d+%)$') ~= nil end)
  end
  vim.o.errorformat = '%f:%l:%c:%m'
  vim.cmd([[CheckRun test -e passed || { echo 'example.txt:2:1:wrong value'; exit 1; }]])
  assert(check_done(), 'check completion')
  assert(vim.fn.getqflist()[1].lnum == 2)
  vim.cmd.cclose()
  vim.fn.setqflist({}, ' ', { title = 'unrelated review', items = {} })
  vim.cmd.CheckFailures()
  assert(vim.fn.getqflist()[1].text == 'wrong value')
  vim.cmd.cclose()

  local recipient = 'OpenCode'
  vim.ui.input = function(_, cb) cb('Explain only') end
  vim.ui.select = function(items, _, cb) cb(items[1] == 'OpenCode' and recipient or items[1]) end
  vim.cmd.CheckSend()
  assert(vim.api.nvim_buf_get_lines(0, 0, -1, false)[5]:find('wrong value'))
  vim.cmd 'close!'
  vim.fn.writefile({}, root .. '/passed')
  vim.cmd.CheckLast()
  assert(check_done() and #vim.fn.getqflist() == 0)
  local current = vim.api.nvim_get_current_buf()
  vim.cmd.CheckSend()
  assert(vim.api.nvim_get_current_buf() == current)

  -- A background check may finish after the user switches worktrees and starts reviewing.
  local other = root .. '-other'
  git('worktree', 'add', '--detach', other)
  assert(vim.system({ 'mkfifo', root .. '/gate' }):wait().code == 0)
  vim.cmd([[CheckRun cat gate; echo 'unparsed message' >&2; exit 7]])
  vim.cmd.tabnew()
  vim.cmd.edit(vim.fn.fnameescape(other .. '/example.txt'))
  vim.fn.setqflist({}, ' ', { title = 'CommitView in other tree', items = {} })
  vim.cmd.CheckLast()
  assert(vim.fn.getqflist({ title = 0 }).title == 'CommitView in other tree')
  assert(vim.system({ 'sh', '-c', 'echo continue > gate' }, { cwd = root }):wait().code == 0)
  assert(vim.wait(3000, function() return vim.fn.execute('messages'):find('(exit 7)', 1, true) ~= nil end))
  assert(vim.fn.getqflist({ title = 0 }).title == 'CommitView in other tree')
  vim.cmd.tabclose()
  vim.cmd.CheckOutput()
  local log = table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), '\n')
  assert(log:find('exit 7') and log:find('unparsed message'))
  vim.cmd.close()

  local sha = git('rev-parse', 'HEAD')
  require('lazy').load { plugins = { 'diffview.nvim' } }
  local captured
  local diffview = require 'diffview'
  local real_open = diffview.open
  diffview.open = function(args) captured = args end
  for _, base in ipairs { 'main', 'master' } do
    git('update-ref', 'refs/remotes/origin/' .. base, sha)
    git('symbolic-ref', 'refs/remotes/origin/HEAD', 'refs/remotes/origin/' .. base)
    captured = nil
    vim.cmd.ReviewDiff()
    assert(captured and captured[1] == sha .. '...' .. sha)
  end
  git('branch', 'stack-parent')
  vim.cmd.ReviewDiff('stack-parent')
  assert(captured[2] == '-C' .. root)
  captured = nil
  vim.cmd.ReviewDiff('nonexistent-ref')
  assert(not captured)
  git('symbolic-ref', '--delete', 'refs/remotes/origin/HEAD')
  vim.ui.input = function(_, cb) cb('stack-parent') end
  vim.cmd.ReviewDiff()
  assert(captured)
  diffview.open = real_open
  vim.cmd.ReviewDiff('stack-parent')
  assert(require('diffview.lib').get_current_view(), 'real Diffview did not open')
  vim.cmd.DiffviewClose()

  local code_tab = vim.api.nvim_get_current_tabpage()
  vim.fn.writefile({ '/passed', '/gate' }, root .. '/.git/info/exclude', 'a')
  vim.fn.writefile({ 'line one', 'line two', 'line three', 'first change' }, first)
  vim.fn.writefile({ 'second change' }, second)
  vim.cmd.edit(vim.fn.fnameescape(first))
  local function press(lhs)
    vim.api.nvim_feedkeys(vim.keycode(lhs), 'mx', false)
  end
  local diff_lib = require 'diffview.lib'
  local function wait_for_diff(path)
    assert(vim.wait(4000, function()
      local view = diff_lib.get_current_view()
      return view and view.cur_entry and view.cur_entry.absolute_path == path and view.cur_entry.opened
    end), 'wrong file in Diffview: expected ' .. path)
  end

  press '<Space>dw'
  local diff_tab = vim.api.nvim_get_current_tabpage()
  wait_for_diff(first)
  press '<Tab>'
  wait_for_diff(second)
  press '<Space>dw'
  assert(vim.api.nvim_get_current_tabpage() == code_tab)
  assert(vim.api.nvim_buf_get_name(0) == second, 'toggle returned to the original file instead of the selected diff')
  assert(not vim.wo.diff, 'live editor window retained diff mode')
  press '<Space>dw'
  assert(vim.api.nvim_get_current_tabpage() == diff_tab, 'toggle opened another Diffview tab')
  wait_for_diff(second)
  press '<Space>dw'

  vim.fn.writefile({ 'new change' }, third)
  vim.cmd.edit(vim.fn.fnameescape(third))
  press '<Space>dw'
  wait_for_diff(third)
  press '<Space>dq'
  vim.cmd.edit(vim.fn.fnameescape(first))

  local bin = root .. '/bin'
  vim.fn.mkdir(bin)
  for _, exe in ipairs { 'opencode', 'claude' } do
    vim.fn.writefile({ '#!/bin/sh', 'stty raw -echo', 'touch ".$(basename "$0")-ready"', 'exec cat > ".$(basename "$0")-draft"' }, bin .. '/' .. exe)
    vim.fn.setfperm(bin .. '/' .. exe, 'rwx------')
  end
  vim.env.PATH = bin .. ':' .. vim.env.PATH
  vim.ui.input = function(_, cb) cb('Explain only') end
  vim.diagnostic.set(vim.api.nvim_create_namespace('test-handoff'), 0, { { lnum = 0, col = 0, message = 'fixture message' } })
  vim.api.nvim_win_set_cursor(0, { 1, 0 })
  vim.cmd.AgentDiagnostic()
  assert(vim.api.nvim_buf_get_lines(0, 4, 5, false)[1]:find('fixture message'))
  vim.cmd 'close!'
  for _, exe in ipairs { 'opencode', 'claude' } do
    if exe == 'opencode' then
      vim.fn.maparg('<Space>ao', 'n', false, true).callback()
      Snacks.terminal.get('opencode', { cwd = root, create = false }):hide()
    else
      require('lazy').load { plugins = { 'claudecode.nvim' } }
      vim.cmd.ClaudeCode()
      vim.cmd.ClaudeCode()
      recipient = 'Claude Code'
    end
    assert(vim.wait(3000, function() return vim.fn.filereadable(root .. '/.' .. exe .. '-ready') == 1 end))
    vim.cmd('2,3AgentSend')
    local draft = vim.api.nvim_buf_get_lines(0, 0, -1, false)
    assert(draft[2]:find('example.txt:2-3', 1, true) and draft[5] == 'line two' and draft[6] == 'line three')
    vim.fn.maparg('<Space>ah', 'n', false, true).callback()
    local dest = root .. '/.' .. exe .. '-draft'
    assert(vim.wait(3000, function() return vim.fn.getfsize(dest) > 0 end))
    local sent = table.concat(vim.fn.readfile(dest, 'b'), '\n')
    assert(sent == '\27[200~' .. table.concat(draft, '\n') .. '\27[201~', 'exact preview, no submit')
    if exe == 'opencode' then
      Snacks.terminal.get('opencode', { cwd = root }):hide()
    else
      vim.cmd.ClaudeCode()
    end
  end
  print('Engineering workflows verified')
end

local ok, err = xpcall(run, debug.traceback)
if not ok then print(err); vim.cmd 'cquit 1' end
vim.cmd 'qa!'
