> Agent proposal, 2026-12-26. `decisions.md` and `plan.md` win where they differ.

# V2-PROG-017: feedback and timing (PROPOSAL, not approved)

I wrote no code, edited no file, and ran no test and no Godot. All numbers are PROPOSED. All player text is a PROPOSAL.

**Intended read:** "My Echo still carries that damage, and I can see who is at risk, who fell, and who is whole again."

## 0. Facts that change the plan

| # | Fact | Evidence |
|---|---|---|
| F1 | There is no shared health component. Three screens each build their own bar. | `ui/components/EchoCardItem.gd:37-38`, `ui/components/EchoPopover.gd:16-17`, `ui/screens/sanctum/EchoPartyScreen.gd:29-30` |
| F2 | The party screen bar is a dummy. It shows max/max. | `EchoPartyScreen.gd:322-324` |
| F3 | The cards on `flow.stage_map` and `flow.stage` get no `hp` or `max_hp`, so the card hides its bar. | `core/state/flow/states/venture/FlowStageMapState.gd:156-166`, `FlowStageState.gd:96-107`, `EchoCardItem.gd:818-822` |
| F4 | The Sanctum "Departure Party" list has no health bar. It is a party list (D-08). | `ui/screens/sanctum/SanctumScreen.gd:493-528` |
| F5 | I found no fallen look on the fight board. The token layer reads `dead` only to hide marks. | `ui/screens/combat/CombatTokenLayer.gd:294,398` |
| F6 | The reduced-motion flag exists, but nothing sets it. | `ui/components/StopMarkMotion.gd` (`UNWIRED`, V2-INFRA-013) |

