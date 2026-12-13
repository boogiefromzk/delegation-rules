# delegation-rules

delegation-rules is an agent delegation system for Claude Code, Cursor, Codex and Zed that saves tokens with no compromise on quality: the expensive model sets up and verifies every task, while cheap delegates do the work in reviewed loops.

## How it works

```mermaid
flowchart TD
    U["You"] -->|task, and changes at any time| O["Orchestrator, the expensive model"]
    O -->|recon brief| E["Explorer, cheap model"]
    E -->|findings with evidence| O
    O -->|open questions, once| U
    U -->|answers| O
    O -->|the first full review, its own read of the plan before you see it| O
    O -->|brief with standing rules, task, files, checks, the commands it may run, then the collected changes| W["Worker, cheap model"]
    W -->|quick checks green, for each task while the work is built| B["Basic reviewer, cheap model"]
    B -->|feedback with its reasons, until nothing blocks| W
    B -->|passed, then the orchestrator looks itself| O
    O -->|when all is implemented and the full checks are green, a short summary| U
    U -->|answers, when something was asked| O
    O -->|the final review, its own full read of the whole result| O
    O -->|simpler checks that help its read, where there is more to check| R["Reviewer, fresh cheap model"]
    R -->|findings and verdict, with their reasons| O
    O -->|tells the worker what to fix, in one batch| W
    W -->|fixes, checked on what changed and what depends on it| R
    O -->|the closing review, its own last full read, the acceptance before the hand-over| O
    O -->|ready to use| U
    W -.->|a command that was refused, handed back| O
    O -.->|a script for you, nothing irreversible| U
```

- The orchestrator, the expensive model, plans, decides and verifies; cheap delegates do the work: explorers read, workers change files, reviewers check.
- The orchestrator cuts the work into short tasks, and a delegate gets each task as a brief: what to do, why, and how the result is checked.
- Tasks that do not depend on each other run at the same time, so the work ends earlier.
- You can add or change requirements at any time; what you type is logged word for word and goes on a request list, so no request is lost.
- The state of the work stands in the `.debug` folder of your workspace, so a new session, or another tool with the same rule, can continue it.
- Questions come well prepared: the task is studied first, and then you are asked, in one round, only what you alone can decide, with options and a recommended answer; work that does not depend on your answers continues meanwhile.
- When the work is built, you get a short summary, ordered by what you asked for.
- You get the work ready to use: the orchestrator reviews everything itself, in full — the plan before you see it, the result when all is built, and the fixed result as the last acceptance — and reviewers only help it.
- The orchestrator explains in plain words and short sentences: the problem first, then what changes and why, then what is still unverified and what you must decide.

## What is in `dist/`

- `rules/delegation.md` is the rule. `rules/delegation.mdc` is a link to it, which Cursor's glob needs.
- `agents/` is one flat folder of nine files:
  - Claude Code: `Explore.md`, `general-purpose.md`, `review.md`.
  - Cursor: `delegate-explore.md`, `delegate-worker.md`, `delegate-review.md`.
  - Codex: `delegate-explore.toml`, `delegate-worker.toml`, `delegate-review.toml`.
- `skills/enable-delegation/` is the skill that checks your setup.
- `hooks/grok-delegate.sh` is the Grok launcher for Claude Code (see "Grok in Claude Code" below).
- `AGENTS.md` is a link to the rule, for Codex and Zed.

## Getting started

1. Copy the contents of [`dist/`](dist/) into the settings folder of your tool: `~/.claude`, `~/.cursor` or `~/.codex`; for Zed, link (or copy) `~/.config/zed/AGENTS.md` to `dist/AGENTS.md` and `~/.agents/skills/enable-delegation` to `dist/skills/enable-delegation` — Zed has no agent files. The folder may differ, especially on Windows. Links instead of copies work too and follow updates.
2. Start a new session. `/enable-delegation` now appears; run it. It checks that every file is in place and matches the model table at the top of the rule, tells you what only you can do, and probes the delegates.
3. To change models or effort, edit the table at the top of the rule and the matching lines in the agent files, then run the skill again.

## Grok in Claude Code

Claude Code can only run Claude models as subagents, so its delegates are Sonnet by default. With xAI's `grok` command-line tool installed and logged in, the delegates can run on Grok 4.7 instead: the orchestrator hands each brief to `grok-delegate`, a small script that checks the brief, starts `grok` with the role's tool limits, and returns Grok's report word for word.
- `/enable-delegation` detects `grok`, asks whether you want Grok delegates, and shows the settings lines and links to add; it writes nothing itself.
- The switch is one line in the `env` block of `~/.claude/settings.json`: `"DELEGATE_TO": "grok"` for Grok; the line removed for Sonnet.
- The same script can run a worker and its reviewer as a pair: the two hand work to each other, and the orchestrator is woken once, when the review is over.
- When a launch reports "Not signed in", grok's login has expired: run `grok login` again.
