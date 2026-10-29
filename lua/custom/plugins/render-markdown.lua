return {
  -- Only one inline Markdown renderer should be active at a time.
  { 'OXY2DEV/markview.nvim', enabled = false },
  {
    'MeanderingProgrammer/render-markdown.nvim',
    ft = 'markdown',
    cmd = 'RenderMarkdown',
    dependencies = { 'nvim-treesitter/nvim-treesitter', 'nvim-tree/nvim-web-devicons' },
    keys = {
      { '<leader>mi', '<cmd>RenderMarkdown toggle<CR>', desc = 'Markdown inline preview toggle' },
    },
    ---@module 'render-markdown'
    ---@type render.md.UserConfig
    opts = {}, -- Includes padded, bordered tables by default.
  },
}
