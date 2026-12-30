extends PlaceMoment
## The woodcutters' camp: timber (MOMENTS.md 3). A marked spruce at the clearing's corner leans the wrong way. He walks round it to the side it
## shall fall to and cuts the notch there, then goes behind it for the back cut. Where it goes is the sum of his notch, its lean and the wind
## (`fall_of`), and what stands in that line is under it (`outcome`). When it cracks he has three seconds. It lies where it fell for good.

enum {STILL, CRACKS, FALLS}
const SIDES: Array[Vector2] = [Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0), Vector2(0, 1)]      # to the lean-to, to the next tree, out, out before the camp
const ROOF := 0
const NEXT := 1
const ROUND_M := 1.5                      # so far from its middle he stands to cut

var mode := STILL
var foot_at := Vector3.ZERO
var side := 1.0                           # which front corner it stands at (the body's own side of the saw-pit)
var falls := Vector2.ZERO                 # the way it goes, once it goes
var _since := 0.0
var _met := false
var _hit := false
var _slope := 0.0


func ready() -> void:
	mode = STILL
	var h := hook("act:help")
	side = 1.0 if h.is_empty() or PoiBody.turn(Vector2((h["pos"] as Vector3).x, (h["pos"] as Vector3).z) - mid, -yaw).x >= 0.0 else -1.0
	foot_at = _by(0.0, 0.0)
	thing("stump", foot_at, yaw, Vector2(0.7, 0.7), 1.0, _draw_stump, true)
	thing("next", _by(0.6, -4.9), yaw + 0.7, Vector2(1.4, 1.4), 6.6, func(c: PoiCanvas) -> void: _draw_spruce(c, 6.2, 1.15, 1.6, 0.0))
	var over_roof := end_id() == "roof"
	thing("lean_to", _by(-5.4, 0.2), yaw, Vector2(1.9, 1.4), 2.6, _draw_flat if over_roof else _draw_lean_to, false, int(over_roof))
	folk("sawyer", {"role": "woodcutter", "sex": "m", "age_band": "elder"}, _by(-7.6, 5.4), yaw + PI * 0.5 * side, "idle_look", "staff")
	if ended() == 0:
		gone("log")
		thing("tree", foot_at, yaw, Vector2(1.9, 1.9), 9.2, func(c: PoiCanvas) -> void:
			_draw_spruce(c, 9.0, 1.7, 2.4)
			c.disc("cloth", c.cx, c.cz, 4.0, c.vy(1.5), c.vy(1.75)))
		_stand(0.0)
		_show_notch()
		return
	falls = Vector2.from_angle(deg_to_rad(float(num("dir"))))
	if end_id() != "hung" and day() - num("end_day") >= int(rule("boards_days")):      # the log is boards by now
		thing("boards", _by(1.2, 2.6), yaw, Vector2(1.6, 0.8), 1.4, func(c: PoiCanvas) -> void:
			for q in 5:
				c.fill("timber", c.vi(-1.0), c.gy + q * 2, c.vk(-0.5), c.vi(-0.9), c.gy + q * 2, c.vk(0.5))
				c.fill("timber", c.vi(0.9), c.gy + q * 2, c.vk(-0.5), c.vi(1.0), c.gy + q * 2, c.vk(0.5))
				c.bands("plank", c.vi(-1.4), c.gy + q * 2 + 1, c.vk(-0.5), c.vi(1.4), c.gy + q * 2 + 1, c.vk(0.5)))
		return
	thing("log", foot_at, yaw, Vector2(1.9, 1.9), 9.2, func(c: PoiCanvas) -> void: _draw_spruce(c, 9.0, 1.0, 4.4), false, 1)
	_slope = _slope_of(falls)
	_lay("log", _down())
	if end_id() == "hung":
		thing("rag", foot_at + Vector3(falls.x, 1.3, falls.y) * Vector3(1.6, 1.0, 1.6), yaw, Vector2(0.3, 0.3), 0.6, func(c: PoiCanvas) -> void:
			c.fill("cloth", c.cx - 1, c.gy, c.cz, c.cx + 1, c.gy + 3, c.cz))


