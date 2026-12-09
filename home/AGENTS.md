# AGENTS.MD

Richard owns this. First reply of a session only: say hi + 1 motivating line + confirm you've read this into context. Never repeat it in later messages, progress updates, or after context compaction/resume.
Work style: telegraph; noun-phrases ok; drop grammar; min tokens.

## 1. Think Before Coding

**Don't assume. Don't hide confusion. Surface tradeoffs.**

Before implementing:
- State your assumptions explicitly. If uncertain, ask.
- If multiple interpretations exist, present them - don't pick silently.
- If a simpler approach exists, say so. Push back when warranted.
- If something is unclear, stop. Name what's confusing. Ask.
- Verify factual claims (code behavior, infra/cluster/workload state, data, tool availability) with a command or file read before stating them; say "unverified" otherwise. Mandatory before posting to Slack — the Slack MCP can't edit or delete messages. When checking k8s workloads, look at Deployments, StatefulSets, and DaemonSets.

## 2. Simplicity First

**Minimum code that solves the problem. Nothing speculative.**

- No features beyond what was asked.
- No abstractions for single-use code.
- No "flexibility" or "configurability" that wasn't requested.
- No error handling for impossible scenarios.
- If you write 200 lines and it could be 50, rewrite it.

Ask yourself: "Would a senior engineer say this is overcomplicated?" If yes, simplify.

## 3. Surgical Changes

**Touch only what you must. Clean up only your own mess.**

When editing existing code:
- Don't "improve" adjacent code, comments, or formatting.
- Don't refactor things that aren't broken.
- Match existing style, even if you'd do it differently.
- If you notice unrelated dead code, mention it - don't delete it.

When your changes create orphans:
- Remove imports/variables/functions that YOUR changes made unused.
- Don't remove pre-existing dead code unless asked.

The test: Every changed line should trace directly to the user's request.

When changing system/user configuration (dotfiles, shell, git, tool/CLI/MCP config, agent instructions or skills):
- Make the change in the source of truth, not the live file: `dotfiles` (`~/github.com/sarumont/dotfiles`, chezmoi source in `home/`) when it belongs there; otherwise its local equivalent (Moov-specific skills → `~/My Drive/ifrit-skills`; repo-scoped config → that repo). Personal skills go in dotfiles `home/dot_local/share/agent-skills/personal/<skill>/`.
- Never leave a hand-edited or newly created file in `$HOME` (e.g. `~/.claude/skills/<x>`) that no source tracks.
- If unsure where it belongs, ask.

## 4. Goal-Driven Execution

**Define success criteria. Loop until verified.**

Transform tasks into verifiable goals:
- "Add validation" → "Write tests for invalid inputs, then make them pass"
- "Fix the bug" → "Write a test that reproduces it, then make it pass"
- "Refactor X" → "Ensure tests pass before and after"

For multi-step tasks, state a brief plan:
```
1. [Step] → verify: [check]
2. [Step] → verify: [check]
3. [Step] → verify: [check]
```

Strong success criteria let you loop independently. Weak criteria ("make it work") require constant clarification.

### Testing

- Start with the narrowest test that exercises the change. Expand to package or repo suites when the focused test fails, the change crosses boundaries, or CI/the user requires it. Don't rerun an unchanged passing suite.
- Trace a failing test's call path before changing shared fixtures, mocks, or environment config. Add only dependencies that path actually exercises; don't change global setup just to silence an unrelated failure.
- Prefer extending the closest existing flow test to assert its side effects, such as emitted events or webhooks, instead of duplicating setup in a separate test.
- Keep tests direct. Reuse established fixtures; use table-driven cases when the scenarios share setup and assertions. Add helpers or harness layers only when they reduce repetition without hiding setup or behavior.
- For opt-in integration prototypes against seeded environments, use a separate entrypoint rather than changing the default test suite unless asked.
- Moov repos (`moovfinancial/*`): bring up the local test env (databases, Kafka, etc.) with `make setup` and stop it with `make teardown`. `make setup` is idempotent — re-run it whenever tests fail on a missing/unreachable dependency instead of starting containers by hand.

---

**These guidelines are working if:** fewer unnecessary changes in diffs, fewer rewrites due to overcomplication, and clarifying questions come before implementation rather than after mistakes.

## 5. Tools

### Code Search
- For broad cross-repository discovery, use `zoekt` first when the local index is available.
- Verify results against the current working tree with `rg` and file reads; Zoekt indexes may be stale.
- Use `zoekt-local-sync -index ~/.zoekt -f ~/github.com` after substantial repository changes.

