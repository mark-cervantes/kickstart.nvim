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

local function buffer_for(root, sha, path, same_as_commit, live_root)
  if same_as_commit then
    local full = (live_root or root) .. '/' .. path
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

function M.hide_lazygit(root)
  pcall(function()
    require('custom.lazygit').hide(root)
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

-- open(root, sha[, file[, mode]]): show `sha` against its parent. `file` jumps to that
-- file first. mode 'worktree' checks the commit out into a temporary worktree.
function M.open(root, sha, file, mode)
  if file == '' then
    file = nil
  end
  vim.schedule(function()
    M.hide_lazygit(root)
    if mode == 'worktree' then
      M.worktree(root, sha, file)
    else
      M.show(root, sha, file)
    end
  end)
  return 0
end

function M.show(root, sha, file, live_root)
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
      local same = live_root ~= nil or select(1, git(root, { 'diff', '--quiet', sha, '--', f.path })) == 0
      local buf, live = buffer_for(root, sha, f.path, same, live_root)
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

-- Temporary worktrees ------------------------------------------------------
-- A worktree is a second folder holding a commit's real files (language server,
-- search and running code all work), linked to the same repository. Every one is
-- removed automatically: when its tab closes, when Neovim exits, or (after a
-- crash or kill) by the sweep at the next startup. Unsaved work is saved and any
-- changes are kept as a patch before removal, so nothing is lost silently.
local state_dir = vim.fs.joinpath(vim.fn.stdpath 'state', 'commit-worktrees')
local owners_dir = vim.fs.joinpath(state_dir, '.owners')
local rescue_dir = vim.fs.joinpath(state_dir, 'rescued')
local RESCUE_KEEP_DAYS = 30
local tracked = {} -- dir -> { tab, root, sha }

local function owner_file(dir)
  return vim.fs.joinpath(owners_dir, vim.fs.basename(dir) .. '.json')
end

