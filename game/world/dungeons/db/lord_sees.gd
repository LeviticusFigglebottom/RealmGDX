extends LordEvent
## The one who sees what is about to happen: she bends over the water, and the water shows her where a man will stand.
##   she bends down with her coils about her, and a blow that finds her then finds scales; she rises and the eyes of her hood open
##   where he would be in a moment, as he goes now, an eye opens in the floor; then the water under it leaps up. No guard holds it
##   it is laid by the way he goes, so whoever goes on meets it: he turns, or stops short of it. Who stands still has it under his feet
##   seen wrongly every time she looked, she does not know what she is without it, and sways: now she is open
##   in her later parts she looks twice and three times, each time by the way he goes then
##   hall {needs "any", play "sees", from, look {every_s, bends_s, opens_s, falls_s, apart_s, radius_m, hurt, lord, reels_s}}; a phase's `looks`
## Everything goes by the fight's clock; the clips bends, rises are only shown (data/creatures/boss_naga_oracle.json).

const STROKE := "foreseen"
const WATER := Color("7fd8b4")
const GOES_S := 0.35                      # so long a stretch of his way she reads it by
const RISE_S := 1.9                       # rises, whole

var doing := ""                          # "" | "bends" | "rises" | "looks"
var spots: Array = []                    # {at (world), lands, node, hit}
var met_n := 0                           # how often a man stood where she had seen him, and how often she saw wrongly every time (a test asks)
var wrong_n := 0
var _next := 0.0
var _looked := 0
var _met := false
var looks_n := 0
var times_n := 0


func tally() -> Dictionary:
	return {times = times_n, eyes = looks_n, hit = met_n, sways = wrong_n}


var _steps := {}                         # slot -> [[t, world], ...]
static var planted_here := false         # (test: the eye opens where he is, not where he goes)


func _look() -> Dictionary:
	return H.get("look", {})


func _waits(_saved: Dictionary) -> void:
	pass


func begin(_who: Dictionary) -> void:
	pass


func struck() -> void:
	pass


func tick(rec: Dictionary, who: Dictionary, now: float) -> void:
	_was = now
	_follows(now)
	_falls(now)
	if live.finished:
		_clear()
		return
	_keeps_on(rec)
	_lets_go(rec, who, doing != "")
	if doing != "":
		_sees(rec, who, now)
		return
	if who.is_empty() or not _between(rec):
		return
	if _next <= 0.0:
		_next = now + 4.0
	if (now >= _next or _comes_to_it(rec, who, now)) and doing == "" and not _forced:
		_bends(rec, now)


func _own_now(rec: Dictionary, who: Dictionary, now: float) -> bool:
	if String(live.fight.phase_row().get("own", "")) != STROKE:
		return super._own_now(rec, who, now)
	_bends(rec, now)
	return false


func _bends(rec: Dictionary, now: float) -> void:
	_back = {}
	_leaves_it(rec)
	rec["db_seated"] = true
	doing = "bends"
	times_n += 1
	_until = now + float(_look().get("bends_s", 2.4))
	_looked = 0
	_met = false
	_show(rec, "bends")
	live._tell_stroke(STROKE, "dodge")
	live._cue(live.fight.phase, "bends")


func _sees(rec: Dictionary, who: Dictionary, now: float) -> void:
	if String(rec.reel_kind) == "staggered" and float(rec.reel_t) > 0.0:
		if _at_floor >= 0.0 and (doing != "bends" or _until - now < 1.2):      # (struck out of what she owed: that is an answer to it, and she is not kept whole for another)
			_saw(STROKE)
		_lets_be(rec, now)
		return
	match doing:
		"bends":
			if now >= _until:
				doing = "rises"
				_until = now + float(_look().get("opens_s", 1.1))
				if not who.is_empty():
					live.best._face(rec, (who.actor as Node3D).global_position)
				_show(rec, "rises", RISE_S)
				live._cue(live.fight.phase, "rises_to_see")
		"rises":
			if now >= _until:
				doing = "looks"
				_until = now
		"looks":
			if _looked < int(live.fight.phase_row().get("looks", 1)):
				if now >= _until:
					_looks(now)
					_looked += 1
					_until = now + float(_look().get("apart_s", 0.75))
			elif spots.is_empty():
				_saw(STROKE)
				_lets_be(rec, now)
				if not _met:
					_wrong(rec, now)


