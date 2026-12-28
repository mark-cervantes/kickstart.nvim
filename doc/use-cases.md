# Using the workbench: pick the job, then the keys

These recipes describe the current configuration. `Space g g` means press three
keys in sequence in Neovim Normal mode. `Ctrl+h` means hold Control and press h.
Inside LazyGit the focused panel owns the keys; `?` shows its actions. If keys
move the Neovim cursor instead, press `i` in the terminal buffer to send input
to LazyGit again. To send a literal Escape there, use `Ctrl+[` if your terminal
distinguishes it; otherwise use LazyGit’s displayed back/quit action (`q` where offered).

For agent recipes, install and authenticate the corresponding CLI. For LazyGit’s
custom `O` and `E`, launch it **from Neovim** with the
[companion files](../README.md#optional-workstation-integrations) installed.
Native alternatives are included below.

## 1. “I don’t understand this code. I want an explanation, not an edit.”

1. `Space s g` searches for a string you recognize, such as the error message.
   Select a result with `Enter`. Search starts beside the current file;
   use `:Telescope live_grep` to search from the worktree root instead.
2. On the relevant symbol use `grd` for its definition, `gri` for implementations,
   or `grr` for callers and other references. `Ctrl+o` retraces a jump. These
   mappings need an attached language server; text search also works without one.
3. Press `V`, extend the selection with `j`, then press `Space a q`. In the
   OpenCode prompt, keep `@this` and add: **“Trace this error back to its caller.
   Cite the file and function for each step. Don’t edit.”** Submit with `Enter`.
   For Claude, open it with `Space a c`, return to the editor, select the lines
   and press `Space a s`; ask the same question in the Claude pane.
4. Follow one cited call yourself. The result you want is a location and an
   explanation you can verify, not a patch.

## 2. “A test fails. Help me diagnose and fix that one behavior.”

1. `Space c k` runs a project check from the worktree root. Capture the
   expected result and the first relevant failure. `:CheckOutput` opens its log.
2. Find the failing assertion with `Space s f` or `Space s g`. Select it with
   `V`, press `Space a q`, and add to `@this`: **“This command fails: … Expected …
   Got … What distinguishes a bug in the implementation from a bad test?
   Propose the smallest check before editing.”** Alternatively, `:CheckSend`
   prepares a failure for either agent; `:AgentDiagnostic` prepares a diagnostic.
3. After confirming the cause, ask the agent for the bounded change. Save any
   edits you own, then rerun the **same command** with `Space c l`. A plausible
   explanation or a different green test does not establish the fix.
4. `Space d w` opens the working-tree diff; `Space d q` closes it. In a changed
   file, `]c` moves to a hunk, `Space h p` previews it and `Space h s` stages it.
   Finish in LazyGit as in recipe 3. Done means the original reproduction passes
   and you can explain the staged diff.

## 3. “I want an agent to implement a feature, but I own the decision and commit.”

1. Open the project’s existing issue or spec. For a small feature, one example
   of desired behavior and one exception are enough to start. Example: **“Keep
   my file filter when I open a match; clearing it must show all files again.”**
2. `Space a c` opens Claude; `Space a b` from a source buffer adds that file.
   Ask for affected files, acceptance examples, and unresolved choices first.
   Approve the behavior in the existing spec or issue. For a trivial change
   there is no need to create a second planning document.
3. Continue with Claude or use `Space a o` to open OpenCode. If switching,
   give the implementer the **spec path, exact scope and test command**; the two
   tools do not share a conversation. Select relevant lines, press `Space a h`,
   choose the implementer and preview the task before transferring it.
   Request changes without staging or committing.
   In a right-hand agent terminal, `Ctrl+h` returns to the editor on the left.
4. Run the acceptance examples. `Space d w` opens the working-tree diff. From
   Diffview, press it again to open the selected file in the normal editor
   with diagnostics. Press it from that file to return to its diff in the
   existing Diffview tab. `Ctrl+h` / `Ctrl+l` move between splits within either
   tab; `Ctrl+w` then `h` / `l` also works.
   Use `Ctrl+w` then `=` to rebalance the diff panes, or `Space d q` to close Diffview.
5. `Space g g` opens LazyGit. Press `2` for **Files**, `j`/`k` to select,
   `Enter` for interactive staging, `a` to switch hunk/line selection, and
   `Space` in the unstaged pane to stage just the selection. In the Files list
   itself `Space` stages/unstages the whole file. Inspect the staged diff,
   then `c`, write the commit message and submit using the dialog hint.
   `4` shows the resulting commit. Pushing is a separate decision.

## 4. “The agent already made six commits. Review them without losing my place.”

1. On the branch being reviewed, run `:ReviewStart HEAD~6` **if** that is the
   intended first-parent base; otherwise supply the actual base ref. Diffview
   opens on the first queued commit. `Space r n` / `Space r p` browse without
   recording approval.
2. To understand the surrounding code, `Space r f` opens the file picker for
   the whole historical tree. Inside a `review://` snapshot, `Space r e` jumps
   to the corresponding live location. For one suspicious change, ask the
   agent **“Which input would make this branch wrong?”** and check the answer.
3. `Space r d` records **reviewed through here**, then advances. Don’t jump ahead
   and mark done if earlier commits are still unread. `Space r q` exits;
   `Space r s` resumes from the saved marker.
4. Merge commits themselves are skipped by the queue. To check a merge
   resolution, run `:DiffviewOpen <merge-sha>^1..<merge-sha>` with the real SHA
   and inspect the integrated result against its first parent. For branch-wide
   review, `Space d m` detects the remote default; use `:ReviewDiff <base>`
   when reviewing a stacked branch against its parent.

## 5. “Did this regression exist before? I need the old code, maybe a real checkout.”

| What you need | From LazyGit (`Space g g`, then `4` for Commits) | Without LazyGit |
| --- | --- | --- |
| Read one historical change | `j`/`k` to select, uppercase `O` | `Space v p` or `:CommitView <ref>` |
| Run a test at that revision | Select the commit, uppercase `E` | `Space v w` or `:CommitWorktree <ref>` |

**Start with `O`.** `]q` / `[q` step through changed hunks. Files that still
match may open as editable live files; older content opens as a snapshot.
`Space v q` clears the marks. In LazyGit’s Commits panel, **`Space` checks out
the commit**; it is not the preview key.

**Use `E` when reading isn’t enough.** The new tab contains real files in a
temporary, detached Git worktree. `Space v y` copies its path. Before asking an
agent to run the reproduction, have it report `git rev-parse --show-toplevel`
and `git rev-parse --short HEAD`; compare those to the copied path and selected
revision. An already-open agent may still point to the original checkout.
Run the same test at both revisions and record the difference. Stop any agent
still using the temporary directory before `Space v x` closes it. Use a named
branch and a commit for work you intend to keep.

### Working in more than one checkout

- OpenCode and LazyGit keep one terminal per worktree. See the
  [worktree session guide](worktree-sessions.md) for navigation, scoped restart,
  and how to confirm Claude’s workspace.
- Git worktrees isolate tracked files, not every runtime resource. This
  implementation can link `node_modules` from the original checkout. Check
  dependencies and use test-owned databases and ports before comparing runtimes.

**Where the details live:** [navigation and completion](../init.lua),
[Git hunk keys](../lua/kickstart/plugins/gitsigns.lua),
[review queue](../lua/custom/review.lua), [commit snapshots and worktrees](../lua/custom/commitview.lua),
[LazyGit wrapper](../lua/custom/lazygit.lua), and [agent integrations](../lua/custom/plugins/).
