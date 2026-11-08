local M = {}

-- Commit-by-commit review queue. Never rewrites history: edits go on a
-- review/<branch>@<time> branch as ordinary commits.
M.state = nil

local function git(root, args, raw)
  local cmd = vim.list_extend({ 'git', '-C', root }, args)
  local res = vim.system(cmd, { text = true }):wait()
  local out = res.stdout or ''
  return res.code, raw and out or vim.trim(out), vim.trim(res.stderr or '')
end

local function notify(message, level)
  vim.notify(message, level or vim.log.levels.INFO, { title = 'Review' })
end

local function repo_root()
  if M.state then
    return M.state.root
  end
  local name = vim.api.nvim_buf_get_name(0)
  local dir = vim.uv.cwd()
  if name ~= '' and not name:find '^%a[%w+.-]*://' then
    dir = vim.fs.dirname(name)
  end
  local res = vim.system({ 'git', '-C', dir, 'rev-parse', '--show-toplevel' }, { text = true }):wait()
  if res.code ~= 0 then
    notify('Not inside a Git repository', vim.log.levels.ERROR)
    return nil
  end
  return vim.trim(res.stdout)
end

-- review/<key>@<time> branches share the marker of the branch they came from.
local function branch_info(root)
  local code, branch = git(root, { 'symbolic-ref', '--short', 'HEAD' })
  if code ~= 0 then
    notify('Detached HEAD: check out the branch that holds the commits to review', vim.log.levels.ERROR)
    return nil
  end
  local key = branch:match '^review/(.+)@[^@]+$'
  return { branch = branch, key = key or branch, tip = key and ('refs/heads/' .. key) or branch }
end

local function marker_ref(key)
  return 'refs/review/' .. key
end

local function partial_key(key)
  return 'review.' .. key .. '.partial'
end

local function read_marker(root, key)
  local code, sha = git(root, { 'rev-parse', '--verify', '--quiet', marker_ref(key) .. '^{commit}' })
  return code == 0 and sha or nil
end

