local M = {}

local base_config = vim.fs.normalize '~/.config/lazygit/config.yml'
local theme_active = vim.fs.normalize '~/.config/lazygit/theme-active.yml'

-- One LazyGit per working directory: hiding the float keeps it running, so
-- reopening returns to the same panel, commit and selection.
local term, term_dir

function M.open()
  local Terminal = require('toggleterm.terminal').Terminal
  local dir = vim.fn.getcwd()
  if term and term_dir ~= dir then
    pcall(function()
      term:shutdown()
    end)
    term = nil
  end
  if not term then
    local cmd = ('lazygit --use-config-file %s'):format(vim.fn.shellescape(base_config .. ',' .. theme_active))
    local this
    this = Terminal:new {
      cmd = cmd,
      dir = dir,
      direction = 'float',
      hidden = true,
      on_exit = function()
        if term == this then
          term = nil
        end
      end,
    }
    term, term_dir = this, dir
  end
  term:toggle()
end

function M.hide()
  if term and term:is_open() then
    term:close()
  end
end

function M.setup()
  pcall(vim.api.nvim_del_user_command, 'LazyGit')
  vim.api.nvim_create_user_command('LazyGit', M.open, { desc = 'Open lazygit' })
end

return M
