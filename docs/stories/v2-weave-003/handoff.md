# V2-WEAVE-003 — running handoff

Story: Thread reserve cap, held and loose Threads, expansion, dormant loss logic.
Purpose: one place for the main chat and all agents to regain context after a compaction.
**AFTER EVERY COMPACTION, READ THIS FILE FIRST (Jeff, 2026-12-03).** Also saved in the main chat's memory.
Every agent brief that needs story context must tell the agent to read this file.
Rule: the main chat updates this file at the end of every step, every Jeff decision and every agent
result. Read this file first. Then read `decisions.md` (the decision record). Write in STE.

Last updated: 2026-12-03 (after the Godot shader spike and the backend preparation were started).

## 1. Where we are

| Stage | State |
|---|---|
| Plan | Approved. File: `/Users/jeffreygyamfi/.claude/plans/delightful-giggling-gadget-of-668aaf8c-4d3c-4aa1-a63b-cf5d560c476f.md` (rules, config keys, save fields, build steps 0 to 9, test plan). |
| Phase A (player-facing design) | Layout, motion, art, palette settled. Not yet done: marks test (skipped for now), Godot shader spike (running), snapshot contract freeze, approval record. |
| Backend build | Started in preparation only (step 0 documents, step 1 characterization tests). No production code changed. |
| UI build | Not started. Waits for the spike result and a frozen snapshot contract. |
| Commits | NOTHING is committed. Commit, push and PR only when Jeff asks. |

### Build steps tracker (from the plan)

