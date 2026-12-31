extends PlaceMoment
## The ice shrine: in the middle of a sentence. Her words froze as she spoke them, outward, and stand before her in the snow, the first the
## nearest. He takes them up, three at a time and not for too long, and lays them on a step in the order in which they were said: the right
## one freezes fast, a wrong one slides off and stands where it was. The seventh he may lay down, or keep.
## Kept: `met`, `laid` (how many lie fast: always the first so many), `slid` (how many slid off). What he carries is water after a load.

const N := 7

var at_word: Array[Vector3] = []          # where each stands
var hand: Array = []                      # {i, left}: what he carries, the first taken first
var _floor := INF
var _drip := false


func ready() -> void:
	if at_word.is_empty() or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		_strew()
	hand.clear()
	_drip = false
	_lay()


# ------------------------------------------------------------------ where they are

func step_m() -> Vector3:                 # the step, beside the way in
	return at(1.35, half.y + 0.7)


func beside() -> Vector3:                 # where somebody has been sitting the whole time
	return foot(step_m() + _out(1.35) * 2.6)


func _out(turn: float) -> Vector3:
	return Vector3(sin(yaw + turn), 0.0, cos(yaw + turn))


## Outwards from the step, each farther than the one before, and never two in one line: over the driest and evenest of a few ways.
func _strew() -> void:
	at_word.clear()
	var from := step_m()
	var turns: Array[float] = [-0.95, -0.55, -0.2, 0.15, 0.5, 0.85]
	var was := 9.0
	for i in N:
		var far := rule("first_m") + rule("apart_m") * float(i)
		var best := from + _out(0.0) * far
		var least := INF
		var took := 0.0
		for q in turns.size():
			var a := turns[(q + int(draw01("word%d" % i, false) * 6.0)) % turns.size()]
			if absf(a - was) < 0.3:
				continue
			var c := from + _out(a) * far
			var bad := way_cost(from, _out(a), far) + 0.05 * float(q)
			for o in at_word:
				bad += 6.0 if flat(o, c) < 1.9 else 0.0
			if bad < least:
				least = bad
				best = c
				took = a
		was = took
		at_word.append(foot(Vector3(best.x, PlaceMoments.ground(lv, best), best.z)))


func part(i: int) -> String:
	return String((tale_row().get("parts", doc["parts"]) as Array)[i])


## The first n of them as one sentence, with dots where it breaks off.
func row(n: int) -> String:
	var out := ""
	for i in n:
		out += ("" if i == 0 else " ") + part(i)
	return out if n >= N else out + (" ..." if n > 0 else "")


func in_hand(i: int) -> bool:
	return hand.any(func(h: Dictionary) -> bool: return int(h["i"]) == i)


func laid() -> int:
	return num("laid") if ended() == 0 else (N if String(end_row()["id"]) == "lay" else N - 1)


# ------------------------------------------------------------------ what stands there

func _lay() -> void:
	var n := laid()
	thing("step", step_m(), yaw, Vector2(1.5, 0.6), 0.9, func(c: PoiCanvas) -> void:
		box(c, "snow", Vector3(-1.15, 0.0, -0.24), Vector3(1.15, 0.2, 0.24))
		for q in N:
			var x := -0.96 + 0.32 * float(q)
			if q < n:
				lump(c, "crystal", Vector3(x, 0.36, 0.0), Vector3(0.1, 0.18, 0.1), 0.0)
			else:
				box(c, "dark", Vector3(x - 0.04, 0.2, -0.06), Vector3(x + 0.04, 0.2, 0.06)), false, n)
	for i in N:
		if i < n or in_hand(i):
			gone("word%d" % i)
		else:
			thing("word%d" % i, at_word[i], yaw + float(i) * 1.1, Vector2(0.5, 0.5), 1.6, func(c: PoiCanvas) -> void:
				_draw_word(c))
	var hollows: Array[Transform3D] = []      # where each stood: small while it is there
	for i in N:
		hollows.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 0.4, 1.0) if i < n or in_hand(i) else Vector3.ONE * 0.001), at_word[i]))
	many("hollows", hollows, Vector2(0.6, 0.6), 0.3, func(c: PoiCanvas) -> void:
		c.ring("snow", c.cx, c.cz, 2.9, 1.7, c.gy, c.gy))
	if tale == 2:
		_his_things(n)


static func _draw_word(c: PoiCanvas) -> void:
	bar(c, "crystal", Vector3(0.0, 0.0, 0.0), Vector3(0.1, 0.85, 0.05), 2)
	bar(c, "crystal", Vector3(0.05, 0.0, 0.0), Vector3(-0.2, 0.45, 0.1), 1)
	bar(c, "snow", Vector3(0.05, 0.3, 0.02), Vector3(0.1, 0.7, 0.05), 1)
	lump(c, "snow", Vector3(0.1, 1.15, 0.05), Vector3(0.14, 0.08, 0.1), 0.3)      # the breath
	c.disc("snow", c.cx, c.cz, 2.6, c.gy, c.gy)


