return {
  'f-person/auto-dark-mode.nvim',
  opts = {
    update_interval = 3000, -- poll every 3s as fallback (signal is preferred)
    set_dark_mode = function()
      vim.o.background = 'dark'
      vim.cmd 'colorscheme github_dark_colorblind'
    end,
    set_light_mode = function()
      vim.o.background = 'light'
      vim.cmd 'colorscheme github_light_colorblind'
    end,
  },
}
