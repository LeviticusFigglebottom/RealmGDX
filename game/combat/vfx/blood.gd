class_name Blood
extends Node3D
## Blood where people and beasts are cut (owner, playtest 3: "blood and gore"). One node a scene (Blood.on), for the inn, the
## town, the wild and every dungeon alike: whoever resolves a blow tells it once (`blow`), and it does the rest.
##   - drops thrown by the blow: which way, how many and how wide goes by the weapon and the place hit;
##   - where a drop comes down it stays, on floor or wall: a flat speck, small or large, drawn out the way it flew, dark first and
##     brown later. Grass swallows most of it; stone, planks and snow show it all;
##   - a wound on the body itself, where it was struck, with what runs down from it (rig_voxel.gdshader), and blood on the blade;
##   - under a body that fell a pool that grows; a heavy blow that kills opens a vessel: a few pulses, a great wound.
## What bleeds, and what colour, is data (data/combat/gore.json `blood`): bone, stone, straw and spirits do not. Children
## never. The setting is the player's own (gameplay.gore): off nothing at all, low about half of everything, full all.
## Presentation only: no rule reads it, nothing of it is saved. Everything is pooled: three draw calls at most.

const VOXEL := 1.0 / 16.0
const MAX_DROPS := 220
const MAX_STAINS := 1100
const G := 9.8
const DRY_S := 150.0                   # a stain is brown after this
const POOL_AFTER_S := 0.9              # the body has come to lie
const POOL_CELL_S := 0.016
const POOL_CELL := VOXEL * 0.6
const POOL_WET_S := 45.0                # a pool shines so long
const ON_GRASS := 0.4                  # of what falls, what is seen on turf
const WOUNDS := 3                      # shown on one body, the newest
const SLOTS := ["a", "b", "c"]
const BLADE_S := 90.0                  # a bloody blade is wiped, bit by bit, over this long; at once in water

static var _table: Dictionary = {}
static var _lock := Mutex.new()

var level := Callable()                # () -> "off" | "low" | "full"
var shows := Callable()                # (where) -> how much of what falls there is seen, 0..1 (none given: all of it)
var seen_at := Callable()              # (place, normal) -> where that wall is seen, [] as it is
var drops: Array[Dictionary] = []
var marked: Array[Dictionary] = []     # {rig: WeakRef, wounds: [{bone, at: Transform3D, r}], look: Color, still: float}
var pools: Array[Dictionary] = []
var pulses: Array[Dictionary] = []
var blades: Dictionary = {}            # item's instance id -> {node: WeakRef, amount, look}
var stain_count := 0                   # laid so far (tests)
var _drop_mm: MultiMesh
var _stain_mm: MultiMesh
var _stains: Array[Dictionary] = []    # ring: {key, born, fresh, dry}
var _cells: Dictionary = {}            # grid key -> ring index
var _next := 0
var _turn := 0
var _clock := 0.0
var _n := 0


# ------------------------------------------------------------------ what bleeds

static func table() -> Dictionary:
	_lock.lock()                              # workers ask as well
	if _table.is_empty():
		var v: Variant = DataRoot.load_json("combat/gore.json")
		_table = (v as Dictionary).get("blood", {}) if v is Dictionary else {}
	var t := _table
	_lock.unlock()
	return t


## The kind of blood of a species: "red", "dark", "ichor", or "" for what has none.
static func kind_of(species: String) -> String:
	var t := table()
	for k: String in t.get("kinds", {}):
		if (t["kinds"][k]["who"] as Array).has(species):
			return k
	return "" if (t.get("none", []) as Array).has(species) else String(t.get("default", "red"))


static func colour_of(species: String, dry := false) -> Color:
	var k := kind_of(species)
	var row: Dictionary = (table().get("kinds", {}) as Dictionary).get(k if k != "" else "red", {})
	return Color.html(String(row.get("dry" if dry else "fresh", "#6b0f0b")))


