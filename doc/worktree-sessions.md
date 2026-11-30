# One OpenCode terminal and one LazyGit view per worktree

## “I’m editing the implementation and its tests”

1. Open a file under `src/`. In Normal mode press `Space a o`. The OpenCode pane
   shows the checkout path and branch (a short commit ID for a detached HEAD).
2. `Alt+o` hides the pane without ending the terminal. Open a file under
   `tests/`, then `Space a o` again: you get the same running terminal.
3. Hide it, press `Space g g`, then `4` in LazyGit to browse commits. To hide
   the float without quitting LazyGit, enter terminal Normal mode with
   `Ctrl+\` then `Ctrl+n`, and run `:LazyGit`. Return from any file in the
   same worktree with `Space g g`; the panel and selection stay where you left them.
   Quitting the LazyGit program instead starts a fresh one next time.

`:pwd` in a regular file shows the worktree root. OpenCode uses that directory
both to launch its terminal and to route editor prompts such as `Space a q`. Its
plugin targets the most recently updated OpenCode session in that directory;
if you run multiple conversations **in the same worktree**, confirm which one
is active before sending context. Search stays local: `Space s f`, `Space s g`,
and `Space s w` start beside the current file. Neo-tree `Space x` still runs a
script in the script’s directory. Outside Git the directory itself is the key.

## “I want the same tools at an older commit”

From the editor use `Space v w` and pick the commit, or use uppercase `E` in
LazyGit’s Commits panel with the companion integration installed. In the new
tab press `Space a o` or `Space g g`: the temporary checkout gets its own
terminal. Compare the title with `Space v y` (copy worktree path). Switch
tabs with `gt` and reopen the original terminal; neither checkout has replaced
the other. End jobs still using the temporary directory before `Space v x`.

**Claude differs:** `Space a c` toggles Claude’s own terminal. An existing
Claude process can still be in the previous checkout. Its title shows its
launch path, even when reopened from another tab. Before resuming or
asking for edits, have it run `git rev-parse --show-toplevel` and compare the
result with `:pwd` in the intended editor tab. If they differ, exit Claude
and launch it from the intended checkout.

## “This OpenCode pane is stuck”

From the affected checkout run `:OpencodeHardReset`. This closes that local
terminal job and opens a fresh OpenCode terminal in the same root. If no
terminal exists, it opens one. It does not restart the shared OpenCode service
or touch a terminal in another worktree or Neovim process. A task running in
the shared service may continue; cancel the task in OpenCode if that is your
intent. To merely hide or show the pane use `Alt+o`.
