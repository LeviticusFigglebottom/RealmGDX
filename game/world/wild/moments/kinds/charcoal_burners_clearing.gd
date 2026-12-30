extends PlaceMoment
## The charcoal burners' clearing: sit up with the clamp. All night she smokes under her turf, and one has to know what the smoke says:
## yellow, and she burns through there, and wants a wet sod; white, in puffs, and she chokes, and wants the pole. He sees it, he fetches
## the one or the other, and is round on that side before it is too late. The wrong thing makes it worse. Six times, and it is morning,
## and what the burner has told him of, or hidden from him, is to be decided.
## Kept: `burnt` (nights that went wrong), `sat` (he has sat through one). The night itself is never kept: after a load it begins again.

enum {IDLE, WATCH, DAWN}
const TURF := "turf"
const POLE := "pole"

var mode := IDLE
var hand := ""                            # what he has fetched
var trouble := ""                         # "yellow", "white" or none
var side := 0                             # at which of `holes`
var left_s := 0.0
var count := 0                            # so many he has stopped tonight
var holes: Array[Vector3] = []            # where one stands at her, round the side that is free
var clamp_at := Vector3.ZERO
var round_m := 2.3                        # how far out her foot reaches
var bench := Vector3.ZERO                 # the stool, with the sods to one side of it and the pole to the other
var _out := Vector3.BACK                  # from her to the stool
var _wait := 0.0
var _hiss := 0.0
var _plume: MultiMeshInstance3D = null    # the smoke of that place
var _floor := INF


func ready() -> void:
	_still()
	mode = DAWN if num("sat") != 0 and ended() == 0 else IDLE
	if _floor != floor_y:                   # (its ground has come)
		_floor = floor_y
		_lie()
	if ended() != 0:
		_what_stays()
		return
	thing("stool", bench, 0.0, Vector2(0.4, 0.4), 0.7, _draw_stool)
	thing("sods", sods(), 0.3, Vector2(0.8, 0.6), 0.9, func(c: PoiCanvas) -> void:
		for q in 6:
			var x := -0.45 + 0.42 * float(q % 3) + 0.1 * float(q / 3)
			box(c, "soil", Vector3(x, 0.02 + 0.2 * float(q / 3), -0.28), Vector3(x + 0.36, 0.1 + 0.2 * float(q / 3), 0.28))
			box(c, "moss", Vector3(x, 0.14 + 0.2 * float(q / 3), -0.28), Vector3(x + 0.36, 0.2 + 0.2 * float(q / 3), 0.28)))
	thing("rack", rack(), 0.0, Vector2(0.5, 1.4), 1.6, func(c: PoiCanvas) -> void:
		for z: float in [-0.7, 0.7]:
			bar(c, "timber", Vector3(-0.25, 0.0, z), Vector3(0.1, 0.8, z), 1)
			bar(c, "timber", Vector3(0.25, 0.0, z), Vector3(-0.1, 0.8, z), 1)
		bar(c, "plank", Vector3(0.0, 0.7, -1.2), Vector3(0.0, 0.7, 1.0), 2)
		bar(c, "char", Vector3(0.0, 0.7, 0.8), Vector3(0.0, 0.7, 1.3), 2))
	var post := foot(bench + _out * 0.9 - _aside() * 0.5)      # by its light he finds the sods and the pole
	thing("lantern_post", post, atan2(-_out.x, -_out.z), Vector2(0.3, 0.5), 2.3, func(c: PoiCanvas) -> void:
		box(c, "timber", Vector3(-0.05, 0.0, -0.05), Vector3(0.05, 2.0, 0.05))
		box(c, "timber", Vector3(-0.04, 1.95, 0.0), Vector3(0.04, 2.05, 0.36))
		box(c, "lamp", Vector3(-0.08, 1.6, 0.24), Vector3(0.08, 1.86, 0.4)))
	lamp("lantern", post - _out * 0.4 + Vector3(0.0, 1.5, 0.0), "lamp", 1.5, 8.0)
	if mode == IDLE and _night():
		_company(false)


static func _draw_stool(c: PoiCanvas) -> void:
	box(c, "timber", Vector3(-0.04, 0.0, -0.04), Vector3(0.04, 0.42, 0.04))
	box(c, "plank", Vector3(-0.2, 0.42, -0.2), Vector3(0.2, 0.48, 0.2))


func _night() -> bool:
	return in_hours()


# ------------------------------------------------------------------ how she lies

func _dir(a: float) -> Vector3:            # round her, in the body's own turn
	var q := PoiBody.turn(Vector2(cos(a), sin(a)), yaw)
	return Vector3(q.x, 0.0, q.y)


