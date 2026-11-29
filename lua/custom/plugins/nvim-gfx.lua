local viewer_dir = vim.fn.stdpath('data') .. '/nvim-gfx-tmux-fixed'

return {
  {
    dir = viewer_dir,
    name = 'nvim-gfx-tmux-fixed',
    enabled = vim.fn.isdirectory(viewer_dir) == 1,
    lazy = false, -- BufReadPost must be registered before opening an image.
    config = function()
      require('nvim-gfx').setup()
    end,
  },
}
