return {
  'iamcco/markdown-preview.nvim',
  -- Keep a distinct checkout from the previous plugin with the same repo name.
  name = 'iamcco-markdown-preview.nvim',
  ft = { 'markdown' },
  build = function(plugin)
    vim.cmd.source(plugin.dir .. '/autoload/mkdp/util.vim')
    vim.fn['mkdp#util#install_sync']()
  end,
  init = function()
    -- Each buffer gets its own browser page, which survives buffer switches.
    vim.g.mkdp_auto_close = 0
    vim.g.mkdp_combine_preview = 0
    vim.g.mkdp_theme = 'dark'
    vim.g.mkdp_open_to_the_world = 0
  end,
  keys = {
    { '<leader>mb', '<cmd>MarkdownPreview<CR>', desc = 'Markdown browser preview' },
    { '<leader>mr', '<cmd>call mkdp#rpc#preview_refresh()<CR>', desc = 'Markdown preview refresh' },
    { '<leader>mx', '<cmd>MarkdownPreviewStop<CR>', desc = 'Markdown preview stop (all files)' },
  },
}
