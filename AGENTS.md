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

> **`--path` must be the checkout you are editing.** If you work in a git worktree
> (`.claude/worktrees/<branch>/`), pass that path. The literal path below is the main
> checkout and is usually on a different branch — running it verifies the wrong code.

> **Never run Godot on the default Bash timeout.** The tool auto-backgrounds at 120s, and **a
> backgrounded run cannot notify a subagent** — it finishes without waking the agent and the result
> is lost. This has cost this project many agent-hours. Each command below carries the `timeout` and
> `alarm` it needs. Pass them. Never tune one down.
>
> **Backgrounding permission differs by layer.** The MAIN conversation may background freely: it is
> woken when the work finishes and can collect the result. **A SUBAGENT may never background
> anything** — not a Bash command, not another agent. Nothing wakes it. Where work wants parallel
> fan-out, a subagent recommends the fan-out and the main conversation runs it.
>
> **Long runs belong to the main conversation.** A subagent does not run a command that can take
> longer than 2 minutes, and it does not wait on one. This covers every measurement cell, probe
> slice, sharded or full suite run, and any command the tool would move to the background. The
> subagent builds the probe or script, then ends its turn with a RUN REQUEST. The main conversation
> runs it, checks the result, and sends the output back to the subagent or uses it to continue.
> The compile check and `--import` stay with the subagent. Test suites run in the cloud only (`ANSWERS.md` #98).
> A RUN REQUEST states: (1) the exact command, with the `timeout` and `alarm` to pass; (2) the
> expected duration; (3) every file the run edits, and the step inside the script that restores it
> (a `trap`); (4) how to verify the restore; (5) which output to read back.

### Compile check (no editor needed)
```bash
/usr/bin/perl -e 'alarm shift; exec @ARGV' 200 /opt/homebrew/bin/godot --headless --check-only --quit --path <checkout>
```
Run this after every GDScript change. Zero errors expected.

### Rebuild the script class cache — do this FIRST when a new `class_name` file exists
```bash
/usr/bin/perl -e 'alarm shift; exec @ARGV' 400 /opt/homebrew/bin/godot --headless --import --path <checkout>
```
`--check-only` does **not** register a brand-new `class_name`, so you get
`Identifier "X" not declared`. Worse, a stale cache makes **existing fingerprint tests fail
with drifted hashes** — indistinguishable from a real regression. Five agents in a row have
lost a cycle investigating "pre-existing failures" that a rebuild cleared. Rebuild before you
believe any fingerprint failure.

### Tests
Tests run inside Godot via the Debug Panel (`F1` → `tests`) or headlessly. There is no
standalone CLI runner — Godot must execute them.

Full suite — **pass `timeout: 3700000`**, never 300000 or 600000, and the `alarm` below. Its
duration grows with the test count and swings with machine load, so no figure is recorded here:
this file has carried three in turn and each went stale. A too-high timeout costs nothing; a
too-low one loses the whole run:
```bash
/usr/bin/perl -e 'alarm shift; exec @ARGV' 3600 /opt/homebrew/bin/godot --headless --quit --path <checkout> -- tests
```
**One suite only (~5s)** — use this while working, and the full suite once at the end:
```bash
/usr/bin/perl -e 'alarm shift; exec @ARGV' 200 /opt/homebrew/bin/godot --headless --quit --path <checkout> -- tests vow
```
The filter is a case-insensitive substring match on the suite name. **A filter that matches nothing prints the
suite list, runs zero tests, and emits NO `Tests:` line — while still exiting 0. Skim past that and
it reads as a pass.** Always confirm a `Tests:` line came back. Suite names are not file names:
`Stage004SeamTests` registers as `seam`, so the filter `stage004` matches nothing.

**Get the authoritative list from the runner, never from memory or a planning doc.** Regenerate it
(the regex includes `.` so dotted suite names like `sanctum.layout` are not dropped):
```bash
<godot ...> -- tests __nomatch__ 2>&1 | sed -n 's/.*Debug output "  \([a-z0-9_.]*\)"/\1/p'
```
The 198 registered suite names (`scripts/check-shard-map.sh`, Phase D of V2-BOND-004) (115 captured 2026-09-20, nine camera and pointer suites, `econ_char`, `skill_reach`, `stop_short`, `stop_short_wiring`, `stop_short_search`, `directive_char`, `contact_cfg`, `stage_stop_ui`, `fingerprint_seek`, `felt_state`, `risk_probe`, `payout_ui`, `summon_price_ui`, `item_packs_char`, `inventory_save`, `inventory_service`, `item_packs`, `inventory_actions`, `inventory_moves`, `inventory_paths`, `inventory_ui`, `recipe_cost` and the V2-ITEM-001b suites listed below, and the V2-WEAVE-003 suites (`weave_thread_char`, `reserve_loose`, `reserve_unwired`, `reserve_snapshot`, `reserve_events`, `debug_thread`, in shard8) and `thread_assets`, `rope_sim`, `thread_string_ui`, `thread_motion`, `thread_zoom`, `thread_moments` (step 7, shard8), and the V2-BOND-004 Phase D suites (`bond_choice_ui`, `card_bark_ui`, `echo_popover_ui`, `out_card_ui`, `resolve_bond_ui`, `two_choice_buttons_ui`, in shard11) added since; post-`fingerprint`-suite split — see below.
A `seam`-suite split was also tried, measured to give no speedup, and reverted — `seam` remains
one suite):
```
actor arbiter archetype bark_popup behavior behavior_arbiter behavior_char bond_char bond_system bond_trigger
bridge calling calling_behavior combat combat_baseline combat_initiative
combat_roundtrip combat_terrain combat_ui consequence contact contact_actor continuity
conversation_repair contact_cfg cooldown derived directive directive_cfg directive_char divergence divergence_bark
echo_party echofactory econ_char economy emotion exclusive_action explore explore_p5 expr felt_state
fingerprint_combat fingerprint_determinism_combat fingerprint_determinism_endure
fingerprint_determinism_guide_spirit fingerprint_determinism_protect
fingerprint_determinism_purify_shrine fingerprint_determinism_pursue
fingerprint_determinism_recover fingerprint_endure fingerprint_guide_spirit
fingerprint_protect fingerprint_purify_shrine fingerprint_pursue fingerprint_recover fingerprint_seek
flow_transaction foundation_ui grid guidance guidance_bark identity institution intel inventory_actions inventory_moves inventory_paths inventory_save inventory_service inventory_ui item_packs item_packs_char
ko_death leadership live_movement_style maturity_baseline melee morale movement
movement_arbiter movement_fallback movement_option movement_path movement_style
objective objective_combat old_echo onboarding passive payout_ui pending_result prog realm recipe_cost
realm_prog realm_reward realm_ui recovery_compose recruit retreat reward risk_probe sanctum.layout sanctum.party
sanctum.summon sanctum_pulse save_integrity seam shrine sit_res situational skill
skill_loadout skill_reach skill_unlock stage_stop_ui stop_short stop_short_search stop_short_wiring
snapshot snapshot_contract snapshot_fingerprint snapshot_purity social_graph stage stage_bond_interrupt
statinit structure support terrain thread trace traversal unified_resolve vector
venture_char voice vow weave
```
Added since that capture: `board_camera.bounds board_camera.echo_detail board_camera.input
board_camera.view board_camera.zoom board_camera.pointer board_pointer combat_camera stage_camera`,
`directive_char`, `contact_cfg`, `stage_stop_ui`, `felt_state`, `fingerprint_seek`, `risk_probe` and `payout_ui`. V2-ITEM-001b added 13 suites (`pickup_ui` is the host of the UI steps): `pickup_char`, `finds_rules`, `directive_leave_flag`, `pickup_pick`, `pickup_rules`, `pickup_state`, `pickup_snapshot`, `pickup_actions`, `pickup_flow`, `pickup_debug`, `pickup_probe`, `pickup_unwired` and `pickup_ui`. V2-STAGE-010 added `hazard_char`, `hazard_place`, `hazard_geom`, `hazard_exposure`, `hazard_reveal`, `hazard_stop`, `hazard_effects`, `hazard_snap`, `hazard_combat`, `hazard_guard`, `hazard_tiles`, `hazard_ui`, `hazard_cue`, `hazard_feel`, `board_tileset` and `board_camera.shake`. V2-BOND-004 added `bond_char`, `bond_system`, `recovery_compose` and `stage_bond_interrupt`. V2-PROG-017 added `health`. The names below are the older list; this list can be stale: run the command above, or
`scripts/check-shard-map.sh`, which compares the live list with the shard map.
Names that look right and are WRONG: `guide_spirit` (it is under `movement`), `stage_explore`
(it is `explore`), `stage_objective` (it is `objective`), `stage004` (it is `seam`),
`fingerprint` (now `fingerprint_combat`, `fingerprint_purify_shrine`, `fingerprint_recover`,
`fingerprint_protect`, `fingerprint_endure`, `fingerprint_pursue`, `fingerprint_guide_spirit`,
plus their determinism-check counterparts `fingerprint_determinism_combat`,
`fingerprint_determinism_purify_shrine`, `fingerprint_determinism_recover`,
`fingerprint_determinism_protect`, `fingerprint_determinism_endure`,
`fingerprint_determinism_pursue`, `fingerprint_determinism_guide_spirit` — no bare `fingerprint`
or `fingerprint_determinism_self_check` suite exists any more).
 `tests snapshot` matches
`snapshot`, `snapshot_contract`, `snapshot_fingerprint` and `snapshot_purity`. An unmatched
filter prints the available suite names and runs nothing.

**Exact-match mode — `tests =<name1>,<name2>,...`.** A leading `=` switches from substring
containment to case-insensitive suite-name EQUALITY, comma-separated, so a caller can isolate a
suite whose name is a literal substring of a sibling's (`tests =combat_roundtrip` runs only that
suite, not `combat`/`combat_terrain`/`combat_baseline` too). Additive: plain `tests <filter>`
substring behaviour is unchanged. Built for scripted/sharded runs; still usable interactively.