## How a weapon opens a body: "cut", "chop", "pierce", "crush", or "" (fire, frost and spells leave no blood).
static func way_of(archetype: String, dtype := "", family := "") -> String:
	var ways: Dictionary = table().get("ways", {})
	if ways.has(archetype):
		return String(ways[archetype])
	if family == "heavy" and dtype != "crush":
		return "chop"
	return dtype if dtype in ["cut", "pierce", "crush"] else ""


# ------------------------------------------------------------------ the one of a scene

static func on(host: Node) -> Blood:
	if host == null or not is_instance_valid(host) or not host.is_inside_tree():
		return null
	var b := host.get_node_or_null(^"Blood") as Blood
	if b == null:
		b = Blood.new()
		b.name = "Blood"
		b.top_level = true
		b.level = b._level_of.bind(weakref(host))
		b.shows = _shows_at.bind(weakref(host))
		b.seen_at = _seen_at.bind(weakref(host))
		host.add_child(b)
	return b


## The player's own setting, wherever his scene keeps it.
func _level_of(h: WeakRef) -> String:
	var n: Variant = h.get_ref()
	while n is Node:
		for k: StringName in [&"prefs_store", &"prefs"]:
			var p: Variant = (n as Node).get(k)
			if p is ClientPrefsStore:
				var sl: Variant = (n as Node).get(&"local_slot")
				return String((p as ClientPrefsStore).get_pref(int(sl) if sl != null else 0, "gameplay.gore"))
			if p is RefCounted and (p as RefCounted).get(&"gore") is String:
				return String((p as RefCounted).get(&"gore"))
		n = (n as Node).get_parent()
	return "full"


## Turf swallows blood, unless snow lies on it.
static func _shows_at(p: Vector3, h: WeakRef) -> float:
	var n: Variant = h.get_ref()
	var world := (n as Node).get(&"world") as ValleyWorld if n is Node else null
	if world == null or world.in_dungeon(p) or ValleyGround.surface_at(world, p) != VoxelPalette.Surface.GRASS:
		return 1.0
	var look: RegionBiomeLook = world.region.look if world.region != null else null
	if look != null and p.y > look.snow_from and look.snow_at(p.x, p.y, p.z, world.ground_mat_at(p.x, p.z) * 4 + 1) > 0.3:
		return 1.0
	return ON_GRASS


## Where the wall that was struck is seen: [place, normal], [] where it is seen where it is.
static func _seen_at(p: Vector3, n: Vector3, h: WeakRef) -> Array:
	var host: Variant = h.get_ref()
	var world := (host as Node).get(&"world") as ValleyWorld if host is Node else null
	if world == null or world.site_dungeons == null or not world.in_dungeon(p):
		return []
	return world.site_dungeons.drawn_face(p, n)


func _init() -> void:
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE
	cube.material = _mat()
	_drop_mm = _multi("Drops", cube, MAX_DROPS)
	var flat := BoxMesh.new()
	flat.size = Vector3(1.0, 0.002, 1.0)
	flat.material = _mat()
	_stain_mm = _multi("Stains", flat, MAX_STAINS)
	set_process(false)


static func _mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://combat/vfx/blood.gdshader")
	return m