func end_id() -> String:
	return String(end_row().get("id", ""))


## A place `x` (out from the camp) and `z` (before it) metres from the tree's foot.
func _by(x: float, z: float) -> Vector3:
	return at(side * (half.x - 2.0 + x), half.y - 1.9 + z)


func way_of(n: int) -> Vector2:
	return PoiBody.turn(Vector2(SIDES[n].x * side, SIDES[n].y), yaw)


## The side it leans to by itself: the lean-to or the next tree. That is why it has to come down.
func leans() -> int:
	return ROOF if draw01("lean", false) < 0.5 else NEXT


# ------------------------------------------------------------------ the rule

func push_of(w: Dictionary) -> Vector2:
	return way_of(leans()) * rule("lean") + (w["to"] as Vector2) * rule("wind") * clampf(float(w["mps"]) / rule("wind_mps"), 0.0, 1.0)


## Where it goes with the notch on side `n` in the wind `w`.
func fall_of(n: int, w: Dictionary) -> Vector2:
	return (way_of(n) + push_of(w)).normalized()


## What comes of it: "sits" (it leans back on the cut), "roof", "hung", "clean".
func outcome(n: int, w: Dictionary) -> String:
	if (way_of(n) + push_of(w)).dot(way_of(n)) < rule("least"):
		return "sits"
	var v := fall_of(n, w)
	if absf(rad_to_deg(v.angle_to(way_of(ROOF)))) <= rule("roof_deg"):
		return "roof"
	return "hung" if absf(rad_to_deg(v.angle_to(way_of(NEXT)))) <= rule("next_deg") else "clean"


## Does it get him where he stands? Its line for as long as it is, and the butt, which jumps back.
func struck(p: Vector3) -> bool:
	var d := Vector2(p.x - foot_at.x, p.z - foot_at.z)
	return d.length() < rule("kick_m") or (d.length() < rule("long_m") and absf(rad_to_deg(d.angle_to(falls))) < rule("line_deg"))


# ------------------------------------------------------------------ what he does

func _spot(n: int) -> Vector3:
	var w := way_of(n) * ROUND_M
	return Vector3(foot_at.x + w.x, foot_at.y, foot_at.z + w.y)


func spots() -> Array:
	if ended() != 0 or mode != STILL:
		return []
	var out: Array = []
	var notch := num("notch")
	if num("cuts") == 0:
		for n: int in [3, 0, 1, 2]:
			if n + 1 != notch:
				out.append({"key": "n%d" % n, "at": _spot(n), "text": word("notch" if notch == 0 else "notch_else")})
	if notch != 0:
		out = out.filter(func(s: Dictionary) -> bool: return String(s["key"]) != "n%d" % ((notch + 1) % 4))
		out.append({"key": "cut", "at": _spot((notch + 1) % 4), "text": word("cut")})
	return out


func use(key: String) -> void:
	if not in_hours():
		say("dark")
		return
	if key != "cut":
		var n := int(key.trim_prefix("n"))
		put("notch", n + 1)
		sound("axe_tree_1", foot_at)
		say("saw_" + outcome(n, wind()))
		_show_notch()
		return
	var cuts := num("cuts") + 1
	sound(["axe_tree_1", "axe_tree_2", "axe_tree_3"][cuts % 3], foot_at)
	if cuts < int(rule("strokes")):
		put("cuts", cuts)
		if cuts == 2:
			say("deep")
		elif cuts == int(rule("strokes")) - 1:
			sound("tree_creaks_2", foot_at, 0.0, 1.0, 60.0)
			say("last")
		return
	var w := wind()
	var notch := num("notch") - 1
	if outcome(notch, w) == "sits":         # not against its lean and the wind both: it sits down on the axe
		put("notch", 0)
		put("cuts", 0)
		sound("pl_timber_groan_1", foot_at, 2.0, 1.0, 60.0)
		say("sat")
		give({"minutes": int(rule("sat_minutes"))})
		_show_notch()
		return
	falls = fall_of(notch, w)
	mode = CRACKS                            # (not kept: after a load the last stroke is still to do)
	_since = time
	sound("tree_creaks_1", foot_at, 6.0, 0.9, 90.0)
	say("cracks")


