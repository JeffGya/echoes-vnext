# V2-STAGE-010 copy for review (for Jeff)

Status: **Lines 1 to 9 below (the why card, stop title, known line and the two log lines) are WORKING TITLES, kept by Jeff on 2026-12-06 (D-61, D-63). They are NOT approved** (ANSWERS #89). Jeff reviews and edits them before the playtest. The code marks each one `# WORKING TITLE (not approved by Jeff)`. The 12 Calling barks ship as silence until Jeff writes or approves lines. Copy approval is the last step before playtest.

Open gaps for Jeff's later review:

1. The `held` line "Something has them by the feet." also covers unstable ground with no side cell (D-49). There, nothing grabs the party.
2. The log line for a missed hazard that triggers names only unstable ground ("The ground gave way."). A missed binding or burning hazard has no matching log line. It ships as silence until Jeff decides.

Note: the burning line "The heat caught them." still fits after the health cost (D-47). It names no health.
This file is written in STE. The proposed lines themselves are NOT STE: they follow the project voice (short everyday sentences, concrete, no game vocabulary). No GDD or code word appears in a line.
After Jeff marks the lines: put the proposals in `tests/fixtures/StageHazardProposedCopy.json` (pattern `PickupUiProposedCopy.json`); copy the approved text to `tests/fixtures/StageHazardApprovedCopy.json` with a test like `tests/ThreadStringUITests.gd:1561-1564`; the code carries `# APPROVED (Jeff <date>)`.

ANSWERS #86 check per line: the line must not contain "stage" or "home". Result "pass" means the word is absent.

## Why card, stop title and known line

| Slot | Where the player sees it | Proposed line | Status | #86 check |
|---|---|---|---|---|
| why card, noticed (`hazard_note: noticed`) | Why card after an Advance where a hazard was spotted. `{name}` is the Echo who saw it. | "{name} saw bad ground ahead." | AGENT-WRITTEN PROPOSAL, not approved | pass |
| why card, missed (`hazard_note: missed`) | Why card when nobody saw the hazard in time. | "Nobody saw it in time." | AGENT-WRITTEN PROPOSAL, not approved | pass |
| why card, slipped (`hazard_note: slipped`) | Unstable ground gave way. | "The ground gave way." | AGENT-WRITTEN PROPOSAL, not approved | pass |
| why card, held (`hazard_note: held`) | Binding ground caught the party. | "Something has them by the feet." | AGENT-WRITTEN PROPOSAL, not approved | pass |
| why card, burned (`hazard_note: burned`) | Burning ground. | "The heat caught them." | AGENT-WRITTEN PROPOSAL, not approved | pass |
| stop title (`held_up`) | Title of the stop on the party card. | "They hold back." | AGENT-WRITTEN PROPOSAL, not approved | pass |
| known and slowing | Shown when the party knows a hazard and the walk slows. | "The ground looks wrong. They slow down." | AGENT-WRITTEN PROPOSAL, not approved | pass |

Note on `held`: "Something has them by the feet." is also the line for binding ground only. If A10 changes, the slot meanings change with it.

## Log lines

| Slot | Proposed line | Status | #86 check |
|---|---|---|---|
| log, noticed and avoided | "Ama saw bad ground ahead. They went around it." | AGENT-WRITTEN PROPOSAL, not approved | pass |
| log, missed and triggered | "Kofi pushed on. The ground gave way." | AGENT-WRITTEN PROPOSAL, not approved | pass |

"Ama" and "Kofi" are example names. The game fills in the real Echo name. No id is shown.

## Hazard type names

DECIDED (D-25, Jeff, 2026-12-06): hazard names are lowercase, as in the playable build, from one shared string source in `data/ui/`: "unstable ground", "binding growth", "burning ground". These are names only. They appear where a list needs them (for example the combat briefing). D-12 says no label on the board. Proposed file name: `data/ui/hazard_names.json`. The wording is a working label until Jeff approves the final copy.

## Calling barks (12 slots)

BLOCKED: no text yet; ships as silence until Jeff approves lines. The round 1 bark text is not in the repo. Barks are selected in `core/` (`select_travel_beat`, `StageExploreTurnService.gd:511`). An empty bank means no bark (LESSONS #44). No placeholder line ships.

| # | Calling | Event | Text | Status |
|---|---|---|---|---|
| 1 | Sight | noticed | none | BLOCKED: no text yet; ships as silence until Jeff approves lines |
| 2 | Sight | missed | none | BLOCKED: no text yet; ships as silence until Jeff approves lines |
| 3 | Sight | held back | none | BLOCKED: no text yet; ships as silence until Jeff approves lines |
| 4 | Sight | shaken | none | BLOCKED: no text yet; ships as silence until Jeff approves lines |
| 5 | Anchor | noticed | none | BLOCKED: no text yet; ships as silence until Jeff approves lines |
| 6 | Anchor | missed | none | BLOCKED: no text yet; ships as silence until Jeff approves lines |
| 7 | Anchor | held back | none | BLOCKED: no text yet; ships as silence until Jeff approves lines |
| 8 | Anchor | shaken | none | BLOCKED: no text yet; ships as silence until Jeff approves lines |
| 9 | Edge | noticed | none | BLOCKED: no text yet; ships as silence until Jeff approves lines |
| 10 | Edge | missed | none | BLOCKED: no text yet; ships as silence until Jeff approves lines |
| 11 | Edge | held back | none | BLOCKED: no text yet; ships as silence until Jeff approves lines |
| 12 | Edge | shaken | none | BLOCKED: no text yet; ships as silence until Jeff approves lines |

Voice direction for the later lines (direction, not approved copy): short everyday sentences; what happened, what they want, what they do next; distinction by rhythm and what they notice, not by elevated words; no mythic tone for ordinary walking; never explain the simulation. Each new line gets an ANSWERS #86 check.

## How Jeff edits (STE)

1. Change only the column "Proposed line".
2. Write `keep` to approve a line as written.
3. Write `[remove]` to ship the slot as silence.
4. Write your own line to replace it.
5. Keep `{name}` where it appears. The game fills in the name.
