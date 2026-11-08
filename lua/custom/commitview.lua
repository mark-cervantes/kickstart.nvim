local M = {}

-- Shows one commit "from Neovim's side": real code buffers with the commit's
-- changes marked inline (added lines highlighted, removed lines as virtual
-- lines above), plus a quickfix list of every changed hunk. Files that still
-- match the commit open as the real, editable file; otherwise as a read-only
-- snapshot of the file at that commit.
local ns = vim.api.nvim_create_namespace 'commitview'
local EMPTY_TREE = '4b825dc642cb6eb9a060e54bf8d69288fbee4904'

local function git(root, args)
  local res = vim.system(vim.list_extend({ 'git', '-C', root, '-c', 'core.quotepath=off' }, args), { text = true }):wait()
  return res.code, vim.trim(res.stdout or ''), res.stdout or ''
end

local function notify(message, level)
  vim.notify(message, level or vim.log.levels.INFO, { title = 'CommitView' })
end

function M.parse(diff)
  local files, cur, in_hunk, hunk = {}, nil, false, nil
  for line in (diff .. '\n'):gmatch '([^\n]*)\n' do
    if line:find '^diff %-%-git ' then
      cur, in_hunk, hunk = { hunks = {} }, false, nil
      files[#files + 1] = cur
    elseif cur and not in_hunk and line:find '^%-%-%- ' then
      local p = line:sub(5):gsub('\t.*$', '')
      cur.old = p ~= '/dev/null' and p:gsub('^a/', '') or nil
    elseif cur and not in_hunk and line:find '^%+%+%+ ' then
      local p = line:sub(5):gsub('\t.*$', '')
      cur.path = p ~= '/dev/null' and p:gsub('^b/', '') or nil
    elseif cur and not in_hunk and line:find '^Binary files' then
      cur.binary = true
    elseif cur and line:find '^@@ ' then
      in_hunk = true
      local _, b, c, d = line:match '^@@ %-(%d+),?(%d*) %+(%d+),?(%d*) @@'
      hunk = { new_start = tonumber(c), new_count = d == '' and 1 or tonumber(d), old = {}, new = {} }
      cur.hunks[#cur.hunks + 1] = hunk
    elseif hunk and in_hunk then
      local mark, text = line:sub(1, 1), line:sub(2)
      if mark == '-' then
        hunk.old[#hunk.old + 1] = text
      elseif mark == '+' then
        hunk.new[#hunk.new + 1] = text
      end
    end
  end
  return files
end

local function buffer_for(root, sha, path, same_as_commit)
  if same_as_commit then
    local full = root .. '/' .. path
    local buf = vim.fn.bufadd(full)
    if not vim.bo[buf].modified then
      vim.fn.bufload(buf)
      return buf, true
    end
  end
  return require('custom.review').snapshot_buf(root, sha, path), false
end

local function mark(buf, file)
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  local count = vim.api.nvim_buf_line_count(buf)
  local tab = string.rep(' ', vim.bo[buf].tabstop)
  local function virt(old)
    local out = {}
    for _, text in ipairs(old) do
      out[#out + 1] = { { '- ' .. text:gsub('\t', tab), 'DiffDelete' } }
    end
    return out
  end
  for _, h in ipairs(file.hunks) do
    local first = math.max(h.new_start, 1)
    if h.new_count > 0 then
      for l = first, math.min(h.new_start + h.new_count - 1, count) do
        vim.api.nvim_buf_set_extmark(buf, ns, l - 1, 0, {
          line_hl_group = 'DiffAdd',
          sign_text = '▎',
          sign_hl_group = #h.old > 0 and 'GitSignsChange' or 'GitSignsAdd',
        })
      end
    end
    if #h.old > 0 then
      local row = h.new_count > 0 and h.new_start - 1 or h.new_start
      local below = row >= count
      vim.api.nvim_buf_set_extmark(buf, ns, math.min(row, count - 1), 0, {
        virt_lines = virt(h.old),
        virt_lines_above = not below,
        sign_text = h.new_count == 0 and '▁' or nil,
        sign_hl_group = 'GitSignsDelete',
      })
    end
  end
end

local function mark_deleted_file(buf)
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for l = 1, vim.api.nvim_buf_line_count(buf) do
    vim.api.nvim_buf_set_extmark(buf, ns, l - 1, 0, { line_hl_group = 'DiffDelete', sign_text = '▎', sign_hl_group = 'GitSignsDelete' })
  end
end

local function qf_text(info)
  local items = vim.fn.getqflist({ id = info.id, items = 1 }).items
  local out = {}
  for i = info.start_idx, info.end_idx do
    local it = items[i]
    local path = it.user_data and it.user_data.path or vim.fn.bufname(it.bufnr)
    out[#out + 1] = ('%s:%d  %s'):format(path, it.lnum, it.text)
  end
  return out
end

local function summary(h)
  if #h.old == 0 then
    return '+' .. h.new_count
  elseif h.new_count == 0 then
    return '-' .. #h.old
  end
  return ('~%d (-%d)'):format(h.new_count, #h.old)
end

local function code_window()
  local function usable(w)
    local b = vim.api.nvim_win_get_buf(w)
    return vim.api.nvim_win_get_config(w).relative == ''
      and (vim.bo[b].buftype == '' or vim.api.nvim_buf_get_name(b):find '^review://')
      and vim.bo[b].filetype ~= 'neo-tree'
  end
  if usable(vim.api.nvim_get_current_win()) then
    return
  end
  for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if usable(w) then
      vim.api.nvim_set_current_win(w)
      return
    end
  end
  vim.cmd 'botright vsplit'
end

function M.hide_lazygit()
  pcall(function()
    require('custom.lazygit').hide()
  end)
end

function M.clear()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) then
      vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    end
  end
  M.current = nil
end

-- open(root, sha[, file]): show `sha` against its parent. `file` jumps to that file first.
function M.open(root, sha, file)
  if file == '' then
    file = nil
  end
  vim.schedule(function()
    M.hide_lazygit()
    M.show(root, sha, file)
  end)
  return 0
end

function M.show(root, sha, file)
  root = root or vim.fs.root(0, '.git') or vim.uv.cwd()
  local code, full = git(root, { 'rev-parse', '--verify', '--quiet', (sha or 'HEAD') .. '^{commit}' })
  if code ~= 0 then
    notify('Unknown commit: ' .. tostring(sha), vim.log.levels.ERROR)
    return
  end
  sha = full
  local pcode, parent = git(root, { 'rev-parse', '--verify', '--quiet', sha .. '^1' })
  if pcode ~= 0 then
    parent = EMPTY_TREE
  end
  local _, _, diff = git(root, { 'diff', '--no-color', '--no-ext-diff', '--no-renames', '-U0', parent, sha })
  local files = M.parse(diff)
  local _, info = git(root, { 'log', '-1', '--format=%h%x09%an%x09%s', sha })
  local short, author, subject = info:match '^([^\t]*)\t([^\t]*)\t(.*)$'

  M.clear()
  local items, skipped, adds, dels = {}, 0, 0, 0
  for _, f in ipairs(files) do
    if f.binary or not (f.path or f.old) then
      skipped = skipped + 1
    elseif f.path then
      local same = select(1, git(root, { 'diff', '--quiet', sha, '--', f.path })) == 0
      local buf, live = buffer_for(root, sha, f.path, same)
      if buf then
        mark(buf, f)
        for _, h in ipairs(f.hunks) do
          adds, dels = adds + h.new_count, dels + #h.old
          local text = h.new[1] or ('(removed) ' .. (h.old[1] or ''))
          items[#items + 1] = {
            bufnr = buf,
            lnum = math.max(h.new_start, 1),
            col = 1,
            text = ('%s  %s'):format(summary(h), vim.trim(text)),
            user_data = { path = f.path, live = live },
          }
        end
      end
    else
      local buf = require('custom.review').snapshot_buf(root, parent, f.old)
      if buf then
        mark_deleted_file(buf)
        dels = dels + vim.api.nvim_buf_line_count(buf)
        items[#items + 1] = { bufnr = buf, lnum = 1, col = 1, text = '(file deleted in this commit)', user_data = { path = f.old } }
      end
    end
  end
  if #items == 0 then
    notify(('%s has no text changes to show'):format(short or sha:sub(1, 7)))
    return
  end

  vim.fn.setqflist({}, ' ', { title = ('commit %s  %s  (%s)'):format(short, subject, author), items = items, quickfixtextfunc = qf_text })
  M.current = { root = root, sha = sha, parent = parent, items = items }

  code_window()
  local target = 1
  if file then
    for i, it in ipairs(items) do
      if it.user_data.path == file then
        target = i
        break
      end
    end
  end
  vim.cmd('cc ' .. target)
  vim.cmd 'normal! zz'
  local win = vim.api.nvim_get_current_win()
  vim.cmd 'botright copen 8'
  vim.api.nvim_set_current_win(win)
  notify(
    ('%s %s (%s): %d files, +%d -%d%s | ]q [q step, <leader>vq clears'):format(
      short,
      subject,
      author,
      #files - skipped,
      adds,
      dels,
      skipped > 0 and (', ' .. skipped .. ' binary skipped') or ''
    )
  )
end

function M.pick()
  local root = vim.fs.root(0, '.git') or vim.uv.cwd()
  local _, out = git(root, { 'log', '-40', '--format=%H%x09%h  %s  (%an, %ar)' })
  local rows = {}
  for line in out:gmatch '[^\n]+' do
    local sha, label = line:match '^(%x+)\t(.*)$'
    rows[#rows + 1] = { sha = sha, label = label }
  end
  vim.ui.select(rows, {
    prompt = 'View commit',
    format_item = function(r)
      return r.label
    end,
  }, function(choice)
    if choice then
      M.show(root, choice.sha)
    end
  end)
end

function M.setup()
  local cmd = vim.api.nvim_create_user_command
  cmd('CommitView', function(o)
    M.show(nil, o.args ~= '' and o.args or 'HEAD')
  end, { nargs = '?', desc = 'View a commit (default HEAD) as code with inline change marks' })
  cmd('CommitViewPick', M.pick, { desc = 'Pick a recent commit to view' })
  cmd('CommitViewClear', M.clear, { desc = 'Remove CommitView change marks' })
  vim.keymap.set('n', '<leader>vc', function()
    M.show(nil, 'HEAD')
  end, { desc = 'View: current [c]ommit (HEAD) as code' })
  vim.keymap.set('n', '<leader>vp', M.pick, { desc = 'View: [p]ick a commit' })
  vim.keymap.set('n', '<leader>vq', M.clear, { desc = 'View: clear change marks' })
end

return M
