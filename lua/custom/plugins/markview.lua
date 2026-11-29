return {
  'OXY2DEV/markview.nvim',
  lazy = false,
  dependencies = {
    'nvim-treesitter/nvim-treesitter',
    'nvim-tree/nvim-web-devicons',
  },
  config = function()
    require('markview').setup {}

    vim.keymap.set('n', '<leader>mi', '<cmd>Markview toggle<CR>', { desc = 'Markdown inline preview toggle' })
    vim.keymap.set('n', '<leader>mh', '<cmd>Markview HybridToggle<CR>', { desc = 'Markdown hybrid mode toggle' })
    vim.keymap.set('n', '<leader>mv', '<cmd>Markview splitToggle<CR>', { desc = 'Markdown splitview toggle' })
  end,
}
