extends PlaceMoment
## The hillfort: somebody answers (MOMENTS.md 11). Three bundles of wood, one at a time, from the stone before the gate up to the basket on the
## bank; lit after dark it burns, and after three breaths a light answers from where nobody lives. The day after, somebody has come.
## `wood` bundles in the basket; `lit` the day of the morning after, and one (0: not yet). What he carries lies at the foot again after a load.

const HAND := "bundle"

var carries := false
var _burnt := -1.0                        # when it was lit, of this moment's own time (-1: before a load)
var _far_seen := false
var _basket := Vector3.ZERO


func ready() -> void:
	carries = false
	gone(HAND)
	_basket = _basket_at()
	_heap()
	_iron()
	if ended() != 0:
		if String(end_row()["id"]) == "stays" and who().size() > 0:
			folk("watch", who(), beside(), _outward(), "idle_look", "spear")
	elif came() and who().size() > 0:
		folk("comer", who(), beside(), _outward() + PI, "idle_look", "staff")


func view() -> Vector3:                   # the top of the way up inside the bank
	return hook_at("act:view", 0.0, 0.0)


func _outward() -> float:
	var h := hook("act:view")
	return float(h["yaw"]) if not h.is_empty() else yaw


## Beside the way's end along the bank, on that side where the bank goes on level.
func _basket_at() -> Vector3:
	var iron := hook("beacon")            # the fort's own basket, in countries whose bodies have one
	if not iron.is_empty():
		return foot(iron["pos"]) if _own_foot(iron["pos"]) else iron["pos"]
	var v := view()
	var o := _outward()
	var best := v
	var least := INF
	for s: float in [1.0, -1.0]:
		var p := foot(v + Vector3(cos(o), 0.0, -sin(o)) * 1.35 * s)
		if absf(p.y - v.y) < least:
			least = absf(p.y - v.y)
			best = p
	return best


## Is what one would stand on there the crest, and not the iron's own rim?
func _own_foot(p: Vector3) -> bool:
	return absf(foot(p).y - p.y) < 0.6


func beside() -> Vector3:                 # where whoever came stands: a step back from the basket, inside
	var o := _outward()
	return foot(_basket + (_basket - view()) * 0.75 - Vector3(sin(o), 0.0, cos(o)) * 0.2)


func pile() -> Vector3:                   # before the outer gap, across the way from the stone with the strokes: clear of its shadow
	var h := hook("act:read")
	if h.is_empty():
		return at(1.4, 18.2)
	var l := PoiBody.turn(Vector2((h["pos"] as Vector3).x, (h["pos"] as Vector3).z) - mid, -yaw)
	return at(-signf(l.x) * 1.7, l.y - 0.6)


func who() -> Dictionary:
	return tale_row().get("who", doc.get("who", {}))


func lit() -> bool:
	return num("lit") > 0


## The day after: somebody has walked all night.
func came() -> bool:
	return lit() and (day() > num("lit") - 1 or day() == num("lit") - 1 and hour() >= 6.0)


## Nights since the fire: 0 the first.
func night_no() -> int:
	return maxi(day() - num("lit") + 1 + int(hour() >= 12.0), 0)


func burning() -> bool:
	return lit() and not came() and ended() == 0


func _heap() -> void:
	gone("pile")
	var left := int(rule("need")) - num("wood") - int(carries)
	if lit() or left <= 0 or ended() != 0:
		return
	thing("pile", pile(), yaw + 0.4, Vector2(0.9, 0.7), 1.2, func(c: PoiCanvas) -> void:
		for q in left:
			_bundle(c, Vector3(0.0, 0.05 + 0.33 * float(q), (float(q % 2) - 0.5) * 0.3)), false, left)


static func _bundle(c: PoiCanvas, p: Vector3) -> void:
	var y := c.vy(p.y)
	var k := c.vk(p.z)
	for q in 5:
		c.fill("timber" if q % 2 == 0 else "straw", c.cx - 5 + q % 3, y + q / 2, k - 1 + q % 3, c.cx + 4 + q % 2, y + q / 2, k - 1 + q % 3)
	c.fill("bone", c.cx - 2, y, k - 1, c.cx - 2, y + 2, k + 1)