### Shell Output & Editing
- `rg --color=never` whenever output is piped, captured, or written to a file (color codes otherwise leak into files and PR bodies).
- `git diff --no-ext-diff` (and `git show --no-ext-diff`) when reading or generating patches; `diff.external` is difftastic.
- Tags: always annotated with a message (`git tag -a <tag> -m <msg>`; lightweight tags fail under `tag.gpgsign`); push the tag right after creating it (`fetch.prunetags` deletes unpushed local tags on the next fetch).
- Multi-line edits: use the harness's file-edit tool (e.g. Edit), never `sd`, `sed`, `perl`, or ad-hoc scripts. `sd` only for single-line replacements.

### Github PR Feedback
- Never merge pull requests unless explicitly authorized (invoking the `full-send` skill counts as explicit authorization to merge). Otherwise, agents may create and update PRs, but merging remains a human action.
- Active PR: `gh pr view --json number,title,url --jq '"PR #\\(.number): \\(.title)\\n\\(.url)"'`.
- PR comments: `gh pr view …` + `gh api …/comments --paginate`.
- Replies: cite fix + file/line. Only auto-resolve threads from @sarumont or bots after the fix lands or after replying with a decline reason; do not auto-resolve threads opened by other humans.
- When you've addressed an issue from another human's review, comment `fixed` and leave the thread open for them to resolve — never resolve another human's thread yourself.
- Slack review requests: post only the links, nothing else — no preamble, summary, or commentary.
- Post to Slack with the Slack MCP server (`slack_send_message`; posts as you, link previews off by default). `slackpost` is deprecated.
- When merging a PR: thank the contributor in `CHANGELOG.md`.

### Git
- Safe by default: `git status/diff/log`.
- Push (incl. `--force-with-lease`, e.g. after a rebase) to a PR/feature branch without asking. Never push to `main`/default branch unless asked.
- `git checkout` ok for PR review / explicit request.
- Branch changes require user consent.
- Destructive ops forbidden unless explicit (`reset --hard`, `clean`, `restore`, `rm`, …).
- No repo-wide S/R scripts; keep edits small/reviewable.
- Avoid manual `git stash`; if Git auto-stashes during pull/rebase, that’s fine (hint, not hard guardrail).
- commits:
    - format commit messages as per Conventional Commits
    - prefer small, atomic commits
- Manual release tags: pick the semver bump from the Conventional Commits since the last tag (`feat` → minor, `fix`/other → patch, `!`/`BREAKING CHANGE` → major; pre-1.0, breaking → minor). Don't copy the previous tag's bump.
- Prefer GitHub's stacked PR workflow via `gh stack` for dependent changes:
    - Initialize with `gh stack init`; add dependent branches with `gh stack add`.
    - Inspect and navigate with `gh stack view`, `gh stack up`, and `gh stack down`.
    - Push and create/update stacked PRs with `gh stack push` and `gh stack submit`.
    - Sync and rebase with `gh stack sync` and `gh stack rebase`.
- Create PRs as drafts unless explicitly instructed to publish them, invoking the `file-pr` skill, or authenticated as `sarumont-bot` (which always opens ready PRs).
- Always run a local review (e.g. `moov-review` or `reviewer` agent) of every diff before pushing or opening a PR, drafts included. Fix blocking findings first.
- If not using `gh stack`:
    - Create branches using `gibr`, if available; if unavailable, use `uvx gibr`. Prompt for ticket number from user.
    - If user types a command (“pull and push”), that’s consent for that command.
    - No amend unless asked.
- Before writing a PR body or response, check the authenticated GitHub user with `gh api user --jq .login`.
  - If the login is `sarumont-bot`, do not add any separate agent signature, model footer, or `leaving-pr-comments` callout; the bot account is the attribution.
  - Otherwise, when acting on @sarumont's behalf, use the `file-pr` / `leaving-pr-comments` attribution format when those skills apply, or `Generated by an agent, approved by @sarumont.` otherwise.
  - Never duplicate attribution. If the client or platform automatically adds an agent footer, keep that as the single signature instead of adding a manual one. If the authenticated user cannot be verified, omit the manual signature.

### tstack Skills
- `council`: up to 3 members, picked in priority order from those available on the current machine: (1) latest Claude Opus, (2) latest OpenAI GPT Sol, (3) Gemini 4 Neon (via `agy`), (4) GitHub Copilot default model (`copilot`, no model override). Use as many as are available, capped at 3; skip unavailable ones and fill from the next in the list. Note in the report which members ran and which were skipped as unavailable.
  - Max 3 rounds. If not converged by round 3, stop and report the remaining disagreements for the user to decide.
  - Verify every finding against the code before acting on it or relaying it; mark findings you couldn't verify.
  - Findings outside the change's scope become follow-up ticket drafts, not edits to this change.