**Shared part first.** Extract `ui/components/HealthBar.tscn` from the card bar (LESSONS #47). It holds the bar, the text and the low glyph. It has three calls: show a value, rise from a value, and settle.

| User | Change |
|---|---|
| `EchoCardItem` | Use the component. Keep the look, the node names and `play_hp_drop` (`EchoCardItem.gd:638-672`). |
| `EchoPopover` | Use the component. |
| `EchoPartyScreen` detail | Use the component. Keep the row layout. |
| Sanctum party rows | Add the component. |

**Rule for every motion below.** A press, a screen hide, a layout change or a new snapshot with another value ends the motion and shows the real value. This is the `settle_feedback` rule (`EchoCardItem.gd:675-690`). No motion blocks input.

## 1. Recovery after the Keeper's trial (D-10)

| Point | Proposal |
|---|---|
| Trigger | First Sanctum snapshot after the trial, only if the Echo lost health. |
| Where | The existing `EchoPopover`, header only (name, mood, Health), for the first Echo. It is non-modal. The main Sanctum screen has no other place that surely shows her. |
| Order | 1. The Awakening modal closes (`SanctumScreen.gd:445`). 2. Wait 0.5 s. 3. The popover opens. 4. Wait 0.3 s. 5. The bar rises and the number counts. 6. Hold 1.5 s. 7. The popover closes. |
| What moves | Bar fill and number. One fill pulse at the end, with the existing `hp_flash` values. |
| Duration and easing | 1.4 s, ease-out cubic (power 3, the same as the drop). |
| Reduced motion | The popover fades in with the full value. It holds 1.5 s. |
| Skip | A press outside closes it (existing popover rule). It does not return. |
| Interrupt | A bank update must not restart it. The screen holds the one-shot itself. |
| Core needs | A one-shot field `{ echo_id, from, to, max }`, with the same lifetime as `show_awakening_overlay` (`FlowRuntime.gd:798-808`). |

The animation never plays on top of the modal. No text line.

## 2. Healing arrives

| Case | Proposal |
|---|---|
| 4-minute update, bar on screen | The bar and number rise from the old value. 0.8 s, ease-out cubic. No pulse, no floating number, no sound. |
| Echo card crosses 35% upward | The low glyph fades out in 0.2 s when the rise ends. |
| Another Echo selected | No rise. The component rises only for the same Echo id. |
| Return from a path, or from offline | No animation. The first frame shows the real value. |
| Order | All visible bars move together. No stagger, because healing is calm and is not an event. |
| Reduced motion | The new value appears at once. |
| On a path screen | A bank update must not replay a burn drop. The drop starts only from `hazard_effect_fired` (`RealmShell.gd:769`), so keep that rule. |

## 3. Full health after a Standing rise or an accepted Thread rite (D-11)

| Point | Proposal |
|---|---|
| Trigger | The result view opens, and health before is below max. |
| Where | The component inside the reveal panel of `RankUpOverlay` (`RankUpOverlay.gd:131-161`), and under the outcome on `WeavingRiteScreen`. |
| Order | 1. Name and result text. 2. Wait 0.4 s. 3. The bar rises from the old value to full. 4. One fill pulse. |
| Duration and easing | 1.0 s, ease-out cubic. |
| Reduced motion | The full bar is there when the view opens. |
| Skip | "Continue" works at all times. It ends the rise. |
| Already full | Show no bar. |
| Core needs | `health_before` and `health_max` in the rank-up event and in the rite result. |

A Step adds points (D-11). It gets no special moment. The next view shows the higher value.

## 4. Low look below 35%

| Point | Proposal |
|---|---|
| Trigger | Core sends `health_low` with each row. The threshold then lives in one place. |
| Cue | A small glyph at the left end of the bar (two chevrons that point down). The number stays. |
| Not used | No outline, no ring, no loop or pulse. A loop reads as "press this". No heart, because the friend tag uses it. |
| Motion | When a drop crosses 35%, the glyph pops once after the drop: 0.25 s, back-out (`StopMarkMotion.back_out`). |
| Static | On every other draw it is just there. |
| Reduced motion | It appears with no pop. |
| Out card | No glyph. The Out look already says the Echo cannot fight. |
| Size | Share 0.019 of logical height, floor 14, cap 18. At 1280x720 it is 14. At 1920x1080 it is 18. |
| Spoken name | The card's accessible name and tooltip say "low Health". |

The bar is 20 units high (`EchoCardItem.tscn`, `HpBar`). Check the glyph against "Health 100/100" on the narrowest card (five Echoes, 1280x720). If they overlap, I ask Jeff. I do not shorten the word without him (D-09).

Fight board tokens have a 4-unit bar that changes colour by ratio (`CombatTokenLayer.gd:233-250`). D-08 asks for the low look in the party list and before the path only. Leave the tokens.

## 5. A fall

| Step | What moves | Time and easing |
|---|---|---|
| 1. The hit | The token bar empties. | Existing hit timing. |
| 2. Token | It turns grey and settles down a little. It stays on its cell. | 0.45 s, ease-in. |
| 3. Fight card | The bar drops to 0 (`play_hp_drop`). Then the Out look and `play_out_drop`. | Existing 0.35 s, then 0.3 s. |
| 4. Hold | Playback waits before the next action. | 0.4 s, divided by the fight speed. |
| After the fight | The Resolve card and the path show the Out card with no motion. | none |

Reduced motion: the token and the card change at once. Keep the hold, so the player can read it. Skip: a speed or round press ends on the final look.

**Fell against "Keep going".** Use the same Out card. Change two things, so colour is not the only cue.

| | Fell | "Keep going" |
|---|---|---|
| Pill word (PROPOSAL, pattern 4) | "Fell" or "Down" | "Out" (approved) |
| Pill icon | A new fallen glyph | The existing icon |
| Drop motion | In the fight | At the bond answer (`RealmShell.gd:805-808`) |
| Detail text in the popover (PROPOSAL, pattern 17) | "Fell. Out until the Sanctum." or "Fell. Cannot fight." | "Stays behind" |

Core needs `out_reason`: `fell` or `stayed`.

## 6. Warning line before departure (D-08)

| Point | Proposal |
|---|---|
| Trigger | `flow.stage_map` snapshot, and a party Echo has `health_low`. |
| Where | A label with the low glyph in `BottomBar`, left of `EnterButton` (`StageMapScreen.tscn:180`). |
| Layout | The slot keeps its height when empty. The button does not move or change. |
| What moves | The line fades in, 0.2 s, linear. |
| Order | The screen first, with the card bars. Then the line. |
| Reduced motion | No fade. |
| Press | It is not pressable. It ignores the pointer. Enter works at once. |

| Slot (PROPOSAL) | Candidates | Pattern |
|---|---|---|
| One | "{name} is low on Health." / "Low Health: {name}." | 13 / 4 |
| Several | "{a} and {b} are low on Health." / "Low Health: {a} and {b}." | 15 |

The cards on this screen need `hp` and `max_hp` first (F3).

## 7. Below 35%, and the Echo does not stop

The low glyph and its one pop are enough for the story. A bark is a useful extra, and it can wait.

If Jeff wants the bark:

| Rule | Proposal |
|---|---|
| Trigger | Once per Echo per path, when the Echo crosses 35% and stays above its line. |
| Surface | The existing card bark (`StageBarks`, `RealmShell._update_card_barks`). Fade and dismiss are built. |
| Collision | `set_card_barks` replaces the whole list (`StageBarks.gd:24-44`). Add no low bark in an Advance that makes a stop or another card bark. |
| Several Echoes | One low bark per Advance, for the lowest share. The others wait for no later turn. |
| Order | After the burn drop, never before it. |

| Candidate (PROPOSAL) | Pattern |
|---|---|
| "We keep going. I can take it." | 7 |
| "I'm low, but we keep going." | 7, 10 |

The design's "I can take it. Keep walking." adds flavour that pattern 8 removes.

## 8. Does the player see the cause of the health stop?

| Cause | Today | Gap |
|---|---|---|
| Burn | The drop plays in the same Advance as the stop. | None. |
| Fight | The stop comes after the next walk, so it is one screen and one press later. | Yes. |

Bridge, in order of need:

1. **Needed.** The fight card drops live, and the Resolve card bar keeps the value. The path card shows the same low value with the glyph. The chain is never broken.
2. **Needed.** At the stop, the distressed card shows the glyph beside the "Needs help" pill. The stop's line or Why card names Health (pattern 10). Candidates (PROPOSAL): "{name} is low on Health." / "Her Health is low."
3. **Can wait.** On the first path view after a fight, replay the drop once from the pre-fight value. This needs `health_before` from core.

I do not propose a stop at the fight return. It changes when the stop fires, and that is a mechanics decision.

## 9. Needed and can wait

| Needed for the story | Can wait |
|---|---|
| Shared component; real values on every bar (F2, F3, F4) | Rise animation at the 4-minute update |
| Low glyph (static), warning line | Low glyph pop |
| Trial recovery (D-10) | Low bark (item 7) |
| Full-heal fill (D-11: the player must see the reward) | Drop replay after a fight |
| Fell look on the card and a static grey token | Token settle motion |
| Health named at the stop | Any offline "healed while away" notice |

**Order:** core fields first (`hp` rows, `health_low`, `out_reason`, the one-shots), then `ui/`.

**Tuning keys (PROPOSED),** under `data.sanctum.health.presentation`, sent in the snapshot (ANSWERS #83):

| Key | Value |
|---|---|
| `heal_rise_seconds` | 0.8 |
| `recovery_delay_seconds` / `recovery_fill_seconds` / `recovery_hold_seconds` | 0.5 / 1.4 / 1.5 |
| `full_heal_delay_seconds` / `full_heal_fill_seconds` | 0.4 / 1.0 |
| `rise_ease_power` | 3.0 |
| `low_pop_seconds` | 0.25 |
| `fall_settle_seconds` / `fall_hold_seconds` | 0.45 / 0.4 |
| `warning_fade_seconds` | 0.2 |

## 10. Where I disagree with the design

| # | Design says | Reason | Alternative |
|---|---|---|---|
| 1 | Full heal: "the player sees the bar fill on that card" (section 4). | Neither result view has a card or a bar. | Item 3. |
| 2 | The player sees the bar rise on each update. | The main Sanctum screen has no health bar (F4). | Add the component to the Departure Party rows. |
| 3 | Recovery is "display only", with no place or order. | The Awakening modal opens on the same first visit. | Item 1. |
| 4 | It assumes a health component to extend. | There is none (F1). | Extract one. |
| 5 | A fall is an Out card with a text line. | The line does not fit a small card, and the fight shows no fall (F5). | Item 5. |
| 6 | Section 8: no story owns the enemy memory. | V2-EMOTION-002 owns the memory of an enemy kind that nearly killed an Echo. | Correct section 6 and section 7. |
| 7 | A fall sets 10% at once. | The fight card shows 0, then the path card shows 10. It can read as healing on the path. | Keep the real 10 (D-06, D-08) and show it with no rise motion. Ask Jeff only if it reads wrong in play. |
| 8 | The low bark has no collision rule. | A stop replaces the card bark list. | Item 7. |

The design is consistent with D-11: only the Standing rise and the accepted rite heal fully.

**Skills.** I loaded no skill. I read the code and the tone file directly. Frame budget and layout are not measured. `qa-verifier` must check both after the build.

**Ponytail, skipped:** sounds, particles, shaders, a threshold notch on the bar, a low look on fight tokens, offline healing notices. None is needed for the read.

## OPEN — questions and assumptions

ASSUMED: "The screen before the path" is `flow.stage_map`. | WHY: it has Enter and the party cards. | WRONG IF: Jeff means Realm select.
ASSUMED: The Awakening modal shows on the first Sanctum visit after the trial. | WHY: `OnboardingController.gd:350` sets the banner; I did not run the flow. | WRONG IF: the modal does not show there, so step 1 of item 1 drops.
ASSUMED: The first Echo may not be in the party at that visit, so the popover does not depend on the party list. | WHY: `OnboardingController.gd` never writes `active_party_ids`. | WRONG IF: another service adds her; then the rise can play on her party row.
ASSUMED: The Sanctum party list counts as "the party list" in D-08. | WHY: it is titled "Departure Party". | WRONG IF: Jeff means only the party screen.
ASSUMED: Core can send the value before a full heal and before the trial heal. | WHY: it holds both at that moment. | WRONG IF: the heal runs before the event is built. `mechanics-developer` must confirm.
ASSUMED: Fight playback can take a 0.4 s hold with no change to outcomes. | WHY: it is presentation time only. I did not read the playback clock. | WRONG IF: the round timer drives dispatch and cannot pause.
BLOCKED: Which word does the fallen pill show, and which lines in items 5, 6, 7 and 8? | CHECKED: tone-of-voice sections 2 and 6, D-01 to D-14 | NEED: Jeff approves player text.
BLOCKED: Does Jeff want the low bark in this story? | CHECKED: D-01, D-08 | NEED: Jeff. My default is that it waits.

Files (all under ``): `ui/components/EchoCardItem.gd`, `ui/components/EchoPopover.gd`, `ui/screens/sanctum/EchoPartyScreen.gd`, `ui/screens/sanctum/SanctumScreen.gd`, `ui/screens/venture/StageMapScreen.tscn`, `ui/shells/RealmShell.gd`, `ui/overlays/RankUpOverlay.gd`, `ui/screens/combat/CombatTokenLayer.gd`, `core/realms/StageBarks.gd`.
