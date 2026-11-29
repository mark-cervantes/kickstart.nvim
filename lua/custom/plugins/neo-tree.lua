return {
  {
    'nvim-neo-tree/neo-tree.nvim',
    branch = 'v3.x',
    dependencies = {
      'nvim-lua/plenary.nvim',
      'MunifTanjim/nui.nvim',
      'nvim-tree/nvim-web-devicons',
    },
    config = function()
      local neo_tree = require 'neo-tree'
      local neo_tree_command = require 'neo-tree.command'

      neo_tree.setup {
        close_if_last_window = true,
        popup_border_style = 'rounded',
        enable_git_status = true,
        enable_diagnostics = true,
        sources = { 'filesystem', 'buffers', 'git_status' },
        source_selector = {
          winbar = true,
          statusline = false,
          sources = {
            { source = 'filesystem', display_name = '󰉓 Files' },
            { source = 'buffers', display_name = '󰈚 Buffers' },
            { source = 'git_status', display_name = '󰊢 Git' },
          },
        },
        default_component_configs = {
          icon = {
            folder_closed = '󰉋',
            folder_open = '󰝰',
            folder_empty = '󰉖',
            folder_empty_open = '󰷏',
          },
          indent = {
            padding = 1,
            with_markers = true,
            indent_marker = '│',
          },
        },
        window = {
          position = 'left',
          width = 36,
          mappings = {
            ['<space>'] = 'toggle_node',
            ['o'] = 'open',
            ['s'] = 'open_split',
            ['v'] = 'open_vsplit',
            ['t'] = 'open_tabnew',
            ['a'] = 'add',
            ['d'] = 'delete',
            ['r'] = 'rename',
            ['h'] = 'close_node',
            ['l'] = 'open',
            ['.'] = 'set_root',
            ['R'] = 'refresh',
            -- nvim-gfx handles standalone files; image.nvim still previews GIFs.
            ['P'] = function(state)
              local node = state.tree:get_node()
              local path = node and node:get_id() or ''
              if path:lower():match('%.png$') or path:lower():match('%.jpe?g$') or path:lower():match('%.webp$') then
                state.commands.open(state)
              else
                state.config = { use_float = false, use_image_nvim = true, use_snacks_image = false }
                state.commands.toggle_preview(state)
              end
            end,
          },
        },
        filesystem = {
          bind_to_cwd = false,
          follow_current_file = { enabled = true },
          use_libuv_file_watcher = true,
          filtered_items = {
            visible = false,
            hide_dotfiles = true,
            hide_gitignored = true,
            hide_by_name = { 'node_modules' },
          },
          window = {
            mappings = {
              ['l'] = 'open',
              ['h'] = 'close_node',
              ['/'] = { 'fuzzy_finder', config = { keep_filter_on_submit = true } },
              ['<esc>'] = 'clear_filter',
              ['<leader>x'] = { function(state)
                require('custom.run-script').run(state)
              end, desc = 'Run selected script' },
            },
          },
        },
        git_status = {
          window = {
            position = 'float',
            mappings = {
              ['A'] = 'git_add_all',
              ['ga'] = 'git_add_file',
              ['gu'] = 'git_unstage_file',
              ['gr'] = 'git_revert_file',
            },
          },
        },
      }

      local function open_left_source(source, opts)
        neo_tree_command.execute(vim.tbl_extend('force', {
          action = 'focus',
          source = source,
          position = 'left',
        }, opts or {}))
      end

      vim.keymap.set('n', '<leader>e', function()
        open_left_source('filesystem', { toggle = true, reveal = true })
      end, { noremap = true, silent = true, desc = 'Explorer: toggle filesystem' })

      vim.keymap.set('n', '<leader>ge', function()
        open_left_source('filesystem', { toggle = true, reveal = true })
      end, { noremap = true, silent = true, desc = 'Git: open filesystem tree' })

      vim.keymap.set('n', '<leader>gE', function()
        open_left_source('filesystem', { reveal = true })
      end, { noremap = true, silent = true, desc = 'Git: reveal current file in tree' })

      vim.keymap.set('n', '<leader>gt', function()
        neo_tree_command.execute {
          action = 'focus',
          source = 'git_status',
          position = 'float',
          toggle = true,
        }
      end, { noremap = true, silent = true, desc = 'Git: Neo-tree git status (float)' })
    end,
  },

  {
    'antosha417/nvim-lsp-file-operations',
    dependencies = {
      'nvim-lua/plenary.nvim',
      'nvim-neo-tree/neo-tree.nvim',
    },
    config = function()
      require('lsp-file-operations').setup()
    end,
  },

  {
    's1n7ax/nvim-window-picker',
    version = '2.*',
    config = function()
      require('window-picker').setup {
        filter_rules = {
          include_current_win = false,
          autoselect_one = true,
          bo = {
            filetype = { 'neo-tree', 'neo-tree-popup', 'notify' },
            buftype = { 'terminal', 'quickfix' },
          },
        },
      }
    end,
  },
}
