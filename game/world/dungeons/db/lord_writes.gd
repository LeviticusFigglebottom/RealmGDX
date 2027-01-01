extends LordEvent
## The one who reads in the dark: what he writes on the air happens.
##   he goes off some paces and writes, a light at his finger; the line stands before him for a moment, then he puts his hand through it
##   and it runs out over the floor, low and wide, to where the man stood: no guard holds it, two steps aside or a roll do
##   a line that is blotted before it is closed is read out on him who wrote it: a blow while he writes, or walking through the line. He reels
##   in his last part he writes a page, three lines one beside the other, which run one after the other; one blot spoils the page
##   hall {needs "any", play "writes", from, line {every_s, off_m, mps, off_s, write_s, stands_s, closes_s, runs_mps, runs_m, half_m, hurt, lord, reels_s, page_reels_s}}; a phase's `lines`
## Everything goes by the fight's clock; the clips write, write_end are only shown (data/creatures/boss_bone_lich.json).

const STROKE := "writes"
const INK := Color("9ff0d4")
const AHEAD_M := 1.0                      # so far before him the line stands
const HIGH_M := 1.35
const APART_M := 1.5                      # the lines of a page
## The way his finger goes (share of the line's width and height), as the clip goes it.
const SCRIPT: Array = [Vector2(0.0, 0.9), Vector2(0.05, 0.5), Vector2(0.12, 0.1), Vector2(0.24, 0.35), Vector2(0.36, 0.65), Vector2(0.48, 0.95), Vector2(0.44, 0.55), Vector2(0.56, 0.3),
	Vector2(0.64, 0.75), Vector2(0.72, 0.35), Vector2(0.8, 0.05), Vector2(0.9, 0.5), Vector2(1.0, 0.95)]

var doing := ""                          # "" | "off" | "write" | "stands" | "close"
var lines: Array = []                    # {at, side (world), state: "written" | "runs", dir, gone, hit, node}
var hurt_n := 0                          # how often a line has met a hero, and how often one was blotted (a test asks)
var blotted_n := 0
var _next := 0.0
var _wrote := 0
static var all_fights := [0, 0]           # (the same over all fights of a test)
static var planted_no_blot := false      # (test: nothing spoils a line)


func _line() -> Dictionary:
	return H.get("line", {})


func _waits(_saved: Dictionary) -> void:
	pass


func begin(_who: Dictionary) -> void:
	pass


func struck() -> void:
	if doing in ["write", "stands"]:
		_blots(live.boss_rec())


func tick(rec: Dictionary, who: Dictionary, now: float) -> void:
	var dt := clampf(now - _was, 0.0, 0.2) if _was > 0.0 else 0.0
	_was = now
	_runs(dt)
	if live.finished:
		_clear(true)
		return
	_keeps_on(rec)
	_lets_go(rec, who, doing != "")
	if doing != "":
		_writes(rec, who, now, dt)
		return
	if who.is_empty() or not _between(rec):
		return
	if _next <= 0.0:
		_next = now + 4.0
	if (now >= _next or _comes_to_it(rec, who, now)) and doing == "" and not _forced:
		_goes_off(rec, who, now)


func _own_now(rec: Dictionary, who: Dictionary, now: float) -> bool:
	if String(live.fight.phase_row().get("own", "")) != STROKE:
		return super._own_now(rec, who, now)
	_goes_off(rec, who, now)
	return false


## He makes himself room first: nobody writes with a man at his elbow. Where there is none he writes where he stands.
func _goes_off(rec: Dictionary, who: Dictionary, now: float) -> void:
	_back = {}
	_leaves_it(rec)
	var hero := live.best.world_to_cell((who.actor as Node3D).global_position)
	var off := ((rec.cell as Vector3) - hero) * Vector3(1, 0, 1)
	var far := float(_line().get("off_m", 7.0)) / S
	rec["db_seated"] = true
	_way = {}
	if off.length() < far * 0.8 and live.best.paths != null:
		off = off.normalized() if off.length() > 1.0 else Vector3(0, 0, 1)
		for less: float in [1.0, 0.75]:
			for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3, PI]:
				var to := hero + off.rotated(Vector3.UP, turn) * far * less
				to.y = (rec.cell as Vector3).y
				var at := live.best.paths.roomy(to, live.best._wide(rec))
				if not at.is_finite() or at.distance_to(hero) < far * less * 0.75 or not in_hall(at) or live.best.wall_between(at, hero):
					continue
				_way = {to = at, way = live.best.paths.way(rec.cell, at, live.best._wide(rec)), i = 0}
				break
			if not _way.is_empty():
				break
	doing = "off"
	_until = now + (float(_line().get("off_s", 2.6)) if not _way.is_empty() else 0.0)