func _multi(n: String, mesh: Mesh, cap: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = cap
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.name = n
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 1 | InteriorView.BODY_LAYER
	add_child(mi)
	return mm


func _r() -> float:
	_n += 1
	return fposmod(sin(float(_n) * 12.9898) * 43758.5453, 1.0)


# ------------------------------------------------------------------ the blow

## One blow that went home. `d`: {at: where, dir: the way it drove (flat), swing: the way the blade travelled, way: way_of,
## species, share: of his whole health 0..1, heavy, kill, zone, armoured, rig: his VoxelRig or null, weapon: [the striker's
## held items], feet: y of the ground he stands on}. Returns the drops thrown.
func blow(d: Dictionary) -> int:
	var lv := String(level.call()) if level.is_valid() else "full"
	var kind := kind_of(String(d.get("species", "")))
	var way := String(d.get("way", "cut"))
	if lv == "off" or kind == "" or way == "":
		return 0
	var rig := d.get("rig") as VoxelRig
	if rig != null and is_instance_valid(rig) and (absf(rig.global_basis.get_scale().y) < 0.8 or _young(rig)):
		return 0                                 # a child, if one could ever be struck
	var k := 1.0 if lv == "full" else 0.55
	var spec: Dictionary = (table().get("throw", {}) as Dictionary).get(way, {})
	var share := clampf(float(d.get("share", 0.15)), 0.02, 1.0)
	var heavy := bool(d.get("heavy", false))
	var kill := bool(d.get("kill", false))
	var zone := String(d.get("zone", "torso"))
	var fresh := colour_of(String(d.get("species", "")))
	var dry := colour_of(String(d.get("species", "")), true)
	var n := lerpf(float(spec.get("few", 8)), float(spec.get("many", 24)), clampf(share * 2.5, 0.0, 1.0))
	n *= (1.35 if heavy else 1.0) * (1.4 if kill else 1.0) * (1.25 if zone == "head" else (0.7 if zone in ["arm", "leg"] else 1.0))
	n *= (0.4 if bool(d.get("armoured", false)) else 1.0) * k
	var at: Vector3 = d.get("at", Vector3.ZERO)
	var dir: Vector3 = d.get("dir", Vector3.FORWARD)
	dir = dir.normalized() if dir.length_squared() > 1e-6 else Vector3.FORWARD
	var swing: Vector3 = d.get("swing", dir)
	swing = swing.normalized() if swing.length_squared() > 1e-6 else dir
	var along := (dir * float(spec.get("through", 0.6)) + swing * float(spec.get("aside", 0.6)) + Vector3.UP * float(spec.get("up", 0.35))).normalized()
	var made := _throw(at, along, roundi(n), float(spec.get("speed", 3.0)) * (1.2 if heavy else 1.0), float(spec.get("wide", 0.5)), fresh, dry)
	if rig != null and is_instance_valid(rig):
		_wound(rig, at, dir, float(spec.get("wound_m", 0.07)) * (1.5 if heavy else 1.0) * (1.25 if kill else 1.0) * lerpf(0.5, 1.0, k), fresh)
	for it: Variant in d.get("weapon", []):
		if it is Node3D and is_instance_valid(it):
			_stain_blade(it as Node3D, float(spec.get("blade", 0.3)) * (1.5 if kill or heavy else 1.0) * k, fresh, d.get("by") as VoxelRig)
	if kill:
		pools.append({"rig": weakref(rig) if rig != null else null, "at": at, "t": -POOL_AFTER_S, "cells": [], "made": 0, "fresh": fresh, "dry": dry,
			"want": roundi(float(spec.get("pool", 60)) * (1.5 if heavy else 1.0) * k), "sq": _r() * 50.0})
		if heavy and way != "crush":
			for i in (4 if lv == "full" else 2):
				pulses.append({"rig": weakref(rig) if rig != null else null, "at": at, "in": 0.12 + 0.3 * float(i), "n": 9 - 2 * i, "way": along, "fresh": fresh, "dry": dry})
	set_process(true)
	return made


## A child, or one of the band above it: a town's children are `youth` from fourteen (TownLives), nearly as tall as the grown.
static func _young(rig: VoxelRig) -> bool:
	var look: Variant = rig.desc.get("look")
	return look is NpcLook and String((look as NpcLook).recipe.get(&"age_band", "adult")) in ["child", "youth"]


func _throw(at: Vector3, along: Vector3, n: int, speed: float, wide: float, fresh: Color, dry: Color) -> int:
	var made := 0
	for i in n:
		if drops.size() >= MAX_DROPS:
			break
		var off := Vector3(_r() - 0.5, _r() - 0.5, _r() - 0.5) * 2.0 * wide
		var v := (along + off).normalized() * speed * lerpf(0.35, 1.15, _r())
		var from := at + off * 0.05
		var land := _where(from, v)
		drops.append({"p": from, "v": v, "t": 0.0, "end": float(land[0]), "hit": land[1], "n": land[2],
			"s": lerpf(0.010, 0.040, pow(_r(), 2.5)), "fresh": fresh.darkened(0.25 * _r()), "dry": dry})
		made += 1
	return made


## Where and when a drop thrown so comes down: [seconds, point, normal]; the point INF when it falls out of sight.
func _where(p: Vector3, v: Vector3) -> Array:
	if not is_inside_tree():
		return [0.8, Vector3.INF, Vector3.UP]
	var space := get_world_3d().direct_space_state
	var a := p
	var t := 0.0
	for i in 6:
		var t2 := t + 0.14 * float(i + 1)
		var b := p + v * t2 + Vector3.DOWN * 0.5 * G * t2 * t2
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
		if not hit.is_empty():
			var k := a.distance_to(hit.position) / maxf(a.distance_to(b), 0.001)
			return [lerpf(t, t2, k), hit.position, hit.normal]
		a = b
		t = t2
	return [t, Vector3.INF, Vector3.UP]


# ------------------------------------------------------------------ what stays on the world

## One spot of blood at `p` on a face with this normal, `wide` m across, drawn out by `long` along `way`. Where blood lies
## already it is wet again. `wet`: it stands and shines, for a while.
func _lay(p: Vector3, n: Vector3, fresh: Color, dry: Color, way := Vector3.ZERO, wide := VOXEL, long := 1.0, wet := 0.0) -> void:
	var on_skin: Array = seen_at.call(p, n) if seen_at.is_valid() else []
	if not on_skin.is_empty():                       # (a cave's wall is drawn finer than the body it stands for)
		p = on_skin[0]
		n = on_skin[1]
	var c := (p / (VOXEL * 0.25)).floor()
	var ax := n.abs().max_axis_index()
	c[ax] = roundf(p[ax] / 0.02)
	var key := Vector4i(int(c.x), int(c.y), int(c.z), ax)
	if _cells.has(key):
		_stains[int(_cells[key])]["born"] = _clock
		return
	var i := _next
	_next = (_next + 1) % MAX_STAINS
	var z := way - n * way.dot(n)
	if z.length_squared() < 1e-6:
		z = Vector3(cos(_r() * TAU), 0.0, sin(_r() * TAU))
		z -= n * z.dot(n)
		if z.length_squared() < 1e-6:
			z = Vector3.UP
	z = z.normalized()
	# (each a hair higher than the last, or two that overlap would flicker)
	var at := p + n * (0.002 + 0.00012 * float(i % 32))
	var row := {"key": key, "born": _clock, "fresh": fresh, "dry": dry, "at": at, "wide": wide, "long": long, "way": z, "wet": wet}
	if i < _stains.size():
		_cells.erase(_stains[i]["key"])
		_stains[i] = row
	else:
		_stains.append(row)
	_cells[key] = i
	_stain_mm.set_instance_transform(i, Transform3D(Basis(n.cross(z) * wide, n, z * wide * long), at))
	_stain_mm.set_instance_color(i, Color(fresh, wet))
	_stain_mm.visible_instance_count = _stains.size()
	stain_count += 1


## A drop comes down: the flatter it flew, the longer its mark; a large one throws a few specks on ahead.
func _land(d: Dictionary) -> void:
	var p: Vector3 = d["hit"]
	var seen := float(shows.call(p)) if shows.is_valid() else 1.0
	if seen < 1.0 and _r() > seen:
		return
	var n: Vector3 = d["n"]
	var v: Vector3 = (d["v"] as Vector3) + Vector3.DOWN * G * float(d["end"])
	var flat := v - n * v.dot(n)
	var wide := float(d["s"]) * (1.5 if seen >= 1.0 else 1.0)
	var long := clampf(flat.length() / maxf(absf(v.dot(n)), 0.3), 0.25, 2.2) + 0.75
	_lay(p, n, d["fresh"], d["dry"], flat, wide, long)
	if wide > 0.03:
		var z := flat.normalized() if flat.length_squared() > 1e-4 else Vector3.ZERO
		for k in 2 + int(_r() * 2.0):
			var side := n.cross(z if z != Vector3.ZERO else Vector3.RIGHT)
			_lay(p + z * wide * long * lerpf(0.8, 2.6, _r()) + side * wide * (_r() - 0.5) * 2.0, n, d["fresh"], d["dry"], flat, wide * lerpf(0.15, 0.4, _r()), long)


func _grow(pl: Dictionary, dt: float) -> bool:
	pl["t"] = float(pl["t"]) + dt
	if float(pl["t"]) < 0.0:
		return true
	if (pl["cells"] as Array).is_empty():
		var at: Vector3 = pl["at"]
		var rig := (pl["rig"] as WeakRef).get_ref() as VoxelRig if pl["rig"] != null else null
		if rig != null and rig.is_inside_tree() and rig.bones.has(&"torso"):
			at = (rig.bones[&"torso"] as Node3D).global_position
		var down := _ground(at + Vector3.UP * 0.3)
		if not down.is_finite():
			return false
		pl["ground"] = down
		var cells: Array = []
		var seen := float(shows.call(down)) if shows.is_valid() else 1.0
		var want := int(float(pl["want"]) * (VOXEL * VOXEL) / (POOL_CELL * POOL_CELL) * lerpf(0.5, 1.0, seen))
		var rad := sqrt(float(want) / PI) * 1.35
		var sq := float(pl["sq"])
		for x in range(-int(rad) - 1, int(rad) + 2):
			for z in range(-int(rad) - 1, int(rad) + 2):
				var ang := atan2(float(z), float(x))
				var far := Vector2(x, z).length() * (1.0 + 0.22 * sin(ang * 3.0 + sq) + 0.13 * sin(ang * 5.0 + sq * 2.0))
				cells.append([far, x + (_r() - 0.5) * 0.5, z + (_r() - 0.5) * 0.5])
		cells.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
		pl["cells"] = cells.slice(0, want)
		pl["seen"] = seen
	var due := mini(int(float(pl["t"]) / POOL_CELL_S), (pl["cells"] as Array).size())
	var g: Vector3 = pl["ground"]
	var turn := Vector3(sin(float(pl["sq"])), 0.0, cos(float(pl["sq"])))
	while int(pl["made"]) < due:
		var made := int(pl["made"])
		var c: Array = pl["cells"][made]
		pl["made"] = made + 1
		var rim := float(made) / float((pl["cells"] as Array).size())
		if float(pl["seen"]) < 1.0 and _r() > lerpf(1.0, float(pl["seen"]), rim):
			continue                                     # (on turf its rim is lost between the blades)
		var q := _ground(Vector3(g.x, g.y + 0.35, g.z) + (turn * float(c[2]) + Vector3(turn.z, 0.0, -turn.x) * float(c[1])) * POOL_CELL)
		if q.is_finite() and absf(q.y - g.y) < 0.2:
			_lay(q, Vector3.UP, pl["fresh"], pl["dry"], turn.rotated(Vector3.UP, (_r() - 0.5) * 0.9), POOL_CELL * lerpf(1.7, 1.0, rim * rim) * lerpf(0.8, 1.15, _r()), 1.0, float(pl["seen"]))
	return int(pl["made"]) < (pl["cells"] as Array).size()


func _ground(from: Vector3) -> Vector3:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 2.2, 1))
	return hit.position if not hit.is_empty() else Vector3.INF


