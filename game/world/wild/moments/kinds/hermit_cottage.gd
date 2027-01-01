extends PlaceMoment
## The hermit: follow the goat. A black goat stands before the yard with something in her mouth, and goes, and looks round. Too near and she
## bolts, too far and she waits; three frights and she has gone home. Where she stops lies why he left people. He is told, or he is not.
## A people's own tale (`peoples`) has another guide (`guide`), who takes him in another way (`walk`): "follow" as the goat does; "stands", it goes
## only while he stands still; "driven", it walks behind him and sits down when he goes wrong; "call", it is never seen, and calls from where
## it wants him. What lies there is drawn by `lies`.
## Kept: `found` (he has seen it), `frights` (how often she went home without him). A walk that a load cuts off begins again.

const Lies := preload("res://world/wild/moments/kinds/hermit_cottage_lies.gd")

enum {WAITS, LEADS, STANDS}

var mode := WAITS
var she := {}                             # the goat: {pos, yaw, clip}
var end_at := Vector3.INF                 # where it lies
var fright := 0
var _floor := INF
var _start := Vector3.ZERO
var _bolt := 0.0                          # so long yet she runs
var _calm := 0.0                          # so long yet she cannot be frightened again
var _alone := 0.0
var _warned := false
var _best := INF                          # driven, called: the nearest he has come to it


func ready() -> void:
	if end_at == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		_start = clear_of_spot([at(1.2, half.y + 1.2), at(4.2, half.y + 1.4), at(-4.2, half.y + 1.4), at(1.2, half.y + 4.6)] as Array[Vector3])
		end_at = way_out(_start, doc["far_m"])
	mode = STANDS if num("found") != 0 and ended() == 0 else WAITS
	fright = 0
	_bolt = 0.0
	var g: Dictionary = tale_row().get("guide", {})
	she = {"pos": foot(end_at + _back() * 2.2 + _across() * 1.4) if mode == STANDS else _start, "yaw": yaw, "clip": _rests(), "coat": int(g.get("coat", 0)), "scale": float(g.get("scale", 1.0)), "shown": walk() != "call"}
	if g.is_empty():
		she["tint"] = Color(0.07, 0.065, 0.07)      # theme-lint: ok (a black goat)
	elif g.has("shade"):
		she["tint"] = Color(float(g["shade"]), float(g["shade"]), float(g["shade"]))      # theme-lint: ok (the beast's own coat, darker)
	host_of("goat", String(g.get("species", "goat")), [she])
	if g.has("carries"):
		var what := String(g["carries"])
		carved("load", she["pos"], 0.0, Vector2(0.8, 0.8), 1.4, func(c: PoiCanvas) -> void:
			PoiFine.put(c, "load", Vector3(0.0, 0.7, 0.0), Basis.IDENTITY, {"solid": false, "draw": func(f: PoiFine, _more: Dictionary) -> void:      # theme-lint: ok (a form of PoiFine)
				Lies.load_of(f, what)}), false, hash(what))
	_lay()
	_bears()


## What it carries goes with it.
func _bears() -> void:
	var n := get_thing("load")
	if n != null:
		n.global_transform = Transform3D(Basis(Vector3.UP, float(she["yaw"])), (she["pos"] as Vector3) + Vector3(0.0, float(tale_row()["guide"].get("back_m", 1.2)) - 0.7, 0.0))


## The way this tale's guide has of taking him there.
func walk() -> String:
	return String(tale_row().get("walk", "follow"))


## What it does where it stands: the guide's own, for not every beast grazes.
func _rests() -> String:
	return String((tale_row().get("guide", {}) as Dictionary).get("rests", "graze"))


## Its voice: 0 a call, 1 the other, 2 the last, 3 alarm.
func _voice(i: int, db := 0.0, far := 40.0) -> void:
	var v: Array = (tale_row().get("guide", {}) as Dictionary).get("voice", ["goat_bleat_1", "goat_bleat_2", "goat_bleat_3", "goat_alarm_1"])
	sound(String(v[i]), she["pos"] if walk() != "call" else end_at + Vector3(0.0, 1.0, 0.0), db, float((tale_row().get("guide", {}) as Dictionary).get("pitch", 1.0)), far)


func how() -> String:
	return String(end_row().get("id", ""))


func _back() -> Vector3:                   # from the far end home
	var d := _start - end_at
	return Vector3(d.x, 0.0, d.z).normalized()


func _across() -> Vector3:
	return _back().cross(Vector3.UP)


# ------------------------------------------------------------------ what lies there

