# Working with agents in Git worktrees

## “I’m delegating two tasks. How do I drive both?”

Use **one named branch and worktree per independent change**. A reviewer and an
implementer working on the same change do not automatically need separate
branches. Give each checkout one writer at a time. Keep a tab on the integration
checkout and a tab on each task; the tab is a view, not the owner of the work.

**1. Find or create the worktrees.** Run `git worktree list` first. If your
agent or orchestration tool already created the task checkout, open the path
it reports; do not create a second copy or try to check out its branch again.
Otherwise, from the integration checkout, for example:

```sh
git fetch origin
git worktree add -b fix/parser ../app-parser origin/master
git worktree add -b feat/export ../app-export origin/master
git worktree list
```

Use the actual base for the project (`origin/main`, `origin/master`, or a
parent feature branch for stacked work). A new checkout starts from a commit:
uncommitted changes and untracked spec files in your original directory do
not follow it. Put the agreed spec on the base or give the agent the task
explicitly. If another tool created a **detached** worktree, check its ownership
and cleanup rules before treating it as a durable task branch.

**2. Open the task, then launch the agent.** In Normal mode use `:tabnew`, then
`:tcd ../app-parser` from the integration root. `Space s f` opens a source
file; `:pwd` and `:!git status -sb` identify the checkout and branch. Press
`Space a o` and compare the pane title. Give the agent the outcome, scope,
and verification command. For example: *“Fix the empty-input parser failure.
Leave export code alone. Reproduce it with the parser test; leave the patch
uncommitted for review.”* `gt` cycles tabs; `gT` cycles back. Start the export
tab from the integration tab the same way. For an existing or differently
located checkout, use its absolute path with `:tcd`.

**3. Observe progress without interrupting the agent.** In either task tab:

| Question | Action |
| --- | --- |
| What changed since I delegated it? | `Space d w` for the working-tree diff; `Space g g`, then `2` for staged, unstaged, and untracked files. If the agent committed, use `4` for commits or `:ReviewDiff origin/master` for the whole committed branch. |
| Did the promised check actually pass? | `Space c k` to run the project command yourself; `:CheckOutput` shows its directory, command, exit status, and output. `Space c l` repeats it. `:CheckSend` shares one failure line after preview. |
| Can I switch away and come back? | `Alt+o` hides OpenCode. Switch tabs and reopen it with `Space a o`. Named worktrees and commits survive an editor restart; running editor terminals, the last check command, and captured logs are session-local. Record important evidence with its commit in the task or pull request. |

`git worktree list` tells you **which checkouts exist**, not whether an agent is
running, blocked on approval, or finished. Open the corresponding agent pane
for that. An empty working-tree diff means “no uncommitted changes,” not “no
work.” Parallel tests also need independent databases, ports, and other mutable
resources; separate Git directories alone don't provide those.

**4. Review the handoff.** Ask the writer to stop editing and identify its
branch, commit (or uncommitted files), exact check, and remaining uncertainty.
For uncommitted work, inspect `Space d w`, then stage and commit only the
intended hunks in LazyGit. For committed work, use `:ReviewDiff <base>` for
the combined patch or `:ReviewStart <base>` to walk the commits. Check the
final revision before recording the result. A second agent can critique that
same revision with a read-only task; give it a separate branch if it will
produce a competing implementation.

**5. Integrate, verify, clean up.** Push the task branch and use the project's
normal pull-request or merge process. In the integration checkout, update the
base and run the acceptance check on the combined result. Two green task
branches can still break when combined. Stop jobs using the task checkout,
leave its tab, and check for leftover changes before removing it. Example
after a regular merge into `master`, from the updated `master` checkout:

```sh
git -C ../app-parser status --short --branch
git merge-base --is-ancestor fix/parser HEAD &&
  git worktree remove ../app-parser &&
  git branch -d fix/parser
```

Repeat for export only after its own integration. If the checkout is dirty,
locked, or the branch is not an ancestor, preserve it and investigate. A squash
merge has different ancestry; verify the merged patch before deciding what
to retain. If an external orchestrator owns cleanup, let it close its own worktree.

**When to use `Space v w` instead:** use it to *inspect or reproduce an old
commit*. It opens a temporary detached checkout that the editor cleans up.
For an implementation you want to pause until tomorrow, use a named task
worktree as above.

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
