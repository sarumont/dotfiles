---
name: thread-retro
description: Analyze recently settled T3 Code threads, across every provider, for recurring friction and propose changes to the user's habits, agent instructions, and skills. Read-only; it reports and changes nothing. Runs every 30 days from a T3 scheduled task, or when the user asks for a "thread retro", "thread analysis", or "insights across T3 threads".
---

# Thread Retro

Find patterns in the user's recent T3 Code threads and turn them into
concrete, ranked proposals. This skill only reads and reports. Don't edit
files, file issues, post messages, or settle threads; the user decides what
to act on.

Arguments: `--days=<n>` (default 30).

## 1. Collect the threads

- Page `t3_thread_list` with `allProjects: true, settled: true` through
  every page (`cursor` = the previous `nextCursor`, until it is null) and
  keep threads whose `settledAt` is inside the window. The list isn't
  ordered by `settledAt`, so don't stop at the first old one.
- Keep top-level threads only (`parentThreadId` null). Don't read subagent,
  council or delegated child threads: reading a child's final result marks
  it delivered, which changes its state. The parent's own messages are
  enough.
- Skip this skill's own runs: threads titled "Thread retro" or whose first
  message invokes `thread-retro`.
- Note the count per provider/model and how each thread ended (merged PR,
  release, filed ticket, answer only, abandoned).

If there are fewer than 5 threads, say so and stop.

## 2. Load what's already in place

Read the user's current instructions so you don't propose what already
exists: `~/AGENTS.md`, any harness-specific instruction file it is loaded
from (e.g. `~/.claude/CLAUDE.md`), and the names and descriptions of the
installed skills (`~/.agents/skills`, `~/.claude/skills`).

Read the newest previous report in `~/.local/state/thread-retro/` if one
exists. For each of its proposals, check whether it was adopted (the rule or
skill change is now present) and whether the problem still shows up in this
window.

## 3. Read the threads

Read every thread end to end with `t3_thread_read`: start with
`afterPosition: -1`, then pass each result's `nextPosition` until there is
none. When an item's text is cut off, continue it with `itemId` and
`textOffset` = `nextTextOffset`.

For more than ~10 threads, split them into batches of ~15 and hand each
batch to a subagent with this section as its brief; have each return
findings with thread links and short quotes, not transcripts. Each subagent
must first confirm it can call `t3_thread_read`; if it can't, read that
batch yourself.

Look for:

- **User corrections**: "no", "that's wrong", "I told you", repeated
  instructions, facts only the user knew. Each one is a missing rule or
  missing knowledge.
- **Reversed claims**: an agent stated something as fact and later retracted
  it. Note whether it reached anyone else (Slack, a PR, a ticket).
- **Tool failures that repeat**: the same command, tool, or auth failing in
  more than one thread, and the workaround agents fell back to.
- **Manual chains**: the same sequence of skills or commands the user drives
  by hand in several threads. Candidates for one skill.
- **Skill defects**: a skill's text contradicting what the user or the code
  said, or agents routing around a skill.
- **Provider problems**: behavior specific to one harness or model
  (looping, context bloat, repeating boilerplate, missing tools, acting
  without permission).
- **Thread shape**: threads that ran very long, compacted several times,
  mixed several jobs, or started from a thin prompt and needed several
  rounds to recover.
- **Harness gaps**: things the user asked T3 itself to do that it couldn't.
- **What worked**: prompts and habits that led to clean runs.

Count occurrences. A pattern needs at least 2 threads; a single case counts
only if it was costly (lost work, a wrong public message, an unauthorized
action).

## 4. Verify before proposing

For every skill defect or "knowledge only the user had", confirm the current
state with a file read or command before listing it (the skill text may
already be fixed; the fact may have changed). Mark anything you couldn't
verify as unverified.

## 5. Report

Write the report to `~/.local/state/thread-retro/<YYYY-MM-DD>.md`
(create the directory if needed) and post the same report as your final
message. Shape:

```
# Thread retro: <start date> – <end date>

<N> top-level threads (<per-provider counts>); <how they ended>.

## Since last retro
<each earlier proposal: adopted / not adopted; still occurring / gone>

## Your habits
<numbered; each: pattern, 1–3 thread links as evidence, the change>

## Agent instructions and skills (ranked by time saved)
<numbered; each: pattern, occurrences, thread links, the concrete change,
and where it lands — dotfiles, a local equivalent, or a repo — per the
"source of truth" rule in ~/AGENTS.md; say "unsure" if it isn't clear>

## Harness (T3) gaps
<each: what happened, thread links; check for an existing T3 issue before
suggesting a new one>

## Keep doing
<short list>
```

Link threads with the `link` value `t3_thread_list` returns. Quote the user
sparingly and briefly. End by asking which proposals to implement.