### Save isolation — DELETE THE WHOLE SAVE DIRECTORY BEFORE EVERY RUN

Suites write saves into a shared directory under `/tmp`, by default `/tmp/echoes-vnext-tests/`.
**Stale files there silently corrupt results and produce false failures that survive a cache
rebuild.** Always start a verification run with the delete:

```bash
rm -rf /tmp/echoes-vnext-tests && <godot ... -- tests>
```

**The root is configurable.** Set `ECHOES_TEST_SAVE_DIR` to point every save artifact this
project writes during a test or a probe at a directory of your choosing instead of the shared
default (a missing trailing separator is normalized). Leaving it unset reproduces today's
behaviour byte-for-byte — same path, same `rm -rf /tmp/echoes-vnext-tests` cleanup. This is what
makes parallel Godot runs possible: see "Agent Orchestration" below. Delete whichever directory
you used before every run, custom or default — the contamination risk described next applies
equally to both.

**Why the delete matters.** `SaveService` writes six artifacts beside the primary save —
`.pending_a`, `.pending_b`, `.tmp`, `.bak1`, `.bak2`, `.bak3`
([SaveService.gd:173-181](core/save/SaveService.gd:173)). It returns `LOAD_MISSING` only when *no*
artifact exists ([SaveService.gd:116-118](core/save/SaveService.gd:116)). A helper that deletes
only the primary therefore leaves a recoverable backup, `boot()` never reaches
`make_new_save(<pinned seed>)`, and the test **resumes a previous run's campaign** — other
balances, other XP, another map, another hash. The production behaviour is correct; recovering from
a backup is what a crash-safe save system is for. The test harness is what is wrong.