## Can a man stand there: the floor, and nothing on it?
func _bare(p: Vector3) -> bool:
	var l := local(p).abs()
	return l.x < half.x - 0.6 and l.y < half.y - 0.6 and absf(foot(p).y - floor_y) < 0.24


## Hurdles stand to windward of her, so one gets at her only from the other side. Five places there, as far apart as may be; and the first
## bare piece of ground before them for the stool.
func _lie() -> void:
	var h := hook("smoke")
	var top: Vector3 = h["pos"] if not h.is_empty() else over(4.0, 2.4, 0.0)
	clamp_at = Vector3(top.x, floor_y, top.z)
	round_m = clampf((top.y - floor_y - 0.2) / 0.95, 1.9, 2.8)
	var free: Array[float] = []
	for q in 15:
		var a := lerpf(-0.95, 2.5, float(q) / 14.0)
		if _bare(clamp_at + _dir(a) * (round_m + 0.75)) and _bare(clamp_at + _dir(a) * (round_m + 1.2)):
			free.append(a)
	if free.size() < 5:
		free.assign([-0.8, 0.0, 0.8, 1.6, 2.4])
	holes.clear()
	for q in 5:
		holes.append(foot(clamp_at + _dir(free[roundi(float(q) / 4.0 * float(free.size() - 1))]) * (round_m + 0.75)))
	var most := -1
	for far: float in [2.7, 3.2, 2.2]:
		for q2 in 9:
			var a2: float = free[free.size() / 2] + 0.35 * float((q2 + 1) / 2) * (1.0 if q2 % 2 == 0 else -1.0)
			var d := _dir(a2)
			var p := clamp_at + d * (round_m + far)
			var x := Vector3(-d.z, 0.0, d.x)
			var n := 0
			for s: float in [-2.0, -1.5, -0.8, 0.0, 0.8, 1.5, 2.0]:
				for t: float in [-0.5, 0.4]:
					n += int(_bare(p + x * s + d * t))
			if n > most:
				most = n
				bench = foot(p)
				_out = d


func _aside() -> Vector3:
	return Vector3(-_out.z, 0.0, _out.x)


func sods() -> Vector3:
	return foot(bench + _aside() * 1.6)


func rack() -> Vector3:
	return foot(bench - _aside() * 1.6)


# ------------------------------------------------------------------ who is there

## The tale's own company: one who sleeps, one who waits by the hut, one across the smoke.
func _company(awake: bool) -> void:
	var who: Dictionary = tale_row().get("who", {})
	if who.is_empty():
		return
	var p := bench + _out * 1.3 + _aside() * 0.8
	folk("burner", who, foot(p), StandIns.yaw_to(p, clamp_at), "idle_look" if awake else String(tale_row().get("does", "idle_look")))


## The third tale: he stands across from there, at the place where it will be next.
func _shows(p: Vector3) -> void:
	if int(rule("points")) != 0:
		var q := foot(p + (p - clamp_at).normalized() * 1.7)
		no_folk("across")
		folk("across", tale_row()["across"], q, StandIns.yaw_to(q, clamp_at), "mourn")
		lamp("pale", q + Vector3(0.0, 1.6, 0.0), "bone", 0.5, 3.0)


# ------------------------------------------------------------------ the night

func _still() -> void:
	hand = ""
	trouble = ""
	left_s = 0.0
	count = 0
	_clears()
	gone("eye")
	gone("pale")
	no_folk("across")


func spots() -> Array:
	if ended() != 0:
		return []
	match mode:
		IDLE:
			return [{"key": "sit", "at": bench, "reach": 1.5, "text": word("sit")}]
		DAWN:
			return [{"key": "dawn", "at": bench, "reach": 1.5, "text": word("dawn")}]
	var out: Array = []
	if hand != TURF:
		out.append({"key": TURF, "at": sods(), "reach": 1.4, "text": word("take_turf")})
	if hand != POLE:
		out.append({"key": POLE, "at": rack(), "reach": 1.4, "text": word("take_pole")})
	if trouble != "":
		out.append({"key": "hole", "at": holes[side], "reach": 1.6, "text": word("press_" + hand if hand != "" else "press_none")})
	return out


func use(key: String) -> void:
	match key:
		"sit":
			if not _night():
				say("by_day")
				return
			_still()
			mode = WATCH
			_wait = 6.0
			_company(false)
			say("begins" if num("burnt") == 0 else "begins_again")
		"dawn":
			ask(word("dawn_title"), word("dawn_text"), [{"id": "one", "text": word("one")}, {"id": "other", "text": word("other")}])
		TURF, POLE:
			hand = key
			cue(key, me(), -4.0)
			say("got_" + key)
		"hole":
			_presses()