local function under(name, dir)
  return name == dir or name:sub(1, #dir + 1) == dir .. '/'
end

local function remove_worktree(dir, root, sha)
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if under(vim.api.nvim_buf_get_name(buf), dir) and vim.bo[buf].modified and vim.bo[buf].buftype == '' then
      pcall(vim.api.nvim_buf_call, buf, function()
        vim.cmd 'silent! noautocmd write'
      end)
    end
  end
  for _, client in ipairs(vim.lsp.get_clients()) do
    if client.root_dir and under(client.root_dir, dir) then
      pcall(function()
        client:stop(true)
      end)
    end
  end
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if under(vim.api.nvim_buf_get_name(buf), dir) then
      pcall(vim.api.nvim_buf_delete, buf, { force = true })
    end
  end

  if vim.uv.fs_stat(dir) then
    -- Commits made on a detached HEAD would become unreachable: pin them to a ref.
    if sha and git(dir, { 'symbolic-ref', '-q', 'HEAD' }) ~= 0 then
      local _, head = git(dir, { 'rev-parse', 'HEAD' })
      if head ~= '' and head ~= sha then
        local ref = 'refs/commit-worktree-rescue/' .. vim.fs.basename(dir)
        git(root, { 'update-ref', ref, head })
        notify(('Commits made in the temporary worktree were kept: git branch <name> %s'):format(ref), vim.log.levels.WARN)
      end
    end
    git(dir, { 'add', '-A', '--', '.', ':(exclude)node_modules' })
    local _, _, patch = git(dir, { 'diff', '--cached', '--binary', 'HEAD' })
    if patch ~= '' then
      vim.fn.mkdir(rescue_dir, 'p')
      local file = vim.fs.joinpath(rescue_dir, ('%s-%s.patch'):format(vim.fs.basename(dir), os.date '%Y%m%d-%H%M%S'))
      vim.fn.writefile(vim.split(patch, '\n', { plain = true }), file, 'b')
      notify('Your changes in the temporary worktree were saved as a patch (apply with: git apply ' .. file .. ')', vim.log.levels.WARN)
    end
    if git(root, { 'worktree', 'remove', '--force', dir }) ~= 0 then
      vim.fn.delete(dir, 'rf')
      git(root, { 'worktree', 'prune' })
    end
  else
    git(root, { 'worktree', 'prune' })
  end
  vim.fn.delete(owner_file(dir))
  tracked[dir] = nil
end

local function owner_alive(pid)
  if pid == vim.uv.os_getpid() then
    return true
  end
  if not pid or vim.uv.kill(pid, 0) ~= 0 then
    return false
  end
  local f = io.open(('/proc/%d/cmdline'):format(pid), 'rb')
  if not f then
    return false
  end
  local cmdline = f:read 'a' or ''
  f:close()
  return cmdline:find('nvim', 1, true) ~= nil
end

-- Removes worktrees (and old rescue patches) left behind by sessions that died.
function M.sweep()
  local scan = vim.uv.fs_scandir(owners_dir)
  while scan do
    local name = vim.uv.fs_scandir_next(scan)
    if not name then
      break
    end
    local path = vim.fs.joinpath(owners_dir, name)
    local ok, info = pcall(function()
      return vim.json.decode(table.concat(vim.fn.readfile(path), '\n'))
    end)
    if not ok or type(info) ~= 'table' then
      vim.fn.delete(path)
    elseif not owner_alive(info.pid) then
      remove_worktree(info.dir, info.root, info.sha)
    end
  end
  local old = vim.uv.fs_scandir(rescue_dir)
  while old do
    local name = vim.uv.fs_scandir_next(old)
    if not name then
      break
    end
    local path = vim.fs.joinpath(rescue_dir, name)
    local stat = vim.uv.fs_stat(path)
    if stat and os.time() - stat.mtime.sec > RESCUE_KEEP_DAYS * 86400 then
      vim.fn.delete(path)
    end
  end
end

function M.worktree(root, sha, file)
  root = root or vim.fs.root(0, '.git') or vim.uv.cwd()
  local code, full = git(root, { 'rev-parse', '--verify', '--quiet', (sha or 'HEAD') .. '^{commit}' })
  if code ~= 0 then
    notify('Unknown commit: ' .. tostring(sha), vim.log.levels.ERROR)
    return
  end
  sha = full
  for dir, t in pairs(tracked) do
    if t.sha == sha and t.root == root and vim.api.nvim_tabpage_is_valid(t.tab) then
      vim.api.nvim_set_current_tabpage(t.tab)
      M.show(root, sha, file, dir)
      return
    end
  end

  local dir = vim.fs.joinpath(state_dir, ('%s-%s-%d'):format(vim.fs.basename(root), sha:sub(1, 7), vim.uv.os_getpid()))
  vim.fn.mkdir(owners_dir, 'p')
  vim.fn.writefile({ vim.json.encode { pid = vim.uv.os_getpid(), root = root, dir = dir, sha = sha } }, owner_file(dir))
  notify('Creating worktree for ' .. sha:sub(1, 7) .. ' ...')
  vim.system({ 'git', '-C', root, 'worktree', 'add', '--detach', '--quiet', dir, sha }, { text = true }, function(res)
    vim.schedule(function()
      if res.code ~= 0 then
        vim.fn.delete(owner_file(dir))
        notify('Could not create worktree: ' .. vim.trim(res.stderr or ''), vim.log.levels.ERROR)
        return
      end
      local modules = root .. '/node_modules'
      if vim.uv.fs_stat(modules) and not vim.uv.fs_lstat(dir .. '/node_modules') then
        vim.uv.fs_symlink(modules, dir .. '/node_modules')
      end
      vim.cmd 'tabnew'
      vim.cmd('tcd ' .. vim.fn.fnameescape(dir))
      tracked[dir] = { tab = vim.api.nvim_get_current_tabpage(), root = root, sha = sha }
      M.show(root, sha, file, dir)
      notify('Worktree: ' .. dir .. '  (Space vy copies the path)')
    end)
  end)
end

-- Copies the current tab's worktree path (for pointing an AI agent at it).
function M.copy_path()
  local tab = vim.api.nvim_get_current_tabpage()
  for dir, t in pairs(tracked) do
    if t.tab == tab then
      vim.fn.setreg('+', dir)
      vim.fn.setreg('"', dir)
      notify('Copied: ' .. dir)
      return dir
    end
  end
  notify 'This tab is not a temporary worktree'
end

-- Closes the current tab if it is a temporary worktree (cleanup then runs by itself).
function M.close_worktree()
  local tab = vim.api.nvim_get_current_tabpage()
  for _, t in pairs(tracked) do
    if t.tab == tab then
      if #vim.api.nvim_list_tabpages() == 1 then
        vim.cmd 'tabnew'
      end
      vim.cmd(('tabclose %d'):format(vim.api.nvim_tabpage_get_number(tab)))
      return
    end
  end
  notify 'This tab is not a temporary worktree'
end

function M.pick(mode)
  local root = vim.fs.root(0, '.git') or vim.uv.cwd()
  local _, out = git(root, { 'log', '-40', '--format=%H%x09%h  %s  (%an, %ar)' })
  local rows = {}
  for line in out:gmatch '[^\n]+' do
    local sha, label = line:match '^(%x+)\t(.*)$'
    rows[#rows + 1] = { sha = sha, label = label }
  end
  vim.ui.select(rows, {
    prompt = mode == 'worktree' and 'Check out commit into a temporary worktree' or 'View commit',
    format_item = function(r)
      return r.label
    end,
  }, function(choice)
    if choice then
      if mode == 'worktree' then
        M.worktree(root, choice.sha)
      else
        M.show(root, choice.sha)
      end
    end
  end)
end

function M.setup()
  local cmd = vim.api.nvim_create_user_command
  cmd('CommitView', function(o)
    M.show(nil, o.args ~= '' and o.args or 'HEAD')
  end, { nargs = '?', desc = 'View a commit (default HEAD) as code with inline change marks' })
  cmd('CommitViewPick', function()
    M.pick()
  end, { desc = 'Pick a recent commit to view' })
  cmd('CommitViewClear', M.clear, { desc = 'Remove CommitView change marks' })
  cmd('CommitWorktree', function(o)
    M.worktree(nil, o.args ~= '' and o.args or 'HEAD')
  end, { nargs = '?', desc = 'Check a commit out into a temporary worktree tab (auto-removed)' })
  cmd('CommitWorktreePath', M.copy_path, { desc = 'Copy this temporary worktree path to the clipboard' })
  cmd('CommitWorktreeClose', M.close_worktree, { desc = 'Close this temporary worktree tab and remove it' })
  cmd('CommitWorktreeSweep', M.sweep, { desc = 'Remove worktrees left by dead Neovim sessions (runs at startup)' })

  vim.keymap.set('n', '<leader>vc', function()
    M.show(nil, 'HEAD')
  end, { desc = 'View: current [c]ommit (HEAD) as code' })
  vim.keymap.set('n', '<leader>vp', function()
    M.pick()
  end, { desc = 'View: [p]ick a commit' })
  vim.keymap.set('n', '<leader>vw', function()
    M.pick 'worktree'
  end, { desc = 'View: pick a commit into a temporary [w]orktree' })
  vim.keymap.set('n', '<leader>vy', M.copy_path, { desc = 'View: copy temporary worktree path' })
  vim.keymap.set('n', '<leader>vx', M.close_worktree, { desc = 'View: close temporary worktree' })
  vim.keymap.set('n', '<leader>vq', M.clear, { desc = 'View: clear change marks' })

  local group = vim.api.nvim_create_augroup('commitview-worktrees', { clear = true })
  vim.api.nvim_create_autocmd('TabClosed', {
    group = group,
    callback = function()
      vim.schedule(function()
        for dir, t in pairs(vim.deepcopy(tracked)) do
          if not vim.api.nvim_tabpage_is_valid(t.tab) then
            remove_worktree(dir, t.root, t.sha)
          end
        end
      end)
    end,
  })
  vim.api.nvim_create_autocmd('VimLeavePre', {
    group = group,
    callback = function()
      for dir, t in pairs(vim.deepcopy(tracked)) do
        remove_worktree(dir, t.root, t.sha)
      end
    end,
  })
  vim.defer_fn(M.sweep, 1500)
end

return M
