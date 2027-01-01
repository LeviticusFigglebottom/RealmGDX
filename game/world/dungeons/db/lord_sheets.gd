extends LordEvent
## The one who waits in the long gallery: a house shut up for years has sheets over everything, and she is under one of them.
##   she sinks into herself until a cloth lies there, and others fall beside it; they slide over the floor, close about the man, and lie still
##   then hers stands up and she strikes all round her, low: no guard holds it, two steps back or a roll do
##   on hers lies her wreath. Whoever strikes that one while it lies tears her out of it, and she reels; the others are empty, and go flat underfoot
##   in her last part there are more of them, and if she was not found she goes down a second time at once
##   hall {needs "any", play "sheets", from, sheet {every_s, sinks_s, slides_s, mps, near_m, lies_s, reach_m, lord, reels_s}}; a phase's `sheets`: so many empty ones, `again`: a second time
## Everything goes by the fight's clock; the clips sinks, rises are only shown (data/creatures/boss_grey_lady.json).

const STROKE := "from_the_sheet"
const LINEN := Color("aeb4c0")
const UP_AT := 0.78                       # of rises: the hand is out

var doing := ""                          # "" | "sinks" | "slides" | "lies" | "rises"
var sheets: Array = []                   # {at, to (cells), node}: the empty ones
var found_n := 0                         # how often she was torn out, and how often she rose unfound (a test asks)
var rose_n := 0
var _to := Vector3.INF
var _next := 0.0
var _again := false
static var planted_never_found := false  # (test: a blow on her cloth is a blow like any)


var times_n := 0


func tally() -> Dictionary:
	return {times = times_n, torn_out = found_n, rose = rose_n}


func _sheet() -> Dictionary:
	return H.get("sheet", {})


func _waits(_saved: Dictionary) -> void:
	pass


func begin(_who: Dictionary) -> void:
	pass


## Is she a cloth on the floor now?
func hidden() -> bool:
	return doing in ["slides", "lies"]


func struck() -> void:
	if not hidden() or planted_never_found:
		return
	var rec := live.boss_rec()
	var ai := rec.ai as MonsterAI
	found_n += 1
	_saw(STROKE)
	_again = true                            # (found, she does not go down again at once)
	_lets_be(rec, live.best.sim_time)
	live.best._damage_occupant(rec, minf(ai.max_hp * float(_sheet().get("lord", 0.06)), maxf(0.0, ai.hp - 1.0)), "crush", maxi(0, int(rec.get("hurt_by_slot", 0))), Vector3.DOWN, 90, "room")
	rec.hold_t = 0.0
	rec.reel_t = float(_sheet().get("reels_s", 2.6))
	rec.reel_kind = "staggered"
	_held_until = live.best.sim_time + float(rec.reel_t)
	_say_hall("found")
	live._cue(live.fight.phase, "sheet_torn")


func tick(rec: Dictionary, who: Dictionary, now: float) -> void:
	var dt := clampf(now - _was, 0.0, 0.2) if _was > 0.0 else 0.0
	_was = now
	if live.finished:
		_clear()
		return
	_keeps_on(rec)
	_lets_go(rec, who, doing != "")
	if doing != "":
		_goes_under(rec, who, now, dt)
		return
	if who.is_empty() or not _between(rec):
		return
	if _next <= 0.0:
		_next = now + 4.0
	if (now >= _next or _comes_to_it(rec, who, now)) and doing == "" and not _forced:
		_sinks(rec, who, now)


func _own_now(rec: Dictionary, who: Dictionary, now: float) -> bool:
	if String(live.fight.phase_row().get("own", "")) != STROKE:
		return super._own_now(rec, who, now)
	_sinks(rec, who, now)
	return false


func _sinks(rec: Dictionary, who: Dictionary, now: float) -> void:
	_back = {}
	_leaves_it(rec)
	rec["db_seated"] = true
	doing = "sinks"
	times_n += 1
	var s := float(_sheet().get("sinks_s", 1.6))
	_until = now + s
	_show(rec, "sinks", s)
	_say_hall("sinks")
	live._cue(live.fight.phase, "sinks")
	var hero := live.best.world_to_cell((who.actor as Node3D).global_position)
	var n := int(live.fight.phase_row().get("sheets", 2))
	var turn := live.best.sim_time * 1.7                    # (another side each time)
	var near := float(_sheet().get("near_m", 2.2)) / S
	var off := ((rec.cell as Vector3) - hero) * Vector3(1, 0, 1)
	var far := maxf(off.length(), 3.0 / S)
	off = off.normalized() if off.length() > 1.0 else Vector3(0, 0, 1)
	_to = _on_floor(hero + off.rotated(Vector3.UP, sin(turn) * 1.2) * near, rec)
	for i in n:
		var a := TAU * float(i + 1) / float(n + 1)
		var from := _on_floor(hero + off.rotated(Vector3.UP, a) * far, rec)
		var to := _on_floor(hero + off.rotated(Vector3.UP, a + sin(turn) * 1.2) * near, rec)
		if not from.is_finite() or not to.is_finite():
			continue
		sheets.append({at = from, to = to, node = _draws(from, turn + i)})


func _on_floor(c: Vector3, rec: Dictionary) -> Vector3:
	c.y = (rec.cell as Vector3).y
	var at := live.best.paths.roomy(c, live.best._wide(rec)) if live.best.paths != null else c
	return at if at.is_finite() and in_hall(at) and at.distance_to(c) * S < 2.5 else Vector3.INF


