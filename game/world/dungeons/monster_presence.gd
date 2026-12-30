class_name MonsterPresence
extends Node3D
## What the ground and the air feel of a monster near a player: the dust and the shake of a heavy foot, a heavy blow or a
## heavy fall, and the leaves that come off a thing of the woods. One for a bestiary, one draw call, nothing beyond NEAR_M.
## Shake is the player's own (PlayerController.add_shake), so motion reduction holds here too.

const NEAR_M := 42.0
const HEAVY_M := 3.0                   # as tall as this and on its feet, it is felt
const GRAINS := 480
const LANDS := 0.58
const FALLS_M := 1.2                   # from this height on the ground takes note of a body that comes down on it
const LEAF_EVERY_S := 0.9

var thuds := 0                         # (tests count them)
var leaves := 0
var _mmi: MultiMeshInstance3D = null
var _grains: Array[Dictionary] = []
var _next := 0
var _seen: Dictionary = {}             # uid -> {clip, phase, foot, due}
var _kinds: Dictionary = {}            # creature -> {heavy, walks, leaf}
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	name = "MonsterPresence"
	_rng.seed = 7741                   # looks only: nothing in the rules reads it


func _kind(creature: String) -> Dictionary:
	if not _kinds.has(creature):
		var spec := CreatureLibrary.spec_of(creature)
		var st := spec.get("stature", {}) as Dictionary
		var leaf := String(spec.get("sheds", ""))
		var looks: Array = []                       # a leaf has the colour of the coat it came off
		for c: Variant in (spec.get("coats", {}) as Dictionary).values():
			looks.append(Color(String(((c as Dictionary).get("colors", {}) as Dictionary).get("leaf", leaf))) if leaf != "" else Color.TRANSPARENT)
		_kinds[creature] = {"falls": falls_of(creature), "leaves": looks, "h": float(st.get("height", 0.0)), "up": bool(spec.get("hovers", false)), "leaf": Color(leaf) if leaf != "" else Color.TRANSPARENT,
			"walks": ((spec.get("clips", {}) as Dictionary).get("walk", {}) as Dictionary).has("legs")}
	return _kinds[creature]


## When its body strikes the ground on the way down: [[phase of `dead`, how much of it (1: all), metres ahead of its feet]...].
## Written with the clip itself (tools/creatures/falls.py).
static func falls_of(creature: String) -> Array:
	return CreatureLibrary.spec_of(creature).get("falls", []) as Array


