# Mark’s Neovim workbench

My starting point for an AI-native editor is **visibility into the engineering
work**. When an agent says “fixed,” I want to see which checkout it worked in,
read the patch, rerun the check that originally failed, and decide which hunks
to commit. That evidence should be available even after I close the chat.

This fork of [kickstart.nvim](https://github.com/nvim-lua/kickstart.nvim) puts
those answers in the editor: pane titles identify the worktree, Diffview and
LazyGit show the changes, and `:CheckOutput` shows what the last check actually
ran and how it exited. Claude Code and OpenCode are two ways to do the work;
the same review tools apply when I write the patch myself.

The original annotated setup lives in [`init.lua`](init.lua); fork-specific
plugins and workflows live in [`lua/custom/`](lua/custom/).

**Start with a task:** [Trace unfamiliar code, fix a bug, ship a feature, or review
an agent’s commits](doc/use-cases.md). For commands, examples and troubleshooting,
see the [installed engineering workflows](doc/engineering-workflows.md).
For the installed worktree workflow, see [keep an agent and LazyGit open while navigating](doc/worktree-sessions.md).

## What this fork adds

| Area | What's different from upstream Kickstart |
| --- | --- |
| Git and diffs | LazyGit for staging and commits, with `O` and `E` to open history back in Neovim; Fugitive for Git commands; Diffview for working-tree diffs and file history. Added/deleted files collapse the empty side; `Ctrl+w` then `=` rebalances the panes. |
| Commit review | View a commit as code with inline change marks, step through a review queue with saved progress, or explore a commit in a temporary Git worktree without switching your main checkout. |
| File explorer | Neo-tree has filesystem, buffer, and Git status views. It follows the current file, supports in-tree fuzzy filtering, and runs a selected script in a terminal split. |
| Terminal and agents | ToggleTerm adds floating and split terminals, with shortcuts for creating and navigating them. Claude Code and OpenCode each have their own editor integration. |
| Markdown and images | Render Markdown inline, or open a separate browser preview for each Markdown buffer. The statusline shows a Markdown word count. Image previews use Kitty graphics; a separate local viewer handles standalone images. |
| Theme | GitHub colorblind light and dark themes replace Tokyo Night. Auto Dark Mode follows supported system themes and syncs the LazyGit theme when its companion files are installed. |
| Editing and tools | Enables Kickstart's optional debugger, indent guides, autopairs, lint integration, and Git hunk shortcuts. Adds Go and Python language tooling, manual Blink completion, and trusted project-local `.nvim.lua` files. OpenCode and LazyGit use the worktree root; the file and text search shortcuts still start beside the active file. |

[`lazy-lock.json`](lazy-lock.json) records plugin revisions so the same
configuration can be reproduced across machines.

## Install on another device

Use [Neovim 0.12.6](https://github.com/neovim/neovim/releases/tag/v0.12.6) to
match the tested setup. On Debian 12, the stock `neovim` package is older; use the
matching release archive for your CPU. Install Git, `make`, a C compiler, `unzip`,
`ripgrep`, and a clipboard provider appropriate for your system. On Linux,
automatic theme detection uses `dbus-send`. Select a [Nerd Font](https://www.nerdfonts.com/)
in your terminal for icons. Install the runtimes needed by your language tools,
such as Go for `gopls` and Node.js/npm for `pyright`.

On Linux or macOS, clone into a separate profile to keep any existing Neovim
configuration and plugins intact:

```sh
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}"
mkdir -p "$config_dir"
git clone --branch master https://github.com/mark-cervantes/kickstart.nvim.git "$config_dir/nvim-clay"
NVIM_APPNAME=nvim-clay nvim
```

The first launch installs plugins. Use `:Lazy` for plugin status and
`:checkhealth` to diagnose missing tools. If you want this as your default
profile on a clean machine, clone into `"$config_dir/nvim"` instead and run
`nvim` normally.

### Update an existing clone

```sh
git -C "${XDG_CONFIG_HOME:-$HOME/.config}/nvim-clay" pull --ff-only
NVIM_APPNAME=nvim-clay nvim '+Lazy restore'
```

Run `:Lazy restore` to match the committed revisions. Use `:Lazy update` when
you intend to change the plugin versions.

### Optional workstation integrations

- **LazyGit:** `Space g g` expects the `lazygit` executable and this setup’s
  `~/.config/lazygit/config.yml` and `theme-active.yml`. Copy `theme-dark.yml`
  and `theme-light.yml` for theme switching, and `nvim-commit.sh` for the
  `O` (view commit) and `E` (explore in a worktree) commands. These files live
  outside this repository. The custom diff pager also uses `difft`.
- **AI agents:** Install and authenticate the `claude` and/or `opencode` CLI
  on each device before using its editor integration.
- **Images:** Inline Markdown images and GIF previews use ImageMagick and a
  Kitty-graphics-capable terminal. For the standalone viewer, copy the local
  `nvim-gfx-tmux-fixed` checkout and its platform-specific binary into the
  profile’s Neovim data directory (`~/.local/share/nvim-clay/` by default on
  Linux). Check `:echo stdpath('data')` for the actual location. Neovim skips
  the viewer when that checkout is absent.

## Shortcut reference

`<leader>` is `Space`. Press it and pause to see available key groups.

| Shortcut | Action |
| --- | --- |
| `Space c k` / `Space c l` | Choose a worktree check / rerun it |
| Visual `Space a h` | Preview selected lines and a task for Claude Code or OpenCode |
| `Space d m` / `:ReviewDiff <base>` | Compare this branch with its remote default / an explicit review base |
| `Space e` / `Space g t` | Toggle the file explorer / open the floating Git status tree |
| `Space x` in Neo-tree | Run the selected script in a bottom terminal split |
| `Space g s` / `Space g g` | Open Fugitive Git status / open LazyGit |
| `Space d w` / `Space d h` | Diff the working tree / show the current file’s history |
| `Space v c` / `Space v p` | View `HEAD` as code / pick a commit to view |
| `Space v w` / `Space v y` / `Space v x` | Pick a commit for a temporary worktree / copy its path / close it |
| `:ReviewStart <base>` / `Space r d` | Start reviewing commits after `<base>` / mark reviewed through this commit and advance |
| `Alt+t` / `Alt+n` / terminal `Ctrl+h` | Toggle terminal / start a new terminal / leave terminal mode and focus the window to the left |
| `Space a c` / `Space a o` | Toggle Claude Code / OpenCode |
| `Space m i` / `Space m b` | Toggle inline Markdown rendering / open the browser preview |
| Insert-mode `Ctrl+Space` | Open the completion menu |