## The right thing stops it, the wrong one costs half of what time there was.
func _presses() -> void:
	if hand == "":
		give({"hurt": 0.02})
		say("bare")
		return
	if (hand == TURF) != (trouble == "yellow"):
		left_s *= 0.5
		cue("hiss", holes[side], 4.0, 0.7)
		say("worse_" + hand)
		return
	cue(hand, holes[side], 2.0)
	hand = ""
	trouble = ""
	_clears()
	gone("eye")
	count += 1
	_wait = 4.5
	pass_minutes(int(rule("each_min")))
	if count < int(rule("times")):
		tell(String((tale_row().get("between", doc["between"]) as Array)[count - 1]))
		return
	_still()
	put("sat", 1)
	mode = DAWN
	cue("morning", clamp_at + Vector3(0.0, 6.0, 0.0), 0.0, 1.0, 60.0)
	_company(false)
	say("morning")


func chose(id_c: String) -> void:
	if mode == DAWN and id_c in ["one", "other"]:
		mode = IDLE
		no_folk("burner")
		end(id_c)


## What comes next, and where: this night's own, the same for whoever loads.
func _comes() -> void:
	var key := "%d_%d" % [num("burnt"), count]
	trouble = "yellow" if count == 0 else ("white" if count == 1 or draw01("what" + key) < 0.45 else "yellow")
	left_s = lerpf(rule("first_s"), rule("last_s"), float(count) / maxf(rule("times") - 1.0, 1.0))
	_hiss = 0.0
	cue("hiss", holes[side], 4.0, 1.0 if trouble == "yellow" else 0.6)
	say(trouble if count < 2 else trouble + "_again", {"dir": pm.pl._dir_word(clamp_at, holes[side])})
	_smokes()
	lamp("eye", _hole() + (holes[side] - clamp_at).normalized() * 0.4, "ember" if trouble == "yellow" else "bone", 1.6, 5.0)


