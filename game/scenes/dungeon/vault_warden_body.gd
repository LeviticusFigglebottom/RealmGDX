class_name VaultWardenBody
extends Node3D
## The Vault Warden as he is seen: a man who stood so long that he became his own statue (tools/creatures/monsters_boss.py).
## Whoever runs his fight says which moment he is in; this shows it, and lets the hall feel it: grit falls from his joints,
## dust jumps from the flagstones under each step, the light behind his visor gathers before a blow (the shader's), and when
## he has knelt it turns green, for he yields. Feet at this node's origin, facing +z, 2.6 m. Two draw calls for him and his dust, one for the
## shield where it lies.
##
##   show_moment(state, t, dt)   state: plinth step_down stand walk reel shield_falls kneel, or a stroke (STROKES); t 0..1.
##                               In a stroke the wind-up is 0 .. LANDS, the blow lands at LANDS, the rest is follow-through.
##   stroke_t(gone, total)       a wind-up's own time turned into t: up in RAISE_S, held, down in SWING_S.
##   show_false(gone, total, turns_s, dt)   the false overhead: raised like the true one until `turns_s` before it lands, then
##                               he drops behind it and it is the great sweep. After `total` go on with "great_sweep" from LANDS.
##   visor(light)                cold | amber | green | out; "" (the start) leaves it to the moment: amber in a great sweep and
##                               from the turn of a false overhead, green once he has knelt, cold in all others. Out: the seal
##                               he held out is taken as well.

signal step(foot: int, at: Vector3)            # 0 left, 1 right: it has just come down
signal dust(at: Vector3, much: float)

const STROKES: Array[String] = ["overhead", "left_cut", "right_cut", "thrust", "great_sweep"]
const LANDS := 0.6
const RAISED := 0.36
const HELD := 0.5
const RAISE_S := 0.45
const SWING_S := 0.24
const SWING_QUICK_S := 0.15                   # of a short wind-up, so that he can stand raised as long as LordShow.CLEAR_S
const FALSE_TURN := 0.45                       # in the clip `feint`: up to here it is the overhead
const FALSE_UP := 0.28
const LIGHTS := {"cold": "wakeful", "amber": "amber", "green": "green", "out": "spent"}      # a coat each
const GRAINS := 72
const GRAVITY := 7.0

var two_handed := false
var walked := 0.0
var _with: CreatureCrowd = null
var _bare: CreatureCrowd = null
var _shield: CreatureCrowd = null
var _play := CreatureCrowd.Play.new()
var _shield_play := CreatureCrowd.Play.new()
var _shield_at := Transform3D.IDENTITY
var _shield_t := -1.0
var _motion: CreatureMotion = null
var _motion_of := "vault_warden"
var _was := Vector3.INF
var _foot := -1
var _state := ""
var _t := 0.0
var _light := ""                                # what visor() asked for
var _grit: MultiMeshInstance3D = null
var _grains: Array[Dictionary] = []
var _next := 0
var _rng := RandomNumberGenerator.new()
var _due := 0.0


static func usable() -> bool:
	return CreatureLibrary.has("vault_warden") and CreatureLibrary.has("vault_warden_bare")


func _init() -> void:
	name = "VaultWardenBody"
	_rng.seed = 90210


func _ready() -> void:
	_with = _crowd("vault_warden")
	_bare = _crowd("vault_warden_bare")
	_shield = _crowd("vault_warden_shield")
	_motion = CreatureMotion.new(CreatureLibrary.spec_of("vault_warden"))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	box.material = m
	mm.mesh = box
	mm.instance_count = GRAINS
	mm.visible_instance_count = 0
	_grit = MultiMeshInstance3D.new()
	_grit.name = "Grit"
	_grit.multimesh = mm
	_grit.top_level = true
	_grit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grit.custom_aabb = AABB(Vector3(-6, -1, -6), Vector3(12, 6, 12))
	add_child(_grit)


func _crowd(id: String) -> CreatureCrowd:
	var c := CreatureCrowd.make(id, id, [], 1, true)
	add_child(c)
	return c


static func stroke_t(gone: float, total: float) -> float:
	var left := total - gone
	var swing := swing_s(total)
	if left <= swing:
		var s := 1.0 - clampf(left / swing, 0.0, 1.0)
		return lerpf(HELD, LANDS, s * s)
	var up := minf(RAISE_S, LordShow.raise_s(total - swing))
	if gone < up:
		return RAISED * (smoothstep(0.0, 1.0, gone / up) if up >= RAISE_S else 1.0 - pow(1.0 - gone / up, 2.0))
	return lerpf(RAISED, HELD, clampf((gone - up) / maxf(total - swing - up, 0.05), 0.0, 1.0))


