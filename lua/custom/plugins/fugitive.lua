local function pair_worktree_tabs(code_tab, diff_tab)
  vim.t[code_tab].worktree_diff_partner = diff_tab
  vim.t[diff_tab].worktree_diff_partner = code_tab
end

local function diff_entry(view, path)
  if view.cur_entry and view.cur_entry.absolute_path == path then
    return view.cur_entry
  end
  for _, file in view.files:iter() do
    if file.absolute_path == path then
      return file
    end
  end
end

local function toggle_worktree_diff()
  local tab = vim.api.nvim_get_current_tabpage()
  local diffview = require 'diffview.lib'
  local view = diffview.get_current_view()
  if view then
    if not view.set_file_by_path or view.rev_arg then
      vim.notify 'Use gf to open the live file from this review.'
      return
    end
    if not view:infer_cur_file() then
      vim.notify 'Select a changed file to open in code view.'
      return
    end
    require('diffview.actions').goto_file_edit()
    local code_tab = vim.api.nvim_get_current_tabpage()
    if code_tab ~= tab then
      pair_worktree_tabs(code_tab, tab)
    end
    return
  end

  local paired_tab = vim.t.worktree_diff_partner
  local paired_view = paired_tab and diffview.tabpage_to_view(paired_tab)
  if paired_view and vim.api.nvim_tabpage_is_valid(paired_tab) and vim.t[paired_tab].worktree_diff_partner == tab then
    local path = vim.api.nvim_buf_get_name(0)
    local is_file = vim.bo.buftype == '' and path ~= ''
    vim.api.nvim_set_current_tabpage(paired_tab)
    if is_file then
      local entry = diff_entry(paired_view, path)
      if entry then
        paired_view:set_file(entry, true, true)
        return
      end
      -- The file may have changed on disk since this tab was last active.
      paired_view:update_files(function(err)
        if err or vim.api.nvim_get_current_tabpage() ~= paired_tab then
          return
        end
        local file = diff_entry(paired_view, path)
        if file then
          paired_view:set_file(file, true, true)
        else
          vim.api.nvim_set_current_tabpage(tab)
          vim.notify('No working-tree diff for ' .. vim.fn.fnamemodify(path, ':t'), vim.log.levels.INFO)
        end
      end)
    end
    return
  end

  vim.cmd.DiffviewOpen()
  local diff_tab = vim.api.nvim_get_current_tabpage()
  if diff_tab ~= tab and diffview.get_current_view() then
    pair_worktree_tabs(tab, diff_tab)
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
      { '<leader>dw', toggle_worktree_diff, desc = 'Toggle file between code and working-tree diff' },
      { '<leader>dm', '<cmd>ReviewDiff<cr>', desc = 'Review branch against remote default' },
      { '<leader>dh', '<cmd>DiffviewFileHistory %<cr>', desc = 'File history' },
      { '<leader>dH', '<cmd>DiffviewFileHistory<cr>', desc = 'Repo history' },
      { '<leader>dq', '<cmd>DiffviewClose<cr>', desc = 'Close diffview' },
    },
  },
}
