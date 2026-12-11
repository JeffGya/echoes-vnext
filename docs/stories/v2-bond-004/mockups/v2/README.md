# V2-BOND-004 mockup v2

Status: for Jeff's review. Replaces v1 (v1 stays untouched in `../v1/`).
Every player line is a WORKING LABEL, AGENT-WRITTEN, not approved (ANSWERS #89). Every number is a PROPOSED DEFAULT.
No Godot, no game code. Nothing is written to `assets/`. All art in `art/` is a copy of existing art.

## Open it

Open `index.html` in a browser. No server and no network are needed.
Each tab is one playable scene on the game's own screen. The master page has the same shell as `docs/visual-plans/combat-master-inventory.html`: header, nav tabs, one iframe per study.
Controls in the header (they reach every scene): size 1280x720 or 1920x1080, colour-blind filter, reduced motion.

| Tab | Status | What it is |
|---|---|---|
| Stop and choice | Playable | The path screen from the stage mockup v3. The party walks, an Echo is hurt, the party stops. The choice bar sits in the Advance row. Pick Go back or Keep going and watch the result. Switches: pack (empty, poor, typical, heavy), Keeper Standing (3 or 9), party (willing, reluctant, strong pull to Ama). |
| Next fight | Playable | The fight-entry card (the game's Before-combat modal) with a benched Ama. Then the combat board with no token and no turn-order row for her. |
| Forced leave | Playable | The last Echo is hurt and the other two already sit out. Pick Keep going: all sit out, the party pulls back, the Resolve card opens with the soft-defeat strip and the marked Thread. |
| Party and Resolve | Playable | The party screen, Bonds tab: only pairs that have met. Then the Resolve card with the floor and cap reason lines. |
| Options for Jeff | Option | Three options, each marked "Jeff accepts or cuts": rite preview, Sanctum spacing, crossing glow. |
| Reference | Reference | Quiet page: the bond line strip, line states, leans, waiting arch, benched vs dead vs disabled, contrast and sizes. |

## Files

| File | Use |
|---|---|
| `index.html` | Master shell |
| `s1-stop.html` to `s6-reference.html` | One scene each. Self-contained apart from the two shared kit files and `art/` |
| `bond-kit.css`, `bond-kit.js` | Shared blocks: path screen, Echo card, bond line, choice bar, Resolve card. Every scene uses them (one block, many users) |
| `art/` | Copies: stage board tiles, hazard tiles, cue overlays and arch glyph (stage mockup v3), the six stop glyphs, Thread rope and ball art (`assets/ui/`), Sanctum backdrop (`docs/concept_art/sanctum/`, shrunk to JPEG) |

Hash options for a still: `#size=1920&cb=grey&rm=1`. Scene 1 also takes `p=walk|choice|rescued|abandoned`, `pack=`, `st=`, `party=`, `auto=back|keep` (with `rm=1` it plays the whole answer at once). `speed=0.5` slows or speeds all timing.

## How a scene is built

The board, token, HUD, steps, Advance row and Echo bar are the stage mockup v3 layout with its art and type. Only these are new on that screen: the pack readout (from `PartyPackButton`), the bond rail under the Echo cards, the lean and distress marks on cards, the choice bar, the waiting state of the Advance button and of the arch.
The Resolve card follows `ResolveScreen.tscn` (banner, summary, chips, earnings, ledger, emotion list, Thread line, footer). The party screen follows `EchoPartyScreen.tscn` and the live `BondTierBar`. The fight-entry card follows `PrebattleModal.tscn`.

## What was rendered and what was not

Rendered as stills in headless Firefox and read by eye: every scene at 1280x720; scenes 1, 3 and 4 also at 1920x1080; greyscale on scene 3; every outcome of scene 1 (rescue, abandon, reluctant, strong pull) with reduced motion on, which plays the answer to its end state.
Not checked: animation timing (bar slide, guard underline fill, arch breath, bond brighten, coin chip rise, glow pulse; only the first steps of the walk were seen in a still), keyboard use (Tab, arrows, Enter, focus on Go back after the guard), pointer use, 960 width, Safari, Chrome, a screen reader. The code for these is in place and was read, not run.

## What Jeff checks

1. Stop scene: does the choice bar read as a note on the path, not a modal? Are both buttons equal? Do the costs read without words?
2. Is the Echo bar change acceptable (cards sit 7 px higher to make room for the bond rail)?
3. Benched card: clearly different from the other cards? (ink edge, lighter fill, drop, seat bar, "Sitting out" badge)
4. Five weights: read the Reference tab result. Ticks and tier name are needed.
5. Options: accept or cut each.