Two tells that you are looking at contamination rather than a real regression:
- the "actual" hash **changes between identical runs**, or differs between a filtered and a full run
- a payload diff shows every integer arrived as a float (`43` → `43.0`) — that is a JSON round-trip,
  so the data was read back off disk instead of generated

**Never run two Godot processes against this project at the same time.** They share that directory
and contaminate each other. This applies to parallel subagents: serialize every test run.

### Reading the result — the runner ALWAYS exits 0
Exit status is not evidence. Only this line is:
```
Tests: 1442 total, 1442 passed, 0 failed
```
Pipe output to a file and grep the file. **Never re-run the suite to read a different field** —
the answer is already in the output you discarded.

**Targeted runs — use these while iterating (V2-INFRA-003).** `tests <filter>` runs only suites
whose reported name matches, case-insensitively, as a substring. `tests prog` runs the progression
suites in seconds instead of the whole 1600+ in minutes. `tests snapshot` catches `snapshot_purity`,
`snapshot_contract` and `snapshot_fingerprint` together. An unmatched filter prints the available
suites.

```bash
/usr/bin/perl -e 'alarm shift; exec @ARGV' 200 /opt/homebrew/bin/godot --headless --quit --path "$(git rev-parse --show-toplevel)" -- tests prog
```

**Timing output (2026-10-18).** Every run ends with a timing report after the suite lines: one
`TIMING_SUITE ms=<n> tests=<n> suite=<name>` line per suite (slowest first), then the 20 slowest tests as
`TIMING_TEST ms=<n> name=<name>`. `CoreTestRunner` measures each test with `Time.get_ticks_msec`.
The `Tests:` line is unchanged. The sharded script merges the shard reports into one table of the
20 slowest tests and the 15 slowest suites, and writes `timing-suites.txt` and `timing-tests.txt` to its log directory.
The times are wall-clock inside one process. They grow when processes compete for cores.

