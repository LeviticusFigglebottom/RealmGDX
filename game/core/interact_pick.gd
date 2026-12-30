class_name InteractPick
extends RefCounted
## What the interact key means: the thing the player looks at. One rule, with a little memory so the prompt does
## not flicker between two things at nearly the same place. Hold one per player slot (the scene that owns the
## key keeps it); `pick` is called by both the prompt and the key, so they always agree.
##
## Candidates: [{id: String, pos: Vector3, reach: float, fixed: bool}, ...]. `fixed` marks things that stay put
## (a notice board, a post, a door, a hearth); a resident walking by is not fixed.
##
## The rule, in order:
##   1. In reach: flat distance <= reach and less than MAX_RISE_M above or below.
##   2. In view: within the cone the thing allows (people FRONT_CONE_DEG, fixed things FIXED_CONE_DEG), unless
##      it is close (people CLOSE_M, fixed things FIXED_CLOSE_M), when any side will do (you can use what you
##      stand against).
##   3. Score = angle from the centre of the view (degrees) + DEG_PER_M per metre of distance. Lowest wins.
##   4. A fixed thing within CENTRE_DEG of the centre takes FIXED_BONUS_DEG off: with a board and a passer-by both
##      near the centre, the board wins (a resident who stops in front of it cannot take the key).
##   5. The thing chosen last time takes STICKY_DEG off, so a small turn does not swap the prompt back and forth.
##   6. A candidate may carry "bias_deg", taken off its score: a scene's hard priority (the valley's combat props
##      in the cone, the Flagon's strongbox) is PRIORITY_DEG, which nothing else can outscore once it is in reach
##      and in view.
##   7. While he looks straight at a thing (within LOOK_DEG), the lesser wishes of other places (a bias under HARD_DEG) are not heard:
##      not for what lies outside the middle of his view (CENTRE_DEG; between two fixed things LOOK_DEG, so that the shelf he stands
##      nearer to does not answer for the one he looks at) or farther off than that thing, and what is fixed and lies behind a fixed thing he looks at
##      is not to be had at all (the fire beyond the door he stands before). So nearer is not enough to take the key.
##      Who has called his name and waits ("waits") is heard only while he looks at nothing else.
##      Nor is standing still: beside a person or a body he looks straight at, a fixed thing he does not look at has no bonus (4).
##   8. A living person he looks straight at (what is not fixed, or is offered as a "person") has the key before every fixed thing
##      farther from the middle of his view, however near that stands; only a hard word goes before them. In one line (SAME_LINE_DEG)
##      rule 4 stands: a passer-by who stops before the board does not take it.

const MAX_RISE_M := 2.5
const CLOSE_M := 1.3
const FIXED_CLOSE_M := 2.0
const FRONT_CONE_DEG := 70.0
const FIXED_CONE_DEG := 100.0
const DEG_PER_M := 6.0
const CENTRE_DEG := 30.0
const FIXED_BONUS_DEG := 20.0
const STICKY_DEG := 8.0
const PRIORITY_DEG := 1000.0
const HARD_DEG := 200.0           # from here on a bias is a place's hard word: the step he stands on, who waits for his answer
const LOOK_DEG := 12.0
const BEHIND_M := 0.4
const SAME_LINE_DEG := 1.0
## Tests only: the lesser wishes count wherever he looks, as before.
static var planted_wishes := false
## Tests only: a fixed thing beside the one he looks at keeps its bonus, as before.
static var planted_fixed := false
## Tests only: of two fixed things the nearer one's wish counts anywhere in the middle of his view, as before.
static var planted_middle := false

## Tests only: a fixed thing nearer than the person he looks at takes the key, as before.
static var planted_things_first := false

## The id chosen last time ("" when nothing was in reach).
var held_id := ""


## The candidate the interact key would use from `pos` looking along `fwd` (flattened), {} when none. The chosen
## entry comes back with "distance_m", "angle_deg" and "score" added.
func pick(cands: Array, pos: Vector3, fwd: Vector3) -> Dictionary:
	var best := choose(cands, pos, fwd, held_id)
	held_id = String(best.get("id", ""))
	return best


