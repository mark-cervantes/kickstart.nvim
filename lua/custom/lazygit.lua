local M = {}

local base_config = vim.fs.normalize '~/.config/lazygit/config.yml'
local theme_active = vim.fs.normalize '~/.config/lazygit/theme-active.yml'

-- One LazyGit per working directory: hiding the float keeps it running, so
-- reopening returns to the same panel, commit and selection.
local terminals = {}
local workspace = require 'custom.workspace'

function M.open()
  local Terminal = require('toggleterm.terminal').Terminal
  local dir = workspace.root()
  local term = terminals[dir]
  if not term then
    local cmd = ('lazygit --use-config-file %s'):format(vim.fn.shellescape(base_config .. ',' .. theme_active))
    local this
    this = Terminal:new {
      cmd = cmd,
      dir = dir,
      direction = 'float',
      hidden = true,
      on_exit = function()
        if terminals[dir] == this then
          terminals[dir] = nil
        end
      end,
    }
    terminals[dir] = this
    term = this
  end
  term.display_name = 'LazyGit · ' .. workspace.label(dir)
  term:toggle()
end

function M.hide(root)
  local term = terminals[workspace.root(root)]
  if term and term:is_open() then
    term:close()
  end
end

function M.setup()
  pcall(vim.api.nvim_del_user_command, 'LazyGit')
  vim.api.nvim_create_user_command('LazyGit', M.open, { desc = 'Open lazygit' })
end

return M