**Known failures (2026-10-18).** `CoreTestRunner.KNOWN_FAILURES` lists tests that fail today for a known
reason. A listed test that fails counts as passed, and the run prints `KNOWN_FAILURE ...` with the reason and
the error. A listed test that passes prints `KNOWN_FAILURE_NOW_PASSES`: remove its entry then. Today the list has
one entry, `movement_arbiter/avoid_overcommit_stays_proportionate`. It fails on main in the cloud and in CI at
least since 2026-09-28; its cause is not fixed. Add an entry only with a reason and an owner.

**Nobody runs a suite on Jeff's Mac (Jeff, 2026-12-29, `ANSWERS.md` #98).** No full, sharded or filtered run, by any
agent. Suites run in the cloud (see "CI" below). The compile check and `--import` stay local. Where this file tells
you to run a suite, read it as: push the work branch and read the CI result. The run commands describe what CI does.

### Sharded full-suite runs (parallel, same restriction as the FULL suite)

**Pass `timeout: 3600000` (60 minutes) on the Bash call that runs this script.** The run takes about 18
minutes on 4 cores and about 31 minutes on 2 cores. A shorter timeout risks the failure that is called out
above for the full serial suite: the tool moves the run to the background, a subagent is never notified,
and the work is lost.

```bash
scripts/run-tests-sharded.sh "$(git rev-parse --show-toplevel)"
```

Environment variables (all optional):

| Variable | Meaning | Default |
|---|---|---|
| `GODOT_BIN` | Godot binary | `/opt/homebrew/bin/godot` |
| `SHARD_JOBS` | How many shards run at the same time | number of CPU cores (`getconf _NPROCESSORS_ONLN`) |
| `ALARM_SCALE` | Integer that multiplies every shard alarm. Never below 1. Use a value above 1 on a slower or busier machine, or when `SHARD_JOBS` is above the core count. | 1 |
| `SHARD_MAP_FILE` | Another shard map, for example one suite per shard to measure suite times | `scripts/test-shard-map.sh` |

**`movement_fallback` in a sharded run (changed 2026-10-18).** `MovementFallbackGuardTests` reads a
process-wide ledger of legacy-selector fallbacks (`ActorStateMachine.legacy_selector_uses`). In its
own shard it saw only that shard's suites. It now runs in a separate **merge step** after all shards,
and it judges the ledgers of every shard:
1. Each shard process that has `ECHOES_TEST_SAVE_DIR` set writes its ledger to
   `<save dir>/legacy_selector_ledger.json` after its last test (`tests/LegacyLedgerFile.gd`).
