# res://tests/FlowFingerprintSeekTests.gd
#
# The seven FlowFingerprintTests mode fingerprints, run with the Seek Signs Directive active.
# Same seed tags, rosters and driver as the Scout tests; only the Directive differs.
# Update a hash only with a named cause, recorded in the commit.

class_name FlowFingerprintSeekTests
extends RefCounted

const SEEK := "directive.seek_signs"


static func register(runner) -> void:
	runner.register_test("fingerprint_seek/combat", func(): return test_combat())
	runner.register_test("fingerprint_seek/purify_shrine", func(): return test_purify_shrine())
	runner.register_test("fingerprint_seek/recover", func(): return test_recover())
	runner.register_test("fingerprint_seek/protect", func(): return test_protect())
	runner.register_test("fingerprint_seek/endure", func(): return test_endure())
	runner.register_test("fingerprint_seek/pursue", func(): return test_pursue())
	runner.register_test("fingerprint_seek/guide_spirit", func(): return test_guide_spirit())


# Recorded: Seek, with Directive exposure acceptance.
# Re-recorded: emotional-state pull and state steps in route scoring. COMBAT_ROUNDS_HASH moved; COMBAT_FINAL_HASH and COMBAT_SAVE_HASH held.
# Re-recorded: group A, status reading in action layer and style (curved afraid value), composure computed before the movement profile, and initiative and bark triggers on the status. COMBAT_ROUNDS_HASH and COMBAT_SAVE_HASH moved; COMBAT_FINAL_HASH held.
# Re-recorded: pace bonus removed from the fight pay (step 5.1). COMBAT_FINAL_HASH and COMBAT_SAVE_HASH moved.
# Re-recorded: a won fight pays 0 Ase (step 5.2, D-89). COMBAT_FINAL_HASH and COMBAT_SAVE_HASH moved.
# Re-recorded: `thread_whole` added to the victory card (step 5.11, D-101). COMBAT_FINAL_HASH moved.
# RE-RECORDED, balance step 1 (Echoes keep acting): new idle and afraid points, damage share and hit-fear rule.
# RECOVER and PURSUE did not move.
const COMBAT_ROUNDS_HASH := "7fdf487f32f89946a4fc149915ad501947aa52b66f6121ca95bd335b53b53965"
const COMBAT_FINAL_HASH  := "b92ae41305084949d8ad5a607db8413961525cab62502a391ee54118273f6681"
const COMBAT_SAVE_HASH   := "93d003fa5ccdf5e33f87973206dff18f869124a9b71161c5b50a7a0a5841de6a"

static func test_combat() -> Dictionary:
	var r: Dictionary = FlowFingerprintTests._run_mode_fingerprint(
		EncounterResolutionModes.COMBAT, "fp_combat", "", "", 30, SEEK)
	return FlowFingerprintTests._assert_hashes("SEEK COMBAT", r, COMBAT_ROUNDS_HASH, COMBAT_FINAL_HASH, COMBAT_SAVE_HASH)


# Recorded: Seek, with Directive exposure acceptance.
# Re-recorded: Directive stop cause. PURIFY_SHRINE_ROUNDS_HASH and PURIFY_SHRINE_FINAL_HASH moved; PURIFY_SHRINE_SAVE_HASH held.
# Re-recorded: group A, status reading in action layer and style (curved afraid value), composure computed before the movement profile, and initiative and bark triggers on the status. PURIFY_SHRINE_ROUNDS_HASH moved; PURIFY_SHRINE_FINAL_HASH and PURIFY_SHRINE_SAVE_HASH held.
# Re-recorded: pace bonus removed from the fight pay (step 5.1). PURIFY_SHRINE_FINAL_HASH and PURIFY_SHRINE_SAVE_HASH moved.
# Re-recorded: a won fight pays 0 Ase (step 5.2, D-89). PURIFY_SHRINE_FINAL_HASH and PURIFY_SHRINE_SAVE_HASH moved.
# Re-recorded: `thread_whole` added to the victory card (step 5.11, D-101). PURIFY_SHRINE_FINAL_HASH moved.
const PURIFY_SHRINE_ROUNDS_HASH := "323d46df7495556edc99b30397ddd325b9ace0b38eb5e6254e54247a905b8de9"
const PURIFY_SHRINE_FINAL_HASH  := "f99aa300006ccf93d0d0ddf254f76e140b92264fe4f4fc9910020c5da51638fd"
const PURIFY_SHRINE_SAVE_HASH   := "99e54983fee7e2fe8db9ac3f37752a081458e12ae0083cda771f1f43a5062da2"

