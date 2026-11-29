return {
  'akinsho/toggleterm.nvim',
  version = '*',
  config = function()
    require('toggleterm').setup {
      size = function(term)
        if term.direction == 'horizontal' then
          return 12
        elseif term.direction == 'vertical' then
          return math.floor(vim.o.columns * 0.4)
        end
      end,
      open_mapping = [[<A-t>]], -- toggle last terminal
      hide_numbers = true,
      shade_terminals = true,
      shading_factor = 2,
      start_in_insert = true,
      insert_mappings = true,
      persist_size = false,
      direction = 'float',
      float_opts = {
        border = 'rounded',
      },
    }

    require('custom.lazygit').setup()

    local map = vim.keymap.set

    -- === CORE ===

    -- toggle last used terminal
    map({ 'n', 't' }, '<A-t>', '<cmd>ToggleTerm<CR>', { silent = true })

    -- create NEW terminal (always new instance)
    map('n', '<A-n>', function()
      local Terminal = require('toggleterm.terminal').Terminal
      Terminal:new({}):toggle()
    end, { silent = true })

    map('n', '<leader>gg', '<cmd>LazyGit<CR>', { desc = 'Open LazyGit', silent = true })

    -- kill current terminal
    map('n', '<A-x>', '<cmd>ToggleTermToggleAll<CR><cmd>bd!<CR>', { silent = true })

    -- cycle forward
    map('n', '<A-]>', '<cmd>ToggleTermNext<CR>', { silent = true })

    -- cycle backward
    map('n', '<A-[>', '<cmd>ToggleTermPrev<CR>', { silent = true })

    -- === DIRECTIONS ===

    map('n', '<A-f>', '<cmd>ToggleTerm direction=float<CR>', { silent = true })
    map('n', '<A-h>', '<cmd>ToggleTerm direction=horizontal<CR>', { silent = true })
    map('n', '<A-v>', '<cmd>ToggleTerm direction=vertical<CR>', { silent = true })

    -- === TERMINAL MODE QUALITY OF LIFE ===

    -- escape terminal mode
    map('t', '<Esc>', [[<C-\><C-n>]], { silent = true })

    -- window navigation (tmux-like)
    map('t', '<A-h>', [[<C-\><C-n><C-w>h]], { silent = true })
    map('t', '<A-j>', [[<C-\><C-n><C-w>j]], { silent = true })
    map('t', '<A-k>', [[<C-\><C-n><C-w>k]], { silent = true })
    map('t', '<A-l>', [[<C-\><C-n><C-w>l]], { silent = true })

    -- === OPTIONAL: resize ===
    map('n', '<A-=>', '<cmd>resize +2<CR>', { silent = true })
    map('n', '<A-->', '<cmd>resize -2<CR>', { silent = true })
    map('n', '<A-,>', '<cmd>vertical resize -2<CR>', { silent = true })
    map('n', '<A-.>', '<cmd>vertical resize +2<CR>', { silent = true })
  end,
}
