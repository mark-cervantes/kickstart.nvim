local function toggle_worktree_diff()
  local tab = vim.api.nvim_get_current_tabpage()
  local paired_tab = vim.t.worktree_diff_partner
  if paired_tab and vim.api.nvim_tabpage_is_valid(paired_tab) then
    vim.api.nvim_set_current_tabpage(paired_tab)
    return
  end

  local diffview = require 'diffview.lib'
  if diffview.get_current_view() then
    vim.notify 'Use gf to open the live file, or <leader>dq to close this Diffview tab.'
    return
  end

  vim.cmd.DiffviewOpen()
  local diff_tab = vim.api.nvim_get_current_tabpage()
  if diff_tab ~= tab and diffview.get_current_view() then
    vim.t[tab].worktree_diff_partner = diff_tab
    vim.t[diff_tab].worktree_diff_partner = tab
  end
end

return {
  {
    'tpope/vim-fugitive',
    dependencies = {
      'tpope/vim-rhubarb',
    },
    keys = {
      { '<leader>gs', '<cmd>Git<cr>', desc = 'Git status' },
      { '<leader>gc', '<cmd>Git commit<cr>', desc = 'Git commit' },
      { '<leader>gb', '<cmd>Git blame<cr>', desc = 'Git blame' },
      { '<leader>gp', '<cmd>Git push<cr>', desc = 'Git push' },
      { '<leader>gl', '<cmd>Git pull<cr>', desc = 'Git pull' },
      { '<leader>gd', '<cmd>Gvdiffsplit<cr>', desc = 'Diff current file (vimdiff)' },
      { '<leader>df', '<cmd>Gvdiffsplit<cr>', desc = 'Diff current file (vimdiff)' },
    },
  },

  {
    'sindrets/diffview.nvim',
    dependencies = {
      'nvim-lua/plenary.nvim',
    },
    opts = {
      enhanced_diff_hl = true,
      use_icons = true,
      file_panel = {
        win_config = {
          position = 'left',
          width = 40,
        },
      },
      hooks = {
        diff_buf_win_enter = function()
          require('custom.diffview_layout').on_win_enter()
        end,
      },
      keymaps = {
        view = {
          {
            'n',
            '<C-w>=',
            function()
              require('custom.diffview_layout').rebalance()
            end,
            { desc = 'Rebalance Diffview windows' },
          },
        },
        file_panel = {
          {
            'n',
            '<C-w>=',
            function()
              require('custom.diffview_layout').rebalance()
            end,
            { desc = 'Rebalance Diffview windows' },
          },
        },
      },
    },
    keys = {
      { '<leader>do', '<cmd>DiffviewOpen<cr>', desc = 'Open diffview' },
      { '<leader>dw', toggle_worktree_diff, desc = 'Toggle working-tree diff' },
      { '<leader>dm', '<cmd>ReviewDiff<cr>', desc = 'Review branch against remote default' },
      { '<leader>dh', '<cmd>DiffviewFileHistory %<cr>', desc = 'File history' },
      { '<leader>dH', '<cmd>DiffviewFileHistory<cr>', desc = 'Repo history' },
      { '<leader>dq', '<cmd>DiffviewClose<cr>', desc = 'Close diffview' },
    },
  },
}