static func test_purify_shrine() -> Dictionary:
	var r: Dictionary = FlowFingerprintTests._run_mode_fingerprint(
		EncounterResolutionModes.PURIFY_SHRINE, "fp_purify_shrine", "", "", 30, SEEK)
	return FlowFingerprintTests._assert_hashes("SEEK PURIFY_SHRINE", r, PURIFY_SHRINE_ROUNDS_HASH, PURIFY_SHRINE_FINAL_HASH, PURIFY_SHRINE_SAVE_HASH)


# Recorded: Seek, with Directive exposure acceptance.
# Re-recorded: emotional-state pull and state steps in route scoring. RECOVER_ROUNDS_HASH and RECOVER_FINAL_HASH moved; RECOVER_SAVE_HASH held.
# Re-recorded: pace bonus removed from the fight pay (step 5.1). RECOVER_FINAL_HASH and RECOVER_SAVE_HASH moved.
# Re-recorded: a won fight pays 0 Ase (step 5.2, D-89). RECOVER_FINAL_HASH and RECOVER_SAVE_HASH moved.
# Re-recorded: `thread_whole` added to the victory card (step 5.11, D-101). RECOVER_FINAL_HASH moved.
const RECOVER_ROUNDS_HASH := "92454eb5cd96d688a96b5c4686b413d80ac10df6c803e6c0fce86b883332dbaa"
const RECOVER_FINAL_HASH  := "867e08760b02b2b4fd67a76651e653c3351f2f004c08b539f303dac73f7c7a15"
const RECOVER_SAVE_HASH   := "9fe055bb97376feb37db422eb595527dec0aa5e90751d08b509a440cc7456d51"

static func test_recover() -> Dictionary:
	var r: Dictionary = FlowFingerprintTests._run_mode_fingerprint(
		EncounterResolutionModes.RECOVER, "fp_recover", "", "", 30, SEEK)
	return FlowFingerprintTests._assert_hashes("SEEK RECOVER", r, RECOVER_ROUNDS_HASH, RECOVER_FINAL_HASH, RECOVER_SAVE_HASH)


# Recorded: Seek, with Directive exposure acceptance.
# Re-recorded: emotional-state pull and state steps in route scoring. PROTECT_ROUNDS_HASH moved; PROTECT_FINAL_HASH and PROTECT_SAVE_HASH held.
# Re-recorded: a won fight pays 0 Ase (step 5.2, D-89). PROTECT_FINAL_HASH and PROTECT_SAVE_HASH moved.
# Re-recorded: `thread_whole` added to the victory card (step 5.11, D-101). PROTECT_FINAL_HASH moved.
# Re-recorded: the three fixed hazard cells are off in live fights (until V2-COMBAT-004 draws hazards). PROTECT_ROUNDS_HASH, PROTECT_FINAL_HASH moved.
const PROTECT_ROUNDS_HASH := "4d38c7a53f66169354e5b04ad885449d55252cda371c0adf089ec3943ff6c4d7"
const PROTECT_FINAL_HASH  := "e8704594af3f625492733590022702aae73f10af469c3135b123fa597a4137b8"
const PROTECT_SAVE_HASH   := "9fe055bb97376feb37db422eb595527dec0aa5e90751d08b509a440cc7456d51"

static func test_protect() -> Dictionary:
	var r: Dictionary = FlowFingerprintTests._run_mode_fingerprint(
		EncounterResolutionModes.PROTECT, "fp_protect", "", "", 30, SEEK)
	return FlowFingerprintTests._assert_hashes("SEEK PROTECT", r, PROTECT_ROUNDS_HASH, PROTECT_FINAL_HASH, PROTECT_SAVE_HASH)


# Recorded: Seek, with Directive exposure acceptance.
# Re-recorded: Directive stop cause. ENDURE_ROUNDS_HASH and ENDURE_FINAL_HASH moved; ENDURE_SAVE_HASH held.
# Re-recorded: emotional-state pull and state steps in route scoring. ENDURE_ROUNDS_HASH, ENDURE_FINAL_HASH and ENDURE_SAVE_HASH moved; none held.
# Re-recorded: pace bonus removed from the fight pay (step 5.1). ENDURE_FINAL_HASH and ENDURE_SAVE_HASH moved.
# Re-recorded: a won fight pays 0 Ase (step 5.2, D-89). ENDURE_FINAL_HASH and ENDURE_SAVE_HASH moved.
# Re-recorded: `thread_whole` added to the victory card (step 5.11, D-101). ENDURE_FINAL_HASH moved.
# Re-recorded: the three fixed hazard cells are off in live fights (until V2-COMBAT-004 draws hazards). ENDURE_ROUNDS_HASH moved.
const ENDURE_ROUNDS_HASH := "5a12248d54049d4a7daa6814f8fbef380b610d02a786c58a8ef99e083752e3d9"
const ENDURE_FINAL_HASH  := "a0d7eaabed1e0f9c73bcd0765e557dd79d585ad3446f0517179a20431b2055f6"
const ENDURE_SAVE_HASH   := "28bbceb1388c0580f17d9d9455d0487bb5e73ea17cb75ba87fe04112ac0ec219"

