# Echoes vNext — Lessons Learned

A living log of corrected behaviours and validated patterns. Updated after any correction from Jeff.
Reviewed at the start of each session.

**Format per entry:**
- **Rule:** what to do / not do
- **Why:** reason Jeff gave or incident that caused the correction
- **How to apply:** when this triggers
- **Mistake count:** running total

---

## Lessons (most recent first)

### 51 — Check what CI checks before the first push: the shard map, exact file names, and the callers of a changed function

**Rule:** Before you push a branch, run `bash scripts/check-shard-map.sh`. Check that each `res://` path has the exact letter case of the file in git. After a change in a snapshot builder, run each suite that calls that builder, not only the suites of the feature.
**Why:** V2-BOND-004 Phase D (pull request 154). CI failed two times. First, six new suites were not in the shard map, so CI ran no test. Then a test loaded `AppRoot.tscn`, but the file is `Approot.tscn`; macOS ignores the case and Linux does not. In the same run, two `skill_loadout` tests failed because a new line in `FlowStageMapState` needed a real `ConfigService`.
**How to apply:**
- A new suite: add it to `scripts/test-shard-map.sh` in the same commit.
- A changed `build_snapshot`: `git grep` the class name in `tests/` and run each suite found.
**Mistake count:** 3 (shard map, letter case, caller suite)

---

### 50 — Confirm which element a comment means, with a picture, before you build

**Rule:** If a comment of Jeff can mean two elements, show a picture that marks the element, and confirm it. Then build.
**Why:** Jeff, 2026-12-23 (V2-BOND-004 D-178): "You misinterperted my comments. I meant the stop icon on the echo card not the party." The main chat had enlarged the icon of the party card, and the work was reverted.
**How to apply:** Name the element by its place on the screen ("the icon at the bottom left of the Echo's own card"). Mark it in a real screenshot.
**Mistake count:** 1

---

### 49 — A choice must be easy to read: name, reason, consequence, then two equal buttons

**Rule:** A choice bar uses few text sizes and no decoration that needs an explanation. Each button has a title and ONE line of costs in words. Both buttons have the same size and build.
**Why:** Jeff, 2026-12-23 (V2-BOND-004 D-179, D-180), on a bar with icons, arrows and several text sizes: "It is clearer but it is a mess of sizes and information." He chose the layout with words only.
**How to apply:** Show 2 or 3 layouts to Jeff as real renders before the build. Count the text sizes and the icons. Remove each one that does not help the choice.
**Mistake count:** 1

---

### 48 — Each effect needs a cause that the player can see, and Jeff must see it as the player does before he approves it

**Rule:** Health, morale, fear and bonds change only when something on the screen explains the change. When you ask Jeff to approve a cost or an effect, say in plain words what the player will see. A row in a number table is not enough.
**Why:** V2-BOND-004 D-152 (2026-12-22). A rescue cost about 3% of max health. The cost was in D-18, D-38 and mockup v4, but Jeff did not know it. In the video he saw an Echo lose health with no hazard near it: "I do not know why that was added." The rule was removed from the code, the screens and the tests.
**How to apply:**
- In a proposal, write one sentence for each effect: "The player presses X and sees Y."
- Before a build, ask for each effect: what on the screen causes it? If there is no answer, ask Jeff.
**Mistake count:** 1

---

### 47 — Share one component whenever possible; copy only when Jeff says so

**Rule:** When two screens need the same UI block, build or extract ONE shared component and use it in both. Do not copy a block into a second scene. Copy only when Jeff says so.
**Why:** Jeff, 2026-11-22 (V2-ITEM-001b U7): "Whenever possible I like to share a component unless I state otherwise." The builder proposed a copied scene of the 001a item detail block. Jeff chose a shared component. A copy means every later look or text change must be made in two places.
**How to apply:**
- Before you write a UI brief or a proposal, grep for an existing block that does the same job. Name it and plan to reuse or extract it.
- Extraction may touch a built screen. The built screen keeps its look, node names, text and tests. Re-run the suites of both users. Add a test that both users build from the same component.
- If the extraction forces a visible change in the built screen, stop and ask Jeff.
- Do not offer "copy" as the default option. Offer it only with the cost named, as the alternative.
**Mistake count:** 1 (U7 proposal defaulted to a copy)

---

### 46 — A green suite proved nothing in these cases; a deliberate rule break found each one

**Rule:** For every rule a story adds, break the rule on purpose in the code (a mutation), run the suite, and expect a red test. If the suite stays green, the rule has no test. Add the test, then restore the code and compare it with `cmp`.
**Why:** V2-ITEM-001a QA (removed reports: `git show 11d566f:docs/stories/v2-item-001/<file name>`). `step7-qa-report-2.md` F2-04 and F2-05: the draw order counted stacks of all types, and the debug fallback ignored reserved slots; all 134 tests passed in both cases. `step7-qa-report-3.md` F3-01 (High): the pack held more entries than its size; mutation M9 passed, and probes P10 and P11 found it. `step10-qa-report.md` F11-02: the refusal line with the button name in front, and `Count: 1 piece`, passed all 41 tests (mutations R1 and R4).
**How to apply:** In the build report, list each new rule with the mutation that breaks it and the test that goes red. A rule with no red test is a finding. Do not accept a green `Tests:` line as proof of a rule.
**Mistake count:** 4 (F2-04, F2-05, F3-01, F11-02)

---

### 45 — Run a long suite through the tool's own background mode, not a process started by hand

**Rule:** For a run that can take more than 2 minutes, use the Bash tool with `run_in_background` and the `timeout` and `alarm` that AGENTS.md gives. Do not start the process with `&`, `nohup` or `setsid` inside a command and walk away.
**Why:** V2-ITEM-001a. The main chat reported that a sharded run started by hand in the background was killed within about a minute, on 2026-11-07 and again on 2026-11-08. No log of the killed runs is in the repo; the long-run rule is in `CLAUDE.md`, section "Long runs: you run them".
**How to apply:** The main chat starts the run in the tool's background mode, waits to be woken, and reads the raw `Tests:` and `COMBINED:` lines. A subagent never starts it; the subagent ends its turn with a RUN REQUEST (AGENTS.md).
**Mistake count:** 2

---

### 44 — Text marked placeholder in the code still shows in the game and reads as final; Jeff approves every line

