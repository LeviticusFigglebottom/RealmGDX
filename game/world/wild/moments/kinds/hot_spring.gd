extends PlaceMoment
## The hot spring: nobody lies in there. The boots go to the other boots, and he sits down in the water with the two carters. They ask, and he
## answers, and the water knows whether it is so: what he has in his purse, and how many things he has brought to an end out in the world.
## At a lie it boils, and all of them are out on the rocks. For every truth he gets one of theirs; and when he has two that do not
## know of each other, it is for him to say something, or not. (Nobody is ever seen there but as the steam leaves him.)
## Kept: `round` (0 to 2 so many truths told; 3 only the last word is open), `lies`, `owed` (the last lie has not been owned to).

var boots_off := false
var cool_s := 0.0                         # so long it still boils
var _rise := 0.0
var _floor := INF
var _seat := Vector3.ZERO


func ready() -> void:
	boots_off = false
	cool_s = 0.0
	if _floor != floor_y:                   # (its ground has come)
		_floor = floor_y
		_seat = foot(rim() + _in() * 1.15)
	if ended() != 0:
		thing("pegs", post(), yaw, Vector2(0.9, 0.4), 2.1, _draw_pegs.bind(posmod(tale, 3)), true)
		if String(end_row().get("id", "")) == "one" and int(rule("box")) != 0:
			thing("box", foot(post() + _aside() * 1.4), yaw + 0.2, Vector2(0.7, 0.5), 0.9, _draw_box, true)
		return
	if int(rule("hat")) != 0:
		thing("hat", post(), yaw, Vector2(0.4, 0.4), 1.9, func(c: PoiCanvas) -> void:
			box(c, "timber", Vector3(-0.05, 0.0, -0.05), Vector3(0.05, 1.3, 0.05))
			_draw_hat(c, 0.0, 1.34))
	var at_: Array[Transform3D] = []
	for i in 10:
		at_.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.01), _seat))
	many("steam", at_, Vector2(0.5, 0.5), 1.0, func(c: PoiCanvas) -> void: lump(c, "snow", Vector3(0.0, 0.45, 0.0), Vector3(0.32, 0.24, 0.3), 0.4))


## Three pegs: two of theirs, one of his.
static func _draw_pegs(c: PoiCanvas, n: int) -> void:
	for x: float in [-0.65, 0.65]:
		box(c, "timber", Vector3(x - 0.06, 0.0, -0.06), Vector3(x + 0.06, 1.55, 0.06))
	box(c, "plank", Vector3(-0.8, 1.3, -0.04), Vector3(0.8, 1.5, 0.06))
	for q in 3:
		box(c, "timber", Vector3(-0.52 + 0.5 * float(q), 1.36, 0.08), Vector3(-0.44 + 0.5 * float(q), 1.42, 0.26))
	for q2 in 2:
		box(c, "hide" if q2 == 0 else "canvas", Vector3(-0.62 + 0.5 * float(q2), 1.12, 0.12), Vector3(-0.34 + 0.5 * float(q2), 1.36, 0.28))
	box(c, "bone", Vector3(0.44, 1.52, 0.02), Vector3(0.56, 1.6, 0.08))
	if n == 2:
		_draw_hat(c, 0.0, 1.55)


static func _draw_hat(c: PoiCanvas, x: float, y: float) -> void:
	box(c, "dark", Vector3(x - 0.26, y, -0.26), Vector3(x + 0.26, y + 0.05, 0.26))
	box(c, "dark", Vector3(x - 0.15, y + 0.06, -0.15), Vector3(x + 0.15, y + 0.28, 0.15))
	box(c, PoiCanvas.BRIGHT, Vector3(x - 0.05, y + 0.1, 0.17), Vector3(x + 0.05, y + 0.22, 0.19))


static func _draw_box(c: PoiCanvas) -> void:
	box(c, "plank", Vector3(-0.5, 0.0, -0.3), Vector3(0.5, 0.5, 0.3))
	box(c, "timber", Vector3(-0.55, 0.5, -0.34), Vector3(0.55, 0.58, 0.34))
	for x: float in [-0.36, 0.3]:
		box(c, PoiCanvas.METAL, Vector3(x, 0.0, 0.32), Vector3(x + 0.06, 0.6, 0.34))


# ------------------------------------------------------------------ where things are

func rim() -> Vector3:                    # where one steps over the edge
	return hook_at("act:bathe", 0.0, 3.0)


func _in() -> Vector3:                    # from there into the water
	var h := hook("act:bathe")
	var a := float(h["yaw"]) if not h.is_empty() else yaw + PI
	return Vector3(sin(a), 0.0, cos(a))


func _aside() -> Vector3:
	var v := _in()
	return Vector3(-v.z, 0.0, v.x)


func seat() -> Vector3:
	return _seat


func post() -> Vector3:                   # beside the way in, at its edge
	return foot(rim() - _in() * 1.3 + _aside() * 1.5)


func their_boots() -> Vector3:
	return foot(rim() - _in() * 0.7 - _aside() * 1.0)


# ------------------------------------------------------------------ what is so