| Step | What | Owner | State |
|---|---|---|---|
| 0 | `decisions.md` D-01..; `docs/weave/thread-system.md`; `docs/weave/stories.md` (full text shown to Jeff in the chat first) | sr-game-designer | `decisions.md` written. The two Weave drafts are being written (reply only, no file). |
| 1 | Characterization tests (record today's behaviour, `# KNOWN DEFECT` labels) | mechanics-developer | Test file being written. NOT run (Godot busy). RUN REQUEST expected. |
| 2 | Cap function, `arrived_seq`, derived held set, promotion, held-only selection | mechanics-developer | Not started |
| 3 | Expansion by Continuity band (`cap_by_band`), high-water mark; `data.threads` keys | mechanics-developer, mid-game-designer | Not started |
| 4 | Dormant loss logic (`advance_reserve_loose`), unwired marker, `reserve_unwired` suite | mechanics-developer | Not started |
| 4b | Temporary F1 debug commands `debug.thread.grant`, `debug.thread.age` | mechanics-developer, ui-ux-designer | Not started |
| 5 | Snapshot projection (Sanctum, Realm Select) | mechanics-developer | Not started. Contract not frozen yet. |
| 6 | Combined verification | qa-verifier | Not started |
| 7 | UI inside the shared `ThreadSlotItem` | ui-ux-designer, game-feel-developer | Not started |
| 8 | Docs update, Jeff tests in game, commit | main chat | Not started |
| 9 | Notion notes (show text in chat first; only on Jeff's yes) | main chat | Not started |

## 2. Rules that bind this story (short; full text in `AGENTS.md`, `CLAUDE.md`, `~/.claude/CLAUDE.md`)

- Write to Jeff in STE. Player-facing copy is NOT STE and is Jeff's decision. Copy is the LAST step before his playtest.
- Every proposal goes in the chat in full, before Jeff decides. Create a file only if Jeff asks or a project record needs it. Every subagent brief says: "Put the full proposal in your reply. A file is optional."
- Confirm before changing files. Ask when unclear. Never decide design numbers or scope for Jeff.
- Backend before frontend. Design before build. Verification is never self (qa-verifier on the combined tree).
- Godot binary and `/tmp/echoes-vnext-tests/` are exclusive. Never two Godot runs at once. Any run over 2 minutes: the subagent ends with a RUN REQUEST and the main chat runs it. Subagents never background anything.
- Agents default to sonnet. Opus only for determinism, save bridges, attribution, combined verification. Haiku only for fixed scripts.
- No hard-coded tunables (ANSWERS #83): config or resource. Share one UI component (LESSONS #47): extend `ThreadSlotItem`.
- Game is not live; saves are disposable (ANSWERS #88). No save bridge needed.
- Mouse and touch first. Keyboard, gamepad and accessibility pass later.
- **Jeff has red-green colour blindness.** Check every palette in deuteranopia and protanopia. Separate by lightness and blue-yellow.
- Agents' hand-backs are model output, not Jeff's approval.
- After a Jeff correction: update `~/.claude/lessons.md`.

## 3. Decisions

The record is `docs/stories/v2-weave-003/decisions.md`.
- D-01 to D-13: rules and lifecycle (from the plan). Word note: plan says "fraying"; project says "loose".
- D-14 to D-21: Thread art, layout, interaction, rope motion.
- D-22 to D-25: gradient-map method, Round 2 palette, Jeff's colour blindness, marks test (skipped for now).
- D-26 to D-31: rope tuning values, prototype findings, entry zoom, see-through cut, bubble and tint, assembly review.

Short form of the design Jeff approved:
- Thread = ball of thread. Ready (held) = ball in a bead-style glass bubble. Loose (over the cap) = bare ball, loosened. Coming undone = sagging, frayed. Empty = empty bubble. Tiers: clean, compromised (knot), broken (cut gap).
- One vertical string on the right, top pinned to the Ase panel. Bead turned 90 degrees, ball upright. Loose balls hang on the same rope, ball in front. No plate, no hover, no count label.
- Sanctum bead 32 logical units; at most 6 loose balls then "+N". Tap the strip: rope sways, then one zoom (start 400 ms, 600 ms) to the Weave screen. Drag only the bottom tassel (Sanctum only). Weave beads 96 or 48; scrollable; only held beads selectable; select gives a step-out and a rope tug. Same rope zooms across screens.
- Rope tuning: `{"gravity":5300,"damping":1.7,"iters":8,"bend":0.3,"mass":2.7,"spring":960,"tap":330,"settle":3,"stepout":28,"reducedMotion":false}`.
- Palette Round 2 with tier bands (broken dark, clean middle, compromised light). Hex values are not frozen until the Godot spike.
- Layer order of a Ready bead: ball, glass tint in front (about RGB 190,215,225 at 22%, tunable), bubble outline, glass highlights, two code-drawn holes (bigger than the rope), rope in front of the holes.

## 4. Art and prototype files (all untracked)

| Path | What |
|---|---|
| `docs/concept_art/threads/` | The ten approved Acceptance images (colour, cream background). |
| `docs/concept_art/threads/prompt-sources/` | Copies named by piece number, for the image prompts. |
| `docs/concept_art/threads/masters/` | The accepted greyscale masters on magenta: 9 balls, bubble `v02_no_hole`, highlights `v02_inset`, tassel, tie mark, rope segment. Older bubble versions are kept for reference. |
| `docs/visual-plans/sanctum-thread-art-package-prompts.md` | The 14 image prompts and the bubble round 2 fixes. |
| `docs/visual-plans/thread-state-matrix.html` | State and tier matrix. |
| `docs/visual-plans/sanctum-thread-string-mockup.html` | String layout mockup (vertical, 24 and 32 px, Weave zoom). |
| `docs/visual-plans/sanctum-thread-rope-physics-prototype.html` | Rope physics and entry zoom prototype. Jeff tested it ("perfect"). |
| `docs/visual-plans/thread-virtue-palette-study.html` | Palette study (round 1 and round 2). |
| `docs/visual-plans/thread-bead-assembly-preview.html` | Assembled layers with the Round 2 palette. |
| `docs/visual-plans/thread-recolor-test.html`, `sanctum-thread-metaphor-study.html`, `sanctum-thread-reserve-*`, `sanctum-thread-art-in-context.html`, `sanctum-thread-imagegen-prompts.md` | Earlier or superseded artefacts. |
| `prototypes/thread_shader/` | The Godot shader spike (in progress; owned by the technical-artist). |
| `docs/stories/v2-weave-003/decisions.md`, `handoff.md` | This record. |

## 5. Agents in flight (update when each returns)

| Role | Task | State |
|---|---|---|
| technical-artist | Godot shader spike: gradient map, palette resource, material strategies, draw calls, import settings, broken ramps. Works only in `prototypes/thread_shader/`. | Running. Uses Godot. |
| mechanics-developer | Step 1 characterization test file. May not run Godot. | Running. |
| sr-game-designer | Step 0 drafts of `docs/weave/thread-system.md` and `docs/weave/stories.md`, returned in the reply only. | Running. |

## 6. Open items for Jeff

1. Sizes as shares of the logical screen height (base 1280x720, stretch canvas_items, expand; ResponsiveLayoutController). Proposal: Sanctum bead 4.4% of height (min 24 units); Weave 13.3% and 6.7% by profile; everything else as a ratio of the bead. Jeff said: compare in the spike first. Decide after the spike.
2. Per-virtue marks (second cue for his colour blindness): skipped for now. Revisit after the spike and the palette check.
3. Backdrop colour will change; re-check tint, outline and broken-bead contrast when it is final.
4. Phone cost of the moving rope (estimate 1 to 5 ms per frame): accept or measure on a device.
5. Where the palette resource lives and its format: the spike recommends.
6. Player-facing words for Ready, Loose, Coming undone ("Ready" may clash with Echo readiness, WEAVE-004). Last step before the playtest.
7. Jeff's red-green type (deuteranopia or protanopia): not told yet.
8. Plan open points: numbers in the config table; Defer rule (D-05); whether Echo fallout at unravel stays; the debug command; story id for the Thread stat and Storyweight effect; which PROG-012 row WEAVE-005 depends on.

## 7. Known issues and risks

- `git status` shows `docs/Echoes vNext V2 Story Backlog ...csv.import` modified. It is a Godot import side effect (the spike). RESTORE it with `git checkout -- <file>` after the spike ends, after checking that nothing else changed it. Tell Jeff.
- The dark outline of the painted art nearly vanishes on dark backdrops; broken beads have low contrast. Deferred to the final backdrop (D-31).
- Under red-green colour blindness colour alone does not separate 30 cells (best about 7 dE00). A second cue is likely needed.
- Ball and bubble must stay separate sprites (the bubble tilts, the ball stays upright). Batching may break with per-colour materials: the spike measures it.
- The characterization tests are unproven until the run (RUN REQUEST).
- The plan still uses "fraying" in places; rename to "loose" when the docs are written.

## 8. Next actions (queue)

1. When the spike returns: verify its report and files; restore the `.csv.import` file; present results to Jeff; update decisions (material strategy, palette location, import settings).
2. When the test agent returns: check the table; run the RUN REQUEST myself (filtered suite, own `ECHOES_TEST_SAVE_DIR`, confirm the `Tests:` line, restore edited files); send the result back; show Jeff the table.
3. When the docs agent returns: show Jeff the two drafts in the chat in full. Write the files only after he agrees. Then commit only if he asks.
4. Freeze the snapshot contract (`thread_loose` with `step: loose|last_step`; confirm with the final design) and write the approval record under `docs/concept_art/threads/` or `docs/visual-plans/`.
5. Run steps 2 to 6 in order with fresh agents per step, then qa-verifier on the combined tree. UI (step 7) after the contract freeze and the spike.

## 9. Environment notes

- Worktree: `/Users/jeffreygyamfi/Sites/echoes-vnext/.claude/worktrees/cranky-proskuriakova-c4adbe`. Branch: `claude/weave-003-scope-fa5850` (main is `main`). Work from the worktree; do not cd to the main checkout.
- Python with PIL/numpy: `/private/tmp/claude-501/-Users-jeffreygyamfi-Sites-echoes-vnext--claude-worktrees-cranky-proskuriakova-c4adbe/668aaf8c-4d3c-4aa1-a63b-cf5d560c476f/scratchpad/venv/bin/python`. Scratchpads are temporary; keep anything durable in the repo.
- Browser pane: files open as static snapshots; pages over about 500 KB may be refused; reset viewport emulation to desktop after use. Image tools: Jeff generates images himself; the masters use flat magenta (255,0,255) that is keyed out.
- Notion: only on Jeff's yes. The connector cannot delete rows.
- Full transcript of the earlier conversation (for deep recall): `/Users/jeffreygyamfi/.claude/projects/-Users-jeffreygyamfi-Sites-echoes-vnext--claude-worktrees-cranky-proskuriakova-c4adbe/` (session `.jsonl` files).

## 10. Change log

- 2026-12-03: file created. Art (14 pieces), layout, motion, palette Round 2 settled. Spike and backend preparation started.
- 2026-12-03: docs agent returned drafts of docs/weave/thread-system.md and docs/weave/stories.md (not on disk; shown to Jeff in chat; write only after he agrees). Findings: CONVENTIONS get_band signature is wrong vs code; no round-1 comparable-games table exists in repo; duplicate backlog rows (CONTINUITY-002, WEAVE-005). Shader spike and characterization-test agents still running.
- 2026-12-03: characterization agent returned. New file tests/WeaveThreadCharacterizationTests.gd (12 tests, suite weave_thread_char, NOT run, NOT registered). Needs one line in ui/AppRoot.gd after line 640 (WeavingRiteTests.register) — waiting for Jeff yes. Then run: godot --import, --check-only, filtered run =weave_thread_char with own ECHOES_TEST_SAVE_DIR, after the shader spike frees Godot. Expected: Tests: 12 total, 12 passed. Findings: Sanctum and rite list Threads in different order; cap shown not enforced; select_thread accepts any Thread; third intake of one realm may overwrite Threads (id collision, ThreadService.gd:137-141); tests/AGENTS.md says register in CoreTestRunner.gd (stale).
- 2026-12-03: shader spike returned (prototypes/thread_shader/, 8.3 MB, tracked files clean, no Godot running now). Gradient map matches preview (max diff 1 of 255). Palette: .tres next to shader recommended. Material: B2 instance uniform + z_index layers + sprite holes recommended (fallback B1); not tested on phone. Import: lossless + mipmaps ON (5.35 MiB for 15 art files). Open: hole size 22% vs ~28%, border colour missing in Round 2, rope ph 320 vs 542, ASTC/phone test, qa-verifier check of spike claims. Godot is free: test run waits only on Jeff yes for AppRoot.gd line.
- 2026-12-03: Jeff accepted spike choices (D-32): .tres palette, B2 + z layers + sprite holes, lossless + mipmaps, hole ~28%. Still waiting: Jeff yes for AppRoot.gd line; Weave drafts decision; border colour; sizes-as-shares.
- 2026-12-03: Jeff approved AppRoot.gd line (added). Ran import, compile check (clean) and =weave_thread_char: Tests: 12 total, 10 passed, 2 failed. Fails are test assumptions: rite_reject_removes_thread (script error at test line 379, woven_threads on Dictionary), save_roundtrip_fields (key order after load is alphabetical, run_index returns float 0.0). Run output: /private/tmp/weave_char_run.txt. csv.import restored with git checkout again.
- 2026-12-03: Step 1 DONE. Characterization suite fixed and rerun: Tests: 12 total, 12 passed, 0 failed (/private/tmp/weave_char_run2.txt). Tracked changes: ui/AppRoot.gd (1 line). Untracked: tests/WeaveThreadCharacterizationTests.gd(+.uid). Step 2 (cap, arrived_seq, held set) not started; waits on Jeff go-ahead and open items.
- 2026-12-03: Jeff said start step 2 in parallel with Weave drafts and open items. Dispatched mechanics-developer (sonnet, background) for step 2 backend: cap function, arrived_seq, derived held set, promotion, held-only selection, held-count readers; no UI, no loss logic. It may run Godot (filtered suites only). While it runs, do NOT run Godot or edit core/ or tests/. Docs and open items proceed in chat.
- 2026-12-03: Jeff said write both files. Wrote docs/weave/thread-system.md and docs/weave/stories.md (untracked, not committed). Added two lines vs the draft: save/load sorts ids; CONVENTIONS get_band note. Six open questions from the docs agent are being asked via the question tool.
- 2026-12-03: Jeff answered the docs questions (D-33): no CONTINUITY-001 dependency, PROG-012 251 done, fill rule (held below cap enters held at once), Realm Select full count (confirm at step 5), loose_* names OK, new comparable-games research wanted. Docs updated. Research agent dispatched (sr-game-designer, read-only).
- 2026-12-03: Step 2 BUILT (mechanics-developer) and I reran: compile clean, Tests: 88 total, 88 passed (weave_thread_char 16 + thread, onboarding, weave, bridge, echo_party). Changed: ThreadService (reserve_cap seam, ordered_ids, held_ids, loose_ids, is_held, arrived_seq at intake, thread_seq_next), SaveSchema, WeavingRiteService.get_candidates (new required threads_cfg param), WeaveController, FlowWeavingRiteState, FlowEchoPartyState, SanctumSnapshotBuilder. FlowRealmSelectState unchanged. Not yet independently verified (qa-verifier at step 6). Notes: FALLBACK_CAP=4 in code (revisit step 3, ANSWERS #83); select_thread refusal is a silent ignore (confirm); Sanctum rows still list ALL Threads until step 5/7; third-intake overwrite defect remains (assign owner, qa step 6). Weave docs written to docs/weave/ and updated with D-33. Research agent running (comparable games, read-only). Next: step 3 expansion (needs mid-game-designer for data.threads cap_by_band; numbers are Jeff-owned).
- 2026-12-03: Research agent returned (comparable games). Shown to Jeff in chat; not yet written to thread-system.md part 8. Findings: held-vs-waiting common and waiting group rarely lost (supports D-13); caps grow by play (supports D-10); gentle neglect is mood/missed content (supports D-12, D-07); no precedent found for display with no count and no slot row (D-18 is a design bet, playtest it); hard loss draws mods; Wildermyth retirement pays back; unbounded loose queue has no precedent. Tomodachi Friends not verified to exist. Sources mostly wiki/guide level.
- 2026-12-03: Jeff approved: research table written to thread-system.md part 8; loose queue has no soft limit (D-34). Open for Jeff: border colour; sizes as shares. Next: step 3 expansion (cap_by_band) on Jeff go-ahead; mid-game-designer writes data.threads keys; numbers are Jeff-owned.
- 2026-12-03: PROCESS CHANGE (Jeff): qa-verifier runs after EVERY implementation step with filtered suites only. Full suites run once, at the end of backend (main chat, sharded, RUN REQUEST). Plan step 6 now means the end-of-backend combined verification plus full suite. Step 2 QA dispatched.
- 2026-12-03: Step 2 QA (qa-verifier) done: 11 attacks PASS, no defect breaks the claim. Filtered run Tests: 311 total, 311 passed. Findings: D1 RealmSelect still counts all (expected, step 5); D2 selected_weave_thread_id not cleared in flow_ctx when not held (low, harmless); D3 Sanctum label says "N threads held" and lists all rows until step 5/7 (UI); D4 apply_outcome has no own held check (defence in depth). Third-intake overwrite defect confirmed pre-existing, not worsened. FALLBACK_CAP=4 matches old default; SanctumScreen.gd:348 still has literal 4. Awaiting Jeff on fixes (D2, D4, FALLBACK_CAP, overwrite defect). Next: step 3.
- 2026-12-03: Jeff said fix all four QA findings: D2 stale selection, D4 held check in apply_outcome, fail loud on missing cap (replaces FALLBACK_CAP), third-intake overwrite defect (unique ids). Sent to mechanics-developer. D1 (RealmSelect) and D3 (Sanctum label/rows) stay for steps 5 and 7. Re-QA after the fix, then step 3. While it runs do NOT run Godot or edit core/tests.
- 2026-12-03: Four QA fixes built (mechanics-developer): D2 clears flow_ctx.selected_weave_thread_id in build_snapshot (QA: check snapshot purity); D4 apply_outcome new required last param threads_cfg, refuses non-held; FALLBACK_CAP removed, missing base_reserve_cap = push_error + cap 0; _gen_thread_id unique (.r<k> from run_index upward). Their runs: 140/140 and 161/161 passed, 3 new tests (weave_thread_char now 19). KeeperIntroService also changed. Re-QA dispatched (qa-verifier). While it runs, no Godot, no core/tests edits.
- 2026-12-03: Re-QA of the four fixes: runs 121/121 and 99/99 pass. Overwrite fix, D4, missing-cap path, choke point PASS. Defects (all low): (1) D2 writes flow_ctx inside build_snapshot; the project moved such clears out of builders into FlowRuntime.dispatch (tests/FlowSnapshotFingerprintTests.gd:21-60); safer: keep local copy only and rely on handlers + FlowRuntime.gd:233 entry clear. (2) tests/WeavingRiteTests.gd:394-413 fixture replaces flow_ctx so config_service is null; test passes with a cap-0 empty snapshot; fix: set runtime.flow_ctx.config_service = cs. (3) test names still say "overwrites". Asked Jeff: accept D2 write or move it.
- 2026-12-03: Jeff decided: move D2 clear from build_snapshot to handle_begin_rite refusal; fix WeavingRiteTests fixture (config_service) and rename overwrite tests. Sent to mechanics-developer. Then a short re-QA, then step 3.
- 2026-12-03: Step 2 re-fix verified by main chat: builder write removed, handler clear present, Tests: 220 total, 220 passed (17 suites). Step 2 DONE. Jeff: proceed with step 3 immediately.
- 2026-12-03: Step 3 started. (a) mid-game-designer adds data.threads.cap_by_band (proposed: awakening 4, habit 4, role 5, governance 5, differentiation 6, cultural_maturity 6; base_reserve_cap 4 stays as floor; Jeff tunes). (b) Then mechanics-developer builds cap growth inside ThreadService.reserve_cap seam with cap_high_water (never shrinks), no writes in snapshot builders, promotion on cap growth by derivation. (c) Then qa-verifier (filtered). Balance.json is edited by designer only; no other agent touches it meanwhile.
- 2026-12-03: cap_by_band added to data/balance.json by mid-game-designer (diff +8 lines, valid JSON, proposed values, Jeff tunes). Sent step 3 logic to mechanics-developer: cap = max(base, cap_by_band[band], cap_high_water); high-water written where Continuity changes (not in builders); promotion on growth by derivation; tests by band and threshold; no loss logic. Then qa-verifier.
- 2026-12-03: Step 3 BUILT by mechanics-developer; I reran: Tests: 238 total, 238 passed (18 suites). Design: ThreadService.reserve_cap(threads_cfg, continuity_cfg, save_data) pure read = max(base, cap_by_band[band], sanctum.cap_high_water); cap_for(save, config_service); sync_cap_high_water after add_points in WeaveController (Accept) and ContactController; get_candidates/apply_outcome now take cap:int; SaveSchema sanctum.cap_high_water default 0; 9 new tests (weave_thread_char now 28); proof: removing the sync line gives 27/28. Weakness: future add_points callers must call sync. cap_for deep-copies balance twice per snapshot. Config guard test asserts cap_by_band in [base, 6]. Step 3 QA dispatched. Next: step 4 dormant loss logic.
- 2026-12-03: Step 3 QA done: runs 153/153 and 174/174; 13 attacks PASS, no defect breaks the claim. Findings: (1) MEDIUM-LOW coverage: no test of cap holding after Reject through dispatch; no test for ContactController sync. (2) LOW design: high-water stored only at add_points; cap_by_band tuning up or pre-step-3 save can lose never-shrinks; every future add_points caller must remember sync. (3) LOW debug: AppRoot.gd:1924 institution unlock raises continuity without sync. (4) LOW ui: cap above 6 hides held Threads on rite screen (6 rows); guard test is config-only; decision at UI step. (5) LOW cost: ~2 balance deep copies per cap_for, ~8 per begin_rite. (6) stale comment SanctumSnapshotBuilder.gd:327. (7) no SaveService repair for cap_high_water/thread_seq_next. Asked Jeff which to fix.
- 2026-12-03: Jeff said fix ALL step 3 QA findings (tests, robust high-water at one exit, compute cap once per dispatch, comment + SaveService repair). Sent to mechanics-developer. AppRoot.gd:1924 debug edit, if needed, is a ui/ edit: agent must report it as a request. cap>6 rite-screen question stays for the UI step.
- 2026-12-03: Step 3 QA fixes built. B: FlowRuntime.dispatch exit calls _sync_thread_cap_high_water() (gate: continuity points changed) + boot sync (new save before first write); controller syncs removed; no ContinuityService signature change. C: cap once per dispatch (begin_rite 11 -> 5 balance copies). D: comment + SaveService repair for thread_seq_next, cap_high_water. 5 new tests (weave_thread_char 33). I reran 20 suites: Tests: 287 total, 287 passed. No test file moved. FlowRuntime is the choke point, so re-QA runs a wide filtered set. ui/AppRoot.gd:1924 needs no edit (next dispatch stores the mark). Limit: raise+drop inside one dispatch would lose the peak (none exists today).
- 2026-12-03: Step 3 fixes re-QA done: runs 228/228, 223/223, 139/139 pass; 12 attacks PASS; no defect breaks the claim. Heavy suites (stage, fingerprint_*, combat_roundtrip) timed out in QA; main chat running them as RUN REQUEST (script /private/tmp/w3_heavy.sh, results /private/tmp/w3_heavy_run{1,2,3}.txt, summary /private/tmp/w3_heavy_summary.txt). Low findings: L1 misplaced doc comment at FlowRuntime.gd:984-986; L2 gate compares points only (mark lags config tuning until points change; _cap_sync_points reset in new_game untested); L3 repair test lacks bool/null/negative/float; new-save boot mark not tested directly; get_thread_cap_cfgs single-copy fix invisible to tests. While heavy runs go, NO other Godot.
- 2026-12-03: Heavy suites run by main chat: stage 10/10, fingerprint_pursue+fingerprint_determinism_pursue 2/2, fingerprint_determinism_combat+combat_roundtrip 48/48. All pass after the FlowRuntime dispatch-exit change. Sent L1/L2/L3 small fixes (comment move, tests only) to mechanics-developer. Next: step 4 after a quick check.
- 2026-12-03: STANDING ORDER (Jeff): proceed through step 6 (4 dormant loss, 4b debug commands, 5 snapshot projection, 6 end-of-backend combined verification + full suite). Fix ALL QA findings without asking. Stop only for a question Jeff must answer; BEFORE asking, check earlier work (decisions.md, ANSWERS.md, handoff) and the Weave design (docs/weave/thread-system.md, plan). Ask via AskUserQuestion. Waiting for L1/L2/L3 small-fix agent, then step 4.
- 2026-12-03: Step 3 DONE: L1/L2/L3 fixed (suite weave_thread_char 37). My check: 10 suites Tests: 157 total, 157 passed. Step 4 started: mid-game-designer adds data.threads loss keys (unravel_ticks 3, clean_extra_ticks 2, first_loose_forgiven true, unravel_continuity_penalty 3, unravel_morale_delta -6, unravel_max_per_tick 1, defer_pause_max_run 2; PROPOSED, Jeff tunes). Then mechanics-developer builds advance_reserve_loose (dormant, unwired) + reserve_unwired suite; then QA; then 4b debug commands (ui/ part for F1 console by ui-ux-designer), step 5, step 6.
- 2026-12-03: Step 4 loss keys written to data/balance.json by mid-game-designer (7 keys, valid JSON, PROPOSED). Designer note: if the tick is per Realm, a clean Thread survives 5 Realms loose (3+2) — may be slow; Jeff to judge when SANCTUM-004 sets cadence. Sent step 4 build to mechanics-developer (advance_reserve_loose dormant, skip rule, costs, ledger, reserve_unwired suite, direct tests); exception granted: AppRoot.gd registration lines only.
- 2026-12-04: Step 4 BUILT by mechanics-developer; I reran 21 suites: Tests: 284 total, 284 passed. New: ThreadService.advance_reserve_loose (dormant), note_weave_outcome (called in WeaveController.handle_begin_rite), WeavingRiteService.drawn_echoes, SaveSchema/SaveService sanctum fields (first_loose_used, weave_since_tick, defer_skip_run, last_loose_token, unravel_ledger), loose_ticks per Thread, tests/ReserveLooseTests.gd (13), tests/ReserveUnwiredTests.gd (2, ALLOWED_CALLERS empty; step 4b must add debug controller file in the same change), weave_thread_char 39. AppRoot.gd +2 registration lines. Agent assumptions: forgiven first loss uses the unravel slot, no Continuity/morale cost, Thread stays, loose_ticks reset; Defer counts SKIPS not every Defer; cfg bundle {threads, continuity, weaving_rite}; ledger unbounded; Keeper-intro Accept does not set weave_since_tick. No upper-case UNWIRED marker used (PickupUnwiredTests would require a follow-ups.md row). Step 4 QA dispatched.
- 2026-12-04: Step 4 QA done: runs 155/155 and 129/129 (mine 284/284); 14 attacks PASS, no defect breaks the claim. Findings to fix (standing order): LOW-1/LOW-3 silent code defaults for missing loss keys -> loud push_error + no unravel on missing config, config guard test; LOW-2 per-Thread loose_ticks/arrived_seq repair on load; coverage gaps (empty drawn list, threshold boundary, max_per_tick 2/3, no loose_ticks); ReserveUnwiredTests scan tools/, string fragments, multi-line. Sent to mechanics-developer. Then step 4b (debug commands; DebugPanel/DebugController are under ui/; use ui-ux-designer or granted exception).
- 2026-12-04: Step 4 QA fixes done by mechanics-developer: loud missing loss config (no silent defaults, config_missing skip), per-Thread repair on load, new tests, stronger ReserveUnwiredTests (scans core/ui/tools, fragment match). I reran 21 suites: Tests: 294 total, 294 passed. Step 4b started (fresh mechanics-developer): core debug.thread.grant and debug.thread.age in DebugController (core/runtime/controllers), ALLOWED_CALLERS gets that one file, dispatch count +2. After it: ui-ux-designer wires the F1 console text in ui/components/DebugPanel.gd; then QA of 4/4b fixes; then step 5.
- 2026-12-04: Step 4b core built (fresh mechanics-developer): DebugController handle_thread_grant/handle_thread_age (payload shape; TEMPORARY), ThreadService.add_thread (one intake, crystallize_threads uses it), ConfigService.get_weaving_rite_cfg (moved overlay; WeaveController delegates), ALLOWED_CALLERS = DebugController only, dispatch count 92 -> 94 (test renamed dispatch_action_count_is_94; AGENTS.md:293 updated by main chat), tests/DebugThreadTests.gd (10), AppRoot.gd +1 registration. Agent run: 250/250. Console commands: thread grant <count> [virtue] [clean|compromised|broken]; thread age [steps] [trigger_id]. Console parsing lives in ui/AppRoot.gd (recipe pattern) -> ui-ux-designer dispatched to wire it. docs/MEMORY.md:453 keeps the historic _is_92 mention (history, left).
- 2026-12-04: Step 4b F1 console wired (ui-ux-designer): ui/AppRoot.gd route + parse_thread_command + thread_console_lines + _run_thread_command (debug builds only, recipe pattern), 3 new tests (debug_thread now 13). Console: thread grant <count> [virtue] [clean|compromised|broken]; thread age [steps] [trigger_id]. I reran 25 suites: Tests: 371 total, 371 passed. UI suites pickup_ui, inventory_ui, foundation_ui timed out for the designer (200 s); main chat runs them with 580 s (script /private/tmp/w3_ui.sh, results /private/tmp/w3_ui_run{1,2,3}.txt, summary /private/tmp/w3_ui_summary.txt). No other Godot until done. Next: QA of step 4 fixes + 4b; then step 5.
- 2026-12-04: MAIN CHAT FOUND A REGRESSION. UI suites (main chat run, 580 s): pickup_ui 323/323, inventory_ui 51/51, foundation_ui 20/21: bank_timer_on_loaded_and_recovered_campaigns fails "Unexpected save retry state on boot". Cause: step 3 boot sync of cap_high_water on a LOADED save requests a save at boot. Lesson: filtered QA suites missed foundation_ui; end-of-backend full suite is the real gate. Fix dispatched (fresh mechanics-developer): loaded-save mark stored in memory only, no save request at boot; new-save path and dispatch-exit sync unchanged. Then main chat reruns =foundation_ui (RUN REQUEST). QA of 4/4b fixes after.
- 2026-12-04: Boot regression FIXED (loaded save: mark in memory only, no save request). Main chat run: foundation_ui 21/21. Agent filtered run 146/146. csv.import clean. Next: qa-verifier on step 4 fixes, 4b, console; then step 5.
- 2026-12-04: QA of step 4/4b/boot: claims 2-5 hold. Fix list: (1) loss path loud on missing weaving_rite keys + continuity/cap_by_band blocks, (2) _unravel erase by dict key tid, (3) D-35 forgiveness = first unravel event + forgiven fact exposed for UI announcement, (5) robustness: non-Dictionary cfg blocks, empty trigger_id, scanner limits noted. Dispatched to mechanics-developer.
- 2026-12-04: Step 4 QA fixes done (F1 loud config, F2 erase by key, F3 forgiven fact already in result `forgiven:[ids]` + ledger `forgiven:true`, F5 robustness). Agent filtered run 170/170. Step 4/4b closed. Next: step 5 snapshot projection.
- 2026-12-04: Step 5 built (reserve_view/loose_step/last_forgiven in ThreadService; Sanctum keys thread_held, thread_loose, a_thread_is_loose, thread_forgiven_used, thread_last_forgiven; Realm Select thread_held_count/loose_count/cap/a_thread_is_loose/last_threads_result; contract in snapshot-contract.md). Main chat ran --import (csv.import restored), check-only 0 errors, reserve_snapshot 15/15, snapshot_fingerprint 2/2 (Sanctum hash re-recorded, cause: 5 additive keys), reserve_loose 25/25, weave_thread_char 40/40. Next: qa-verifier on step 5, then step 6 combined + full suite.
- 2026-12-04: Step 5 QA: claims hold. Fix list: F2 test mutation gaps (nav held vs all, held entry keys, aliasing, cap from config, promoted-after-payout, stale id, decision when earned 0), F3 duplicate(true) on last_threads_earned, F4 decision token depends on earned_count>0 (main chat assumption, documented in contract). F1 (Sanctum label counts all) stays UI step 7 (known D3). last_step means "next tick reaches threshold", NOT "unravels next tick": UI copy must not promise loss. F5 balance deep copies: left as known low. Dispatched fix.
- 2026-12-04: Step 5 QA fixes done (reserve_snapshot 22/22, decision needs earned_count>0, duplicate(true), 7 new tests with mutation proofs). Next: step 6 = combined qa-verifier (opus, read-only, no Godot) + main chat full sharded suite.
- 2026-12-04: Shard map fixed (5 new suites added to shard8; check-shard-map OK 164 suites; AGENTS.md count 159->164). Starting full sharded suite (main chat, background).
- 2026-12-04: Step 6 combined QA (opus, read-only) done: claims 1-6 hold. Fix list pending until full suite finishes (editing during the run would corrupt it): H-1 debug commands must refresh Sanctum (reenter_outcome), H-2 base_reserve_cap into _loss_cfg_problem, M-1 thread-system.md stale sentences, M-2 debug age N>1 idempotence + false comments, M-3 stale counts (AGENTS.md:273, CONVENTIONS.md:1383, stories.md:66, shard8 comment), L-1 snapshot entries carry arrived_seq as the stable UI key (ids can be reused after weave), L-5/L-6 doc fixes, decisions.md D-35 row placement. Left: L-2, L-3 (damaged/old saves), L-4 partly.
- 2026-12-04: FULL SHARDED SUITE (main chat): COMBINED 3438 total, 3438 passed, 0 failed, PASSED (exit 0). csv.import unchanged. This is before the step 6 fix list. Fix agent next; after it, filtered re-run + (final backend full suite re-run decision: re-run sharded once more after fixes).
- 2026-12-04: Step 6 fixes done (H-1 refresh via _thread_saved_outcome, H-2 base_reserve_cap in loss check, M-2 repeat guard + FlowContext.debug_thread_age_seq, L-1 arrived_seq in entries = D-36, docs/counts). Agent filtered runs all green (debug_thread 17, reserve_loose 25, reserve_snapshot 22, etc.). Main chat now runs the end-of-backend full sharded suite again.
- 2026-12-04: END-OF-BACKEND FULL SHARDED SUITE (main chat, after step 6 fixes): see result line in w3_full2. Backend steps 0-6 done; next: short QA of step 6 fixes, then UI step 7 (needs Jeff input on open items).
- 2026-12-04: RESULT of the line above: COMBINED 3442 total, 3442 passed, 0 failed, PASSED, exit 0; csv.import unchanged. BACKEND (steps 0-6) COMPLETE. Jeff's standing order ended at step 6: stop and report; step 7 (UI) needs Jeff input on the open items.
- 2026-12-04: QA of step 6 fixes: claims 1-5 not refuted; 3 LOW: L-A debug id containing # breaks repeat guard (reject # in id), L-B Thread with missing arrived_seq shows -1 (SaveService backfill), L-C FlowWeavingRiteState._collect_thread_reserve entries lack arrived_seq (add for UI key consistency). Fix dispatched.
- 2026-12-04: Low fixes L-A/L-B/L-C done (hash id refused; arrived_seq backfill in SaveService repair; rite entries carry arrived_seq). Agent filtered runs green (weave_thread_char 41). Main chat runs the final full sharded suite.
- 2026-12-04: FINAL backend full sharded suite after low fixes: see w3_full3 (COMBINED line recorded in chat). BACKEND FINAL. Next: UI step 7, needs Jeff on open items.
- 2026-12-04: Plan rewritten and added to the repo as docs/weave/v2-weave-003-plan.md (marked V2-WEAVE-003 PLAN; loose names, D-33..D-36, step states, step 7 parts, open items). Not committed. decisions.md header now points to it.
- 2026-12-04: PR 143 MERGED (squash, 409217fc), CI sharded-suite pass. Step 7 started on new branch claude/weave-003-ui from origin/main. Untracked art/prototype/visual-plans files travel with the working tree; they go in the step 7 PR (Jeff did not choose otherwise).
- 2026-12-04: Step 7 proposal shown to Jeff. Decisions D-37 (events_seen save field + action, option A), D-38 (loose beads visible full colour, selectable, selection explains why not usable; UI-only inspect assumed), D-39 (art in step 7 PR, 2 commits). Next: backend F-1 (rite snapshot thread_loose + cap) and F-2 (thread_events_seen) via mechanics-developer; 3 static mockups via ui-ux-designer (S0 gate).
- 2026-12-04: Backend F-1/F-2 verified by main chat (import, check-only 0 errors, shard map OK 165, reserve_events 15/15, snapshot_fingerprint 2/2, flow_transaction 9/9). Mockups M1-M3 built (docs/visual-plans/sanctum-thread-string-on-real-sanctum.html, realm-select-thread-result.html, weave-screen-loose-and-forgiveness.html). Jeff answered D-40/D-41. Awaiting Jeff approval of the mockups (S0).
- 2026-12-04: S0 gate PASSED (D-42 approval record). Build starts: S1 (art, palette, shader; technical-artist), then S2/S3 (ui-ux-designer). Nothing committed yet; commits only when Jeff asks.
- 2026-12-04: Jeff reminder: real rope physics for ALL motion incl. drag (D-43). S6 RopeSim stays mandatory; M3 motion is reference only. S3 builds the string physics-ready; no hand-animated stand-ins.

## STEP 7 STATE (updated 2026-12-04) — read this first after a compaction
Branch `claude/weave-003-ui` (from main after PR 143 merged, 409217fc). NOTHING of step 7 is committed (Jeff commits only on request; D-39: art in the step 7 PR as 2 commits: docs+art, then code+runtime art).
Decisions this phase: D-37 (events_seen option A), D-38 (loose select UI-only), D-39 (art PR), D-40 (relative sizes; CLAUDE.md + AGENTS.md updated), D-41 (shared dark brown border; NO virtue marks; Keeper-intro Accept is not a weave; Keeper intro must use the new bead art/colours; tassel inert on Weave), D-42 (S0 approval record: M1/M2/M3 approved), D-43 (ALL rope motion is real physics).
Done: backend F-1/F-2 (rite snapshot thread_loose + thread_reserve_cap; sanctum.thread_events_seen, action sanctum.thread.events_seen, Sanctum key thread_unseen_events; dispatch guard 95; suite reserve_events 15/15 verified by main chat; class import done; shard map OK 165 suites). Mockups M1-M3 in docs/visual-plans (approved).
In flight (background agents): S1 (technical-artist): assets/ui/thread/ art, ThreadPalette .tres, B2 shader, ThreadRopeTuning, tests/ThreadAssetTests.gd (suite thread_assets). S6a (technical-artist): ui/components/thread/RopeSim.gd + tests/RopeSimTests.gd (suite rope_sim), NOT run yet (no Godot allowed for it).
Main chat TODO after both report: run `godot --headless --import --path .` (restore the tracked csv.import with git checkout), compile check, add registration lines (AppRoot.gd RopeSimTests.register, shard map, AGENTS.md counts) for rope_sim, run thread_assets and rope_sim, then QA both (verification is never self).
Next build steps: S2 rebuild ThreadSlotItem (bead; replaces VIRTUE_PALETTE disc), S3 static string on real Sanctum (ThreadString; remove ThreadPanel + literal cap 4; move Active Effects panel left by lane+8; hide string in placement mode; rewrite SanctumLayoutTests parts), S4 Weave screen string (loose visible full colour, UI-only inspect with reason, name label, cap 128), S5 Realm Select block (until next payout), S6b wire RopeSim to ThreadString (tap sway, tassel drag, step-out tug, shiver, zoom), S7 Sanctum->Weave zoom (D-28), S8 moments (promotion crossfade 400 ms, cap growth, arrival, unravel, forgiveness option A using thread_unseen_events + seen action), S10 (Jeff 2026-12-05: NO placeholder slot; only check the rite entry still works; weaving history is owned by V2-WEAVE-006, see docs/weave/stories.md B4), Keeper-intro bead/colours, S11 phone/perf check (Jeff device), S12 copy last (Jeff), S13 docs + QA + Jeff playtest.
Parallel rule: Godot binary, /tmp test dirs, AppRoot.gd, shard map and AGENTS.md edits are exclusive: no two agents touch them at once. Disjoint new files may run in parallel.
Open for Jeff still: rope tile length (320 or 542), phone test timing, step-out detail (rope moves with bead or only bead; M3 shows both), words (last step), art cream halo exports.
- 2026-12-04: S6a DONE (not run): ui/components/thread/RopeSim.gd + tests/RopeSimTests.gd (suite rope_sim, 12 tests). Agent notes: reduced motion = no swing at all, even drag; tug = sustained left offset, stepout_px(bead) helper; reducedMotion key must be added by caller to params (ThreadRopeTuning has none). Pending main chat: register rope_sim in AppRoot.gd + shard8 + AGENTS.md count AFTER S1 agent finishes (it edits the same files); import; compile; run rope_sim; QA.
- 2026-12-04: S1 DONE and S6a DONE, main chat verified: import ok (csv.import restored), check-only 0 errors/warnings printed, rope_sim registered (AppRoot.gd, shard8, AGENTS.md 167 suites), shard map OK 167, rope_sim 12/12, thread_assets 11/11. Assets in assets/ui/thread/ (15 PNG, ThreadPalette, ThreadMaterial, ThreadRopeTuning(.tres), gradient_map shader), tools/build_thread_art.py, tools/ThreadPaletteSheet.gd. Colour check: deuteranopia min dE00 6.76, protanopia 6.87 (19/13 pairs under 10); marks dropped (D-41b). weave_mode: compact when width < 1200 or height < 680 (data in tuning). pin art not painted. Next: QA of S1+S6a (read-only) in parallel with S2+S3 (ui-ux-designer).
- 2026-12-04: QA of S1+S6a (read-only) done. Claims hold (palette 30/30 equals Round 2; D-40 sizes; shader; import; RopeSim faithful; registration). FIX LIST (queued until the S2/S3 agent returns, because it uses ThreadRopeTuning and the Godot binary): F1 add weave_held pitch (max(.9s,.85s+8)) + M3 geometry constants (slot offsets etc.) to ThreadRopeTuning data; F2 RopeSim per-node mass (prototype TM: ready 1, empty 0.5, loose/undone 0.9, tassel 1.4) via optional array in build(); F3 RopeSim set_segment_length (zoom keeps swing, D-28); F4 test shader instance-uniform names (get_shader_uniform_list); F5 stronger tests (golden vector, sign, non-36 seg, bend, settle, link palette virtues to balance.json virtue_wheel, compact limits at 1200/680); F6 move RopeSim feel constants (TUG_STIFFNESS, SWAY_*, SETTLE_*, SLEEP_*, DRAG_*) into ThreadRopeTuning (ANSWERS #83); F8 REF_PITCH comment, particle_position bounds guard, nudge centre round(n/2); F9 note: shader ignores modulate RGB; beads need texture_filter set for mipmaps (tell S2/S3 in review); F10 comment narrative cleanup; F11 AGENTS.md list names rope_sim. NOT fixed, for Jeff: F7 pale fringe on ball_ready_broken (check on render, final backdrop), F12 export_presets.cfg exclude_filter is empty (D-39: docs/ and prototypes/ not excluded from export; needs Jeff yes to edit), REF_PITCH 36 vs 32 px.
- 2026-12-04: Jeff approved: export_presets.cfg exclude_filter="docs/*, prototypes/*" (D-39 check; one preset: macOS). Only tests/PickupUnwiredTests.gd reads res://docs/ and tests run from the project, not from an export. Not verified by an actual export run.
- 2026-12-04: Jeff rule D-44: final art copied to assets/ on implementation; game loads only from assets/ (not docs/ or prototypes/). AGENTS.md UI Rules updated. Check: grep found no res://docs or res://prototypes in core/ui/tools/assets/data (only a test reading a doc). Queued: add a test in thread_assets that no game file (ui/, assets/, core/) references res://docs/ or res://prototypes/. S2/S3 agent was told assets/ui/thread/.
- 2026-12-04: S2+S3 built by ui-ux-designer (not visually checked): ThreadSlotItem bead, ThreadString (sanctum mode, physics-ready apply_positions), SanctumScreen panel removed, Active Effects moved, string hidden in placement and Echo detail; thread_string_ui 14/14, sanctum.layout 35/35 (agent run). Choices to confirm: shell tilt 0 (art already tall), hole = 0.28 of ready ball width, additive S1 edits (cotton ramp, apply_cotton, sanctum_loose_max). Main chat next: import, typed-class cleanup, foundation_ui + inventory_ui (long), then queued fixes, then QA of S2/S3.
- 2026-12-04: main chat: import done, typed ThreadString in SanctumScreen.gd, AppRoot registration normalised, compile clean, thread_string_ui 14/14, sanctum.layout 35/35. Running foundation_ui + inventory_ui (background). Fix agent waits.
- 2026-12-04: main chat ran foundation_ui 21/21 and inventory_ui 51/51 with the S2/S3 string on the Sanctum (csv.import clean). Queued fixes F1-F11 + F13 (D-44 test) dispatched to technical-artist (afac3017...). After it: QA of S2/S3 + fixes (qa-verifier), then S4/S5/S6b.
- 2026-12-04: Jeff correction: NO long or full suites locally; CI runs them. Only relevant filtered suites. foundation_ui/inventory_ui run earlier today are the last. Memory and ~/.claude/lessons.md updated.

### Queued fixes F1-F11 + F13 done (technical-artist), verified by main chat (2026-12-04)
- Main chat re-ran filtered suites only: thread_assets 16/16, rope_sim 22/22, thread_string_ui 15/15, sanctum.layout 35/35. Shard-map check OK (168).
- New tuning keys (node masses, weave_held pitch, M3 layout, rope feel) live in ThreadRopeTuning + thread_rope_tuning.tres. RopeSim: build(node_mass), set_segment_length. Unconfigured RopeSim is neutral; callers must pass rope_params().
- Not fixed, for Jeff: pale fringe on ball_ready_broken (F7), REF_PITCH 36 vs 32 px, export exclude (already added).
- Next: qa-verifier on S2/S3 + fixes (filtered, read-only); then S4 and S5 (Jeff: "Proceed with S4 and S5 when fixes are done").

### QA of S2/S3 + fixes done (2026-12-04)
- qa-verifier: claims 3,4,5,7 hold; findings Q1 (id-reuse test), Q2 (tunables), Q3 (8 px gap), Q6 (weak tests) fixed by technical-artist. Q7 (dead key layout_tassel_width) kept for S4.
- New tuning group "Thread block" (bubble_width_share, rope_art_width, chip_*, tassel_attach, pin_*, string_gap_*); ThreadString.gap_to_panel(). Suites after fix: thread_string_ui 15, sanctum.layout 36, thread_assets 16, rope_sim 22.
- Next: S4 (Weave screen), then S5 (Realm Select result). Serial: Godot binary is exclusive.

### S4 Weave screen built (ui-ux-designer), verified by main chat (2026-12-04)
- WeavingRiteScreen uses ThreadString in weave mode (NameTag label, held press = weave.select_thread, loose = UI-only inspect with [WORKING] reason, Begin disabled, real cap, scrolls in ContentScroll). Old six rows/cards removed. ThreadPanel now after EchoPanel (string on the right).
- Suites: thread_string_ui 22, sanctum.layout 36, thread_assets 16. No new suite/class_name.
- Weave sizes: 96@720, 115@864, 128 cap@1080 (11.9%), compact floor 48.
- For Jeff (look in game): ring style (round gold held, square gold inspected), gutter width, name tag position, one column at 960x540. Open: string scrolls with page not own column; not keyboard-focusable yet; held-line text dropped.
- QA of S4 + S5 together after S5.

### S5 Realm Select Thread result block built (ui-ux-designer), verified by main chat (2026-12-04)
- New shared ui/components/ThreadResultBlock.{gd,tscn} (no class_name) instanced in RealmSelectScreen.tscn. Reads last_threads_result + counts; always shown (neutral "No new Threads" when earned 0); hint only when earned>0 and decision weave_one; display only, no action. Bead size = sanctum share (32@720, 38@864, 40@1080). 5 new tuning keys (result_*).
- Suites: thread_string_ui 28, sanctum.layout 36, thread_assets 16.
- For Jeff: card look (SanctumCard stand-in), block shown even if never earned, beads at 24 px. Unexplained ERROR line in thread_string_ui (apply_positions expected 7 points, got 1) - physics_ready test sends wrong size on purpose (S4 report) - QA to confirm.
- Next: qa-verifier on S4 + S5 together.

### QA of S4+S5 done (2026-12-04)
- qa-verifier: no way to start a rite with a loose Thread; no ids in text; ERROR line "apply_positions expected 7 points, got 1" is intentional (physics_ready test).
- Fixed: F3 (weave_hit_targets stronger: lane, pitches >= 48, hit rects inside node; mutation proofs), F5 (comments). Suites 28/36/16.
- Jeff decisions: (D-45) reset `last_realm_threads_earned` on New Game and Load = YES (core change, dispatched to mechanics-developer). (D-46) Realm block heading shows count AT PAYOUT even if a Thread was later woven (beads show what is still in reserve).
- Kept: F4 (_click calls _gui_input directly; mouse_filter read OK, not run), F6 (layout_tassel_width unread; tassel width not yet used).
- Not verified (Jeff, in game): visuals, one column at 960x540, phone drag starting on the string may not scroll ContentScroll (ThreadString accept_event on press above the knot).

### D-45 done (mechanics-developer), verified by main chat (2026-12-04)
- `_handle_new_game` resets `flow_ctx.last_realm_threads_earned = []` (FlowRuntime.gd). Boot already starts with a fresh FlowContext, so no load change. Test `reserve_snapshot/new_game_clears_payout` (suite now 23) with mutation proof. flow_transaction 9/9, no count/fingerprint change.
- Found, NOT fixed (outside this story, for Jeff): `session_unlocked_vows` is not reset by New Game though its comment says so (Vow screen "Discovered" badge / Resolve "Vow Revealed" may show old vows after New Game). Others (debug_thread_age_seq, vow_entry_check_t, pending_* flags) are likely harmless.
- Remaining step 7: S6b rope motion, S7 zoom, S8 moments, S10 rite-entry check only (no slot; history = V2-WEAVE-006), Keeper intro (D-41d), S11 phone/perf (Jeff), S12 copy (Jeff), S13 docs+QA+playtest.

### Sanctum bead size 8% (Jeff, after in-game look) (2026-12-04)
- D-47: sanctum_share 0.08, floor 24, cap 96 in thread_rope_tuning.tres (was 0.044/24/40). D-48: when the string does not fit, show fewer loose balls + "+N" (held always show).
- Test agent updating thread_assets bead_size tests; worst-case test sanctum.layout/thread_string_full_cap_above_bottom_inset fails on purpose (-195 units at 1280x720) until D-48 is built.
- Scaling note told to Jeff: logical height is constant (720) for windows 720-900 high; whole UI scales; bead changes in logical units only above 900 px window height (scale cap 1.25).

### D-48 built (ui-ux-designer), verified by main chat (2026-12-04)
- ThreadString.set_available_height + _loose_to_show + string_height; SanctumScreen passes space (screen bottom inset - Ase card bottom); tuning key sanctum_bottom_margin 16. Held always show; no shrink, no scroll.
- Full-cap fixture (cap 6, 3 held, 9 loose): 1280x720 shows 0 loose, chip "+9", gap 31; 1536x864 1 loose; 1920x1080 2 loose. Only 15 units of slack beyond the margin at 720.
- Full-cap test fixture check relaxed (rows between 6 and 6+loose_max); gap assertion unchanged; 1920x1080 added.
- Suites: thread_string_ui 31, sanctum.layout 36, thread_assets 16. Shard map OK.
- Risk: string_height repeats layout_positions geometry (guarded by fit_count test).

### S6b rope motion built (ui-ux-designer), verified by main chat (2026-12-04)
- RopeSim drives ThreadString in both modes (offset method: shown point = rest point + sim offset; rest pose exact; hit rects and name tag use the rest pose). Tap sway + still emits nav.weaving_rite; tassel drag (Sanctum only; tassel tap sways, no route); step-out tug in Weave (set_selected); reduced motion reads StopMarkMotion.reduced (static, no setting exists yet) -> 120 ms nudge, no swing; public sway/shiver/is_rope_asleep/rope_points/advance for S7/S8 (no callers). Sleeps -> processing off; reset at sleep (1 px snap).
- release() on: mouse release anywhere, touch cancel, focus exit, window/app focus out, exit tree, hide, every set_snapshot, mouse exit (only if button not held).
- New tuning keys: tap_slop_px 10, tap_sway_scale -1.0, shiver_scale 0.35, reduced_nudge_seconds 0.12, reduced_nudge_share 0.08 (working values).
- New suite thread_motion (23) in shard8 (169 registered). Suites: thread_motion 23, thread_string_ui 31, rope_sim 22, thread_assets 16, sanctum.layout 36.
- Open for Jeff: Weave drag starting on the string does not scroll the page (control swallows it); rebuild jumps a swinging rope to rest; tug reaches ~85% of 28%.

### Tassel drag fixes after Jeff's play test (2026-12-04)
- BUG 1 (board pan ran with tassel drag): SanctumShell._input classified a press on ThreadString as OPEN_BOARD. Fix: `or current is ThreadString` in `_control_or_ancestor_is_interactive` (SanctumShell.gd). Test board_camera.pointer/thread_string_press_starts_nothing (23).
- BUG 2 (tassel drag under a full-screen overlay): ModalHost now joins group `blocking_modal`; ThreadString gates `_gui_input`/`advance` on it and releases a running drag when a modal opens. Tests modal_blocks_press, modal_opening_releases_drag, modal_routing_blocks_press (thread_motion 26).
- NOT fixed: notification overlays (blocking_overlay) are pointer-transparent by design (layout test requires IGNORE; rail buttons are also usable under them). Jeff decision pending.
- Suites: thread_motion 26, thread_string_ui 31, sanctum.layout 36, board_camera.pointer 23.
- Jeff decided: notifications stay pointer-transparent (D-49). Bug 2 closed.

### Beads rotate with the rope (Jeff request after play test) (2026-12-04)
- ThreadString._tilt_beads: bead rotation = rope tangent angle (neighbour to neighbour) minus rest tangent, x tilt_share (1.0), clamped to tilt_max_deg (35); pivot at bead centre (ThreadSlotItem._apply_size); reduced motion = 0; pin and tassel not rotated; hit areas stay on rest layout. 7 new tests (thread_motion 33). Direction is guarded only by the golden value.
- For Jeff: check rotated art quality (edges, glass tint), tilt strength, tassel rotation (about 3 lines if wanted), step-out tilt.
- Note: a test could not change tilt_max_deg via the resource at runtime (cause unknown, probably cached const read); matters only for tests that tune values.

### Tassel tilts with the rope (Jeff request) (2026-12-04)
- ThreadString._tilt_tassel: same rule as the beads, from the last rope segment, weaker. New tuning keys `tassel_tilt_share` 0.5 and `tassel_tilt_max_deg` 15 (Jeff, later: raised 10% to 0.55 and 16.5) (ThreadRopeTuning.gd + thread_rope_tuning.tres). Reduced motion = 0. Sprite `offset` (set in _relayout) puts the pivot at the knot; `_tassel.position` is now the last rope point. `_tassel_point()` and hit rects unchanged.
- 5 new tests in thread_motion (now 38): rest zero, weaker than last bead for the same turn, clamp both ways + zero asleep, reduced zero, pivot at knot. Mutation proof: tassel share replaced by tilt_share -> weaker_than_bead fails; file restored (cmp).
- For Jeff: look at tassel art when it turns (edges, knot staying on the rope), strength 0.5 / 15 deg.

### Bug: rope top covers the Ekwan text on big windows (2026-12-04)
- Cause (measured, not guessed): the pin is centred on the string top (rope point 0 is at y = 0), so it hangs pin_radius above the string top and over the Ase card. Pin radius = 0.2 x bead; bead = 8% of logical height. Card label clearance is 12 units (Ekwan label ends 126, card ends 138). Pin top: 126.4 at logical height 720 (touches), 124.2 at 864, 119.6 at 1152. Not a timing bug: the card rect and the string rect agree at every size (probe, 10 window sizes, with and without safe insets).
- New test sanctum.layout/thread_string_clears_ase_card_children (suite now 37) FAILS ON PURPOSE at 1920x1080 and 2560x1440 until the fix is chosen by Jeff (pin position or gap).

### D-50 applied: pin clears the Ase card (2026-12-04)
- ThreadString.pin_clearance() = pin radius + max(pin_gap_min 4, 0.1 x bead). SanctumScreen._place_thread_string pins the string at card bottom + pin_clearance and passes the smaller space to set_available_height. New tuning keys pin_gap_share 0.1, pin_gap_min 4. Weave unchanged (Realm Select has no string).
- Shift: 1280x720 and 1536x864 (logical 720, bead 58): 12 + 6 = 18. 1920x1080 (logical 864, bead 69): 14 + 7 = 21. 2560x1440 (logical 1152, bead 92): 18 + 9 = 27.
- D-50 side effect: sanctum.layout/thread_string_full_cap_above_bottom_inset FAILS at 1280x720 (full cap 6, 3 held, 9 loose: string ends 13.0 above the bottom inset, needs 16; before D-50 it passed). Not fixed: sanctum_bottom_margin and sizes are Jeff's. Test thread_string_clears_ase_card_children passes. overview_header_drives_body_geometry now expects card bottom + pin_clearance().
- D-50 option C: layout_knot_gap 0.10 -> 0.05 of bead (5.8 -> 2.9 units at bead 58). Full-cap string ends 15.9 above the inset at 1280x720 (was 13.0). thread_assets expected value and the two thread_motion goldens re-recorded (first bead x 27.437525 -> 27.433561, tilt -0.0300792 -> -0.0300114): the rope is 2.9 units shorter, nothing else changed.

### D-50 gap set to 0 (Jeff: "It needs to attach to the card") (2026-12-04)
- `pin_gap_share` 0.1 -> 0 and `pin_gap_min` 4 -> 0 in thread_rope_tuning.tres. `pin_clearance()` is now the pin radius only, so the pin top is flush with the Ase card bottom. The shifts listed above (12+6, 14+7, 18+9) are now 12, 14, 18. No other value changed.

### D-50 pin overlaps the card (Jeff, after in-game look: "not attached") (2026-12-04)
- `pin_radius` 0.2 -> 0.185 (-7.5%). New key `pin_overlap_share` 0.10 (share of pin diameter sunk into the card) replaces `pin_gap_share` and `pin_gap_min` (removed). `pin_clearance()` = radius x 0.8. Pin top is above the card bottom by 10% of its diameter and stays below the Ekwan label bottom.
- sanctum.layout test: pin sink about 10% of diameter and pin top not above the Ekwan label bottom, at every profile case.

### D-50 pin smaller, deeper, centred (Jeff, after in-game look) (2026-12-04)
- `pin_radius` 0.185 -> 0.13, `pin_overlap_share` 0.10 -> 0.30. Pin diameter at 1280x720 16 units (rope 9.7); at 1920x1080 17 (rope 11.6); at 2560x1440 24 (rope 15.4).
- Off-centre cause (measured: pin 0.1 to 0.9 px off the rope, +0.93 px at 1920x1080): a Panel's drawn position is rounded to whole units, the rope line is not. Fix `ThreadString._fit_pin` (diameter parity). After: 0.09, 0.07, 0.29, -0.21 px at the four sizes. Same code path for Sanctum and Weave. Realm Select has no pin and no rope: `ui/components/ThreadResultBlock.gd` uses only ThreadSlotItem (corrected 2026-12-04; an earlier line said Realm Select shares the pin).
- New test thread_string_ui/pin_centred_on_rope (suite now 32): pin centre = rope point 0, square, left edge on a whole unit, in Sanctum (3 heights) and Weave (3 windows). sanctum.layout pin check reads `pin_overlap_share` from the tuning (tolerance 1.5 units for the rounded diameter).
- Any Control drawn with a StyleBox on the rope (name tag etc.) has the same rounding; not checked.

### D-50 pin centred on the card bottom edge (Jeff: "overlap the pin halfway the edge of card") (2026-12-04)
- `pin_overlap_share` 0.30 -> 0.50. `pin_clearance()` is now 0, so the string top (rope point 0, pin centre) is on the card bottom edge line: pin centre minus card bottom = 0.0 at all four sizes.
- Pin top minus Ekwan label bottom (126): 1280x720 +4.0, 1536x864 +4.0, 1920x1080 +3.5, 2560x1440 0.0 (touches the label box; glyphs clear). Jeff to decide: keep, or share 0.45 (margin 1.2) / 0.40 (2.4) at the wide profile.
- sanctum.layout pin test: overlap = tuned share x diameter, tolerance 1 unit, pin top not above the label bottom.

### QA fixes after D-48 and D-50 review (ui-ux-designer, 2026-12-04)
- Fix 1: the "+N" chip overlapped the last held or empty bead by about 3 units (no loose ball shown, normal at 1280x720 with a full reserve). `_chip_dy` now uses `_last_row_half()`: `layout_half_bubble` for a held or empty last row, `layout_loose_half` for a loose last row, as `layout_positions()` does. The chip Label grew to 34 while `_chip_height()` said 32; `_chip_height()` is now at least one text line plus the box, so both read 34 at bead 58.
- Probe (bead 58, cap 6, 3 held, 9 loose, space 300): chip top minus last row rect bottom -2.97 before, +3.41 after. Chip bottom to `_knot_y` 7.28 before (chip 34 tall, 2.97 too high), 2.90 after (= layout_knot_gap x bead). Node height +2 in the chip case. Real window 1280x720 screenshot checked by eye: chip clear of the last bead and of the tassel.
- Fix 2: new test thread_string_ui/fit_height_branches (suite 33): `string_height` against the real node height with no chip, with chip and last row held, empty or loose; chip clear of the last row and the knot. Mutation proof: `layout_knot_gap` removed from the no-chip branch -> the new test fails (fit_count did not); file restored (cmp).
- Fix 3: new test thread_motion/tilt_direction (suite 39): rope sheared right -> every bead and the tassel have the down axis pointing right (rotation negative); mirror checked. No golden. Mutation proof: bead sign flipped -> the new test fails; file restored (cmp).
- Drag ends on a snapshot refresh: by design.
- Fix 9 not changed: `tag_stepout_room` 0.28 and `stepout` 28 are separate keys (one is read by ThreadString for the tag layout, one by RopeSim as percent). Deriving one from the other touches `ThreadRopeTuning.gd` and the .tres. Owner decision pending.

### Known, accepted (2026-12-04)
- Unused until S7 and S8: `ThreadString.shiver`, `sway` callers other than the tap, `rope_points` (kept for those steps).
- `layout_tassel_width` is not read by any code.
- QA finding 8: accepted, no change.

### S7 step 1: Sanctum to Weave zoom, two methods built for Jeff to compare (ui-ux-designer, 2026-12-04)
- D-51 recorded in decisions.md (route at the end of the delay; tap always routes, `tap_enabled()` no longer reads `disabled`; Back eases the scroll during the zoom; defaults; timings; two methods).
- New `ui/components/thread/ThreadZoom.gd` (node in SanctumShell.tscn, with `ZoomLayer` layer 25 and `ZoomShield`). Tuning group "Sanctum to Weave zoom": `zoom_delay_seconds` 0.4, `zoom_seconds` 0.6, `zoom_swap_timeout_seconds` 1.0, `zoom_method` "crossfade" (removed by D-53); `ThreadRopeTuning.zoom_ease`, `ZOOM_METHODS` (removed by D-53).
- Methods (both removed by D-53; only `single_rope` remains, as the one zoom): `crossfade` (both overlays fade; both real strings scale and move, pins meet, equal shown bead; pose copied) and `single_rope` (one rope zooms; the Weave string is transparent until the end). `morph` is step 2: `ThreadZoom.method_error` says "not built" (removed by D-53). Debug command `zoom method ...` (removed by D-53).
- New: `RopeSim.export_pose/import_pose` (shares of rope length, tassel to tassel, carries the settle clock), `ThreadString.take_pose/adopt_pose/pin_local/pin_global/bead_global_positions/interactive`; `SanctumScreen.thread_zoom_requested`, `WeavingRiteScreen.thread_zoom_requested/thread_string()/content_scroll()`; shell holds snapshots during a zoom, drops actions while busy, blocks board pan while busy.
- TRAP found: the GDScript analyzer folds `CONST.property` reads of a preloaded resource at compile time. A tuning value changed at run time (debug command, tests) is read through a `var` (`ThreadZoom._tuning`), never through the `const`. This is probably the cause of the old "tilt_max_deg cannot be changed in a test" note.
- TRAP found: an exported Node reference in a .tscn needs `node_paths=PackedStringArray(...)` in the node header, else it stays null.
- Bead art has z_index 1 to 6, so a string draws above all z 0 content of the other overlay. `single_rope` raises the Sanctum string to z 100.
- Suites: thread_zoom 21 (new, shard8), rope_sim 25, thread_motion 41, thread_assets 18, thread_string_ui 33, sanctum.layout 37, board_camera.pointer 23. 170 registered suites. Mutation proof: 11 mutations, all caught, files restored (cmp).
- Open for Jeff: choose the method by playing both; see the report for the measured end-frame mismatch of `single_rope`.

### Bug: "no beads in the Weave screen" diagnosed, not fixed (ui-ux-designer, 2026-12-04)
- Cause: `WeaveController.handle_enter_rite` clears the chosen Echo, so every entry opens in phase `echo_missing`. `WeavingRiteScreen._apply_phase_visibility` hides `ThreadPanel` (and the string) in that phase (echo-first flow from WEAVE-002R, aeaa9568). The beads show only after "Choose" on an Echo. The zoom is not the cause.
- Seen in a real window with a copy of Jeff's save (11 Threads: held 4, loose 7, cap 4), 1280x720 and 1920x1080, rail button and string tap, both methods.
- Side effect: the zoom IN targets a hidden string (stale position), so both methods zoom the rope to a wrong place and then it vanishes.
- Needs Jeff's choice (string shown in `echo_missing`, or entry keeps or picks an Echo). No code changed.

### D-52 backend: Echo and Thread picked in any order (mechanics-developer, 2026-12-04)
- Core done (see D-52 in `decisions.md`, "Weaving Rite, order-free picks (D-52)" in `snapshot-contract.md`). `data.phase` is now `select`, `invitation` or `aftermath`. `echo_missing` and `thread_select` no longer exist.
- `echo_candidates` is filled in every phase except `aftermath`. `weave.pick_echo` keeps a held Thread and refuses an unknown Echo (`echo_not_found`). `weave.enter_rite` is ignored while the rite is open. `weave.begin_rite` clears the Echo id when the Echo left the roster.
- UI step must change: `WeavingRiteScreen.gd` (every `echo_missing` and `thread_select` read), plus the UI fixtures `tests/ThreadZoomTests.gd:70`, `tests/ThreadStringUITests.gd:518`, `tests/SanctumLayoutTests.gd:861`.
- The "no beads in the Weave screen" bug entry above stays open: the UI step closes it.
- Not fixed, same shape as the old `enter_rite` bug: `FlowRuntime.gd` `flow.go_state` to `WEAVING_RITE` (~line 239) clears the context while the rite may already be open.

### D-53: right-edge rope lane and single-rope zoom (ui-ux-designer, 2026-12-05)
- Built per D-53. Files: `ThreadString.gd` (`pin_to` uses `right_overhang` and `_edge_shift`, `edge_lane_width`, `show_all_loose`, `set_reveal`, no compact), `ThreadZoom.gd` (one path), `WeavingRiteScreen.tscn/.gd` (`ThreadLane` scroll outside the card; `thread_scroll()` replaces `content_scroll()`), `SanctumScreen.gd` (right stack shift and `right_overhang` in `_place_thread_string`), `ThreadRopeTuning.gd` + `.tres`, `AppRoot.gd` (debug command removed), `scripts/screenshot.gd` (fixture `weave_sanctum_threads`).
- Tests changed: ThreadZoomTests (method loops removed; new `zoom_rope_x_unchanged_during_zoom`, `zoom_single_rope_no_node_pop`), ThreadAssetTests (weave sizes 86/115/138/160, no modes, new pitch rules, no zoom_method), ThreadStringUITests (weave sizes; one column; 6 new lane tests), SanctumLayoutTests (one column, lane outside the card, rope inside the viewport, lane scroll replaces the card scroll).
- Trap: a ScrollContainer in a no-frame test keeps its old content size until minimum sizes are read and one sort runs (`_force_layout` in ThreadStringUITests).
- Needs a play check by Jeff.

### D-52 UI: order-free Weave screen (ui-ux-designer, 2026-12-04)
- `WeavingRiteScreen`: in `select` and `invitation` the Echo list (left) and the Thread string (right) show together in two columns at every size. Echo column expands; the Thread column (`ThreadPanel`, size flag shrink-end) hugs the string. `ThreadPanelTitle` is removed. The picker (`EchoPickerSection`) sits above the invitation card.
- Chosen Echo: row label starts with `◆`, button reads `[WORKING] Chosen` (shape plus word, not colour). An Echo press sends `weave.pick_echo` in both phases and clears the loose inspect. Begin follows `cta.begin_rite.disabled` (plus the old inspect override).
- Back zooms only in `select` with the string visible and `nav.back` enabled.
- Height: the 4th held bead only fits at 1280x720 after three trims (all in `WeavingRiteScreen.tscn`): `RootMargin` top 64 to 48 (header at y 64, as in M3), header padding 12 to 8, `MainVBox` separation 12 to 8. The string host now has `pin_radius()` of room above the pin (new `ThreadString.pin_radius()`), or the scroll clips the pin. Spare at 1280x720: 5 units.
- Logical size at a window: 1280x720 and 1536x864 windows give logical 1280x720 (scale clamp 1.25); a 1920x1080 window gives logical 1536x864.
- Screenshots: `scripts/screenshot.gd` fixtures `weave_select_empty`, `weave_select_echo`, `weave_select_thread`, `weave_invitation`.
- New tests: `thread_string_ui/weave_*` (5), `sanctum.layout/weave_select_two_columns_at_all_sizes`, `weave_fourth_held_bead_visible_without_scroll`, `thread_zoom/target_string_visible_on_first_step`, `back_zooms_only_in_select`. `thread_zoom/handoff_keeps_selection` now expects Begin disabled for a Thread-only pick.
- Closes the "no beads in the Weave screen" bug entry above. Needs a play check by Jeff.

### D-54: no card ghosting, Ase card slides (ui-ux-designer, 2026-12-05)
- Built per D-54. `ThreadZoom` fades the Sanctum cards (`SanctumScreen.zoom_fade_cards()`: header, left stack, right stack) over `zoom_sanctum_fade_share` 0.33, fades the Weave overlay over `zoom_weave_fade_share` 0.33 (last third), and slides the Ase card (`zoom_slide_card()`) up by its bottom edge y over the whole zoom. New `ThreadRopeTuning.zoom_sanctum_alpha(w)` and `zoom_weave_alpha(w)`. `_restore_cards()` runs in `_end()`, which every exit path reaches.
- New tests (thread_zoom 29): `zoom_no_card_ghosting_in/back`, `zoom_ase_card_slides_in_and_back`, `zoom_ase_card_restored_on_finish_now`, `zoom_reduced_motion_no_slide`, `zoom_reveal_fades_extras` (QA F1), `zoom_fade_shares_do_not_overlap`. New `sanctum.layout/weave_lane_last_bead_clears_rail_at_max_scroll` (QA F2).
- Existing, not changed: the "+N" chip and tassel switch in one frame at the start of IN and the end of Back (D-53 5). The Storehouse rail button shows gold in harness frames. No rail button has focus. The gold buttons are the enabled ones. The rail switches to the Weave snapshot state when the route snapshot arrives, before the zoom plays, so the Weave rail (Storehouse enabled) is already shown during the zoom. No code change.

### S8 stage A: Thread moments engine, no screen wiring (ui-ux-designer, 2026-12-05)
- Built per D-55. New: `ui/components/thread/ThreadMomentMemory.gd` (what the string last showed; the shell calls `observe(snapshot)` for each displayed Sanctum snapshot), `ThreadMomentPlan.gd` (`plan(memory, snapshot)`, `is_empty`, `pending_notice(snapshot)`, `signature(snapshot)`), `ThreadString` (`play_moments`, `finish_moments`, `is_moment_busy`, `can_play_moments`, `take_deferred_snapshot`, `set_notice`, signals `moments_finished` and `notice_dismissed(kind)`, node `GhostItem`), `ThreadSlotItem` (`BallFrom`, `begin_crossfade`, `set_crossfade`, `end_crossfade`, `set_appear`), 18 tuning keys in group "Moments", `tests/ThreadMomentTests.gd` (suite `thread_moments`, 33 tests), `scripts/thread_moment_probe.gd` and `.tscn`.
- Shell order for a displayed snapshot: `plan = ThreadMomentPlan.plan(memory, snap)`, then `string.set_snapshot(snap)`, then `string.play_moments(plan)` (the string rebuilds to the final state; the plan puts it back and eases it forward), then `memory.observe(snap)`. For a snapshot that carries unseen events and no new plan, call `string.set_notice(key, text)` from `ThreadMomentPlan.pending_notice(snap)`. On `notice_dismissed` send the seen action, then a zoom if one was asked. After `moments_finished`, call `take_deferred_snapshot()` and run the same order for it.
- Guards for stage B: `finish_moments()` before a zoom, a layout change or a hide (resize, hide and exit tree already call it); `can_play_moments()` is false while `interactive` is false or the zoom shows all loose balls; a plan is refused while a moment runs.
- TRAP: `ThreadString._tuning` and `ThreadMomentPlan.tuning` are variables on purpose; a test that changes a key must set them (a `const` preload read is folded by the analyzer).
- Known limits: one `GhostItem`, so only the first animated unravel of a plan draws a ghost; later ones are a rope gesture and their rows close in the reserve glide. A ball that arrives into a held slot appears with its bubble (the empty bubble of the old layout has no node). A Thread behind the +N chip gets the rope gesture only.
- The tag test cannot see a SceneTree timer (the tests step the string by hand); the mutation proof used a time counter in `advance`.

### S8 stage B1: moments wired into the real Sanctum (ui-ux-designer, 2026-12-05)
- Built per D-55 (9). `SanctumShell`: `_moments` (memory), `_moment_plan` (waiting plan), `_moment_snap`; `_plan_moments`, `_settle_moments` (play, then observe), `_run_moments` (waiting plan or tag; guards in `_moments_allowed`), `_drain_deferred_snapshot` (on `moments_finished` and at the zoom end), `reset_moments()`, `sanctum_string()`. A new Sanctum screen starts its moments in a deferred call (layout is not final at instance time). Zoom: `finish_moments()` runs before the request; a modal request and `set_layout` also finish moments. `on_modal_dismissed` and `_on_zoom_finished` retry the waiting plan.
- `SanctumScreen.set_layout` sends `set_window` only when the logical size changes (before, every snapshot ended a running moment: found by test `wire_bank_same_data_no_restart`).
- `AppRoot`: suite `thread_moments` registered, `_hide_bespoke_screens` calls `reset_moments()` (menu = New Game and Load path; before this the invariant alone would have played a "woven removal" when a new campaign had fewer Threads).
- Tests: `thread_moments` 47 (14 new `wire_*`). Mutation proof: observe before plan, no zoom guard, no finish before zoom, screen refit on every layout, no seen action, no modal guard: each fails a named wire_* test (cmp restored).
- Frame sheets (real shell, window 1280x720 and 1920x1080 = logical 1536x864): scratchpad `moments_real/`. Tag sits under the Active Effects panel: flush (0 to 1 px) at 1280x720, 56 units clear at 1536x864. Open for Jeff.
- TEMPORARY, remove at S13: console `thread moment <promotion|cap|arrival|unravel|forgiveness>` (`AppRoot.thread_moment_fixture`, `_run_thread_moment_command`, `_moment_snapshot`, `_moment_event`, `_MOMENT_USAGE`, test `thread_moments/wire_console_fixtures`), console `reduced on|off` (`_run_reduced_command`), `SanctumShell.show_real_thread_snapshot` and `SanctumShell.play_debug_moment` (with `_debug_moment` and its guard in `_on_thread_notice_dismissed`), help text entries in `AppRoot` line "Try:". Also TEMPORARY (S8 QA fix, L4): `AppRoot._run_realm_arrival_command`, `ThreadResultBlock.play_arrival_all()` (debug only), the `moment` branch in `AppRoot._run_thread_command`, and the `head == "reduced"` branch in `AppRoot._on_debug_command`. Each carries a TEMPORARY comment.

### S8 stage B2: tag gap and Realm Select arrival (ui-ux-designer, 2026-12-05)
- Part 1: `ThreadString.tag_avoid` (cards the tag clears), `_clear_of_cards`, `refresh_notice()`; `SanctumScreen` sets the Ase card plus every child of `RightStack` and calls `refresh_notice` on their rect or visibility change and at the end of `_place_thread_string`. Tuning keys `moment_tag_min_gap` (8), `_share` (0.011), `_cap` (16), `ThreadRopeTuning.tag_min_gap(h)`.
- Part 2: `ThreadResultBlock.play_arrival(keys)`, `play_arrival_all()`, `advance`, `finish_arrival`, `is_arrival_busy`; `RealmSelectScreen.result_block()`; `SanctumShell.realm_result_block()`, `_announce_result_arrivals`, `_run_result_arrival` (deferred for a new screen; retried when a modal closes); `ThreadMomentMemory.announced` and `announce()`; `ThreadMomentPlan.result_arrivals`. String and block share `arrival_progress` and `arrival_total`.
- Correction to the brief: the high-water mark is not raised at Realm Select (it would read as a new campaign in the Sanctum). See D-55 (10).
- Tests: `thread_moments` 60 (13 new). Mutation proofs (cmp restored): gap keys 0, no push, no announce, stagger cap ignored, reduced path plays, plan ignores announced: each fails named tests. Probe `scripts/thread_moment_probe.tscn`: PROBE PASS.
- Frames: scratchpad `moments_b2/`. Console `thread moment arrival` is TEMPORARY (S13).
- Cannot judge from stills: smoothness, and whether one full-state frame shows before the arrival starts in play.

### S8 QA fixes (ui-ux-designer, 2026-12-05)
- M1: `reset_moments()` clears the tag; `_run_moments` clears a tag when the snapshot has no unseen events. L2 (Jeff): Continue of the same campaign is not a restart. `AppRoot._hide_bespoke_screens` no longer resets. `AppRoot._render_snapshot` calls `SanctumShell.note_campaign(campaign_id_of(save))` before each Sanctum-family snapshot; id = `campaign.seed_root` + `meta.created_at_unix` (no core change; read through `runtime.get_save_data()` as the other AppRoot debug code does). Only an id change resets. See D-55 (11).
- M2: `SanctumShell.play_debug_moment(fixture)` (TEMPORARY): connect before play, restore real rows and real tag, no dispatch (a tap on the made-up tag is ignored), no leftover connection. M3/L1: the new-screen settle is `call_deferred("_settle_deferred", snap, plan, _settle_serial)`; it runs only when no settle ran since it was queued.
- L3: docs and `ThreadMomentMemory` header now say: unseen events play even on the first observation and on a missing key; the invariant misses a new campaign with the same or fewer Threads; the id check covers it. L4: removal list above extended and every item marked TEMPORARY in code.
- Tests: `thread_moments` 71 (11 new). Mutations (cmp restored): see the QA fix report. Untested: the AppRoot call itself (the runner cannot boot AppRoot); a source-text test checks that the Sanctum branch calls `note_campaign(campaign_id_of(...))` before it shows the snapshot, and `campaign_id_of` is tested against a real `FlowRuntime` (New Game changes it, Continue does not).
