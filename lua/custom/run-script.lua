local M = {}

function M.run(state)
  local node = state.tree:get_node()
  if not node or node.type ~= 'file' then
    vim.notify('Select a script file to run', vim.log.levels.WARN)
    return
  end

  local path = node:get_id()
  local command
  if vim.fn.executable(path) == 1 then
    command = { path }
  else
    local interpreters = { sh = 'bash', bash = 'bash', py = 'python3', js = 'node', lua = 'lua', rb = 'ruby' }
    local interpreter = interpreters[vim.fn.fnamemodify(path, ':e')]
    if not interpreter then
      vim.notify('Make this script executable with a shebang, or select a supported script (.sh, .bash, .py, .js, .lua, .rb)', vim.log.levels.WARN)
      return
    end
    if vim.fn.executable(interpreter) ~= 1 then
      vim.notify('Script interpreter not found: ' .. interpreter, vim.log.levels.ERROR)
      return
    end
    command = { interpreter, path }
  end

  -- A list command keeps spaces and shell metacharacters in filenames literal.
  vim.cmd 'botright 12new'
  local ok, job = pcall(vim.fn.jobstart, command, { term = true, cwd = vim.fn.fnamemodify(path, ':h') })
  if not ok or job <= 0 then
    vim.notify('Could not start script: ' .. tostring(job), vim.log.levels.ERROR)
    return
  end
  vim.cmd 'startinsert'
  return job
end

return M
