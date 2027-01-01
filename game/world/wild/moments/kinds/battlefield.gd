extends PlaceMoment
## The old battlefield, on its day: they waited for my word (GREAT_SIX.md 1). By day he sets the banner pole upright in the captains' stone.
## From nine at night both hosts stand, a hundred a side, and wait. Each captain tells him something of the watchword that is half gone on
## the stone; whoever gives an order must say both words. Three orders, three ends.
## Kept: `pole` (it stands), `paper` (the third tale: the pole's cap is off). The night itself is never kept: after a load they rise again.

const HAND := "carried"
const RANKS := 4
const FILES := 25
const FILE_M := 1.45
const RANK_M := 1.7
const FRONT_M := 9.2                      # from the stone to either front rank
const TALL_M := 4.6                       # the pole

enum {DAY, RISE, STAND, HOME, FINISH, MARCH}

var mode := DAY
var began := 0.0
var carries := false
var _stone := Vector2.ZERO               # the stone, in the body's own metres
var _heard := [false, false]             # which captain he has listened to, this night
var _order := ""
var _words := [-1, -1]
var _beat := 0.0
var _winner := 0
var _fell := 0
var _tick := 0                            # frames: who is asked for what in this one, and who in the next


func ready() -> void:
	mode = DAY
	carries = false
	_heard = [false, false]
	var h := hook("act:search")
	var s := signf(local(h["pos"]).x) if not h.is_empty() else 1.0
	_stone = Vector2(-s * 1.5, 4.7)
	thing("stone", stone(), yaw + 0.3, Vector2(0.8, 0.6), 1.2, _draw_stone, true)
	_set_pole()
	if ended() != 0:
		_leave_behind(String(end_row()["id"]))


func stone() -> Vector3:
	return at(_stone.x, _stone.y)


func by_stone() -> Vector3:               # before it, on the way side
	return at(_stone.x * 0.25, _stone.y)


func grass() -> Vector3:                  # where the pole lies
	return at(_stone.x * 1.3, 12.4)


func captain_at(side: int) -> Vector3:    # 0: on the hill side of the stone, 1: on the road's side
	return at(_stone.x * (0.7 if side == 0 else 0.1), _stone.y + (-3.0 if side == 0 else 3.7))


func night() -> bool:
	return mode != DAY


func can_order() -> bool:
	return _heard[0] and _heard[1]


## The third tale: both have asked for a paper, and the pole's brass cap is loose.
func _wants_cap() -> bool:
	return int(rule("paper")) == 1 and num("paper") == 0 and can_order()


func _draw_stone(c: PoiCanvas) -> void:
	lump(c, "stone", Vector3(0.0, 0.2, 0.0), Vector3(0.62, 0.5, 0.42), 0.25)
	box(c, "dark", Vector3(-0.3, 0.42, 0.36), Vector3(0.3, 0.46, 0.5))
	box(c, "dark", Vector3(-0.3, 0.24, 0.38), Vector3(0.18, 0.28, 0.52))


func _draw_pole(c: PoiCanvas, flies: bool) -> void:
	bar(c, "timber", Vector3.ZERO, Vector3(0.0, TALL_M, 0.0), 1)
	bar(c, "brass", Vector3(0.0, TALL_M, 0.0), Vector3(0.0, TALL_M + 0.3, 0.0), 1)      # theme-lint: ok (a palette role)
	if flies:
		for q in 9:
			var y := TALL_M - 0.25 - 0.05 * float(q % 3)
			box(c, "cloth" if q % 4 != 1 else "accent", Vector3(0.14 + 0.14 * float(q), y - 0.95 + 0.1 * float((q * 5) % 4), 0.0), Vector3(0.24 + 0.14 * float(q), y, 0.06))


func _set_pole() -> void:
	gone("pole")
	if carries:
		return
	if num("pole") == 0 and ended() == 0:
		thing("pole", grass() + Vector3(0.0, 0.1, 0.0), yaw + 1.2, Vector2(0.5, 2.6), 0.9, _draw_lying)
	else:
		thing("pole", foot(stone()) + Vector3(0.0, -0.3, 0.0), yaw, Vector2(1.7, 0.5), TALL_M + 0.8, _draw_pole.bind(true), false, 1)


