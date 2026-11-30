local M = {}
local workspace = require 'custom.workspace'
local runs = {}

local function warn(message)
  vim.notify(message, vim.log.levels.WARN)
end

local function finished()
  local run = runs[workspace.root()]
  if not run or run.code == nil then
    warn(run and 'Check still running' or 'No check in this worktree')
    return
  end
  return run
end

local function failures(run)
  local items = {}
  if run.code ~= 0 then
    -- Give errorformat its own directory stack; the editor may be in a subdirectory.
    local lines = vim.list_extend({ 'NVIM_CHECK_ROOT ' .. run.root }, run.lines)
    items = vim.fn.getqflist({ lines = lines, efm = '%DNVIM_CHECK_ROOT %f,' .. run.efm }).items
    items = vim.tbl_filter(function(item) return item.valid == 1 and item.bufnr > 0 and item.lnum > 0 end, items)
  end
  vim.fn.setqflist({}, ' ', { title = run.title, items = items, context = { root = run.root, check = run.command } })
  if #items > 0 then
    vim.cmd.copen()
  else
    vim.notify(run.code == 0 and 'Check passed' or 'No source locations parsed. Use :CheckOutput.')
  end
end

local function start(root, command)
  if not command or vim.trim(command) == '' then return end
  if workspace.root() ~= root then return warn('Workspace changed; choose the check again') end
  if runs[root] and runs[root].code == nil then return warn('A check is already running in ' .. root) end
  local run = { root = root, command = command, efm = vim.bo.errorformat, lines = {} }
  if run.efm == '' then run.efm = vim.o.errorformat end
  -- Keep both streams, including lines the project's errorformat cannot parse.
  local id = vim.fn.jobstart(command, {
    cwd = root,
    stdout_buffered = true,
    stderr_buffered = true,
    on_stdout = function(_, lines) vim.list_extend(run.lines, lines) end,
    on_stderr = function(_, lines) vim.list_extend(run.lines, lines) end,
    on_exit = vim.schedule_wrap(function(_, code)
      run.code = code
      run.title = ('Check [%s] %s (exit %d)'):format(root, command, code)
      vim.notify(run.title)
      -- Never replace another worktree's quickfix or a review opened mid-run.
      if workspace.root() == root and vim.fn.getqflist({ id = 0 }).id == run.list then
        failures(run)
      end
    end),
  })
  if id <= 0 then return warn('Could not launch: ' .. command) end
  runs[root] = run
  vim.fn.setqflist({}, ' ', { title = 'Running: ' .. command, items = {}, context = { root = root } })
  run.list = vim.fn.getqflist({ id = 0 }).id
end

function M.setup()
  local cmd = vim.api.nvim_create_user_command
  cmd('CheckRun', function(opts)
    local root = workspace.root()
    if opts.args ~= '' then return start(root, opts.args) end
    local choices = vim.deepcopy(vim.t.project_checks or vim.g.project_checks or {})
    local custom = 'Enter a command…'
    table.insert(choices, custom)
    vim.ui.select(choices, { prompt = 'Run check in ' .. root }, function(choice)
      if choice == custom then
        vim.ui.input({ prompt = 'Check command: ', default = runs[root] and runs[root].command or '' }, function(input)
          start(root, input)
        end)
      elseif choice then
        start(root, choice)
      end
    end)
  end, { nargs = '*' })
  cmd('CheckLast', function()
    local root = workspace.root()
    if not runs[root] then return warn('Use :CheckRun first in this worktree') end
    start(root, runs[root].command)
  end, {})
  cmd('CheckFailures', function()
    local run = finished()
    if run then failures(run) end
  end, {})
  cmd('CheckSend', function()
    local run = finished()
    if not run then return end
    if run.code == 0 then return warn('The latest check passed; no failure to send') end
    local choices = vim.tbl_filter(function(line) return vim.trim(line) ~= '' end, run.lines)
    if #choices == 0 then choices = { '(no output)' } end
    vim.ui.select(choices, { prompt = 'Choose one output line to share' }, function(line)
      if line and runs[run.root] == run then
        require('custom.agent_send').preview(run.root, run.title, { line }, function() return runs[run.root] == run end)
      end
    end)
  end, {})
  cmd('CheckOutput', function()
    local run = finished()
    if not run then return end
    vim.cmd 'botright new'
    vim.bo.buftype, vim.bo.bufhidden, vim.bo.swapfile = 'nofile', 'wipe', false
    vim.api.nvim_buf_set_lines(0, 0, -1, false, vim.list_extend({ run.title, '' }, run.lines))
    vim.bo.modifiable = false
    vim.keymap.set('n', 'q', '<cmd>close<cr>', { buffer = true })
  end, {})
  vim.keymap.set('n', '<leader>ck', '<cmd>CheckRun<cr>', { desc = 'Choose project check' })
  vim.keymap.set('n', '<leader>cl', '<cmd>CheckLast<cr>', { desc = 'Repeat last project check' })
end

return M
