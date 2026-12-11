# V2-BOND-004 mockup notes (P2 stage 2)

Notes file. Author: ui-ux-designer. Date: 2026-12-11. Cleaned up at Phase E.
Status: mockup v1 built and shown to the main chat. Jeff has not reviewed it.
Every number is a PROPOSED DEFAULT. Every player line is a WORKING LABEL, AGENT-WRITTEN (ANSWERS #89).

Files: `mockups/v1/index.html`, `mock.js`, `README.md`, `art/` (read-only copies of existing art; no generated art; nothing written to `assets/`).
How to open and the controls: `mockups/v1/README.md`.

## What v1 changed from `mockup-look.md`

| # | Change | Reason | Effect if Jeff says no |
|---|---|---|---|
| 1 | Five bond weights (D-53): 2, 3.5, 5, 6.5, 8 px at 720; 3, 5.3, 7.5, 9.7, 12 px at 1080. Caps 4, 6.5, 9, 11.5, 14 | Jeff chose five weights. The 8 px rail cannot hold five weights at 1080 | Cap the top at 8 px: at 1080 the top three weights merge. Ticks and tier name carry the rest |
| 2 | Tick count per tier: Familiar 0, Friendly 1, Trusted 2, Bonded 3, Kindred 4 | D-53 asks for tick count as an extra cue | Use the old rule (ticks from Trusted) and lose the Familiar/Friendly cue at 28 px |
| 3 | Choice bar 10.5 % (floor 72), button 8.1 % (floor 56), button width floor 168 | The two-row button (label and cost) clipped at 50 px; "Sits out / Thinner" did not fit 150 px | Make the button a single row with icons only (no cost labels) |
| 4 | Focus ring is gold plus an ink ring outside it | Gold alone is 1.72:1 on parchment | Use gold only and accept the fail, or add the ring as a new theme style |
| 5 | Benched card: ink edge, ink badge, seat bar, stripes, bench plank, 3.5 px drop | D-54 asks for a clearly different card. The 3.5 px drop alone is too small | Remove stripes and plank if Jeff finds them loud |
| 6 | The "one cost line" of the look brief is one cost line per button. The centre of the bar holds one short line about Efua | Both choices must show cost (D-53 equal weight) | Put one shared cost line in the centre and keep icons on the buttons |

## Verification status

| Check | Result |
|---|---|
| Rendered as still images in headless Firefox (all 12 screens, 960, 1280 and 1920 for S1) | Yes |
| Built-in browser | Not used (not available to this agent) |
| Test mode (36 checks) | PASS at 960, 1280 and 1920 in Firefox |
| Animations, keyboard use, Safari, Chrome | NOT checked |
| Greyscale | S2, S3 and S5 have forced greyscale rows. They read by shape. Checked by eye on stills |
| Hand-off | `qa-verifier` has not seen it. Jeff has not seen it |

## Next step

Jeff reviews v1 in a browser (see the README "Not verified" list). He accepts, cuts or changes each item, then the approval note `docs/visual-plans/bond-rescue-approval.md` is written (only Jeff writes the lock sentence). The art list follows.

---

# Mockup v2 (rebuild after Jeff rejected v1)

Author: ui-ux-designer. Date: 2026-12-11. Status: built, shown to the main chat, Jeff has not reviewed it.
Files: `mockups/v2/` (`index.html`, six scenes, `bond-kit.css`, `bond-kit.js`, `README.md`, `art/`). v1 is untouched.
Jeff's reasons for the rejection: v1 was confusing, did not look like the game, offered no choices, and did not use the combat inventory setup.

## What v2 does differently

| v1 | v2 |
|---|---|
| 12 abstract sheets with placeholder shapes | 4 playable scenes on the real game screens, 1 option page, 1 quiet reference page |
| Own page style | Master shell copied from the combat inventory (header, controls, tabs with status label, one iframe per study) |
| Specs inside the scenes | Specs, sizes and contrast only in the Reference tab |
| Stop drawn from scratch | Stop scene is the stage mockup v3 screen: same board, token, Advance row, cards, type and art |
| Choice not usable | Choice bar answers: the outcome plays |

## Changes against `mockup-look.md` and the decisions (for Jeff)

| # | Change | Why | If Jeff says no |
|---|---|---|---|
| 1 | Echo cards sit at 8 px from the band top (v3: 15 px) so a 22 px rail under the cards holds the bond lines | The band is capped at 88 and the rail must fit five weights plus ticks | Put the lines in the card (a short line under the portrait) and keep 15 px |
| 2 | The rail draws bonds only between adjacent cards. A pair that is not adjacent is told by a tier chip | Three Echoes give three pairs and the rail has room for two rows at most | Add a second rail row and raise the band above 88 (needs an EchoBar cap change) |
| 3 | The nick sits 30 percent along the line, not at the middle | At the middle it touches the tick marks and reads as a "Y" | Drop the ticks on a nicked line |
| 4 | The seat shelf of v1 is gone. The benched card has an ink edge, lighter fill, 3.5 px drop, a seat bar under the portrait and the "Sitting out" badge | The shelf hit the bond lines | Re-add stripes (v1) |
| 5 | The choice bar is 10 percent of height (floor 72), buttons 7.8 percent (floor 56) | Two-line buttons (label and cost) need 56 px | Single-line buttons without cost text |
| 6 | The seat badge also shows on the Resolve emotion list | D-36 asks for the Resolve card. D-54 limits only the fight (fight-entry list, no board token) | Remove it from Resolve |
| 7 | The fight-entry card list sits inside the game's Before-combat modal | A blocking modal covers the Echo bar (layering rule), so the list must live in the modal | Show the list on the combat board turn order instead |
| 8 | Resolve shows a "Bonds" section with a reason line for floor and cap | D-25 asks for a visible reason | none |

## Findings (not fixed)

| # | Finding | Effect |
|---|---|---|
| 1 | Existing v3 card status text fails contrast: "Steady" green on card 3.47:1, "Shaken" brown 4.27:1 (14 px italic bold needs 4.5:1) | Existing style. Not in this story. Needs a theme change |
| 2 | Five bond weights: 1.5 px steps are not reliable one at a time. Ticks and tier name make each tier readable | Reference tab, section 1 |
| 3 | The BOND-003 cut mark (V ends) reads like two arrowheads | Redraw before BOND-003 uses it |
| 4 | `BondTierBar` colours its diamonds by hue (terracotta to green). It is an existing component | Bond meaning in the new line does not use hue. The old bar is unchanged |
| 5 | Choice answers D-09 only in part: the "strong pull to Ama" switch shows a medium override (rescue goes through, the Echo stays). The strong band (the Echo leaves the party) is not drawn | BOND-003 owns that outcome (D-03) |

## Verification status (v2)

See the README section "What was rendered and what was not". `qa-verifier` has not seen it.