func _draw_lying(c: PoiCanvas) -> void:
	bar(c, "timber", Vector3(0.0, 0.05, -2.3), Vector3(0.0, 0.05, 2.1), 1)
	bar(c, "brass", Vector3(0.0, 0.05, 2.1), Vector3(0.0, 0.05, 2.4), 1)      # theme-lint: ok (a palette role)
	box(c, "cloth", Vector3(-0.1, 0.0, 0.9), Vector3(0.4, 0.2, 2.0))


# ------------------------------------------------------------------ what he does

func spots() -> Array:
	if ended() != 0:
		return []
	if num("pole") == 0:
		if not carries:
			return [{"key": "take", "at": grass(), "text": word("take")}]
		return [{"key": "set", "at": by_stone(), "text": word("set")}]
	if mode == DAY:
		return [{"key": "read", "at": by_stone(), "text": word("read")}]
	if mode != STAND:
		return []
	var out: Array = [{"key": "order", "at": by_stone(), "text": word("cap" if _wants_cap() else "order")}]
	for i in 2:
		out.append({"key": "captain%d" % i, "at": captain_at(i), "text": word("captain")})
	return out


func use(key: String) -> void:
	match key:
		"take":
			carries = true
			_set_pole()
			sound("hand_wood_2", grass())
			say("taken")
		"set":
			carries = false
			gone(HAND)
			put("pole", 1)
			_set_pole()
			sound("impact_wood", stone(), 0.0, 0.8)
			show(word("stone_title"), "%s\n%s\n%s" % [word("set_said"), _cut(), battle()])
		"read":
			show(word("stone_title"), "%s\n%s" % [_cut(), battle()])
		"captain0":
			_speak(0)
		"captain1":
			_speak(1)
		"order":
			if _wants_cap():
				put("paper", 1)
				sound("pe_break_wood_1", stone(), -6.0, 1.3)
				show(word("cap_title"), word("cap_text"))
				return
			ask(word("order_title"), word("order_text"), [{"id": "home", "text": word("say_home")}, {"id": "finish", "text": word("say_finish")},
				{"id": "march", "text": word("say_march")}, {"id": "leave", "text": word("say_nothing")}])


func _cut() -> String:
	var hole := {"gap0": word("gap0", {"word": "....."}), "gap1": word("gap1", {"word": "....."})}
	return word("cut_paper", hole) if num("paper") == 1 else word("cut", hole)


## What the Chronicle knows of the battle; nothing when this field's own is forgotten.
func battle() -> String:
	var b: Dictionary = pm.pl.lore_facts(lv, pm.pl.plan_row(id)).get("battle", {})
	if b.is_empty() or int(b.get("dead", 0)) <= 0 or String(b.get("sides", "")) == "":
		return word("nobody_knows")
	return word("known", {"year": str(int(b["year"])), "dead": str(int(b["dead"])), "sides": String(b["sides"])})


func _speak(side: int) -> void:
	var paper := int(rule("paper")) == 1
	_heard[side] = true
	sound("pl_breath_near_1", captain_at(side), 0.0, 0.8)
	if paper and num("paper") == 0:
		show(word("captain_title%d" % side), word("waits%d" % side))
		return
	show(word("captain_title%d" % side), word("tells%d" % side))


func chose(id_c: String) -> void:
	if id_c in ["home", "finish", "march"]:
		_order = id_c
		_words = [-1, -1]
		_ask_word(0)
	elif id_c.begins_with("w"):
		var side := int(id_c.substr(1, 1))
		_words[side] = int(id_c.substr(2, 1))
		if side == 0:
			_ask_word(1)
		else:
			_give_order()


func _ask_word(side: int) -> void:
	var rows: Array = []
	var list: Array = tale_row()["words%d" % side]
	for i in list.size():
		rows.append({"id": "w%d%d" % [side, i], "text": word("gap%d" % side, {"word": String(list[i])})})
	ask(word("word_title%d" % side), word("word_text"), rows)


