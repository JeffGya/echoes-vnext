# res://ui/components/BondChangeRow.gd
# One changed pair on the Resolve Bonds section: the shared BondRow in "from -> to" mode, plus the reason line.
# Every word comes from the snapshot row (BondService); the pair and a11y formats come from StageWhyText.
class_name BondChangeRow
extends VBoxContainer

## Gap between the pair line and its tier bar (mockup v4 s4: the bar sits close under the line; D-119).
const _PAIR_TO_BAR_GAP := 2

@onready var _row: BondRow = %BondRow
@onready var _reason: Label = %ReasonLabel


## `change` is one entry of the Resolve card's bond_changes[]. Call after the row is in the tree (the pulse needs it).
## `replay` is true when the same card is drawn again: the crossed step shows the static ring and does not pulse a second time.
func set_change(change: Dictionary, replay: bool = false) -> void:
	var names := { "a": str(change.get("a_name", "")), "b": str(change.get("b_name", "")),
		"from": str(change.get("tier_from_name", "")), "to": str(change.get("tier_to_name", "")) }
	_row.set_stacked(true)
	_row.add_theme_constant_override("separation", _PAIR_TO_BAR_GAP)
	_row.set_entry({ "name": _fill(StageWhyText.text("ui", "resolve_bond_pair"), names), "tier": int(change.get("tier_to", 0)),
		"tier_name": names["to"], "tier_from_name": names["from"], "bond_type": str(change.get("bond_type", "")) })
	var reason := str(change.get("reason_text", ""))
	_reason.text = reason
	_reason.visible = reason != ""
	var key := "resolve_bond_a11y" if names["from"] != names["to"] else "resolve_bond_a11y_same"
	accessibility_name = _fill(StageWhyText.text("ui", key), names) + (" " + reason if reason != "" else "")
	if change.get("crossed", false) == true:
		_row.tier_bar().call("mark_crossing", StopMarkMotion.reduced or replay)


## Row height is a minimum for the pair line and the bar; the reason text and the wrap width are px from the screen's profile.
func set_sizes(row_px: float, reason_px: int, wrap_px: float) -> void:
	_row.custom_minimum_size.y = row_px
	_reason.add_theme_font_size_override("font_size", reason_px)
	_reason.custom_minimum_size.x = wrap_px


func bond_row() -> BondRow:
	return _row


func reason_text() -> String:
	return _reason.text if _reason.visible else ""


static func _fill(format: String, values: Dictionary) -> String:
	return format.format(values)
