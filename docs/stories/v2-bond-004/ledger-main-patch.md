# BOND-004 Phase A: temporary bond ledger, `main` patch

TEMPORARY. Read-only. Never commit this to `main`. Drop it into a scratch checkout of `main` for the regression playtest, then delete the checkout changes.
The branch copy is `core/debug/BondLedgerDump.gd` and prints the same format. This copy uses only `main` APIs (`SocialGraphService`, `ConfigService.get_bond_thresholds_cfg`).
Checked on `main` (commit b3ee70c6): compile check clean, `snapshot_contract` 8/8 with the hooks in place, sample output produced.

## Step 1. Add the file

Create `core/debug/BondLedgerDump.gd` (new folder) with the exact text under "File body" below.
Then run once, in the `main` checkout: `godot --headless --import --path <main checkout>` so the new `class_name` is registered.

## Step 2. Add two hook lines

| File | Where | Line to add (keep the tabs) |
|---|---|---|
| `core/state/flow/states/sanctum/SanctumSnapshotBuilder.gd` | Directly after line 38, `static func build(flow_ctx: FlowContext, t: int) -> Dictionary:` (1 tab) | `	BondLedgerDump.dump(flow_ctx, "sanctum_snapshot")  # TEMP V2-BOND-004 ledger, remove at story close` |
| `core/runtime/FlowRuntime.gd` | Directly after line 1883, `			_open_pickup_event(final_snap, t)` (3 tabs). The new line has 2 tabs, so it runs after every combat result, not only a win. | `		BondLedgerDump.dump(flow_ctx, "combat_result")  # TEMP V2-BOND-004 ledger, remove at story close` |

The line numbers are the numbers at `main` b3ee70c6. If they moved, use the text anchors above.

## Step 3. Use it (same on both checkouts)

1. Start the game with the variable set: `ECHOES_BOND_LEDGER=main godot --path <main checkout>`. On the branch use `ECHOES_BOND_LEDGER=branch`.
2. The variable value is the label. It sets the file name: `user://bond_ledger_<label>.txt`.
   On macOS: `~/Library/Application Support/Godot/app_userdata/echoes-vnext/bond_ledger_<label>.txt`.
3. The file is emptied at the first dump of each launch. A block is skipped when it is identical to the previous block from the same call site.
4. Play the Phase A scenarios with the same seed and the same actions. Quit.
5. Compare. The `met=` field is the last field of a pair line and is `n/a` on `main`. Remove it before the diff:

```
cd "$HOME/Library/Application Support/Godot/app_userdata/echoes-vnext"
sed 's/ | met=.*//' bond_ledger_main.txt   > /tmp/ledger_main.txt
sed 's/ | met=.*//' bond_ledger_branch.txt > /tmp/ledger_branch.txt
diff /tmp/ledger_main.txt /tmp/ledger_branch.txt
```

Expected differences that are NOT defects:
- Lines under `met_only pairs:` and the `pair_records` and `met_only_records` numbers: the branch records a pair when two Echoes meet. `main` never does. `pair_records_with_history` must match.
- Block count can differ only if one build calls the snapshot builder with different state in between. Compare block by block.

## Step 4. Remove

Delete `core/debug/BondLedgerDump.gd` (and its `.uid`) and the two hook lines. Or discard the scratch checkout.

## File body (`core/debug/BondLedgerDump.gd` on `main`)

```gdscript
# res://core/debug/BondLedgerDump.gd
# TEMP V2-BOND-004 ledger, remove at story close.
# Read-only text listing of the live bond state. MAIN copy: same output format as the branch copy.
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
	var body: String = render(flow_ctx.save_data, ConfigService.get_bond_thresholds_cfg(cs), [])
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
		var tier: int = SocialGraphService.get_tier(s)
		var line: String = "pair %s (%s) <> %s (%s) | strength=%d | tier=%+d %s | type=%s | met=%s" % [
			a, str(names.get(a, "?")), b, str(names.get(b, "?")), s, tier,
			SocialGraphService.get_tier_name(tier), SocialGraphService.get_bond_type(s, thresholds), "n/a"]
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
```
