# V2-STAGE-010 copy for review (for Jeff)

Status: **The 12 hazard lines and the 3 ambush banner lines below are APPROVED (Jeff 2026-12-09, ANSWERS #89).** The approved text is in `tests/fixtures/StageHazardApprovedCopy.json`. The ambush banner is wired (`data/ui/stage_why_text.json`). All 12 hazard lines are wired (U5). The 12 Calling barks stay silent (no text, no placeholder).

Resolved gaps (Jeff 2026-12-09):

1. The `held` line now reads "The ground restricts. They can't move." It no longer says something grabs the party. Unstable ground with no side cell has its own line (`why_unstable_no_side_cell`).
2. A missed binding hazard and a missed burning hazard now have their own log lines (`log_missed_binding`, `log_missed_burning`).

This file is written in STE. The game lines themselves are NOT STE: they follow the project voice. No GDD or code word appears in a line.

ANSWERS #86 check per line: the line must not contain "stage" or "home". Result "pass" means the word is absent. Jeff's rule in `docs/tone-of-voice.md` section 6: no "hurt", "wounded" or "health". Result is "pass" for all lines.

## Why card, stop title and known line

| Slot | Where the player sees it | Line | Status | #86 check |
|---|---|---|---|---|
| why card, noticed (`hazard_note: noticed`) | Why card after an Advance where a hazard was spotted. `{name}` is the Echo who saw it. | "{name} spots bad ground ahead." | APPROVED (Jeff 2026-12-09) | pass |
| why card, missed (`hazard_note: missed`) | Why card when nobody saw the hazard in time. | "Nobody saw it in time." | APPROVED (Jeff 2026-12-09) | pass |
| why card, slipped (`hazard_note: slipped`) | Unstable ground gave way. | "The ground has given way." | APPROVED (Jeff 2026-12-09) | pass |
| why card, held (`hazard_note: held`) | Binding ground caught the party. | "The ground restricts. They can't move." | APPROVED (Jeff 2026-12-09) | pass |
| why card, burned (`hazard_note: burned`) | Burning ground. | "The ground burns!" | APPROVED (Jeff 2026-12-09) | pass |
| why card, unstable ground with no side cell | The ground shifts, nothing grabs the party (D-49). | "The ground shifts. It holds." | APPROVED (Jeff 2026-12-09) | pass |
| stop title (`held_up`) | Title of the stop on the party card. | "They are held up." | APPROVED (Jeff 2026-12-09) | pass |
| known and slowing | Shown when the party knows a hazard and the walk slows. | "The ground looks wrong. They slow down." | APPROVED (Jeff 2026-12-09) | pass |

## Log lines

| Slot | Line | Status | #86 check |
|---|---|---|---|
| log, noticed and avoided | "{name} spotted bad ground. They went around it." | APPROVED (Jeff 2026-12-09) | pass |
| log, missed and triggered | "Nobody saw it in time. The ground gave way under them." | APPROVED (Jeff 2026-12-09, D-104) | pass |
| log, missed, binding | "Nobody saw it in time. Something held on to them." | APPROVED (Jeff 2026-12-09) | pass |
| log, missed, burning | "Nobody saw it in time. The ground burned them." | APPROVED (Jeff 2026-12-09) | pass |

The game fills in the real Echo name for `{name}` in the lines that have it. No id is shown. The triggered line has no `{name}`: the party moves as one token (D-104).

## Ambush banner (Anansi)

A rotating set of 3 lines. Each is one line. The screen picks one from a stable hash of the ambush id, so the same ambush always shows the same line. The pick uses no RNG and no save data.

| # | Line | Status | #86 check |
|---|---|---|---|
| 1 | "Someone was expecting you. I did not mention it." | APPROVED (Jeff 2026-12-09) | pass |
| 2 | "Not every welcome is a kind one." | APPROVED (Jeff 2026-12-09) | pass |
| 3 | "Careful. Someone here has been very patient." | APPROVED (Jeff 2026-12-09) | pass |

## Hazard type names

DECIDED (D-25, Jeff, 2026-12-06): hazard names are lowercase, as in the playable build, from one shared string source in `data/ui/`: "unstable ground", "binding growth", "burning ground". These are names only. They appear where a list needs them (for example the combat briefing). D-12 says no label on the board. Proposed file name: `data/ui/hazard_names.json`. The wording is a working label until Jeff approves the final copy.

## Calling barks (12 slots)

STAYS SILENT (Jeff 2026-12-09): no text yet; no placeholder ships. The round 1 bark text is not in the repo. Barks are selected in `core/` (`select_travel_beat`, `StageExploreTurnService.gd:511`). An empty bank means no bark (LESSONS #44). No placeholder line ships.

| # | Calling | Event | Text | Status |
|---|---|---|---|---|
| 1 | Sight | noticed | none | SILENT: no line approved; ships as silence |
| 2 | Sight | missed | none | SILENT: no line approved; ships as silence |
| 3 | Sight | held back | none | SILENT: no line approved; ships as silence |
| 4 | Sight | shaken | none | SILENT: no line approved; ships as silence |
| 5 | Anchor | noticed | none | SILENT: no line approved; ships as silence |
| 6 | Anchor | missed | none | SILENT: no line approved; ships as silence |
| 7 | Anchor | held back | none | SILENT: no line approved; ships as silence |
| 8 | Anchor | shaken | none | SILENT: no line approved; ships as silence |
| 9 | Edge | noticed | none | SILENT: no line approved; ships as silence |
| 10 | Edge | missed | none | SILENT: no line approved; ships as silence |
| 11 | Edge | held back | none | SILENT: no line approved; ships as silence |
| 12 | Edge | shaken | none | SILENT: no line approved; ships as silence |

Voice direction for the later lines (direction, not approved copy): short everyday sentences; what happened, what they want, what they do next; distinction by rhythm and what they notice, not by elevated words; no mythic tone for ordinary walking; never explain the simulation. Each new line gets an ANSWERS #86 check.

## How Jeff edits (STE)

1. Change only the column "Line".
2. Write `keep` to approve a line as written.
3. Write `[remove]` to ship the slot as silence.
4. Write your own line to replace it.
5. Keep `{name}` where it appears. The game fills in the name.
6. A changed line needs a new approval. Update `tests/fixtures/StageHazardApprovedCopy.json` with it.
