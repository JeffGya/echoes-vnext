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
