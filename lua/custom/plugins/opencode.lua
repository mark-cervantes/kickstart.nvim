return {
  'NickvanDyke/opencode.nvim',
  dependencies = {
    -- Recommended for `ask()` and `select()`.
    -- Required for `snacks` provider.
    ---@module 'snacks' <- Loads `snacks.nvim` types for configuration intellisense.
    { 'folke/snacks.nvim', opts = { input = {}, picker = {}, terminal = {} } },
  },
  config = function()
    ---@type opencode.Opts
    vim.g.opencode_opts = {
      -- Your configuration, if any — see `lua/opencode/config.lua`, or "goto definition".
    }

    -- Required for `opts.events.reload`.
    vim.o.autoread = true

    -- Recommended/example keymaps.
    vim.keymap.set({ 'n', 'x' }, '<C-a>', function()
      require('opencode').ask '@this: '
    end, { desc = 'Ask opencode' })
    vim.keymap.set({ 'n', 'x' }, '<C-x>', function()
      require('opencode').select()
    end, { desc = 'Execute opencode action…' })
    vim.keymap.set({ 'n', 'x' }, 'ga', function()
      require('opencode').prompt '@this'
    end, { desc = 'Add to opencode' })
    local workspace = require 'custom.workspace'
    local function terminal_options()
      local root = workspace.root()
      return {
        cwd = root,
        count = 1,
        win = {
          position = 'right',
          width = 0.4,
          on_win = function(win)
            workspace.agent_pane(win, 'OpenCode')
          end,
        },
      }
    end
    local function toggle_opencode()
      Snacks.terminal.toggle('opencode', terminal_options())
    end
    vim.api.nvim_create_user_command('OpencodeHardReset', function()
      local opts = terminal_options()
      local term = Snacks.terminal.get('opencode', { cwd = opts.cwd, count = 1, create = false })
      if term then
        term:close() -- Wiping this owned terminal stops its job, not the shared service.
      end
      Snacks.terminal.get('opencode', opts)
    end, { desc = 'Restart only this worktree’s OpenCode terminal' })
    vim.keymap.set({ 'n', 't' }, '<A-o>', toggle_opencode, { desc = 'Toggle opencode' })
    vim.keymap.set('n', '<leader>ao', toggle_opencode, { desc = 'Toggle opencode' })
    vim.keymap.set('n', '<S-C-u>', function()
      require('opencode').command 'session.half.page.up'
    end, { desc = 'opencode half page up' })
    vim.keymap.set('n', '<S-C-d>', function()
      require('opencode').command 'session.half.page.down'
    end, { desc = 'opencode half page down' })
    -- You may want these if you stick with the opinionated "<C-a>" and "<C-x>" above — otherwise consider "<leader>o".
    vim.keymap.set('n', '+', '<C-a>', { desc = 'Increment', noremap = true })
    vim.keymap.set('n', '-', '<C-x>', { desc = 'Decrement', noremap = true })
  end,
}