func _iron() -> void:
	gone("basket")
	var n := num("wood")
	var full := ended() != 0 and String(end_row()["id"]) == "stays"
	if full:
		n = int(rule("need"))
	elif ended() != 0:
		n = 0
	if not hook("beacon").is_empty():      # there the iron stands already: only what lies in it, and the fire
		thing("basket", _basket + Vector3(0.0, 2.1, 0.0), _outward(), Vector2(0.6, 0.6), 1.6, func(c: PoiCanvas) -> void:
			for q in n:
				c.fill("deadwood", c.cx - 2, c.gy + q * 2, c.cz - 1 + q % 2, c.cx + 2, c.gy + 1 + q * 2, c.cz + q % 2)
			if n == 0:
				c.fill("dark", c.cx - 1, c.gy, c.cz - 1, c.cx + 1, c.gy, c.cz + 1)
			if burning():
				c.flame(Vector3(0.0, 0.6, 0.0), 0.8), false, n + (10 if burning() else 0) + (20 if full else 0) + 40)
		if burning():
			lamp("blaze", _basket + Vector3(0.0, 2.9, 0.0), "ember", 3.4, 16.0)
		else:
			gone("blaze")
		return
	thing("basket", _basket, _outward(), Vector2(0.6, 0.6), 2.2, func(c: PoiCanvas) -> void:
		c.fill("iron", c.cx, c.gy, c.cz, c.cx, c.gy + 7, c.cz)      # theme-lint: ok (a palette role, or this place's own names)
		for q in 6:
			var a := float(q) * TAU / 6.0
			c.beam("rust", Vector3(c.cx, c.gy + 7, c.cz), Vector3(c.cx + roundi(sin(a) * 3.0), c.gy + 12, c.cz + roundi(cos(a) * 3.0)))
		c.ring("rust", c.cx, c.cz, 3.6, 2.6, c.gy + 11, c.gy + 11)
		for q in n:
			c.fill("deadwood", c.cx - 2, c.gy + 9 + q * 2, c.cz - 1 + q % 2, c.cx + 2, c.gy + 10 + q * 2, c.cz + q % 2)
		if burning():
			c.flame(Vector3(0.0, 1.5, 0.0), 0.8), true, n + (10 if burning() else 0) + (20 if full else 0))
	if burning():
		lamp("blaze", _basket + Vector3(0.0, 2.2, 0.0), "ember", 3.4, 16.0)
	else:
		gone("blaze")


## The light that answers: low at the land's edge, over the side where the land lies lowest; in a tale it comes nearer by the night.
func far_at() -> Vector3:
	var near_m: Array = tale_row().get("far_m", doc["far_m"])
	var m := float(near_m[mini(night_no(), near_m.size() - 1)])
	var from := Vector3(mid.x, floor_y, mid.y)
	var best := Vector3.ZERO
	var low := INF
	for q in 12:
		var a := float(q) * TAU / 12.0
		var p := from + Vector3(sin(a), 0.0, cos(a)) * m
		var g := PlaceMoments.ground(lv, p)
		if g < low - 0.05:
			low = g
			best = Vector3(p.x, g, p.z)
	best.y = maxf(best.y + 1.2, _basket.y + 0.4) if m > 40.0 else best.y + 1.2
	return best


func _show_far(on: bool) -> void:
	if not on:
		gone("far")
		gone("far_glow")
		return
	if has_thing("far"):
		return
	var p := far_at()
	thing("far", p, 0.0, Vector2(0.5, 0.5), 1.0, func(c: PoiCanvas) -> void:
		c.fill("ember", c.cx - 1, c.gy, c.cz - 1, c.cx + 1, c.gy + 2, c.cz + 1)
		c.fill("lamp", c.cx, c.gy + 3, c.cz, c.cx, c.gy + 4, c.cz))
	lamp("far_glow", p + Vector3(0.0, 0.5, 0.0), "ember", 1.2, 7.0)


