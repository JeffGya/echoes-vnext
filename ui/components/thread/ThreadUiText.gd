class_name ThreadUiText
extends RefCounted

## Every player-facing line of V2-WEAVE-003 that is not older text. Jeff approved each line on 2026-12-05
## (docs/stories/v2-weave-003/copy.md). A test compares every string with tests/fixtures/ThreadUiApprovedCopy.json.
## Change a word only with a new approval from Jeff, then change the fixture in the same commit (ANSWERS #89).

# Weave screen
const WEAVE_HEADER_SELECT := "Choose an Echo and a Thread"  # APPROVED (Jeff 2026-12-05)
const LOOSE_REASON := "A loose Thread can't be woven."  # APPROVED (Jeff 2026-12-05)
const CHOSEN_BUTTON := "Chosen"  # APPROVED (Jeff 2026-12-05)

# Name tag and hover. Virtue, then tier.
const TAG_FORMAT := "%s · %s"  # APPROVED (Jeff 2026-12-05)

# Realm Select result block
const RESULT_NEW := "New Threads: %d"  # APPROVED (Jeff 2026-12-05)
const RESULT_NONE := "No new Threads"  # APPROVED (Jeff 2026-12-05)
const RESULT_HINT_FULL := "The reserve is full. Weave a Thread to make space."  # APPROVED (Jeff 2026-12-05)
const RESULT_TOTALS := "%d Threads · %d / %d held · %d loose"  # APPROVED (Jeff 2026-12-05)

# Sanctum notices
const NOTICE_UNRAVEL := "A Thread has unraveled. To prevent this, weave Threads regularly and make space."  # APPROVED (Jeff 2026-12-05)
const NOTICE_FORGIVEN := "A Thread was about to unravel. Anansi has spared it this time. Make sure to take care of your Threads and weave regularly."  # APPROVED (Jeff 2026-12-05)


## The name tag text of a Thread. Used by the Weave screen, the Keeper intro and the bead hover.
static func tag(virtue: String, tier: String) -> String:
	return TAG_FORMAT % [virtue.capitalize(), tier.capitalize()]
