extends PlaceMoment
## The giant's grave: he counts (MOMENTS.md 18). Something knocks under the great stone and waits for an answer: one more than its own,
## the same again, or the end of the tune. Heard, and shown to whoever plays without sound: a pebble on the stone jumps at each knock.

enum {STILL, KNOCKS, WAITS, HEARS}

var mode := STILL
var round_no := 0
var his := 0                              # knocks he has given in this answer
var _next := 0.0                          # when it knocks next, or gives up waiting
var _done := 0                            # knocks of this round it has given
var _hop := 0.0
var _peb_y := 0.0


func ready() -> void:
	mode = STILL
	round_no = 0
	his = 0
	var peb := _top(ear())
	_peb_y = peb.y
	thing("pebble", peb, 0.0, Vector2(0.4, 0.4), 0.5, func(c: PoiCanvas) -> void:
		lump(c, "bone", Vector3(0.0, 0.08, 0.0), Vector3(0.14, 0.1, 0.14), 0.1))
	if ended() != 0:                       # the other knuckle, at the other end
		var hd := hook("act:rob")
		if not hd.is_empty():
			var l := PoiBody.turn(Vector2((hd["pos"] as Vector3).x, (hd["pos"] as Vector3).z) - mid, -yaw)
			var q := at(-signf(l.x) * half.x * 0.86, -1.6)
			thing("knuckle", q, yaw, Vector2(1.3, 1.0), 2.0, func(c: PoiCanvas) -> void:
				lump(c, "bone", Vector3(0.0, 0.7, 0.0), Vector3(0.75, 0.85, 0.5), 0.2)
				lump(c, "bone", Vector3(0.7, 0.45, 0.0), Vector3(0.45, 0.5, 0.4), 0.2), true)


func ear() -> Vector3:
	return hook_at("act:read", 0.0, half.y * 0.4)


func _top(a: Vector3) -> Vector3:
	var q := a + Vector3(sin(yaw + PI), 0.0, cos(yaw + PI)) * 0.7
	return foot(Vector3(q.x, a.y + 0.8, q.z))


func rounds() -> Array:
	return tale_row().get("rounds", doc["rounds"])


func spots() -> Array:
	if ended() != 0:
		return []
	match mode:
		STILL:
			return [{"key": "ear", "at": ear(), "text": word("ear")}]
		KNOCKS:
			return []
	return [{"key": "knock", "at": ear(), "text": word("knock")}]


func use(key: String) -> void:
	if key == "ear":
		say("begin")
		_ask(0)
		return
	his += 1
	mode = HEARS
	_next = time + rule("wait_s")
	sound("pe_door_knock_1", ear(), 0.0, 1.0)


func _ask(n: int) -> void:
	round_no = n
	mode = KNOCKS
	his = 0
	_done = 0
	_next = time + 1.3


func _gap(n: int) -> float:
	var gs: Variant = tale_row().get("gaps_s", null)
	return float((gs as Array)[mini(n, (gs as Array).size() - 1)]) if gs is Array else rule("knock_s")


func near(dt: float, p: Vector3) -> void:
	var peb := get_thing("pebble")
	if peb != null:
		_hop = maxf(_hop - dt * 3.0, 0.0)
		peb.position.y = _peb_y + sin(_hop * PI) * 0.12
	if mode == STILL:
		return
	if flat(p, ear()) > 5.0:
		mode = STILL
		return
	if time < _next:
		return
	match mode:
		KNOCKS:
			_done += 1
			_hop = 1.0
			sound("pl_far_knock_1", ear(), 4.0, 0.8, 30.0)
			if _done >= int(rounds()[round_no][0]):
				mode = WAITS
				_next = time + rule("beg_s")
			else:
				_next = time + _gap(_done - 1)
		WAITS:
			say("hint")
			_ask(round_no)
		HEARS:
			if his != int(rounds()[round_no][1]):
				sound("pl_moan_1", ear(), -4.0, 0.6)
				say("wrong")
				_ask(0)
			elif round_no + 1 >= rounds().size():
				mode = STILL
				sound("pl_quake_2", ear(), 4.0, 0.8, 160.0)
				end("counted")
			else:
				say("right" if round_no == 0 else "right2")
				_ask(round_no + 1)
