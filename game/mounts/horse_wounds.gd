class_name HorseWounds
extends RefCounted
## What a beast's teeth do to a horse (the lead, 12-23: "a wolf bites the HORSE"). A body one can bite (barrel, neck, legs),
## the strength she has left, the pace it costs her, and how it comes back. She never dies of it: with nothing left she will
## not carry anybody until she has rested or been seen to at the stable (ValleyMounts). Numbers: data/ai/mounts.json `wounds`.

signal bitten(lost: float, push: Vector3, point: Vector3)

## Her body as capsules in her own space (m): [from, to, radius].
const BODY := [
	[Vector3(0.0, 1.14, -0.75), Vector3(0.0, 1.14, 0.62), 0.32],
	[Vector3(0.0, 1.3, 0.72), Vector3(0.0, 1.85, 1.2), 0.17],
	[Vector3(-0.17, 0.1, 0.58), Vector3(-0.17, 0.9, 0.58), 0.1], [Vector3(0.17, 0.1, 0.58), Vector3(0.17, 0.9, 0.58), 0.1],
	[Vector3(-0.17, 0.1, -0.68), Vector3(-0.17, 0.9, -0.68), 0.12], [Vector3(0.17, 0.1, -0.68), Vector3(0.17, 0.9, -0.68), 0.12],
]
const NEAR_M := 3.2               # further from her middle than this nothing is measured

var hp := 1.0
var ward := 0.0                   # what her barding keeps off (MountGear)
var bad_bites := 0                # taken since she was badly hurt
var by_teeth := false             # what she flinches from just now is a bite
var _hb: HorseBody


func _init(hb: HorseBody) -> void:
	_hb = hb
	hp = most()


static func rf(key: String, fallback: float) -> float:
	return float((MountData.doc().get("wounds", {}) as Dictionary).get(key, fallback))


static func most() -> float:
	return rf("hp", 160.0)


func share() -> float:
	return hp / most()


func hurt() -> bool:
	return share() < rf("hurt_below", 0.7)


func badly() -> bool:
	return share() < rf("badly_below", 0.35)


## Too weak to carry anybody.
func spent() -> bool:
	return share() < rf("spent_below", 0.12)


## What is left of her pace: whole until she is hurt, `slowest` with nothing left (a gallop still leaves a wolf behind).
func pace() -> float:
	return lerpf(rf("slowest", 0.72), 1.0, clampf(share() / rf("hurt_below", 0.7), 0.0, 1.0))


## Where a pair of jaws that went from `was` to `now` ([throat, nose], world) has her; INF: nowhere.
func met(was: Array, now: Array, radius: float) -> Vector3:
	if (now[0] as Vector3).distance_to(_hb.global_position) > NEAR_M:
		return Vector3.INF
	var into := _hb.global_transform.affine_inverse()
	for s: float in [0.0, 0.5, 1.0]:
		var a := into * (was[0] as Vector3).lerp(now[0], s)
		var b := into * (was[1] as Vector3).lerp(now[1], s)
		for part: Array in BODY:
			var p := Geometry3D.get_closest_points_between_segments(a, b, part[0], part[1])
			if p[0].distance_to(p[1]) <= float(part[2]) + radius:
				return _hb.global_transform * p[1].move_toward(p[0], minf(float(part[2]), p[0].distance_to(p[1])))
	return Vector3.INF


## A bite of `damage`, going `push` (world). Returns what it cost her.
func bite(damage: float, push: Vector3, point: Vector3) -> float:
	var lost := minf(hp, maxf(0.0, damage) * (1.0 - ward))
	hp -= lost
	if badly():
		bad_bites += 1
	by_teeth = true                    # (her voice asks: a bite has a cry of its own)
	_hb.struck(push, badly())
	by_teeth = false
	bitten.emit(lost, push, point)
	return lost


func mend(points: float, up_to := 1.0) -> void:
	hp = maxf(hp, minf(hp + points, most() * up_to))
	if not badly():
		bad_bites = 0


## `minutes` of the world's clock have gone by: in her stall she mends wholly, out of it only so far.
func rest(minutes: float, stalled: bool) -> void:
	mend(minutes * rf("stall_hp_min" if stalled else "field_hp_min", 0.1), 1.0 if stalled else rf("field_up_to", 0.6))


func dressing_cp() -> int:
	return maxi(1, ceili((most() - hp) * rf("dressing_cp_per_hp", 0.15)))