local function describe(root, shas)
  local args = { 'log', '--no-walk=unsorted', '--format=%h%x09%an%x09%s' }
  vim.list_extend(args, shas)
  local code, out = git(root, args)
  local rows = {}
  if code ~= 0 then
    return rows
  end
  for line in out:gmatch '[^\n]+' do
    local short, author, subject = line:match '^([^\t]*)\t([^\t]*)\t(.*)$'
    rows[#rows + 1] = { short = short, author = author, subject = subject }
  end
  return rows
end

function M.open_diff(root, sha)
  pcall(function()
    require('lazy').load { plugins = { 'diffview.nvim' } }
  end)
  pcall(vim.cmd, 'DiffviewClose')
  vim.cmd(('DiffviewOpen %s^! -C%s'):format(sha, vim.fn.fnameescape(root)))
end

local function show(index)
  local s = M.state
  s.index = index
  local row = describe(s.root, { s.queue[index] })[1] or { short = s.queue[index], author = '', subject = '' }
  M.open_diff(s.root, s.queue[index])
  notify(('[%d/%d] %s  %s  (%s)'):format(index, #s.queue, row.short, row.subject, row.author))
end

function M.start(base)
  local root = repo_root()
  if not root then
    return
  end
  local info = branch_info(root)
  if not info then
    return
  end
  base = (base and base ~= '') and base or read_marker(root, info.key)
  if not base then
    notify('No review marker yet. Start with a base, e.g. :ReviewStart HEAD~10', vim.log.levels.WARN)
    return
  end
  local code, base_sha = git(root, { 'rev-parse', '--verify', '--quiet', base .. '^{commit}' })
  if code ~= 0 then
    notify('Unknown base: ' .. base, vim.log.levels.ERROR)
    return
  end
  if git(root, { 'merge-base', '--is-ancestor', base_sha, info.tip }) ~= 0 then
    notify(('%s is not an ancestor of %s (was history rewritten?). Pick another base.'):format(base, info.tip), vim.log.levels.ERROR)
    return
  end
  local _, mainline = git(root, { 'rev-list', '--first-parent', info.tip })
  if not (' ' .. mainline:gsub('\n', ' ') .. ' '):find(' ' .. base_sha .. ' ', 1, true) then
    notify(('%s sits on a merged feature branch. Use a commit on the main line of %s (e.g. the merge commit).'):format(base, info.tip), vim.log.levels.ERROR)
    return
  end

  -- Walk the main line oldest-first; each step is one unit (a lone commit, or
  -- the commits a merge brought in). Progress is exact at unit boundaries.
  local _, chain = git(root, { 'rev-list', '--reverse', '--first-parent', base_sha .. '..' .. info.tip })
  local queue, meta, previous = {}, {}, base_sha
  for unit in chain:gmatch '%x+' do
    local _, out = git(root, { 'rev-list', '--reverse', '--topo-order', '--no-merges', unit .. '^1..' .. unit })
    local shas = {}
    for sha in out:gmatch '%x+' do
      shas[#shas + 1] = sha
    end
    for i, sha in ipairs(shas) do
      queue[#queue + 1] = sha
      meta[#queue] = { unit = unit, prev = previous, last = i == #shas }
    end
    previous = unit
  end

  local _, partial = git(root, { 'config', '--local', '--get', partial_key(info.key) })
  if partial ~= '' and base_sha == read_marker(root, info.key) then
    for i, sha in ipairs(queue) do
      if sha == partial and meta[i].unit == meta[1].unit then
        queue = vim.list_slice(queue, i + 1)
        meta = vim.list_slice(meta, i + 1)
        break
      end
    end
  end

  if #queue == 0 then
    notify('Nothing to review after ' .. base)
    return
  end
  M.state = { root = root, key = info.key, queue = queue, meta = meta, index = 1 }
  show(1)
end

local function require_state()
  if not M.state then
    notify('No active review. Start one with :ReviewStart', vim.log.levels.WARN)
  end
  return M.state
end

function M.next()
  local s = require_state()
  if not s then
    return
  end
  if s.index >= #s.queue then
    notify 'Last commit in the queue. Use :ReviewDone to finish.'
    return
  end
  show(s.index + 1)
end

function M.prev()
  local s = require_state()
  if not s then
    return
  end
  if s.index <= 1 then
    notify 'Already at the first commit'
    return
  end
  show(s.index - 1)
end

function M.quit()
  if M.state then
    pcall(vim.cmd, 'DiffviewClose')
    M.state = nil
  end
end

-- Marks everything up to the current commit as reviewed, then advances.
-- Finishing a unit moves the main-line marker; mid-unit progress is kept as
-- a "partial" pointer so a resume skips what you already read.
function M.done()
  local s = require_state()
  if not s then
    return
  end
  local sha, meta = s.queue[s.index], s.meta[s.index]
  local code, _, err = git(s.root, { 'update-ref', marker_ref(s.key), meta.last and meta.unit or meta.prev })
  if code == 0 then
    if meta.last then
      git(s.root, { 'config', '--local', '--unset', partial_key(s.key) })
    else
      code, _, err = git(s.root, { 'config', '--local', partial_key(s.key), sha })
    end
  end
  if code ~= 0 then
    notify('Could not save progress: ' .. err, vim.log.levels.ERROR)
    return
  end
  if s.index >= #s.queue then
    M.quit()
    notify('Review complete. Next :ReviewStart begins after ' .. sha:sub(1, 7))
    return
  end
  show(s.index + 1)
end

function M.list()
  local s = require_state()
  if not s then
    return
  end
  local rows = describe(s.root, s.queue)
  local items = {}
  for i, row in ipairs(rows) do
    items[i] = ('%s %2d  %s  %s  (%s)'):format(i == s.index and '▶' or ' ', i, row.short, row.subject, row.author)
  end
  vim.ui.select(items, { prompt = 'Review queue' }, function(_, idx)
    if idx and M.state then
      show(idx)
    end
  end)
end

-- Returns a read-only buffer holding `path` as it was at `sha` (created once, then reused).
function M.snapshot_buf(root, sha, path)
  local name = ('review://%s/%s'):format(sha:sub(1, 7), path)
  local buf = vim.fn.bufnr(name)
  if buf ~= -1 then
    return buf
  end
  local code, content = git(root, { 'show', sha .. ':' .. path }, true)
  if code ~= 0 then
    return nil
  end
  buf = vim.api.nvim_create_buf(true, true)
  vim.api.nvim_buf_set_name(buf, name)
  local lines = vim.split((content:gsub('\n$', '')), '\n', { plain = true })
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].buftype = 'nofile'
  vim.bo[buf].modifiable = false
  vim.bo[buf].filetype = vim.filetype.match { filename = path, contents = lines } or ''
  vim.b[buf].review = { root = root, sha = sha, path = path }
  return buf
end

function M.open_snapshot(root, sha, path, line)
  local buf = M.snapshot_buf(root, sha, path)
  if not buf then
    notify(('%s does not exist at %s'):format(path, sha:sub(1, 7)), vim.log.levels.WARN)
    return
  end
  vim.api.nvim_set_current_buf(buf)
  if line then
    pcall(vim.api.nvim_win_set_cursor, 0, { line, 0 })
  end
end

function M.files()
  local s = require_state()
  if not s then
    return
  end
  local sha = s.queue[s.index]
  local _, out = git(s.root, { 'ls-tree', '-r', '--name-only', sha })
  local paths = vim.split(out, '\n', { plain = true, trimempty = true })
  vim.ui.select(paths, { prompt = ('Files at %s'):format(sha:sub(1, 7)) }, function(path)
    if path then
      M.open_snapshot(s.root, sha, path)
    end
  end)
end

-- Translates a line number in `sha:path` to the working-tree file.
-- Returns the new line and whether that line itself was changed since.
function M.map_line(root, sha, path, line)
  local code, diff = git(root, { 'diff', '-U0', '--no-color', sha, '--', path })
  if code ~= 0 then
    return line, false
  end
  local delta = 0
  for header in diff:gmatch '[^\n]+' do
    local a, b, c, d = header:match '^@@ %-(%d+),?(%d*) %+(%d+),?(%d*) @@'
    if a then
      a, c = tonumber(a), tonumber(c)
      b = b == '' and 1 or tonumber(b)
      d = d == '' and 1 or tonumber(d)
      local first = b == 0 and a + 1 or a
      if line < first then
        break
      end
      local old_after = b == 0 and a + 1 or a + b
      if line < old_after then
        return math.max(1, d == 0 and c + 1 or c), true
      end
      delta = (d == 0 and c + 1 or c + d) - old_after
    end
  end
  return line + delta, false
end

-- From a review:// snapshot, jump to the same place in the live file.
function M.edit_here()
  local info = vim.b.review
  if not info then
    notify('Not in a snapshot buffer. In Diffview use gf to open the live file.', vim.log.levels.WARN)
    return
  end
  local full = info.root .. '/' .. info.path
  if vim.fn.filereadable(full) == 0 then
    notify(info.path .. ' no longer exists in this checkout (renamed or removed).', vim.log.levels.WARN)
    return
  end
  local line, changed = M.map_line(info.root, info.sha, info.path, vim.api.nvim_win_get_cursor(0)[1])
  vim.cmd.edit(vim.fn.fnameescape(full))
  pcall(vim.api.nvim_win_set_cursor, 0, { line, 0 })
  if changed then
    notify 'That line has changed since this commit; landed on the nearest changed code.'
  end
end

function M.branch()
  local root = repo_root()
  if not root then
    return
  end
  local info = branch_info(root)
  if not info then
    return
  end
  if info.branch ~= info.key then
    notify('Already on review branch ' .. info.branch)
    return
  end
  local name = ('review/%s@%s'):format(info.key, os.date '%Y%m%d-%H%M%S')
  local code, _, err = git(root, { 'switch', '-c', name })
  if code ~= 0 then
    notify('Could not create review branch: ' .. err, vim.log.levels.ERROR)
    return
  end
  local _, dirty = git(root, { 'status', '--porcelain', '--untracked-files=no' })
  notify(('On %s. Commit small fixes here; merge it back when done.%s'):format(name, dirty ~= '' and '\nNote: your uncommitted changes came with you.' or ''))
  return name
end

function M.setup()
  local cmd = vim.api.nvim_create_user_command
  cmd('ReviewStart', function(o)
    M.start(o.args)
  end, { nargs = '?', desc = 'Start reviewing commits after a base (or the saved marker)' })
  cmd('ReviewNext', M.next, { desc = 'Review: next commit' })
  cmd('ReviewPrev', M.prev, { desc = 'Review: previous commit' })
  cmd('ReviewDone', M.done, { desc = 'Review: mark reviewed through here, then advance' })
  cmd('ReviewList', M.list, { desc = 'Review: pick a commit from the queue' })
  cmd('ReviewFiles', M.files, { desc = 'Review: browse the full tree at this commit' })
  cmd('ReviewEdit', M.edit_here, { desc = 'Review: jump from snapshot to live file' })
  cmd('ReviewBranch', M.branch, { desc = 'Review: create a review/<branch> branch for edits' })
  cmd('ReviewQuit', M.quit, { desc = 'Review: close without saving progress' })

  local map = function(lhs, rhs, desc)
    vim.keymap.set('n', lhs, rhs, { desc = 'Review: ' .. desc })
  end
  map('<leader>rs', function()
    local root = repo_root()
    local info = root and branch_info(root)
    if info and not read_marker(root, info.key) then
      vim.ui.input({ prompt = 'Review commits after (ref): ', default = 'HEAD~10' }, function(base)
        if base and base ~= '' then
          M.start(base)
        end
      end)
    elseif info then
      M.start()
    end
  end, '[s]tart / resume')
  map('<leader>rn', M.next, '[n]ext commit')
  map('<leader>rp', M.prev, '[p]revious commit')
  map('<leader>rd', M.done, '[d]one, mark reviewed')
  map('<leader>rl', M.list, '[l]ist queue')
  map('<leader>rf', M.files, '[f]iles at this commit')
  map('<leader>re', M.edit_here, '[e]dit live file')
  map('<leader>rb', M.branch, '[b]ranch for edits')
  map('<leader>rq', M.quit, '[q]uit')
end

return M
