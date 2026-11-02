local M = {}

M.panel_width = 40

local function is_null(win)
  local name = vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(win))
  return name:match 'diffview://null$' ~= nil
end

local function is_panel(win)
  local ft = vim.bo[vim.api.nvim_win_get_buf(win)].filetype
  return ft == 'DiffviewFiles' or ft == 'DiffviewFileHistory'
end

-- Restores the file panel to its configured width and splits the rest evenly.
-- An added/deleted file has an empty "null" side: that side is squeezed to one
-- column so the real file gets the full width.
function M.rebalance()
  local wins = vim.api.nvim_tabpage_list_wins(0)
  local content, null, panel = {}, nil, nil
  for _, win in ipairs(wins) do
    if vim.api.nvim_win_get_config(win).relative == '' then
      if is_panel(win) then
        panel = win
      else
        content[#content + 1] = win
        if is_null(win) then
          null = win
        end
      end
    end
  end
  if #content ~= 2 then
    return
  end
  for _, win in ipairs(content) do
    vim.wo[win].winfixwidth = false
  end
  if panel then
    vim.api.nvim_win_set_width(panel, M.panel_width)
  end
  vim.cmd 'wincmd ='
  if null then
    vim.wo[null].winfixwidth = true
    vim.api.nvim_win_set_width(null, 1)
  end
end

function M.on_win_enter()
  vim.schedule(function()
    pcall(M.rebalance)
  end)
end

return M
