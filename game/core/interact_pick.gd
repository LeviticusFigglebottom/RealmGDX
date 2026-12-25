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

## The id chosen last time ("" when nothing was in reach).
var held_id := ""


## The candidate the interact key would use from `pos` looking along `fwd` (flattened), {} when none. The chosen
## entry comes back with "distance_m", "angle_deg" and "score" added.
func pick(cands: Array, pos: Vector3, fwd: Vector3) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = pick_q35(cands, pos, fwd)
	ValleyLife.QE("interact_pick.pick", _qt)
	return _qr


func pick_q35(cands: Array, pos: Vector3, fwd: Vector3) -> Dictionary:
	var best := choose(cands, pos, fwd, held_id)
	held_id = String(best.get("id", ""))
	return best


## The rule without memory of its own (`held` plays the last choice), for tools and tests.
static func choose(cands: Array, pos: Vector3, fwd: Vector3, held: String = "") -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = choose_q35(cands, pos, fwd, held)
	ValleyLife.QE("interact_pick.choose", _qt)
	return _qr


static func choose_q35(cands: Array, pos: Vector3, fwd: Vector3, held: String = "") -> Dictionary:
	var f2 := Vector2(fwd.x, fwd.z)
	f2 = f2.normalized() if f2.length() > 0.01 else Vector2.ZERO
	var best := {}
	var best_s := INF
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
		var s := ang + d * DEG_PER_M
		if fixed and ang <= CENTRE_DEG:
			s -= FIXED_BONUS_DEG
		s -= float(c.get("bias_deg", 0.0))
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
