-- Persistent scratchpad (snacks.nvim). Floating, saved to disk per cwd, so
-- opening a file from neo-tree can never replace or lose it.
return {
  'folke/snacks.nvim',
  opts = { scratch = {} },
  keys = {
    {
      '<leader>.',
      function()
        Snacks.scratch()
      end,
      desc = 'Toggle scratchpad',
    },
    {
      '<leader>S',
      function()
        Snacks.scratch.select()
      end,
      desc = 'Select scratchpad',
    },
  },
}