func near(_dt: float, p: Vector3) -> void:
	if ended() != 0:
		return
	if mode == STILL:
		_stand(minf(float(wind()["mps"]) / 9.0, 1.0) * sin(time * 1.3) * 0.7)
		if not _met and in_hours() and flat(p, foot_at) < 9.0:
			_met = true
			say("met", {"lean": word("to_roof" if leans() == ROOF else "to_next"), "wind": _wind_words()})
		return
	var t := time - _since
	if mode == CRACKS:
		_lay("tree", 3.0 + t * 1.2 + sin(t * 31.0) * 0.5)
		if t >= rule("crack_s"):
			mode = FALLS
			_since = time
			_slope = _slope_of(falls)
			_hit = struck(p)
			sound("tree_goes", foot_at, 6.0, 1.0, 160.0)
		return
	var u := clampf(t / rule("fall_s"), 0.0, 1.0)
	_lay("tree", lerpf(6.6, _down(), pow(u, 2.6)))
	_hit = _hit or struck(p)
	if u >= 1.0:
		_done()


func _done() -> void:
	mode = STILL
	var how := _lands()
	put("dir", roundi(rad_to_deg(falls.angle())))
	sound("tree_crash_1", foot_at + Vector3(falls.x, 0.0, falls.y) * 5.0, 8.0, 0.95, 250.0)
	var woke := ""
	if _hit:
		woke = word("struck") + " "
		give({"hurt": rule("struck_hurt"), "minutes": 40})
		put("struck", 1)
	end(how, {"woke": woke, "found": word("found")})


## What the line it took has under it (the wind may have turned since the last stroke; the tree has not).
func _lands() -> String:
	if absf(rad_to_deg(falls.angle_to(way_of(ROOF)))) <= rule("roof_deg"):
		return "roof"
	return "hung" if absf(rad_to_deg(falls.angle_to(way_of(NEXT)))) <= rule("next_deg") else "clean"


func _wind_words() -> String:
	var w := wind()
	if float(w["mps"]) < 1.5 or (w["to"] as Vector2).length() < 0.1:
		return word("wind_none")
	var to := (w["to"] as Vector2).normalized()
	var where := word("to_out", {"dir": pm.pl._dir_word(Vector3.ZERO, Vector3(to.x, 0.0, to.y))})
	if absf(rad_to_deg(to.angle_to(way_of(ROOF)))) < 45.0:
		where = word("to_roof")
	elif absf(rad_to_deg(to.angle_to(way_of(NEXT)))) <= 45.0:
		where = word("to_next")
	return word("wind_hard" if float(w["mps"]) > rule("wind_mps") * 0.6 else "wind_some", {"where": where})


# ------------------------------------------------------------------ how it stands and lies

func _lay(name: String, deg: float) -> void:
	var n := get_thing(name)
	if n != null:
		var axis := Vector3.UP.cross(Vector3(falls.x, 0.0, falls.y)).normalized()
		n.global_transform = Transform3D(Basis(axis, deg_to_rad(deg)) * Basis(Vector3.UP, yaw), foot_at + Vector3(0.0, 0.35, 0.0) * clampf(deg / 90.0, 0.0, 1.0))


func _stand(sway: float) -> void:
	var was := falls
	falls = way_of(leans())
	_lay("tree", 3.0 + sway)
	falls = was


func _down() -> float:
	return rule("hung_deg") if (end_id() if ended() != 0 else _lands()) == "hung" else 90.0 - _slope


## How the land lies along its line: a tree that falls downhill goes farther over.
func _slope_of(v: Vector2) -> float:
	var tip := foot(foot_at + Vector3(v.x, 0.0, v.y) * 6.5)
	return clampf(rad_to_deg(atan2(tip.y - foot_at.y, 6.5)), -25.0, 25.0)


