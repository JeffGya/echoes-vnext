# V2-ITEM-001b copy review (for Jeff)

Status: every "Suggested text" below is a PROPOSAL from an agent. Nothing here is approved (ANSWERS #89, D-56). You write the final text.
Source of the current lines: `tests/fixtures/PickupUiProposedCopy.json` (45 lines) and `CARD_LEFT` in `ui/components/ItemUiText.gd`.
Word rules still hold (ANSWERS #86): never "home", never "stage" (say "path"), what is not carried is "lost".
Not in this list: debug menu text. `refuse.frozen` stays empty (your decision, D-54).

## How to edit (STE)

1. Change only the column "Jeff's text".
2. Leave "Jeff's text" blank to approve the suggested text.
3. Write `keep` to keep the current text.
4. Write your own line to replace both.
5. Keep `%s` where it appears. The game fills it with an item name.
6. Do not change the Key column.
7. When "Suggested" equals "Current", the agent found no evidence for a change.

## Patterns found in your earlier edits

Evidence is the commits and documents named in each line. The evidence is thin for barks: you have not yet edited any pickup bark. Bark suggestions are therefore kept near the current text.

| # | Pattern | Evidence |
|---|---|---|
| P1 | Labels are short bare nouns and verbs. You drop "the" in buttons and place words: "Put in pack", "Pack", "Storehouse", "Travel pack" (agent offered "Put in the pack", "Travels with the party", "The Travel Pack"). Sentences keep "the": "The pack is full." | 1415ee19 (`docs/stories/v2-item-001/copy-approval-jeff.md`, column Pick) |
| P2 | You reject soft, poetic or new words and pick the blunt, plain word. "Destroy" over "Release it" and "Let it go". "Keep" over "Hold on to it". "Kind" over "Sort". "Count" over "Amount". "Drop to combine" over "Join the bundles". | 1415ee19 |
| P3 | You say "item" or "items", never "piece". You wrote "items" in `DEPART_LINE`, `DETAILS_EMPTY`, `R_TYPE`, `leave_risk` and `ITEMS_GROUP_LABEL`. | 1415ee19 |
| P4 | You remove helper lines that explain the screen: 15 lines marked `[remove]` (subtitles, hints, rule lines, modal lines). Fewer words, no second line. | 1415ee19 |
| P5 | One action keeps one verb everywhere. "Destroy" is the button, the token line ("1 destroy action left on this path."), the refusal ("No destroy actions left.") and the modal ("only 1 chance to destroy"). | 1415ee19 |
| P6 | Counts use numerals inside sentences: "1 destroy action left", "only 1 chance", "1 item can be lost". Exception: your pick for the single-piece value was the word "One" (`ONE_PIECE`). Mixed evidence. | 1415ee19 |
| P7 | Your own lines use contractions: "you can't reorganize your pack", "It's no longer there", "It's not smart to re-enter this quickly." You also write plain "is not" in other refusals. | 1415ee19; f39186dd (decisions D-107 in `docs/stories/v2-economy-004/decisions.md`) |
| P8 | Word rules: "lost" for what is not carried (you chose it over "left behind", W1 = B). "Path" and "Sanctum", never "stage" or "home". Exception you set yourself: the Resolve caption `Left behind.` for items left in the pickup event (D-97 d, D-98 e). | f39186dd (D-107, D-111); 7b659942 (D-97); 97ce0073 (D-98) |
| P9 | Among agent options you pick the shorter plain one: "Continue" (over "On to the next path"), "All of it earns less." (over a long version), "alive", "This path", "Echoes safe". | f39186dd (D-111) |
| P10 | Idiom-light everyday phrases are fine. You kept "Pulled back", "Made it through", "got out", although the agent flagged "Pulled back" as an idiom. | f39186dd (D-107); 1415ee19 (`CARD_SURVIVED`) |
| P11 | Direct and honest about risk, with hedges: "Escaping might be more difficult than expected. It might not be possible." "Not all of it will survive the escape. What cannot be carried will be lost." The pack bark must say the pack is full, not "hands are full". | f39186dd (D-107); decisions D-41 in `docs/stories/v2-item-001b/decisions.md` |
| P12 | Group voice in your own lines: "we" and "our" for the party in story lines ("Our task is not done.", "we still earn a small part"). System lines use "you" or no subject. | f39186dd (D-107, D-111 #10) |
| P13 | Sentences end with a full stop; buttons and short labels do not. Not fully consistent: `CARD_LOST` is "Lost" with no stop, `CARD_SURVIVED` has one. | 1415ee19 |
| P14 | You take "Leave" and "Stay" as button words yourself. | f39186dd (D-107 item 4 and addendum) |

Gaps (no evidence): how a barking Echo should sound beyond P7 and P11; whether Echo barks may use "pack" and "room" (they do now); any edit of an a11y line (you plan the accessibility pass later, D-91).

## Barks

Shown through the bark popup above the chooser, 1 or 2 short sentences.

| Key | Where the player sees it | Current text | Suggested text | Why (pattern + commit) | Jeff's text |
|---|---|---|---|---|---|
| bark.froze.0 | Chooser bark when it froze | Just grab it. Grab it and go. | Just grab it. Grab it and go. | No evidence for a change. | Just grab it. Let's get out of here. |
| bark.afraid.0 | Chooser bark, pack full, afraid | I want to leave here. | I want to leave here. | No evidence for a change. | - |
| bark.full.0 | Chooser bark, pack full | My pack is full. | My pack is full. | No evidence for a change. Says "pack", as D-41 requires (decisions D-41). | The pack is full |
| bark.full.1 | Chooser bark, pack full (second variant) | No room in the pack. I can't take more. | No room in the pack. I can't take more. | No evidence for a change. Contraction fits P7 (1415ee19, f39186dd). | There is no room in the pack. We can't take anymore |
| bark.fits.0 | Chooser bark, everything fits | Room for all of it. Good. | Room for all of it. Good. | No evidence for a change. | We have space. We will take it all |
| bark.fits.1 | Chooser bark, everything fits (second variant) | That's everything. Easy. | That's everything. Easy. | No evidence for a change. | It all fits|
| bark.some.0 | Chooser bark, only some fit | Took what I could carry. | Took what I could carry. | No evidence for a change. | We can't take all. |
| bark.some.1 | Chooser bark, only some fit (second variant) | I wish I had more room. | I wish I had more room. | No evidence for a change. | More room would be better. Let's take what we can. |
| bark.some_low.0 | Chooser bark, only some fit, low Standing (2 or less) | Is this one okay? I'll take this one. | Is this one okay? I'll take this one. | No evidence for a change. Note for you: "this one" appears twice. Edit if it reads odd aloud. | I choose this one. Let's take it. |
| bark.some_high.0 | Chooser bark, only some fit, high Standing (9 or more) | This one. Leave the rest. | This one. Leave the rest. | No evidence for a change. | This one is fine, leave the rest|

## Swap lines and prompt

| Key | Where the player sees it | Current text | Suggested text | Why (pattern + commit) | Jeff's text |
|---|---|---|---|---|---|
| line.swap_done | Line in the swap bar after a swap | Swapped. The other one stays behind. | Swapped. The other item stays behind. | P3: "item", not "one" (1415ee19). "Stays behind" matches your `Left behind.` caption (D-97 d). | Swapped |
| line.pick | Prompt pill at top centre while the player picks the first item | Pick one to trade. | Pick an item to swap. | P5: one verb for one action. The button says "Swap", the line says "trade" (1415ee19). P3: "item". | Choose an item to swap |
| leave.prompt | Question in the leave bar when Continue is pressed with items still on the ground | Leave these behind? | Leave these items behind? | P3: "items" (1415ee19). Keeps "behind" for event items (P8, D-97 d). | There are still items left. Leave these behind?|
| allow.swap_left | Token line in the pack strip, 1 swap left | 1 swap left on this path. | 1 swap left on this path. | No evidence for a change. It copies your line "1 destroy action left on this path." (P5, 1415ee19). | - |
| allow.swap_none | Token line, swap used | No swap left. | No swap left. | No evidence for a change. It copies "No destroy action left." (1415ee19). | - |
| a11y.swap_confirm | Screen-reader name of the confirm button; `%s` give up, `%s` take | Swap them: give up %s, take %s | Swap them: give up %s, take %s | No evidence for a change. Accessibility pass comes later (D-91). | - |

## Buttons

| Key | Where the player sees it | Current text | Suggested text | Why (pattern + commit) | Jeff's text |
|---|---|---|---|---|---|
| btn.swap | Details card, button next to Close | Swap | Swap | No evidence for a change. One short verb (P1, P5). | - |
| btn.swap_confirm | Swap bar, primary button | Swap them | Swap them | No evidence for a change. | Confirm |
| btn.keep | Swap bar, secondary button (cancel the swap) | Keep as it is | Keep | P1, P2: your `BTN_KEEP` is "Keep" (agent offered "Hold on to it"; 1415ee19). | - |
| btn.continue | Event controls, ends the event | Continue | Continue | You picked "Continue" yourself (P9, f39186dd D-111 #9). | - |
| btn.skip | Event controls, skips the intro | Skip | Skip | No evidence for a change. | - |
| btn.back | Board Back control during the swap (screen-reader name) | Back | Back | No evidence for a change. | -  |
| btn.close | Details card, closes the card | Close | Close | No evidence for a change. | - |
| btn.leave | Leave bar, secondary button | Leave | Leave | Your own word (P14, f39186dd D-107). |- |
| btn.stay | Leave bar, primary button | Stay | Stay | Your own word (P14, f39186dd D-107). | -|

## Place and count words

| Key | Where the player sees it | Current text | Suggested text | Why (pattern + commit) | Jeff's text |
|---|---|---|---|---|---|
| where.ground | Details card, where the item is | On the ground | Ground | P1: you chose bare nouns for place words ("Storehouse", "Pack"), agent had phrases (1415ee19). | - |
| where.carried | Details card, where the item is, when held by the Echo (core value `carried`; check use) | Carried | Carried | No evidence for a change. `where.pack` already shows "Pack" from `ItemUiText.WHERE_PACK`. | - |
| count.one | Details card, count of a single item | 1 piece | One | P3: "piece" is not your word (1415ee19). P6: your pick for this exact slot was "One" (`ONE_PIECE`, 1415ee19). Mixed evidence; "1 item" is the other option. | 1 piece |

## Refusal reasons

Shown as a tooltip on a blocked Swap (hover, focus, tap), D-87 b. `refuse.frozen` stays empty.

| Key | Where the player sees it | Current text | Suggested text | Why (pattern + commit) | Jeff's text |
|---|---|---|---|---|---|
| refuse.used | Blocked Swap, swap already used | The swap is used. | No swap left. | P5: your used-allowance line is "No destroy action left." (1415ee19). Matches `allow.swap_none`. | |
| refuse.has_room | Blocked Swap, the pack still has room | The pack has room. | The pack has room. | No evidence for a change. Same form as "The pack is full." (1415ee19). | There is space in the pack |
| refuse.nothing_left | Blocked Swap, no item left to swap | Nothing is left to swap. | Nothing is left to swap. | No evidence for a change. | - |
| refuse.same | Blocked Swap, the two items are the same | These two are the same. | These items are the same. | P3: "items" (`R_TYPE`: "Only similar items can be joined.", 1415ee19). | These are the same |
| refuse.no_target | Blocked Swap, no item can be swapped | Nothing here can be swapped. | No item here can be swapped. | P3: "item" (1415ee19). Weak: "Nothing here can be swapped." also reads fine. | - |
| refuse.frozen | Not shown (frozen chooser has no Swap button) | (empty) | (empty) | Your decision, D-54. Do not fill. | - |

## Screen-reader lines

Lower priority: you plan the accessibility pass later (D-91). Suggestions are small and only for word consistency.

| Key | Where the player sees it | Current text | Suggested text | Why (pattern + commit) | Jeff's text |
|---|---|---|---|---|---|
| a11y.sealed | Name of a sealed item | Sealed item | Sealed item | No evidence for a change. | Sealed |
| a11y.empty_slot | Name of an empty pack slot | Empty slot | Empty slot | No evidence for a change. Your 001a lines say "spot" for on-screen text ("This spot is taken."), but no evidence for the spoken name. | Empty spot
| a11y.on_ground | Item name suffix, item on the ground | , on the ground | , on the ground | No evidence for a change. | - |
| a11y.held_up | Item name suffix, item held up by the Echo | , held up | , held up | No evidence for a change. | - |
| a11y.in_pack | Item name suffix, item in the pack | , in the pack | , in the pack | No evidence for a change. Your spoken pack label is "Close the pack" (1415ee19). | - |
| a11y.details | Spoken part of the Swap and Close buttons | Item details | Item details | No evidence for a change. | - |
| a11y.board | Spoken name of the combat board after the fight | Combat board after the fight | Combat board after the fight | No evidence for a change. | - |
| a11y.pick_origin | Suffix on the first item picked to swap | , picked to trade | , picked to swap | P5: one verb, "swap" (1415ee19). | - |
| a11y.pick_partner | Suffix on an item that can be swapped with the picked one | , can be swapped with it | , can be swapped with it | No evidence for a change. | - |
| a11y.pick_twin | Suffix on an item that is the same as the picked one | , the same as the one picked | , the same as the one picked | No evidence for a change. |  - |

## Resolve row

| Key | Where the player sees it | Current text | Suggested text | Why (pattern + commit) | Jeff's text |
|---|---|---|---|---|---|
| CARD_LEFT (`ItemUiText.gd`) | Caption of a ghost tile on the Resolve card (items left or lost in the event); next to "Made it through." and "Lost" | Left behind. | Left behind. | No evidence for a change. You chose this caption (D-97 d, 7b659942). It follows "Made it through." in form (1415ee19). Note: you chose "lost" over "left behind" for the early leave (W1, f39186dd); the card now uses two words on purpose (D-98 e). Edit if you want one word. | - |

## Questions for you (none blocks the file)

1. Two words for what is not carried: "Lost" (stage items, W1) and "Left behind." (event items, D-97 d). Keep both?
2. `count.one`: "One" (your 001a pick) or "1 item"? The table suggests "One".
3. `where.carried`: the core may never emit it. The agent could not confirm use from `ui/`. Check before you spend time on it.