static func swing_s(total: float) -> float:
	return clampf(total * 0.23, SWING_QUICK_S, SWING_S)


func visor(light: String) -> void:
	_light = light if LIGHTS.has(light) else ""


## The light behind the visor in this moment: a key of LIGHTS.
func light_in(state: String, t: float) -> String:
	if _light != "":
		return _light
	if state == "great_sweep" and t <= LANDS + 0.1 or state == "feint" and t > FALSE_TURN:
		return "amber"
	return "green" if state == "kneel" and t > 0.8 else "cold"


static func false_t(gone: float, total: float, turns_s: float) -> float:
	var turn := maxf(total - turns_s, 0.05)
	if gone < turn:
		return lerpf(0.0, FALSE_UP, smoothstep(0.0, 1.0, gone / minf(RAISE_S, turn))) if gone < minf(RAISE_S, turn) else lerpf(FALSE_UP, FALSE_TURN, (gone - minf(RAISE_S, turn)) / maxf(turn - minf(RAISE_S, turn), 0.01))
	return lerpf(FALSE_TURN, 1.0, clampf((gone - turn) / maxf(turns_s - SWING_S, 0.05), 0.0, 1.0))


func show_false(gone: float, total: float, turns_s: float, dt: float) -> void:
	if total - gone > SWING_S:                             # (as long as swing_s at every length a false stroke has)
		show_moment("feint", false_t(gone, total, turns_s), dt)
	else:
		show_moment("great_sweep", stroke_t(gone, total), dt)


func show_moment(state: String, t: float, dt: float) -> void:
	if _with == null:
		return
	var body := _bare if two_handed else _with
	var other := _with if two_handed else _bare
	if not body.has_clip(state):
		state = "stand"
	var moved := 0.0
	if _was.is_finite():
		moved = Vector2(global_position.x - _was.x, global_position.z - _was.z).length()
	_was = global_position
	walked += moved
	var held := state in STROKES or state in ["feint", "step_down", "reel", "shield_falls", "kneel"]
	var fade := 0.10 if state in STROKES else 0.22
	body.advance(_play, state, dt, moved, fade)
	if held:
		_play.phase = clampf(t, 0.0, 1.0)
	other.visible = false
	body.begin()
	body.add(Transform3D.IDENTITY, _play, maxi(0, body.model.coats.find(String(LIGHTS[light_in(state, t)]))))
	body.finish()
	_feel(state, t, dt)
	_state = state
	_t = t
	_shield_step(dt)
	_grit_step(dt)


## The shield falls from his arm where he stands and lies there, face up.
func let_shield_fall() -> void:
	if two_handed:
		return
	two_handed = true
	var f := global_transform
	_shield_at = f * Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.75, 0.0, 0.35))
	_shield_at.origin.y = f.origin.y
	_shield_t = 0.0


func take_shield_up() -> void:
	two_handed = false
	_shield_t = -1.0
	if _shield != null:
		_shield.visible = false


func _shield_step(dt: float) -> void:
	if _shield_t < 0.0:
		return
	var before := _shield_t
	_shield_t = minf(1.0, _shield_t + dt / 0.9)
	if before < 0.62 and _shield_t >= 0.62:
		_puff(_shield_at.origin + _shield_at.basis.x * 0.5, 1.0, 22)
		dust.emit(_shield_at.origin, 1.0)
	_shield.advance(_shield_play, "fall", dt, 0.0, 0.0)
	_shield_play.phase = _shield_t
	_shield.begin()
	_shield.add(global_transform.affine_inverse() * _shield_at, _shield_play, 0)
	_shield.finish()


## Where a point of him is now, in the world: weapon_r weapon_l halberd_tip halberd_edge visor head shield seal foot_l foot_r.
func point(what: String) -> Vector3:
	var clip := String((_bare if two_handed else _with).model.clip_names[_play.clip]) if _with != null else "stand"
	var id := "vault_warden_bare" if two_handed else "vault_warden"
	if _motion_of != id:
		_motion = CreatureMotion.new(CreatureLibrary.spec_of(id))
		_motion_of = id
	_motion.begin()
	_motion.add(_motion.clips[clip], _play.phase)
	_motion.solve()
	if what.begins_with("foot_"):
		return global_transform * _motion.sole_at(0 if what == "foot_l" else 1)
	var p: Dictionary = ((CreatureLibrary.spec_of("vault_warden").get("life", {}) as Dictionary).get("points", {}) as Dictionary).get(what, {})
	if p.is_empty():
		return global_position + Vector3.UP * 2.0
	var i := _motion.names.find(String(p["bone"]))
	var at: Array = p["at"]
	var bone_at: Vector3 = CreatureSpec.bones(CreatureLibrary.spec_of("vault_warden"))[i]["at"]
	return global_transform * ((_motion.xf[i] as Transform3D) * ((Vector3(at[0], at[1], at[2]) - bone_at) * CreatureSpec.S))


