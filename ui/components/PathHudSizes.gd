# res://ui/components/PathHudSizes.gd
# The path screen's bottom layout from mockup v4 (D-94), in one place: RealmShell draws the band, StageExploreScreen
# keeps its buttons and the camera frame above it, BondChoiceBar fills the slot between Sanctum and Advance.
# Shares of the logical height with a floor and a cap (ShareSize); presentation may override each key.
class_name PathHudSizes
extends RefCounted

## Full-width band that holds the party card and the Echo cards. 88 at 720 (mockup).
static func band_height(pres: Dictionary, logical_height: float) -> float:
	return ShareSize.px(pres, "path_band_height", logical_height, 0.1222, 88.0, 106.0)


## Clear space between the band top and the bottom of the Advance row. 72 at 720 (mockup: 632 - 560).
## The card barks sit in it.
static func band_gap(pres: Dictionary, logical_height: float) -> float:
	return ShareSize.px(pres, "path_band_gap", logical_height, 0.1, 48.0, 108.0)


## Slot between the Sanctum button and Advance, and the choice bar width. 644 at 720 (mockup).
static func bar_width(pres: Dictionary, logical_height: float) -> float:
	return ShareSize.px(pres, "bond_bar_width", logical_height, 0.894, 560.0, 860.0)


## Gap between the party card and the first Echo card, and between Echo cards. 12 at 720 (mockup).
static func card_gap(pres: Dictionary, logical_height: float) -> float:
	return ShareSize.px(pres, "path_card_gap", logical_height, 0.0167, 8.0, 14.0)


## Echo card width on the path: 280 (mockup) when the party fits, narrower so the whole party fits without a scroll bar, down to 176 (the whole posture word shows); a larger party scrolls.
static func card_width(pres: Dictionary, logical_height: float, room: float, count: int, gap: float) -> float:
	var full := ShareSize.px(pres, "path_card_width", logical_height, 0.3889, 280.0, 336.0)
	if count <= 0:
		return full
	return clampf(floorf((room - gap * float(count - 1)) / float(count)), 176.0, full)