# ------------------------------------------------------------------ what stays on a body and a blade

func _wound(rig: VoxelRig, at: Vector3, dir: Vector3, r: float, look: Color) -> void:
	var best := &""
	var near := INF
	for b: StringName in rig.bones:
		for c: Node in (rig.bones[b] as Node3D).get_children():
			if c is Hurtbox:
				var hb := c as Hurtbox
				var l := hb.global_transform.affine_inverse() * at - hb.center_local
				var gap := (l.abs() - hb.half).max(Vector3.ZERO).length()
				if gap < near:
					near = gap
					best = b
	if best == &"":
		best = &"torso"                          # a foe of the crowd's figures has no boxes
		for b: StringName in [&"head", &"torso", &"hips", &"upper_leg_r", &"upper_leg_l"]:
			if rig.bones.has(b):
				var m := (rig.bones[b] as Node3D).global_position.distance_to(at)
				if m < near:
					near = m
					best = b
	if not rig.bones.has(best):
		return
	var bone := rig.bones[best] as Node3D
	var out := -dir
	out.y = 0.0
	out = out.normalized() if out.length_squared() > 1e-4 else Vector3.BACK
	var up := bone.global_basis.y.normalized()
	if absf(up.dot(out)) > 0.9:
		up = bone.global_basis.z.normalized()
	var x := up.cross(out).normalized()
	var fr := Transform3D(Basis(x, out.cross(x).normalized(), out), at)
	var row: Dictionary = {}
	for m: Dictionary in marked:
		if (m["rig"] as WeakRef).get_ref() == rig:
			row = m
	if row.is_empty():
		row = {"rig": weakref(rig), "wounds": [], "look": look.srgb_to_linear()}
		marked.append(row)
	var ws: Array = row["wounds"]
	# (an array the shader shows in three places: the oldest gives way)
	if ws.size() >= WOUNDS:
		ws.pop_front()
	ws.append({"bone": best, "at": bone.global_transform.affine_inverse() * fr, "r": r})