func spots() -> Array:
	if ended() != 0:
		return []
	if lit():
		return [{"key": "comer", "at": _basket.lerp(view(), 0.75), "text": word("comer")}] if came() else []
	var need := int(rule("need"))
	var out: Array = []
	if num("wood") + int(carries) < need:
		out.append({"key": "wood", "at": pile(), "text": word("wood" if not carries else "wood_too")})
	if carries:
		out.append({"key": "lay", "at": view(), "text": word("lay")})
	elif num("wood") > 0:
		out.append({"key": "light", "at": view(), "text": word("light")})
	return out


func use(key: String) -> void:
	match key:
		"wood":
			if carries:                     # he cannot leave well alone
				carries = false
				gone(HAND)
				sound("pe_break_wood_1", pile(), -4.0)
				say("two")
			else:
				carries = true
				sound("hand_wood_1", pile())
				say("one" if num("wood") == 0 else "one_more")
			_heap()
		"lay":
			carries = false
			gone(HAND)
			put("wood", num("wood") + 1)
			sound("pe_break_wood_1", _basket, -2.0)
			_iron()
			if num("wood") < int(rule("need")):
				say("laid")
			else:
				say("full" if in_hours() else "full_day")
		"light":
			_kindle()
		"comer":
			ask(word("comer_title"), word("comer_text"), [{"id": "stay", "text": word("stay")}, {"id": "home", "text": word("home")}])


func _kindle() -> void:
	if not in_hours():
		sound("wick_out_1", _basket)
		say("by_day")
		return
	if num("wood") < int(rule("need")):
		put("wood", 0)                      # a flare, and it is gone: he has the walk again
		sound("matter_ignite", _basket, 0.0)
		say("too_little")
		_iron()
		_heap()
		return
	put("lit", day() + 1 + int(hour() >= 12.0))
	_burnt = time
	_far_seen = false
	sound("forge_takes_1", _basket, 4.0)      # theme-lint: ok (a palette role, or this place's own names)
	sound("matter_fire_spread", _basket, 0.0, 1.0, 60.0)
	_heap()
	_iron()
	say("burns")


func chose(id_c: String) -> void:
	if id_c == "stay":
		end("stays")
	elif id_c == "home":
		end("home")


func near(_dt: float, p: Vector3) -> void:
	if carries:                            # it goes on his shoulder
		var f := looks()
		var q := p + Vector3(0.0, 1.35, 0.0) + Vector3(-f.y, 0.0, f.x) * 0.28
		thing(HAND, q, atan2(f.x, f.y) + PI * 0.5, Vector2(0.9, 0.4), 0.6, func(c: PoiCanvas) -> void:
			_bundle(c, Vector3.ZERO))
	if burning():
		if not _far_seen and _burnt >= 0.0 and time - _burnt > rule("breaths_s"):
			_far_seen = true
			sound(String(tale_row().get("far_cue", "pe_horn_lur_1")), p + (far_at() - p).normalized() * 25.0, -8.0, 0.8, 60.0)
			say("answers", {"dir": pm.pl._dir_word(p, far_at())})
		_show_far(_far_seen or _burnt < 0.0)
		if has_thing("blaze"):
			(get_thing("blaze") as OmniLight3D).light_energy = 3.2 + 0.5 * sin(time * 11.0) + 0.3 * sin(time * 7.3)
	elif came() and ended() == 0:
		if has_thing("blaze") or not has_thing("ash"):   # the morning after, or he was here all night
			gone("blaze")
			thing("ash", foot(_basket.lerp(view(), 0.45)), 0.0, Vector2(0.4, 0.4), 0.3, func(c: PoiCanvas) -> void:
				c.disc("ash", c.cx, c.cz, 2.4, c.gy, c.gy))
			_iron()
			if who().size() > 0:
				folk("comer", who(), beside(), _outward() + PI, "idle_look", "staff")
		_show_far(who().is_empty() and PoiBodyStand.hour_in(hour(), 19.5, 5.5))
	elif ended() != 0:
		_show_far(bool(end_row().get("far", false)) and PoiBodyStand.hour_in(hour(), 19.5, 5.5))