## Nothing she saw has come to pass.
func _wrong(rec: Dictionary, now: float) -> void:
	wrong_n += 1
	var ai := rec.ai as MonsterAI
	live.best._damage_occupant(rec, minf(ai.max_hp * float(_look().get("lord", 0.05)), maxf(0.0, ai.hp - 1.0)), "crush", maxi(0, int(rec.get("hurt_by_slot", 0))), Vector3.DOWN, 90, "room")
	rec.hold_t = 0.0
	rec.reel_t = float(_look().get("reels_s", 2.4))
	rec.reel_kind = "staggered"
	_held_until = now + float(rec.reel_t)
	_say_hall("wrong")


# ------------------------------------------------------------------ where he will be

func _heroes() -> Array:
	return live.best._rows.filter(func(row: Dictionary) -> bool:
		var a := row.get("actor") as RigActor
		return a != null and is_instance_valid(a) and not a.is_down() and not bool(row.get("untouchable", false)))


func _follows(now: float) -> void:
	for row: Dictionary in _heroes():
		var w: Array = _steps.get_or_add(int(row.get("slot", 0)), [])
		w.append([now, (row.actor as Node3D).global_position])
		while w.size() > 2 and now - float(w[0][0]) > GOES_S:
			w.pop_front()


## Where the man of `slot` stands in `s` seconds if he goes on as he goes.
func will_be(slot: int, s: float) -> Vector3:
	var w: Array = _steps.get(slot, [])
	if w.is_empty():
		return Vector3.INF
	var here: Vector3 = w[-1][1]
	var dt := float(w[-1][0]) - float(w[0][0])
	if planted_here or dt < 0.05:
		return here
	var v := ((here - (w[0][1] as Vector3)) / dt * Vector3(1, 0, 1)).limit_length(5.5)
	var at := here + v * s
	for k: float in [1.0, 0.7, 0.4]:
		at = here + v * s * k
		var c := live.best.world_to_cell(at)
		if in_hall(c) and not live.best.wall_between(live.best.world_to_cell(here), c):
			return at
	return here


func _looks(now: float) -> void:
	var falls := float(_look().get("falls_s", 1.0))
	for row: Dictionary in _heroes():
		var at := will_be(int(row.get("slot", 0)), falls)
		if at.is_finite():
			looks_n += 1
			spots.append({at = at, lands = now + falls, hit = {}, node = _draws(at, falls)})
	live._cue(live.fight.phase, "eye_opens")


func _falls(now: float) -> void:
	for sp: Dictionary in spots.duplicate():
		if now < float(sp.lands):
			_opens(sp, 1.0 - (float(sp.lands) - now) / maxf(float(_look().get("falls_s", 1.0)), 0.01))
			continue
		for row: Dictionary in _heroes():
			var a := row.actor as RigActor
			if DbBossLive._flat(a.global_position, sp.at as Vector3) > float(_look().get("radius_m", 1.25)) or a.fsm != null and a.fsm.invulnerable():
				continue
			_met = true
			met_n += 1
			live._hurt(a, float(_look().get("hurt", 20.0)), "hall/eye")
		live._cue(live.fight.phase, "water_leaps")
		_leaps(sp)
		spots.erase(sp)


## The eye somebody at `me` (world) stands in or is about to step in, the next to fall first; {} none.
func eye_near(me: Vector3, m := 0.0) -> Dictionary:
	for sp: Dictionary in spots:
		if DbBossLive._flat(me, sp.at as Vector3) <= float(_look().get("radius_m", 1.25)) + m:
			return sp
	return {}


func _lets_be(rec: Dictionary, now: float) -> void:
	doing = ""
	_next = now + float(_look().get("every_s", 9.0))
	rec["db_seated"] = false
	rec.hold_t = 0.0
	_show(rec, "")


func _clear() -> void:
	for sp: Dictionary in spots:
		if sp.node is Node3D and is_instance_valid(sp.node):
			(sp.node as Node3D).queue_free()
	spots.clear()


