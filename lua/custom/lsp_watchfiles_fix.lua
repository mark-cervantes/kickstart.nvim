-- Workaround for a Neovim 0.11 file-watcher leak.
--
-- When an LSP server re-registers `workspace/didChangeWatchedFiles` with the SAME
-- registration id, Neovim 0.11 starts new watchers without stopping the old ones.
-- With inotifywait installed, every leaked watcher is a separate recursive
-- `inotifywait` process holding an inotify instance. djlsp (Django templates)
-- re-registers on every watched-file change, so a long-lived session piles up
-- dozens of them (seen: 43 processes, exhausting fs.inotify.max_user_instances=128
-- and making other apps fail with "too many open files").
--
-- Fixed upstream (Neovim 0.12 `_watchfiles.register` replaces an existing id).
-- Delete this file once Neovim is >= 0.12.
if vim.fn.has 'nvim-0.12' == 1 then
  return
end

local ok, watchfiles = pcall(require, 'vim.lsp._watchfiles')
if not ok or watchfiles._dedup_patched then
  return
end

local register = watchfiles.register
watchfiles.register = function(reg, client_id)
  -- Stop any watchers already running under this registration id first.
  pcall(watchfiles.unregister, { id = reg.id, method = reg.method }, client_id)
  return register(reg, client_id)
end
watchfiles._dedup_patched = true