func _lay() -> void:
	var face := atan2(_back().x, _back().z)
	if tale_row().has("lies"):
		var what := String(tale_row()["lies"])
		var done := ended()
		carved("lies", end_at, face, Vector2(1.5, 1.5), 1.9, func(c: PoiCanvas) -> void:
			PoiFine.put(c, "lies", Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": func(f: PoiFine, _more: Dictionary) -> void:      # theme-lint: ok (a form of PoiFine)
				Lies.draw(f, what, done)}), false, hash([what, done]))
	match tale if not tale_row().has("lies") else -1:
		0:
			thing("root", end_at, face, Vector2(1.6, 1.2), 1.6, func(c: PoiCanvas) -> void:
				_root(c, how()), true, 1 + num(END))
		1:
			var ring: Array[Transform3D] = []
			for q in int(rule("carved")):
				var a := float(q) * TAU / rule("carved")
				ring.append(Transform3D(Basis(Vector3.UP, a + PI).scaled(Vector3(1.0, 0.75 + 0.09 * float(q * 5 % 7), 1.0)), foot(end_at + Vector3(sin(a), 0.0, cos(a)) * 1.7)))
			many("carved", ring, Vector2(0.4, 0.4), 1.2, func(c: PoiCanvas) -> void:
				_carved(c, "timber"))
			thing("apart", foot(end_at + (_back() * 0.6 if how() == "tell" else _back() * -2.9)), face if how() == "tell" else face + PI, Vector2(0.4, 0.4), 1.2, func(c: PoiCanvas) -> void:
				_carved(c, "bark"), false, num(END))
		2:
			thing("hearth", end_at, face, Vector2(0.9, 0.9), 0.9, func(c: PoiCanvas) -> void:
				c.ring("rubble", c.cx, c.cz, 4.0, 2.6, c.gy, c.gy + 1)
				c.flame(Vector3(0.0, 0.15, 0.0), 0.3))
			folk("other", doc["other"], foot(end_at - _back() * 1.3), face, "idle_look")
	if how() == "tell":                    # a second one to sit on, where there was one too few
		thing("second", foot(_seat() + (_start - _seat()).normalized() * 1.1), yaw, Vector2(0.5, 0.5), 0.9, func(c: PoiCanvas) -> void:
			c.disc("plank", c.cx, c.cz, 2.2, c.gy + 3, c.gy + 3)
			for q in 3:
				var a := float(q) * TAU / 3.0
				c.beam("timber", Vector3(c.cx + sin(a) * 1.8, c.gy, c.cz + cos(a) * 1.8), Vector3(c.cx + sin(a), c.gy + 3, c.cz + cos(a))))


static func _root(c: PoiCanvas, end_id: String) -> void:
	lump(c, "bark", Vector3(0.0, 0.35, -0.3), Vector3(1.1, 0.75, 0.55), 0.25)
	bar(c, "deadwood", Vector3(-0.6, 0.7, -0.2), Vector3(-1.3, 0.1, 0.6), 2)
	bar(c, "deadwood", Vector3(0.6, 0.7, -0.2), Vector3(1.2, 0.1, 0.7), 2)
	box(c, "dark", Vector3(-0.4, 0.0, 0.12), Vector3(0.4, 0.5, 0.35))
	if end_id == "keep":
		box(c, "stone", Vector3(-0.45, 0.0, 0.3), Vector3(0.45, 0.6, 0.5))
	elif end_id == "":
		for q in 5:
			box(c, "canvas" if q % 2 == 0 else "bone", Vector3(-0.3 + 0.05 * float(q % 3), 0.08 * float(q), 0.25), Vector3(0.2, 0.08 * float(q) + 0.05, 0.5))


static func _carved(c: PoiCanvas, role: String) -> void:
	lump(c, role, Vector3(0.0, 0.3, 0.0), Vector3(0.17, 0.34, 0.14), 0.1)
	lump(c, role, Vector3(0.0, 0.72, 0.02), Vector3(0.12, 0.14, 0.12), 0.05)
	c.fill("dark", c.cx - 1, c.vy(0.74), c.vk(0.13), c.cx - 1, c.vy(0.74), c.vk(0.13))
	c.fill("dark", c.cx + 1, c.vy(0.74), c.vk(0.13), c.cx + 1, c.vy(0.74), c.vk(0.13))


## Where he sits by day, and by night.
func _seat() -> Vector3:
	return hook_at("person:day" if PoiBodyStand.hour_in(hour(), 6.0, 19.0) else "person:night", -2.4, 1.6)


# ------------------------------------------------------------------ the key

func spots() -> Array:
	if ended() != 0 or mode == LEADS:
		return []
	if num("found") != 0:
		return [{"key": "him", "at": _seat(), "reach": 2.0, "text": word("him")}]
	if mode == STANDS:
		return [{"key": "look", "at": foot(end_at + _back() * 1.0), "text": word("look")}]
	return [{"key": "goat", "at": she["pos"], "reach": 2.2, "text": word("goat")}]


func use(key: String) -> void:
	match key:
		"goat":
			mode = LEADS
			fright = 0
			_bolt = 1.6 if walk() == "follow" else 0.0
			_calm = 4.0
			_warned = false
			_alone = 0.0
			_best = flat(me(), end_at)
			_voice(0)
			say("goes" if num("frights") == 0 else "goes_again", {"dir": pm.pl._dir_word(_start, end_at)})
		"look":
			put("found", 1)
			sound("pe_step_leaves_common_1", end_at)
			show(word("look_title"), word("look_text"))
		"him":
			ask(word("him_title"), word("him_text"), [{"id": "tell", "text": word("tell")}, {"id": "keep", "text": word("keep")}])