## One body as it was just drawn. `at` in the world, `size` its size over the grown one's, `ears` the players about.
func feel(uid: int, creature: String, clip: String, phase: float, at: Vector3, yaw: float, size: float, dt: float, ears: Array, coat := 0) -> void:
	var kind := _kind(creature)
	var h := float(kind.h) * size
	var heavy := h >= HEAVY_M and not bool(kind.up)
	var sheds := (kind.leaf as Color).a > 0.0
	var base := clip.trim_suffix("_c").trim_suffix("2")
	var comes_down := base == "dead" and h >= FALLS_M and not (kind.falls as Array).is_empty()
	if not heavy and not sheds and not comes_down or not _near(at, ears):
		_seen.erase(uid)
		return
	var was: Dictionary = _seen.get(uid, {"clip": "", "phase": 0.0, "foot": -1, "due": 0.5})
	var on := String(was.clip) == clip
	var before := float(was.phase) if on else 0.0
	var ahead := Vector3(sin(yaw), 0.0, cos(yaw))
	var foot := -1
	if heavy:
		var much := clampf(h / 10.0, 0.25, 1.0)
		if base in ["walk", "run"] and bool(kind.walks):
			foot = 0 if fposmod(phase, 1.0) < 0.5 else 1
			if on and foot != int(was.foot):
				_thud(at + ahead.rotated(Vector3.UP, PI * 0.5) * (h * 0.06 if foot == 0 else -h * 0.06), much * (0.8 if base == "run" else 0.5), h, ears)
		elif base == "strike" and before < LANDS and phase >= LANDS:
			_thud(at + ahead * h * 0.4, much, h, ears)
		elif base == "signature" and before < 0.62 and phase >= 0.62:
			_thud(at + ahead * h * 0.2, much * 0.8, h, ears)
	if comes_down and on:
		for f: Array in kind.falls:
			if before < float(f[0]) and phase >= float(f[0]):
				_thud(at + ahead * float(f[2]) * size, minf(1.0, clampf(h / 10.0, 0.12, 1.0) * 1.3) * float(f[1]), h, ears, heavy)
				_cloud(at + ahead * float(f[2]) * size, minf(1.0, float(f[1])), h)
	var due := float(was.due)
	if sheds:
		due -= dt * (9.0 if base in ["signature", "hurt"] else (3.0 if base == "strike" else 1.0))
		if due <= 0.0 and base != "dead":
			due = LEAF_EVERY_S * _rng.randf_range(0.5, 1.5)
			leaves += 1
			var worn := kind.leaves as Array
			var tint := (worn[coat] as Color if coat >= 0 and coat < worn.size() else kind.leaf as Color).lerp(LairDress.color_of("leaf_old"), _rng.randf() * 0.6)
			_grain(at + Vector3(_rng.randf_range(-0.2, 0.2) * h, h * _rng.randf_range(0.6, 0.95), _rng.randf_range(-0.2, 0.2) * h), Vector3(_rng.randf_range(-0.4, 0.4), -0.2, _rng.randf_range(-0.4, 0.4)), 5.0, 0.06, tint, at.y, true)
	_seen[uid] = {"clip": clip, "phase": phase, "foot": foot, "due": due}


func _near(at: Vector3, ears: Array) -> bool:
	for a: Node3D in ears:
		if a.global_position.distance_squared_to(at) < NEAR_M * NEAR_M:
			return true
	return false


func _thud(at: Vector3, much: float, h: float, ears: Array, felt := true) -> void:
	thuds += 1
	for a: Node3D in ears:
		var near := 1.0 - a.global_position.distance_to(at) / (6.0 + h * 2.5)
		if not felt or near <= 0.0 or not a.has_meta(&"controller"):
			continue
		var pc: Variant = a.get_meta(&"controller")
		if is_instance_valid(pc) and pc is PlayerController:
			(pc as PlayerController).add_shake(much * near * 0.6)
	for i in int(6.0 + 26.0 * much):                       # clods and cloud to the measure of the foot, or a giant treads like a man
		var ang := _rng.randf_range(0.0, TAU)
		var out := Vector3(cos(ang), 0.0, sin(ang))
		_grain(at + out * h * _rng.randf_range(0.03, 0.09) + Vector3.UP * 0.04, (out * _rng.randf_range(0.5, 1.8) + Vector3.UP * _rng.randf_range(0.4, 1.4)) * (0.6 + much * 1.6), 0.8 + 0.5 * much, _rng.randf_range(0.03, 0.07) * (0.7 + much * 2.2), LairDress.color_of("dust"), at.y, false)


## A great one has come down on its feet from above.
func come_down(at: Vector3, h: float, ears: Array) -> void:
	_thud(at, 1.0, h, ears)
	_cloud(at, 1.0, h)


## The cloud a whole body strikes out of the ground: it rolls out on every side as wide as the body is great, and thins.
func _cloud(at: Vector3, much: float, h: float) -> void:
	var tint := LairDress.color_of("dust").lerp(LairDress.color_of("dust_high"), 0.55)
	for i in int((26.0 + 9.0 * minf(h, 14.0)) * much):
		var ang := _rng.randf_range(0.0, TAU)
		var out := Vector3(cos(ang), 0.0, sin(ang))
		var c := tint.lightened(_rng.randf() * 0.12)
		c.a = 0.42
		_grain(at + out * h * _rng.randf_range(0.05, 0.32) + Vector3.UP * h * _rng.randf_range(0.01, 0.06), (out * _rng.randf_range(0.5, 1.0) + Vector3.UP * _rng.randf_range(0.1, 0.35)) * (0.8 + 0.42 * h), 1.0 + 0.09 * h, _rng.randf_range(0.011, 0.03) * (h + 2.2), c, at.y, false, 1.6)


