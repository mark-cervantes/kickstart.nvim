# Installed engineering workflows

## Pick a view by the question you need answered

| Question | Where to look |
| --- | --- |
| Which checkout am I about to change? | Read the path and branch in the agent pane title. Before a handoff, the editable draft shows the workspace, source, and task. |
| What changed, and what am I about to commit? | `Space d w` opens the working-tree diff. `Space g g`, then `2` in LazyGit, lets you inspect staged and unstaged changes before committing. |
| What evidence supports “fixed”? | `:CheckOutput` shows the last completed check’s command, directory, exit status, and output in this worktree. `Space c l` repeats it. A passing check only establishes what that command tested. |
| Which changes have I already reviewed? | `Space r s` resumes the commit review queue. `Space r d` records progress through the current commit; simply browsing does not mark it reviewed. |

## 1. Keep the agent and Git view while moving between files

For parallel implementation, start with the [two-task worktree walkthrough](worktree-sessions.md):
adopt or create each checkout, delegate, inspect the live diff, verify, integrate,
then retire it. Use a temporary commit worktree for historical investigation.

`Space a o` toggles OpenCode; `Space g g` opens LazyGit. Both are scoped to
the Git worktree. Moving from source to tests keeps the terminal; opening the
same file in a second worktree gives it a separate terminal. See the
[worktree guide](worktree-sessions.md) for history exploration and scoped restart.

## 2. Reproduce a failing check and verify the fix

1. In a project file press `Space c k` (`:CheckRun`). Pick a configured shell
   command or **Enter a command…**. You can also type the command directly:
   `:CheckRun go test ./...`. In this Neovim config itself try
   `:CheckRun nvim --headless '+luafile tests/worktree-sessions.lua'`.
2. Keep editing while it runs. The check runs in the worktree root. When it
   finishes the notification includes command, directory and exit status.
   A failing check with parsed locations opens quickfix. `Enter` opens an entry;
   `]q` / `[q` move between them. The active review list is left alone if you
   moved to another list or worktree during the run.
3. `:CheckOutput` shows the captured stdout and stderr, even when nothing
   parsed. Press `q` to close. `:CheckFailures` restores this worktree’s latest
   check list after a CommitView or other quickfix operation. Parsing uses
   Neovim’s `errorformat` at launch; set it for the project runner if needed.
   Exit status, not the number of parsed lines, determines pass/fail.
4. To ask for help, use `:CheckSend`, pick **one line of failure output**, and
   use the handoff below. This reads the last completed failed check for this
   worktree, not whatever happens to be in quickfix. Nothing is sent automatically.
5. Apply the fix and press `Space c l` (`:CheckLast`). A successful run leaves
   no failures to share. Each worktree remembers its own last command for this
   editor session. A second check cannot start in the same worktree until the
   running one finishes.

For a menu tailored to a project, set a tab-local list from that checkout,
for example `:lua vim.t.project_checks = { 'go test ./...', 'go vet ./...' }`.
Use a separate tab per project when using tab-local menus. You can use
`vim.g.project_checks` for personal defaults shared by all tabs. Only choose
commands you intend to execute; menu configuration does not run them on startup.

## 3. Hand a selection, diagnostic, or failure to either agent

1. Start your chosen agent (`Space a c` for Claude, `Space a o` for OpenCode).
   Wait for the CLI prompt, then return to the source file with `Ctrl+h` if the
   editor is to its left. Keep the agent’s input empty for a fresh draft.
2. Use one entry point:
   - Select code with `V` and `j`/`k`, then `Space a h`. `:AgentSend` also works
     with an Ex range, e.g. `:12,18AgentSend`; without one it uses the current
     line. Character and block selections expand to whole lines.
   - With the cursor on a diagnostic, run `:AgentDiagnostic`.
   - For a failed check, run `:CheckSend` as above.
3. Pick **OpenCode** or **Claude Code**, then enter the task. Example:
   “Compare this failure with the empty-input scenario in `SPEC.md`; explain
   before editing.” A draft split shows the workspace, source file/range or
   check command, task, and selected content. Edit or redact it normally.
4. In Normal mode press `Space a h` in the draft to paste it into the running
   agent’s input. **Review in the agent pane and press Enter there to submit.**
   `q` in the draft cancels without transferring. A missing terminal or Claude
   terminal belonging to another checkout is rejected; open the intended
   session first. Provider-specific approval and diff controls still apply.

For a planner/implementer handoff, give both agents the **same spec path and
acceptance example**, plus the exact check command. Sharing code alone does
not transfer a prior conversation.

**Shortcut migration:** for OpenCode alone use `Space a q` to ask, `Space a x`
for actions, or `Space a i` to add the current context. These replace `Ctrl+a`,
`Ctrl+x`, and `ga`, which now retain Neovim’s native increment, decrement, and
character-info behavior. `+` and `-` also return to their normal line motions.

## 4. Audit a branch against the correct base

1. On the feature branch press `Space d m` (`:ReviewDiff`). It reads the local
   remote HEAD of the branch’s tracking remote. Without a tracking remote it
   uses the only configured remote, or `origin` if there are several.
   This works with `main`, `master`, and other defaults.
   No fetch is performed: use your normal Git fetch first if refs are stale.
2. If the default is unknown, enter a base ref at the prompt or cancel. For a
   stacked change, bypass detection: `:ReviewDiff feature/parent`. Tags and
   commit IDs work too. Unknown refs or unrelated histories won’t open a diff.
3. Diffview shows committed changes from the common ancestor through the
   current `HEAD`. `Space d q` closes it. Use `Space d w` for **uncommitted**
   changes; use `Space r s` for the **commit-by-commit** review queue.
   Viewing a branch diff does not change your checkout or your review marker.
