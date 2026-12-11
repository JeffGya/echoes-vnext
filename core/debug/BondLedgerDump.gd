# res://core/debug/BondLedgerDump.gd
# TEMP V2-BOND-004 ledger, remove at story close.
# Read-only text listing of the live bond state, for the Phase A regression diff against main.
# Off unless the environment variable ECHOES_BOND_LEDGER is set. Writes user://bond_ledger_<value>.txt.
# Never writes save_data, never dispatches, never draws from an RNG.
class_name BondLedgerDump
extends RefCounted

static var _started: bool = false
static var _last_key: String = ""


## Called from the hooks. No-op when the variable is unset.
static func dump(flow_ctx: FlowContext, site: String) -> void:
	var tag: String = OS.get_environment("ECHOES_BOND_LEDGER").strip_edges()
	if tag.is_empty() or flow_ctx == null:
		return
	var cs: ConfigService = flow_ctx.config_service
	var bond_cfg: Dictionary = ConfigService.get_bond_cfg(cs)
	var body: String = render(flow_ctx.save_data, bond_cfg.get("thresholds", {}), bond_cfg.get("tier_cuts", []))
	var key: String = "%s|%s" % [site, body]
	if key == _last_key:
		return
	_last_key = key
	var safe: String = ""
	for i in range(tag.length()):
		var c: String = tag[i]
		safe += c if "abcdefghijklmnopqrstuvwxyz0123456789-_".contains(c.to_lower()) else "_"
	var path: String = "user://bond_ledger_%s.txt" % safe
	var f: FileAccess = null
	if _started and FileAccess.file_exists(path):
		f = FileAccess.open(path, FileAccess.READ_WRITE)
		if f != null:
			f.seek_end()
	else:
		f = FileAccess.open(path, FileAccess.WRITE)
	_started = true
	if f == null:
		return
	f.store_string("== ledger site=%s ==\n%s\n" % [site, body])
	f.close()


## The listing. Pure: reads `save_data`, returns text. Same input gives the same text.
static func render(save_data: Dictionary, thresholds: Dictionary, cuts: Array) -> String:
	var sanctum_v: Variant = save_data.get("sanctum", {})
	var sanctum: Dictionary = sanctum_v if sanctum_v is Dictionary else {}
	var roster_v: Variant = sanctum.get("roster", [])
	var roster: Array = roster_v if roster_v is Array else []
	var party_v: Variant = sanctum.get("active_party_ids", [])
	var party: Array = party_v if party_v is Array else []
	var bonds_v: Variant = sanctum.get("bonds", [])
	var bonds: Array = bonds_v if bonds_v is Array else []

	var names: Dictionary = {}
	var echoes: Array = []
	for e_v: Variant in roster:
		if e_v is Dictionary:
			echoes.append(e_v)
			names[str((e_v as Dictionary).get("id", ""))] = str((e_v as Dictionary).get("name", ""))
	echoes.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return str(x.get("id", "")) < str(y.get("id", "")))

	var lines: Array = []
	var party_sorted: Array = []
	for p: Variant in party:
		party_sorted.append(str(p))
	party_sorted.sort()
	lines.append("party: %s" % ", ".join(party_sorted))
	lines.append("echoes: %d" % echoes.size())
	for e: Dictionary in echoes:
		lines.append("echo %s | %s | emotion: %s | recovery_modifiers: %s" % [
			str(e.get("id", "")), str(e.get("name", "")),
			_flat(e.get("emotion", {})), _flat(e.get("recovery_modifiers", {}))])

	var pairs: Array = []
	for b_v: Variant in bonds:
		if b_v is Dictionary:
			pairs.append(b_v)
	pairs.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var kx: String = "%s|%s" % [str(x.get("actor_a", "")), str(x.get("actor_b", ""))]
		var ky: String = "%s|%s" % [str(y.get("actor_a", "")), str(y.get("actor_b", ""))]
		return kx < ky)
	var history_lines: Array = []
	var met_only_lines: Array = []
	for p: Dictionary in pairs:
		var a: String = str(p.get("actor_a", ""))
		var b: String = str(p.get("actor_b", ""))
		var s: int = int(p.get("strength", 0))
		var tier: int = BondService.get_tier(s, cuts if cuts.size() == BondService.DEFAULT_TIER_CUTS.size() else BondService.DEFAULT_TIER_CUTS)
		var met_v: Variant = p.get("met", {})
		var line: String = "pair %s (%s) <> %s (%s) | strength=%d | tier=%+d %s | type=%s | met=%s" % [
			a, str(names.get(a, "?")), b, str(names.get(b, "?")), s, tier,
			BondService.get_tier_name(tier), BondService.get_bond_type(s, thresholds),
			("yes" if (met_v is Dictionary and not (met_v as Dictionary).is_empty()) else "no")]
		if BondService.is_met_only(p):
			met_only_lines.append(line)
		else:
			history_lines.append(line)
	lines.append("pairs:")
	lines.append_array(history_lines)
	lines.append("met_only pairs:")
	lines.append_array(met_only_lines)
	lines.append("counts: pair_records=%d met_only_records=%d pair_records_with_history=%d" % [
		pairs.size(), met_only_lines.size(), history_lines.size()])
	return "\n".join(lines)


static func _flat(v: Variant) -> String:
	if not (v is Dictionary):
		return ""
	var d: Dictionary = v
	var keys: Array = d.keys()
	keys.sort()
	var parts: Array = []
	for k: Variant in keys:
		parts.append("%s=%s" % [str(k), str(d[k])])
	return " ".join(parts)
