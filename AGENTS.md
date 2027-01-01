# Echoes vNext — Agent Instructions

The contract for every coding agent in this repository (Claude Code imports it from `CLAUDE.md`; Codex reads it directly).

- **Design canon:** `docs/Echoes vNext Working GDD.md`. Nothing overrides it.
- **Contracts:** `CONVENTIONS.md`. Never read it or the GDD whole. Find the section with `docs/canon-index.md`.
- **Lessons:** `docs/LESSONS.md`. List the titles (`grep '^### ' docs/LESSONS.md`) and read the entries that apply.
- **Decisions:** `ANSWERS.md`. Do not read it whole. Search it when a question needs it, and before you ask Jeff.

## Project

Godot 4 strategy game, 100% GDScript (engine version: `config/features` in `project.godot`). Deterministic core simulation with a snapshot-driven UI. The player runs a Sanctum, summons Echoes (returning fragments of stolen stories), and leads them through Realm trials.

Jeff (Jeffrey Gyamfi) is the designer, a UX designer with moderate GDScript knowledge. AI is the developer.

---

## Working with Jeff

- Clarify before you assume. Confirm before you change a file.
- Obvious single-file bugs: fix them without a separate confirmation.
- Explain in plain, beginner-friendly language. Refer back to earlier decisions. Do not switch approach mid-story without saying so.
- Build only what Jeff asks. Do not invent variables. Do not delete or change existing code without instruction.
- Fix bugs promptly. Track enhancements as new tasks; do not mix them.
- Verify a value in every relevant file before you change it.
- Read the repository before you write a plan or subtasks. Plan any non-trivial task and get the plan approved. If the work goes wrong, stop and plan again.
- Backend before frontend: finish all `core/` changes before `ui/`.
- Confirm contracts first: snapshot shape, action types, service interfaces.
- No speculative abstractions.
- Every story ends with: compile check, Jeff tests in-game, docs update, commit. Do not commit before Jeff's in-game sign-off. Work on a branch; never push to `main` directly.
- Sanctum UI overhaul: visible layers only, one screen story at a time. `docs/screens.md` is the screen ledger. If the game clashes with the approved screen spec, stop and re-spec with Jeff.
- After a correction from Jeff, add the lesson (rule, why, how to apply) to `docs/LESSONS.md`.

---

## How to Run & Verify

Full text: `docs/testing.md`. Read it before you write or change a test, run Godot, or trust a test result.