2. The script runs one more Godot process: `tests =movement_fallback` with `ECHOES_LEGACY_LEDGER_IN` set to
   the shard ledger files. The process loads the entries before its first test. The guard test is unchanged.
3. `movement_fallback` is in `MERGE_SUITES` (`scripts/test-shard-map.sh`) and in no shard. The combined total
   still equals the serial total. A shard that writes no ledger makes the run INVALID (exit 1), like a
   missing `Tests:` line. A ledger file that cannot be read fails the guard and names the file.
4. The serial run keeps its in-process guard. Without `ECHOES_TEST_SAVE_DIR` nothing is written.

**What the serial guard really judges (Jeff, 2026-10-18: "match the serial verdict").**
`behavior_char/legacy_selector_fallback_is_loud` calls `take_legacy_selector_uses()` at its start. That
clears every entry that suites registered BEFORE it recorded. The serial guard therefore judges only the
entries recorded at or after that test (today only `pending_result`). On 2026-10-18 `combat_roundtrip`
recorded 57 real fallbacks (`perceived_actor_kind_mismatch`, `guide_spirit_01`) that the serial guard
never sees. The sharded run copies the serial rule: each shard sets aside the entries recorded before
that test as "ignored". The merge step prints them as a WARNING and does not judge them. The sharded verdict
equals the serial verdict. If `behavior_char/legacy_selector_fallback_is_loud` is renamed, change
`LegacyLedgerFile.SERIAL_WIPE_TEST` in the same commit; otherwise the merge step fails and says so.
Whether to remove the clearing is a decision for Jeff (open follow-up).

**How a sharded run works.** The script first runs `scripts/check-shard-map.sh` (see below). Then it starts
the shards of `scripts/test-shard-map.sh` in map order, at most `SHARD_JOBS` at a time. A finished shard frees
its slot for the next one. Each shard is one headless Godot process with its own `ECHOES_TEST_SAVE_DIR`
under `/tmp/echoes-vnext-sharded/saves/` and one call `tests =<exact suite names>`. After the last shard the
script runs the `movement_fallback` merge step, adds up every `Tests: N total, N passed, M failed` line,
and prints the timing tables. Wall-clock time is set by the longest shard, not by `serial time / shard count`.

**Measured on 2026-10-18 (4-core cloud machine, Godot 4.6-stable, 2194 tests):**

| Run | Wall-clock |
|---|---|
| Serial full suite (reported, Oct 2026) | about 53 min |
| Sharded, 9 shards of the Sept 2026 map, all at once | 22m33s |
| Sharded, 12 shards from measured times, 4 at a time (130 suites) | **17m40s** |
| Sharded, 13 shards, 132 suites plus the merge suite | 23m40s: the longest shard is shard 1 at 1420 s (the merge step is not timed). Measured on a GitHub-hosted runner (`ubuntu-latest`) |

All test time added up was 3637 s (60.6 min) for the first 130 suites, and is 3987 s with `felt_state` (7 s) and `fingerprint_seek` (344 s). The longest suite is `reward` at 1054 s, and one test in it,
`reward/pace_guide_spirit_runtime_escort_vs_protect`, takes 991 s. A suite is never split, so about 1058 s
(17.6 min) is the best wall-clock time for any shard count or core count, until a slow test changes. Five tests
take 2527 s, which is 69% of all test time: `reward/pace_guide_spirit_runtime_escort_vs_protect` (991 s),
`fingerprint_determinism_guide_spirit` (775 s), `combat_baseline/emotion_trace_guide_spirit` (281 s),
`fingerprint_guide_spirit` (279 s) and `fingerprint_determinism_pursue` (201 s). Cutting the cost of these
tests is the next gain. It needs a decision by Jeff and is not part of the runner work.

**Shard map and counts.** The map has 13 shards and one merge suite for the 198 registered suites (197 in the 13 shards, 1 in the merge step). The runner
checks the map before it starts a shard (`scripts/check-shard-map.sh`, see above). The comment at the top of
`scripts/test-shard-map.sh` describes how the map was packed and how to pack it again from new timing data
(`scripts/rebalance-shards.sh`). Update the counts in this file in the same commit that changes the map.

