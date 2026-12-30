extends PlaceMoment
## The oracle: she says what he will do, and he tries not to. He may ask her anything; what she answers is a small thing about the next
## quarter of an hour, said exactly. It comes true or it does not, and that is his doing.
##   tale 0  he will come back in here before he has gone home: outside he finds her ring in his own hand
##   tale 1  he will stand still before he has gone fifty paces from her door, and the way does what it can
##   tale 2  the first one he meets outside will dig his grave: an old man with a spade, on his way to the leeks
## Kept: `asked` (what he asked, 1 and up), `out` (he has been outside since). A walk that a load cuts off begins again at her door.

var _walk := -1.0                         # metres from her door on the walk of tale 1, -1: not on it
var _still := 0.0
var _said := 0
var _digger := Vector3.INF
var _floor := INF


func ready() -> void:
	_walk = -1.0
	_still = 0.0
	if _digger == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		_digger = at(signf(local(seat()).x + 0.01) * -(half.x - 2.0), half.y + 6.0)
	_lay()


func seat() -> Vector3:                   # where she sits, by the hour
	return hook_at("person:day" if PoiBodyStand.hour_in(hour(), 6.0, 20.0) else "person:night", 2.2, -6.5)


func ask_at() -> Vector3:                 # before her: where the way in ends
	return hook_at("inside", 2.2, -4.9)


func door() -> Vector3:
	return hook_at("way:0", 0.0, 2.5)


func how() -> String:
	return String(end_row().get("id", ""))


func abroad() -> bool:                    # he has her word, and has been out with it
	return num("asked") != 0 and num("out") != 0 and ended() == 0


func _lay() -> void:
	if tale == 0 and how() == "false":
		thing("ring", _ring_stone(), yaw, Vector2(0.5, 0.5), 0.9, func(c: PoiCanvas) -> void:
			lump(c, "stone", Vector3(0.0, 0.2, 0.0), Vector3(0.34, 0.3, 0.3), 0.15)
			box(c, "accent", Vector3(-0.06, 0.5, -0.06), Vector3(0.06, 0.56, 0.06)))
	elif tale == 0 and how() == "true":
		thing("bowl", foot(ask_at().lerp(seat(), 0.45)), yaw, Vector2(0.4, 0.4), 0.5, func(c: PoiCanvas) -> void:
			c.disc("bone", c.cx, c.cz, 1.8, c.gy, c.gy)
			box(c, "accent", Vector3(-0.06, 0.13, -0.06), Vector3(0.06, 0.2, 0.06)))
	elif tale == 1 and ended() != 0:       # a stone where he stood; or beyond the fifty paces, with a mark on it
		var far := 12.0 if how() == "true" else rule("paces_m") + 1.5
		var q := door() + _outward() * far
		thing("mark", foot(q), yaw, Vector2(0.6, 0.6), 1.3, func(c: PoiCanvas) -> void:
			lump(c, "stone", Vector3(0.0, 0.4, 0.0), Vector3(0.28, 0.6, 0.2), 0.12)
			box(c, "bone", Vector3(-0.12, 0.6, 0.2), Vector3(0.12, 0.66, 0.26)))
	elif tale == 2 and (num("asked") != 0):
		var over_ := ended() != 0
		if not over_:
			folk("digger", doc["digger"], _digger, StandIns.yaw_to(_digger, door()), "idle_look")
		thing("bed", foot(_digger + _across() * 1.6), yaw, Vector2(1.6, 1.2), 0.9, func(c: PoiCanvas) -> void:
			_leeks(c, over_), false, num(END))
	else:
		no_folk("digger")


static func _leeks(c: PoiCanvas, grown: bool) -> void:
	lump(c, "soil", Vector3(0.0, 0.0, 0.0), Vector3(1.3, 0.22, 0.8), 0.15)
	if not grown:
		return
	for q in 12:
		var x := -0.9 + 0.36 * float(q % 6)
		var z := -0.3 + 0.6 * float(q / 6)
		box(c, "crop", Vector3(x, 0.2, z), Vector3(x + 0.08, 0.55, z + 0.08))