func _give_order() -> void:
	var right: Array = tale_row()["right"]
	if _words[0] != int(right[0]) or _words[1] != int(right[1]):
		sound("pe_hit_blunt_shield_1", stone(), 4.0, 0.7, 60.0)
		var bad := 0 if _words[0] != int(right[0]) else 1
		if _words[0] != int(right[0]) and _words[1] != int(right[1]):
			say("no_word")
		else:
			say("not_ours%d" % bad)
		return
	_go({"home": HOME, "finish": FINISH, "march": MARCH}[_order])
	_beat = 0.0
	_winner = int(draw01("who stands", false) * 2.0)
	_fell = 0
	say("go_" + _order)
	sound("pe_horn_ox_1" if _order != "home" else "pe_horn_lur_2", stone(), 2.0, 0.8, 90.0)
	if mode == MARCH:
		_fall_in()


# ------------------------------------------------------------------ the hosts

func _go(to: int) -> void:
	mode = to
	began = time


## Where the nth man of a side stands: metres of the body. Two dressed lines, no man quite in his place.
func man_at(side: int, n: int) -> Vector2:
	var f := n % FILES
	var r := n / FILES
	var h := VoxelVolume.hash3(n, side, 7) - 0.5
	var x := (float(f) - float(FILES - 1) * 0.5) * FILE_M + h * 0.35
	var d := FRONT_M + float(r) * RANK_M + (VoxelVolume.hash3(n, side, 11) - 0.5) * 0.4
	return Vector2(x, _stone.y + (-d if side == 0 else d))


func _faces(side: int) -> float:
	return yaw if side == 0 else yaw + PI


func _rise() -> void:
	_go(RISE)
	_heard = [false, false]
	_beat = 0.0
	for side in 2:
		var rows: Array = []
		for n in RANKS * FILES:
			var q := man_at(side, n)
			var p := at(q.x, q.y)
			p.y = minf(p.y, PlaceMoments.ground(lv, p) + 1.5)      # on a mound, not on a wagon
			rows.append({"pos": p - Vector3(0.0, 2.0, 0.0), "y": p.y, "yaw": _faces(side), "clip": "stand", "coat": side if n % 12 != 5 else 2, "tint": _tint(side)})
		host_of("host%d" % side, "revenant_soldier", rows)
	var caps: Array = []
	for side in 2:
		var p := captain_at(side)
		caps.append({"pos": p, "y": p.y, "yaw": _faces(side), "clip": "rest" if side == 0 else "stand", "coat": 3, "scale": 1.08, "tint": _tint(side)})
	host_of("captains", "revenant_soldier", caps)
	say("rise")
	sound("pe_drum_war_1", stone(), 4.0, 0.7, 90.0)
	lamp("pale0", over(0.0, 3.0, _stone.y - FRONT_M), "bone", 0.8, 22.0)
	lamp("pale1", over(0.0, 3.0, _stone.y + FRONT_M), "bone", 0.8, 22.0)
	if pm.pl.bodies.visuals and not has_thing("mist"):
		var ps := PackedVector3Array()
		for i in 44:
			ps.append(at(-17.0 + 34.0 * VoxelVolume.hash3(i, 3, 3), _stone.y + (-1.0 if i % 2 == 0 else 1.0) * lerpf(5.0, 14.0, VoxelVolume.hash3(i, 5, 3))))
		var m := PoiBodyStand.air("steam", ps, 90.0)
		((m.multimesh.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter(&"rise", 0.5)      # it lies on the grass: as steam it stood up in plumes
		node.add_child(m)
		_things["mist"] = m


## Two pale liveries, as the grass and the rain have left them.
func _tint(side: int) -> Color:
	var t: Array = (doc["tints"] as Array)[side]
	return Color(float(t[0]), float(t[1]), float(t[2]))


func _lie_down() -> void:
	mode = DAY
	for k: String in ["host0", "host1", "captains"]:
		no_host(k)
	for k: String in ["pale0", "pale1", "mist"]:
		gone(k)


func near(dt: float, p: Vector3) -> void:
	if carries:
		var f := looks()
		var q := p + Vector3(0.0, 1.35, 0.0) + Vector3(-f.y, 0.0, f.x) * 0.3
		thing(HAND, q, atan2(f.x, f.y), Vector2(0.5, 2.6), 0.9, _draw_lying)
	if ended() != 0 or num("pole") == 0:
		return
	if mode == DAY:
		if in_hours() and flat(p, stone()) < rule("rise_m"):
			_rise()
		return
	if mode in [RISE, STAND] and not in_hours():
		_lie_down()
		say("dawn")
		return
	_tick += 1
	var since := time - began
	match mode:
		RISE:
			var up := clampf(since / rule("rise_s"), 0.0, 1.0)
			for side in 2:
				for r: Dictionary in host_rows("host%d" % side):
					r["pos"].y = float(r["y"]) - 2.0 * (1.0 - up)
			if up >= 1.0:
				_go(STAND)
				say("stand")
		STAND:
			_wait(dt, p)
		HOME:
			_homewards(dt, since)
		FINISH:
			_finish(dt, since)
		MARCH:
			_march(dt, since)


## They breathe, a drum goes; whoever he walks past turns as far as a man in a rank may.
func _wait(dt: float, p: Vector3) -> void:
	_beat -= dt
	if _beat <= 0.0:
		_beat = 5.0
		sound("pe_drum_war_2", stone(), -8.0, 0.6, 60.0)
		sound("mist_breathes", p + (stone() - p).limit_length(6.0), 6.0, 1.0, 40.0)
	for side in 2:
		if absf(local(p).y - (_stone.y + (-1.0 if side == 0 else 1.0) * (FRONT_M + 2.5))) > 9.0:
			continue
		var rows := host_rows("host%d" % side)
		var ahead := _faces(side)
		for n in range(_tick % 3, rows.size(), 3):             # a third of them a frame, three times as far: nobody sees a head lag by a thirtieth of a second
			var r: Dictionary = rows[n]
			var q: Vector3 = r["pos"]
			var dx := p.x - q.x
			var dz := p.z - q.z
			var want := ahead
			if dx * dx + dz * dz < 16.0:
				want += clampf(angle_difference(want, atan2(dx, dz)), -0.8, 0.8)
			elif r["yaw"] == ahead:
				continue
			var now := lerp_angle(float(r["yaw"]), want, minf(dt * 9.0, 1.0))
			r["yaw"] = ahead if want == ahead and absf(angle_difference(now, ahead)) < 0.005 else now


## Along the body's own ground, without a ray for each: the height goes over to the land's in a few metres. The land is asked every fourth
## frame, another quarter of them in each (it costs more than all the rest).
func _step(r: Dictionary, by: Vector2, dt: float, n: int) -> void:
	var v := PoiBody.turn(by, yaw) * dt
	var q: Vector3 = r["pos"] + Vector3(v.x, 0.0, v.y)
	if (n + _tick) % 4 == 0 or not r.has("land"):
		r["land"] = PlaceMoments.ground(lv, q)
	q.y = move_toward(q.y, float(r["land"]), dt * 0.5)
	r["pos"] = q
	r["yaw"] = lerp_angle(float(r["yaw"]), atan2(v.x, v.y), minf(dt * 5.0, 1.0))


## Both turn about and go; three of each side go over to the others, and walk with them.
func _homewards(dt: float, since: float) -> void:
	_beat -= dt
	if _beat <= 0.0:
		_beat = 1.6
		sound("pe_march", stone(), -10.0, 0.9, 70.0)
	for side in 2:
		var rows := host_rows("host%d" % side)
		for n in rows.size():
			var over_to := n % 33 == 7
			var z := (-1.0 if side == 0 else 1.0) * (-1.0 if over_to else 1.0)
			var from := 1.0 + float(n / FILES) * -0.2 + VoxelVolume.hash3(n, side, 3) * 0.8
			if since > from:
				_step(rows[n], Vector2(0.0, z * 1.5), dt, n)
			if since > rule("away_s") * (0.55 + 0.45 * VoxelVolume.hash3(n, side, 5)):
				rows[n]["shown"] = false
	if since > rule("away_s"):
		_done("home")


## They go into one another, and there is no sound to it but the drum.
func _finish(dt: float, since: float) -> void:
	_beat -= dt
	if _beat <= 0.0:
		_beat = maxf(1.2 - since * 0.06, 0.45)
		sound("pe_drum_war_3", stone(), 0.0, 0.8, 90.0)
	var fallen := 0
	for side in 2:
		var rows := host_rows("host%d" % side)
		for n in rows.size():
			var r: Dictionary = rows[n]
			var falls := side != _winner or VoxelVolume.hash3(n, 1, 9) < 0.45
			var when := 5.0 + float(n / FILES) * 1.1 + VoxelVolume.hash3(n, side, 5) * 4.0
			if since < 4.6 + float(n / FILES) * 0.3:
				_step(r, Vector2(0.0, (1.0 if side == 0 else -1.0) * 1.9), dt, n)
			elif falls and since > when:
				r["clip"] = "dead"
				fallen += 1
				if since > when + 3.0:
					r["shown"] = false
			else:
				r["clip"] = "strike" if since < 11.0 else "stand"
	if fallen > _fell + 24:
		_fell = fallen
		sound("pl_bone_fall_1", stone(), -4.0, 0.7, 60.0)
	if since > rule("finish_s"):
		_done("finish")


## Four abreast, both hosts in one column, down the way he came.
func _fall_in() -> void:
	for side in 2:
		var rows := host_rows("host%d" % side)
		for n in rows.size():
			rows[n]["goes"] = 1.0 + float(n / 2) * 0.22 + float(side) * 0.11


func _march(dt: float, since: float) -> void:
	_beat -= dt
	if _beat <= 0.0:
		_beat = 2.0
		sound("pe_march", stone(), 0.0, 1.0, 90.0)
		sound("pe_drum_war_1", stone(), -4.0, 0.9, 90.0)
	for side in 2:
		var rows := host_rows("host%d" % side)
		for n in rows.size():
			var r: Dictionary = rows[n]
			if since < float(r["goes"]):
				continue
			var l := local(r["pos"])
			var lane := (float(n % 2) + 2.0 * float(side) - 1.5) * 0.9 - _stone.x * 1.4      # past him, not through him
			var on := Vector2(clampf((lane - l.x) * 1.2, -2.2, 2.2), 1.1 if absf(lane - l.x) > 1.5 else 2.3)
			_step(r, on, dt, n)
			if l.y > rule("road_m"):
				r["shown"] = false
	if since > rule("march_s"):
		_done("march")


func _done(how: String) -> void:
	_lie_down()
	end(how)


# ------------------------------------------------------------------ what is different for good

func _leave_behind(how: String) -> void:
	match how:
		"home":                           # somebody mows between the lines, and there are flowers on both sides
			_poppies(0, 26)
			_poppies(1, 26)
		"finish":                         # on one side only; and the pole stands with a black rag to it
			_poppies(int(draw01("who stands", false) * 2.0), 40)
		"march":                          # a beaten track, a hundred and one pairs of feet wide
			var xs: Array[Transform3D] = []
			for i in 64:
				var p := at((float(i % 4) - 1.5) * 0.9 - _stone.x * 1.4 + (VoxelVolume.hash3(i, 2, 2) - 0.5) * 0.3, _stone.y + 1.5 + float(i / 4) * 1.15)
				xs.append(Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0.0, 0.02, 0.0)))
			many("track", xs, Vector2(0.3, 0.4), 0.3, func(c: PoiCanvas) -> void:
				box(c, "soil", Vector3(-0.12, 0.0, -0.2), Vector3(0.0, 0.05, 0.1))
				box(c, "soil", Vector3(0.05, 0.0, 0.0), Vector3(0.16, 0.05, 0.28)))


func _poppies(side: int, n: int) -> void:
	var xs: Array[Transform3D] = []
	for i in n:
		var p := at(lerpf(-13.0, 13.0, VoxelVolume.hash3(i, side, 21)), _stone.y + (-1.0 if side == 0 else 1.0) * lerpf(4.6, 8.5, VoxelVolume.hash3(i, side, 23)))
		xs.append(Transform3D(Basis(Vector3.UP, float(i)), p))
	many("poppies%d" % side, xs, Vector2(0.4, 0.4), 0.7, func(c: PoiCanvas) -> void:
		for q: Vector2 in [Vector2(0.0, 0.0), Vector2(0.18, -0.14), Vector2(-0.2, 0.1)]:
			bar(c, "leaf", Vector3(q.x, 0.0, q.y), Vector3(q.x, 0.3, q.y))
			box(c, "rust", Vector3(q.x, 0.36, q.y), Vector3(q.x + 0.1, 0.46, q.y + 0.1)))