## What he has brought to an end so far, here and anywhere.
func deeds() -> int:
	var n := 0
	var all: Dictionary = pm.pl.store(lv).places
	for k: Variant in all:
		n += int(int((all[k] as Dictionary).get(PRE + END, 0)) != 0)
	return n


## The true answer to a question: the id of its row.
func truth(q: int) -> String:
	var v := pm.pl._money(lv) if q == 0 else deeds()
	var steps: Array = doc["has_cp" if q == 0 else "deeds_n"]
	return "a0" if v < int(steps[0]) else ("a1" if v < int(steps[1]) else "a2")


func here() -> bool:
	return in_hours()


func spots() -> Array:
	if ended() != 0:
		return []
	var out: Array = []
	if int(rule("hat")) != 0:
		out.append({"key": "hat", "at": post(), "reach": 1.1, "text": word("look_hat")})
	if not boots_off:
		out.append({"key": "boots", "at": rim(), "reach": 1.3, "text": word("boots")})
	else:
		out.append({"key": "sit", "at": seat(), "reach": 1.3, "text": word("sit" if num("round") == 0 else "talk")})
	return out


func use(key: String) -> void:
	match key:
		"hat":
			say("hat")
		"boots":
			if not here():
				say("nobody")
				return
			boots_off = true
			cue("cloth", rim())
			thing("boots", their_boots(), atan2(_in().x, _in().z), Vector2(0.9, 0.4), 0.7, func(c: PoiCanvas) -> void:
				for q in 3:
					for s: float in [0.0, 0.18]:
						var x := -0.66 + 0.48 * float(q) + s
						box(c, "hide" if q != 1 else "dark", Vector3(x, 0.0, -0.16), Vector3(x + 0.1, 0.08, 0.12))
						box(c, "hide" if q != 1 else "dark", Vector3(x, 0.08, -0.16), Vector3(x + 0.1, 0.36, -0.04)))
			if int(rule("hat")) != 0:
				var q2 := seat() + _in() * 0.7 + _aside() * 1.2
				folk("third", tale_row()["third"], foot(q2) - Vector3(0.0, 0.45, 0.0), StandIns.yaw_to(q2, seat()), "idle_look")
			say("boots_off")
		"sit":
			if not here():
				say("nobody")
			elif cool_s > 0.0:
				say("still_hot")
			else:
				cue("water", seat(), -4.0)
				_asks()


func _asks() -> void:
	if num("owed") != 0:
		ask(word("water"), word("q_owed"), [{"id": "own", "text": word("own")}, {"id": "deny", "text": word("deny")}])
		return
	match num("round"):
		0, 1:
			var q := "q%d" % num("round")
			var rows: Array = []
			for i in 3:
				rows.append({"id": "a%d" % i, "text": word("%s_a%d" % [q, i])})
			ask(word("water"), word(q), rows)
		2:
			ask(word("water"), word("q2"), [{"id": "yes", "text": word("yes")}, {"id": "no", "text": word("no")}])
		_:
			_last("")


func _last(before: String) -> void:
	ask(word("last_title"), (before + " " + word("last")).strip_edges(), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}])


func chose(id_c: String) -> void:
	var n := num("round")
	match id_c:
		"own":
			put("owed", 0)
			show(word("water"), word("owned"))
		"deny":
			_boils()
		"a0", "a1", "a2":
			if n > 1:
				return
			if id_c != truth(n):
				_boils()
				return
			put("round", n + 1)
			show(word("true_title"), word("true") + " " + word("truth%d" % n))
		"yes", "no":
			put("round", 3)
			_last(word("heart_" + id_c))
		"one", "other":
			if n < 3:
				return
			if id_c == "other" and int(rule("hat")) != 0:
				_steams(6.0)
			boots_off = false
			no_folk("third")
			end(id_c)


## It was a lie.
func _boils() -> void:
	put("lies", mini(num("lies") + 1, 99))
	put("owed", 1)
	_steams(rule("cool_s"))
	give({"hurt": 0.03})
	say("boils")


func _steams(secs: float) -> void:
	cool_s = secs
	cue("boils", seat(), 6.0, 1.0, 60.0)
	cue("splash", seat(), 4.0)


func near(dt: float, p: Vector3) -> void:
	if cool_s > 0.0:
		cool_s -= dt
		if cool_s <= 0.0 and ended() == 0:
			say("cooled")
	if ended() != 0:
		return
	if boots_off and flat(p, rim()) > rule("gone_m"):
		boots_off = false
		gone("boots")
		no_folk("third")
		say("boots_on")
	# The steam: a little of it always, a wall of it after a lie.
	_rise += dt
	var k := 1.0 if cool_s > 0.0 else 0.38
	var v := _in()
	for i in lies("steam").size():
		var u := fposmod(_rise * (0.55 if cool_s > 0.0 else 0.16) + float(i) / 10.0, 1.0)
		var a := float(i) * 2.4
		var q := seat() + v * 0.5 + Vector3(cos(a) * (0.5 + 0.9 * u), 0.3 + 2.6 * u * k, sin(a) * (0.5 + 0.9 * u))
		put_one("steam", i, Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * maxf(k * (0.4 + 1.2 * u) * (1.0 - smoothstep(0.7, 1.0, u)), 0.01)), q))
