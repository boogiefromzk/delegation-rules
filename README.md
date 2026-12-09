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
    O -->|the closing review, one last full review before the hand-over| R
    O -->|ready to use| U
    W -.->|a command that was refused, handed back| O
    O -.->|a script for you, nothing irreversible| U
```

- The goal is your job done correctly and fast. Delegates, parallel work, reviews and records are means: the orchestrator uses each consciously, to bring the correct result faster and to save costs, not as a goal in itself. It starts several agents at once only to test several hypotheses or for work that can be split into independent parts; where one is enough, it uses one. Managing cost is the orchestrator's work, not a delegate's. The checking is the same for every job, small or large.
- A task arrives. The orchestrator, which always carries the rule, first sends a small explorer to find the files involved and the open questions, unless the request already gives them.
- It asks you those questions once and cuts the work into short tasks.
- While the questions wait for your answers, the work that does not depend on them goes on.
- For each task it writes a brief: the standing rules of the role, pasted word for word, then exactly what to do and why, which files, which checks, and which commands it may run according to the tool's permission settings. A brief sets no time for the work: a delegate takes the time its task needs, and the orchestrator looks at one that takes longer than planned, and then lets it go on working, restarts it when it hangs, or corrects its task.
- A thin agent file turns each cheap model into a delegate. It pins the model and refuses any brief that lacks the standing rules.
- Explorers read and report each finding as a plain sentence with its evidence under it, and say what they did not search. What comes back to the orchestrator carries its evidence, never a summary alone.
- Workers edit only the files named and run the named checks until they are green. A worker that writes a text is told where to look and what the text is for. It writes for a reader from the first draft, states as fact only what it can point to, and names that source.
- Everything you ask for goes on a request list. Changes you send while the work is going on are collected, together with the orchestrator's own findings and the review notes that need no decision from you, and go in batches to the worker that holds those files, or to a fresh one, except a small change of about ten lines, or a change that the orchestrator has already decided word for word, which it makes itself once the worker has handed back and no reviewer is reading the file; while the work is being built, nothing is reviewed in full.
- You can add requirements while the work is running: a small one joins the task where it fits, a large one becomes a task of its own in the order of the work. A question of yours is answered at once and does not wait for the work.
- While the work is being built, each task that changes files gets a basic review: a cheap reviewer gives the worker feedback with its reasons on that one result while it is fresh, the worker fixes what blocks, and the orchestrator then looks at the result itself before anything is built on it. The orchestrator works from the delegates' reports, each verified by its delegate before hand-back. What a delegate notes beside its task, the orchestrator reads and decides: what can change the result is checked first by that delegate, the rest becomes a proposal. Reviewers keep to the task: fine tuning is decided at the final review, and what is not part of the task gets one line when it is important and is left out when it is not.
- When everything on the list is implemented, the orchestrator tells you and runs the full checks until they are green. Then it gives you a short summary, organised by what you asked for, and asks once what is still open; a proposal of its own only when it is important and related to the work. With nothing to ask it goes on: it never asks you just to confirm.
- Then comes the final review of everything that changed. The orchestrator does it itself: it reads the whole result once. Three simpler jobs belong to the review: holding the result against what you asked for, checking the facts stated in the changed documents and comments against their sources, and, where behaviour changed, finding what the change breaks. Where such a job is more than the orchestrator can do well itself, a cheap delegate does it first, and the orchestrator checks what the delegate reports instead of trusting it. What the review leaves for you alone to decide is asked once, right after it, and your answers are built and checked like a fix. If something must be fixed, the orchestrator tells the workers what to fix, all of it in one batch; then the checks run, and a reviewer looks only at what changed and at what depends on it. Then a second and last full review, the closing review, runs on the completed work as a double check before the hand-over: a fresh reviewer makes sure once more that nothing is missed and everything works, and then that the documents, the comments and the summary keep only what is related and needed and are easy to follow. No third full review follows: a later change, also a remark of yours, is looked at only where it changed something, and a note that is not built never causes a round. An open finding reaches you only when two fix rounds leave it open. Later you are asked once, and only what blocks a fix and is yours alone to decide, or when no way is left; other proposals are listed at the end.
- Delegates never ask anyone anything. They run only what the brief and the session notes allow, and hand back whatever they may not run.
- The orchestrator learns the sandbox and permission settings once per session, keeps them in those notes, and passes them on.
- Nothing irreversible happens without you: no commits, no deploys, no messages to real people.
- When the delegate model's usage limit is reached, the orchestrator stops and tells you; it never puts delegates on its own, expensive model.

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
