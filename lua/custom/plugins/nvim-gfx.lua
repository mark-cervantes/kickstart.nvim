return {
  {
    dir = vim.fn.stdpath('data') .. '/nvim-gfx-tmux-fixed',
    name = 'nvim-gfx-tmux-fixed',
    lazy = false, -- BufReadPost must be registered before opening an image.
    config = function()
      require('nvim-gfx').setup()
    end,
  },
}