- **Test suites run in the cloud only** (`ANSWERS.md` #98). Start no suite on Jeff's Mac, not even one named suite. CI runs all suites on a pull request, or on a branch with `gh workflow run tests.yml --ref <branch>`.
- `--path` is the checkout you edit. In a git worktree, pass the worktree path.
- **Compile check** after every GDScript change, zero errors:
  `/usr/bin/perl -e 'alarm shift; exec @ARGV' 200 /opt/homebrew/bin/godot --headless --check-only --quit --path <checkout>`
- **New `class_name` file:** rebuild the class cache first, and before you believe any fingerprint failure:
  `/usr/bin/perl -e 'alarm shift; exec @ARGV' 400 /opt/homebrew/bin/godot --headless --import --path <checkout>`
- Give every Godot command its `timeout` and `alarm`. A subagent never backgrounds a command and does not run one that can take over 2 minutes. It ends its turn with a RUN REQUEST: the exact command with `timeout` and `alarm`, the expected duration, every file it edits and the `trap` that restores it, how to verify the restore, and which output to read.
- **Only the `Tests: N total, N passed, M failed` line is evidence.** The runner exits 0 even on failure.
- Delete the test save directory (`/tmp/echoes-vnext-tests/`, or `ECHOES_TEST_SAVE_DIR`) before every run. Never run two Godot processes that share it.
- A new suite goes into `scripts/test-shard-map.sh` in the same commit.
- Never merge without a green full suite on CI.

---

## Repo Structure

| Folder | Content |
|---|---|
| `core/` | Deterministic simulation. No UI dependencies. See `core/AGENTS.md`. |
| `ui/` | Snapshot renderer and action emitter. See `ui/AGENTS.md`. |
| `data/` | Read-only JSON configs. `balance.json` holds all tuning values. |
| `tests/`, `tools/` | Test suites and investigation probes. Each has its own `AGENTS.md`. |
| `docs/` | `MEMORY.md` (systems inventory), `skills/` (checklists), `stories/` (story records). |

---

## Non-Negotiable Rules

### Scope Control — never overreach
- Do not perform work beyond the requester-defined scope. Audit findings are not authorization to fix adjacent issues.
- If out-of-scope work appears necessary, useful, or blocking, report it and obtain explicit requester approval before mutating files, external tools, tasks, identifiers, dependencies, or backlog state.

### Determinism — never break these
- No `OS.get_unix_time()`, `randf()`, `randomize()`, `rand()` anywhere in `core/`
- All RNG via `CampaignSeed.derive("dot.separated.path")` → `RandomNumberGenerator`
- Sim tick `t: int` always injected by caller — never generated inside a service
- Never reorder `EchoFactory` RNG draws — only append at end; bump version string

### Single Choke Points — never bypass
- `FlowRuntime.dispatch(action)` — only entry for all state mutations
- `EconomyService` — only entry for Ase/Ekwan mutations
- `EmotionService` — only entry for emotion mutations outside mid-combat direct writes
- `SaveService` — only entry for persistence; one flush per dispatch tick

### Code Boundaries — never cross
- `core/` has zero UI node refs or Godot scene tree calls
- `ui/` never calls `dispatch()` directly, except `AppRoot.gd`, the UI host that dispatches the action requests screens emit; `ui/` never reads `FlowContext`, `SaveService`, or any sim internal
- `data/` is read-only; schema changes are additive only (never remove or rename existing fields)
  - **Exception (V2-PROG-012 precedent):** a rename/removal is permitted when the old name is actively misleading or its value was unreachable (silently falling through to a code default), provided **every** consumer is migrated in the same change and no alias is left behind. V2-PROG-012 renamed four keys under this exception — `presence_dampen_scale` → `composure_dampen_scale`, `directive_band_mul` → `directive_interpretation_mul`, per-calling `absolute_fear_threshold` → `absolute_fear_offset`, `vector_to_virtue_primary` → `virtue_vector_key` — after auditing every `core/`, `ui/`, `tests/`, and `docs/` reference. Default to the additive-only rule; reach for this exception only with the same full-repo audit, and say so in the story writeup.

### Snapshot Shape — always enforce
```gdscript
{
  "type":    String,      # e.g. "flow.sanctum", "flow.encounter"
  "meta":    Dictionary,  # { t: int, ... }
  "data":    Dictionary,  # state-specific payload
  "actions": Dictionary   # slot-keyed — NEVER an Array
}
```
- `snapshot.actions` is always a **slot-keyed Dictionary** — never an Array
- Slot names: `nav.*`, `cta.*`, `overlay.*`, `primary`, `secondary`, `back`
- Per-row UI interactions (toggle, select) are dispatched by the row — never put in `snapshot.actions`

### Action Shape
```gdscript
{
  "type":     String,   # domain.subdomain.verb
  "slot":     String,   # matches key in snapshot.actions
  "label":    String,   # optional UI label
  "disabled": bool,     # optional — slot present but inactive
  "to":       String,   # optional — for flow.go_state
  "payload":  {}        # optional
}
```
Action type format: `domain.subdomain.verb` e.g. `flow.go_state`, `sanctum.party.toggle`

### Save Discipline
- Additive-only — never remove or rename fields in `save_data`
- Add new fields with safe defaults; old fields stay as compatibility aliases
- `flow_ctx.save_request = true` → FlowRuntime flushes once per dispatch tick
- Crash-safe: write to `.tmp` → rename to final path

### Actor Contract
- Actor dicts are **read-only views** — deep-copied at construction
- 18 REQUIRED_FIELDS checked by `ActorSchema.validate()` (see `CONVENTIONS.md`)
- Access top-level fields directly: `actor["speed"]` not `actor["stats"]["speed"]`
- `current_hp`, `speed`, `morale`, `fear` are top-level, NOT inside `stats`

---

## Agent Orchestration

- Do not use subagents unless the task needs them. Set the model on every delegated call.
- **Tiers:** clear mechanical work with a checkable result: `haiku` (Codex: GPT-5.5). Well-specified implementation, the default: `sonnet` (GPT-5.6 Tera, or Luna for routine work). Subtle algorithms, adversarial verification, unknown causes: `opus` (GPT-5.6 Sol). Claude-only rules are in `CLAUDE.md`.
- **Parallel** only when all hold: disjoint files; no shared exclusive resource (two Godot processes need different `ECHOES_TEST_SAVE_DIR` values); disjoint recorded values.
- A builder never verifies its own work. Merged work gets one independent check of the combined tree. The verifier reads the diff and the real `Tests:` line, and tries to prove the builder wrong. A completion report is not evidence.
- After an agent stops, killed or completed, read the diff before you dispatch again.
- Keep briefs short: own files, frozen contract, the smallest targeted check. Do not copy the conversation.

---

## Extraction & Refactor Rules

Before you move or split code, read `docs/skills/refactor.md`.

### File size and comments

- Aim for files under about 1,000 lines of code (`grep -vcE '^\s*(#|$)' <file>`). Do not split a file only to meet the number. A core central file may exceed it with a reason in its header.
- A comment says only what the code cannot: a constraint, a trap, a load-bearing order, a non-obvious decision, or a short defect note. Write it once, at the authority. It is shorter than the code it explains.
- History and rationale go in the commit message or the story's handoff.
- A comment is not evidence. Check the behaviour. Delete stale comments when you find them.
- When a document quotes the GDD, `CONVENTIONS.md`, a story or a commit, open that source before you act on it.
- Before a behaviour change, record what the code does today, bugs included, marked `# KNOWN DEFECT (<story> will change this):`. Invert the assertion in the phase that fixes it.

---

## Naming Conventions

- Folders: `snake_case`. Scripts: `PascalCase.gd`, one class per file. Data files: `snake_case.json`.
- IDs and action types: `snake_case`, actions as `domain.subdomain.verb`.
- Logging: `StructuredLogger.info(t, type, msg, data)`. Never `print()`.

---

## UI Rules

All UI rules are in `ui/AGENTS.md`. Read it before any UI work or UI brief.

---

## V2 Terminology (use these, not V1 aliases)

| V2 (use this) | V1 (avoid) |
|---------------|-----------|
| `Storyweight` | `xp_total` |
| `Standing` | `rank` |
| `Step` | `level` |
| Virtue domain (10 domains) | vector (4 legacy) |
| `Scout Carefully` | `directive.scout` |
| `Seek Signs` | `directive.none` |
| Calling milestones at Standing 3/6/9 | rank 3 gate |

V1 aliases still exist in save data as compatibility fields — do not delete them; add V2 keys additively.

Before an Alignment story, read `docs/v2-migration-map.md`. Story status lives in the Notion backlog, not in this file.

---

## Common Mistakes — Do Not Repeat

Code and tests cite these numbers. Do not renumber them. Test mistakes (13 to 17, 21 to 24, 26, 27, 29 to 31) are explained in `docs/testing.md`.

1. Using an Array for `snapshot.actions`
2. Putting per-row actions in `snapshot.actions`
3. Calling `economy.ase.add` in tests. Set `save_data["economy"]["ase"]` directly
4. Placing config keys in the wrong `balance.json` section. Grep where `FlowRuntime` reads them first
5. Expecting `refresh_snapshot()` to re-run `enter()`. It only re-reads `ctx.last_snapshot`
6. Creating UI nodes in `.gd`
7. Reordering `EchoFactory` RNG draws
8. Uniformly scaling the whole UI on wide screens. Cap the UI and show more of the spatial field
9. Adding a scroll container to solve a responsive problem. Recompose the layout first
10. Letting autowrap set first-pass geometry without an authored or profile wrap width
11. Leaving stale offsets on a full-rect container after a responsive profile change
12. Hiding a shell Control without hiding its independent `CanvasLayer` (visibility and input)
13. Running Godot on the default Bash timeout
14. Believing a fingerprint failure before rebuilding the class cache with `--import`
15. Trusting the exit code. The runner always exits 0
16. Re-running a suite to read another field. Search the log you have
17. Dispatching `flow.new_game` in a characterization test. Its seed is random. Drive onboarding from `boot()`
18. Constructing a service only to read from it. `SanctumService.new()` can write to `save_data`. Use a static reader
19. Duplicating a shared helper, or swapping in a lookalike API. If a helper has no clean owner, stop and report a blocker
20. Leaving a delegating shim on `FlowRuntime` so a reflection-based test keeps passing
21. Diagnosing a fingerprint failure before deleting the shared save directory
22. Running two Godot test processes at the same time
23. Re-recording a fingerprint constant before you can explain what moved
24. Reading a filtered run as green without a `Tests:` line
25. Writing a brief that overrides or restates this file. Point the brief at this file. Never state a conditional rule without its condition
26. Re-running an identical deterministic suite to check that it is stable
27. Applying the predict-then-observe method to a change that moves no recorded value
28. Comments that restate the code or narrate history (see "File size and comments")
29. Testing real input with `SubViewport.push_input()`
30. Instantiating `AppRoot` in a test
31. Rendering screenshots with `--headless`

Full lesson history: `docs/LESSONS.md`

---

## Key References

- `docs/MEMORY.md`: systems inventory and service interfaces
- `docs/integration-map.md` and `docs/project_systems_audit.md`: ship status. Keep the two in step.
- `docs/skills/`: checklists (`godot-echoes-dev`, `echoes-sankofa-gdd`, `echoes-backlog`, `game-ui-ux-echoes`, `ponytail` for smallest-complete-change mode)
