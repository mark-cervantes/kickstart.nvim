# Workflows to consider — decision guide

These are design options. **None of the proposed commands or bindings below is
installed.** Try the corresponding [current recipe](use-cases.md) first. The
useful question is which handoff costs you time, not which plugin is missing.

## 1. “Let an agent work while I navigate” — implement first

**Desired interaction:** `Space a o` in `src/`, edit a test in `tests/`, press
`Space a o` again: same conversation. `Space g g` should likewise keep the
selected commit. Open a second worktree: different session and Git view.

**Implementation:** resolve the worktree root once per launch (with a directory
fallback outside Git), use it to key OpenCode terminals and LazyGit instances,
and display the root/branch in the pane title. Replace the process-name reset
with a command that stops only the owned terminal job. For Claude, show or
confirm its workspace before resuming; don’t promise isolation the provider
hasn’t demonstrated. Leave buffer-relative search and script execution alone.

**Decision:** no extra plugin or new daily shortcut. The cost is keeping
per-worktree terminal state and clearing it when a job exits. Accept only if
two nested folders share a session, two worktrees do not, and restarting one
leaves the other running. This also benefits users who never open an AI agent.

## 2. “Give the agent my actual failing check” — prototype second

**Desired interaction:** proposed `:CheckRun` picks a project check; proposed
`:CheckLast` repeats it in the same worktree. If its output has file locations,
`]q` moves to the first/next failure. OpenCode’s existing `Ctrl+a` prompt can
include `@quickfix`; ask it to explain one failure, apply a fix, then rerun.

**Implementation:** start with one real project’s existing test command, opt in
to running it, capture exit status and output, and use a parser appropriate to
that runner. Keep raw output when there are no locations. Label the quickfix
list by check and worktree so a subsequent CommitView list is not accidentally
sent to the agent. Never send logs automatically. Adopt a key only after this
beats `Alt+t` and shell history in daily use.

**Trade-off:** high value for repeated regressions; little return for a project
with one fast, easy-to-read command. Trial: reproduce a failure, jump to the
actual assertion, rerun to green, and ensure stale failures aren’t offered.

## 3. “Switch agents without re-explaining the change” — try manually first

**Desired interaction:** select a function, choose a recipient, preview the
file/range, workspace and task, then send. For a longer job, the planner and
implementer reference the same approved issue/spec; the verifier gets its
acceptance example and the actual diff, not a paraphrase of the conversation.

**Today:** Claude already takes a Visual selection with `Space a s`; OpenCode
already takes one with `Ctrl+a` and `@this`. Try one feature using the same
short spec for both. Use one agent end to end when a handoff adds no value.

**Possible implementation:** a proposed Visual `:AgentSend` could dispatch to
those existing integrations after preview. Keep each provider’s native session
and approval controls. Add this only if switching providers repeatedly loses
context; otherwise it adds a picker to a one-shortcut operation.

## 4. “Audit a branch after an agent finishes” — keep the existing tools

LazyGit `4` → `O` already answers “what did this commit do?” The review queue
already answers “where did I stop?” Avoid installing another review UI.
The narrow improvement: make `Space d m` use the repository’s default remote
branch with a user override or prompt if unknown. Keep it distinct from the
queue’s saved review marker. Trial on both `master` and `main` repositories
and a stacked branch whose intended review base is neither.

## Suggested decision

Choose **1 alone** if your daily irritation is “where is my agent actually
working?” Choose **1 + a one-project trial of 2** if you regularly copy the same
test failures between panes. Keep **3 manual** and **4 mostly as-is**. Neither
multiple agents nor a new framework is necessary for the basic loop: specify
one observable outcome, make a change, independently rerun the check, and choose
what to commit.