func _show(m: Dictionary) -> bool:
	var rig := (m["rig"] as WeakRef).get_ref() as VoxelRig
	if rig == null:
		return false
	if not rig.is_inside_tree():
		return true
	var whose := rig.get_parent() as RigActor        # the player's own wounds close as he is healed; washed, they are clean
	if whose != null and whose.is_player() and (whose.vitals.hp >= whose.vitals.max_hp * 0.97 or rig.wetness > 0.98):
		heal(rig)
		return false
	for sk: MeshInstance3D in rig.skins:
		if not is_instance_valid(sk):
			continue
		var inv := sk.global_transform.affine_inverse()
		for i in (m["wounds"] as Array).size():
			var w: Dictionary = m["wounds"][i]
			var q := (inv * (rig.bones[w["bone"]] as Node3D).global_transform * (w["at"] as Transform3D)).orthonormalized().affine_inverse()
			var k := 1.0 / float(w["r"])
			for a in 3:
				sk.set_instance_shader_parameter(StringName("wound_%s%d" % [SLOTS[i], a]),
					Vector4(q.basis.x[a], q.basis.y[a], q.basis.z[a], q.origin[a]) * k)
		var c: Color = m["look"]
		sk.set_instance_shader_parameter(&"blood_look", Vector4(c.r, c.g, c.b, 0.0))
	return true


