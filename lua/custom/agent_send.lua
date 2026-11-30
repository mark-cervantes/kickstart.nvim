local M = {}
local workspace = require 'custom.workspace'

local function terminal(provider, root)
  local buf
  if provider == 'OpenCode' then
    local term = Snacks.terminal.get('opencode', { cwd = root, count = 1, create = false })
    if term then
      term:show():focus()
      buf = term.buf
    end
  elseif package.loaded['claudecode.terminal'] then
    local claude = require 'claudecode.terminal'
    buf = claude.get_active_terminal_bufnr()
    if buf and (vim.b[buf].snacks_terminal or {}).cwd == root then
      claude.open()
    else
      buf = nil
    end
  end
  local channel = buf and vim.b[buf].terminal_job_id
  if not channel or vim.fn.jobwait({ channel }, 0)[1] ~= -1 then
    vim.notify('Open ' .. provider .. ' in ' .. root .. ' first, then retry', vim.log.levels.WARN)
    return
  end
  return channel
end

function M.preview(root, source, lines, still_current)
  vim.ui.select({ 'OpenCode', 'Claude Code' }, { prompt = 'Draft for which agent?' }, function(provider)
    if not provider then return end
    vim.ui.input({ prompt = 'Task (include the spec path if relevant): ' }, function(task)
      if not task or vim.trim(task) == '' then return end
      local draft = { 'Workspace: ' .. root, 'Source: ' .. source, 'Task: ' .. task, '' }
      vim.list_extend(draft, lines)
      vim.cmd 'botright new'
      local buf = vim.api.nvim_get_current_buf()
      vim.bo.buftype, vim.bo.bufhidden, vim.bo.swapfile = 'nofile', 'wipe', false
      vim.api.nvim_buf_set_lines(buf, 0, -1, false, draft)
      vim.wo.winbar = provider .. ' draft | edit here | Space a h: transfer | q: cancel'
      vim.keymap.set('n', 'q', '<cmd>close!<cr>', { buffer = buf })
      vim.keymap.set('n', '<leader>ah', function()
        if workspace.root() ~= root then return vim.notify('Workspace changed; cancel and retry', vim.log.levels.WARN) end
        if still_current and not still_current() then return vim.notify('Check has been superseded; cancel and retry') end
        local text = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), '\n')
        -- Terminal control bytes in source text must never escape bracketed paste.
        text = text:gsub('[%z\1-\8\11-\31\127]', '')
        local win = vim.api.nvim_get_current_win()
        local channel = terminal(provider, root)
        if not channel then return end
        vim.api.nvim_chan_send(channel, '\27[200~' .. text .. '\27[201~')
        vim.api.nvim_win_close(win, true)
      end, { buffer = buf, desc = 'Transfer preview to agent input without submitting' })
    end)
  end)
end

function M.setup()
  vim.api.nvim_create_user_command('AgentSend', function(opts)
    local file = vim.api.nvim_buf_get_name(0)
    if file == '' or vim.bo.buftype ~= '' then return vim.notify('Select lines in a named file', vim.log.levels.WARN) end
    local source = ('%s:%d-%d'):format(file, opts.line1, opts.line2)
    M.preview(workspace.root(), source, vim.api.nvim_buf_get_lines(0, opts.line1 - 1, opts.line2, false))
  end, { range = true, desc = 'Preview selected lines and task for an agent' })
  vim.keymap.set('x', '<leader>ah', ':AgentSend<CR>', { desc = 'Preview agent handoff' })
  vim.api.nvim_create_user_command('AgentDiagnostic', function()
    local line = vim.api.nvim_win_get_cursor(0)[1]
    local messages = {}
    for _, d in ipairs(vim.diagnostic.get(0)) do
      if d.lnum < line and (d.end_lnum or d.lnum) >= line - 1 then
        table.insert(messages, (d.source or 'diagnostic') .. ': ' .. d.message)
      end
    end
    if #messages == 0 then return vim.notify('No diagnostic at cursor') end
    M.preview(workspace.root(), vim.api.nvim_buf_get_name(0) .. ':' .. line, vim.split(table.concat(messages, '\n'), '\n'))
  end, { desc = 'Preview diagnostics at cursor for an agent' })
end

return M