**Per-shard alarm is a HANG CEILING, not an expected duration.** The runner waits for each shard to exit
on its own. A shard that finishes early does not wait out its alarm. The alarm kills a shard only if it is
still running after that many seconds. Three verification passes on 2026-09-20 mistook an alarm value
for a run time. Read the real duration from the `elapsed_secs=` line at the end of the shard log. Each map
entry has its own alarm in its third field: 4 times its estimated time, never below 600 s.

If any shard's log has no `Tests:` line, the script fails (exit 1) and does not treat it as a pass. This
is the same trap as an unmatched filter, which runs nothing and exits 0.

**Same restriction as the full suite: it runs in the cloud only.** It starts several Godot processes that write to
disk.

**Never merge without a green FULL suite on CI.** This codebase has cross-cutting guards — a
one-file change has broken tests in unrelated suites more than once (the dispatch-action count
guard `flow_transaction/dispatch_action_count_is_99`, which counts the `match` labels in `FlowRuntime.dispatch` and went 83, 90, 92 in V2-ITEM-001b, then 94 and 95 in V2-WEAVE-003, then 96 and 98 in V2-BOND-004, then 99 with `debug.realm.select`, pull request 158; and a UI test that wired nodes from another screen). Never ship on a
hand-picked list of suites: on V2-PROG-017 it missed 5 failing tests that CI found. The sharded run is a full run: since 2026-10-18 it also judges `movement_fallback`
on the ledgers of all shards (see above), with the same verdict as the serial run. Choose one full mode
(sharded or serial) and run it once.

### CI (GitHub Actions, added 2026-10-18)

`.github/workflows/tests.yml` runs the sharded suite (`scripts/run-tests-sharded.sh`) on every pull request,
on one `ubuntu-latest` job (4 cores for a public repo). For a branch without a pull request:
`gh workflow run tests.yml --ref <branch>`.
- **Godot version.** The job reads it from `config/features` in `project.godot` (today `4.6`) and downloads
  `<version>-stable` from `godot-builds`, with a SHA-512 check. No version is written in the workflow.
- **Caches.** The Godot binary is cached by version. The `.godot` import cache is cached by a hash of the asset
  and `.import` files (not `.gd` files). Explicit save steps run before the tests, because the automatic
  save is skipped when a job fails.
- **Stale-cache trap.** The job ALWAYS runs `godot --import` after a cache restore (until it prints no errors,
  at most 3 times). That rebuilds the script class cache. Never remove this step: a stale class cache makes
  fingerprint tests fail with drifted hashes (see "Rebuild the script class cache" above).
- **Failure rules.** The job fails when the runner script exits 1 (a failed test, a shard without a `Tests:`
  line, a shard without a ledger, a crashed or killed shard). A separate step also fails the job when any log
  in the shard log directory has no `Tests:` line. Shard logs are uploaded as the artifact `shard-logs`.
- **Measured (GitHub-hosted runner, 12 shards, 4 at a time).** Run 3, warm caches: suite 958 s, job 16m37s,
  whole run 17m42s, `COMBINED: 2194 total, 2194 passed, 0 failed`. Run 1, cold caches: suite 1352 s, job 23m27s.
  Runner speed varies by about 40% between runs.
- **One job or one job per shard?** One job. A probe ran the heaviest suites each alone on a fresh runner:
  `reward` took 821 s alone against 946 s in the pool. A matrix would save about 125 s on that shard and add
  about 45 s of setup per job plus a merge job, so the net gain is near zero. The floor is the `reward` suite.

**Only ONE suite run at a time.** Tests share `/tmp/echoes-vnext-tests/`; two concurrent runs
corrupt each other's save fixtures.

