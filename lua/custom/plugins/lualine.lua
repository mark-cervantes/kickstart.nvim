return {
  'nvim-lualine/lualine.nvim',
  event = 'VeryLazy',
  opts = function(_, opts)
    opts = opts or {}

    opts.options = opts.options or {
      theme = 'auto',
      section_separators = '',
      component_separators = '',
    }

    opts.sections = opts.sections or {}
    opts.sections.lualine_z = opts.sections.lualine_z or {}

    table.insert(opts.sections.lualine_z, {
      function()
        return '   ' .. vim.fn.wordcount().words
      end,
      cond = function()
        return vim.bo.filetype == 'markdown'
      end,
    })

    return opts
  end,
}