# ------------------------------------------------------------------ what the hall feels of him

func _feel(state: String, t: float, dt: float) -> void:
	if state == "walk":
		var foot := 0 if fposmod(_play.phase, 1.0) < 0.5 else 1
		if foot != _foot:                              # the contact of the left is at 0, of the right at a half
			_foot = foot
			var at := global_transform * Vector3(0.18 if foot == 0 else -0.18, 0.0, 0.35)
			_puff(at, 0.55, 9)
			step.emit(foot, at)
			dust.emit(at, 0.55)
	else:
		_foot = -1
	if state in STROKES and _state == state:
		if _t < RAISED * 0.4 and t >= RAISED * 0.4:
			_sift(1.9, 10)                                # the first stir of the shoulder shakes grit out of it
		if _t < LANDS and t >= LANDS:
			var at2 := global_transform * Vector3(0.0, 0.0, 1.5)
			_puff(at2 if state == "overhead" else global_transform * Vector3(-0.2, 0.0, 0.5), 1.0 if state == "overhead" else 0.5, 26 if state == "overhead" else 10)
			dust.emit(at2, 1.0 if state == "overhead" else 0.5)
	if state == "kneel" and _state == "kneel" and _t < 0.62 and t >= 0.62:
		_puff(global_transform * Vector3(-0.2, 0.0, -0.3), 1.0, 24)
		dust.emit(global_position, 1.0)
	if state == "step_down" and _t < 0.55 and t >= 0.55:
		_puff(global_transform * Vector3(-0.2, 0.0, 0.5), 1.0, 20)
		_sift(2.2, 14)
	_due -= dt
	if state != "plinth" and state != "kneel" and _due <= 0.0:
		_due = _rng.randf_range(0.5, 1.6)
		_sift(_rng.randf_range(1.2, 2.2), 2)


## Grit out of a joint at height `h`.
func _sift(h: float, n: int) -> void:
	for i in n:
		_grain(global_transform * Vector3(_rng.randf_range(-0.5, 0.5), h, _rng.randf_range(-0.25, 0.25)), Vector3(_rng.randf_range(-0.2, 0.2), 0.0, _rng.randf_range(-0.2, 0.2)), 0.9, 0.018, 0.9)


## Dust thrown up from the floor.
func _puff(at: Vector3, much: float, n: int) -> void:
	for i in n:
		var a := _rng.randf_range(0.0, TAU)
		_grain(at + Vector3(cos(a), 0.05, sin(a)) * 0.12, Vector3(cos(a) * _rng.randf_range(0.4, 1.5), _rng.randf_range(0.4, 1.6), sin(a) * _rng.randf_range(0.4, 1.5)) * much, 0.7, _rng.randf_range(0.02, 0.055) * (0.6 + much * 0.5), 0.55)


func _grain(at: Vector3, v: Vector3, life: float, size: float, alpha: float) -> void:
	if _grains.size() < GRAINS:
		_grains.append({})
	_grains[_next % _grains.size()] = {"p": at, "v": v, "t": 0.0, "life": life * _rng.randf_range(0.7, 1.3), "s": size, "a": alpha, "floor": global_position.y}
	_next += 1


func _grit_step(dt: float) -> void:
	var mm := _grit.multimesh
	_grit.global_transform = Transform3D(Basis.IDENTITY, global_position)
	var n := 0
	for g: Dictionary in _grains:
		if g.is_empty() or float(g.t) >= float(g.life):
			continue
		g.t = float(g.t) + dt
		g.v = (g.v as Vector3) + Vector3.DOWN * GRAVITY * dt
		g.v = (g.v as Vector3) * (1.0 - 1.4 * dt)
		var p: Vector3 = (g.p as Vector3) + (g.v as Vector3) * dt
		if p.y < float(g.floor) + 0.01:
			p.y = float(g.floor) + 0.01
			g.v = Vector3((g.v as Vector3).x * 0.4, 0.0, (g.v as Vector3).z * 0.4)
		g.p = p
		var k := 1.0 - float(g.t) / float(g.life)
		mm.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * float(g.s)), p - global_position))
		mm.set_instance_color(n, Color(0.42, 0.40, 0.36, float(g.a) * clampf(k * 2.0, 0.0, 1.0)))
		n += 1
	mm.visible_instance_count = n
	_grit.visible = n > 0
