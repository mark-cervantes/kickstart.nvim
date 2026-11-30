local M = {}

function M.open(override)
  local root = require('custom.workspace').root()
  local function git(...)
    local result = vim.system({ 'git', '-C', root, ... }, { text = true }):wait()
    return result.code == 0 and vim.trim(result.stdout) or nil
  end
  if git('rev-parse', '--is-inside-work-tree') ~= 'true' then
    return vim.notify('Branch review needs a Git worktree', vim.log.levels.WARN)
  end
  local function compare(ref)
    if not ref or ref == '' then return end
    local sha = git('rev-parse', '--verify', '--end-of-options', ref .. '^{commit}')
    local head = git('rev-parse', '--verify', 'HEAD')
    if not sha or not head or not git('merge-base', sha, head) then
      return vim.notify('No common history with base: ' .. ref, vim.log.levels.WARN)
    end
    vim.notify('Comparing ' .. ref .. '...HEAD')
    require('diffview').open({ sha .. '...' .. head, '-C' .. root })
  end
  if override and override ~= '' then return compare(override) end
  local branch = git('symbolic-ref', '-q', '--short', 'HEAD')
  local remote = branch and git('config', '--get', 'branch.' .. branch .. '.remote')
  if not remote or remote == '.' then
    local remotes = vim.split(git('remote') or '', '\n', { trimempty = true })
    remote = #remotes == 1 and remotes[1] or 'origin'
  end
  local base = git('symbolic-ref', '-q', '--short', 'refs/remotes/' .. remote .. '/HEAD')
  if base and git('rev-parse', '--verify', base .. '^{commit}') then return compare(base) end
  vim.ui.input({ prompt = 'Review base (branch, tag, or commit): ' }, compare)
end

return M
