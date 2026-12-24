# Tone of voice and copy rules (v1)

Status: FIRST VERSION, written 2026-12-09 from Jeff's edits on 5 stories (V2-ITEM-001a, V2-ITEM-001b, V2-WEAVE-003, V2-ECONOMY-004, V2-DIRECTIVE-002) and his answers on V2-STAGE-010. About 177 before/after pairs. Jeff owns this file. Agents propose changes to it; they never edit a rule alone.

Scope: every line a PLAYER reads (UI, why cards, logs, barks, banners, Anansi lines). Agents write player lines as PROPOSALS and stop (ANSWERS #89). Jeff approves every line.

This file is written in STE. The example lines are NOT STE. They follow the game voice below.

Order of authority: Jeff's word in chat, then this file, then `ANSWERS.md` #86 and #89, then agent habit. If two rules clash, ask Jeff.

---

## 1. Who speaks

| Voice | Where | Person | Tense | Notes |
|---|---|---|---|---|
| System | Buttons, labels, rules, refusals, counts, tooltips | No subject, or imperative to "you" | Present | Plain and literal. No atmosphere. |
| Narration | Why cards, logs, travel notes | Third person: "They" for the Echoes | Why card: present. Log: past. | Mild. One image at most. |
| Echo | Barks, shouts | "I" for the self. "We" for the party. | Present | Everyday words. No flavour, no hesitation. |
| Anansi | Snippets, banners, story moments | First person "I". Says "you" to the player. Says "them" for the Echoes. | Any | Wry, knowing, never tactical. See section 5. |

Rules:
1. The player is "you". The Echoes are "they" or "them". One name for one thing.
2. Default for the Echoes in cards and logs: "They". Use "the party" only where "They" would be unclear.
3. Never put the fault on an Echo. Fear and morale lines never read as a failing (D-40).
4. Use `{name}` only where the sentence needs one Echo. "Nobody" is fine when the sentence still works.

## 2. How Jeff edits (12 patterns)

Counts are rows in the sample. A pattern that rests on 3 pairs is marked thin.

1. **Cut the second line.** Most common edit. 15 of 79 item lines removed, about 10 more trimmed to one clause. Cut explanations, hints, reassurance and atmosphere.
   - "The pack is full. Make room first." became "The pack is full."
2. **Plain literal word over a soft or poetic word.** About 16 rows.
   - "Release it" became "Destroy". "Hold on to it" became "Keep".
3. **One verb for one action, everywhere.** "Destroy" is the button, the token line, the refusal and the modal.
4. **Labels and buttons are bare, in sentence case, with no "the".** 10 of 10 buttons and hints.
   - "The Travel Pack" became "Travel pack". "Put in the pack" became "Put in pack".
   - Full sentences keep "the". Proper names stay capitalised: Sanctum, Thread, Echo, Anansi.
5. **Concrete words and numerals.** "item", not "piece". "3 items can be lost", not "3 may be lost". Slash in counts: "3 / 20 spots filled".
6. **Add length only for a risk, a limit or advice.** All 9 longer picks did this.
7. **Echo lines use "we" for the party.** 6 of 9 barks moved from "I" to "we". An Echo speaking about itself says "I".
8. **Remove bark flavour.** 9 of 10 barks rewritten to short statements of fact.
   - "Room for all of it. Good." became "We have space. We will take it all".
9. **Everyday idiom is fine. Formal or mythic words on routine text are not.** Thin (8 lines).
10. **A concrete cause beats a vague one.** Thin (3 pairs).
    - "That is how I am." became "I was trained to wait for the right moment."
11. **Punctuation.** 20 of 25 sentences end with a full stop. 6 of 39 labels do. Contractions in spoken-feeling lines ("can't", "It's", "Let's"). No contraction in state lines ("This is not possible."). Exclamation mark: see section 7, open item 1.
12. **Shorter and more literal, but never the harshest option about death or blame.**
    - "%s did not make it back." was chosen over "%s is gone."

Patterns 13 to 18 come from V2-BOND-004 (Jeff, 2026-12-22 and 2026-12-23; `docs/stories/v2-bond-004/decisions.md` D-155, D-156, D-169, D-172, D-175, D-180). Each rests on 1 to 3 corrections.

13. **Say a name one time in one view.** Use a pronoun after the name.
    - The choice bar showed the name 3 times. "{name}'s nerves are on edge." became "Her nerves are shot."
14. **Pronouns follow the Echo's gender.** Never use a combined form ("him/her") on the screen.
15. **Join equal facts in one sentence.** Do not write one statement for each Echo.
    - Two statements became "Friendly with Delali and Ebo. Rival of Kofi."
16. **Name the real bond level.** Do not use a general or a judging word for a bond.
    - "bad bond" was rejected. "2 friends, 1 rival" became "2 Trusted, 1 Tense".
17. **An Echo that leaves or refuses says why.** The line states the cause and then the wish.
    - "Keep going. I will see you at the Sanctum." became "My nerves are shot. Go on without me."
18. **A cost is a word that the player can act on.** An unclear label with an icon does not explain a cost.
    - "Thinner" became "Bonds weaken". A choice shows one line of costs in words: "6 Ase · 2 Ekwan · Rest".

## 3. Line length (words)

| Line type | Range | Typical |
|---|---|---|
| Label, title | 1 | 1 |
| Button | 1 to 3 | 2 |
| Drop hint | 3 | 3 |
| Refusal | 2 to 9 | 5 |
| Status line | 2 to 11 | 6 |
| Why card (Jeff's own) | 4 to 11 | 6, one full stop each |
| Bark (Jeff's own) | 3 to 11 | 7 |
| Notice with advice | 13 to 23 | rare |

84% of the item lines have 5 words or fewer.

## 4. Where atmosphere is allowed

- **Plain, no atmosphere:** controls, labels, rules, refusals, counts, tooltips. Jeff removed atmosphere in about 12 of 12 such cases.
- **One mild image allowed:** why cards, logs, travel notes. Third person, present tense (why card), short.
- **Everyday idiom:** Echo speech.
- **Story and mythic words:** only in character lines and rare moments, case by case.
- **Anansi:** wry and knowing by design (section 5).

Test: if the line tells the player what to do, what a rule is or what a thing is, it is plain. If it tells what the party feels or what the world does, it may carry one mild image.

## 5. Anansi

Sources: Working GDD "Anansi's role" (`docs/Echoes vNext Working GDD.md` lines 66-79); GDD V2 Context "Anansi's role" (lines 99-116); GDD naming rule (line 1142); `data/stages/anansi_travel_snippets.json` (24 lines); `ui/overlays/RankUpOverlay.gd` narrative constants; V2-WEAVE-003 notice (Jeff, 2026-12-05); Jeff, 2026-12-09 (D-99 and chat).

### What the canon says he is
- Keeper of stories. Manipulator of the web.
- Ally, tempter and antagonist at once. The force that makes the game possible and dangerous.
- He plays with the Keeper and the Echoes. He is part of why stories can be recovered, and part of why recovery is never clean.
- His influence is uncertainty, bargains, irony, contradiction and misleading fragments.
- He is NOT a narrator, a mascot or a lore wrapper. He is a system-shaping presence.
- The GDD says: do not overclaim direct proxy language around Anansi.

### What this means for his lines
1. He speaks to the player. First person "I". The player is "you". The Echoes are "them" (Jeff, 2026-12-09).
2. He is never a helpful guide. A line never warns in a way that helps the player win. It is wry, knowing and never tactical.
3. He is amused, teasing and withholding. He may tell the truth and still hide the point ("I did not mention it").
4. He may be warm and a threat in the same line. A line does not say which one he is. Keep the ambiguity.
5. His image field is the web, threads, weaving, names, stolen stories, silence, dust, ground that remembers. Use that field. Do not use game vocabulary.
6. One line. No names. No numbers. No mechanical terms. He never names a trap, an ambush, a fight, a hazard or a stat.
7. He may say "I" about weaving, watching, leaving a little of himself behind. He does not give orders.
8. He speaks in everyday words with one image. The snippet file is the reference voice (examples: "Patience, patience. Even a web is built one thread at a time." and "I do enjoy watching someone else do the wandering for once.").
9. Several variations may exist for one moment, and the game rotates them (Jeff, 2026-12-09, ambush banner).
10. In system notices that name him as an actor, the system voice stays plain ("Anansi has spared it this time", Jeff, 2026-12-05). Those lines are system text, not Anansi speaking.
11. The Anansi voice never enters buttons, labels, rules or refusals. Those stay plain.
12. The Anansi text STYLE is for Anansi only. A notice from the game, for example "{a} and {b} grew closer.", uses the notice look (Jeff, 2026-12-22: "That is a notification not Anansi announcing anything.").

### Check each Anansi line against this list before you propose it
- Does it sound like a character who is ally, tempter and antagonist? Or only like a notification? (Jeff: "not just a notification for a regular narrator.")
- Does it help the player win? If yes, rewrite it.
- Does it use a game word, a name or a number? If yes, rewrite it.

## 6. Glossary

| Use | Do not use | Source |
|---|---|---|
| Destroy | Release it, Let it go, discard | 001a |
| Keep | Hold on to it | 001a |
| Kind | Sort | 001a |
| item(s) | piece, bundle | 001a |
| stack, "Full stack" | bundle | 001a |
| spot | slot, socket, place | 001a |
| Storehouse, Travel pack, pack | Sanctum storage, Party pack | 001a |
| Supply (kind name) | Consumable | 001a |
| Swap | trade | 001b |
| unraveled | came undone | 003 |
| path | stage | ANSWERS #86 |
| Sanctum | home | ANSWERS #86 |
| lost | left behind (except the Resolve ghost tile) | D-107 |
| task | objective | D-107 |
| gathered, earned, found | banked, settled, won | D-04, D-111 |
| did not make it back | gone, dead | D-111 |
| Keeper | "Directive" in player text | D-66, D-68 |
| village | house (summon screen) | `summon_price_text.json` |
| Out, "Stays behind" (an Echo that stays behind for the rest of the path) | Echo out, benched | BOND-004 D-155, D-156 |
| "Left behind" (the bond mark between two Echoes) | abandoned | BOND-004 D-155 |
| grew closer, grew apart | bond up, bond down | BOND-004 D-155 |
| Bonds weaken | Thinner | BOND-004 D-175 |
| the bond level name (Trusted, Tense, Rival) | good bond, bad bond | BOND-004 D-156 |

Hazard damage words (Jeff, 2026-12-09): do NOT use "hurt", "wounded" or terms like them. Say what the ground does ("The Ground burns!"), not what the body suffers. Also avoid "health".

Approved world vocabulary: Echo, Ase, Ekwan, Thread, Weaving Rite, Realm, Grade, Gear, Relic, Material, Retreat, Sanctum, Storehouse, Travel pack, Keeper, Anansi.

## 7. Open items (Jeff decides)

1. Exclamation marks. Jeff wrote "The ground burns!" on 2026-12-09 (he fixed the capital G as a spelling slip). No earlier line of his has one. Is the exclamation mark a new allowance for hazard events, or a one-off? Until he says, agents use none in new proposals.
2. Spelling: D-68 (October) uses UK ("honoured"). Later lines use US ("unraveled", "organize"). Pick one.
3. "Count" or "Amount": the item copy file shows "Amount", the live game shows "Count". "Count" is live.
4. "piece" vs "item": Jeff wrote "1 piece" in 001b (D-104). That is newer than "item, never piece".
5. "Select an item" (001a) and "Choose an item" (001b). "Choose" is newer.
6. Missing final full stops in some barks: style or slip? Unknown.
7. "Left behind" and "Lost" both live. Both are Jeff's choice.
8. Anansi: only one Jeff decision exists (D-99 plus the rotating set). Add more evidence as Jeff edits more Anansi lines.

## 8. How agents use this file

1. Read sections 1 to 6 before you propose any player line.
2. Mark each line `PROPOSAL, not approved`. Give 2 candidates. Cite the pattern number for each (for example "pattern 2").
3. Check each line against the glossary and ANSWERS #86 (no "stage", no "home").
4. Put the full proposal in your reply. A file is optional.
5. When Jeff approves a line, it goes to an approved-copy fixture in `tests/fixtures/`. The code carries `# APPROVED (Jeff <date>)`.
6. When Jeff corrects a line, record the pattern here (section 2) and in `docs/LESSONS.md`.

---

## 9. Evidence from the past PRs

Sample: 5 stories, 7 PRs (#106, #107, #123, #125, #127, #140, #146), about 177 before/after pairs, about 116 of which Jeff changed or removed. The sample is below the 6 stories first requested.

### Sources
| Source | Pairs | Result |
|---|---|---|
| `docs/stories/v2-item-001/copy-approval-jeff.md` (#127) | 79 | 15 removed, 46 changed, 18 same |
| `docs/stories/v2-item-001b/copy-review.md` (#140) | 45 | 18 Jeff-edited, 27 accepted |
| `docs/stories/v2-weave-003/copy.md` (#146) | 15 | 5 Jeff-written, 10 accepted |
| `docs/stories/v2-economy-004/phase6-ux-copy-*.md` and D-107, D-110, D-111 (#125) | 23 | options A/B/C against his picks |
| `data/shouts/stop_short_text.json` (#100, #123) | about 13 | placeholder against final |
| Directive picker text, D-34 (#106, #107) | 2 | agent text against Jeff's rewrite |
| `data/ui/stage_why_text.json` (#107) | 22 lines | Jeff wrote them (D-68). No pre-edit text exists. |

Not found: no earlier tone document; no Jeff edit of an Anansi line before 2026-12-09; no pre-edit agent text for the 22 why-card lines. PRs are squashed, so the pairs come from the Suggestion and Pick columns in his files, not from git authors.

### What Jeff rejects most, ranked
1. A second explaining or reassuring line (about 25 cuts or trims).
2. Soft, poetic or new words: release, rests, bundle, sort, "as full as it gets", "set it down" (about 16 rows).
3. "the" in labels and buttons (10 of 10).
4. Flavour or hesitation in barks: "Good.", "Easy.", "I wish", "Is this one okay?" (5 or more of 9).
5. "I" in a party-level bark (6 of 9).
6. "piece" and vague pronouns such as "Someone is using it." (6 rows).
7. Mythic text on a routine instruction (2 of 2, the Directive picker).
8. "may" in a risk count: "3 may be lost" became "3 items can be lost" (3 rows).
9. Vague causes: "That is how I am." (2 of 2).
10. The agent's recommended option. He took the recommended option unchanged in 1 of 10 rows in D-111.

### More before/after pairs
| Agent | Jeff | Pattern |
|---|---|---|
| "Heavy with all they carry. Some of it may not come back." | [remove] | 1 |
| "Nothing is lost, and nothing is earned. The stage waits." | "Withdrawing. Back to the path." | 1, 2 |
| "The land will speak if you give it time. Move with patience." | "Watch your step before you move. Proceed with patience." | 2, 4 |
| "Something rests there. Choose an empty place." | "This spot is taken. Choose an empty spot." | 2 |
| "3 may be lost." | "3 items can be lost" | 5 |
| "I wish I had more room." | "More room would be better. Let's take what we can." | 7 |
| "Is this one okay? I'll take this one." | "I choose this one. Let's take it." | 8 |
| "The party lost, but the fight still earns a small part." | "This one was lost, but we still earn a small part." | 7 |
| "Braces / Watches / Holds" (stop titles) | "Digs in / Looks first / Sticks close" | 9 |
| "I am too afraid to go this far." | "My nerves are shot, I am not going closer." | 9 |
| "That is how I am." | "I was trained to wait for the right moment." | 10 |
| "%s is gone." | "%s did not make it back." | 12 |

### Contradictions found in his own edits (newer wins unless Jeff says otherwise)
- "Count" (live) against "Amount" (the 001a file). "Count" is live.
- "item, never piece" against his own "1 piece" in 001b (D-104). The newer line is "piece" for one item in that count line.
- UK "honoured" (D-68, October) against US "unraveled", "organize" (later). Open: section 7 item 2.
- "Select an item" (001a) against "Choose an item to swap" (001b). "Choose" is newer.
- The full-pack refusal: "The pack is full." and "The pack is full. Free up a spot first". Only the first is in the fixture.
- "Left behind." (event items) and "Lost" (path items) both live.

### How he marks files
`keep`, `-` or a blank cell (accept the suggestion), `[remove]`, `[should not be possible remove]`. In 001a he also retyped an accepted line in the Pick column (18 times). The orchestrator fixes typos at approval time ("destory", "availble", "Thatspot", "this this").

### Approved V2-STAGE-010 lines (2026-12-09, chat answers; code and fixture not yet updated)
| Slot | Line |
|---|---|
| Why card, noticed | "{name} spots bad ground ahead." |
| Why card, missed | "Nobody saw it in time." |
| Why card, slipped | "The ground has given way." |
| Why card, held | "The ground restricts. They can't move." |
| Why card, burned | "The ground burns!" |
| Stop title `held_up` | "They are held up." |
| Known and slowing | "The ground looks wrong. They slow down." |
| Log, noticed and avoided | "{name} spotted bad ground. They went around it." |
| Log, missed and triggered | "Nobody saw it in time. The ground gave way under them." |
| Why card, unstable ground, no side cell | "The ground shifts. It holds." |
| Log, missed binding | "Nobody saw it in time. Something held on to them." |
| Log, missed burning | "Nobody saw it in time. The ground burned them." |
| Ambush banner (Anansi, rotating set) | "Someone was expecting you. I did not mention it." / "Not every welcome is a kind one." / "Careful. Someone here has been very patient." |
