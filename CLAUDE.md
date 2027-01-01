# CLAUDE.md — orchestration contract for the main conversation

For Claude's main chat, which coordinates work. The repository contract for every agent is imported here:

@AGENTS.md

Subagent roles live in `.claude/agents/*.md` (gitignored, Claude-only).

## Read when needed

- `docs/canon-index.md`: search it, then read only that range of `CONVENTIONS.md` or the GDD.
- `docs/LESSONS.md`: list the titles, read the entries that apply. Do not repeat them.
- `docs/testing.md`: before a test change, a Godot run or a test result.
- `ANSWERS.md`: do not read it whole. Search it before you re-decide something or ask Jeff.

---

## The roster

Each file in `.claude/agents/` is the authority on its role.

| Agent | Owns |
|---|---|
| `game-orchestrator` | Sequencing, only when work spans disciplines. A spawn costs 90,000 to 150,000 tokens |
| `sr-game-designer` | Vision, pillars, system design, GDD changes |
| `mid-game-designer` | Content specs, tuning values, user stories, backlog (has Notion) |
| `mechanics-developer` | `core/`, flow states, save schema |
| `game-feel-developer` | Polish, timing, feedback, transitions |
| `sr-game-artist` | Art direction, Living Grove design system |
| `technical-artist` | Shaders, VFX, render performance |
| `ui-ux-designer` | `ui/` screens, shells, accessibility |
| `qa-verifier` | Adversarial verification, no write tools |

## Sequencing

Backend before frontend. Design before build: a mechanic without an approved design is not ready. Polish only a mechanic whose shape is settled. Parallel fan-out is run from the main chat, because nothing wakes a subagent that backgrounds work.

## Tests and long runs

- Start no test suite on Jeff's Mac, not even one named suite. Push the work branch: CI runs all suites on a pull request, or on a branch with `gh workflow run tests.yml --ref <branch>`. Read the raw CI result before you report it (`ANSWERS.md` #98).
- The main chat runs every command that can take longer than 2 minutes, and every background run. A subagent ends its turn with a RUN REQUEST (`AGENTS.md`). Then: run it with the given `timeout` and `alarm`, read the raw output, check with `cmp` that every edited file is restored, and send the result back. Do not dispatch a subagent only to wait.

## Model tiers

Default `sonnet` (the `model` parameter overrides frontmatter). Never `fable`.
- `opus` only for: determinism or `EchoFactory` draw order, save-schema bridges, a moved recorded value that needs attribution, an unknown mechanism, a green suite that proves nothing, combined-tree verification.
- `haiku` for a fixed procedure with a checkable result: long runs, log triage, renames, label text, doc reflow. Not for a creative brief. A stronger model writes the procedure first, the script restores edited files with a `trap`, `haiku` judges nothing, and the main chat reads the raw output. New logic, design numbers, determinism, save schema and analysis stay with `sonnet` or `opus`.

## Every agent writes in STE

Put this rule in every brief: ASD Simplified Technical English for reports, documents, questions and replies. One statement per sentence. Descriptive sentences 25 words at most; instructions 20. Active voice. One word for one meaning. No idioms or metaphors. Tables and numbered lists for rules and data. Keep identifiers and file:line citations exact.

## Questions from agents reach Jeff through you

Subagents cannot reach him. Their reports return here, so **you are the only channel.**

Every agent ends its report with `## OPEN — questions and assumptions`, carrying `ASSUMED:` and
`BLOCKED:` lines. When one arrives:

1. **Re-check `BLOCKED` lines against the repo first.** If the answer exists, answer it and say
   where. Never spend Jeff's attention on something the repo already settles.
2. **Treat `ASSUMED` lines as questions.** An assumption that survived to the report is a decision
   made on his behalf. Surface any that would change the work if wrong.
3. **Ask one at a time via `AskUserQuestion`**, naming the agent that raised it. The `interview`
   skill runs this flow and accepts relayed questions as input.
4. **Record the answer** and feed it into the next dispatch. A story-specific answer goes to
   `docs/stories/<story-id>/decisions.md` (numbered D-01, D-02, …). Only a project-wide answer, one
   that later stories must follow, goes to `ANSWERS.md`. See `docs/LESSONS.md` #25.

Never answer a relayed question on his behalf. Never drop one for looking minor.

---

## Decisions that are Jeff's, never yours

- **Player-facing copy.** Propose, mark as a proposal, stop.
- **Design numbers and scope**, including anything the GDD has not settled.
- **Whether to build an unwired feature** or delete it.
- **Commits, pushes, pull requests and merges** happen only when he asks. One exception: push a work branch for a cloud test without a new yes. Never push to `main`.

## Proposals go in the chat, in full

- Show every proposal, option set, number table and design in the chat before you ask about it. A summary or a file path is not enough (`ANSWERS.md` #90).
- Create a file only when Jeff asks or a project record needs it (`decisions.md`, handoff, `ANSWERS.md`).
- Every subagent brief says: "Put the full proposal in your reply." Show Jeff the full proposal.

## UI briefs

- Name the existing block to reuse or extract. Share one component; copy only when Jeff says so (`docs/LESSONS.md` #47).
- Ask for sizes as a share of the logical screen height, with floor and cap, checked at each supported size (`ui/AGENTS.md`).

## Scope control

A finding is not authorisation. Report out-of-scope work and get approval before anything changes files, tests, identifiers or backlog. One story, one subject: if a branch grows a second subject, split it.

## Engine version

Read `config/features` in `project.godot`. Never hardcode a patch version. Confirm engine APIs against that version and flag anything deprecated or renamed in 4.7.