## The rule without memory of its own (`held` plays the last choice), for tools and tests.
static func choose(cands: Array, pos: Vector3, fwd: Vector3, held: String = "") -> Dictionary:
	var f2 := Vector2(fwd.x, fwd.z)
	f2 = f2.normalized() if f2.length() > 0.01 else Vector2.ZERO
	var best := {}
	var best_s := INF
	var face := INF if planted_wishes or planted_fixed or planted_things_first else _face_off(cands, pos, f2)
	if is_finite(face):
		cands = cands.filter(func(c: Variant) -> bool: return not (c is Dictionary) or _living(c) or float((c as Dictionary).get("bias_deg", 0.0)) >= HARD_DEG \
			or _off(c, pos, f2) <= face + SAME_LINE_DEG)
	var seen := {} if planted_wishes else _looked_at(cands, pos, f2)
	for c_v: Variant in cands:
		if not (c_v is Dictionary):
			continue
		var c: Dictionary = c_v
		var p: Vector3 = c.get("pos", Vector3.INF)
		if not p.is_finite() or absf(p.y - pos.y) > MAX_RISE_M:
			continue
		var to := Vector2(p.x - pos.x, p.z - pos.z)
		var d := to.length()
		if d > float(c.get("reach", 0.0)):
			continue
		var fixed := bool(c.get("fixed", false))
		var ang := 0.0 if (f2 == Vector2.ZERO or d < 0.05) else rad_to_deg(acos(clampf(to.normalized().dot(f2), -1.0, 1.0)))
		if d > (FIXED_CLOSE_M if fixed else CLOSE_M) and ang > (FIXED_CONE_DEG if fixed else FRONT_CONE_DEG):
			continue
		var bias := float(c.get("bias_deg", 0.0))
		if not seen.is_empty() and c != seen["c"] and bias < HARD_DEG:
			var beyond := d > float(seen["d"]) + BEHIND_M
			if ang > (LOOK_DEG if fixed and bool(seen["fixed"]) and not planted_middle else CENTRE_DEG) or beyond or bool(c.get("waits", false)):
				bias = minf(bias, 0.0)
			if beyond and fixed and ang <= LOOK_DEG and bool(seen["fixed"]):
				continue
		var s := ang + d * DEG_PER_M
		var beside := not planted_fixed and not seen.is_empty() and not bool(seen["fixed"]) and ang > LOOK_DEG
		if fixed and ang <= CENTRE_DEG and not beside:
			s -= FIXED_BONUS_DEG
		s -= bias
		var id := String(c.get("id", ""))
		if held != "" and id == held:
			s -= STICKY_DEG
		if s < best_s or (is_equal_approx(s, best_s) and id < String(best.get("id", ""))):
			best_s = s
			best = c.duplicate()
			best["distance_m"] = d
			best["angle_deg"] = ang
			best["score"] = s
	return best


static func _living(c: Dictionary) -> bool:
	return not bool(c.get("fixed", false)) or bool(c.get("person", false))


## Degrees from the middle of his view, 0 for what he stands on.
static func _off(c: Dictionary, pos: Vector3, f2: Vector2) -> float:
	var p: Vector3 = c.get("pos", Vector3.INF)
	var to := Vector2(p.x - pos.x, p.z - pos.z)
	return rad_to_deg(acos(clampf(to.normalized().dot(f2), -1.0, 1.0))) if p.is_finite() and to.length() >= 0.05 else 0.0


## How far off the middle of his view the person is that he looks straight at; INF when he looks at nobody.
static func _face_off(cands: Array, pos: Vector3, f2: Vector2) -> float:
	var out := INF
	for c_v: Variant in cands if f2 != Vector2.ZERO else []:
		if not (c_v is Dictionary) or not _living(c_v) or float((c_v as Dictionary).get("bias_deg", 0.0)) < 0.0:
			continue
		var p: Vector3 = (c_v as Dictionary).get("pos", Vector3.INF)
		if not p.is_finite() or absf(p.y - pos.y) > MAX_RISE_M or Vector2(p.x - pos.x, p.z - pos.z).length() > float((c_v as Dictionary).get("reach", 0.0)):
			continue
		var off := _off(c_v, pos, f2)
		if off <= LOOK_DEG and off < out:
			out = off
	return out


## The nearest thing he looks straight at: {c, d, fixed}, {} when none. What only wants the key when nothing else does (a bias
## under 0) is not looked at.
static func _looked_at(cands: Array, pos: Vector3, f2: Vector2) -> Dictionary:
	var out := {}
	if f2 == Vector2.ZERO:
		return out
	for c_v: Variant in cands:
		if not (c_v is Dictionary) or float((c_v as Dictionary).get("bias_deg", 0.0)) < 0.0:
			continue
		var p: Vector3 = (c_v as Dictionary).get("pos", Vector3.INF)
		if not p.is_finite() or absf(p.y - pos.y) > MAX_RISE_M:
			continue
		var to := Vector2(p.x - pos.x, p.z - pos.z)
		var d := to.length()
		if d < 0.05 or d > float((c_v as Dictionary).get("reach", 0.0)) or d >= float(out.get("d", INF)):
			continue
		if rad_to_deg(acos(clampf(to.normalized().dot(f2), -1.0, 1.0))) <= LOOK_DEG:
			out = {"c": c_v, "d": d, "fixed": bool((c_v as Dictionary).get("fixed", false))}
	return out