**Rule:** An agent proposes player-facing wording, marks it as a proposal, and stops. Jeff writes or approves every line. Do not ship a screen whose text still says `PLACEHOLDER` in the code.
**Why:** V2-ITEM-001a. The item screens showed `PLACEHOLDER` strings to the player in the play test, and they read as final. Jeff set the rule (ANSWERS #89; `decisions.md` D-49 and D-51). His marked-up file `copy-approval-jeff.md` is now the source of the wording.
**How to apply:** Put every line in one text file. Mark approved lines `# APPROVED (Jeff <date>)`. Keep the approved text in a fixture with a test that fails when a line changes without a new approval (`tests/fixtures/ItemUiApprovedCopy.json`; CONVENTIONS.md, last section).
**Mistake count:** 1

---

### Calling expression starts in the Echo and follows the action

**Rule:** Anchor a Calling signature to the animated body, then let a small emission follow the actual strike, step, brace or support delivery.
**Why:** Jeffrey rejected the large floor-drawn Calling options because they felt separate from the Echoes and obscured the battlefield.
**How to apply:** Replace platforms, rails and board-sized ornaments with bounded body-local material motion. Use current animated emission points, protect initials and HP, and keep step accents at actual contacts rather than drawing a route. Cultural research informs material and construction; it does not justify unrelated shapes or invented symbol meanings.
**Mistake count:** 1

### Calling signatures must read beyond material accents

**Rule:** Give a Calling contribution a brief, recognisable shape and motion while preserving the ordinary action underneath it.
**Why:** Jeffrey could not distinguish the Calling studies from ordinary actions through doubled print marks and brass accents alone.
**How to apply:** Compare each proposal against the same ordinary action without its signature. Distinguish alternatives through construction and timing, not colour alone; never infer a Calling contribution from the actor's identity or attach the signature to every action. Research comparable games and label original craft-inspired proposals separately from documented cultural symbols.
**Mistake count:** 1

### Support needs visible delivery and reception

**Rule:** Let the world effect identify a known source, recipient and consequence before the player reads the action line.
**Why:** Jeffrey could not identify support or Anchor Presence from the small token bounce and Observer text.
**How to apply:** Apply the same visual-first standard across the full study, not only the examples named in feedback. For a supplied source relationship, show a brief directed delivery followed by the recipient's distinct response. Distinguish self-resistance from an ally's protective presence; keep hidden sources unclaimed and avoid permanent links, new gameplay effects or HUD redesign. Calling expression may use a distinct researched material and motion language without implying a new passive mechanic.
**Mistake count:** 1

### Reuse approved combat UI and name visible consequences

**Rule:** Preserve the approved HUD composition in later studies. Use familiar action phrases that name the target, and identify a support recipient through its existing row and visible reaction.
**Why:** Jeffrey found the trait study's rebuilt HUD inconsistent and its internal action labels unclear about who gave or received support.
**How to apply:** Reuse the approved UI rather than approximating it. Replace labels such as “Melee resolved” with “Kills Wanderer”; acknowledge a confirmed recipient change without inventing a hidden trait source or marking an unchanged witness as unaffected. Change layout only when requested.
**Mistake count:** 1

### Guidance slowdown belongs in the world

**Rule:** Signal temporary aiming slowdown through existing environmental motion, not a text label or status.
**Why:** Jeffrey selected slowed aiming and explicitly requested an in-world cue.
**How to apply:** Let the same ambient particles and peripheral foliage slow with the actors and recover when guidance closes. Keep them below actors/HP/targeting, with no cast burst, buff aura or invented cultural time symbol.
**Mistake count:** 1

### Guidance selection needs its own purpose and clear commitment

**Rule:** Give every guidance option its own meaningful response/action example, with one short purpose sentence and the current targeting step.
**Why:** Jeffrey requested all options in action, simpler explanations, and a fresh selection/confirmation study; a shared Regroup handler cannot stand in for different guidance purposes.
**How to apply:** Begin manual aiming without a preselected subject, separate preview from confirmation, and verify that the actual action supports its reason. Compare Live, automatic slowdown and pause explicitly as studies; do not silently change the GDD's timing contract.
**Mistake count:** 1

### Remove conflicting layout rules when compacting HUD rows

**Rule:** Check all action-specific selectors when changing a shared row grid; remove conflicting placement rules instead of relying on a weaker override.
**Why:** The compact combat row still placed active attack/guard results in an implicit third grid row because older, more specific selectors won, leaving a blank line under the name.
**How to apply:** Verify current and selected results for every action type use the intended second row, with no implicit spacer track.
**Mistake count:** 1

### Compare combat HUD alternatives in motion

**Rule:** Make HUD comparisons visible in motion, with separate hands-on Play and authored Watch modes when interaction is being reviewed.
**Why:** Jeffrey found A and B indistinguishable when their difference depended on accumulated action results that the initial view did not show.
**How to apply:** Autoplay only the explicit Watch example and preserve its shared comparison clock. When Jeffrey asks to play at his own pace, default to manual guidance input, keep mode/speed changes in place, and never auto-confirm, loop or reset that Play session; retain prebattle and reduced-motion inspection separately.
**Mistake count:** 1

### Combat UI polish can change information ownership

**Rule:** Use a full-viewport combat board with floating UI when requested, and give each persistent actor fact one display owner.
**Why:** Jeffrey found the journey mockup too panel-heavy and saw repeated actor names and health across the board, initiative and party cards. He explicitly allowed these passes to improve the existing composition.
**How to apply:** Use one merged turn-order/party list, keep the field beneath all HUD elements, and use local damage feedback instead of repeating persistent party HP. Treat current source architecture as evidence of available data, not a requirement to reproduce its layout; preserve game rules and label the composition as a proposal.
**Mistake count:** 1

### Keep combat speed and navigation directly visible

**Rule:** Use a compact visible speed group and a direct Back button in the combat UI proposal.
**Why:** Jeffrey rejected the speed dropdown and triple-dot navigation menu in the full-field mockup.
**How to apply:** Reduce duplicated information and panel footprint without hiding these controls behind menus. Preserve the full-field board and unified actor list.
**Mistake count:** 1

### Account for current functionality before simplifying UI

**Rule:** Trace each current sidebar field and interaction, then mark it retained, moved or omitted with a reason in the new mockup.
**Why:** Jeffrey missed the per-actor action results after the combat UI was simplified and requested a floating sidebar.
**How to apply:** Keep resolved actions separate from emotion; include cumulative round results, stop-short settlement timing, dead rows and camera selection. Reduce duplication without silently removing meaningful feedback.
**Mistake count:** 1

### Use one health location for all combat factions

**Rule:** In the combat journey proposal, show HP above every eligible actor and remove HP from the sidebar.
**Why:** Jeffrey found it inconsistent to show Echo health in the roster but enemy health on the board.
**How to apply:** Use the same bar, value and signed-change treatment for Echoes, enemies, allies and spirits. Keep names, action results and emotion in the floating sidebar; invulnerable objects still omit HP.
**Mistake count:** 1

### Resolve needs a complete screen preview

**Rule:** Objective mockups must hand off to a credible Resolve screen, with outcome, earnings, Echo changes, conditional vows and valid navigation; a small result notice is insufficient.
**Why:** Jeffrey requested proper animated Resolve previews, grounded in the compact payout reference and current game, with an improvement rather than a copy.
**How to apply:** Read the reference's decisions and current Resolve fields/actions first. Preserve compact earnings, visible Echoes/vows, optional explanations and a fixed footer; improve transition and reveal timing without duplicating rewards or inventing payout/navigation rules.
**Mistake count:** 1

### 43 — A guard that reads process-wide state needs a proof that it can fail, in the mode you rely on

**Rule:** Before you trust a green `movement_fallback` (or any guard that reads a process-wide ledger), induce one real violation and watch the guard fail. Do this in the run mode you rely on (serial, sharded, CI). Read what the guard clears or consumes before it reads.
**Why:** Test-speed work, 2026-10-18. The sharded run could not validate `movement_fallback`, because a shard saw only its own suites. When the ledgers of all shards were merged, 57 real fallbacks appeared (`combat_roundtrip`, `perceived_actor_kind_mismatch`, `guide_spirit_01`). The serial run never judged them: `behavior_char/legacy_selector_fallback_is_loud` clears the ledger at its start, so the serial guard judges only entries from suites registered after it (today `pending_result`). Jeff decided: the sharded verdict matches the serial verdict, and the hidden entries print as a warning.
**How to apply:** For a guard, find every `take_*`/clear call on its state (`grep take_legacy_selector_uses`). Induce a fallback in a suite registered AFTER the clearing test. An induced fallback in an earlier suite is ignored by the serial run too. Follow-up for Jeff: whether `behavior_char` should save and restore the ledger and not clear it.
**Mistake count:** 0 (found before it caused a wrong decision)

---

### 42 — Pack test shards by measured time, and expect a few tests to set the floor

**Rule:** Balance shards with measured per-suite times (`scripts/rebalance-shards.sh`), measured with one suite per process and as many processes as cores. Never balance by line count. Before you add shards, compute the floor: the longest suite.
**Why:** Test-speed work, 2026-10-18. Line-count shards ran 22m33s on 4 cores. Measured packing ran 17m40s, which is the floor: `reward` takes 1054 s because one test takes 991 s. Five tests take 2527 s of 3637 s total (69%). More shards or more cores cannot go below the floor. Only a cheaper slow test can.
**How to apply:** After any change that adds a slow test, run the one-suite-per-shard measurement (`SHARD_MAP_FILE`, `SHARD_JOBS`) and read the `TIMING_TEST` table. A test above 60 s needs an owner and a decision from Jeff. Times measured with more processes than cores are inflated, so compare them only with each other.
**Mistake count:** 0

---

### 41 — One reading per system: grep for the existing reading before a mechanic reads fear, morale or Judgment

**Rule:** Each game system has one definition. Fear and morale together are the emotional status (`EmotionStatusLean`, the larger of fear and base fear). Judgment, composure and exposure tolerance are one value each. Before a mechanic reads one of them, grep the code for the existing reading and use it. Check every design option against the GDD generation model: stages and boards are procedural by seed, so no authored arenas.
**Why:** V2-DIRECTIVE-002 phase D, D-84 and D-87, 2026-10-17. The first note for slices 5 to 7 took the larger of fear and low morale. The audit then found fear and morale read in seven ways in combat movement, and the chip used raw fear while the simulation used the larger of fear and base fear. Jeff: "This is 1 game." Seven readers were merged (D-89, D-91). An earlier option, authored arenas, went against the GDD and was withdrawn.
**How to apply:** Put an audit table in the design note: each place that reads the system, with keep, merge or conflict. Add no second reading. Style alignment and the action-layer fear factor still read raw values (follow-ups C6, C7). Leave them as named debt, not as a model.
**Mistake count:** 1

---

### 40 — A probe whose input is invalid proves nothing; check the action counts of an arm first

**Rule:** Before you read a probe result, check that the arm did what you meant. Print the count of the actions the arm should produce. A zero or a flood means the input was invalid.
**Why:** V2-DIRECTIVE-002 phase D, D-76, 2026-10-16. The fear 70 arms were reported as "the lean changes no move". Every Echo turn in those arms was `actor.refuse` (the refusal threshold is 65), so no movement was scored. The probe also set `fear_base` 70, outside the legal range 0 to 40. QA found it. Only two arms were valid.
**How to apply:** For each arm, print the count of the action the test needs (here: movement decisions) and the count of the action that voids it (refusals). Keep inputs inside the legal range of the config. State which arms are valid before you give a result.
**Mistake count:** 1

---

### 39 — A feature can be built, tested piece by piece and still be unwired

**Rule:** For every new input to a decision, add one test through the real decision path. Pure unit tests of the parts are not enough.
**Why:** V2-DIRECTIVE-002 phase D slice 7, D-91 B1, 2026-10-17. `MovementStyleService` accepted the multipliers and `BehaviorArbiter` computed them, but the style call dropped them. Unit tests of both parts passed. Final QA found it. A test through the real path (`movement_arbiter/style_growth_reaches_movement_style_through_actor_state_machine`) closed it.
**How to apply:** In the plan, list the entry point of the decision (here `ActorStateMachine`, then the arbiter). Write one test that changes the new input there and asserts the decision changes. Add it in the same slice as the feature.
**Mistake count:** 1

---

### 38 — A feature that fires rarely needs a measured rate, not a passing test

**Rule:** When a feature is meant to fire for the player (here: the game names the Echo that decided an Advance), measure how often it fires in real runs before you call it done. Do this before you tune it. Check that a tuning lever can move the output before you run a large matrix of variants.
**Why:** V2-DIRECTIVE-002 B+C, D-60 and D-65, 2026-10-14 and 2026-10-15. Every test passed. In Jeff's play, 0 of 606 Advances named an Echo. The later matrix of 4 bend variants over 40 slices gave the same named share for every variant: the category bend changed no pool pick (`bend_changed` = 0). Naming followed party state only. Then 137 of 266 proposed names (52%) were dropped by `confirm_walk`.
**How to apply:** Put a rate probe in the story plan for any feature that depends on a rare condition. Report the rate with the count of runs. Before a variant matrix, run one small slice that shows the lever changes the output. If it does not, stop and report that, not the matrix.
**Mistake count:** 1

---

### 37 — Ask every ASSUMED line that changes what Jeff sees or feels, before the next step

**Rule:** The orchestrator turns each `ASSUMED` line that changes what Jeff sees or feels into a question. It asks before the next step. A timing that blocks input is stated as "blocks clicks for X seconds" and compared with today's value.
**Why:** V2-DIRECTIVE-002 B+C, D-60, 2026-10-14. The builders stated their assumptions, as their role says. The orchestrator did not ask Jeff and called the click lock a gain. The Advance button was off about 975 ms after a press (about 240 ms before). At a 0.5 s click rhythm, 22 of 49 clicks were ignored.
**How to apply:** Read every OPEN block line by line. Sort the `ASSUMED` lines into "changes the player view or feel" and "internal". Ask the first group through Jeff before you dispatch the next step. Never summarise a delay as a gain.
**Mistake count:** 1

---

### 36 — Check a UI build against the approved mockup and the decisions list before you show it

**Rule:** Every UI brief carries a checklist taken from the approved mockup and the decisions list. Every UI step ends with a screenshot of the build next to the mockup. Jeff approves it before the commit.
**Why:** V2-DIRECTIVE-002 B+C, D-60 to D-63, 2026-10-14 and 2026-10-15. The first build left the chip far from the cards (it was off screen with 4 or 5 Echoes), opened the why card at the top left, and could not show commitment in the step row. The old Advance button and Echo band were left out of the brief (D-41). The stop glyph then sat in two places (card or chip), which Jeff found inconsistent (D-61). The party card was only approved after sheets in `mockups/v4/`.
**How to apply:** Before dispatching a UI step, list each mockup item and each related decision (D-41, D-42, D-59). Put the list in the brief. After the build, compare it with the mockup at 1280x720 and 1920x1080. Do not commit until Jeff approves the screenshot.
**Mistake count:** 1

---

### 35 — After you change a shared function signature, find every test fixture that calls it by duck typing

**Rule:** When a shared function gets a typed parameter, grep `tests/` for fixtures that fake the argument (a `Mock...` class, an inner class with no `extends`, a plain object with the same method). A typed parameter rejects a duck-typed fake. Then run the suite of every test file that references the changed symbol or the fixture. Choose the filters from that grep, not from memory.
**Why:** V2-DIRECTIVE-002, PR #106, 2026-10-11. A review fix made `ConfigService.get_directives_cfg(config_service: ConfigService)` typed, like its sibling. `MockStageConfig` in `StageObjectiveTests.gd` was a plain `RefCounted` with a `get_balance()` method. 13 filtered runs passed, because none included the `objective` suite. The full suite then showed 7 failures. Production was never affected; only the fixture was wrong.
**How to apply:** Fix the fixture so it mirrors production (`extends ConfigService`). Do not loosen the production type to suit a test. A full run lists every failure at once, so after one full run, re-run only the failing suites and their neighbours to prove the fix.
**Mistake count:** 1

---

### 34 — Run one full test mode, not two; when the serial run hits its alarm, raise the alarm and run it again

**Rule:** For the end-of-phase gate, run the full serial suite once. Do not switch to the sharded runner, and do not run both. If the serial run is killed by its alarm (exit code 142, no `Tests:` line), raise the alarm and run the same serial command again. Raising an alarm is allowed; lowering one is not.
**Why:** Jeff, 2026-10-11, on V2-DIRECTIVE-002 phase A. The serial run died at the 1500 s alarm because the suite now takes about 53 minutes. The orchestrator then started a sharded run as a "diagnostic" and proposed to run the serial suite after it. Jeff: both modes run the same suites, so running both repeats the work. The right move was one serial run with a higher alarm. The AGENTS.md alarm was stale (1500 s) and is now 3600 s.
**How to apply:** Check exit code and the `Tests:` line in the log file. Exit 142 means the alarm fired, not a failure and not a pass. Choose one full mode before you start. Sharded is a speed choice for iteration, not a second check. (Updated 2026-10-18: the sharded run now judges `movement_fallback` on the ledgers of all shards, with the serial verdict, so it is a full run too. Still choose one mode.) A killed run leaves no result; do not read it as a hang without evidence (compare start and end times).
**Mistake count:** 1

---

### 33 — Emotion changes need an actor beat; barks need spoken timing

**Rule:** Pair visible support or self-regulation outcomes with readable actor movement as well as the emotion chip; reveal barks progressively in the moment.
**Why:** Jeffrey found Feel Section C too dependent on emotion-bar options and asked for more visible Echo movement/action and typewriter speech.
**How to apply:** Give supplied source actions anticipation and commitment, and changed recipients a visible settle without inventing passive actions or healing. Keep unchanged outcomes quiet; drive progressive speech from the shared playback clock and show full text in rest/reduced motion.
**Mistake count:** 1

---

### 32 — Emotion feedback uses the shared Sanctum palette

**Rule:** Flash an emotion change in the matching shared emotion colour, not a generic gold highlight.
**Why:** Jeffrey directed the combat Feel mockup to reuse the Sanctum emotion colours.
**How to apply:** Trace Sanctum's `EmotionPresentation.color()` to `EmotionStatus*/colors/font_color` in `LivingTreeSystem.tres`; use that colour for the transient flash and preserve readable text contrast.
**Mistake count:** 1

---

### 31 — Prototype tokens still need expressive game feel

**Rule:** Combat mockups must show anticipation, commitment, impact and recovery, even while actors remain simple tokens. Keep cards, screens and the board regular, and preserve the requester-selected graphic iteration.
**Why:** Jeffrey found direct token motion and subtle chip changes stiff and emotionally unreadable. Extending organic shapes into cards, screens and the board exceeded the assignment; after reviewing the internal cue changes, he requested restoration of the previous rigid-line iteration.
**How to apply:** Preserve the restored rigid graphic baseline until another visual change is requested. Keep expressive motion and clear damage/recovery feedback; a request for storybook feeling does not make a new silhouette treatment approved.
**Mistake count:** 3

---

### 27 — A completion notification is not a result

**Rule.** When an agent reports "completed", wait for its report. Read the report before you act on it.
**Why.** Jeff corrected this in the camera story: the orchestrator treated a notification as finished work, and the work was not finished.
**How to apply.** After any agent stops, read its report, then audit the tree (see `AGENTS.md`, "After any agent stops, killed or completed"). Do not start the next step on the notification alone.
**Mistake count:** 1

---

### 26 — Every agent writes in STE

**Rule.** Every agent communicates and writes in ASD Simplified Technical English (STE): one
statement per sentence, short sentences, active voice, one word for one meaning, no idioms. This
applies to reports, documents, questions and replies. The limits are in `CLAUDE.md`
("Every agent writes in STE").

**Why.** Jeff, 2026-09-25, on the pace-reward design spec: "Too much language is doing double work
and is open for interpretation which needs too much content to explain it. I rather be clear."
Terms such as "room to spare" and "pace bonus" had no exact definition, and one idea had several
names.

**How to apply.** Put the STE rule in every agent brief. In a design document, define each
technical term once in a terms table, then use only that term.

---

### 25 — Story documents go in their own folder, not in `docs/`

**Rule.** A document created for one story (spec, decisions, handoff, plan, follow-up list) goes in
`docs/stories/<story-id>/`. Use the backlog ID when one exists, otherwise a short working name
(e.g. `docs/stories/pace-reward/`). The top of `docs/` is for project-wide documents only (GDD,
MEMORY, LESSONS, canon index, system references).

**Why.** Jeff, 2026-09-25: keep the main `docs/` folder clean. Story files such as
`v2-combat-003.5-decisions.md` and `v2-infra-003-defect-register.md` had accumulated beside the
project-wide documents.

**Story decisions too.** Jeff, 2026-09-25: an answer that only concerns one story goes to
`docs/stories/<story-id>/decisions.md`, numbered D-01, D-02, …, not to `ANSWERS.md`. `ANSWERS.md`
keeps only project-wide decisions that later stories must follow. Cite a story decision as
`decisions.md D-NN`, and a project decision as `ANSWERS.md #NN`.

**How to apply.** Before an agent writes a new story document, give it the story folder path in
the brief. Moving the existing story documents out of `docs/` (and updating every link to them) is
a separate task, not part of any feature story.

---

### 24 — Two similarly-named test files can be silently swapped

**From the test-performance initiative (PRs #70-#72), 2026-09-21.** `tests/FlowFingerprintTests.gd`
(suite `fingerprint_*`) and `tests/FlowSnapshotFingerprintTests.gd` (suites `snapshot_fingerprint`,
`snapshot_purity`) sit one letter apart in an editor file list. Early analysis applied a
fixture-sharing optimization to the wrong one — the file that was never the bottleneck — before the
mistake was caught by directly reading both files' registered `suite()` names and test counts.

**Rule.** Before optimizing or reasoning about a named test file, confirm its registered suite
name(s) and test count against the runner output, not against the filename alone. Two files with
adjacent names are not evidence they cover the same thing.

---

### 23 — A per-shard alarm value is a hang ceiling, not a measured duration

**From the test-performance initiative (PR #71), 2026-09-21.** `wait` in `scripts/run-tests-sharded.sh`
returns as soon as a backgrounded shard process exits on its own; the `perl alarm` only fires if the
shard is still running past that many seconds. Three separate verification passes during this
initiative read a fired-or-not-yet-fired alarm value (e.g. "900s") as if it were the shard's actual
runtime, leading to wrong conclusions about what was slow. This is already documented in the script's
own comments and in `AGENTS.md`'s "Sharded full-suite runs" section — recorded here so it also
appears in the durable mistake log, not only at the site of the code.

**Rule.** An alarm timeout that did not fire tells you the run finished before that ceiling. It never
tells you how long the run actually took. Read the log's own `elapsed_secs=N` line (each shard log's
final line, written by `scripts/run-tests-sharded.sh` from `date +%s` before/after the run), not the
alarm value.

---

### 22 — A shared static-var fixture is unsafe even when every within-run ordering is proven safe

**From the test-performance initiative (PR #71), 2026-09-21.** `FlowSnapshotFingerprintTests.gd`
memoized one shared, mutable `FlowRuntime` across four tests via a static var, to skip a repeated
disk-boot-plus-onboarding setup. Every test that used it was confirmed read-only against the shared
state, or re-verified its own setup afterward — safe for any single run. A Codex review on PR #71
caught the real problem: a static var persists across repeated invocations within the SAME Godot
process (e.g. the Debug Panel's `tests` command run twice without restarting), so a later run can
silently inherit state mutated by an earlier one, even when no test run has ever shown a failure.
This violates `tests/AGENTS.md`'s isolation rule — "Never depend on global state... or test
execution order" — which the within-one-run proof never actually satisfied.

**Rule.** Cross-test shared mutable state (a static var, a cached instance) is unsafe regardless of
how carefully the sharing tests are audited, because the risk is cross-*run*, not cross-test. Prefer
lighter direct construction instead — build the minimal state directly, bypass the expensive setup,
and give every test its own instance.

---

### 21 — Price the sum, not the item

**From V2-COMBAT-003, 2026-09-06.** The story is named "one deterministic behavior-arbitration and
explanation authority". It shipped 49 commits. About 44 % of the code commits were a different
subject: terrain design, a V2 calling migration, and a maturity band remap.

**Every addition was priced to Jeff before he approved it.** The review checked each one and found
the cost stated first. **The running total was never priced at all.** No document said "this story is
now three subjects" until Jeff said it himself.

**Rule.** When a story takes on a second subject, price the **total**, and offer the split at the
moment the second subject appears — not later.

**The split point existed.** Commit `b4dd797` is the line between repairing a defect and authoring a
design. Everything before it protected a measurement. Everything after it created board variety on a
foundation that was already safe.

**Do not read this as "do not fix what you find".** Every detour repaired something the story's own
conclusion depends on. Phase 10 could honestly report that no weight moved only because the inputs
were repaired first. The work was right. The packaging was not.

---

### 20 — A brief written by the orchestrator overrides the repo rules

**From V2-COMBAT-003.** A sub-agent reads `AGENTS.md`, then reads the brief. **The brief is later and
wins on contradiction.**

Restating a repo rule in your own words does not reinforce it. It replaces it, with whatever you got
wrong. I restated the conditional rule "rebuild the import cache *before believing* a fingerprint
failure" as an unconditional step. Agents reimported before every run. One two-function commit cost
five seven-minute suites.

**Rule.** Point briefs at the file. Do not paraphrase it. Never state a conditional rule without its
condition.

**This class repeated after it was written down.** Three of my briefs on one branch carried numbers I
had not checked against the code. Agents caught all three. One error came one day after the entry
about that exact failure.

---

### 19 — A rule written down changes the large cases and not the habit

**From V2-COMBAT-003.** `AGENTS.md` entry 28 says comments must be lean. Measured on the branch:

| Range | Comments | Code | Ratio |
|---|---:|---:|---:|
| Before the rule | 1,934 | 4,104 | 0.47 |
| After the rule | 1,237 | 3,225 | 0.38 |

The aggregate improved. **Four commits after the rule still added more comment than code.** The rule
worked where the work was large and someone was watching. It failed on small commits, which is
exactly where a two-line fix attracts a paragraph.

**Rule.** Writing a rule is the start. Check it on the small cases, where nobody is looking.

---

### 18 — Stop the agent, then its processes

**From V2-COMBAT-003.** An agent stalled. I killed its Godot run. It woke, found no result, and
started another. Three rounds of that.

`TaskStop` ends the agent. Killing a child process does not.

**Rule.** When taking over from a live agent: stop the agent first, then clean up its processes.
Doing it in the other order guarantees a loop.

---

### 17 — Two measurements were reported as fact and both were wrong

**From V2-COMBAT-003.** I told Jeff islands appear on 60-70 % of boards. That figure came from a
probe that built `ConfigService` fresh, which returns an empty balance, so it measured a board type
the game never generates.

I then told him 11 %. That sampled one realm — Courage — which turned out to be one of the two least
island-prone settings in the game.

The real figure, measured across all ten virtue settings, is between 5 % and 71 % depending on realm.

**This repeats a lesson already in memory:** a probe that does not mirror production construction
invalidates its own headline. I repeated it anyway, and a design decision was approved on the wrong
numbers before they were corrected.

**Rule.** Before quoting a probe number, check that the probe builds its inputs the way production
builds them.

---


---

### 28 — Isometric art needs one projection contract and uniform sprite scale

**Rule:** Define the tile basis, footprint, foot anchor, and asset camera angle once.
Never make an isometric asset fit the world through nonuniform destination scaling or
screen-space occupancy offsets.
**Why:** The Sanctum prototype used a mathematically 2:1 coordinate transform but
then squeezed square character atlas cells into tall narrow rectangles. The map was
also built mainly from flat polygons and upright primitives, so the character art
and village did not share one believable plane.
**How to apply:** Use a 2:1 tile top, transform every ground and occupancy coordinate
through the same basis, preserve each sprite cell's aspect ratio, anchor characters
at their feet, and depth-sort buildings, foliage, places, and Echoes by their ground
anchor. Validate the generated asset angle against the tile diamond before producing
the full set.
**Mistake count:** 1

---

### 27 — Optional card fields must not reserve empty layout space

**Rule:** Let contextual cards size themselves from the fields they actually show. Hide empty labels and rows, and do not impose a tall minimum height intended for the fullest card variant.
**Why:** Echo Recent cards reused the full village-history card height even though first-person memories omit most metadata. This produced large blank gaps, while wrapped memory text could appear clipped or incomplete.
**How to apply:** Author compact reusable structure in `.tscn`, give wrapped text a real available width, hide absent fields in the renderer, and test both sparse and dense variants with long text at all supported layout profiles.
**Mistake count:** 1

---

### 26 — Seeing an incident does not grant the Keeper permission to intervene

**Rule:** Treat incident visibility and intervention authority as separate simulation states. A warning may be observable while mechanically private; `can_join` must come from authoritative access state, and rejected intervention commands must not mutate the incident.
**Why:** The Sanctum prototype made every warning eventually actionable. Even though ignored incidents resolved autonomously, this still positioned every disagreement as the Keeper's business and made village autonomy feel cosmetic.
**How to apply:** Give social incidents explicit private, open, or appeal access at creation. Show the premise before any decision. Private incidents expose no intervention action and reject direct or stale join commands; open incidents allow optional help; appeals name who asks. All three may resolve without the Keeper and leave consequences the player deals with later.
**Mistake count:** 1

---

### 25 — Realm continuity must be designed as geography, not implied by palette

**Rule:** When a Realm is physically connected to an established location, show the complete entry, traversal, objective, and return geography in the environment itself. Preserve the project's exaggerated storybook proportions at the silhouette stage instead of letting realistic terrain return beneath watercolor rendering.
**Why:** The first starter-Realm pass introduced an unrelated forest, and the improved floating-island pass still began drifting toward realistic cliff proportions and surface density. Jeff clarified that the opening uses an ordinary Sanctum gate, a bridge to a first battle island, a second bound-ember island, and bridge traversal back to the Sanctum so the ember can relight the Ase Flame.
**How to apply:** Before generating a connected Realm, diagram the physical sequence in words and require every transition to appear in the wide shot. Match the established location's architecture, ecology, and floating-island logic; exaggerate plateaus, bridges, structures, trees, and focal objects before adding watercolor and gouache; reject forest or terrestrial-biome substitutions, realistic geology, and micro-stone texture.
**Mistake count:** 2

---

### 24 — The starting Sanctum is dormant, not broken

**Rule:** Communicate the starting Sanctum's inactivity through intact spaces at rest, not through ruins, collapse, or structural damage.
**Why:** The structurally stylized pass still framed the Sanctum as a broken village through missing roofs, lost plaster, a collapsed shelter, shattered pottery, and a snapped tree limb. Jeff clarified that dormancy is the intended state.
**How to apply:** Keep buildings, tree, hearth, vessels, and work structures whole. Use cold ash, closed shutters, covered or stored tools, settled dust, still air, sparse edge growth, and empty gathering space to show a sacred house waiting to wake. The player should anticipate activation and habitation, not reconstruction from destruction.
**Mistake count:** 1

---

### 23 — Environment stylization must change geometry, not only rendering

**Rule:** Stylize buildings, trees, objects, terrain, and perspective at the shape-design stage. A realistic world with flatter paint, ink lines, or paper grain is still a realistic world.
**Why:** The first Dormant Sanctum revision changed the visual layer but kept ordinary house proportions, botanical tree anatomy, natural perspective, and realistic environmental density. It therefore remained outside the approved storybook language despite the new surface treatment.
**How to apply:** Redraw from silhouette outward: exaggerate roof-to-wall ratios, compress and taper structures, group foliage into large masses, simplify roots and branches into calligraphic forms, enlarge focal objects, reduce micro-detail, and stage depth in a few designed layers before applying painterly finish.
**Mistake count:** 1

---

### 22 — Echo settlement reads through coverage and fraying; mood reads through hue

**Rule:** Keep Story-colour coverage, loose-thread count, and patch hue as separate visual channels. Coverage and fraying decrease from Unsettled through Settled; hue may shift with mood; Mythical Echoes have neither patches nor loose Threads.
**Why:** The first identity progression treated colour and woven pattern as a vague transformation effect. It did not communicate the required physical rule: large solid skin-replacement patches whose boundaries unravel, then diminish and settle as the Echo gains Weavings, Storyweight, and Standing.
**How to apply:** Use one solid hue per Echo at a time; allow non-contiguous skin patches; place loose Threads around every unresolved patch boundary; never colour clothing; enforce the coverage bands in `docs/art-direction.md`; and treat Mythical as a rare, separately governed older state rather than an automatic visual rank-up.
**Mistake count:** 1

---

### 21 — North-star art must inherit approved character style and documented material culture

**Rule:** Treat approved character ledgers as hard style constraints in every later concept board, and derive Ghanaian textiles from documented weave and garment construction rather than decorative approximation. Every supporting vignette must also communicate a clear game-world function.
**Why:** The first north-star pass drifted back toward realistic Echoes, invented textile swatches, an ambiguous face-to-face scene, a tree/building hybrid, and generic covered gates that did not express the Sanctum, unresolved identity, or Anansi-web world clearly.
**How to apply:** Before filing a moodboard, check each character against the locked face/body sheets; keep sacred trees and village architecture physically distinct; source kente and fugu through real strip-weave, seam, stripe, and garment structures; and replace generic fantasy portals with world-specific web ruptures or Realm fragments. Preserve successful studies without inheriting rejected panels.
**Mistake count:** 1

---

### 20 — A weapon is defined by combat function, not ceremonial silhouette

**Rule:** Keep regalia, state weapons, office objects, and passive ritual objects out of the ordinary weapon catalogue unless a distinct item definition gives them a concrete combat action. Bells, drums, beads, vessels, and similar forms may be weapons only as explicit spiritual or story-power conduits with targeting, effects, timing, telegraphing, and counterplay.
**Why:** The Calling equipment study blurred ceremonial or state objects into usable weapons, even though the current game has little combat purpose for them. This made the weapon set staff-heavy and visually evocative without establishing how the objects fight.
**How to apply:** Research both an object’s form and documented use. Classify historical regalia separately from combat equipment. Run every proposed weapon through a combat admission test; if it cannot describe its action profile, place it under relic, charm, consumable, regalia, or story item instead.
**Mistake count:** 1

---

### 19 — Calling identity and weapon identity are independent axes

**Rule:** Never assign a canonical or exclusive weapon set to a Calling. Every Calling can equip every weapon; Calling-and-weapon fit is a soft bias that changes fluency, behavior, and expression rather than eligibility.
**Why:** A Calling is a way an Echo becomes and acts, while a weapon changes action profile and tactical opportunity. Treating a resonant concept-art pairing as ownership silently turns soft fit into a class lock and makes Calling diversity depend on equipment.
**How to apply:** Define Calling through posture, decision grammar, garment silhouette, and gear distribution. Define weapon families separately. Test the same weapon across all Callings, showing different grips, timing, stance, and intent. Use resonant/adaptive/tension internally and preferred/disliked in player-facing summaries; never “allowed,” “required,” or “signature weapon.”
**Mistake count:** 1

---

### 18 — Visual plans are UX/game-feel artifacts, not code evidence

**Rule:** Do not include code evidence, route tables, raw scan output, file inventories, or implementation proof in visual-plan prototypes unless Jeff explicitly asks for an engineering audit.
**Why:** Jeff clarified that the visual plan exists to improve game feel, UX, and UI; code evidence is not the desired output.
**How to apply:** Use scans only as internal grounding. The exported artifact should show player journey, wireframes, decision weight, feedback, friction, improvement opportunities, and playtest prompts.
**Mistake count:** 1

---

### 17 — Visual planning must be prototype-first, not code-inventory-first

**Rule:** Visual planning artifacts must lead with user flows, screen wireframes, decisions, feedback, and game-feel questions. Code scan output belongs in collapsed supporting evidence, not the main experience.
**Why:** Jeff rejected the first Echoes visual-plan export because it was a collection of services/code examples rather than a useful prototype, wireframe, or user flow.
**How to apply:** When exporting HTML visual plans, make the first viewport a journey board or screen mockup. Use scanned files, services, routes, and snapshot builders only to ground labels and verify implementation reality.
**Mistake count:** 1

---

### 16 — CanvasLayer visibility must follow inherited shell visibility

**Rule:** Every shell-owned `CanvasLayer` must mirror `is_visible_in_tree()`, not only the shell Control's local `visible` flag.
**Why:** A hidden Realm shell left its EchoBar layer active over Sanctum, so invisible Realm chrome intercepted Sanctum input.
**How to apply:** Synchronize world, content, chrome, and transient CanvasLayers on shell/ancestor visibility changes; verify the previously hidden shell cannot draw or receive input after cross-shell routing.
**Mistake count:** 1

---

### 15 — Reset full-rect container offsets when applying a responsive profile

**Rule:** When a Control is meant to fill its parent, responsive layout application must restore all four offsets to zero after setting full-rect anchors.
**Why:** Stale authored/runtime offsets survived profile changes and shifted otherwise full-rect content, producing blank or compressed screens after live resize and routing.
**How to apply:** For full-rect responsive roots, set the authored anchors and explicitly clear left/top/right/bottom offsets in the profile application path. Test compact → wide → compact without re-instancing the screen.
**Mistake count:** 1

---

### 14 — Autowrap needs an authored/profile width before first layout

**Rule:** An autowrap label or wrapped container that participates in minimum-size calculation must receive a concrete authored or profile-specific wrap width before the first layout pass.
**Why:** Labels initially measured against tiny intrinsic widths, fed excessively tall minimum sizes back into their containers, and collapsed or overlapped adjacent cards.
**How to apply:** Author the structural width in `.tscn`, update the width value in `set_layout()`, then refresh minimum sizes after snapshot text/visibility changes. Do not fix the symptom with arbitrary height clamps or a new scroll container.
**Mistake count:** 1

---

### 13 — Responsive UI is recomposition, caps, and spatial surplus

**Rule:** Do not uniformly scale every UI element and do not add scroll containers to every primary screen. Recompose by profile, cap readable panels/chrome, and give surplus wide-screen space to the spatial presentation.
**Why:** Uniform scaling made small and large views feel identical while wasting desktop real estate; blanket scrolling narrowed and fragmented the Sanctum overview instead of solving its layout hierarchy.
**How to apply:** Use authored containers, compact/standard/wide columns and visibility states, explicit wrap widths, capped panel sizes, and safe/chrome exclusions. Reserve scrolling for genuinely long bounded content such as modal bodies, lists, or detail pages.
**Mistake count:** 1

---

### 12 — Tests and load failures must never share the production save path

**Rule:** Every runtime test must inject an isolated save path. Persistence must distinguish a genuinely missing save from an unreadable or invalid save, and only the missing case may create a new campaign.
**Why:** Runtime tests could flush controlled test dictionaries into the player's real slot. Separately, any load failure returned `{}`, which boot interpreted as first launch and immediately overwrote with a new campaign.
**How to apply:** Keep production as the default `FlowRuntime` save path, inject `/tmp` paths in tests, validate temporary writes before rotating, retain multiple validated generations, and surface a non-destructive error when no artifact validates.
**Mistake count:** 1

---

### 11 — Grade table lives under `data.summoning`, not `data.economy`

**Rule:** Always verify where `FlowRuntime` actually reads a config key before placing it in `balance.json`. Do not trust Notion story descriptions for key location — read the codebase.
**Why:** A Notion story said to place the grade table under `data.economy`. The codebase reads summoning config from `data.summoning` via `summ_cfg`. Placing it in the wrong location caused a silent config miss.
**How to apply:** Before adding any new key to `balance.json`, grep for where it is read in `core/` and confirm the path matches. Never assume key location from story text alone.
**Mistake count:** 1

---

### 10 — Test isolation: set balance directly, don't use `economy.ase.add`

**Rule:** In tests, set balances directly on the save ref (`save_data["economy"]["ase"] = value`). Never use `economy.ase.add` inside tests.
**Why:** `_make_runtime_env()` loads the real save file. Using `economy.ase.add` adds ON TOP of the existing save balance, making tests non-deterministic and dependent on save state.
**How to apply:** Any test that needs a controlled balance must set it directly. Never call `add_ase()` or `economy.ase.add` in test setup code.
**Mistake count:** 1

---

### 9 — `refresh_snapshot()` does NOT re-call `enter()`

**Rule:** For non-SANCTUM states, `FlowStateMachine._rebuild_snapshot()` reads `ctx.last_snapshot` as-is. To update a mid-state snapshot (e.g. after `grade_select`), use the `static func build_snapshot()` pattern: handler calls the static builder directly, assigns to `ctx.last_snapshot`, then calls `refresh_snapshot()` for validation only.
**Why:** Calling `refresh_snapshot()` on non-SANCTUM states had no effect because the machine just re-read the existing snapshot without re-entering the state. This caused stale UI after grade selection.
**How to apply:** Whenever a state needs to update its snapshot mid-flow (not on entry), use the static builder pattern. Never assume `refresh_snapshot()` will recompute data.
**Mistake count:** 1

---

### 8 — Shell owns shared nav, not the snapshot

**Rule:** When all sanctum-family screens need the same nav bar, put it in the shell with a cached-nav pattern. Do NOT inject nav into every state's snapshot.
**Why:** Injecting nav actions into snapshots creates unnecessary coupling — changing the nav bar requires touching every unrelated state (SummonState, PartyManageState, etc.). Shell-cached nav was the correct pattern.
**How to apply:** Any persistent chrome (nav bars, headers) that appears across multiple screens in a shell family belongs in the shell itself, not the snapshot. Snapshots carry only the content-specific actions.
**Mistake count:** 1

---

### 7 — Every story must end with a visual/playable update

**Rule:** Every story must produce something visible or playable in-game by the time it closes. If a story is purely backend with no in-game manifestation, that is a gap. Find an existing story that can absorb the UI surface — broaden its scope. Only write a new story if no existing one fits.
**Why:** Jeff flagged that backend-only stories leave work invisible and untestable from a player perspective. If you can't see it or play it, you can't verify it really works end-to-end.
**How to apply:** At the end of planning any story, ask: "What does the player or Keeper see or do differently after this ships?" If the answer is "nothing yet," identify which existing story closes that gap and note it explicitly in the plan.
**Mistake count:** 0

---

### 6 — Every story ends with headless Godot test → pause for manual test → commit

**Rule:** The completion workflow for every story is: (1) run headless Godot tests, (2) pause and tell Jeff to test manually in-game, (3) after Jeff approves, create a git commit with only the story's files.
**Why:** Stories were being completed without a defined test → pause → commit ritual, risking untested work being committed.
**How to apply:** Before any story commit: run tests headlessly, confirm pass count, share the output. Explicitly say "pausing for your manual testing." Only commit after Jeff signals approval. Never commit without this sequence.
**Mistake count:** 1

---

### 5 — Build UI structure in .tscn, not .gd — script only sets values

**Rule:** All visual structure (color-coded cells, styled backgrounds, layout hierarchy, default text) must be authored in `.tscn`. `.gd` may render state and set responsive profile values such as margins, columns, visibility, wrap widths, and min/max sizes. Do not construct visual nodes or styles dynamically in `.gd`.
**Why:** Jeff rejected a plan that set cell colors via `StyleBoxFlat.new()` in `.gd`. "Move that to .tscn if possible." Authoring structure in `.gd` bypasses the editor and makes visual tuning impossible without code changes.
**How to apply:** For any new visual component, design the full node tree and theme hooks in `.tscn` first. `.gd` gets `@onready` refs to pre-built nodes, renders snapshot values, and may apply profile-specific values without changing the tree.
**Mistake count:** 1

---

### 4 — Keep pre-stage prep off the stage preview screen

**Rule:** `flow.stage` is the stage preview entry into the exploration flow. Keep party prep and other pre-stage management off this screen; that work belongs on `StageMap`.
**Why:** Jeff clarified that the stage screen should stay focused on the visual entry into exploration/combat. Overloading it with prep UI makes the flow muddier and duplicates StageMap responsibilities.
**How to apply:** Any pre-stage prep (skill selection, party review, broader management) belongs on StageMap. Stage preview may still show the directive confirmation overlay because that is part of entering the stage, not a separate management surface.
**Mistake count:** 1

---

### 3 — Interview Jeff before designing new screens or major UX flows

**Rule:** Do not design or build a new screen, or add a major new UX flow, without first interviewing Jeff about the intended UX. If a screen boundary decision needs to be made, mark it as a gap and raise it explicitly before proceeding.
**Why:** A standalone SkillLoadoutScreen was built without asking where skill selection should live. Jeff's answer was that it belongs embedded in StageMap alongside the future directive system — a completely different shape.
**How to apply:** Any time a task involves adding a new screen or a new flow state with its own navigation, ask: "Where should this live in the player journey? Should this be its own screen or embedded in an existing one?" Flag as a UX gap if not specified.
**Mistake count:** 1

---

### 2 — No UI structure or styling construction in .gd

**Rule:** Never create/reparent UI nodes or construct visual styles programmatically in `.gd` files. Node hierarchy, layout relationships, text defaults, and theme variations live in `.tscn`; responsive scripts may set profile values on those authored nodes.
**Why:** Jeff corrected a plan that created Label nodes and HBoxContainers in `_ready()` via `Node.new()`. Visual structure belongs in `.tscn`; `.gd` is for logic only.
**How to apply:** Any time a new UI element needs to be added: define it in `.tscn` first with `unique_name_in_owner = true`, reference it in `.gd` via `@onready var x = %NodeName`, and update its rendered/profile values there. Never call `add_child(Button.new())`, build StyleBoxes, or dynamically reparent authored UI to solve responsiveness.
**Mistake count:** 1

---

### 1 — Use the vector system (not archetype_birth) for role-affinity lookups

**Rule:** When determining which echo fills a role (purifier, leader, scout, etc.), use `vector_scores` (Pillar/Protector/Seeker/Vanguard) not `archetype_birth`.
**Why:** Jeff corrected an initial plan that used `archetype_birth` to select the purifier. Archetype is birth context — a fixed origin story. Vectors are the echo's living identity, shaped by action and experience. Role affinity must follow identity, not origin.
**How to apply:** For any role-affinity lookup, weight by `vector_scores[dominant_vector]` using the relevant weight config block. Only fall back to archetype if vectors are not meaningful for the specific role.
**Mistake count:** 1

---

## Game Dev Hard Rules

These are architectural invariants derived from painful corrections. Never violate:

1. **Always read the GitHub repo before writing subtasks.** Jeff will correct this if skipped.
2. **Slot-keyed Dictionary for actions — always.** Jeff manually corrected SANCTUM-003. Array-style actions are legacy (UISnapshotRenderer only).
3. **Per-row actions are NOT in snapshot.actions.** Row interactions (toggle, select) are dispatched by UI rows directly.
4. **Confirm contracts in Subtask 1 of every story** before building anything.
5. **Never reorder EchoFactory RNG draws.** Only append new draws at end; bump version string if added.
6. **No IDs in player-facing display.** `party_slots` shows name/level/rank only — no `id` fields shown to player.
7. **Array actions are legacy.** Only UISnapshotRenderer uses them. All flow states now use slot-keyed Dict.