## The game's own smoke, in the colour of what is wrong there.
func _smokes() -> void:
	_clears()
	if not pm.pl.bodies.visuals:
		return
	var v := (holes[side] - clamp_at).normalized()
	_plume = PoiBodyStand.air("smoke", PackedVector3Array([node.to_local(_hole()), node.to_local(_hole() + v * 0.35 - Vector3(0.0, 0.3, 0.0))]), 90.0)
	((_plume.multimesh.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter(&"tint", pm.colour(self, "straw" if trouble == "yellow" else "snow"))
	node.add_child(_plume)


func _clears() -> void:
	if is_instance_valid(_plume):
		_plume.queue_free()
	_plume = null


func _hole() -> Vector3:                   # in her turf, before him
	var v := (holes[side] - clamp_at).normalized()
	return clamp_at + v * round_m * 0.82 + Vector3(0.0, round_m * 0.5, 0.0)


func near(dt: float, p: Vector3) -> void:
	if mode != WATCH:
		if ended() == 0 and mode == IDLE and _night() != folks.has_person("burner") and not (tale_row().get("who", {}) as Dictionary).is_empty():
			if _night():
				_company(false)
			else:
				no_folk("burner")
		return
	if flat(p, clamp_at) > rule("gone_m"):
		_still()
		mode = IDLE
		say("left")
		return
	if trouble == "":
		var was := _wait
		_wait -= dt
		if was > 2.6 and _wait <= 2.6:
			side = posmod(side + 1 + int(draw01("where%d_%d" % [num("burnt"), count]) * 4.0), 5) if count > 0 else int(draw01("where%d" % num("burnt")) * 5.0)
			_shows(holes[side])
		if _wait <= 0.0:
			_comes()
		return
	left_s -= dt
	_hiss -= dt
	if _hiss <= 0.0:
		_hiss = clampf(left_s * 0.12, 0.4, 2.0)
		cue("hiss" if trouble == "yellow" else "puff", holes[side], 2.0, 1.0, 30.0)
	if left_s <= 0.0:
		_burns()


## Too late: they all come running.
func _burns() -> void:
	var what := trouble
	cue("flares" if what == "yellow" else "hiss", clamp_at, 6.0, 0.8, 60.0)
	_still()
	mode = IDLE
	put("burnt", mini(num("burnt") + 1, 99))
	give({"hurt": 0.03, "minutes": 60})
	say("burnt" if what == "yellow" else "choked")


# ------------------------------------------------------------------ what is there for good

func _what_stays() -> void:
	var one := String(end_row()["id"]) == "one"
	match posmod(tale, 3):
		0:
			thing("bed", bench, atan2(_out.x, _out.z), Vector2(1.2, 0.8), 1.9, _draw_bed, true)
		1:
			thing("post", bench, atan2(_out.x, _out.z), Vector2(0.7, 0.5), 2.2, _draw_likeness.bind(one), true)
		_:
			if one:
				thing("lair", bench, atan2(_out.x, _out.z), Vector2(1.3, 0.8), 0.7, _draw_lair)
			else:
				thing("stool", bench, 0.0, Vector2(0.4, 0.4), 0.9, func(c: PoiCanvas) -> void:
					_draw_stool(c)
					box(c, "straw", Vector3(-0.1, 0.5, -0.06), Vector3(0.1, 0.6, 0.08)))


static func _draw_bed(c: PoiCanvas) -> void:
	for x: float in [-0.95, 0.95]:
		for z: float in [-0.45, 0.45]:
			box(c, "timber", Vector3(x - 0.05, 0.0, z - 0.05), Vector3(x + 0.05, 1.45 if z < 0.0 else 1.2, z + 0.05))
	box(c, "plank", Vector3(-1.0, 0.3, -0.5), Vector3(1.0, 0.4, 0.5))
	box(c, "straw", Vector3(-0.95, 0.42, -0.42), Vector3(0.95, 0.52, 0.42))
	box(c, "hide", Vector3(-0.4, 0.54, -0.45), Vector3(0.95, 0.6, 0.45))
	box(c, "canvas", Vector3(-0.92, 0.54, -0.3), Vector3(-0.55, 0.66, 0.3))
	for q in 5:
		var z2 := -0.6 + 0.3 * float(q)
		box(c, "moss" if q % 2 == 0 else "soil", Vector3(-1.1, 1.5 - 0.07 * float(q), z2 - 0.05), Vector3(1.1, 1.62 - 0.07 * float(q), z2 + 0.24))


## A small beast in charcoal on a post; or a piece of bark with a face on it.
static func _draw_likeness(c: PoiCanvas, one: bool) -> void:
	box(c, "timber", Vector3(-0.07, 0.0, -0.07), Vector3(0.07, 1.2, 0.07))
	if one:
		box(c, "plank", Vector3(-0.4, 1.2, -0.16), Vector3(0.4, 1.26, 0.16))
		for x: float in [-0.24, 0.2]:
			for z: float in [-0.08, 0.07]:
				box(c, "char", Vector3(x, 1.3, z), Vector3(x + 0.04, 1.5, z + 0.02))
		box(c, "char", Vector3(-0.26, 1.52, -0.09), Vector3(0.26, 1.72, 0.09))
		box(c, "char", Vector3(0.2, 1.7, -0.05), Vector3(0.33, 1.95, 0.05))
		box(c, "char", Vector3(0.3, 1.86, -0.05), Vector3(0.5, 1.96, 0.05))
		box(c, "char", Vector3(-0.38, 1.5, -0.02), Vector3(-0.28, 1.68, 0.02))
	else:
		box(c, "bone", Vector3(-0.42, 1.0, 0.1), Vector3(0.42, 1.95, 0.14))
		for e: Array in [[-0.22, 1.62, -0.12, 1.7], [0.12, 1.62, 0.22, 1.7], [-0.02, 1.42, 0.04, 1.56], [-0.2, 1.24, 0.2, 1.28], [-0.26, 1.3, -0.2, 1.34], [0.2, 1.3, 0.26, 1.34], [-0.4, 1.45, -0.32, 1.7], [0.32, 1.45, 0.4, 1.7], [-0.28, 1.82, 0.28, 1.88]]:
			box(c, "char", Vector3(float(e[0]), float(e[1]), 0.16), Vector3(float(e[2]), float(e[3]), 0.18))


static func _draw_lair(c: PoiCanvas) -> void:
	lump(c, "moss", Vector3(0.0, 0.05, 0.0), Vector3(1.05, 0.3, 0.5), 0.15)
	lump(c, "moss", Vector3(-0.75, 0.18, 0.0), Vector3(0.28, 0.26, 0.26), 0.1)
	for q in 5:
		box(c, "accent", Vector3(-0.5 + 0.3 * float(q), 0.36, 0.2 * float(q % 2) - 0.1), Vector3(-0.46 + 0.3 * float(q), 0.44, 0.2 * float(q % 2) - 0.06))