**Test suites** (all in `tests/`):
EconomyTests, SanctumSummonTests, PartyTests, ActorTests, EchoSchemaTests, ActorStatInitTests,
DerivedStatTests, BehaviorModuleTests, MeleeTests, BehaviorArbiterTests, StructureTests,
MoraleInfluenceTests, KODeathTests, EmotionTests, VectorTests, DirectiveTests, GridTests,
CombatStateTests, CombatServiceTests, CombatRoundTests, CombatSnapshotTests, RetreatTests,
ArchetypeTests, StageProgressionTests, SkillDefinitionTests, CallingBehaviorTests,
ExclusiveActionTests, CooldownTests, PassiveIdentityTests, SkillLoadoutTests,
MaturityExpressionTests, ThreadServiceTests, VowServiceTests, SocialGraphTests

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

Code and tests cite these numbers. Do not renumber them.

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
13. Running Godot on the default Bash timeout — it auto-backgrounds at 120s and a subagent then loses all its work. Use the `timeout` and `alarm` given per command under **Tests**. A subagent may never background anything; the main conversation may.
14. Believing a fingerprint failure before rebuilding the script class cache with `--import`
15. Trusting the runner's exit code — it is always 0; only the `Tests: N total, N passed, M failed` line is evidence
16. Re-running the full suite to read a different field instead of grepping the log you already produced
17. Dispatching `flow.new_game` in a characterization test — `_generate_seed_root_string()` uses `Crypto.generate_random_bytes()`, so the campaign seed differs every run. Drive onboarding from `boot()`, which uses the pinned literal seed when no save exists
18. Constructing a service only to read from it. `SanctumService.new()` can write to `save_data`. Use a static reader
19. Duplicating a shared helper, or swapping in a lookalike API. If a helper has no clean owner, stop and report a blocker
20. Leaving a delegating shim on `FlowRuntime` so a reflection-based test keeps passing
21. Diagnosing a fingerprint failure without first deleting the shared `/tmp` save directory — a leftover `.bak1` makes the harness resume an old campaign, and the failure looks exactly like a real regression through a cache rebuild, a clean checkout and four repeat runs
22. Running two Godot test processes concurrently — they share the save directory and corrupt each other's results
23. Re-baselining a fingerprint constant to make the suite green before you can explain what moved — a constant you recalibrated without understanding is worse than no guard, because it still looks like protection
24. Reading a filtered run as green without checking a `Tests:` line came back — an unmatched filter runs nothing, prints nothing, and exits 0. Suite names differ from file names (`Stage004SeamTests` registers as `seam`)
25. Writing a brief that overrides or restates this file. Point the brief at this file. Never state a conditional rule without its condition
26. **Reproduction runs on a deterministic suite.** Re-running an identical suite to check a result "is stable" proves nothing here: seeds are pinned, there is no wall clock, and `core/` makes no `randf()` call. Two identical runs cost 14 minutes and carry the information of one. Run the suite again only when the change could move determinism itself — seeding, dispatch order, draw counts.
27. **Rigour that does not scale with risk.** The predict-then-observe attribution method (predict a moved value from the numbers, then observe it, then show a structural invariant held) is mandatory when a change moves recorded values. Applying it to a mechanical rename or a config migration with no new values costs a custom probe, ~200k tokens and ~70 tool calls for a two-function edit. Match the method to the blast radius.
28. Comments that restate the code or narrate history (see "File size and comments")
29. **Testing real input with `SubViewport.push_input()`.** It does not emulate touch from mouse. For real engine input use `Input.parse_input_event()` and then `Input.flush_buffered_events()` in the root window.
30. **Instantiating `AppRoot` in a test.** Its `_ready` starts the test runner again. Drive the live `AppRoot` that hosts the run, and restore its previous screen.
31. **Rendering screenshots with `--headless`.** The dummy renderer gives a null texture. On macOS, run `scripts/screenshot.gd` from a real window (command in the header of that script).

Full lesson history: `docs/LESSONS.md`

---

## Key References

- `docs/MEMORY.md`: systems inventory and service interfaces
- `docs/integration-map.md` and `docs/project_systems_audit.md`: ship status. Keep the two in step.
- `docs/skills/`: checklists (`godot-echoes-dev`, `echoes-sankofa-gdd`, `echoes-backlog`, `game-ui-ux-echoes`, `ponytail` for smallest-complete-change mode)
