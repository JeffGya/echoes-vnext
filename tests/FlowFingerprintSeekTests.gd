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
# Balance core A: all seven modes recorded again (approved part A fight rules, then step A). Table: core-A-report.md.
const COMBAT_ROUNDS_HASH := "876a690dee322e4940c3cd624a094522af0495cd48ea6ffb208cc8698b8b3976"
const COMBAT_FINAL_HASH  := "82628108b371174cc1a9d3c722c4a2f3ed2d0c824191e8c2303b246806f86ef5"
const COMBAT_SAVE_HASH   := "8fd3eda9fdeca2ab77082d4a4ec15004a11f16bdc342ec4ce9ad9cccf0075b1a"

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
const PURIFY_SHRINE_ROUNDS_HASH := "98c83b2196075377f5fc4e3f8dcbe5d3ce4a132b3bd81435777239fecb87a304"
const PURIFY_SHRINE_FINAL_HASH  := "bf6856276945e018c5e239930f1099d7671e20eb4949d52711ec9a27db292ffc"
const PURIFY_SHRINE_SAVE_HASH   := "8fd3eda9fdeca2ab77082d4a4ec15004a11f16bdc342ec4ce9ad9cccf0075b1a"

static func test_purify_shrine() -> Dictionary:
	var r: Dictionary = FlowFingerprintTests._run_mode_fingerprint(
		EncounterResolutionModes.PURIFY_SHRINE, "fp_purify_shrine", "", "", 30, SEEK)
	return FlowFingerprintTests._assert_hashes("SEEK PURIFY_SHRINE", r, PURIFY_SHRINE_ROUNDS_HASH, PURIFY_SHRINE_FINAL_HASH, PURIFY_SHRINE_SAVE_HASH)


# Recorded: Seek, with Directive exposure acceptance.
# Re-recorded: emotional-state pull and state steps in route scoring. RECOVER_ROUNDS_HASH and RECOVER_FINAL_HASH moved; RECOVER_SAVE_HASH held.
# Re-recorded: pace bonus removed from the fight pay (step 5.1). RECOVER_FINAL_HASH and RECOVER_SAVE_HASH moved.
# Re-recorded: a won fight pays 0 Ase (step 5.2, D-89). RECOVER_FINAL_HASH and RECOVER_SAVE_HASH moved.
# Re-recorded: `thread_whole` added to the victory card (step 5.11, D-101). RECOVER_FINAL_HASH moved.
const RECOVER_ROUNDS_HASH := "41e05e26b98cc87343822bd1b0e8bd2658a820a522998024253285b67574080e"
const RECOVER_FINAL_HASH  := "15bf90d6ace82ee73b996a5eb57a230424a8c05f7368ba0716e918e15c130195"
const RECOVER_SAVE_HASH   := "3accbcb7ea15aaab2cc47f27a4ac92544a887a9dc6afad4b00a1b1137cdda6db"

static func test_recover() -> Dictionary:
	var r: Dictionary = FlowFingerprintTests._run_mode_fingerprint(
		EncounterResolutionModes.RECOVER, "fp_recover", "", "", 30, SEEK)
	return FlowFingerprintTests._assert_hashes("SEEK RECOVER", r, RECOVER_ROUNDS_HASH, RECOVER_FINAL_HASH, RECOVER_SAVE_HASH)


# Recorded: Seek, with Directive exposure acceptance.
# Re-recorded: emotional-state pull and state steps in route scoring. PROTECT_ROUNDS_HASH moved; PROTECT_FINAL_HASH and PROTECT_SAVE_HASH held.
# Re-recorded: a won fight pays 0 Ase (step 5.2, D-89). PROTECT_FINAL_HASH and PROTECT_SAVE_HASH moved.
# Re-recorded: `thread_whole` added to the victory card (step 5.11, D-101). PROTECT_FINAL_HASH moved.
# Re-recorded: the three fixed hazard cells are off in live fights (until V2-COMBAT-004 draws hazards). PROTECT_ROUNDS_HASH, PROTECT_FINAL_HASH moved.
const PROTECT_ROUNDS_HASH := "9f3408864a06d6a2adc984d86298febf58183270bf93bfd0dff6aa067ca51567"
const PROTECT_FINAL_HASH  := "c7d3e386104bb6e4acf4c93f661710b5793d108754811cb7d3b8da10c298438d"
const PROTECT_SAVE_HASH   := "25e5a7c02b3ee60d3d65882c76801af703d098f93b90e4c99bd5f097245242db"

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
const ENDURE_ROUNDS_HASH := "0666b55f0f41370b4bef166b0889868b44c89d62155cc172a5a385abb0abdb86"
const ENDURE_FINAL_HASH  := "eb65c0e632089edba41b288d582e9b71876969265838f7997cdda9517898d3d7"
const ENDURE_SAVE_HASH   := "5155329478eafcefb41439234dcfe2792736a95b0e3356548912545f69640947"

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
const PURSUE_ROUNDS_HASH := "ba9e27efabac612b761069dd4fb29f28613d3090608c449246c06c51d3a91018"
const PURSUE_FINAL_HASH  := "38f93ca2aacdf9c352a791097d6d8f7aca2c440e80cca6f819fc90846389c8c5"
const PURSUE_SAVE_HASH   := "93d003fa5ccdf5e33f87973206dff18f869124a9b71161c5b50a7a0a5841de6a"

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
const GUIDE_SPIRIT_ROUNDS_HASH := "e151cd8aaaa1a1e21cd65227b514b26d5231b427fb11e2da4005abc524560f42"
const GUIDE_SPIRIT_FINAL_HASH  := "1be61fd4d72b8c07fc646464370893d84545aa2a941c31ae5dee4db5f3511dd4"
const GUIDE_SPIRIT_SAVE_HASH   := "9fe055bb97376feb37db422eb595527dec0aa5e90751d08b509a440cc7456d51"

static func test_guide_spirit() -> Dictionary:
	var r: Dictionary = FlowFingerprintTests._run_mode_fingerprint(
		EncounterResolutionModes.GUIDE_SPIRIT, "fp_guide_spirit", "protect", "nojoin", 30, SEEK)
	return FlowFingerprintTests._assert_hashes("SEEK GUIDE_SPIRIT", r, GUIDE_SPIRIT_ROUNDS_HASH, GUIDE_SPIRIT_FINAL_HASH, GUIDE_SPIRIT_SAVE_HASH)