func _grain(at: Vector3, v: Vector3, life: float, size: float, tint: Color, ground: float, leaf: bool, swells := 0.0) -> void:
	if _grains.size() < GRAINS:
		_grains.append({})
	_grains[_next % _grains.size()] = {"p": at, "v": v, "t": 0.0, "life": life * _rng.randf_range(0.7, 1.3), "s": size, "c": tint, "y": ground + 0.012, "leaf": leaf, "swells": swells, "o": _rng.randf() * TAU}
	_next += 1


## Once a frame, after every body has been felt.
func settle(dt: float) -> void:
	if _grains.is_empty():
		return
	if _mmi == null:
		_make()
	var mm := _mmi.multimesh
	var n := 0
	for g: Dictionary in _grains:
		if g.is_empty() or float(g.t) >= float(g.life):
			continue
		g.t = float(g.t) + dt
		var v: Vector3 = g.v
		var p: Vector3 = g.p
		var spin := Basis.IDENTITY
		if bool(g.leaf):                                   # it rocks down and lies
			var w := float(g.t) * 3.0 + float(g.o)
			if p.y > float(g.y):
				p += Vector3(v.x + sin(w) * 0.5, -0.75 + 0.35 * cos(w * 2.0), v.z + cos(w * 0.8) * 0.4) * dt
				spin = Basis.from_euler(Vector3(sin(w) * 0.9, w * 0.5, cos(w) * 0.7))
			else:
				spin = Basis(Vector3.UP, float(g.o))
		else:
			var cloud := float(g.swells) > 0.0
			v += Vector3.DOWN * (0.25 if cloud else 5.0) * dt
			v *= 1.0 - minf(1.0, (2.6 if cloud else 1.8) * dt)
			spin = Basis(Vector3.UP, float(g.o)) if cloud else spin
			p += v * dt
		p.y = maxf(p.y, float(g.y))
		g.v = v
		g.p = p
		var s := float(g.s) * (1.0 + float(g.swells) * float(g.t) / float(g.life))
		var tint: Color = g.c
		tint.a *= clampf((1.0 - float(g.t) / float(g.life)) * (3.0 if float(g.swells) <= 0.0 else 1.4), 0.0, 1.0)
		mm.set_instance_transform(n, Transform3D(spin * Basis.from_scale(Vector3(s, s * 0.12, s * 1.5) if bool(g.leaf) else Vector3.ONE * s), p - global_position))
		mm.set_instance_color(n, tint)
		n += 1
	mm.visible_instance_count = n
	_mmi.visible = n > 0
	if n == 0:
		_grains.clear()
		_next = 0


func _make() -> void:
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var sh := Shader.new()                                 # every side lit as the ground is: a cloud, not a heap of glass boxes
	sh.code = "shader_type spatial;\nrender_mode specular_disabled, shadows_disabled;\nvarying vec3 tint;\nvoid vertex() {\n\ttint = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));\n}\nvoid fragment() {\n\tNORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);\n\tALBEDO = tint;\n\tROUGHNESS = 1.0;\n\tALPHA = COLOR.a;\n}\n"
	var m := ShaderMaterial.new()
	m.shader = sh
	box.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = box
	mm.instance_count = GRAINS
	mm.visible_instance_count = 0
	_mmi = MultiMeshInstance3D.new()
	_mmi.name = "Grains"
	_mmi.multimesh = mm
	_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mmi.custom_aabb = AABB(Vector3.ONE * -80.0, Vector3.ONE * 160.0)
	add_child(_mmi)
