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
      { '<leader>dw', '<cmd>DiffviewOpen<cr>', desc = 'Diff working tree' },
      { '<leader>dm', '<cmd>DiffviewOpen origin/main...HEAD<cr>', desc = 'Review branch vs origin/main' },
      { '<leader>dh', '<cmd>DiffviewFileHistory %<cr>', desc = 'File history' },
      { '<leader>dH', '<cmd>DiffviewFileHistory<cr>', desc = 'Repo history' },
      { '<leader>dq', '<cmd>DiffviewClose<cr>', desc = 'Close diffview' },
    },
  },
}