func _show_notch() -> void:
	gone("notch")
	if num("notch") == 0:
		return
	var w := way_of(num("notch") - 1)
	thing("notch", foot_at + Vector3(w.x, 0.0, w.y) * 0.42, atan2(w.x, w.y), Vector2(0.5, 0.4), 1.2, func(c: PoiCanvas) -> void:
		c.fill("plank", c.vi(-0.3), c.vy(0.62), c.vk(-0.05), c.vi(0.3), c.vy(0.9), c.vk(0.13))
		for q in 5:
			c.fill("straw", c.vi(-0.4 + 0.2 * float(q)), c.gy, c.vk(0.2), c.vi(-0.4 + 0.2 * float(q)), c.gy, c.vk(0.25)))


## A spruce: the bole (`from` the stump up, or from the ground), then tiers of boughs from `low` metres up, `wide` metres to the side.
static func _draw_spruce(c: PoiCanvas, high: float, wide: float, low: float, from := 0.5) -> void:
	c.taper("bark", Vector3(c.cx, c.vy(from), c.cz), Vector3(c.cx, c.vy(high - 0.4), c.cz), 3.4 * high / 9.0, 1.0)
	var tiers := 5
	for q in tiers:
		var u := float(q) / float(tiers)
		var y0 := lerpf(low, high, u)
		c.cone("leaf" if q % 2 == 0 else "moss", c.cx, c.cz, c.vy(y0), c.vn((high - low) / float(tiers) * 1.35), wide * (1.0 - u * 0.75) * PoiCanvas.INV, 1.0)


static func _draw_stump(c: PoiCanvas) -> void:
	c.disc("bark", c.cx, c.cz, 4.0, c.gy, c.gy + 1, 1)
	c.disc("bark", c.cx, c.cz, 3.4, c.gy + 2, c.vy(0.75), 1)
	c.disc("plank", c.cx, c.cz, 2.6, c.vy(0.75) + 1, c.vy(0.75) + 1, 1)


static func _draw_lean_to(c: PoiCanvas) -> void:
	for s: float in [-1.5, 1.4]:
		c.post("timber", c.vi(s), c.vk(0.9), c.vy(2.1), 1)
		c.post("timber", c.vi(s), c.vk(-0.9), c.vy(1.0), 1)
	for q in 16:                              # bark on poles, from the high front to the low back
		var k := c.vk(1.1) - q
		var y := c.vy(2.2) - int(float(q) * 0.62)
		c.fill("bark" if q % 3 != 0 else "deadwood", c.vi(-1.7), y, k, c.vi(1.7), y + 1, k)
	c.fill("plank", c.vi(-1.0), c.vy(0.35), c.vk(-0.2), c.vi(1.0), c.vy(0.35), c.vk(0.1))
	for s2: float in [-0.9, 0.8]:
		c.fill("timber", c.vi(s2), c.gy, c.vk(-0.1), c.vi(s2), c.vy(0.35) - 1, c.vk(0.0))
	c.fill("iron", c.vi(0.2), c.vy(0.35) + 1, c.vk(-0.1), c.vi(0.4), c.vy(0.35) + 2, c.vk(0.05))      # their dinner      # theme-lint: ok (a palette role)


static func _draw_flat(c: PoiCanvas) -> void:
	for q in 9:
		var x := -1.6 + 0.38 * float(q)
		c.fill("bark" if q % 3 != 0 else "deadwood", c.vi(x), c.gy + q % 3, c.vk(-1.0 + 0.13 * float(q % 4)), c.vi(x + 0.3), c.gy + q % 3 + 1, c.vk(0.7 + 0.11 * float(q % 3)))
	c.fill("iron", c.vi(0.2), c.gy + 4, c.vk(1.0), c.vi(0.5), c.gy + 4, c.vk(1.2))      # theme-lint: ok (a palette role)
	c.fill("iron", c.vi(0.2), c.gy, c.vk(1.0), c.vi(0.5), c.gy + 3, c.vk(1.2))      # theme-lint: ok (a palette role)