func phase_began(rec: Dictionary) -> void:
	_landing = ""
	_forced = false
	_clear()
	_lets_be(rec, live.best.sim_time)
	_next = live.best.sim_time + 3.0
	_new_part(rec)


func starts_at_once() -> bool:
	return false


## Bent down she lies under her own coils.
func guard_k() -> float:
	return float(_look().get("coils_k", 0.35)) if doing == "bends" else 1.0


func ended(rec: Dictionary) -> void:
	doing = ""
	_clear()
	rec["db_seated"] = false
	_show(rec, "")


# ------------------------------------------------------------------ what is seen

## An eye in the floor, drawn in water: a ring as wide as the blow, and a lid in it that opens until it falls.
func _draws(at: Vector3, _s: float) -> Node3D:
	if DisplayServer.get_name() == "headless":
		return null
	var n := eye(float(_look().get("radius_m", 1.25)))
	n.top_level = true
	live.add_child(n)
	n.global_position = at + Vector3.UP * 0.02
	n.rotation.y = float((live.boss_rec()).get("yaw", 0.0))
	return n


static func eye(wide_m: float) -> Node3D:
	var n := Node3D.new()
	var r := int(round(wide_m / S))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.emission_enabled = true
	mat.emission = WATER
	mat.emission_energy_multiplier = 0.7
	mat.roughness = 0.15
	var ring := SurfaceTool.new()
	var lens := SurfaceTool.new()
	ring.begin(Mesh.PRIMITIVE_TRIANGLES)
	lens.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := BoxMesh.new()
	box.size = Vector3(S, S * 0.6, S)
	for x in range(-r, r + 1):
		for z in range(-r, r + 1):
			var d := Vector2(x, z).length()
			var k := 0.75 + 0.25 * sin(d * 1.7 + float(x * 7 + z * 3) * 0.3)
			if d <= r and d > r - 1.8:
				ring.set_color(WATER * k)
				ring.append_from(box, 0, Transform3D(Basis(), Vector3(x, 0, z) * S))
			elif absf(z) < float(r) * 0.62 * (1.0 - pow(float(x) / float(r), 2.0)):      # an almond, its pupil dark
				lens.set_color(WATER * 0.1 if d < r * 0.24 else WATER * (k * 0.55))
				lens.append_from(box, 0, Transform3D(Basis(), Vector3(x, 0, z) * S))
	for st: SurfaceTool in [ring, lens]:
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
	(n.get_child(1) as Node3D).scale.z = 0.06
	return n


func _opens(sp: Dictionary, k: float) -> void:
	if sp.node is Node3D and is_instance_valid(sp.node):
		((sp.node as Node3D).get_child(1) as Node3D).scale.z = clampf(k * 1.15, 0.06, 1.0)


## The water under it stands up as high as a man, and falls back.
func _leaps(sp: Dictionary) -> void:
	var n := sp.node as Node3D
	if n == null or not is_instance_valid(n):
		return
	n.get_child(1).queue_free()
	var mi := leap(float(_look().get("radius_m", 1.25)), (n.get_child(0) as MeshInstance3D).material_override)
	mi.scale.y = 0.1
	n.add_child(mi)
	var tw := n.create_tween()
	tw.tween_property(mi, ^"scale:y", 1.0, 0.12).set_ease(Tween.EASE_OUT)
	tw.tween_property(mi, ^"scale:y", 0.03, 0.4).set_ease(Tween.EASE_IN)
	tw.tween_callback(n.queue_free)


static func leap(wide_m: float, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := BoxMesh.new()
	var r := wide_m / S
	for i in 130:
		var a := float(i) * 2.399963
		var d := r * sqrt(float(i) / 130.0)
		var high := (1.0 - d / r * 0.75) * 30.0 * (0.7 + 0.3 * sin(float(i) * 5.1))
		box.size = Vector3(2.2, maxf(high, 2.0), 2.2) * S
		st.set_color(WATER.lerp(Color.WHITE, 0.35 + 0.3 * sin(float(i) * 3.3)))
		st.append_from(box, 0, Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * d, maxf(high, 2.0) * 0.5, sin(a) * d) * S))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi
