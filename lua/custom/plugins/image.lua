return {
  {
    "3rd/image.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    build = false, -- The ImageMagick CLI processor does not need LuaRocks.
    config = function()
      if vim.uv.guess_handle(1) ~= "tty" then
        return
      end
      require("image").setup({
        backend = "kitty",
        processor = "magick_cli",
        integrations = {
          markdown = {
            enabled = true,
            clear_in_insert_mode = false,
            download_remote_images = true,
            only_render_image_at_cursor = false,
            filetypes = { "markdown", "vimwiki" },
          },
        },
        max_width = nil,
        max_height = nil,
        max_width_window_percentage = nil,
        max_height_window_percentage = 100,
        window_overlap_clear_enabled = true,
        window_overlap_clear_ft_ignore = { "cmp_menu", "cmp_docs", "" },
        editor_only_render_when_focused = false,
        tmux_show_only_in_active_window = false,
        -- nvim-gfx owns standalone PNG/JPEG/WebP buffers; keep image.nvim for documents and GIFs.
        hijack_file_patterns = { "*.gif" },
      })
    end,
  },
}
