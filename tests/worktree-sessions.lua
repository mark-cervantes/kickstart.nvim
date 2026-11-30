-- Run with the configured editor: nvim --headless '+luafile tests/worktree-sessions.lua'
-- Use real Git worktrees and terminal buffers, but no live agent or network.
local function run()
  local tmp = vim.fn.tempname()
  local main, other = tmp .. '/main tree', tmp .. '/second tree'
  local function command(args)
    local result = vim.system(args, { text = true }):wait()
    assert(result.code == 0, result.stderr)
  end
  vim.fn.mkdir(main .. '/src', 'p')
  vim.fn.mkdir(main .. '/tests', 'p')
  vim.fn.mkdir(tmp .. '/bin', 'p')
  vim.fn.writefile({ 'source' }, main .. '/src/input.txt')
  vim.fn.writefile({ 'test' }, main .. '/tests/test.txt')
  command { 'git', 'init', '-q', main }
  command { 'git', '-C', main, 'add', 'src', 'tests' }
  command { 'git', '-C', main, '-c', 'user.name=Test', '-c', 'user.email=test@example.org',
    '-c', 'commit.gpgsign=false', 'commit', '-qm', 'fixture' }
  command { 'git', '-C', main, 'worktree', 'add', '--detach', other }

  for _, name in ipairs { 'opencode', 'lazygit', 'claude' } do
    local path = tmp .. '/bin/' .. name
    vim.fn.writefile({ '#!/bin/sh', 'pwd > "$PWD/.' .. name .. '-cwd"', 'exec cat' }, path)
    vim.fn.setfperm(path, 'rwx------')
  end
  vim.env.PATH = tmp .. '/bin:' .. vim.env.PATH

  local function open_file(path)
    vim.cmd.edit(vim.fn.fnameescape(path))
  end
  local function agent(root)
    vim.fn.maparg('<Space>ao', 'n', false, true).callback()
    local term = assert(Snacks.terminal.get('opencode', { cwd = root, count = 1, create = false }))
    assert(term:valid() and vim.wo[term.win].winbar:find(root, 1, true))
    return term
  end
  local function job_running(id)
    return vim.fn.jobwait({ id }, 0)[1] == -1
  end
  local function lazygit(root)
    vim.cmd.LazyGit()
    local job = assert(vim.b.terminal_job_id)
    assert(vim.wait(2000, function() return vim.fn.filereadable(root .. '/.lazygit-cwd') == 1 end))
    assert(vim.fn.readfile(root .. '/.lazygit-cwd')[1] == root)
    require('custom.lazygit').hide(root)
    return job
  end

  open_file(main .. '/src/input.txt')
  assert(vim.fn.getcwd() == main)
  local first = agent(main)
  local old = vim.b[first.buf].terminal_job_id
  first:hide()
  local git1 = lazygit(main)
  open_file(main .. '/tests/test.txt')
  assert(vim.fn.getcwd() == main and agent(main) == first)
  first:hide()
  assert(lazygit(main) == git1)
  local picker = require('telescope.builtin')
  local real_grep, search_dir = picker.live_grep, nil
  picker.live_grep = function(opts) search_dir = opts.cwd end
  vim.fn.maparg('<Space>sg', 'n', false, true).callback()
  picker.live_grep = real_grep
  assert(search_dir == main .. '/tests', 'unexpected search dir: ' .. tostring(search_dir) .. ' for ' .. vim.api.nvim_buf_get_name(0))
  require('lazy').load { plugins = { 'claudecode.nvim' } }
  vim.cmd.ClaudeCode()
  assert(vim.wait(2000, function() return vim.fn.filereadable(main .. '/.claude-cwd') == 1 end))
  assert(vim.wo.winbar:find('Claude', 1, true) and vim.wo.winbar:find(main, 1, true))
  vim.cmd.ClaudeCode()

  vim.cmd.tabnew()
  open_file(other .. '/src/input.txt')
  assert(vim.fn.getcwd() == other)
  vim.cmd.OpencodeHardReset() -- No previous terminal here: open one.
  local second = assert(Snacks.terminal.get('opencode', { cwd = other, count = 1, create = false }))
  local independent = vim.b[second.buf].terminal_job_id
  second:hide()
  local git2 = lazygit(other)
  assert(git1 ~= git2 and old ~= independent)
  for _, root in ipairs { main, other } do
    assert(vim.fn.readfile(root .. '/.opencode-cwd')[1] == root)
  end

  vim.cmd.tabprevious()
  vim.cmd.OpencodeHardReset()
  local replacement = vim.b.terminal_job_id
  assert(replacement and replacement ~= old and not job_running(old))
  assert(job_running(independent) and job_running(git1) and job_running(git2))
  assert(vim.wait(1000, function() return job_running(replacement) end))
  Snacks.terminal.get('opencode', { cwd = main, create = false }):hide()
  vim.cmd.tabnext()
  assert(agent(other) == second)
  second:hide()
  local workspace = require 'custom.workspace'
  assert(workspace.root(tmp) == tmp, 'non-Git fallback')
  print('Worktree sessions: reuse, isolation, scoped restart, and non-Git fallback passed')
end

local ok, err = xpcall(run, debug.traceback)
if not ok then
  print(err)
  vim.cmd 'cquit 1'
end
vim.cmd 'qa!'
