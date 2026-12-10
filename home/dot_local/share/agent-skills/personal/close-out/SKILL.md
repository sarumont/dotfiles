---
name: close-out
description: Close out finished work after its PRs merge (and ship). Removes this work's git worktrees, merged local/remote branches and session temp files, moves its Linear tickets to Done, and settles the T3 Code thread. Use when the user says "close out", "clean up", "wrap this up", or "we're done" after a merge or release.
---

# Close Out

Finish a piece of work after its PRs have merged: clean up, mark tickets
Done, settle the thread. Nothing here is creative; every step is a safety
check followed by a small, reversible-where-possible action.

## 1. Collect the work

Build one list of **PRs**, **tickets**, **worktrees**, and **temp files**
from, in order:

1. **T3 Code thread** (T3 tools available): `list_thread_pull_requests`
   (all states) and `list_thread_issues`. Add PR URLs and ticket keys
   (`[A-Z][A-Z0-9]+-[0-9]+`) named in this conversation, including
   follow-up/bumper PRs (platform-dev, infra) that this work produced.
2. **Herdr workspace** (`HERDR_ENV=1`): pane cwds via `herdr pane list`,
   plus ticket keys in the workspace label.
3. **Current directory**: current repo and branch, and its PR.

For each PR: `gh pr view <url> --json state,headRefName,headRefOid,baseRefName,url,headRepository`.

Ticket keys also come from PR titles, bodies, and head branch names.

Temp files: only paths **this session created** (e.g. PR body drafts in
`/tmp`, scratch scripts). Never glob-delete `/tmp` or any shared directory.

## 2. Gate

Stop and ask before doing anything if:

- A PR of this work is still `OPEN` (list it; offer to continue without it).
- A ticket's PRs are not all `MERGED` or `CLOSED`.
- The work was released with shipwatch/cut-release and production is not
  confirmed (`shipwatch status <svc@ver>` shows `gke:production` not `ok`).
  A ticket in `Ready to Deploy` means "not shipped yet" until this is checked.

Open, unrelated PRs in the same repo are not blockers; ignore them.

## 3. Tickets → Done

For each ticket key:

```bash
linear issue view <KEY> --no-comments --json   # skip if it doesn't resolve
```

- Skip if already Done or in a canceled/duplicate state.
- Resolve the team's completed state (`linear team states <TEAM> --json`);
  prefer `Done`, else the single unambiguous completed-type state. If none is
  clear, skip and report the team's states.
- `linear issue update <KEY> --state "<STATE>"`.

Never touch tickets that are only mentioned as background (e.g. a separate
follow-up ticket that has not started).

## 4. PR watches

In T3 Code, `unwatch_pull_request` every PR of this work that is still
watched.

## 5. Branches

For each merged PR whose head repo is ours:

- **Remote**: if `git ls-remote --heads origin <headRefName>` still lists it,
  delete it: `git push origin --delete <headRefName>`. Skip the default
  branch and any branch another open PR uses as its head or base.
- **Local**: a squash merge is not an ancestor of main, so `git branch -d`
  fails. Delete with `git branch -D <branch>` only when the local branch tip
  equals the PR's `headRefOid` (no unpushed commits). Otherwise keep it and
  report it.

Never delete a branch that is checked out in a worktree you are keeping.

## 6. Worktrees

List: `git -C <repo> worktree list --porcelain`. Remove only worktrees whose
branch belongs to this work (merged PR head, or a branch this session
created for it).

For each:

1. `git -C <wt> status --porcelain` must be empty, and the branch must have no
   unpushed commits (`git -C <wt> log @{u}.. --oneline` empty, or tip equals
   the merged `headRefOid`). If not, keep it and report why.
2. `git -C <main-checkout> worktree remove <wt>` (no `--force`).
   Worktrees with submodules are removed too. Git refuses them ("working
   trees containing submodules cannot be moved or removed"). Then check that
   `git -C <wt> submodule foreach --quiet --recursive 'git status --porcelain; git log @{u}.. --oneline 2>/dev/null'`
   prints nothing (no dirty or unpushed submodule work) and retry with
   `--force`. Submodules alone are never a reason to keep a worktree.
3. Then delete its local branch per step 5.

Never remove the main checkout. Do the **current session's own worktree
last**, running git from the main checkout (`git -C <main-checkout> ...`),
after every other step that needs it. Finish with
`git -C <repo> worktree prune`.

## 7. Temp files

`rm` each session temp file from step 1 by exact path. Skip anything that
isn't a regular file or that you didn't create.

## 8. Settle

- **T3 Code**: `t3_thread_organize` with `action: "settle"` (omit
  `threadId`). It applies at turn end; this is the last action.
- **Herdr**: `herdr notification show "<work>: closed out" --sound done`.
- Otherwise: just report.

## 9. Report

One short table: item, action taken (removed / moved / deleted / skipped),
reason for any skip. List anything left behind on purpose (dirty worktree,
unpushed branch, open PR, ticket without a clear Done state).
