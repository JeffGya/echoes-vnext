# V2-BOND-004 mockup v3

Status: for Jeff's review. Built from Jeff's review of v2 (decisions D-55, D-56) and the bond display decision D-57. v1 and v2 are untouched.
Every player line is a WORKING LABEL, AGENT-WRITTEN, not approved (ANSWERS #89). Every number is a PROPOSED DEFAULT.
No Godot, no game code. Nothing is written to `assets/`. `art/` holds copies of existing art (as in v2).
The injured Echo is called Efua in v3 (v2 used another name). The friends are Sena and Kweku.

## Correction received during the build

The drawn bond line is dropped. The game already shows bonds in the Bonds tab of the Echo party screen and in the Sanctum Echo details drawer: partner name, tier name, and the existing `BondTierBar` (11 steps). v3 reuses those rows everywhere and adds only a short text label on a row ("Left behind"). No bond web. Options B, C and D (below) are offered for Jeff to accept or cut.

## Open it

Open `index.html`. Same shell as v2. Hash options for a still: `#size=1920&cb=grey&rm=1`. Scene 1 also takes `p=walk|choice|rescued|abandoned`, `dv=pop|side`, `opt=none|B|C`, `open=0|1|2` (opens the details of that card), `party=`, `pack=`, `st=`, `auto=back|keep`. Add `bare=1` to hide the control strips.

| Tab | Status | What it shows |
|---|---|---|
| Stop and choice | Playable | Path screen with the new layout. Select a card to open the compact details (popover or side panel). Two barks at once. Out style on the card after Keep going. Switches for options B and C. |
| Next fight | Playable | The game's own Before-combat card (unchanged, no party list). Then the fight with the Echo bar as the game draws it: cards centred, no party card, Efua's card in her slot with the out style, no token. Turn order without a panel, three board colours. |
| Forced leave | Playable | Last Echo hurt, Keep going, then the existing Resolve card (scout-return layout) as today and with this story. Review marks show the new lines. |
| Party, Sanctum and Resolve bonds | Playable | Real Bonds tab on the Echo party screen; Sanctum details drawer; Resolve card with a Bonds section (floor and cap reasons as plain text). |
| Options | Option | Rite preview with text fallout ("May strain: Efua and Sena."), pair-card variant (option D), crossing glow. |
| Bond display options | Option | Every bond display option side by side on its real screen, same story, with Accept / Cut / Undecided. |
| Reference | Reference | Card states, turn-order legibility on three boards, sizes, measured contrast. |

## What changed from v2 (Jeff's list)

| # | Jeff's change | v3 |
|---|---|---|
| 1 | Advance right, Sanctum left and quieter | Done. Advance 170 x 56 gold on the right. "To the Sanctum" 150 x 48, outline only. **General screen change.** |
| 2 | Turn order: no heavy background | Panel removed. Cream text with a dark outline. Optional soft vignette. Tested on ember, sand and green boards (Reference, scene 2). **General screen change** (every fight). |
| 3 | Smaller party card, glyph by the name | 52 high, fits its text, arch glyph right of "The party". **General screen change.** |
| 4 | Health on the other cards | Real HP bar (EchoCardItem: dark bar, pale fill, "HP n/max"). The real stage card already shows it when the snapshot has hp; `StageExploreSnapshotBuilder` already sends `hp` and `max_hp`. So this is probably no code change. Confirm in game. |
| 5 | No bond rail; select a card for compact details | Rail and lean marks gone. Select a card: popover over the card, or a side panel. Content: name, status, health, Bonds rows (real row, smaller bar). |
| 6 | Barks above their Echo card, no auto-dismiss | Bark sits in a lane above its card with a tail and the speaker's name. Stays until the player taps it (Enter works) or presses Advance. Two barks show at once. **General screen change** (all stage barks). The lane costs 57 logical units of height. |
| 7 | No party prompt; out style at once | The real Before-combat card has no party list (v2 invented one). It is shown unchanged. The out style shows on the card at once and stays. |
| 8 | Forced leave: no new component | The existing Resolve card. New: one line of text, " · Out" on the Echo rows, the Thread line text with the existing compromised bead art. |
| 9 | Bond line symbol removed | Real Bonds rows everywhere. Rite preview fallout is text. |
| 10 | Sanctum spacing cut | Cut. Rite preview and crossing glow stay as options. |

## The out style (one style)

Ink edge 3 px (the normal card has a gold edge), lowered 5 px in the bar, grey portrait, dim health bar, ink "Out" pill on the status line. It is the same card in the path bar, in the fight and (as text) on the Resolve rows. No board token, no turn-order row.

## The real combat layout (checked in `RealmShell.gd`, `CombatBoardScreen.tscn`)

The fight has an Echo card list: the shell Echo bar under the board, built from `data.actors` where faction is "echo". The party card is hidden in a fight. A benched Echo is not an actor, so **today she has no card in a fight**. The mockup shows her card in her own slot. This needs a snapshot source for benched Echoes (a list in the encounter snapshot) and an out variant in `EchoCardItem`. Route to `mechanics-developer`.

Another finding: today a tap on an Echo card in a fight selects the board token (camera). A details panel on that tap would clash. v3 shows the panel on the path only.

## General screen change (out of line with BOND-004)

These change screens for every situation, not only bond stops. Jeff decides where each is built.

| Change | Screens it touches | Notes |
|---|---|---|
| Advance on the right, quiet Sanctum button on the left | Path screen, all situations | Also moves the order of focus. |
| Party card smaller, glyph beside the name | Path Echo bar, all situations | `EchoCardItem` party variant and `StopGlyph` position. |
| Barks above their Echo card, stay until dismissed | All stage barks | Needs a bark lane (57 units) and a dismiss rule. Barks that must not wait (hazard barks while walking) need a decision. |
| Turn order without a panel | Every fight | `InitiativePanel` style; outline on Labels. |
| Health on Echo cards | Path | Probably already true. Confirm. |
| Echo card tap opens a details panel | Path, all situations | Today a tap on a card with a stop mark opens the why card. |
| Out card style | Path bar, fight bar | Used by every benched Echo. Needs `EchoCardItem` variant. |
| HP label contrast | All Echo cards | Finding only, not changed here. |

Only the Bonds section on Resolve, the "Left behind" and "Out" labels, the Thread line text, the choice bar, and the options B, C, D belong to BOND-004 itself.

## Options for Jeff (accept or cut)

| Option | Where | Cost |
|---|---|---|
| A. Pair list in compact details (popover or side panel) | Path, on card select | Reuse of the real row. New: the panel frame. |
| B. Summary line on the path card ("2 close, 1 strained") | Path | New text and one counting rule. |
| C. Closest-to-her strip in the choice bar | Stop only | New small strip. |
| D. Pair cards (two portraits, tier name between) | Rite fallout, Resolve changes | New small component. |
| Rite preview fallout (text) | Weaving Rite | One Label block. |
| Crossing glow | Resolve | One tween on the existing bar. Also builds hysteresis (D-50). |

## What was rendered and what was not

Rendered as stills in headless Firefox and read by eye: every scene at 1280 x 720 (scene 1 in the stop, rescued, reluctant, abandoned, popover, side panel, options B and C; scene 1 also at 1920 x 1080 with the full walk and Go back played at reduced motion); scene 2 on all three boards with the vignette on; scene 3 both views; scene 4 all three views, rows and pair cards; scene 5 both options; the bond options tab; the Reference tab; the master shell.
Not checked: animation timing (walk, bark pop-in, glow), keyboard use (Tab, Enter, Esc, focus return), pointer use, 960 x 540, the Hash colour filters (not re-run), Safari, Chrome, screen reader. Code for these is in place and was read, not run. The crossing glow static ring was not seen (timing of the still).
`qa-verifier` has not seen it. Jeff has not seen it.

## Known weak points

- The Sanctum drawer layout is approximate; the rows follow `SanctumScreen.gd`.
- The Resolve for a forced leave is the scout-return layout, chosen because `VentureController` settles an early leave into it. Not confirmed with Jeff.
- The compact panel popover covers part of the Advance row and the Steps row while open.
- The mockup puts a white glow behind the HP label. The game does not. See Reference, section 4.
- At 960 x 540 the new vertical stack leaves about 176 units for the board. Needs a check in the build.