func _writes(rec: Dictionary, who: Dictionary, now: float, dt: float) -> void:
	if String(rec.reel_kind) == "staggered" and float(rec.reel_t) > 0.0:      # struck off his feet: the line is not closed
		_clear(false)
		_lets_be(rec, now)
		return
	var hero: Node3D = who.get("actor") as Node3D
	match doing:
		"off":
			if now < _until and (_way.to as Vector3).distance_to(rec.cell as Vector3) > 6.0:
				_goes(rec, _way, float(_line().get("mps", 4.2)), dt)
				return
			if hero == null:
				_lets_be(rec, now)
				return
			_wrote = 0
			live.best._face(rec, hero.global_position)
			_tells()
			_begins_line(rec, now)
		"write":
			_grows(rec, 1.0 - (_until - now) / maxf(_write_s(), 0.01))
			if _walked_through():
				_blots(rec)
			elif now >= _until:
				_wrote += 1
				if _wrote < int(live.fight.phase_row().get("lines", 1)):
					_begins_line(rec, now)
				else:
					doing = "stands"
					_until = now + float(_line().get("stands_s", 1.0))
		"stands":
			if _walked_through():
				_blots(rec)
			elif now >= _until:
				doing = "close"
				_until = now + float(_line().get("closes_s", 0.24))
				_show(rec, "write_end", 0.6)
		"close":
			if now < _until:
				return
			var i := _written()
			if i < 0 or hero == null:
				_clear(false)
				_lets_be(rec, now)
				return
			_lets_run(rec, i, hero)
			if _written() >= 0:
				_until = now + 0.5
				_show(rec, "write_end", 0.5)
			else:
				_saw(STROKE)
				_lets_be(rec, now)


## The sign of it, as for every stroke: his own words, and the way out.
func _tells() -> void:
	live._tell_stroke(STROKE, "dodge")
	live._cue(live.fight.phase, "writes")


func _write_s() -> float:
	return float(_line().get("write_s", 1.2)) * (0.75 if int(live.fight.phase_row().get("lines", 1)) > 1 else 1.0)


func _begins_line(rec: Dictionary, now: float) -> void:
	doing = "write"
	_until = now + _write_s()
	_show(rec, "write", _write_s())
	var b := Basis(Vector3.UP, float(rec.yaw))
	var n := int(live.fight.phase_row().get("lines", 1))
	var side := b * Vector3.LEFT                # (his right to his left, as the man before him reads it)
	var at := live.best.cell_to_world(rec.cell as Vector3) + b * Vector3(0, 0, AHEAD_M + float(rec.radius)) + side * APART_M * (float(lines.size()) - (n - 1) * 0.5) * -1.0
	lines.append({at = at, side = side, state = "written", dir = Vector3.ZERO, gone = 0.0, hit = {}, node = _draws(at, side)})


func _written() -> int:
	for i in lines.size():
		if String(lines[i].state) == "written":
			return i
	return -1


## Has one of them walked through a line that stands?
func _walked_through() -> bool:
	if planted_no_blot:
		return false
	for row: Dictionary in live.best._rows:
		var a := row.get("actor") as RigActor
		if a == null or not is_instance_valid(a) or a.is_down() or bool(row.get("untouchable", false)):
			continue
		for l: Dictionary in lines:
			if String(l.state) == "written" and DbBossLive._flat(a.global_position, l.at as Vector3) < 0.75:
				return true
	return false


func _blots(rec: Dictionary) -> void:
	if planted_no_blot or lines.is_empty():
		return
	blotted_n += 1
	all_fights[1] += 1
	var page := int(live.fight.phase_row().get("lines", 1)) > 1
	var ai := rec.ai as MonsterAI
	_clear(false)
	_saw(STROKE)
	_lets_be(rec, live.best.sim_time)
	live.best._damage_occupant(rec, minf(ai.max_hp * float(_line().get("lord", 0.06)), maxf(0.0, ai.hp - 1.0)), "crush", maxi(0, int(rec.get("hurt_by_slot", 0))), Vector3.DOWN, 90, "room")
	rec.hold_t = 0.0
	rec.reel_t = float(_line().get("page_reels_s" if page else "reels_s", 2.4))
	rec.reel_kind = "staggered"
	_held_until = live.best.sim_time + float(rec.reel_t)
	_say_hall("blotted")
	live._cue(live.fight.phase, "line_blotted")


func _lets_run(rec: Dictionary, i: int, hero: Node3D) -> void:
	var l: Dictionary = lines[i]
	var to := (hero.global_position - (l.at as Vector3)) * Vector3(1, 0, 1)
	l.state = "runs"
	l.dir = to.normalized() if to.length() > 0.3 else Basis(Vector3.UP, float(rec.yaw)) * Vector3(0, 0, 1)
	live._cue(live.fight.phase, "line_runs")