func _ring_stone() -> Vector3:
	return foot(door() + _outward() * 2.5 + _across() * 1.8)


func _outward() -> Vector3:
	var q := PoiBody.turn(Vector2(0.0, 1.0), yaw)
	return Vector3(q.x, 0.0, q.y)


func _across() -> Vector3:
	return _outward().cross(Vector3.UP)


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	if num("asked") == 0:
		return [{"key": "ask", "at": ask_at(), "text": word("ask")}]
	if not abroad():
		return [{"key": "again", "at": ask_at(), "text": word("again")}]
	match tale:
		0:
			return [{"key": "back", "at": ask_at(), "text": word("back")}, {"key": "leave_it", "at": _ring_stone(), "text": word("leave_it")}]
		2:
			return [{"key": "digger", "at": foot(_digger + (door() - _digger).normalized() * 1.0), "reach": 2.2, "text": word("digger")}]
	return []


func use(key: String) -> void:
	match key:
		"ask":
			var rows: Array = []
			for q in 4:
				rows.append({"id": "q%d" % (q + 1), "text": word("q" + str(q + 1))})
			ask(word("ask_title"), word("ask_text"), rows + [{"id": "leave", "text": word("nothing")}])
		"again":
			sound("pl_breath_near_1", seat(), -2.0)
			say("said_already")
		"back":
			end("true")
		"leave_it":
			end("false")
		"digger":
			ask(word("digger_title"), word("digger_text"), [{"id": "dig", "text": word("dig")}, {"id": "tell_him", "text": word("tell_him")}])


func chose(id_c: String) -> void:
	if id_c.begins_with("q") and num("asked") == 0:
		put("asked", int(id_c.trim_prefix("q")))
		sound("pl_breath_near_1", seat(), 0.0, 0.8)
		show(word("told_title"), word("a" + id_c.trim_prefix("q")) + " " + word("told"))
		_lay()
	elif id_c == "dig":
		end("true")
	elif id_c == "tell_him":
		end("false")


# ------------------------------------------------------------------ what comes of it

func near(dt: float, p: Vector3) -> void:
	if num("asked") == 0 or ended() != 0:
		return
	var l := local(p) - local(door())
	if tale == 1:                          # (his being out there says nothing: she spoke of the walk from her door)
		_fifty(dt, p, l.y)
	elif num("out") == 0 and l.y > rule("find_m"):
		put("out", 1)
		sound("pl_coins_1" if tale == 0 else "pe_tool_spade_1", p, -6.0)
		say("outside")


## Fifty paces: whoever stands before he has gone them has done what she said. Back in at her door it begins anew.
func _fifty(dt: float, p: Vector3, out_m: float) -> void:
	if _walk < 0.0:
		if out_m > 0.5 and out_m < 4.0 and pace() > 0.5:
			_walk = 0.0
			_still = 0.0
			_said = 0
			say("walk")
		return
	if out_m < -1.0:
		_walk = -1.0
		return
	_walk = maxf(_walk, flat(p, door()))
	var lures: Array = doc["lures_m"]
	if _said < lures.size() and _walk > float(lures[_said]):
		_said += 1
		match _said:
			1:
				sound("pl_far_knock_1", door(), 2.0)
			2:
				sound("pl_coins_2", p, 0.0)
				thing("coin", foot(p + (p - door()).normalized() * 3.0), 0.0, Vector2(0.3, 0.3), 0.3, func(c: PoiCanvas) -> void:
					box(c, "accent", Vector3(-0.1, 0.0, -0.1), Vector3(0.1, 0.05, 0.1)))
		say("lure" + str(_said))
	if _walk > rule("paces_m"):
		_walk = -1.0
		end("false")
		return
	_still = _still + dt if pace() < 0.3 else 0.0
	if _still > rule("still_s"):
		_walk = -1.0
		end("true")