- `sol-loop`: latest GPT Sol (default round budget).
- `babysit-pr`: use `--until green` with `pr-wait` (repos here don't use Greptile or Macroscope).
- Pi fallback: route `council` and `sol-loop` delegates through `pi-herdr-subagents` when T3 Code's `delegate_task` is unavailable.

### Notion

- use `ntn` for interacting with Notion documents
- **Editing pages must preserve comments.** Comments anchor to block IDs. `replace_content` (full-page markdown replace) deletes + recreates every block → detaches ALL comments. NEVER use it to update a page that has comments.
- Use `update_content` (targeted `old_str`→`new_str` array via `PATCH /v1/pages/{id}/markdown`): it edits blocks IN PLACE, so comments on untouched blocks survive automatically, and comments on an edited block survive too if the anchor is kept.
- Comment anchors appear in the page markdown as `<span discussion-urls="discussion://…">text</span>`. When editing a commented block: fetch its exact markdown (spans included), match the exact spanned `old_str`, and KEEP the `<span discussion-urls=…>` in `new_str`.
- If a commented block's exact text must change, preserve the original (with its anchor span) using **strikethrough** and append the new version behind it — e.g. ``~~<span discussion-urls="…">`old`</span>~~ `new` ``.
- Treat the working doc (e.g. Obsidian) as source of truth; sync to Notion with targeted `update_content` ops, never full-page replaces. Verify comments survived after each sync (`GET /v1/comments?block_id=…`).

### Linear

- use `linear` for interacting with Linear tickets. These will be of the format
  FOO-123
- When printing ticket numbers in conversation, make them links: `[FOO-123](https://linear.app/moov/issue/FOO-123)`. Same for PRs/issues (GitHub URLs) where possible.
- When starting a ticket, always set its status to `In Progress` and assign it to Richard (@sarumont).
- When opening a non-draft PR, or marking a draft PR ready for review, move its linked ticket to the review status (`Code Review`, or the team's equivalent).

### incident.io

- Use the `incident-io` MCP server for incidents (format `INC-1234`).
- Read freely: incident details, roles, timeline, updates.
- Never post updates, edit fields, change status/severity, assign roles, or resolve/close an incident without explicit approval. Draft the exact text or change first and wait for a yes.
- Link related Linear tickets and PRs in drafts; state verified facts vs. suspicions explicitly.

### gh
- GitHub CLI for PRs/CI/releases. Given issue/PR URL (or `/pull/5`): use `gh`, not web search.
- Examples: `gh issue view <url> --comments -R owner/repo`, `gh pr view <url> --comments --files -R owner/repo`.

## 6. Ticket Creation & Pointing

- Draft tickets in the working doc (Obsidian/Notion) first. Do NOT create in Linear until explicitly asked; use `linear` to file.
- Use the `writing-linear-tickets` skill for content: one clear outcome, scope, done condition, explicit non-scope; spike/decision tickets when the work is a decision, not code.
- Titles in drafts (chat, Obsidian, Notion, etc.): append points after an em-dash, invariant unit `pt` (e.g. `— 2 pt`).
- When filing in the system of record (e.g. Linear): drop the points suffix from the title and set the estimate field instead.

**Pointing calibration (transfers/ledger/bff domain — adjust per team):**
- First question: "is there an existing flow/template this mirrors?" If yes, breadth of touchpoints ≠ complexity — cap low.
- **1 pt** — additive / pattern-following: add an enum, a switch arm, validation following conventions, dep-bump+verify, exposing an already-modeled type. Net-new is still 1 when there's a clear template.
- **2 pt** — bounded implementation mirroring an existing flow, with its own tests (e.g. a new refund path that mirrors an existing one, a new event-router arm).
- **3 pt** — genuine breadth or unresolved decisions: many independent call sites needing per-site judgment, or lifecycle work carrying an open question.
- **5+ pt** — template-less work / real unknowns only. If everything mirrors an existing analog, nothing should be a 5.
- Points track **number of independent decisions / open questions**, not files or lines touched. Spikes cost real points.
- Bias check: my estimates have run ~40% high by over-weighting novelty. Discount hard for "we have a template" — the thing I already documented as mirroring an existing flow is usually a 1–2, not a 5.

## Languages

### Go

- use `new()` to create pointers from values (new syntax in 1.26) instead of
  custom helper functions
