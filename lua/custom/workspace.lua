local M = {}

function M.root(dir)
  dir = dir or vim.fn.getcwd()
  dir = vim.uv.fs_realpath(dir) or dir
  -- A linked worktree (or submodule) has a .git file rather than a directory.
  return vim.fs.root(dir, '.git') or dir
end

function M.label(root)
  local function git(...)
    local result = vim.system({ 'git', '-C', root, ... }, { text = true }):wait()
    return result.code == 0 and vim.trim(result.stdout) or nil
  end
  local branch = git('symbolic-ref', '--short', '-q', 'HEAD') or git('rev-parse', '--short', 'HEAD')
  return vim.fn.fnamemodify(root, ':~') .. (branch and ' [' .. branch .. ']' or '')
end

-- Snacks records the launch directory on the buffer. A reopened pane can
-- belong to a different checkout than the file from which it was summoned.
function M.agent_pane(win, name)
  local root = vim.b[win.buf].snacks_terminal.cwd
  vim.api.nvim_win_call(win.win, function()
    vim.cmd.lcd(vim.fn.fnameescape(root))
  end)
  local label = name .. ' · ' .. M.label(root)
  vim.wo[win.win].winbar = label:gsub('%%', '%%%%')
end

return M