func _goes_under(rec: Dictionary, who: Dictionary, now: float, dt: float) -> void:
	if String(rec.reel_kind) == "staggered" and float(rec.reel_t) > 0.0:
		_lets_be(rec, now)
		return
	var step := float(_sheet().get("mps", 3.0)) * dt / S
	match doing:
		"sinks":
			if now >= _until:
				doing = "slides"
				_until = now + float(_sheet().get("slides_s", 2.2))
				live._tell_stroke(STROKE, "dodge")
		"slides":
			if _to.is_finite():
				var left := (_to - (rec.cell as Vector3)) * Vector3(1, 0, 1)
				if left.length() > 1.0:
					rec.cell = live.best._move_clamped(rec, rec.cell, (rec.cell as Vector3) + left.limit_length(step))
			for s: Dictionary in sheets:
				s.at = (s.at as Vector3) + (((s.to as Vector3) - (s.at as Vector3)) * Vector3(1, 0, 1)).limit_length(step)
				if s.node is Node3D and is_instance_valid(s.node):
					(s.node as Node3D).global_position = live.best.cell_to_world(s.at as Vector3)
			_underfoot()
			if now >= _until:
				doing = "lies"
				_until = now + float(_sheet().get("lies_s", 1.5))
		"lies":
			_underfoot()
			if now >= _until:
				doing = "rises"
				_wind_up(rec, STROKE, now, float(_sheet().get("reach_m", 2.3)) + float(rec.radius))
				_until = now + float(rec.hold_t)
				_show(rec, "rises", float(rec.hold_t) / UP_AT)
				live._cue(live.fight.phase, "rises")
		"rises":
			if now < _until:
				return
			rose_n += 1
			rec.hold_t = 0.0
			var reach := float(_sheet().get("reach_m", 2.3))
			rec["blow_reach_add_m"] = reach        # (whom it finds is said here, and by the grit: not by the arm of the body she took)
			for row: Dictionary in live.best._rows:
				var a := row.get("actor") as RigActor
				if a != null and is_instance_valid(a) and not a.is_down() and not bool(row.get("untouchable", false)) \
						and DbBossLive._flat(a.global_position, live.best.cell_to_world(rec.cell as Vector3)) <= reach + float(rec.radius):
					live.best._face(rec, a.global_position)
					rec["blow_yaw"] = float(rec.yaw)
					_strikes_himself(rec, row, STROKE)
			_saw(STROKE)
			_lets_be(rec, now)
			rec.reel_t = 0.9
			rec.reel_kind = "recover"
			if bool(live.fight.phase_row().get("again", false)) and not _again:
				_again = true
				_next = now + 1.0
			else:
				_again = false


func _lets_be(rec: Dictionary, now: float) -> void:
	doing = ""
	_clear()
	_to = Vector3.INF
	_next = now + float(_sheet().get("every_s", 9.0))
	rec["db_seated"] = false
	rec.hold_t = 0.0
	_show(rec, "")


## An empty one somebody walks over goes flat.
func _underfoot() -> void:
	for s: Dictionary in sheets.duplicate():
		for row: Dictionary in live.best._rows:
			var a := row.get("actor") as RigActor
			if a != null and is_instance_valid(a) and DbBossLive._flat(a.global_position, live.best.cell_to_world(s.at as Vector3)) < 0.7:
				_drop(s)
				break


func _clear() -> void:
	for s: Dictionary in sheets.duplicate():
		_drop(s)


func _drop(s: Dictionary) -> void:
	sheets.erase(s)
	if s.node is Node3D and is_instance_valid(s.node):
		(s.node as Node3D).queue_free()


func phase_began(rec: Dictionary) -> void:
	_landing = ""
	_forced = false
	_again = false
	_lets_be(rec, live.best.sim_time)
	_next = live.best.sim_time + 3.0
	_new_part(rec)


func starts_at_once() -> bool:
	return false


func guard_k() -> float:
	return 1.0


func ended(rec: Dictionary) -> void:
	doing = ""
	_clear()
	rec["db_seated"] = false
	_show(rec, "")


# ------------------------------------------------------------------ what is seen

## An empty cloth as it lies: the same linen as hers, in folds, without the wreath.
func _draws(at: Vector3, turn: float) -> Node3D:
	if DisplayServer.get_name() == "headless":
		return null
	var n := sheet(turn)
	n.top_level = true
	live.add_child(n)
	n.global_position = live.best.cell_to_world(at)
	n.rotation.y = turn
	return n


static func sheet(turn: float) -> Node3D:
	var n := Node3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := BoxMesh.new()
	for x in range(-16, 17):
		for z in range(-16, 17):
			var r := Vector2(x, z).length() / (14.5 + 2.0 * sin(atan2(z, x) * 5.0 + turn))
			if r > 1.0:
				continue
			var folds := 0.5 + 0.5 * sin(atan2(z, x) * 9.0 + r * 3.0)
			var h := maxf(1.0, round(7.0 * (1.0 - r) * (1.0 - r) + 2.2 * folds * r + 0.6))
			box.size = Vector3(1, h, 1) * S
			var shade := 0.72 + 0.28 * folds
			st.set_color(Color(LINEN.r * shade, LINEN.g * shade, LINEN.b * shade))
			st.append_from(box, 0, Transform3D(Basis(), Vector3(x, h * 0.5, z) * S))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mi.material_override = mat
	n.add_child(mi)
	return n
