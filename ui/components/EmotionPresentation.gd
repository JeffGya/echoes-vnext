class_name EmotionPresentation
extends RefCounted

const DEFAULT_STATUS: String = "hesitant"
const LIVING_TREE_THEME: Theme = preload("res://assets/theme/LivingTreeSystem.tres")
const STATUSES: Array[String] = [
	"radiant", "whole", "grounded", "uncertain", "hesitant",
	"burdened", "pressed", "strained", "fraying", "hollow",
]

static func normalize(status: String) -> String:
	var normalized := status.strip_edges().to_lower()
	return normalized if normalized in STATUSES else DEFAULT_STATUS


static func display_name(status: String) -> String:
	return normalize(status).capitalize()


## The bright status colour, for dots, fills and tokens. Words use text_theme().
static func color(status: String) -> Color:
	return LIVING_TREE_THEME.get_color(&"font_color", StringName("EmotionStatus%s" % display_name(status)))


## `neutral_border` picks the flash variation: the same fill and label, a neutral grey border instead of the word's own.
static func chip_theme(status: String, neutral_border: bool = false) -> StringName:
	return StringName(("EmotionChipFlash%s" if neutral_border else "EmotionChip%s") % display_name(status))


static func chip_label_theme(status: String) -> StringName:
	return StringName("EmotionChipLabel%s" % display_name(status))


static func text_theme(status: String) -> StringName:
	return StringName("EmotionStatusInk%s" % display_name(status))
