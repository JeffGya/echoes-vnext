# V2-BOND-004 mockup v4 (accepted items only)

Status: for Jeff's review. v1, v2 and v3 are untouched. Every player line is a WORKING LABEL, AGENT-WRITTEN, not approved (ANSWERS #89). Every number is a PROPOSED DEFAULT.
No Godot, no game code, nothing written to `assets/`.
This version holds only what Jeff accepted (D-58 to D-60), plus one open option (crossing glow). Every rejected variant is removed from the scenes.

## Open it

Open `index.html`. Scene 1 hash options: `p=walk|choice|rescued|abandoned`, `open=0|1|2` (opens that card's popover), `party=`, `pack=`, `st=`, `auto=back|keep`, `bare=1`.

## What is in the mockup now

| Item | Where it shows | Status |
|---|---|---|
| A1: Echo popover with the real Bonds rows. Built as a general popover: header, health, titled sections. Bonds are the first section. | Scene 1, select a card | Accepted |
| B1: two small tags on the Echo card, "2 close" and "1 strained". Close = Friendly or higher. Strained = Wary or lower. Hidden when the card shows an Out or Needs help pill. | Scene 1 | Accepted |
| C: "Close to Efua: Sena Trusted, Kweku Friendly" inside the choice bar. The bar is 80 high. | Scene 1 stop, scene 3 stop | Accepted |
| D1: rite preview fallout. The chosen Echo is the heading. Others beneath with "Could strain" and "May be unsettled". "None of this is certain." | Scene 5 | Accepted |
| "Left behind" label on a Bonds row. One line on the main tab (Base on the party screen, Overview in the Sanctum drawer): "Was left behind on a path." or "Left Efua behind on a path." Not on roster cards. | Scene 4 | Accepted (D-60) |
| Top-left turn card without a panel: outlined cream text, soft vignette. | Every path scene | Accepted. **General screen change.** |
| Two bark kinds. Card barks: no name, above the card, stay until tap, Enter or Advance. Party barks: on the token, fade by themselves as today. | Scene 1, scene 3 | Accepted (D-59) |
| Out card: ink edge, lowered, grey portrait, "Out" pill. No board token. | Scenes 1, 2, 3 | Accepted |
| Advance right, quiet Sanctum button left; small party card with the glyph beside the name; real HP bar on cards | Path scenes | Accepted (v3) |
| Resolve as the game draws it, with a Bonds section as plain rows (real tier bar and reason line). Forced-leave Resolve with the new lines. | Scenes 3 and 4 | Accepted |
| Crossing glow on the Resolve tier bar | Scene 5 | **Open: Jeff accepts or cuts** |

Removed: B2, B3, the "None" summary switch, A2 side panel, D2 Resolve pair cards, the pair-card component, the Before form of the top-left card in the scenes, the vignette On/Off switch, the "Card height" switch on Resolve. The old top-left card appears only in the Reference tab (section 5) for comparison.

## Tabs

| Tab | Content |
|---|---|
| Stop and choice | Playable. Scenario switches only: scene, pack, Keeper Standing, party mood. |
| Next fight | Before-combat card as today. Fight with the Echo bar, out card, turn order without a panel. Board colour switch (three boards) and a review mark. |
| Forced leave | Last Echo hurt, then the existing Resolve with the new lines. "As today / With this story" and review marks show what is new. |
| Party, Sanctum and Resolve bonds | Real Bonds tab, Base / Overview tab with the D-60 line, Sanctum drawer, Resolve Bonds section. Switches: Echo, tab, left-behind state, a later-phase row, mark what is new. |
| Options | D1 rite preview (accepted). Crossing glow (open). |
| Bond display options | Every accepted item as "Decided: accepted" with where it appears and what it costs. Crossing glow with Accept / Cut / Undecided. |
| Reference | Card states, legibility on three boards (turn order, top-left card before and after), sizes, computed contrast. |

## General screen change (Jeff decides where each is built)

Advance and Sanctum button order, party card size, bark lane and the two bark kinds, top-left card without a panel, turn order without a panel, card-tap popover, out card variant. The out card also needs a benched list in the fight snapshot (today a benched Echo is not an actor, so the fight bar has no card for her).

## How barks work today

The party bark is one bubble on the token, 72 units above it. It fades in over 0.15 s, holds 2.5 s, fades out over 0.5 s. A new bark for the same actor replaces it. `BarkPopupLayer` has a `persist: true` flag that keeps a bubble until `clear_all()` or a replacing bark. Card barks can use it. New: a tap target on the bubble and an owner that clears card barks on Advance.

## Top-left card contrast (computed, lightest tile)

| Board | Cream text alone | With vignette at "Turn" | at "Exploring" | Old card |
|---|---|---|---|---|
| Ember red | 3.95 : 1 | 6.39 | 4.81 | 10.9 |
| Dust sand | 1.54 : 1 | 2.90 | 1.98 | 11.2 |
| Grove green | 3.05 : 1 | 5.20 | 3.79 | 11.0 |

On sand the text reads because of the dark outline (15.7 : 1), not the vignette.

## What was rendered and what was not

Rendered as stills in headless Firefox and read by eye after the removals: scene 1 (stopped with the popover; after Keep going), scene 2 (sand board with review mark), scene 3 (stop), scene 4 (Sanctum drawer Overview tab), the options tab (full first screen and the first two rows), and earlier in this version: scene 4 Base and Overview tabs, scene 5 D1, the Reference tab.
Not re-rendered after the removals: scene 4 Resolve and party Base tab, scene 5 glow, Reference, the master shell, the bottom of the options tab. Not checked at all: animation, the party bark fade, keyboard use, pointer use, 1920 x 1080, 960 x 540, colour filters, Safari, Chrome, screen reader.
`qa-verifier` has not seen it. Jeff has not seen it.