func chose(id_c: String) -> void:
	if id_c in ["tell", "keep"]:
		end(id_c)


# ------------------------------------------------------------------ the goat

func near(dt: float, p: Vector3) -> void:
	_bears()
	if mode != LEADS:
		return
	match walk():
		"driven":
			_driven(dt, p)
			return
		"call":
			_called(dt, p)
			return
	var at_: Vector3 = she["pos"]
	var d := flat(p, at_)
	_bolt = maxf(_bolt - dt, 0.0)
	_calm = maxf(_calm - dt, 0.0)
	if d < rule("near_m") and _calm <= 0.0:
		fright += 1
		if fright >= int(rule("frights")):
			_home("home")
			return
		_bolt = 1.4
		_calm = 3.0
		_voice(3)
		say("bolts")
	if d > rule("lost_m"):
		_home("lost")
		return
	var goes := legs() < rule("still_mps", 0.3) if walk() == "stands" else d <= rule("far_m_off")
	if not goes and _bolt <= 0.0:
		_alone += dt
		she["clip"] = String((tale_row().get("guide", {}) as Dictionary).get("waits", "alert"))
		if _alone > 2.5:
			_alone = -6.0
			_voice(1, 4.0, 70.0)
			if not _warned:
				_warned = true
				say("waits")
		return
	_alone = minf(_alone, 0.0) if d <= rule("far_m_off") * 0.8 else _alone
	var to := end_at + _back() * 2.2 + _across() * 1.4
	var left := flat(at_, to)
	if left < 0.3:
		_there()
		return
	var step := minf((rule("bolt_mps") if _bolt > 0.0 else rule("goat_mps")) * dt, left)
	var q := at_ + Vector3(to.x - at_.x, 0.0, to.z - at_.z).normalized() * step
	she["pos"] = Vector3(q.x, PlaceMoments.ground(lv, q), q.z)
	she["yaw"] = atan2(to.x - at_.x, to.z - at_.z)


func _there() -> void:
	mode = STANDS
	she["clip"] = _rests()
	_voice(2)
	say("there")


## It walks behind him, where he goes; he has to go where it wants him. Farther from there than he was by wrong_m: it sits down and will not.
func _driven(dt: float, p: Vector3) -> void:
	_calm = maxf(_calm - dt, 0.0)
	var left := flat(p, end_at)
	var at_: Vector3 = she["pos"]
	if left < rule("here_m", 4.5):
		_there()
		return
	if flat(p, at_) > rule("lost_m"):
		_home("lost")
		return
	_best = minf(_best, left)
	if left > _best + rule("wrong_m", 6.0):
		she["clip"] = String((tale_row().get("guide", {}) as Dictionary).get("waits", "alert"))
		if _calm <= 0.0:
			fright += 1
			if fright >= int(rule("frights")):
				_home("home")
				return
			_calm = rule("sulk_s", 9.0)
			_voice(3)
			say("bolts" if fright == 1 else "waits", {"dir": pm.pl._dir_word(p, end_at)})
			_best = left - rule("wrong_m", 6.0) * 0.5      # (from here on it counts anew)
		return
	var behind := p + Vector3(p.x - end_at.x, 0.0, p.z - end_at.z).normalized() * 2.4
	var d := flat(at_, behind)
	if d < 0.5:
		she["clip"] = "stand"
		return
	var q := at_ + Vector3(behind.x - at_.x, 0.0, behind.z - at_.z).normalized() * minf(rule("goat_mps") * dt, d)
	she["pos"] = Vector3(q.x, PlaceMoments.ground(lv, q), q.z)
	she["yaw"] = atan2(behind.x - at_.x, behind.z - at_.z)


## It is never seen. It calls from there, and the line says from where; who comes at a run hears nothing for a while.
func _called(dt: float, p: Vector3) -> void:
	_calm = maxf(_calm - dt, 0.0)
	_bolt = maxf(_bolt - dt, 0.0)
	var left := flat(p, end_at)
	if left < rule("here_m", 4.5):
		_there()
		return
	if left > flat(_start, end_at) + rule("lost_m"):
		_home("lost")
		return
	if legs() > rule("loud_mps", 4.2) and left < rule("hears_m", 45.0) and _calm <= 0.0:
		fright += 1
		if fright >= int(rule("frights")):
			_home("home")
			return
		_calm = 5.0
		_bolt = 6.0
		say("bolts")
		return
	if _bolt > 0.0:
		return
	_alone -= dt
	if _alone <= 0.0:
		_alone = rule("calls_s", 5.0)
		_voice(1, 6.0, 120.0)
		if left < _best - 12.0 or not _warned:
			_best = left
			_warned = true
			say("waits", {"dir": pm.pl._dir_word(p, end_at), "dist": str(roundi(left / 5.0) * 5)})


## She has had enough of him: there she stands again, before the yard.
func _home(why: String) -> void:
	mode = WAITS
	put("frights", mini(num("frights") + 1, 99))
	_voice(3)
	she["pos"] = _start
	she["clip"] = _rests()
	say(why)
