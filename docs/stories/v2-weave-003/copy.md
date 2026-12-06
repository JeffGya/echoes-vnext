# V2-WEAVE-003 copy for review (for Jeff)

Status: APPROVED by Jeff on 2026-12-05. A `-` or a blank cell means "use the suggested text". The four lines Jeff wrote himself were used with small slips fixed (Jeff chose "Use fixed versions"). The final words live in `ui/components/thread/ThreadUiText.gd` and `tests/fixtures/ThreadUiApprovedCopy.json`. This file is the record. Change a word only with a new approval.

Final text of the four fixed lines:
- Loose reason: `A loose Thread can't be woven.`
- Reserve full hint: `The reserve is full. Weave a Thread to make space.`
- Unravel notice: `A Thread has unraveled. To prevent this, weave Threads regularly and make space.`
- Forgiven notice: `A Thread was about to unravel. Anansi has spared it this time. Make sure to take care of your Threads and weave regularly.`
Word rules still hold (ANSWERS #86): never "home", never "stage" (say "path"), what is not carried is "lost".
Not in this list: the Keeper intro story lines, "Weaving Rite", "Invitation", "Resolution", the `+N` rope chip. These are older words, not marked `[WORKING]`. Add a line at the end if you want to change any of them.

## How to edit (STE)

1. Change only the column "Jeff's text".
2. Leave "Jeff's text" blank to approve the suggested text.
3. Write `keep` to keep the current text.
4. Write `[remove]` to remove the line from the screen.
5. Write your own line to replace both.
6. Keep `%d` where it appears. The game fills in a number. Do not change the Key column.

## Patterns from your earlier edits that these suggestions follow

Source: `docs/stories/v2-item-001b/copy-review.md` (patterns P1 to P14) and `docs/stories/v2-item-001/copy-approval-jeff.md`.

| # | Pattern | Used here |
|---|---|---|
| P1 | Labels are short bare nouns and verbs. Sentences keep "the" ("The pack is full."). | Captions and the tag are bare. Sentences keep "the". |
| P2 | You pick the blunt plain word over a soft or poetic one ("Destroy", "Keep", "Kind", "Count"). | No "story", "slipping" or "house" words. |
| P3 | You say "item", never "piece" or "one" for a thing. | "Thread" is the name of the thing, so I use "Thread", not "one". |
| P4 | You remove helper lines that explain the screen (15 lines marked `[remove]`). | Lines 3, 9 and 12 have a shorter option or a `[remove]` suggestion. |
| P5 | One action keeps one verb everywhere. | "Weave" is the only verb for the rite. |
| P6 | Counts use numerals in sentences. | `%d` as numerals. |
| P7 | Contractions are fine in your own lines ("can't", "It's"). | "can't" in line 2. |
| P13 | Sentences end with a full stop. Labels and buttons do not. | Applied. |

## Weave screen

| Key | Where the player sees it | Current text | Suggested text | Why | Jeff's text |
|---|---|---|---|---|---|
| `weave.header.select` | Header of the Weave screen, step "pick". Code: `WeavingRiteScreen.gd` `_phase_title` | `[WORKING] Pick an Echo and a Thread` | Choose an Echo and a Thread | The picker below already says "Choose an Echo" and the buttons say "Choose". One verb for one action (P5). |-|
| `weave.loose_reason` | Second line of the name tag after you tap a loose Thread. Code: `LOOSE_REASON` | `[WORKING] A loose Thread cannot be used for a weaving rite.` | A loose Thread can't be used in the Weaving Rite. | Contraction as in P7. "Weaving Rite" is the screen name. Shorter option: "A loose Thread can't be woven." | A loose can't be woven |
| `weave.chosen_button` | Button on the Echo you chose, after the ◆ mark. Code: `CHOSEN_BUTTON` | `[WORKING] Chosen` | Chosen | Bare label (P1). The ◆ mark stays so the choice never depends on colour alone. |- |

## Name tag (Weave screen, Keeper intro and the hover text on a bead)

| Key | Where the player sees it | Current text | Suggested text | Why | Jeff's text |
|---|---|---|---|---|---|
| `thread.tag` | Tag beside a selected Thread. One function (`ThreadString.name_text`) feeds all three places. Pattern: virtue, then tier. | `[WORKING] Humility, Clean` | Humility, Clean | Bare nouns (P1). Alternative: "Humility · Clean". | Humility · Clean |
| `thread.tier.clean` | Tier word in the tag | Clean | Clean | No evidence for a change. | -|
| `thread.tier.compromised` | Tier word in the tag | Compromised | Compromised | No evidence for a change. |- |
| `thread.tier.broken` | Tier word in the tag | Broken | Broken | No evidence for a change. |- |

## Realm Select result block (after a Realm pays Threads)

| Key | Where the player sees it | Current text | Suggested text | Why | Jeff's text |
|---|---|---|---|---|---|
| `result.new` | Count line. Code: `TXT_NEW` | `[WORKING] New Threads: %d` | New Threads: %d | Label with a numeral (P1, P6). Alternative: "%d new Threads". | -|
| `result.none` | Line when the Realm paid none. Code: `TXT_NONE` | `[WORKING] No new Threads` | No new Threads | No evidence for a change. | -|
| `result.held` | Caption under the held beads | `[WORKING] Held` | Held | Bare noun (P1). | - |
| `result.loose` | Caption under the loose beads | `[WORKING] Loose` | Loose | Bare noun (P1). | - |
| `result.hint_full` | Hint when held is full and loose Threads wait. Code: `TXT_HINT` | `[WORKING] The reserve is full. Weave one Thread, and a loose one moves in.` | The reserve is full. Weave a Thread, and a loose Thread moves in. | Says "Thread" and not "one" (P3). Same form as "The pack is full." Shorter option (P4): "The reserve is full." | The reserve is full. Weave a Thread, to make space.|
| `result.totals` | Totals line. Four numbers: Threads, held, cap, loose. Code: `TXT_TOTALS` | `[WORKING] %d Threads · %d of %d held · %d loose` | %d Threads · %d / %d held · %d loose | Your earlier pick for numbers was "3 / 20 spots filled" (slash, not "of"). | |

## Sanctum notices (the tag that stays until you tap it)

| Key | Where the player sees it | Current text | Suggested text | Why | Jeff's text |
|---|---|---|---|---|---|
| `notice.unravel` | Tag after a Thread is lost. Code: `ThreadMomentPlan.TEXT_UNRAVEL` | `[WORKING] A Thread came undone.` | A Thread came undone. | Plain and short. The game already says "undone" for this state. | A Thread has unraveled. To prevent this regularly weave threads and make space. |
| `notice.forgiven` | Tag after the first loss is forgiven. Code: `TEXT_FORGIVEN`. This line is long for a tag (about 4 lines at 1280x720). | `[WORKING] A Thread was about to come undone. The first time, it gets one more chance.` | A Thread was about to come undone. This time it was spared. | Shorter and no rule explained (P4). The "first time" rule is in the game, not in the line. Even shorter: "A Thread was spared." | A Thread was about to unravel. Anansi has spare it this time. Make sure to take care of your Threads and Weave regularly.. |

## Extra lines you want to change

| Key | Where | Current text | Jeff's text |
|---|---|---|---|
| | | | |

## Questions for you (none blocks the file)

1. "Thread" or "Threads" is capitalised everywhere in the suggestions. Keep that?
2. Line `weave.header.select`: do you want a header at all on this step? You have removed header and subtitle lines before (P4). If yes, write `[remove]`.
3. The ◆ on the chosen Echo is a mark, not a word. Keep it as it is?

## Next step after you edit

Claude puts your lines in the code. Each approved line carries an `APPROVED (Jeff <date>)` marker. Claude also adds a fixture and a test that fails when an approved line changes without a new approval (ANSWERS #89). Claude then sends screenshots.
