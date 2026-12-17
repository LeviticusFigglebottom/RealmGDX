class_name LightPool
extends Node3D
## Every light source in the world (fires, lanterns, lit windows) is plain data; a fixed pool of real
## lights is handed to the sources that matter most to the camera right now. A town of a thousand
## lanterns costs the same as a hamlet of ten, and streamed chunks just add or remove sources.
## Lights fade with distance so re-assignment never pops. Only the closest few cast shadows.

const POOL_SIZE := 16
const SHADOW_SLOTS := 1
const MAX_DISTANCE := 70.0     # metres; sources further out stay dark (their glowing voxels still bloom)

enum Kind { FIRE, LAMP, WINDOW, TORCH, FUNGUS, COLD, STAINED }

## Per-kind look: warm, wide, soft. energy is at full night; `day` is the fraction left in daylight.
const LOOK := {
	Kind.FIRE: {color = Color("#ff8a3a"), energy = 2.6, range = 8.0, atten = 1.5, day = 0.45, flicker = 0.18, size = 0.25, specular = 0.3},
	Kind.LAMP: {color = Color("#ffc46e"), energy = 1.8, range = 6.0, atten = 1.5, day = 0.0, flicker = 0.04, size = 0.12, specular = 0.25},
	Kind.WINDOW: {color = Color("#ffb860"), energy = 0.9, range = 4.0, atten = 1.6, day = 0.0, flicker = 0.02, size = 0.4, specular = 0.0},
	Kind.TORCH: {color = Color("#ff9446"), energy = 2.2, range = 7.5, atten = 1.3, day = 1.0, flicker = 0.14, size = 0.1, specular = 0.35},
	Kind.FUNGUS: {color = Color("#3fe6c4"), energy = 0.7, range = 3.5, atten = 1.8, day = 1.0, flicker = 0.0, size = 0.3, specular = 0.1},
	Kind.COLD: {color = Color("#a6d9c4"), energy = 2.6, range = 11.0, atten = 1.4, day = 1.0, flicker = 0.03, size = 0.15, specular = 0.2},   # gaol lamps: pale, sickly
	Kind.STAINED: {color = Color("#ffffff"), energy = 2.2, range = 10.0, atten = 1.2, day = 1.0, flicker = 0.0, size = 0.5, specular = 0.05},   # light through coloured glass; each source brings its own colour
}

var night := 0.0               # 0 day .. 1 night, set by the owner from the atmosphere
var shadow_slots := SHADOW_SLOTS  # how many of the most important lights cast shadows (dungeons: more)
var pool_size := POOL_SIZE        # real lights; set before adding to the tree (dungeons: enough for every torch)
var max_distance := MAX_DISTANCE

var _sources: Array[Dictionary] = []
var _lights: Array[OmniLight3D] = []
var _time := 0.0
var _enabled := true
var _owner := {}      # source id -> light slot it holds
var _shadowed := {}   # source ids whose light casts shadows


func _ready() -> void:
	for i in pool_size:
		var o := OmniLight3D.new()
		o.visible = false
		o.distance_fade_enabled = false
		# Two shadow passes a lamp instead of six (cube): 57 fewer draw calls in the vault's hall, no visible seam
		# (docs/prod/scenes/README.md, round four and five).
		o.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		add_child(o)
		_lights.append(o)


## Adds a source and returns its id. `pos` is in world metres.
func add(kind: Kind, pos: Vector3, energy_scale := 1.0, tint := Color(0, 0, 0, 0)) -> int:
	var idx := _sources.size()
	var phase := RealmRng.draw_f01(1, idx, RealmRng.STREAM_FIRE_SPREAD, RealmRng.hash_string("light_pool"), 0) * 100.0
	_sources.append({kind = kind, pos = pos, scale = energy_scale, phase = phase, tint = tint})
	return idx


func set_source_position(id: int, pos: Vector3) -> void:
	_sources[id].pos = pos


func set_enabled(on: bool) -> void:
	_enabled = on
	if not on:
		for o in _lights:
			o.visible = false


func _process(delta: float) -> void:
	if not _enabled:
		return
	_time += delta
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	# Rank sources by how much they matter here: brightness over squared distance.
	var ranked: Array = []
	for i in _sources.size():
		var s: Dictionary = _sources[i]
		var look: Dictionary = LOOK[s.kind]
		var e: float = look.energy * s.scale * lerpf(look.day, 1.0, night)
		if e <= 0.01:
			continue
		var d := eye.distance_to(s.pos)
		if d > max_distance:
			continue
		ranked.append([e * look.range * look.range / maxf(d * d, 1.0), i, d, e])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	# Which sources get a light: the most important ones. A source keeps the light it already has
	# (no swapping between lights), and keeps its shadow until it falls well down the ranking, so
	# nothing pops as you walk about.
	var wanted := {}
	for k in mini(ranked.size(), pool_size):
		wanted[ranked[k][1]] = ranked[k]
	var rank_of := {}
	for k in ranked.size():
		rank_of[ranked[k][1]] = k
	for src in _owner.keys():
		if not wanted.has(src):
			_owner.erase(src)
	var free: Array[int] = []
	for slot in pool_size:
		if not _owner.values().has(slot):
			free.append(slot)
	for src in wanted.keys():
		if not _owner.has(src) and not free.is_empty():
			_owner[src] = free.pop_back()
	for slot in pool_size:
		_lights[slot].visible = false
	for src in _owner.keys():
		var o := _lights[_owner[src]]
		var r: Array = wanted[src]
		var s: Dictionary = _sources[src]
		var look: Dictionary = LOOK[s.kind]
		var fade := 1.0 - smoothstep(max_distance * 0.7, max_distance, r[2])
		var fl: float = look.flicker
		var flick := 1.0 - fl + fl * (0.5 + 0.5 * sin(_time * 13.0 + s.phase) * sin(_time * 7.3 + s.phase * 0.7))
		o.visible = true
		o.global_position = s.pos
		o.light_color = s.tint if s.tint.a > 0.0 else look.color
		o.light_energy = r[3] * fade * flick
		o.omni_range = look.range
		o.omni_attenuation = look.atten
		o.light_size = look.size
		o.light_specular = look.specular
		var can_shadow: bool = s.kind != Kind.WINDOW and s.kind != Kind.FUNGUS and s.kind != Kind.STAINED
		var rank: int = rank_of[src]
		if _shadowed.has(src):
			if rank >= shadow_slots + 3 or not can_shadow:
				_shadowed.erase(src)
		elif can_shadow and rank < shadow_slots and _shadowed.size() < shadow_slots:
			_shadowed[src] = true
		o.shadow_enabled = _shadowed.has(src)
	for src in _shadowed.keys():
		if not _owner.has(src):
			_shadowed.erase(src)