## Takes the wounds off a body that is whole again (healed, slept, got up).
func heal(rig: VoxelRig) -> void:
	marked = marked.filter(func(m: Dictionary) -> bool: return (m["rig"] as WeakRef).get_ref() != rig)
	for sk: MeshInstance3D in rig.skins:
		if is_instance_valid(sk):
			sk.set_instance_shader_parameter(&"blood_look", Vector4.ZERO)


func _stain_blade(item: Node3D, add: float, look: Color, by: VoxelRig) -> void:
	var id := item.get_instance_id()
	var row: Dictionary = blades.get(id, {"node": weakref(item), "amount": 0.0, "look": look.srgb_to_linear(), "shown": -1.0, "by": weakref(by) if by != null else null})
	row["amount"] = minf(float(row["amount"]) + add, 0.65)
	blades[id] = row


func _wipe(dt: float) -> void:
	for id: int in blades.keys():
		var row: Dictionary = blades[id]
		var item := (row["node"] as WeakRef).get_ref() as Node3D
		if item == null:
			blades.erase(id)
			continue
		var by := (row["by"] as WeakRef).get_ref() as VoxelRig if row["by"] != null else null
		row["amount"] = 0.0 if by != null and by.wetness > 0.98 else maxf(0.0, float(row["amount"]) - dt / BLADE_S)
		if absf(float(row["amount"]) - float(row["shown"])) > 0.02 or float(row["amount"]) <= 0.0:
			row["shown"] = row["amount"]
			var c: Color = row["look"]
			_colour_item(item, Vector4(c.r, c.g, c.b, float(row["amount"])))
		if float(row["amount"]) <= 0.0:
			blades.erase(id)