func _runs(dt: float) -> void:
	var L := _line()
	for l: Dictionary in lines.duplicate():
		if String(l.state) != "runs":
			continue
		var was := float(l.gone)
		l.gone = was + float(L.get("runs_mps", 9.0)) * dt
		var front := (l.at as Vector3) + (l.dir as Vector3) * float(l.gone)
		for row: Dictionary in live.best._rows:
			var a := row.get("actor") as RigActor
			if a == null or not is_instance_valid(a) or a.is_down() or bool(row.get("untouchable", false)) or (l.hit as Dictionary).has(row.get("slot", 0)):
				continue
			var d := (a.global_position - (l.at as Vector3)) * Vector3(1, 0, 1)
			var along := d.dot(l.dir)
			if along < was - 0.35 or along > float(l.gone) + 0.35 or absf(d.dot((l.dir as Vector3).cross(Vector3.UP))) > float(L.get("half_m", 0.9)) + 0.25:
				continue
			if a.fsm != null and a.fsm.invulnerable():
				continue
			l.hit[row.get("slot", 0)] = true
			live._hurt(a, float(L.get("hurt", 20.0)), "hall/line")
			hurt_n += 1
			all_fights[0] += 1
		var n := l.node as Node3D
		if n != null and is_instance_valid(n):
			n.global_position = Vector3(front.x, (l.at as Vector3).y + 0.35, front.z)
			n.rotation.y = atan2((l.dir as Vector3).x, (l.dir as Vector3).z)
			n.scale = Vector3(1.8, 0.7, 1.8)
		if float(l.gone) > float(L.get("runs_m", 15.0)) or live.best.wall_between(live.best.world_to_cell(l.at), live.best.world_to_cell(front)):
			_drop(l)


## The lines that stand go out; with `all` the running ones as well.
func _clear(all: bool) -> void:
	for l: Dictionary in lines.duplicate():
		if all or String(l.state) == "written":
			_drop(l)


func _drop(l: Dictionary) -> void:
	lines.erase(l)
	var n := l.node as Node3D
	if n != null and is_instance_valid(n):
		n.queue_free()


func _lets_be(rec: Dictionary, now: float) -> void:
	doing = ""
	_next = now + float(_line().get("every_s", 9.0))
	rec["db_seated"] = false
	_show(rec, "")


## Is somebody at `me` (world) in the way of a line that runs, or is about to?
func in_its_way(me: Vector3) -> bool:
	for l: Dictionary in lines:
		if String(l.state) == "runs":
			var d := (me - (l.at as Vector3)) * Vector3(1, 0, 1)
			if d.dot(l.dir) > float(l.gone) - 0.3 and absf(d.dot((l.dir as Vector3).cross(Vector3.UP))) < float(_line().get("half_m", 0.9)) + 0.5:
				return true
	return false


## The line that can still be blotted, nearest to `me` (world); INF: none.
func to_blot(me: Vector3) -> Vector3:
	var got := Vector3.INF
	if doing in ["off", "write", "stands"]:
		got = live.best.cell_to_world(live.boss_rec().cell as Vector3)
		for l: Dictionary in lines:
			if String(l.state) == "written" and (l.at as Vector3).distance_to(me) < got.distance_to(me):
				got = l.at
	return got


func phase_began(rec: Dictionary) -> void:
	_landing = ""
	_forced = false
	_clear(false)
	_lets_be(rec, live.best.sim_time)
	_next = live.best.sim_time + 3.0
	_new_part(rec)


func starts_at_once() -> bool:
	return false


func guard_k() -> float:
	return 1.0


func ended(rec: Dictionary) -> void:
	_clear(true)
	doing = ""
	rec["db_seated"] = false
	_show(rec, "")


# ------------------------------------------------------------------ what is seen

func _draws(at: Vector3, side: Vector3) -> Node3D:
	if DisplayServer.get_name() == "headless":
		return null
	var n := line()
	n.top_level = true
	live.add_child(n)
	n.global_transform = Transform3D(Basis(side, Vector3.UP, side.cross(Vector3.UP)).orthonormalized(), at + Vector3.UP * (HIGH_M - 0.3))
	return n


static func line() -> Node3D:
	var n := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = INK
	mat.emission_enabled = true
	mat.emission = INK
	mat.emission_energy_multiplier = 2.6
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var box := BoxMesh.new()
	box.size = Vector3.ONE * S * 1.1
	box.material = mat
	for k in SCRIPT.size() - 1:
		for h in 4:
			var q: Vector2 = (SCRIPT[k] as Vector2).lerp(SCRIPT[k + 1], h / 4.0)
			var m := MeshInstance3D.new()
			m.mesh = box
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.position = Vector3(q.x - 0.5, q.y * 0.55, 0.0).snapped(Vector3.ONE * S)
			m.visible = false
			n.add_child(m)
	var l := OmniLight3D.new()                  # the light at his finger: one sees from across the hall that he writes
	l.light_color = INK
	l.light_energy = 1.6
	l.omni_range = 4.0
	l.shadow_enabled = false
	n.add_child(l)
	return n


## As much of the line as his finger has gone, the light at its end.
func _grows(_rec: Dictionary, k: float) -> void:
	var i := lines.size() - 1
	if i < 0 or not lines[i].node is Node3D or not is_instance_valid(lines[i].node):
		return
	var all := (lines[i].node as Node3D).get_children()
	var n := all.size() - 1
	var upto := clampi(int(ceil(clampf((k - 0.2) / 0.6, 0.0, 1.0) * n)), 0, n)
	for j in n:
		(all[j] as Node3D).visible = j < upto
	if upto > 0:
		(all[n] as Node3D).position = (all[upto - 1] as Node3D).position + Vector3(0, 0, 0.15)
