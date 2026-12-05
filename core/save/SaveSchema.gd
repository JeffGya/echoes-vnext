extends RefCounted

class_name SaveSchema

# Increment only when the meaning/structure of the save changes.
const SCHEMA_VERSION: int = 1

#Default save path (single-slot strategy, stored in a folder for autosave/backup support)
const DEFAULT_SAVE_PATH: String = "user://saves/slot_01.json"

# Player-seen UI flags. Additive: an old save has no "ui_flags" and reads every flag as false.
const UI_FLAGS_KEY: String = "ui_flags"
const LEDGER_SEEN_KEY: String = "result_ledger_seen"

static func ledger_seen(save: Dictionary) -> bool:
	var flags_v: Variant = save.get(UI_FLAGS_KEY, {})
	return flags_v is Dictionary and (flags_v as Dictionary).get(LEDGER_SEEN_KEY, false) == true

static func make_new_save(root_seed: int, app_version: String = "vNext-dev") -> Dictionary:
	# Creates a new save dictionary that conforms to the schema.
	# Keep this stabel and addive over time (avoid breaking changes).
	var now := int(Time.get_unix_time_from_system())

	return {
		"schema_version": SCHEMA_VERSION,
		"first_boot": true, # Used to determine if this is a new save or loaded save (for first-time user experience)
		"meta": {
			"created_at_unix": now,
			"last_saved_at_unix": now,
			"save_generation": 0,
			"app_version": app_version
		},
		"campaign": {
			"root_seed": root_seed, # legacy / still used by validate
			"tick": 0,
			"seed_root": "legacy:%d" % root_seed,
			"seed_source": "imported"
		},
		"flow": {
			# Durable pending resolve/return payload. {} = no pending result.
			# Written and consumed by PendingResultService; resume reads it to rebuild run context.
			# Shape when populated:
			# {
			#   version:int, result_id:String, status:"pending_resolve"|"pending_return",
			#   source:String, outcome:"victory"|"defeat"|"partial"|"withdrawal"|"standoff", created_t:int,
			#   realm_id:String, realm_run_count:int, stage_id:String, stage_index:int,
			#   encounter_id:String, objective_index:int, stage_complete:bool,
			#   objectives_remaining:int, intel:{}, economy:{}, progression:{},
			#   emotion_summary:[], bond_outcome:{}, vow_outcome:{}, thread_outcome:{},
			#   resolve_data:{}, next_action:{}
			# }
			"pending_result": {},
		},
		"onboarding": {
			"chapter_one_complete": false,
			"chapter_one_step": "invocation",
			"fragment_options": [],
			"heard_fragments": [],
			"selected_fragment": "",
			"name_options": [],
			"keeper_intro_complete": false,
			"keeper_intro_step": "",
			"keeper_trial_phase": "ready",
			"keeper_trial_rewind_used": false,
			"first_thread_id": "",
			"first_trial_rewards_granted": false,
			"awakening_choice": "",
			# V2-INFRA-003 Phase 8 groundwork: opening-realm gating fields. Additive-only,
			# nothing reads or writes these yet. Valid opening_realm_status values:
			# "locked" | "realm_ready" | "active" | "complete".
			"opening_realm_id": "",
			"opening_realm_status": "locked",
		},
		"economy": {
			"ase": 0,
			"ekwan": 0,

			# ECONOMY-002 guards
			"last_settle_unix": now,
			"last_offline_unix": now,
			# V2-SANCTUM-001: emotion recovery settlement timestamp (mirrors last_settle_unix)
			"last_emotion_settle_unix": now,

			# V2-MIG-002: additive V2 currency + visible state stubs
			"relics": 0,   # V2-ECONOMY-001+: rare artifact currency
			"faith": 0,    # V2-ECONOMY-001+: sanctum-level visible state
			"harmony": 0,  # V2-ECONOMY-001+: house social coherence state
			"favor": 0,    # V2-ECONOMY-001+: sanctum-level visible state
		},
		"sanctum": {
			"ase": 0, #legacy ignore. Backfill handled in repair function.
			"roster": [],
			"active_party_ids": [],
			"name": "",
			"name_roll_index": 0,
			"starter_granted": false,
			"summon_count": 0,
			"layout": SanctumLayoutService.make_starter_layout(),
			"occupants": [],
			"bonds": [],            # BOND-001: signed score edges {actor_a, actor_b, strength}
			"party_encounters": [], # BOND-001: canonical pairs who have shared a party slot
			"rival_incidents": [],  # BOND-002: canonical rival pairs that shared a stage (seed for SANCTUM-005)
			"active_vow": {},       # VOW-001: active vow dict {vow_id, tier, pledged_at_realm, runs_at_pledge} or {}
			"vows": {},             # VOW-001 canonical: Dict keyed by vow_id → {tier, discovered_realm}
			"vow_stats": {"honors": 0, "breaks": 0},  # V2-VOW-002: lifetime adherence history
			"pending_broken_vow_effect": {},            # V2-VOW-002: persisted debuff chip (clears on next stage entry)
			"pledge_cooldown_stages_remaining": 0,      # V2-VOW-002: stages remaining before re-pledging after a break

			# V2-MIG-002: additive V2 sanctum stubs
			"continuity": 0,          # V2-SANCTUM-001+: Sanctum growth spine
			"threads": {},            # V2-WEAVE-001+: Thread reserve (keyed by thread_id)
			"thread_seq_next": 0,     # V2-WEAVE-003: next arrived_seq to hand out
			"first_loose_used": false,   # V2-WEAVE-003: the one forgiven first loss has been used
			"weave_since_tick": false,   # V2-WEAVE-003: a weave happened since the last loose tick (skips the next)
			"defer_skip_run": 0,         # V2-WEAVE-003: Defers skipped in a row
			"last_loose_token": "",      # V2-WEAVE-003: trigger id of the last advance (repeat guard)
			"unravel_ledger": [],        # V2-WEAVE-003: one entry per unravelled or forgiven Thread
			"thread_events_seen": 0,     # V2-WEAVE-003: count of ledger entries the player has seen (D-37)
			"cap_high_water": 0,      # V2-WEAVE-003: highest Thread reserve cap reached (never shrinks)
			"rejection_counts": {},   # V2-CONTINUITY-001: Thread reject count per echo_id (escalating penalty)

			# V2-SANCTUM-002: institution model (Foundation exception — Hearth + Training Grounds)
			"institutions": {
				"hearth": {
					"unlocked":            false,
					"tier":                0,
					"condition":           "neglected",
					"last_activated_unix": 0,
					"occupant_ids":        [],
					"position":            { "x": 0, "y": 0 },
				},
				"training_grounds": {
					"unlocked":            false,
					"tier":                0,
					"condition":           "neglected",
					"last_activated_unix": 0,
					"occupant_ids":        [],
					"position":            { "x": 0, "y": 0 },
				},
			},

			# V2-ECONOMY-001: Ase Flame state (dormant until awakening at end of onboarding)
			"ase_flame": {
				"awakened":                false,
				"boost_remaining_seconds": 0,
				"boost_per_bank_tick":     0,
			},
		},
		# DIRECTIVE-001: stage-level context (directive, future: stage seed, objective state)
		"stage_context": {
			"active_directive_id": DirectiveService.DEFAULT_DIRECTIVE_ID,
			"intel": {},  # V2-MIG-002 / V2-INTEL-001+: stage-intel persistence stub
		},
		"ui_flags": { "result_ledger_seen": false },
		# V2-ITEM-001a: item containers. Sanctum = items (unique pieces) + stacks; party pack = pack (pieces) +
		# pack_stacks. Every entry carries an integer `slot` in its container. Piece ids "it.<seq>" come from
		# next_seq (no RNG).
		"inventory": { "version": 1, "next_seq": 1, "items": [], "stacks": [], "pack": [], "pack_stacks": [] },
		# REALM-001: generated realm models keyed by realm_id (e.g. "realm.01": { ...RealmModel fields })
		"realms": {}
	}