## Who sits by the way when six of them lie there; and what he leaves behind.
func _his_things(n: int) -> void:
	var over_ := ended() != 0
	var sits := int(end_row().get("sits", 0)) == 1 if over_ else (n >= N - 1 and int(rule("sitter")) == 1)
	if sits:
		thing("sitter", beside(), StandIns.yaw_to(beside(), step_m()), Vector2(0.8, 0.8), 2.4, func(c: PoiCanvas) -> void:
			lump(c, "stone", Vector3(0.0, 0.2, -0.1), Vector3(0.5, 0.3, 0.4), 0.15)
			lump(c, "dark", Vector3(0.0, 0.85, 0.0), Vector3(0.34, 0.55, 0.28), 0.05)
			for x: float in [-0.18, 0.18]:
				bar(c, "dark", Vector3(x, 0.55, 0.1), Vector3(x, 0.5, 0.5), 2)
				bar(c, "dark", Vector3(x, 0.5, 0.5), Vector3(x, 0.0, 0.5), 1)
			lump(c, "dark", Vector3(0.0, 1.5, 0.05), Vector3(0.18, 0.2, 0.18), 0.0)
			box(c, "dark", Vector3(-0.3, 1.64, -0.24), Vector3(0.3, 1.68, 0.34))
			for x: float in [-0.24, 0.24]:
				lump(c, "snow", Vector3(x, 1.3, 0.0), Vector3(0.16, 0.08, 0.2), 0.1)
			box(c, "snow", Vector3(-0.24, 1.74, -0.18), Vector3(0.24, 1.76, 0.26)))
	else:
		gone("sitter")
	if sits or int(end_row().get("scythe", 0)) == 1:
		var p := foot(beside() + _out(-0.4) * 0.8) if sits else foot(step_m() + _out(1.57) * 1.35)
		thing("scythe", p, yaw, Vector2(0.9, 0.9), 2.4, func(c: PoiCanvas) -> void:
			bar(c, "timber", Vector3(0.1, 0.0, 0.2), Vector3(-0.1, 2.0, -0.15), 1)
			for q in 7:
				var t := float(q) / 6.0
				bar(c, "rust", Vector3(-0.1 + 0.7 * t, 2.0 - 0.35 * t * t, -0.15), Vector3(-0.1 + 0.7 * t, 1.9 - 0.42 * t * t, -0.15), 1))
	else:
		gone("scythe")


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0:
		return []
	if num("met") == 0:
		return [{"key": "look", "at": step_m(), "reach": 1.9, "text": word("look")}]
	var out: Array = []
	if not hand.is_empty():
		out.append({"key": "lay", "at": step_m(), "reach": 1.6, "text": word("lay", {"w": part(int(hand[0]["i"]))})})
	for i in range(num("laid"), N):
		if not in_hand(i):
			out.append({"key": "take%d" % i, "at": at_word[i], "reach": 1.1, "text": word("take")})
	return out


func use(key: String) -> void:
	if key == "look":
		put("met", 1)
		show(word("met_title"), word("met_text"))
	elif key == "lay":
		_lay_down()
	else:
		var i := int(key.right(1))
		if hand.size() >= int(rule("hands")):
			say("full")
			return
		hand.append({"i": i, "left": rule("melt_s")})
		cue("take", at_word[i])
		say("says", {"w": part(i)})
		_lay()


func _lay_down() -> void:
	var i := int(hand[0]["i"])
	if i != num("laid"):
		hand.pop_front()
		put("slid", mini(num("slid") + 1, 99))
		cue("slides", step_m())
		_lay()
		say("slides" if num("slid") < 2 else "slides2")
		return
	if i == N - 1:
		ask(word("ask_title"), word("ask_text", {"row": row(N - 1)}), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}])
		return
	hand.pop_front()
	put("laid", i + 1)
	cue("fits", step_m())
	_lay()
	say("fits", {"row": row(i + 1)})


func chose(id_c: String) -> void:
	if num("laid") != N - 1 or not id_c in ["one", "other"]:
		return
	hand.clear()
	cue("whole" if id_c == "one" else "melts", step_m())
	end("lay" if id_c == "one" else "keep", {"all": row(N), "row": row(N - 1)})


# ------------------------------------------------------------------ what he carries

func near(dt: float, p: Vector3) -> void:
	if ended() != 0 or hand.is_empty():
		return
	var far := flat(p, step_m()) > rule("gone_m")
	for h: Dictionary in hand:
		h["left"] = float(h["left"]) - dt
	var first: Dictionary = hand[0]
	if float(first["left"]) <= 0.0 or far:
		hand.pop_front()
		_drip = false
		cue("melts", p)
		_lay()
		say("melts", {"w": part(int(first["i"]))})
	elif float(first["left"]) < rule("drips_s") and not _drip:
		_drip = true
		say("drips")
	elif float(first["left"]) >= rule("drips_s"):
		_drip = false
