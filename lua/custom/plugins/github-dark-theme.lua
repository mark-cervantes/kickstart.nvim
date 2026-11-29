return {
  'projekt0n/github-nvim-theme',
  name = 'github-theme',
  lazy = false,
  priority = 1000,
  config = function()
    require('github-theme').setup {}

    -- Sync lazygit theme whenever the colorscheme changes.
    -- auto-dark-mode.nvim will trigger this on system theme changes.
    vim.api.nvim_create_autocmd('ColorScheme', {
      group = vim.api.nvim_create_augroup('github-theme-lazygit-sync', { clear = true }),
      callback = function()
        local dark = vim.fs.normalize '~/.config/lazygit/theme-dark.yml'
        local light = vim.fs.normalize '~/.config/lazygit/theme-light.yml'
        local active = vim.o.background == 'dark' and dark or light
        vim.fn.system { 'cp', active, vim.fs.normalize '~/.config/lazygit/theme-active.yml' }
      end,
    })

    -- Initial colorscheme is set by auto-dark-mode.nvim based on system.
    -- Fallback only if that plugin is somehow not loaded.
    if vim.o.background == '' then
      vim.cmd 'colorscheme github_dark_colorblind'
    end
  end,
}