static func _colour_item(n: Node, v: Vector4) -> void:
	if n is MeshInstance3D:
		var mesh := (n as MeshInstance3D).mesh
		(n as MeshInstance3D).set_instance_shader_parameter(&"blood_look", v)
		(n as MeshInstance3D).set_instance_shader_parameter(&"wound_a0", mesh.get_meta(&"steel", Vector4.ZERO) if mesh != null else Vector4.ZERO)
	for c: Node in n.get_children():
		_colour_item(c, v)


# ------------------------------------------------------------------ every frame

func _process(dt: float) -> void:
	_clock += dt
	for q: Dictionary in pulses.duplicate():
		q["in"] = float(q["in"]) - dt
		if float(q["in"]) <= 0.0:
			pulses.erase(q)
			_throw(_wound_now(q), ((q["way"] as Vector3) * 0.5 + Vector3.UP).normalized(), int(q["n"]), 2.6, 0.22, q["fresh"], q["dry"])
	var n := 0
	var left: Array[Dictionary] = []
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam != null else Vector3.INF
	for d: Dictionary in drops:
		d["t"] = float(d["t"]) + dt
		var t := float(d["t"])
		if t >= float(d["end"]):
			var hit: Vector3 = d["hit"]
			if hit.is_finite():
				_land(d)
			continue
		left.append(d)
		var v: Vector3 = (d["v"] as Vector3) + Vector3.DOWN * G * t
		var p: Vector3 = (d["p"] as Vector3) + (d["v"] as Vector3) * t + Vector3.DOWN * 0.5 * G * t * t
		# A flying drop is drawn out along its way, as the eye sees it.
		var z := v.normalized()
		var x := z.cross(Vector3.UP if absf(z.y) < 0.95 else Vector3.RIGHT).normalized()
		var s := float(d["s"]) * clampf(p.distance_to(eye) / 2.0, 0.12, 1.0)      # (right before the lens a drop is still a drop)
		_drop_mm.set_instance_transform(n, Transform3D(Basis(x * s, z.cross(x) * s, z * s * (1.0 + minf(v.length() * 0.35, 2.0))), p))
		_drop_mm.set_instance_color(n, Color(d["fresh"] as Color, 0.0))
		n += 1
	drops = left
	_drop_mm.visible_instance_count = n
	pools = pools.filter(func(pl: Dictionary) -> bool: return _grow(pl, dt))
	marked = marked.filter(_show)
	_wipe(dt)
	for i in mini(16, _stains.size()):             # they dry, a few looked at each frame
		_turn = (_turn + 1) % _stains.size()
		var st: Dictionary = _stains[_turn]
		var old := _clock - float(st["born"])
		_stain_mm.set_instance_color(_turn, Color((st["fresh"] as Color).lerp(st["dry"], clampf(old / DRY_S, 0.0, 1.0)), float(st["wet"]) * clampf(1.0 - old / POOL_WET_S, 0.0, 1.0)))


func _wound_now(q: Dictionary) -> Vector3:
	var rig := (q["rig"] as WeakRef).get_ref() as VoxelRig if q["rig"] != null else null
	if rig != null and rig.is_inside_tree():
		for m: Dictionary in marked:
			if (m["rig"] as WeakRef).get_ref() == rig:
				var w: Dictionary = (m["wounds"] as Array).back()
				return ((rig.bones[w["bone"]] as Node3D).global_transform * (w["at"] as Transform3D)).origin
	return q["at"]


func clear() -> void:
	drops.clear()
	pools.clear()
	pulses.clear()
	_stains.clear()
	_cells.clear()
	_next = 0
	_turn = 0
	_stain_mm.visible_instance_count = 0
	_drop_mm.visible_instance_count = 0