static func test_endure() -> Dictionary:
	var r: Dictionary = FlowFingerprintTests._run_mode_fingerprint(
		EncounterResolutionModes.ENDURE, "fp_endure", "", "", 30, SEEK)
	return FlowFingerprintTests._assert_hashes("SEEK ENDURE", r, ENDURE_ROUNDS_HASH, ENDURE_FINAL_HASH, ENDURE_SAVE_HASH)


# Recorded: Seek, with Directive exposure acceptance.
# Re-recorded: group A, status reading in action layer and style (curved afraid value), composure computed before the movement profile, and initiative and bark triggers on the status. PURSUE_ROUNDS_HASH and PURSUE_SAVE_HASH moved; PURSUE_FINAL_HASH held.
# Re-recorded: pace bonus removed from the fight pay (step 5.1). PURSUE_FINAL_HASH and PURSUE_SAVE_HASH moved.
# Re-recorded: a won fight pays 0 Ase (step 5.2, D-89). PURSUE_FINAL_HASH and PURSUE_SAVE_HASH moved.
# Re-recorded: `thread_whole` added to the victory card (step 5.11, D-101). PURSUE_FINAL_HASH moved.
# A reachable extraction area changes the chase. The quarry dies in round 6,
# one Echo holds it for a round, and echo_0002 earns the kill XP.
# Re-recorded: the three fixed hazard cells are off in live fights (until V2-COMBAT-004 draws hazards). PURSUE_ROUNDS_HASH, PURSUE_FINAL_HASH, PURSUE_SAVE_HASH moved.
const PURSUE_ROUNDS_HASH := "aca1cf979c295bc7eb18e30b7495e7111f90489f56960428d9bd5c768f3f598f"
const PURSUE_FINAL_HASH  := "00825a545aade534e350c704d8ab23272abbaedfef687ebe61dca65546764723"
const PURSUE_SAVE_HASH   := "0a0072b7887cb8548be5ab709705febdc45ae6132597d50ab3b4d07caccf4221"

static func test_pursue() -> Dictionary:
	var r: Dictionary = FlowFingerprintTests._run_mode_fingerprint(
		EncounterResolutionModes.PURSUE, "fp_pursue", "", "", 30, SEEK)
	return FlowFingerprintTests._assert_hashes("SEEK PURSUE", r, PURSUE_ROUNDS_HASH, PURSUE_FINAL_HASH, PURSUE_SAVE_HASH)


# Recorded: Seek, with Directive exposure acceptance.
# Re-recorded: Directive stop cause. GUIDE_SPIRIT_ROUNDS_HASH and GUIDE_SPIRIT_FINAL_HASH moved; GUIDE_SPIRIT_SAVE_HASH held.
# Re-recorded: emotional-state pull and state steps in route scoring. GUIDE_SPIRIT_ROUNDS_HASH and GUIDE_SPIRIT_FINAL_HASH moved; GUIDE_SPIRIT_SAVE_HASH held.
# Re-recorded: group A, status reading in action layer and style (curved afraid value), composure computed before the movement profile, and initiative and bark triggers on the status. GUIDE_SPIRIT_ROUNDS_HASH and GUIDE_SPIRIT_FINAL_HASH moved; GUIDE_SPIRIT_SAVE_HASH held.
# Re-recorded: a won fight pays 0 Ase (step 5.2, D-89). GUIDE_SPIRIT_FINAL_HASH and GUIDE_SPIRIT_SAVE_HASH moved.
# Re-recorded: `thread_whole` added to the victory card (step 5.11, D-101). GUIDE_SPIRIT_FINAL_HASH moved.
const GUIDE_SPIRIT_ROUNDS_HASH := "584c7e1fb8ff626bff05bd42d04cbf035ed4e23fa683f5a145093fb9fc54bd4d"
const GUIDE_SPIRIT_FINAL_HASH  := "62eccbb7162ce1e9575601e28c2dff4de93d3e4f6756a07ccf42a224f29665a6"
const GUIDE_SPIRIT_SAVE_HASH   := "9fe055bb97376feb37db422eb595527dec0aa5e90751d08b509a440cc7456d51"

static func test_guide_spirit() -> Dictionary:
	var r: Dictionary = FlowFingerprintTests._run_mode_fingerprint(
		EncounterResolutionModes.GUIDE_SPIRIT, "fp_guide_spirit", "protect", "nojoin", 30, SEEK)
	return FlowFingerprintTests._assert_hashes("SEEK GUIDE_SPIRIT", r, GUIDE_SPIRIT_ROUNDS_HASH, GUIDE_SPIRIT_FINAL_HASH, GUIDE_SPIRIT_SAVE_HASH)
