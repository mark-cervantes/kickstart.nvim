return {
  {
    dir = vim.fn.stdpath('data') .. '/nvim-gfx-tmux',
    name = 'nvim-gfx-tmux',
    lazy = false, -- BufReadPost must be registered before opening an image.
    config = function()
      require('nvim-gfx').setup()
    end,
  },
}
