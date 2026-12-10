class_name ImpactShake
extends RefCounted
## Pure maths of the board camera shake (V2-STAGE-010 U7, D-119). No nodes. Generic: it knows no screen and no hazard.
## `cfg` holds the shared amplitude and jitter tokens. Source: data.ui.camera_shake, forwarded as snapshot key camera_shake_cfg.
## DEFAULTS is only the fallback for a snapshot without that block. Do not tune it; tune balance.json.

const DEFAULTS := {
	"amplitude_share": 0.016,
	"amplitude_floor_px": 6.0,
	"amplitude_cap_px": 18.0,
	"jitter_amplitude_share": 0.1,
	"jitter_angle_degrees": 10.0,
}


static func num(cfg: Dictionary, key: String) -> float:
	var v: Variant = cfg.get(key, DEFAULTS[key])
	return float(v) if v is int or v is float else float(DEFAULTS[key])


## The curve: exp(-k tau) sin(2 PI n tau), tau = (t - delay) / dur. Exactly 0 before the delay and from tau = 1 on.
static func pose(t: float, dur: float, delay: float, k: float, n: float) -> float:
	if dur <= 0.0 or t <= delay:
		return 0.0
	var tau := (t - delay) / dur
	if tau >= 1.0:
		return 0.0
	return exp(-k * tau) * sin(TAU * n * tau)


## Screen pixels of the swing for a strength of 1: a share of the logical height, held between the floor and the cap.
static func amplitude_px(logical_height: float, share: float, floor_px: float, cap_px: float) -> float:
	return clampf(share * logical_height, floor_px, maxf(floor_px, cap_px))


## Amplitude factor and angle (radians) of one shake, from the SHA-256 bytes of `key`. No clock, no random numbers.
static func jitter(key: String, cfg: Dictionary) -> Vector2:
	var b := key.sha256_buffer()
	return Vector2(
		1.0 + (float(b[0]) / 127.5 - 1.0) * num(cfg, "jitter_amplitude_share"),
		deg_to_rad((float(b[1]) / 127.5 - 1.0) * num(cfg, "jitter_angle_degrees")))


## +1 or -1 from the parity of one hash byte of `key`, for a sideways shake.
static func side(key: String) -> float:
	return 1.0 if key.sha256_buffer()[2] % 2 == 0 else -1.0
