# ANSWERS.md — Project Q&A Log

> Source of truth for design decisions and clarifications. Agents: check here FIRST before
> asking the user. Keep entries brief — question ≤ 1 sentence, answer ≤ 5 sentences.

## Overview

| # | Slug | Topic | Date |
|---|------|-------|------|
| 1 | prog011-story-scope | V2-PROG-011 is backend-only: save fields + stage machine + snapshot data, no UI | 2026-06-26 |
| 2 | prog011-confidence-field | Confidence = stored int score (rises/falls) + derived inputs; not displayed directly | 2026-06-26 |
| 3 | prog011-service-boundary | Recognition state lives in CallingService — no new service | 2026-06-26 |
| 4 | prog011-ui-expression | Recognition is ephemeral — expressed via barks and keeper nudges, no visible meter | 2026-06-26 |
| 5 | prog011-bark-home | Recognition bark wiring goes into a non-done SANCTUM story (SANCTUM-004 or SANCTUM-005) | 2026-06-26 |
| 6 | prog011-nudge-home | Keeper nudge for recognition goes into V2-CONTINUITY-002 | 2026-06-26 |
| 7 | pursue-camera | PURSUE combat board needs Camera2D with auto-follow + player pan/zoom override | 2026-06-28 |
| 8 | pursue-board-size | PURSUE board is 2× one dimension (randomized wide or tall per seed), organic terrain | 2026-06-28 |
| 9 | pursue-enemy-spawn | PURSUE spawns quarry only — no regular enemy group | 2026-06-28 |
| 10 | pursue-quarry-visual | Quarry gets an icon or shape overlay to distinguish it from regular enemy tokens | 2026-06-28 |
| 11 | pursue-escape-condition | Defeat = quarry reaches board edge OR window_turns expires — both tracks active | 2026-06-28 |
| 12 | guide-spirit-joins-fully-active | Escort spirit that joins battle is a fully active ally, not passive | 2026-07-04 |
| 13 | spirit-escort-destination-random-edge | Escort destination is a seeded random walkable edge cell, distance-guarded | 2026-07-04 |
| 14 | spirit-escort-gated-movement | Escort spirit only advances toward destination while echo is nearby | 2026-07-04 |
| 15 | spirit-barks-key-moments | Spirit barks fire at 4 key moments via new spirit_barks.json data | 2026-07-04 |
| 16 | guide-spirit-pursue-gen-pools | GUIDE_SPIRIT and PURSUE both join stage-generation objective pools | 2026-07-04 |
| 17 | guide-spirit-skittish-protect | Spirit flees when threatened and unescorted, unlike static PROTECT totem | 2026-07-04 |
| 18 | guide-spirit-long-board | GUIDE_SPIRIT reuses PURSUE's board-override mechanism with a longer multiplier | 2026-07-04 |
| 19 | p5-travel-beat-all-layers | Phase 5 ships all four explore-travel-beat layers: progress bar, proximity flash, echo barks, Anansi snippets | 2026-07-06 |
| 20 | p5-hud-component-upgrades | Phase 5 upgrades directive text and combat objective text to authored DirectiveBadge + ObjectiveBanner components | 2026-07-06 |
| 21 | p5-choice-ui-engagement-popup | Obstacle/structure choice branches are picked on the arrival/engagement popup, not a dedicated overlay | 2026-07-06 |
| 22 | p5-polish-and-phase-order | Ghost footprint, combat-entry beat, and accessibility pass all ship in P5; Phase 4 comes after and closes the story | 2026-07-06 |
| 23 | p4-contact-outcome-states | Contact outcomes are role-agnostic good/partial/failed; failed vs abandoned Charge distinction; seam sites in FlowRuntime | 2026-07-11 |
| 24 | p4-ally-build-mirror-spirit | Temp ally is built like the joined spirit: ally_def_id template, completion-scaled level, damage dampener | 2026-07-11 |
| 25 | p4-ally-death-exclude-knock | Ally excluded from all_echoes_dead (party wipe = defeat); its death applies a small party morale/fear knock | 2026-07-11 |
| 26 | p4-charge-pressure-moderate | Failed non-objective Charge sets hostile_charge_sit_id → ENDURE +1 wave_size / PROTECT +1 duration_turns, consumed once | 2026-07-11 |
| 27 | p4-ally-echobar-plain-card | Temp ally shows in EchoBar as a plain party card (auto via faction=="echo"); no distinct slot in P4 | 2026-07-11 |
| 28 | p4-recruit-mechanic | Surviving temp ally can be recruited as a roster Echo via an earned chance (base 0, cap 75), additive conversation+combat+fit formula | 2026-07-11 |
| 29 | p4-recruit-agency-offer | Successful roll earns an OFFER; Keeper accepts/declines on Resolve (Guidance over Control), not auto-join | 2026-07-11 |
| 30 | p4-recruit-companion-identity | Recruited ally = full Echo, fresh Standing 1, but keeps a durable "companion" origin + bond-integration debuff (harder/antagonistic) | 2026-07-11 |
| 31 | p4-recruit-gate-survival-victory | Recruitment gated on ally alive AND encounter won (not survival alone) | 2026-07-11 |
| 32 | p4-contribution-ledger-tier-split | Tier 1 (offensive: damage/kills, both factions) generalizes echo_action_logs in P4; Tier 2 (support attribution, ~9 sites) is its own parallel story | 2026-07-12 |
| 33 | p4-ships-complete-ui | P5 already shipped, so P4 authors its own complete UI; ally visual line = Mist Blue + ⊕ Odo Nnyew glyph (ally badge, board ring, Companion tag, recruit-offer panel, seam cues) | 2026-07-12 |
| 34 | p4-companion-invite-sanctum-event | Recruit offer moved OFF Resolve → durable sanctum.companion_invite event on Sanctum entry; no-stack (one max); persists until decided | 2026-07-15 |
| 35 | p4-guide-spirit-routing-fix | guide_spirit added to SituationResolutionService._ASYNC_OBJ_TYPES (pre-existing Phase 3c soft-lock); folded into the P4 PR | 2026-07-15 |
| 36 | prog012-per-echo-scope-only | PROG-012 owns the per-Echo autonomy seam; the party-coherence forecast belongs to V2-VOICE-002 | 2026-07-29 |
| 37 | prog012-four-maturity-outputs | Hidden maturity layer emits FOUR outputs: Judgment, Presence, Composure, Legibility | 2026-07-29 |
| 38 | prog012-must-ship-live | PROG-012 must ship with a live divergence-detection effect, not a dormant seam | 2026-07-29 |
| 39 | autonomy-is-derived-not-stored | Autonomy is derived per activation from Standing/maturity/traits/bonds/vows/emotion; nothing new persists | 2026-07-29 |
| 40 | prog012-vs-combat003-boundary | PROG-012 ships inputs + thresholds; V2-COMBAT-003 resolves the five responses | 2026-07-29 |
| 41 | autonomy-seam-partially-exists | directive_band_mul is already a live autonomy axis; what is missing is the consequence/legibility layer | 2026-07-29 |
| 42 | party-ladder-not-response-ladder | The hidden 4-band party ladder and the 5 event-local responses are different axes, not a mapping | 2026-07-29 |
| 43 | prog012-absorbs-parked-notes | The two calling-virtue corrections and the Storyweight truncation bug all ship inside PROG-012 | 2026-07-29 |
| 44 | storyweight-speak-truncated | Conversation Storyweight was `int(0.2)` → `0`, silently never awarded | 2026-07-29 |
| 45 | prog012-refusal-unreachable-measured | 0 refusals in 439 measured rounds across all bands — the Phase 7 band+offset fix is correct but its effect is unobservable until the fear economy is rebalanced | 2026-08-09 |
| 46 | prog012-divergence-single-directive-measured | Divergence fires almost only under directive.scout_carefully; seek_signs shows contest on 4 of 535 turns — a directive-content property, not a detector defect | 2026-08-09 |
| 47 | fear-recovery-was-unconditional | Every dominant fear recovery term paid out for winning, and shipped fights are always winnable, so fear pinned at 0 | 2026-08-11 |
| 48 | move-then-attack-was-impossible | An actor that closed to melee range could not attack; 80% of enemy activations produced no action at all | 2026-08-11 |
| 49 | fear-40-target-retired | The COMBAT-001 "stay below fear 40" target is retired; the band boundaries stay, and the economy rises to use them | 2026-08-11 |
| 50 | probe-must-mirror-the-summon-path | A probe that calls EchoFactory.generate() without init_vectors builds a party that cannot exist in play | 2026-08-11 |
| 51 | combat-003.5-scope-is-everything | All five item groups (movement style, board variety+size, stalemate signal, doc/debug fixes, scattered defects) ship under one story, built in sequential phases, one PR at the end | 2026-09-13 |
| 52 | combat-003.5-board-variety-in-scope | Board variety is in scope for V2-COMBAT-003.5 even though it's absent from the live Notion page — it moved late from V2-COMBAT-003 and the page was never updated | 2026-09-13 |
| 53 | combat-003.5-board-cosmetic-hazard-deferred | Cosmetic terrain variance (island shape) and hazard/obstacle variance are explicitly out of scope for 003.5, deferred to V2-COMBAT-004; the encounter-identity change must not block that later work | 2026-09-13 |
| 54 | combat-003.5-board-size-measure-then-choose | Board size (the 12x12-22x22 growth formula) stays in scope; measure the three recorded options on production-generated boards and bring the numbers to Jeff before choosing | 2026-09-13 |
| 55 | combat-emotion-command-deleted | The dead combat_emotion debug command is deleted, not repaired; `emotion` is unaffected | 2026-09-13 |
| 56 | balance-json-tiebreak-comments-deleted | Both stale, mutually-contradicting vector tie-break comments in balance.json (near lines 1476, 1768) are deleted rather than reconciled, since neither is read by any code | 2026-09-13 |
| 57 | ui-agents-md-reworded-to-screens | ui/AGENTS.md's dispatch ban is reworded to name screens specifically; AppRoot.gd remains the sanctioned dispatcher for debug/system commands | 2026-09-13 |
| 58 | stationary-rounds-counter-removed | The dead `_stationary_rounds` counter is removed; the soft-taunt eligibility feature it was meant to gate is not built in this story | 2026-09-13 |
| 59 | raw-floats-removed-from-snapshot | `_judgment`/`_composure`/`_legibility`/`_presence` are removed from EncounterSnapshotBuilder's player-facing whitelist, closing the live §6.6 no-raw-values violation | 2026-09-13 |
| 60 | dominant-key-unified | The three copies of `_dominant_key` (GridService, CombatState, ShrineService) are unified into one shared helper rather than left duplicated with a drift-detection test | 2026-09-13 |
| 61 | shrine-hp-ratio-deleted | The dead `shrine_hp_ratio` field (computed, never read) is deleted rather than kept for a hypothetical future consumer | 2026-09-13 |
| 62 | armor-mitigation-curve-and-guard | Armor mitigation moves to a percentage curve (def / (def + K)); Guard doubles def before the curve, with a flat-bonus fallback | 2026-09-22 |
| 63 | pace-rule-readable-by-player | No per-mode number the player must learn; a formula over each mode's own existing values is allowed if the player can state the rule in one sentence | 2026-09-25 |
| 64 | autobattler-reward-legibility | Rewards and grades follow autobattler conventions: the goal is visible before/during the fight and the result states its cause | 2026-09-25 |
| 65 | screenshot-script-in-repo | The headless screenshot script lives in `scripts/` and is committed, for every later UI story | 2026-09-25 |
| 66 | emotion-display-ten-statuses | The player sees the ten `emotional_status` values; morale tiers are simulation data. Docs follow the code | 2026-10-02 |
| 67 | responsive-values-central-controller | `ui/` scripts may set responsive layout values; the values come from `ResponsiveLayoutController` | 2026-10-02 |
| 68 | design-system-canonical-file | `docs/Living_Grove_Design_System.md` is the canonical design-system file; it is still in progress | 2026-10-02 |
| 69 | backlog-superseded-rows-stay | Superseded backlog rows stay; the CSV gets no Done status; filter `Status != Superseded` for current stories | 2026-10-02 |
| 70 | touch-target-48-logical-units | The minimum touch target is 48×48 logical units | 2026-10-02 |
| 71 | approot-dispatch-host | `AppRoot.gd` is the only `ui/` file that calls `dispatch()`; screens emit `action_requested` | 2026-10-02 |
| 72 | skills-home-in-repo | Agent knowledge lives in `docs/skills/`; global skills are thin triggers; routing text uses the Akan calling names | 2026-10-02 |
| 73 | renderer-gl-compatibility | The renderer is GL Compatibility, for wide mobile and desktop reach; `project.godot` now says so | 2026-10-01 |
| 74 | camera-unify-on-real-camera2d | Combat and Stage Exploration move from a faked node-transform camera to a real `Camera2D`, matching Sanctum, via one shared controller | 2026-09-29 |
| 75 | camera-universal-selection-lock | Tapping any selectable thing (echo, spirit, enemy, shrine/objective, or a card) locks the camera onto it, in Combat, Stage, and Sanctum alike | 2026-09-29 |
| 76 | camera-default-is-free | With nothing selected, or after tapping empty board space, the camera is `FREE` (manual pan/zoom only) — not an auto-follow default | 2026-09-29 |
| 77 | camera-card-select-scope | Echo-card tap-to-select applies to both Combat and Stage (shared `RealmShell` echo bar); Sanctum has no card UI and keeps its existing floor-tap selection | 2026-09-29 |
| 78 | camera-locked-actor-death-follows-party | When a locked camera target dies, the camera follows the party (`follow_party()`), not `FREE`. A dead actor cannot be locked (Jeff confirmed 2026-10-03; decisions.md #84) | 2026-10-02 |
| 79 | board-wheel-zoom-rule | Board wheel zoom works only over open board. Scrolling panels keep the wheel. A wheel factor of 0 or less is one notch. One notch is 1.1x and the zoom eases over frames (Jeff confirmed 2026-10-03; decisions.md #85) | 2026-10-02 |
| 80 | board-drag-pans-one-to-one | Mouse drag, finger drag and Space+drag pan 1:1 on every board camera (Sanctum, Combat, Stage). Trackpad two-finger pan keeps 2.5x | 2026-10-03 |
| 81 | directive-is-data-only-to-add | A new Directive is added as a data entry plus tests, with no logic change. No Directive id literal or substring match in `core/` logic. Unlock stays `unlock_condition: always` until V2-DIRECTIVE-003 | 2026-10-10 |
| 82 | directive-profile-inputs | Profile inputs that may bend a Directive: Calling family, virtue domains (through the identity state only), Standing/Judgment, fear, morale, faith in the Keeper (only at its extremes; amended 2026-12-22). Bonds are an interrupt only. Vows and equipment wait for their own stories | 2026-10-10 |
| 83 | tunables-live-in-config | Tunable values live in `data/balance.json`, not hard-coded in `core/` or `ui/`, unless there is a documented reason (for example a contract floor that code and contract must share). Applies to new work and to code a story touches | 2026-10-11 |
| 84 | ekwan-only-from-stage-objectives | Ekwan is paid only by completed stage objectives, per objective type. Fights pay none. Revisit when the GDD sets the Ekwan cadence. | 2026-10-20 |
| 85 | permadeath-connection-points | Permadeath is not built in V2-ECONOMY-004. The reward code is written so the permadeath story changes only named places. | 2026-10-22 |
| 86 | player-word-rules | Player-facing text never uses "home" (say "Sanctum" or another word) and never uses "stage" (say "path"). What an early exit does not carry is "lost". Applies to all player-facing text in the game, not one story. | 2026-10-26 |
| 87 | path-earnings-are-packs | Everything earned on a path (Ase, Ekwan, later items) from any source is gathered in the packs. An early leave settles it by the roll. Finishing the path banks what is left. | 2026-10-26 |

---

## Entries

### 1. prog011-story-scope

**Q:** Is V2-PROG-011 a pure data scaffold or does it include stage machine logic?
**A:** Backend only — no downstream stories are currently Ready, so the full stage machine is in scope. This story delivers: save schema additions, CallingService stage machine methods, and snapshot fields as raw data. No UI, no bark wiring, no keeper nudge surface. See `core/progression/CallingService.gd` for the service that owns this.
**Source:** Jeff, 2026-06-26
**Date:** 2026-06-26

---

### 2. prog011-confidence-field

**Q:** What data type and meaning does the "confidence" field in V2-PROG-011's DoD refer to?
**A:** A stored integer score (no fixed max defined yet) that can rise and fall over time. At runtime, confidence is derived by combining the stored base score with existing echo fields: standing, dominant_vector, morale, and calling alignment. It is never surfaced directly in the UI — the player experiences it ephemerally through barks and keeper suggestions. Pattern matches `emotion` and `vector_scores` on the echo dict.
**Source:** Jeff, 2026-06-26
**Date:** 2026-06-26

---

### 3. prog011-service-boundary

**Q:** Should recognition state mutations live in CallingService or a new RecognitionService?
**A:** Extend CallingService. Recognition is part of the calling arc (post-S9), so it belongs alongside S3/S6/S9 calling logic. No new service file is introduced by this story.
**Source:** Jeff, 2026-06-26
**Date:** 2026-06-26

---

### 4. prog011-ui-expression

**Q:** Does V2-PROG-011 include any UI surface for recognition state?
**A:** No. Recognition state is intentionally ephemeral — the player experiences it through barks and keeper suggestions, not a visible meter or widget. Snapshot fields carry the data as raw values for other systems to consume, but no UI component renders them directly in this story.
**Source:** Jeff, 2026-06-26
**Date:** 2026-06-26

---

### 5. prog011-bark-home

**Q:** Which existing non-done story absorbs recognition bark wiring for combat/encounter contexts?
**A:** A non-done SANCTUM story — V2-SANCTUM-004 (sanctum pulse layer) or V2-SANCTUM-005 (incident framework). V2-VOICE-001 is Done and cannot absorb it. Confirm the specific story when SANCTUM-004 or SANCTUM-005 are prepped.
**Source:** Jeff, 2026-06-26
**Date:** 2026-06-26

---

### 7. pursue-camera

**Q:** Does the PURSUE combat board need a camera with panning and zooming?
**A:** Yes. `CombatBoardScreen` needs a `Camera2D` that auto-follows the quarry (the primary focus actor). The player can override with manual pan and zoom. This infrastructure did not exist before Phase 3b and is new scope. Other modes (GUIDE_SPIRIT) may reuse it later.
**Source:** Jeff, 2026-06-28
**Date:** 2026-06-28

---

### 8. pursue-board-size

**Q:** What board dimensions should PURSUE use?
**A:** 2× the standard board in one dimension, randomized per realm seed (sometimes wide — 2× cols, sometimes tall — 2× rows). Terrain is generated by the existing `StageTerrain` rules (plateaus + bridges + stragglers) so it stays organic. Standard board is 12×12 base + 1 per completion; PURSUE doubles whichever dimension is chosen.
**Source:** Jeff, 2026-06-28
**Date:** 2026-06-28

---

### 9. pursue-enemy-spawn

**Q:** Should regular enemies spawn alongside the quarry in PURSUE mode?
**A:** No. The quarry is the only adversarial actor. `FlowEncounterState.enter()` must skip the regular `enemy_actors` build for PURSUE. Quarry escorts ("quarry that calls escorts") are explicitly deferred to a later story.
**Source:** Jeff, 2026-06-28
**Date:** 2026-06-28

---

### 10. pursue-quarry-visual

**Q:** How should the quarry be visually distinct from regular enemy tokens on the combat board?
**A:** The quarry gets an icon or shape overlay on its token (e.g. a footprint or directional arrow) so it is immediately identifiable. The base token colour/shape can stay the same; the overlay is the differentiator. Exact asset to be designed; `CombatTokenLayer` renders it gated on `actor.is_quarry == true`.
**Source:** Jeff, 2026-06-28
**Date:** 2026-06-28

---

### 11. pursue-escape-condition

**Q:** What are the defeat conditions for PURSUE mode?
**A:** Both tracks are active simultaneously — whichever fires first: (1) quarry's `grid_pos` reaches any board edge → `quarry_escaped = true`; (2) `round_counter >= window_turns` and quarry still uncontained → `window_expired`. Both are already implemented in `CombatState.check_end_condition()`. Win = `contain_counter >= contain_rounds` (consecutive adjacency) or quarry killed.
**Source:** Jeff, 2026-06-28
**Date:** 2026-06-28

---

### 6. prog011-nudge-home

**Q:** Which existing non-done story absorbs the sanctum keeper nudge for recognition state?
**A:** V2-CONTINUITY-002 ("Add mythic recognition scaffolding as a fallible multi-step pipeline") absorbs the keeper nudge. It is the house-side sister story to V2-PROG-011 and is the right home for sanctum-facing recognition expression.
**Source:** Jeff, 2026-06-26
**Date:** 2026-06-26

---

### 12. guide-spirit-joins-fully-active

**Q:** When the escort spirit rolls its 50% joins-battle chance, does it actively fight?
**A:** Yes — fully active ally in Phase 3c: faction "echo", routed to BehaviorArbiter, appended to END of initiative order, melee damage ×0.75 via `_spirit_damage_mul` in CombatService._resolve_melee (mirrors PROTECT's `_double_damage_mult` pattern). Supersedes the "Later" deferral in docs/combat-modes-distinctiveness.md for this piece. Move intents for is_spirit actors are suppressed — destination movement stays with the escort-gated _end_round step.
**Source:** Jeff, 2026-07-04
**Date:** 2026-07-04

---

### 13. spirit-escort-destination-random-edge

**Q:** Where is the escort destination seeded?
**A:** A seeded random walkable edge cell on ANY board edge (namespace `combat.spirit_destination.<encounter_id>`), guarded by a tunable `destination_min_distance` (default 6) from the spirit spawn.
**Source:** Jeff, 2026-07-04
**Date:** 2026-07-04

---

### 14. spirit-escort-gated-movement

**Q:** Does the escort spirit keep walking once triggered, or only while escorted?
**A:** Escort-gated — after first echo adjacency starts the escort, the spirit steps 1 cell/round toward the destination ONLY on rounds where a living echo is within `escort_radius` (Chebyshev, default 2, tunable); otherwise it stops and waits. Mirrors the RECOVER hold-adjacency pattern.
**Source:** Jeff, 2026-07-04
**Date:** 2026-07-04

---

### 15. spirit-barks-key-moments

**Q:** When does the spirit bark and how much content ships in 3c?
**A:** Key moments — new `data/bark/spirit_barks.json` with 4 moments (first_adjacency, escort_start, guide_win, spirit_killed), ≥3 variants each, deterministic variation_key selection, displayed via the existing BarkPopupLayer pipeline. Spirit name drawn from `NameBank.build_full_name(gender, rng)` on namespace `combat.spirit_name.<encounter_id>`.
**Source:** Jeff, 2026-07-04
**Date:** 2026-07-04

---

### 16. guide-spirit-pursue-gen-pools

**Q:** Should guide_spirit and pursue enter the stage-generation objective pools?
**A:** Yes, both — appended (append-only, no reorder) to both realms' `objective_pool` in realms.json and the foundation pool in balance.json. Already-generated saved stages keep their objectives; only new stages roll the new types.
**Source:** Jeff, 2026-07-04
**Date:** 2026-07-04

---

### 17. guide-spirit-skittish-protect

**Q:** How does GUIDE_SPIRIT protect-in-place differ from PROTECT?
**A:** The spirit is skittish — when an enemy ends the round within `skittish_radius` (default 3) of the spirit AND no echo is adjacent to it, the spirit flees 1 walkable cell away from the nearest enemy (deterministic away-step, stable tiebreak, no RNG). Protecting means keeping an echo beside it to keep it calm — distinct from PROTECT's static totem + theft mechanics.
**Source:** Jeff, 2026-07-04
**Date:** 2026-07-04

---

### 18. guide-spirit-long-board

**Q:** What board does GUIDE_SPIRIT use?
**A:** Long board for BOTH variants via the PURSUE override mechanism but longer — `data.combat.board.guide_spirit_override.long_multiplier: 5.0` (PURSUE is 4.0), one dimension randomised wide-or-tall per encounter seed, applied post-clamp.
**Source:** Jeff, 2026-07-04
**Date:** 2026-07-04

---

### 19. p5-travel-beat-all-layers

**Q:** How much of the four-layer explore travel beat ships in Phase 5?
**A:** All four — StepProgressBar (kente segments + text fraction), proximity-reveal flash on markers, echo travel barks (wire ShoutBank's existing journey.json context into a new `travel_bark` snapshot field), and Anansi travel snippets (new `data/stages/anansi_travel_snippets.json` + `travel_snippet` field, loader mirrors `_load_spirit_barks`). Max one bark + one snippet per Advance, deterministic variation-key selection.
**Source:** Jeff, 2026-07-06
**Date:** 2026-07-06

---

### 20. p5-hud-component-upgrades

**Q:** Upgrade the plain directive text and combat objective text to authored components?
**A:** Yes, both — DirectiveBadge (.tscn glyph + left-edge tint: Mist Blue Scout / Akan Gold Seek, fed by a new composite `directive {id, label}` snapshot field) and ObjectiveBanner (compact ~85% opacity panel, ≤48dp, per-mode layouts for all SEVEN modes incl. GUIDE_SPIRIT; banner shows the instruction, the EchoBar spirit slot keeps health/progress — no duplication).
**Source:** Jeff, 2026-07-06
**Date:** 2026-07-06

---

### 21. p5-choice-ui-engagement-popup

**Q:** Where does the player pick obstacle/structure choice branches?
**A:** On the arrival/engagement popup — the two authored choice CTAs replace plain Engage for those types, dispatch `stage.resolve_situation_choice`, and the outcome flows through the normal ResolveScreen overlay. Supersedes §H's dedicated overlay panels (already superseded by the P1 unified resolve surface). Requires `situation_pending.choices[]` in the snapshot.
**Source:** Jeff, 2026-07-06
**Date:** 2026-07-06

---

### 22. p5-polish-and-phase-order

**Q:** Do the ghost footprint, combat-entry beat, and accessibility pass ship in P5, and where does Phase 4 sit?
**A:** All three ship (party ghost-footprint trace, 200ms explore→combat transition beat, accessibility verification: 48dp targets, text alongside color, shape-not-color, ≥4.5:1 contrast). Phase order: P5 ships FIRST; Phase 4 (conversation-combat seams) comes AFTER and closes V2-STAGE-004.
**Source:** Jeff, 2026-07-06
**Date:** 2026-07-06

---

### 23. p4-contact-outcome-states

**Q:** What outcome values drive the three Phase 4 seams, and how is a failed Charge told apart from an abandoned one?
**A:** `ConversationService.resolve_outcome()` returns role-agnostic `"good"`/`"partial"`/`"failed"` (`core/realms/ConversationService.gd:352-368`), carried on `contact["outcome"]` and branched in `_apply_contact_outcome()` (`core/runtime/FlowRuntime.gd:6804`; charge :6881, claimant :6914, temporary_ally :6930). FAILED resolves an outcome; ABANDONED = `stage.disengage_contact` never resolves one and leaves the situation re-engageable. A failed **objective** Charge already abandons the stage → RESOLVE `stage_abandoned_charge_fled` (:6891-6912), so the pressure seam only applies to a failed **non-objective** Charge. The claimant stub already logs `stage.claimant.hostile` with a comment that P4 wires the combat (:6914-6928).
**Source:** codebase (interview research, 2026-07-11)
**Date:** 2026-07-11

---

### 24. p4-ally-build-mirror-spirit

**Q:** How strong is an auto-joined Temporary Ally and how is its combat actor built?
**A:** Mirror the Phase 3c joined spirit: build via `EnemyActor.from_definition` with `faction:"echo"` from a new `ally_def_id` enemy template, level-scaled by realm completion like other objective actors, and apply a damage dampener paralleling `_spirit_damage_mul` (0.75) so it helps without trivializing the fight. ContactModel has no combat stats, so the template is the source of stats. New `core/actors/ContactActorBuilder.gd` (~40 lines) does the contact→actor conversion; injection is pre-initiative in `FlowEncounterState.enter()` (precedent `FlowEncounterState.gd:624-657,794`).
**Source:** Jeff, 2026-07-11
**Date:** 2026-07-11

---

### 25. p4-ally-death-exclude-knock

**Q:** How do the ally's death and the party-wipe check behave while the ally is present?
**A:** Exclude the ally from the `all_echoes_dead` check (party wipe = defeat even if the ally survives), mirroring the spirit's `is_spirit` exclusion (`core/combat/CombatState.gd:242-248`) — via an ally flag, NOT by reusing `is_spirit`. The ally's death applies a small party morale/fear knock (thematic loss) but never fails the battle on its own. GDD-aligned: an allied NPC is not an inert payload.
**Source:** Jeff, 2026-07-11
**Date:** 2026-07-11

---

### 26. p4-charge-pressure-moderate

**Q:** How much does a failed Charge raise protect/endure pressure, and on which failure?
**A:** Only a failed **non-objective** Charge sets `hostile_charge_sit_id` (objective-charge failure abandons the stage; disengage is re-engageable — neither qualifies). Moderate bump, consumed once by the stage's objective combat if it is protect/endure: ENDURE +1 `wave_size`, PROTECT +1 `duration_turns`. Injected in `_build_objective_params` (`core/state/flow/states/venture/FlowEncounterState.gd:~955-996`), paralleling the `surprise_fear:12` encounter-start modifier precedent. Exact JSON values via balance config.
**Source:** Jeff, 2026-07-11
**Date:** 2026-07-11

---

### 27. p4-ally-echobar-plain-card

**Q:** Does the Temporary Ally get a distinct EchoBar slot like the spirit, or a plain card?
**A:** Plain party card in P4 — an echo-faction ally appears automatically because the EchoBar filters purely on `faction=="echo"` (`ui/shells/RealmShell.gd:59`), no party-membership check and no wiring needed. A distinct "ally slot" (the spirit uses `EchoCardItem.setup_spirit` gold badge) is deferred; do NOT set `is_spirit` on the ally (single spirit slot, wrong semantics).
**Source:** Jeff, 2026-07-11 (default confirmed; backend-first)
**Date:** 2026-07-11
**Superseded by:** [[p4-ships-complete-ui]] — P5 already shipped, so P4 authors complete UI now: the ally gets a distinct **⊕ ALLY** Mist-Blue badge (new `setup_ally`, mirrors `setup_spirit`) + a board-token ring, NOT a plain card. (Still do not reuse `is_spirit`.)

---

### 28. p4-recruit-mechanic

**Q:** How does a surviving Temporary Ally become a permanent Sanctum Echo?
**A:** New "Earned Return" mechanic (designed via game-mechanics-designer + systems-story-designer): if a temporary_ally/good ally survives combat AND the encounter is won ([[p4-recruit-gate-survival-victory]]), compute an EARNED recruit chance — base **0**, clamped **[0,75]**, never guaranteed — as an additive sum of three `balance.json`-tunable components: `conversation_pts` (0–30, how deep into "good" the talk landed + calling-aligned resonance), `combat_pts` (0–35, survival + contribution: damage/guarding/rounds-alive/remaining-HP), `fit_pts` (0–30, party fit: contact vp/vs→10-domain vector similarity, archetype compatibility incl. rival-archetype penalty via SocialGraphService, derived-stat closeness; fit weight kept ≤ combat weight to avoid roster homogeneity). One seeded append-only draw (`combat.<encounter_id>.ally_recruit`), computed once at resolution and persisted (no re-roll on Continue). Snapshot exposes the chance + component breakdown for readability. On success → an OFFER ([[p4-recruit-agency-offer]]); on accept → `promote_ally_to_echo()` builder (NOT EchoFactory — immutable RNG order, Lesson #5) mints a roster echo from the ally's archetype/stats + contact virtue profile ([[p4-recruit-companion-identity]]).
**Source:** Jeff + game-mechanics-designer + systems-story-designer, 2026-07-11
**Date:** 2026-07-11

---

### 29. p4-recruit-agency-offer

**Q:** On a successful recruit roll, does the ally auto-join or is it an offer?
**A:** Earn-the-offer, then accept/decline — a successful roll means the ally is WILLING to stay; the Keeper accepts or declines on the Resolve surface (fits "Guidance over Control", respects roster/summon economy). Adds a durable offer record on save + an accept/decline action + minimal Resolve UI (backend-first; UI can be minimal in P4, richer in a later pass). Not auto-join.
**Source:** Jeff, 2026-07-11
**Date:** 2026-07-11

---

### 30. p4-recruit-companion-identity

**Q:** What does a recruited ally become, and how does it differ from a summoned Echo?
**A:** A **full Echo** using all Echo systems (calling, storyweight, bonds), minted fresh at **Standing 1 / Step 0** with stats re-derived at baseline (the battle template was for that one fight). BUT it keeps a durable **"companion" origin marker** (e.g. `origin:"recruited_ally"`) and integrates **harder**: its initial bonds toward existing roster echoes are seeded with a debuff / more-antagonistic bias via SocialGraphService, so it feels properly different from a summon and adds social friction (rivalry) rather than homogeneity. Any UI tag for the companion origin is deferred (backend carries the marker).
**Source:** Jeff, 2026-07-11
**Date:** 2026-07-11

---

### 31. p4-recruit-gate-survival-victory

**Q:** What combat outcome gates recruitment?
**A:** Ally must be **alive at battle end AND the encounter resolved as a victory** (not survival alone) — an ally only follows the house home from a battle won together; blocks recruiting off a retreat/defeat. Dead ally or non-victory → chance stays 0, no roll.
**Source:** Jeff, 2026-07-11
**Date:** 2026-07-11

---

### 32. p4-contribution-ledger-tier-split

**Q:** How much per-actor combat-contribution tracking do we build, given it isn't currently tracked?
**A:** Split by cost (mutation-site count): **Tier 1 (offensive)** — `damage_dealt`/`damage_taken`/`kills` — is a ~1-site change because it piggybacks the **existing** `EncounterContext.echo_action_logs` accumulator (`core/state/encounter/EncounterContext.gd:48`) at the single melee choke (`FlowRuntime._resolve_next_actor:1766`); Phase 4 generalizes that accumulator to **both factions** and projects it into the final snapshot (reused by the recruit formula now; MVP barks / storyweight / bonds later). **Tier 2 (support attribution)** — guards/morale/fear applied to allies — is ~9 scattered inline sites with no shared mutator, so it is carved out as its own story `V2-COMBAT-00x — Combat Contribution: Support Attribution` (task_09603c7e), to run in a parallel instance and rebase after the P4 PR merges.
**Source:** Jeff + codebase scope research, 2026-07-12
**Date:** 2026-07-12

---

### 33. p4-ships-complete-ui

**Q:** Does Phase 4 ship its own UI/UX, or defer it to a later polish pass?
**A:** Ships complete now — P5 (the UI/UX surface pass) already merged, so there is no downstream UI phase to absorb P4's surfaces. The **ally visual line** = **Mist Blue `#7AB5C8`** + the **⊕ Odo Nnyew Fie Kwan** Adinkra glyph ("love never loses its way" — bond/loyalty), distinct from spirit gold and enemy red. Authored surfaces (structure in `.tscn`, `.gd` sets values — Lessons #2/#5/#14): `⊕ ALLY` EchoCard badge (`setup_ally`) + Mist-Blue board ring, the `AllyRecruitOffer` Resolve panel (earned chance + Talk/Fight/Fit sub-bars + accept/decline), a durable `⊕ Companion` roster tag on `origin=="recruited_ally"`, and readable seam cues (claimant→combat intro line, Amber "Pressure raised" ObjectiveBanner marker, `ally_killed` bark). Supersedes [[p4-ally-echobar-plain-card]].
**Source:** Jeff, 2026-07-12
**Date:** 2026-07-12

---

### 34. p4-companion-invite-sanctum-event

**Q:** Where does the ally-recruit offer surface — on the Resolve screen, or as its own thing?
**A:** Its own **Sanctum event**, not part of Resolve (Jeff, post-approval iteration). A successful roll writes a durable `sanctum.companion_invite` (one slot — **no-stack** guard: a second success is discarded while one is pending). `FlowSanctumState` projects `data.companion_invite`; the `%CompanionInvite` modal on `SanctumScreen` shows it on Sanctum entry and **persists until decided** (re-projects each entry). Actions: `sanctum.companion.accept` (promote + clear) / `sanctum.companion.decline` (clear). The old Resolve `AllyRecruitOffer` panel + `cta.recruit_accept/decline` + `explore_map.ally_recruit_offer` were removed. Supersedes the plan's Resolve-panel design in [[p4-recruit-agency-offer]]. Rationale: a companion choosing to join the house deserves its own beat back home.
**Source:** Jeff, 2026-07-15
**Date:** 2026-07-15

---

### 35. p4-guide-spirit-routing-fix

**Q:** Why could a stage with a guide_spirit objective never be completed (soft-lock)?
**A:** `guide_spirit` was missing from `SituationResolutionService._ASYNC_OBJ_TYPES` (`core/realms/SituationResolutionService.gd:28`), so a guide_spirit OBJECTIVE routed to the flavor `in_explore` path instead of the real combat hand-off — the situation was marked resolved but `stage.objectives[idx].completed` never flipped, so `objectives_remaining` stayed ≥1 and the `cta.proceed_to_stage_map` CTA never rendered. A pre-existing **Phase 3c** oversight on `main` (Phase 3c added guide_spirit end-to-end but not to this routing list), surfaced during Jeff's P4 playtest and folded into the P4 PR. Fix: append `"guide_spirit"` to `_ASYNC_OBJ_TYPES` (+ routing test). Follow-up chip: guard the in-explore path so any is_objective resolving there is caught/completed (defense-in-depth).
**Source:** Jeff + investigation, 2026-07-15
**Date:** 2026-07-15

---

### 36. prog012-per-echo-scope-only

**Q:** Does V2-PROG-012 also compute the GDD's hidden four-band party-coherence ladder, or only the per-Echo autonomy seam?
**A:** **Per-Echo only.** `V2-VOICE-002` (Order 252, Ready) already owns the pre-run party read — "let the player see unstable party pressure before commitment" — and it *depends on* PROG-012, so the layering is per-Echo inputs → party aggregation → `V2-INFRA-004`'s integrated readiness read. The GDD's `aligned/strained/hesitant/refusing` ladder (`docs/Echoes vNext Working GDD.md:1329-1338`) is a party-level pre-run forecast and is therefore VOICE-002's surface, not this story's. See [[party-ladder-not-response-ladder]].
**Source:** Jeff + Notion backlog query, 2026-07-29
**Date:** 2026-07-29

---

### 37. prog012-four-maturity-outputs

**Q:** How many named outputs does the hidden maturity-expression layer produce, and what are they?
**A:** **Four.** The GDD names only **Judgment** (`GDD:1360` — hold, interpret and assert self under pressure) and **Presence** (`GDD:1361` — how strongly that state presses onto nearby or bonded others). Jeff expanded the set to four, and research identified the only two further dimensions the GDD *describes but never names*: **Composure** (`GDD:1369` — steady against noise, hit harder by true contradiction) and **Legibility** (`GDD:1273`, `:1282`, §7.3 — intent becomes more specific and readable as wholeness grows). Rejected as peers: Self-command (overlaps Judgment's own definition), Instability (the GDD lists it as an *input*, `GDD:1380`), and Resolve/Conviction/Coherence/Initiative/Restraint (absent from the GDD entirely — inventions).
**Source:** Jeff, 2026-07-29 (GDD §11.5 research)
**Date:** 2026-07-29

---

### 38. prog012-must-ship-live

**Q:** May PROG-012 ship as a dormant seam, given its consumer (Keeper guidance) does not exist until COMBAT-003/004?
**A:** **No — it must have at least one live, observable effect at ship time.** The chosen effect is **divergence detection**: when an Echo's own judgment out-votes the active directive, name it and surface it (log + telemetry/bark) instead of letting it happen silently, which is what happens today. Rationale: V2-COMBAT-002 shipped a movement-aware layer that was **completely inert through an entire merged PR** while 1281 tests passed, because nothing live consumed it. A dormant seam is not verifiable by a green suite.
**Source:** Jeff, 2026-07-29
**Date:** 2026-07-29

---

### 39. autonomy-is-derived-not-stored

**Q:** Is autonomy a stored per-Echo field or derived at runtime?
**A:** **Derived**, per `GDD:1270-1345`, from Standing/Storyweight maturity, archetype, trait balance, calling family/accent, bonds and rivalries, vow state, fear and morale, and current instability/distortion. Nothing new persists, so there is no save migration and autonomy cannot drift out of sync with Standing. Note the word "autonomy" appears **zero** times in `core/` today. Contrast with `confidence` ([[echo-confidence-model]]), which uses a stored base plus derived runtime blend — autonomy deliberately does not.
**Source:** GDD §11.5, 2026-07-29
**Date:** 2026-07-29

---

### 40. prog012-vs-combat003-boundary

**Q:** Does PROG-012 resolve the five guidance responses, or only supply the inputs and thresholds?
**A:** **Inputs and thresholds only.** `docs/proposals/keeper-tactical-guidance-promotion.md:520` is explicit: "V2-PROG-012 for autonomy-threshold tuning, then V2-COMBAT-003 for deterministic pressure collision and reason-bearing outcomes." Corroborated by `keeper-tactical-guidance-architecture.md:753` ("settle autonomy/refusal threshold behavior before collision-order work"). COMBAT-003 owns choosing Align/Interpret/Hesitate/Object/Refuse; the architecture doc's `response_thresholds: {}` (`:622`) is the empty stub PROG-012 fills.
**Source:** keeper-tactical-guidance proposals, 2026-07-29
**Date:** 2026-07-29

---

### 41. autonomy-seam-partially-exists

**Q:** Does an autonomy seam already exist in code under another name?
**A:** **Partially.** `data.maturity_expression.directive_band_mul` (nascent 1.30 → whole 0.75) is live and applied in `BehaviorArbiter.gd:1786-1790`, and `refusal_thresholds_by_band` (65/72/80/90) already drives the Absolute Fear Rule. So the numeric axis is built; what is missing is any *consequence* — nothing detects, names, or surfaces the moment an Echo's judgment out-votes the directive, and the directive is only ever re-weighted, never reinterpreted. Two defects found alongside: `presence_strength` is passed to `BehaviorArbiter._score` (`:1623`) and **never read**, and `directive_band_mul` double-counts against rank-scaled identity weighting (`:1666`).
**Source:** codebase research, 2026-07-29
**Date:** 2026-07-29

---

### 42. party-ladder-not-response-ladder

**Q:** How does the GDD's four-band ladder (aligned/strained/hesitant/refusing) map onto the five guidance responses (Align/Interpret/Hesitate/Object/Refuse)?
**A:** **It does not — they are different axes.** `GDD:1338` states they are "related but distinct": the four bands are a *hidden pre-run forecast of party coherence*, while the five responses are *event-local and per-recipient*. No mapping is required or intended. **Naming hazard:** three of the four band names (`grounded`, `hesitant`, `strained`) already mean something else in the live 10-tier `emotional_status` vocabulary (`core/emotion/EmotionService.gd:198-229`), so whoever builds the party ladder must rename or explicitly disambiguate.
**Source:** GDD §11.5, 2026-07-29
**Date:** 2026-07-29

---

### 43. prog012-absorbs-parked-notes

**Q:** Do the three review notes parked on the PROG-012 page ship with it, or split out?
**A:** **All three ship inside PROG-012** (Jeff's call). They are corrections and a bug, not open questions: **Okofor→Generosity** is contradicted by GDD-derived vector composition (Okofor pulls Protector = Courage+Compassion and Pillar = Acceptance+Humility; Generosity belongs to Onyamesu's vectors); **Sum-Okwanfo→Forgiveness** likewise (Skeptic = Truth+Humility, so Humility is supported; Forgiveness belongs to Mediator). Both live in `core/realms/ConversationService.gd:26-33`. The third is a live bug — see [[storyweight-speak-truncated]]. Note `data/balance.json:280` `vector_to_virtue_primary` also conflicts with the calling-reference compositions and belongs to the same audit.
**Source:** Jeff, 2026-07-29
**Date:** 2026-07-29

---

### 44. storyweight-speak-truncated

**Q:** Why does a successful conversation turn appear to award no Storyweight?
**A:** Because it awards **exactly zero**. `data.contact.storyweight_speak_partial_step` is `0.2` (`data/balance.json:3132`), but the consumer at `core/runtime/FlowRuntime.gd:8218` wraps the award in `int(...)`, which truncates `0.2` → `0`. So conversation Storyweight has **never** been granted. The original review note ("+0.2 may be too small to register as motivation") understated it. For comparison, combat awards kill 25 / stage clear 40 / realm 100 against `level_thresholds` of 100 per Step (`data/balance.json:1402-1404`). Ships inside PROG-012 per [[prog012-absorbs-parked-notes]].
**Source:** codebase research, 2026-07-29
**Date:** 2026-07-29

---

### 45. prog012-refusal-unreachable-measured

**Q:** Does the Phase 7 Absolute Fear Rule band+offset fix (see [[prog012-absorbs-parked-notes]]) have an observable effect in real play?
**A:** **Not yet — refusal is unreachable in natural play.** Measured across all expression bands, fresh and veteran Echoes, and tripled enemy counts (439 rounds total): **0 refusals**. Fear peaks around **27** against band+offset thresholds of **60–90**, because passive/active fear recovery (`fear_self_recovery`, `sanctum_fear_recovery_bonus`) outpaces every accumulation path measured. The Phase 7 fix (`absolute_fear_offset` composing with the band, instead of replacing it) is structurally correct and passes falsifiable tests, but no amount of threshold tuning will make it visible until the fear economy itself is rebalanced to let fear climb higher in a real encounter. **Do not tune refusal thresholds expecting a visible effect** — that lever is not the bottleneck.
**Source:** measured probe, V2-PROG-012 Phase 10, 2026-08-09
**Date:** 2026-08-09

---

### 46. prog012-divergence-single-directive-measured

**Q:** Does divergence detection fire meaningfully across all directives, or only under one?
**A:** **Effectively single-directive today.** Under `directive.seek_signs`, only **4 of 535** scored Echo turns showed any contest (max `contest_ratio` 0.0179, well under `min_contest_ratio` 0.28) — not because the detector is structurally incapable (a throwaway probe found a real, non-flat `directive_bonus` spread for `seek_signs`, comfortably clearing the threshold), but because that directive's resolved preference (`actor.move`, driven by `clue_seeking_priority`/`reporting_priority`) already closely matches what an Echo's own base identity favours in combat — a genuine identity-vs-directive conflict rarely arises naturally under this directive's content. `directive.scout_carefully` is where divergence is actually observable (recalibrated to `min_contest_ratio: 0.28`, ~0.73 events/encounter across 15 measured encounters). Coverage is directive-agnostic by construction (`tests/DivergenceDetectorTests.gd` enumerates `DirectiveService.get_registry()` at runtime), so this generalises automatically to any directive added later — but a future directive whose content resembles `seek_signs` (i.e. whose preferred action already matches unprompted Echo behavior) will show the same near-silence, and that is expected, not a bug.
**Source:** measured probe, V2-PROG-012 Phase 6/10, 2026-08-09
**Date:** 2026-08-09

---

### 47. fear-recovery-was-unconditional

**Q:** Why did fear pin at 0 in every shipped fight, when the emotion system has six accumulation sources and six recovery sources?
**A:** **Every dominant recovery term paid out for winning, and the shipped encounter design guarantees the party is winning.** `fear_reduce_on_outnumber` was a flat −2 whenever living echoes outnumbered living enemies. It reads as a condition but behaved as a constant, because `enemy_spawn_config.max_count` is 4 against a party of 5, so it fired from round 1 of every fight. The kill economy (−15 to the killer, −5 to every living ally) paid the same for killing 1 of 8 as for killing the last enemy. Together they delivered −4.15 fear per echo per round against a total accumulation of +1.22. Recovery was not narrowly winning — it was **oversupplied by 3–7×**, and 59–71% of it was thrown at the fear-0 floor. Zero refusals in 439 rounds was never a near-miss. The fix set makes relief *situational*: outnumber relief scales with the margin (A4), kill relief scales with the share of threat removed plus a flat bonus if the dead enemy was the one hitting you (A3), and all relief tapers as fear rises (A5). Measured on the hardest shipped fight, peak fear went 4 → 46.
**Source:** Jeff + measured probe (`tools/FearReachabilityProbe.gd`), 2026-08-11
**Date:** 2026-08-11

---

### 48. move-then-attack-was-impossible

**Q:** Why did enemies attack on only 1 in 5 of their activations?
**A:** **An actor that closed to melee range during its activation could not attack, because attacking was never the declared action.** `CombatPressureService._add_ordinary_combat` emitted TWO goals for a non-adjacent hostile over the *same* region and the *same* path: an `advance` (TACTICAL, HIGH urgency) planning `actor.move`, and an `engage` (SAFETY, NORMAL) planning `melee_attack`. `_final_goal_before` orders the shortlist by urgency descending, so the action-less advance always won. Measured: **80% of enemy activations produced no action at all**, and only 7 of 35 enemy-rounds produced a swing — while 100% of *planned* swings resolved correctly. The loss was entirely in goal selection, not in execution. This contradicted `docs/movement-model.md` §8.1 and §22.4. Two earlier hypotheses were wrong and are recorded so they are not retried: it is **not** BehaviorArbiter scoring (moving the `enemy_advancing` situational bonus from `actor.move` to `melee_attack` produced byte-identical output), and demoting the advance goal's urgency made it **worse**. The fix removes the duplicate and gives `engage` the TACTICAL slot — the bucket matters, because `withdraw` occupies SAFETY at HIGH under collapse and would evict an engage left there.
**Source:** measured probe, 2026-08-11
**Date:** 2026-08-11

---

### 49. fear-40-target-retired

**Q:** Does the V2-COMBAT-001 target — "party landing one kill per round-pair stays below fear=40 in a standard 5-round fight" — still hold?
**A:** **Retired.** It existed only as a comment in `data/balance.json`, in no design document, and it predates the V2-PROG-010 recovery paths that broke it. Jeff: *"The boundary is worth revisiting. Main goal is to make sure the game is tuned to be enjoyable. We don't have to hold on to old constraints."* The **band boundaries stay where they are** and the economy rises to use them, rather than the boundaries dropping to meet a starved economy. The reason is concrete: **69 fear values are authored outside `data.combat.emotion`**, most assuming the full 0–100 range — vow break costs 15/25/40, `combat_exit_loss_fear` 20, `fear_base_max` 40, contact `fear_ceiling` 90. Two are live gameplay behaviours that had also never fired for the same reason refusal had not: `party_return_fear_threshold` 60 and `cautious_advance_fear_threshold` 50, both consumed by `FlowStageExploreState`. Lowering the boundaries would desync all 69 and strand those two. Raising fear to use the scale lights them all up at once.
**Source:** Jeff, 2026-08-11
**Date:** 2026-08-11

---

### 50. probe-must-mirror-the-summon-path

**Q:** Is it enough for a probe to build its party with `EchoFactory.generate()`?
**A:** **No — that builds a party that cannot exist in play.** `generate()` deliberately leaves `emotion` and `dominant_vector` unpopulated and relies on `EmotionService.init_echo()` and `VectorService.init_vectors()`, which the real summon path calls immediately afterwards (`FlowRuntime` ~:1370). A probe that skips them gives every Echo `dominant_vector = ""`, which silently disables the vector half of the identity-fear-spike gate **and** every vector term in BehaviorArbiter scoring. This invalidated a headline finding: the identity fear spike was reported as "never fires at any rank in any scenario", with the cause named as `uncalled` Echoes failing the calling gate. **Both were wrong.** The `uncalled` weight row already exists and already clears the 30-point threshold; the spike was blocked by the empty vector the probe itself created. With a production-shaped party the spike fires normally, peak fear rose 18 → 45 on the same encounter, and the fight resolved in 9 rounds instead of 13. This is [[reachability-not-just-execution]] applied to the fixture rather than the assertion: production-shaped data means *built by the production path*, not merely *non-empty*.
**Source:** measured probe, 2026-08-11
**Date:** 2026-08-11

---

### 51. combat-003.5-scope-is-everything

**Q:** Which of the five item groups found in V2-COMBAT-003.5's scoping pass (movement style, board variety+size, stalemate signal, doc/debug fixes, scattered small defects) should ship under this story?
**A:** All five. Rather than trimming the bucket per the brief's "final size rule," Jeff chose to ship everything as one story, built in sequential phases with a per-phase review gate, landing as one PR at the end — see the story plan for the phase sequence and rollback conditions per phase.
**Source:** Jeff, 2026-09-13
**Date:** 2026-09-13

---

### 52. combat-003.5-board-variety-in-scope

**Q:** The live Notion page for V2-COMBAT-003.5 has 13 numbered items and none of them describe board variety, but the story brief and docs/MEMORY.md both say board-variety work was filed there — which is correct?
**A:** Board variety is in scope. Jeff confirmed it moved late from V2-COMBAT-003 to 003.5 and the Notion page was never updated to show it — the page is stale on this one point, not the brief. Goal: deterministic random combat boards keyed to realm characteristics, replacing the current stage-identity seed (`encounter_id` = realm+stage) with encounter-identity.
**Source:** Jeff, 2026-09-13
**Date:** 2026-09-13

---

### 53. combat-003.5-board-cosmetic-hazard-deferred

**Q:** Does board-variety work in V2-COMBAT-003.5 include cosmetic terrain variance (island shape) or hazard/obstacle variance?
**A:** No. Both are explicitly deferred to V2-COMBAT-004. This story only changes which seed identity boards are generated from (per-encounter, not per-stage) and board size; the encounter-identity change is meant to be the foundation COMBAT-004 builds cosmetic/hazard variance on, without a second seed-path rework.
**Source:** Jeff, 2026-09-13
**Date:** 2026-09-13

---

### 54. combat-003.5-board-size-measure-then-choose

**Q:** Should V2-COMBAT-003.5 fix the board-size formula (12x12 growing to 22x22 only with completed realms, currently capped at 14x14 since only two realms are live)?
**A:** Yes, sizing is in scope, but the fix isn't chosen yet. Measure what each of the three recorded options produces (raise base_cols/rows; scale island size to board area; accept plain early boards) on production-generated Courage and Wisdom boards, then bring the numbers to Jeff — do not pick on his behalf.
**Source:** Jeff, 2026-09-13
**Date:** 2026-09-13

---

### 55. combat-emotion-command-deleted

**Q:** The combat_emotion debug command throws because it reads a field CombatTokenLayer no longer has (raw fear/morale were deliberately removed from player-facing snapshots) — repair it or delete it?
**A:** Delete it. The feature it debugged was deliberately gutted; keep `emotion` (the working command) untouched.
**Source:** Jeff, 2026-09-13
**Date:** 2026-09-13

---

### 56. balance-json-tiebreak-comments-deleted

**Q:** data/balance.json documents two different vector tie-break orders (near lines 1476 and 1768) that disagree with each other and with the code — reconcile into one correct comment, or delete both?
**A:** Delete both. Neither is read by any code, no production path can produce a tied maximum today, and reconciling two orders nothing uses isn't worth the upkeep.
**Source:** Jeff, 2026-09-13
**Date:** 2026-09-13

---

### 57. ui-agents-md-reworded-to-screens

**Q:** ui/AGENTS.md bans `FlowRuntime.dispatch()` in "any ui/ file," but AppRoot.gd (itself in ui/) already dispatches directly for six shipped debug commands — is AppRoot's dispatching the sanctioned exception, or should it change?
**A:** AppRoot's dispatching is sanctioned and correct, matching the screen contract's `action_requested` → shell → AppRoot → FlowRuntime path. Fix is wording only: reword the ban to name screens specifically, not "any ui/ file."
**Source:** Jeff, 2026-09-13
**Date:** 2026-09-13

---

### 58. stationary-rounds-counter-removed

**Q:** Onyamesu's `_stationary_rounds` counter grows unbounded with no reader — it was meant to gate an unbuilt "soft-taunt eligibility" feature. Build that feature, or remove the dead counter?
**A:** Remove the dead counter only. Soft-taunt eligibility isn't specced anywhere; don't invent a new mechanic inside a robustness/cleanup story.
**Source:** Jeff, 2026-09-13
**Date:** 2026-09-13

---

### 59. raw-floats-removed-from-snapshot

**Q:** Four raw derived floats (`_judgment`, `_composure`, `_legibility`, `_presence`) reach the player-facing snapshot via a whitelist in `EncounterSnapshotBuilder`, violating the §6.6 no-raw-values boundary, but nothing reads them — remove from the whitelist, or leave for a hypothetical future UI?
**A:** Remove them from the whitelist now. Nothing consumes them, so nothing breaks; re-add deliberately if a future story needs them player-facing.
**Source:** Jeff, 2026-09-13
**Date:** 2026-09-13

---

### 60. dominant-key-unified

**Q:** Three copies of `_dominant_key` (`GridService.gd:652`, `CombatState.gd:344`, `ShrineService.gd:158`) behave identically today but could drift silently — unify into one shared implementation, or leave three copies with a regression test guarding against drift?
**A:** Unify into one shared static helper. Each call site's existing tiebreak-list argument is unchanged — same lists, same order, now evaluated once instead of three times.
**Source:** Jeff, 2026-09-13
**Date:** 2026-09-13

---

### 61. shrine-hp-ratio-deleted

**Q:** `shrine_hp_ratio` is computed and published by `CombatTurnContextService` but nothing in `core/` reads it — delete it, or leave it as a future input?
**A:** Delete the dead field. No consumer exists and none is planned in this story.
**Source:** Jeff, 2026-09-13
**Date:** 2026-09-13

---

### 62. armor-mitigation-curve-and-guard

**Q:** Should Echoes vNext adopt a percentage-based armor mitigation formula (`mitigation% = def / (def + K)`, the shape common to Diablo II, League of Legends, and World of Warcraft), and if so how does Guard interact with it?
**A:** **Yes.** Current combat damage (`CombatService._melee_damage`) is flat subtraction — `base = atk − eff_def`, clamped at 0 — which already has the exact problem the percentage curve exists to solve: once `def ≥ atk`, armor becomes 100% damage immunity and further def is dead weight. The `%` curve keeps every point of def useful and never reaches full immunity, fitting the GDD §19.4 instruction that armor stay light-touch rather than a heavy sim (it's one tuning constant, `K`, not a new system).
**Guard:** decided **A** — double the def value *before* the curve (`eff_def = def × 2`, then run the curve). This is the option that automatically inherits the curve's "never 100%" guarantee, and it's self-limiting (doubling a low def swings the % a lot; doubling a high def barely moves it). **C** — a flat def bonus instead of a multiplier — is the fallback if A proves too swingy against high-armor endgame builds. **Ruled out:** doubling the resulting percentage, which can push an already-high-mitigation Echo to 100% on guard and reintroduce the exact immunity problem the curve was adopted to avoid.
**Open, must settle before K is tuned:** `docs/calling-visual-equipment-bible.md` §4.4 gives conduit weapons (bell/gong, talking-drum, thread-bead, story spindle) a separate "story damage" channel (sound, Thread tension, emotion) distinct from physical melee damage — whether the armor curve mitigates story damage too, or story damage needs its own path, is undecided and blocks conduit/skill combat resolution. Separately, §4.7 Calling weapon-family bias (Preferred/Disliked) is explicitly non-numeric today; if skills/blasts/sound-based combat later attaches real modifiers to that bias, it becomes a second multiplier stacking against armor mitigation, and that should be a deliberate call, not a side effect of landing the curve. Recorded on the V2-ITEM-003 Notion story (2026-09-22) so scope isn't lost before implementation.
**Source:** Jeff, design discussion, 2026-09-22
**Date:** 2026-09-22
**Changed 2026-12-28 (Jeff, balance core points 2 and 3):** the curve stays, with K = 25 (`data.combat.melee_damage.defence_k`). The guard answer is replaced: guard no longer doubles `def`. It stops 40% of a blow at Standing 1 and 2.5 points more per Standing, up to 60% at Standing 9. Enemies stop 40%. A guard holds until the guard's own next turn.

---

### 63. pace-rule-readable-by-player

**Q:** Jeff ruled out "a number per mode, too difficult to understand for a user" — does "user" mean the player or the designer tuning config?
**A:** The player. The player must be able to state the pace rule in one sentence and never has to learn a separate number per mode. A formula that derives each mode's target from values the mode already has (e.g. PURSUE's window, start distance and movement range) is allowed.
**Source:** Jeff, 2026-09-25
**Date:** 2026-09-25

---

### 64. autobattler-reward-legibility

**Q:** Should the reward and grade follow autobattler conventions, as game-feel-developer advised?
**A:** Yes. The player acts before the fight (party, directives, limited guidance); the fight runs by itself (GDD line 50, "You do not command heroes"). So a reward goal must be visible before or during the fight, and the result screen must state what earned or lost it. Today neither holds: no screen shows the pace goal, and the "Speed bonus" line appears only when earned (`EconomyService.gd:161`).
**Source:** Jeff, agreeing with game-feel-developer's report, 2026-09-25
**Date:** 2026-09-25

---

### 65. screenshot-script-in-repo

**Q:** UI work in the cloud container cannot be seen in play. Where does the screenshot script live?
**A:** In `scripts/`, committed to the repo, so every later UI story can use it. The script runs Godot on a virtual screen (`xvfb-run`, `--rendering-driver opengl3`) and saves a PNG of a screen. The ui-ux-designer builds it in the pace-reward story, phase 4.
**Source:** Jeff, 2026-09-25 (option A)
**Date:** 2026-09-25

---

### 66. emotion-display-ten-statuses

**Q:** Which emotion vocabulary does the player see?
**A:** The ten `emotional_status` values: radiant, whole, grounded, uncertain, hesitant, burdened, pressed, strained, fraying, hollow (`ui/components/EmotionPresentation.gd`). The morale tiers (inspired, steady, shaken, broken) are simulation data and are not shown. The docs follow the code.
**Source:** Jeff, 2026-10-02
**Date:** 2026-10-02

---

### 67. responsive-values-central-controller

**Q:** May `ui/` scripts set responsive layout values?
**A:** Yes. A script may set profile values such as columns, margins, wrap widths and sizes. The values come from `ui/components/ResponsiveLayoutController.gd`, so the calculation stays in one place.
**Source:** Jeff, 2026-10-02
**Date:** 2026-10-02

---

### 68. design-system-canonical-file

**Q:** Which file is the canonical design-system document?
**A:** `docs/Living_Grove_Design_System.md`. It is still in progress and may change. Docs link to this file, not to the "Complete Guide" file.
**Source:** Jeff, 2026-10-02
**Date:** 2026-10-02

---

### 69. backlog-superseded-rows-stay

**Q:** What happens to Superseded rows in the backlog CSV, and does the CSV get a Done status?
**A:** Superseded rows stay, because they hold relevant information. The CSV gets no Done status. A reader filters `Status != Superseded` for the current story and checks Notion when status matters.
**Source:** Jeff, 2026-10-02
**Date:** 2026-10-02

---

### 70. touch-target-48-logical-units

**Q:** What is the minimum touch target size?
**A:** 48×48 logical units. `docs/art-direction.md` is corrected to match `AGENTS.md`.
**Source:** Jeff, 2026-10-02
**Date:** 2026-10-02

---

### 71. approot-dispatch-host

**Q:** May `AppRoot.gd` call `FlowRuntime.dispatch()`?
**A:** Yes. `AppRoot.gd` is the UI host. Screens emit `action_requested`, and `AppRoot.gd` dispatches it. No other file in `ui/` calls `dispatch()`. The code boundaries in `AGENTS.md` now say so.
**Source:** Jeff, 2026-10-02
**Date:** 2026-10-02

---

### 72. skills-home-in-repo

**Q:** Where does agent knowledge live, and which calling names do routing docs use?
**A:** The docs in `docs/skills/` are the home. Global skills in `~/.claude` and `~/.codex` are thin triggers that link to them. Routing text uses the Akan calling names only: Okofor, Aduro, Onyamesu, Okomfo, Kra-Soro, Sum-Okwanfo.
**Source:** Jeff, 2026-10-02
**Date:** 2026-10-02

---

### 73. renderer-gl-compatibility

**Q:** Which renderer does Echoes vNext use, given that it ships on mobile and desktop?
**A:** GL Compatibility. Godot's docs describe it as the renderer with the widest hardware reach, and as usually good enough for 2D. The Mobile renderer needs Vulkan, Direct3D 12 or Metal. `project.godot` said `mobile` while `config/features`, `CLAUDE.md`, the `technical-artist` agent and `scripts/screenshot.gd` all assumed Compatibility; it now says `gl_compatibility`.
**Source:** Jeff, 2026-10-01
**Date:** 2026-10-01

---

### 74. camera-unify-on-real-camera2d

**Q:** Follow-up #15 (camera doesn't handle large GUIDE_SPIRIT/PURSUE boards) grew into "camera should be similar across Combat, Stage Exploration, and Sanctum" — build one shared camera component, or keep three separately-tuned implementations?
**A:** One shared `Camera2D`-based controller (`ui/shared/BoardCamera.gd`) all three screens wire into. Sanctum already has a real `Camera2D`; Combat and Stage currently fake a camera by moving board nodes directly — both migrate onto the shared real-`Camera2D` approach. "Faking it is probably what got us drifting."
**Source:** Jeff, 2026-09-29
**Date:** 2026-09-29

---

### 75. camera-universal-selection-lock

**Q:** Should camera follow stay tied to objective-specific flags (`is_quarry` for PURSUE, `is_spirit` for GUIDE_SPIRIT), or become a general player-driven mechanism?
**A:** General: tapping any selectable thing — echo, spirit, enemy, shrine/objective structure, or an echo's card — zooms and locks the camera onto it, across Combat, Stage, and Sanctum, in every Combat objective mode (no mode-gating). Sanctum already implements the pattern (`SanctumShell._try_open_echo_detail_at_viewport_point_from_hit` → `set_featured_occupant` → camera focus-zoom, which can also open the echo-detail menu) and is the reference precedent. Opening a detail menu on selection is a Sanctum-only behavior for now — may extend to Combat/Stage later, out of scope for this pass. Echoes/enemies/spirits/structures are already unified in the same `actors` array with a `grid_pos` (`is_structure`/`is_spirit`/`is_quarry` flags), so one tap-to-select mechanism covers every selectable type without special-casing.
**Source:** Jeff, 2026-09-29
**Date:** 2026-09-29

---

### 76. camera-default-is-free

**Q:** When nothing is selected (fresh encounter/screen entry, or after tapping empty board space), what should the camera default to — follow the party centroid, or sit free?
**A:** `FREE` (manual pan/zoom only, no auto-follow) is the default in both cases. Party-centroid follow (`FOLLOW_PARTY`) still exists as a mode (e.g. Combat's recenter button, Stage's always-on travel-follow) but is never the passive default when nothing is selected.
**Source:** Jeff, 2026-09-29
**Date:** 2026-09-29

---

### 77. camera-card-select-scope

**Q:** The only tappable echo-card component (`EchoCardItem`) lives in `RealmShell.gd`'s shared echo bar, used by both Combat and Stage (Sanctum has no card UI). Should card-tap-to-select apply to both screens, or Combat only, given Stage's board shows just one party token?
**A:** Both Combat and Stage. On Stage this resolves to the same single-party-token position `FOLLOW_PARTY` would give, but the lock semantics (and any future feel treatment) should exist there too, not just where there's a visually distinct target to follow.
**Source:** Jeff, 2026-09-29
**Date:** 2026-09-29

---

### 78. camera-locked-actor-death-follows-party

**Q:** What does a locked camera do when its target dies?
**A:** It follows the party centroid (`follow_party()`). It does not go `FREE` and does not stay on the dead actor. This applies to every screen that uses the shared `BoardCamera`. A dead actor cannot be locked: a board tap, an echo card or an initiative row for it does nothing (Jeff confirmed 2026-10-03; decisions.md #84).
**Source:** Jeff, 2026-10-02 (fallback); assumption by the orchestrator
**Date:** 2026-10-02

---

### 79. board-wheel-zoom-rule

**Q:** When does a mouse wheel zoom a board camera?
**A:** Only when the pointer is over open board. A scrolling panel keeps the wheel. A wheel event's `factor` scales the step (pow(step, factor)). A `factor` of 0 or less counts as one ordinary notch. One notch is 1.1x. The zoom eases toward a target over frames; a pinch is immediate (Jeff confirmed 2026-10-03; decisions.md #85).
**Source:** Jeff, 2026-10-02 (wheel zoom approved for Combat); design by the orchestrator
**Date:** 2026-10-02

---

### 80. board-drag-pans-one-to-one

**Q:** How fast does a drag pan a board camera?
**A:** 1:1 on every board camera: Sanctum, Combat and Stage. This covers mouse drag, finger drag and Space+drag. The world point under the pointer stays under the pointer. A trackpad two-finger pan (`InputEventPanGesture`) keeps the faster `_PAN_SPEED` of 2.5x.
**Source:** Jeff, 2026-10-03
**Date:** 2026-10-03

---

### 81. directive-is-data-only-to-add

**Q:** How must a future Directive (a third stance) be added?
**A:** As one data entry plus tests, with no change to `core/` logic. No Directive id literal and no substring match on a Directive id may appear in `core/` logic, the picker lists or the save repair. Every list reads the registry (`DirectiveService.available_ids(directives_cfg)`; the instance method `get_available_directives()` delegates to it). A test-only synthetic third Directive must pass through every consumer, and a grep test blocks id literals. Unlock stays `unlock_condition: "always"`; unlock rules are designed with the first new Directive in V2-DIRECTIVE-003. Press the Path and Hold the Circle need more design and are not part of V2-DIRECTIVE-002.
**Source:** Jeff, 2026-10-10 (V2-DIRECTIVE-002 planning; decisions.md D-06, D-14)
**Date:** 2026-10-10

---

### 82. directive-profile-inputs

**Q:** Which Echo inputs may change how a Directive plays out?
**A:** Calling family, the ten virtue domains (only through the implemented identity state, never as a new direct multiplier layer), Standing/maturity band and Judgment, fear and morale. Bonds act as an interrupt only (rescue or abandon). Vows wait for V2-VOW-002. Equipment waits for V2-ITEM-003. Contrast is required at every Standing; higher Standing widens reinterpretation, never obedience.
**Source:** Jeff, 2026-10-10 (V2-DIRECTIVE-002 planning; decisions.md D-03, D-08)
**Date:** 2026-10-10
**Amended 2026-10-13:** D-26 amends this entry: stage Judgment includes bond support (bonds are not an interrupt only); the bond interrupt is V2-BOND-004 (D-25).
**Amended 2026-12-22:** Faith in the Keeper is also an input, but only at its two extremes. An Echo with lost faith gives the Directive less weight and says why. An Echo with blind faith gives less weight to their own Calling, and their Judgment is weaker. Between the extremes, faith does not change how a Directive plays out. Designed in V2-EMOTION-003, not built yet.

---

### 83. tunables-live-in-config

**Q:** Where do tunable values live, for example the fear threshold 60 for a reactive bid or the 0.5 s stage walk time?
**A:** In `data/balance.json`, not hard-coded in `core/` or `ui/`, unless there is a documented reason (for example a contract floor that code and the movement contract must share). A story that touches code with a hard-coded tunable lists it and either moves it to config or states why it stays. Jeff: "I would rather not have hardcoded values whenever possible. These should live in config unless there is a good reason for having them hardcoded."
**Source:** Jeff, 2026-10-11 (V2-DIRECTIVE-002 design question Q10; decisions.md D-33)
**Date:** 2026-10-11

---

### 84. ekwan-only-from-stage-objectives

**Q:** Where does Ekwan come from?
**A:** Only from stage objectives. Each objective type pays its own Ekwan amount (`data.rewards.objective_ekwan`). Only COMPLETED objectives count. The replay factor and the realm scale apply. A fight pays no Ekwan, and no payout row carries `currency: ekwan`. Revisit when the Working GDD sets the early Ekwan cadence (GDD §19.10, §21.1 leave it open).
**Source:** Jeff, 2026-10-20 (V2-ECONOMY-004; decisions.md D-05, D-06, D-16, D-28, D-32)
**Date:** 2026-10-20

---

### 85. permadeath-connection-points

**Q:** Does V2-ECONOMY-004 build permadeath, and what must the permadeath story change?
**A:** No. Jeff chose to build the reward system so it connects to permadeath later. The permadeath story changes these places: `ActiveStageService.lost_echo_names_with` (the stage death record), `SummonService.living_count` (the summon price counts living Echoes), and the `echo_id = roster.size() + 1` scheme in three places (ids repeat once Echoes leave the roster). A note is on Notion story V2-INFRA-005.
**Source:** Jeff, 2026-10-22 (V2-ECONOMY-004; decisions.md D-66, D-67, D-81, D-92, D-101)
**Date:** 2026-10-22

---

## #86 — Player word rules: no "home", no "stage" (2026-10-26)

**Q:** Which words may player-facing text use for the Sanctum, a level and a reward that is not carried?
**A:** Never "home": the Sanctum is a village or community, not a building, so say "Sanctum" or another word. Never "stage": "stage" is internal game language, so say "path". A reward that an early exit does not carry is "lost". The rules apply to ALL player-facing text in the game (buttons, labels, tooltips, headers, snapshot labels from the core), not only to one story. They do not apply to internal ids, keys, constants, file names or code comments. Story-voice lines (Keeper intro) are checked case by case with Jeff. New text must follow the rules; old text is reworded under follow-up 47.
**Source:** Jeff, 2026-10-26 (V2-ECONOMY-004; decisions.md D-107, D-111, D-112)
**Date:** 2026-10-26

---

## #87 — All earnings on a path are gathered, then settled or banked (2026-10-26)

**Q:** When does the party receive what it earns on a path (objectives, encounters, other sources)?
**A:** Everything earned on a path is gathered in the packs: currency (Ase, Ekwan) from objectives, from encounters and from any other source, and later also items found in encounters or on the path. The party receives it in one of two ways. (1) Early leave: the seeded roll settles the packs (nothing, some or everything, D-104 to D-106); what the roll does not carry is lost. (2) Finishing the path: the packs are banked in full, minus what an earlier leave already settled. A new earning source must add to the packs and must not pay directly into the balance. Build the packs as one list of earnings by source, so a new source adds a row and no new payout path.
**Source:** Jeff, 2026-10-26 (V2-ECONOMY-004; decisions.md D-104 to D-106, D-113, D-114)
**Date:** 2026-10-26

---

## #88 — No save compatibility work while the game is not live (2026-11-06)

**Q:** Must new work keep old saves loading (repairs, bridges, additive-only schema)?
**A:** No. The game is not live. Jeff makes a new save when the save shape changes. Do not write save repairs, bridges or migrations for old saves, and do not keep old saves in mind. This holds for all work until Jeff says a full 1.0 version is live with players. It overrides the "additive-only" and repair parts of `AGENTS.md` for the time being. Determinism, the save choke point (`SaveService`) and the rule that UI never reads the save stay in force. A schema change may rename or remove fields without a bridge. Where a story already built a repair for its own new block, leave it as is unless Jeff asks to remove it.
**Source:** Jeff, 2026-11-06 (V2-ITEM-001, decisions.md D-37)
**Date:** 2026-11-06

---

## #89 — Player-facing copy: Jeff approves every line (2026-11-08)

**Q:** May placeholder text be shown in the game as if it were final?
**A:** No. Jeff approves every single player-facing line. An agent proposes wording and marks it as a proposal. Text marked placeholder in the code is still shown to a player and then reads as final, so the work is not done until Jeff approves the lines. Approved lines carry an `APPROVED (Jeff <date>)` marker in the code and sit in a fixture with a test that fails when an approved line changes without a new approval. Jeff's marked-up file is the source of the wording. This applies to all stories, not only to V2-ITEM-001a.
**Source:** Jeff, 2026-11-08 (V2-ITEM-001a; decisions.md D-49, D-51)
**Date:** 2026-11-08

---

## #90 — Proposals go in the chat, in full (2026-11-09)

**Q:** Where does an agent put a proposal (options, numbers, a design) that Jeff must decide on?
**A:** In the chat, in full, before Jeff is asked to decide. Not only in a file. Jeff: "Please reduce random files and enter proposals also in chat rather than in files. It creates a disjointed way of working because files are not presented to me, I need to search for them, then I get asked about things that I have not read yet." Never ask Jeff to decide on content he has not read in the chat. Create a file only if Jeff asks or a project record needs it (`decisions.md`, handoff, `ANSWERS.md`), and show the content in the chat first. Subagent briefs say: put the full proposal in the reply; a file is optional. The main chat shows Jeff the full proposal, not a summary or a path. This holds for all projects and all agents.
**Source:** Jeff, 2026-11-09 (V2-ECONOMY-004 Part B design round)
**Date:** 2026-11-09

---

## #91 — Echo decisions follow one readable pattern (2026-11-10)

**Q:** How must a new system that makes a decision for an Echo (for example, choosing items at pickup) be designed?
**A:** It combines several Echo elements, never one. The elements are Standing, emotion, vectors, Calling, stats and the fight state. It follows the same pattern as the existing Echo decisions in combat, movement and behavior, and it reuses their readings. The player must be able to read the pattern across many choices and learn who each Echo is. Seeded chance may break ties or add small variance, but must not make a choice look random. A design that breaks this needs Jeff's approval first. Jeff: "I want these systems to mostly work similarly so the choices make sense and can be read as patterns by the player. This way they can learn about the echoes."
**Source:** Jeff, 2026-11-10 (V2-ITEM-001b design round)
**Date:** 2026-11-10

---

## #92 — Design starts with research on comparable games (2026-11-10)

**Q:** What must a design round for an element, system or UI contain before the options are shown?
**A:** A research step on how comparable games handle the same moment. Jeff names XCOM, Gears Tactics, Tomodachi Life and Tomodachi Friends as the spiritual and conceptual references of the game. Each design brief names this step. The research gives sources with an evidence level, extracted patterns, pitfalls, and what each pattern means for Echoes. The options follow from the patterns. The research is shown in the chat (ANSWERS #90). It guides the design and does not replace the GDD. The GDD stays the only design authority. Jeff: "I would like to include this kind of research always. It would center and guide the design of elements, systems and UI more."
**Source:** Jeff, 2026-11-10 (V2-ITEM-001b design round)
**Date:** 2026-11-10

---

## #93 — The Sanctum pulse runs in real time and per completed Realm (2026-12-10)

**Q:** Does the Sanctum pulse (V2-SANCTUM-004) run in real time, only per completed Realm, or both?
**A:** Both. The pulse is the Sanctum's shared house-condition clock. Sanctum events, institutions and other house systems need it while the player is in the game, so it cannot run only when a Realm ends. A real-time tick and a Realm-complete tick both call the same pulse service. Each tick uses its own trigger token. The core never reads the clock: the caller passes the time in. Every pulse tick rebuilds the Sanctum snapshot, so the screen never shows stale values. Jeff: "The pulse is sanctum related and should run real time. Sanctum pulse is needed for sanctum events and other institutions and other things. It can't be just on real completion."
**Open (Jeff decides, not yet answered):** the real-time interval; whether the tick runs during a stage or a fight; whether Thread aging runs on the real-time tick or only on the Realm tick.
**Source:** Jeff, 2026-12-10 (stale Sanctum emotion chips, bank timer path)
**Date:** 2026-12-10

---

---

## #94 — One bond system for all callers (2026-12-11)

**Q:** How must bond logic be built across Sanctum, stage and combat?
**A:** As one bond system. It tracks the bonds between Echoes and supplies outcomes, data and information to every caller. It is the same system in the Sanctum, on the path and in combat. A caller names a situation and gets an outcome it can act on (for example, the stage asks who is connected, and the rite asks what the fallout of an action is). No caller keeps its own bond rules, thresholds or effect tables. All existing callers move to it, not only new ones. Jeff: "an overarching system that keeps track of the bonds between echoes and supplies outcome, data, information for callers that they can act upon."
**Source:** Jeff, 2026-12-11 (V2-BOND-004 design round; decisions.md D-02)
**Date:** 2026-12-11

## #95 — Agents never run test suites; the main chat runs them (2026-12-21)

**Q:** Who runs the test suites?
**A:** The main chat runs every suite. A subagent never runs a suite, not even a short named one. A subagent builds the change and its tests, and reads code. It may not start Godot for tests. The main chat runs the suites, reads the raw output, and sends the result back if the agent needs it. This replaces the earlier "agents may run named suites under 2 minutes" practice. Jeff: "You should be running all suites. Agents are not allowed to run suites."
**Source:** Jeff, 2026-12-21 (V2-BOND-004 D3c-1)
**Date:** 2026-12-21
**Changed by:** #98. The main chat no longer runs suites on the Mac. Agents still never run suites.

---

## #96 — Completed Realms are locked while another Realm is active (2026-12-25)

**Q:** Can the player replay a completed Realm while another Realm is active?
**A:** No. One Realm is active at a time. While a Realm is active, every other Realm on Realm Select shows "Locked" and does not open, completed Realms included. When the active Realm is completed, the completed Realms open again for replay. The rule is in `RealmService.compute_runtime_locks`; the card and `flow.select_realm` both read it.
**Source:** Jeff, 2026-12-25 (pull request 158; Working GDD "One Realm is active at a time")
**Date:** 2026-12-25

---

## #97 — One lasting health value per Echo, and all Echoes fallen is a loss (2026-12-29)

**Q:** How does Echo health work across fights, paths and the Sanctum?
**A:** Each Echo has one health value. It lasts across fights and paths, and it heals over time in the Sanctum, with the game open or closed. Every health bar shows this real value. A fallen Echo keeps 10% health and is Out until the Sanctum. When every Echo in the fight has fallen at the end of a round, the fight is a loss, also when the goal was reached in that round.
**Source:** Jeff, 2026-12 (V2-PROG-017 decisions.md D-01 to D-18, D-29)
**Date:** 2026-12-29

---

## #98 — Test suites run in the cloud, never on Jeff's Mac (2026-12-29)

**Q:** Where do the test suites run?
**A:** In the cloud, on GitHub CI. Nobody starts a suite on Jeff's Mac: not the main chat, not an agent, not a short named suite. Threads may push their own work branches for cloud tests without a new yes. A push to `main`, a merge, a new pull request and a new recorded value still need Jeff's yes. The compile check, `--import` and playtest preparation stay local. Jeff: "Do not use my computer for suites anymore. Run suites in the cloud from now on."
**Source:** Jeff, 2026-12-29 (V2-PROG-017)
**Date:** 2026-12-29

---
