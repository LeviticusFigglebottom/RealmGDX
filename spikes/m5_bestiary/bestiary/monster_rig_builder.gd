class_name MonsterRigBuilder
extends RefCounted
## Procedural voxel monster rig builder for M5 Bestiary v1 (6 canonical species + human scale reference).
## Follows STYLE_RULES ("combine operations, never draw raw scattered voxels") using Barony form shading,
## CritterModels-style loft/ell/tube/plate ops, and SkeletonBuilder/GoblinPriestBuilder/VillagerBuilder proportions.
##
## Guarantees:
##   - Every part is an articulated VoxelVolume with a parent/pivot hierarchy matching `data/monsters/bodies.json`.
##   - Strictly deterministic from (species_id, variant_seed, status) — ZERO randf()/randi() calls.
##   - ZERO floating voxels per part (strict 6-connected BFS verified by `audit_floating_voxels`).
##   - Supports deterministic variant seeds (scars, ear notches, horn/crest tweaks) and wound/status overlays
##     (`&"none"`, `&"wounded"`, `&"burning"`, `&"sanctified"`, `&"webbed"`).

const S_WORLD := 1.0 / 16.0
const S_MED := 1.0 / 32.0
const S_DRAKE := 1.0 / 48.0

var pal: MonsterPalette
var _parts: Array[Dictionary] = []
var _v: VoxelVolume
var _lo := Vector3i.ZERO


func _init(palette: MonsterPalette = null) -> void:
	pal = palette if palette != null else MonsterPalette.new()


# ------------------------------------------------------------------ Public API

## Builds a complete articulated voxel rig dictionary for one of the 6 M5 Bestiary v1 species:
##   "wolf", "goblin_tribe", "skeleton", "giant_spider", "hearth_drake", "restless_ghost"
## Returns {"ok": false, "error": "..."} on unknown species.
func build(species_id: String, variant_seed: int = 1, status: StringName = &"none") -> Dictionary:
	_parts = []
	var vox_size := S_WORLD
	var hover_y := 0.0
	var plan_id := ""

	match species_id:
		"wolf":
			vox_size = S_MED
			plan_id = "quadruped_canid"
			_build_wolf(variant_seed)
		"goblin_tribe":
			vox_size = S_WORLD
			plan_id = "biped_barony"
			_build_goblin(variant_seed)
		"skeleton":
			vox_size = S_WORLD
			plan_id = "biped_barony"
			_build_skeleton(variant_seed)
		"giant_spider":
			vox_size = S_MED
			plan_id = "insectoid_8"
			_build_giant_spider(variant_seed)
		"hearth_drake":
			vox_size = S_DRAKE
			plan_id = "dragon_winged"
			_build_hearth_drake(variant_seed)
		"restless_ghost":
			vox_size = S_WORLD
			plan_id = "spirit"
			hover_y = 0.14
			_build_restless_ghost(variant_seed)
		_:
			return {"ok": false, "error": "unsupported_rig_species:" + species_id}

	if status != &"none":
		_apply_status_overlay(status, variant_seed)

	var parts_out: Array[Dictionary] = _parts.duplicate()
	var total_vox := 0
	var floating_total := 0
	var part_audits: Dictionary = {}
	for p: Dictionary in parts_out:
		var vol: VoxelVolume = p.vol
		var aud := audit_floating_voxels(vol)
		part_audits[String(p.name)] = aud
		total_vox += int(aud.total_voxels)
		floating_total += int(aud.floating_voxels)

	var rig := {
		"ok": true,
		"species_id": species_id,
		"body_plan": plan_id,
		"variant_seed": variant_seed,
		"status": String(status),
		"voxel_size": vox_size,
		"hover_y": hover_y,
		"parts": parts_out,
		"total_voxels": total_vox,
		"floating_voxels": floating_total,
		"part_audits": part_audits,
	}
	rig["bbox_m"] = compute_world_bbox(rig)
	rig["height_m"] = (rig["bbox_m"] as AABB).size.y + hover_y
	rig["hash"] = compute_rig_hash(rig)
	return rig


## Builds a reference human villager (SCALE.md: 13x26x8 @ 1/16m = 1.625m tall) for scale comparison.
func build_scale_villager() -> Dictionary:
	_parts = []
	_begin(&"body", &"", Vector3(6.5, 0.0, 4.0), Vector3i(0, 0, 0), Vector3i(13, 26, 8))
	_villager_body()
	var rig := {
		"ok": true,
		"species_id": "_scale_human",
		"body_plan": "biped_barony",
		"variant_seed": 0,
		"status": "none",
		"voxel_size": S_WORLD,
		"hover_y": 0.0,
		"parts": _parts.duplicate(),
	}
	rig["bbox_m"] = compute_world_bbox(rig)
	rig["height_m"] = (rig["bbox_m"] as AABB).size.y
	rig["hash"] = compute_rig_hash(rig)
	return rig


## Spawns a built rig into a 3D scene as an articulated Node3D pivot hierarchy.
## Returns null cleanly if given a failed or malformed rig dictionary.
static func spawn_rig(rig: Dictionary, parent: Node3D, mat: Material, glow_mat: Material, apply_idle_pose := true) -> Node3D:
	if not bool(rig.get("ok", false)) or not rig.has("parts") or typeof(rig.get("parts")) != TYPE_ARRAY:
		return null
	var root := Node3D.new()
	root.name = "Rig_%s_%d" % [String(rig.get("species_id", "unknown")), int(rig.get("variant_seed", 0))]
	if parent != null:
		parent.add_child(root)

	var vox_s: float = float(rig.get("voxel_size", S_WORLD))
	if not is_finite(vox_s) or vox_s <= 0.0:
		vox_s = S_WORLD
	var hover_y: float = float(rig.get("hover_y", 0.0))
	if not is_finite(hover_y):
		hover_y = 0.0
	var nodes: Dictionary = {}
	var pivots: Dictionary = {}

	# Compute ground offset so min solid y sits cleanly at y = 0 (+ hover_y).
	var bbox: AABB = rig.get("bbox_m", compute_world_bbox(rig))
	var min_y_m: float = bbox.position.y
	var cx_m: float = bbox.position.x + bbox.size.x * 0.5
	var cz_m: float = bbox.position.z + bbox.size.z * 0.5

	for p_var in rig.parts:
		if typeof(p_var) != TYPE_DICTIONARY:
			continue
		var p: Dictionary = p_var
		var vol: VoxelVolume = p.get("vol", null)
		if vol == null:
			continue
		var pname: StringName = p.get("name", &"part")
		var parent_name: StringName = p.get("parent", &"")
		var piv: Vector3 = p.get("pivot", Vector3.ZERO)
		var lo: Vector3i = p.get("lo", Vector3i.ZERO)

		var node := Node3D.new()
		node.name = String(pname)
		if parent_name == &"" or not nodes.has(parent_name):
			root.add_child(node)
			node.position = Vector3(piv.x * vox_s - cx_m, piv.y * vox_s - min_y_m + hover_y, piv.z * vox_s - cz_m)
		else:
			(nodes[parent_name] as Node3D).add_child(node)
			var ppiv: Vector3 = pivots[parent_name]
			node.position = (piv - ppiv) * vox_s

		nodes[pname] = node
		pivots[pname] = piv

		var vsz := vol.get_size()
		var mesh := vol.build_mesh(Vector2i.ZERO, Vector2i(vsz.x, vsz.z), vox_s, Vector3(lo) - piv)
		if mesh != null and mesh.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			for si in mesh.get_surface_count():
				var sname := mesh.surface_get_name(si)
				mi.set_surface_override_material(si, glow_mat if sname == "glow" else mat)
			node.add_child(mi)

	if apply_idle_pose:
		_apply_showcase_pose(String(rig.species_id), nodes)
	return root


static func _apply_showcase_pose(species_id: String, nodes: Dictionary) -> void:
	match species_id:
		"wolf":
			if nodes.has(&"head"):
				(nodes[&"head"] as Node3D).rotation = Vector3(-0.08, 0.14, 0.0)
			if nodes.has(&"jaw"):
				(nodes[&"jaw"] as Node3D).rotation = Vector3(0.18, 0.0, 0.0)
			if nodes.has(&"tail"):
				(nodes[&"tail"] as Node3D).rotation = Vector3(0.14, 0.10, 0.0)
		"goblin_tribe":
			if nodes.has(&"head"):
				(nodes[&"head"] as Node3D).rotation = Vector3(0.06, -0.10, 0.05)
			if nodes.has(&"arm_r"):
				(nodes[&"arm_r"] as Node3D).rotation = Vector3(-0.32, 0.0, -0.10)
			if nodes.has(&"arm_l"):
				(nodes[&"arm_l"] as Node3D).rotation = Vector3(0.15, 0.0, 0.12)
		"skeleton":
			if nodes.has(&"head"):
				(nodes[&"head"] as Node3D).rotation = Vector3(0.08, 0.15, 0.07)
			if nodes.has(&"arm_r"):
				(nodes[&"arm_r"] as Node3D).rotation = Vector3(-0.35, 0.0, -0.08)
			if nodes.has(&"arm_l"):
				(nodes[&"arm_l"] as Node3D).rotation = Vector3(-0.12, 0.18, 0.10)
		"giant_spider":
			if nodes.has(&"abdomen"):
				(nodes[&"abdomen"] as Node3D).rotation = Vector3(0.06, 0.0, 0.0)
		"hearth_drake":
			if nodes.has(&"neck"):
				(nodes[&"neck"] as Node3D).rotation = Vector3(-0.10, 0.08, 0.0)
			if nodes.has(&"jaw"):
				(nodes[&"jaw"] as Node3D).rotation = Vector3(0.22, 0.0, 0.0)
			if nodes.has(&"wing_l"):
				(nodes[&"wing_l"] as Node3D).rotation = Vector3(0.0, 0.0, 0.16)
			if nodes.has(&"wing_r"):
				(nodes[&"wing_r"] as Node3D).rotation = Vector3(0.0, 0.0, -0.16)
		"restless_ghost":
			if nodes.has(&"head"):
				(nodes[&"head"] as Node3D).rotation = Vector3(0.12, 0.0, -0.08)
			if nodes.has(&"arm_r"):
				(nodes[&"arm_r"] as Node3D).rotation = Vector3(-0.55, -0.12, 0.0)
			if nodes.has(&"arm_l"):
				(nodes[&"arm_l"] as Node3D).rotation = Vector3(-0.35, 0.15, 0.14)


# ------------------------------------------------------------------ Audits & Hashing

## Strict 6-connected BFS floating-voxel detector on a single part's VoxelVolume.
## Any solid voxel disconnected from the primary 6-connected component counts as a floating voxel.
static func audit_floating_voxels(vol: VoxelVolume) -> Dictionary:
	if vol == null:
		return {"total_voxels": 0, "component_count": 0, "largest_component": 0, "floating_voxels": 0}
	var sz := vol.get_size()
	var w := sz.x
	var h := sz.y
	var d := sz.z
	var total := w * h * d
	if w <= 0 or h <= 0 or d <= 0 or total <= 0:
		return {"total_voxels": 0, "component_count": 0, "largest_component": 0, "floating_voxels": 0}
	var data := vol.get_data()
	if data.size() < total:
		return {"total_voxels": 0, "component_count": 0, "largest_component": 0, "floating_voxels": 0}
	var visited := PackedByteArray()
	visited.resize(total)
	visited.fill(0)

	var solid_count := 0
	var comp_count := 0
	var largest := 0
	var queue := PackedInt32Array()

	for idx in total:
		if data[idx] == 0:
			continue
		solid_count += 1
		if visited[idx] != 0:
			continue
		comp_count += 1
		visited[idx] = 1
		queue.clear()
		queue.append(idx)
		var head_i := 0
		while head_i < queue.size():
			var cur := queue[head_i]
			head_i += 1
			var x := cur % w
			var rem := cur / w
			var z := rem % d
			var y := rem / d
			# 6 face neighbours (index layout: x + w * (z + d * y))
			if x > 0:
				var ni := cur - 1
				if data[ni] != 0 and visited[ni] == 0:
					visited[ni] = 1
					queue.append(ni)
			if x + 1 < w:
				var ni := cur + 1
				if data[ni] != 0 and visited[ni] == 0:
					visited[ni] = 1
					queue.append(ni)
			if z > 0:
				var ni := cur - w
				if data[ni] != 0 and visited[ni] == 0:
					visited[ni] = 1
					queue.append(ni)
			if z + 1 < d:
				var ni := cur + w
				if data[ni] != 0 and visited[ni] == 0:
					visited[ni] = 1
					queue.append(ni)
			if y > 0:
				var ni := cur - w * d
				if data[ni] != 0 and visited[ni] == 0:
					visited[ni] = 1
					queue.append(ni)
			if y + 1 < h:
				var ni := cur + w * d
				if data[ni] != 0 and visited[ni] == 0:
					visited[ni] = 1
					queue.append(ni)
		if queue.size() > largest:
			largest = queue.size()

	return {
		"total_voxels": solid_count,
		"component_count": comp_count,
		"largest_component": largest,
		"floating_voxels": solid_count - largest,
	}


static func compute_world_bbox(rig: Dictionary) -> AABB:
	if not rig.has("parts") or typeof(rig.get("parts")) != TYPE_ARRAY:
		return AABB()
	var vox_s: float = float(rig.get("voxel_size", S_WORLD))
	if not is_finite(vox_s) or vox_s <= 0.0:
		vox_s = S_WORLD
	var has_any := false
	var lo_v := Vector3(1e9, 1e9, 1e9)
	var hi_v := Vector3(-1e9, -1e9, -1e9)
	for p_var in rig.parts:
		if typeof(p_var) != TYPE_DICTIONARY:
			continue
		var p: Dictionary = p_var
		var vol: VoxelVolume = p.get("vol", null)
		if vol == null:
			continue
		var sz := vol.get_size()
		var off := Vector3(p.get("lo", Vector3i.ZERO) as Vector3i)
		var data := vol.get_data()
		var w := sz.x
		var d := sz.z
		for y in sz.y:
			var yoff := y * d * w
			for z in d:
				var zoff := yoff + z * w
				for x in w:
					if data[zoff + x] == 0:
						continue
					var px := (off.x + float(x)) * vox_s
					var py := (off.y + float(y)) * vox_s
					var pz := (off.z + float(z)) * vox_s
					if not has_any:
						has_any = true
						lo_v = Vector3(px, py, pz)
						hi_v = Vector3(px + vox_s, py + vox_s, pz + vox_s)
					else:
						lo_v.x = minf(lo_v.x, px)
						lo_v.y = minf(lo_v.y, py)
						lo_v.z = minf(lo_v.z, pz)
						hi_v.x = maxf(hi_v.x, px + vox_s)
						hi_v.y = maxf(hi_v.y, py + vox_s)
						hi_v.z = maxf(hi_v.z, pz + vox_s)
	if not has_any:
		return AABB()
	return AABB(lo_v, hi_v - lo_v)


static func compute_rig_hash(rig: Dictionary) -> int:
	var h: int = -3750763034362895579 # FNV-1a 64-bit offset basis (0xcbf29ce484222325 signed)
	h = _fnv_str(h, String(rig.get("species_id", "")))
	h = _fnv_int(h, int(round(float(rig.get("voxel_size", S_WORLD)) * 1000000.0)))
	if not rig.has("parts") or typeof(rig.get("parts")) != TYPE_ARRAY:
		return h
	for p_var in rig.parts:
		if typeof(p_var) != TYPE_DICTIONARY:
			continue
		var p: Dictionary = p_var
		var vol: VoxelVolume = p.get("vol", null)
		if vol == null:
			continue
		h = _fnv_str(h, String(p.get("name", "")))
		h = _fnv_str(h, String(p.get("parent", "")))
		var lo: Vector3i = p.get("lo", Vector3i.ZERO)
		var sz: Vector3i = p.get("size", vol.get_size())
		h = _fnv_int(h, lo.x)
		h = _fnv_int(h, lo.y)
		h = _fnv_int(h, lo.z)
		h = _fnv_int(h, sz.x)
		h = _fnv_int(h, sz.y)
		h = _fnv_int(h, sz.z)
		var data := vol.get_data()
		for b: int in data:
			h = (h ^ b) * 1099511628211
	return h


static func _fnv_int(h: int, v: int) -> int:
	return (h ^ (v & 0xffffffff)) * 1099511628211


static func _fnv_str(h: int, s: String) -> int:
	for b: int in s.to_utf8_buffer():
		h = (h ^ b) * 1099511628211
	return h


# ------------------------------------------------------------------ Shared Voxel Ops

func _begin(part_name: StringName, parent_name: StringName, pivot: Vector3, lo: Vector3i, size: Vector3i) -> void:
	_v = VoxelVolume.new()
	_v.create(size)
	pal.apply_to(_v)
	_lo = lo
	_parts.append({
		"name": part_name,
		"parent": parent_name,
		"pivot": pivot,
		"lo": lo,
		"size": size,
		"vol": _v,
	})


func _px(x: int, y: int, z: int, gname: StringName, shade: int) -> void:
	var p := Vector3i(x, y, z) - _lo
	var s := _v.get_size()
	if p.x >= 0 and p.y >= 0 and p.z >= 0 and p.x < s.x and p.y < s.y and p.z < s.z:
		_v.set_voxel(p.x, p.y, p.z, pal.voxel_id(gname, shade))


func _clear_px(x: int, y: int, z: int) -> void:
	var p := Vector3i(x, y, z) - _lo
	var s := _v.get_size()
	if p.x >= 0 and p.y >= 0 and p.z >= 0 and p.x < s.x and p.y < s.y and p.z < s.z:
		_v.set_voxel(p.x, p.y, p.z, 0)


func _get_px(x: int, y: int, z: int) -> int:
	var p := Vector3i(x, y, z) - _lo
	var s := _v.get_size()
	if p.x >= 0 and p.y >= 0 and p.z >= 0 and p.x < s.x and p.y < s.y and p.z < s.z:
		return _v.get_voxel(p.x, p.y, p.z)
	return 0


func _loft(prof: Array, cx: float, gname: StringName, paint := Callable()) -> void:
	var z0: float = float(prof[0][0])
	var z1: float = float(prof[prof.size() - 1][0])
	for z in range(floori(z0), ceili(z1)):
		var zc := float(z) + 0.5
		if zc < z0 or zc > z1:
			continue
		var k := 0
		while k < prof.size() - 2 and zc > float(prof[k + 1][0]):
			k += 1
		var a: Array = prof[k]
		var b: Array = prof[k + 1]
		var t := clampf((zc - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.001), 0.0, 1.0)
		var cy := lerpf(float(a[1]), float(b[1]), t)
		var rx := lerpf(float(a[2]), float(b[2]), t)
		var ry := lerpf(float(a[3]), float(b[3]), t)
		var slope: float = ((float(b[2]) - float(a[2])) + (float(b[3]) - float(a[3]))) * 0.5 / maxf(float(b[0]) - float(a[0]), 0.001)
		for y in range(floori(cy - ry), ceili(cy + ry) + 1):
			for x in range(floori(cx - rx), ceili(cx + rx) + 1):
				var nx := (float(x) + 0.5 - cx) / maxf(rx, 0.01)
				var ny := (float(y) + 0.5 - cy) / maxf(ry, 0.01)
				var d := nx * nx + ny * ny
				if d > 1.0:
					continue
				var n := Vector3(nx, ny, -slope * 1.5 * sqrt(d))
				if zc - z0 < 1.0:
					n.z -= 1.0
				elif z1 - zc < 1.0:
					n.z += 1.0
				var g := gname
				var s := pal.shade_index(n, gname)
				if paint.is_valid():
					var o: Array = paint.call(x, y, z, n)
					if not o.is_empty():
						g = o[0]
						s = o[1]
				_px(x, y, z, g, s)


func _ell(c: Vector3, r: Vector3, gname: StringName, paint := Callable()) -> void:
	for y in range(floori(c.y - r.y), ceili(c.y + r.y) + 1):
		for z in range(floori(c.z - r.z), ceili(c.z + r.z) + 1):
			for x in range(floori(c.x - r.x), ceili(c.x + r.x) + 1):
				var n := Vector3(
					(float(x) + 0.5 - c.x) / maxf(r.x, 0.01),
					(float(y) + 0.5 - c.y) / maxf(r.y, 0.01),
					(float(z) + 0.5 - c.z) / maxf(r.z, 0.01)
				)
				if n.length() > 1.0:
					continue
				var g := gname
				var s := pal.shade_index(n, gname)
				if paint.is_valid():
					var o: Array = paint.call(x, y, z, n)
					if not o.is_empty():
						g = o[0]
						s = o[1]
				_px(x, y, z, g, s)


## Solid 6-connected capsule tube from a to b. Minimum radius 0.92 guarantees face-connected voxels along any diagonal.
func _tube(a: Vector3, b: Vector3, ra: float, rb: float, gname: StringName, flat_shade := -1) -> void:
	ra = maxf(ra, 0.92)
	rb = maxf(rb, 0.92)
	var r := maxf(ra, rb) + 1.0
	var ab := b - a
	var ab2 := maxf(ab.length_squared(), 0.0001)
	for y in range(floori(minf(a.y, b.y) - r), ceili(maxf(a.y, b.y) + r) + 1):
		for z in range(floori(minf(a.z, b.z) - r), ceili(maxf(a.z, b.z) + r) + 1):
			for x in range(floori(minf(a.x, b.x) - r), ceili(maxf(a.x, b.x) + r) + 1):
				var p := Vector3(float(x) + 0.5, float(y) + 0.5, float(z) + 0.5)
				var t := clampf((p - a).dot(ab) / ab2, 0.0, 1.0)
				var q := a + ab * t
				if p.distance_to(q) <= lerpf(ra, rb, t):
					var s := flat_shade if flat_shade >= 0 else pal.shade_index(p - q, gname)
					_px(x, y, z, gname, s)


## Thick 6-connected plate hinged along z through `hinge`, tilted by `ang` on `side` (-1/+1).
func _plate(hinge: Vector3, side: int, ang: float, half_thick: float, inside: Callable) -> void:
	var d := Vector3(float(side) * cos(ang), sin(ang), 0.0)
	var nrm := Vector3(-float(side) * sin(ang), cos(ang), 0.0)
	var s := _v.get_size()
	for y in s.y:
		for z in s.z:
			for x in s.x:
				var p := Vector3(float(x + _lo.x) + 0.5, float(y + _lo.y) + 0.5, float(z + _lo.z) + 0.5) - hinge
				if absf(p.dot(nrm)) > half_thick:
					continue
				var u := p.dot(d)
				if u < -0.2:
					continue
				var o: Array = inside.call(u, p.z)
				if not o.is_empty():
					_px(x + _lo.x, y + _lo.y, z + _lo.z, o[0], o[1])


static func _in_poly(p: Vector2, poly: PackedVector2Array) -> bool:
	var inside := false
	var j := poly.size() - 1
	for i in poly.size():
		if (poly[i].y > p.y) != (poly[j].y > p.y) and p.x < (poly[j].x - poly[i].x) * (p.y - poly[i].y) / (poly[j].y - poly[i].y) + poly[i].x:
			inside = not inside
		j = i
	return inside


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


# ------------------------------------------------------------------ 1. WOLF (`quadruped_canid`)

func _build_wolf(seed: int) -> void:
	# Grid at 1/32m (~0.78m tall, ~1.28m long, ~0.50m wide). Two-tone wolfgrey back + wolfcream chest/belly.
	var has_grey_muzzle := (posmod(seed, 3) == 1)
	var has_scar := (posmod(seed, 2) == 0)
	var dark_coat := (posmod(seed, 4) == 2)
	var coat_shift := 1 if dark_coat else 0

	var fur := func(x: int, y: int, z: int, n: Vector3) -> Array:
		if n.y < -0.35:
			return [&"wolfcream", 1 if n.y < -0.7 else 0]
		if z > 20 and n.y < 0.15:
			return [&"wolfcream", 0 if n.z > 0.2 else 1] # shaggy wolf ruff around chest
		var s := pal.shade_index(n, &"wolfgrey") + coat_shift
		if n.y > 0.65 and absf(n.x) < 0.4:
			s += 1 # dark dorsal saddle stripe
		if VoxelVolume.hash3(x + seed * 7, y * 3, z * 5) < 0.16:
			s += 1
		if has_scar and y >= 12 and y <= 14 and x >= 9 and z >= 14 and z <= 17:
			return [&"stain", 0]
		return [&"wolfgrey", mini(s, 4)]

	# Body (lofted deep-chested barrel + tucked waist + haunches + hackle ridge)
	_begin(&"body", &"", Vector3(8.0, 12.0, 15.0), Vector3i(0, 5, 1), Vector3i(16, 15, 27))
	_loft([
		[2.0, 11.5, 2.2, 2.2],
		[5.5, 12.2, 4.4, 4.2],
		[10.0, 11.8, 3.9, 3.8],
		[15.0, 12.2, 4.5, 4.8],
		[20.5, 13.0, 5.2, 5.4],
		[24.5, 13.5, 4.3, 4.6],
		[27.0, 14.2, 3.2, 3.4],
	], 8.0, &"wolfgrey", fur)
	# Hackles ridge along shoulders (P3 hostile tell from bodies.json)
	for z in range(17, 25):
		var hy := 18 if z >= 19 and z <= 23 else 17
		_px(7, hy, z, &"wolfgrey", 3)
		_px(8, hy, z, &"wolfgrey", 3)

	# Head (big Barony-readable canine skull + long muzzle + pointed ears + amber eyes)
	_begin(&"head", &"body", Vector3(8.0, 15.0, 25.5), Vector3i(2, 11, 23), Vector3i(12, 13, 16))
	var head_paint := func(x: int, y: int, z: int, n: Vector3) -> Array:
		if z >= 32 and (n.y < 0.1 or has_grey_muzzle):
			return [&"wolfcream", 0 if n.y > -0.2 else 1]
		var s := pal.shade_index(n, &"wolfgrey") + coat_shift
		if VoxelVolume.hash3(x + seed * 11, y, z) < 0.12:
			s += 1
		return [&"wolfgrey", mini(s, 4)]
	_ell(Vector3(8.0, 16.0, 28.0), Vector3(4.2, 3.9, 4.2), &"wolfgrey", head_paint)
	_loft([
		[29.5, 15.6, 3.2, 2.8],
		[32.5, 15.0, 2.5, 2.2],
		[36.0, 14.7, 1.8, 1.6],
		[37.8, 14.6, 1.3, 1.2],
	], 8.0, &"wolfgrey", head_paint)
	# Wet black nose (seated cleanly at muzzle tip z = 37)
	_px(7, 15, 37, &"dark", 0)
	_px(8, 15, 37, &"dark", 0)
	_px(7, 14, 37, &"dark", 0)
	_px(8, 14, 37, &"dark", 0)
	# Glowing amber wolf eyes seated cleanly in brow/cheeks
	for side: int in [-1, 1]:
		var ex := 8 + side * 2 - (1 if side < 0 else 0)
		_px(ex, 17, 31, &"gobeye", 0)
		_px(ex, 18, 30, &"wolfgrey", 4)
		_px(ex + side, 17, 30, &"wolfgrey", 4)
		# Pointed wolf ears (solid 6-connected tapered tubes)
		var ear_tip_y := 22.5 if (side > 0 or posmod(seed, 3) != 2) else 21.0 # variant notched ear
		_tube(Vector3(8.0 + float(side) * 2.6, 18.6, 26.8), Vector3(8.0 + float(side) * 3.8, ear_tip_y, 26.0), 1.4, 0.92, &"wolfgrey")
		_px(int(8.0 + float(side) * 2.8), 20, 27, &"wolfcream", 1)

	# Articulated lower jaw with white fangs seated cleanly on jaw rim
	_begin(&"jaw", &"head", Vector3(8.0, 13.5, 30.0), Vector3i(5, 11, 29), Vector3i(6, 4, 9))
	_loft([
		[29.5, 13.0, 2.2, 1.2],
		[33.0, 12.6, 1.8, 1.0],
		[36.5, 12.5, 1.3, 0.9],
	], 8.0, &"wolfcream")
	_px(6, 13, 33, &"white", 0)
	_px(9, 13, 33, &"white", 0)
	_px(7, 13, 35, &"white", 0)
	_px(8, 13, 35, &"white", 0)
	_px(7, 13, 32, &"pink", 1)
	_px(8, 13, 32, &"pink", 1)

	# 4 articulated wolf legs grounded at y = 0
	var legs := [
		{name = &"leg_fl", sx = -1.0, z = 21.0, kz = 22.0, pz = 22.5},
		{name = &"leg_fr", sx = 1.0, z = 21.0, kz = 22.0, pz = 22.5},
		{name = &"leg_bl", sx = -1.0, z = 6.5, kz = 4.5, pz = 6.5},
		{name = &"leg_br", sx = 1.0, z = 6.5, kz = 4.5, pz = 6.5},
	]
	for lg: Dictionary in legs:
		var sx: float = float(lg.sx)
		var hx := 8.0 + sx * 3.2
		var hz: float = float(lg.z)
		var lo_x := 1 if sx < 0.0 else 8
		var lo_z := int(minf(hz, float(lg.kz))) - 3
		_begin(lg.name, &"body", Vector3(hx, 10.5, hz), Vector3i(lo_x, 0, lo_z), Vector3i(7, 13, 10))
		_tube(Vector3(hx, 10.5, hz), Vector3(hx + sx * 0.2, 5.5, float(lg.kz)), 1.7, 1.2, &"wolfgrey")
		_tube(Vector3(hx + sx * 0.2, 5.5, float(lg.kz)), Vector3(hx + sx * 0.2, 1.2, float(lg.pz)), 1.2, 1.0, &"wolfcream")
		_ell(Vector3(hx + sx * 0.2, 1.0, float(lg.pz) + 1.0), Vector3(1.5, 1.0, 2.1), &"wolfcream")

	# Bushy tail
	_begin(&"tail", &"body", Vector3(8.0, 12.2, 3.0), Vector3i(4, 6, -9), Vector3i(8, 10, 13))
	_loft([
		[-8.5, 8.2, 1.1, 1.1],
		[-6.0, 9.2, 2.2, 2.3],
		[-3.0, 10.6, 2.4, 2.5],
		[0.5, 11.8, 2.1, 2.2],
		[3.2, 12.2, 1.6, 1.7],
	], 8.0, &"wolfgrey", func(_x: int, _y: int, z: int, n: Vector3) -> Array:
		if z < -5:
			return [&"wolfgrey", 4]
		if n.y < -0.35:
			return [&"wolfcream", 1]
		return []
	)


# ------------------------------------------------------------------ 2. GOBLIN TRIBE (`biped_barony`, goblin proportions)

func _build_goblin(seed: int) -> void:
	# 1/16m world grain, ~19-20 vox tall (~1.25m), huge ears + hooked nose + glowing yellow eyes + lit Underdeep torch!
	var tunic_grp := &"damask" if (posmod(seed, 2) == 0) else &"rag"
	var ear_notch_l := (posmod(seed, 3) != 0)

	# Body (hunched goblin torso in ragged tunic + rope belt + stolen gold spoon trinket)
	_begin(&"body", &"", Vector3(7.0, 6.0, 5.0), Vector3i(1, 5, 1), Vector3i(12, 10, 9))
	_ell(Vector3(7.0, 9.2, 5.2), Vector3(4.5, 4.0, 3.2), tunic_grp, func(x: int, y: int, z: int, n: Vector3) -> Array:
		if y == 7:
			return [&"rope", 0 if n.z > 0.0 else 1]
		if y == 6 and x == 9 and z >= 7:
			return [&"gold", 1] # stolen trinket on belt
		var s := pal.shade_index(n, tunic_grp)
		if VoxelVolume.hash3(x + seed * 5, y, z) < 0.14:
			s = mini(s + 1, 3)
		return [tunic_grp, s]
	)
	# Hunched collar + green neck stub
	_tube(Vector3(7.0, 11.5, 5.5), Vector3(7.0, 13.8, 6.2), 1.8, 1.4, &"goblin")

	# Head (iconic Barony oversized goblin head: ~40% height share, huge leaf ears, hooked nose, yellow eyes, 1 fang)
	_begin(&"head", &"body", Vector3(7.0, 13.5, 6.0), Vector3i(-4, 12, 1), Vector3i(22, 10, 12))
	_ell(Vector3(7.0, 16.5, 6.0), Vector3(4.2, 3.8, 3.8), &"goblin", func(x: int, y: int, z: int, n: Vector3) -> Array:
		var s := pal.shade_index(n, &"goblin")
		if VoxelVolume.hash3(x + seed * 13, y, z) < 0.10:
			s = mini(s + 1, 3) # warty skin
		return [&"goblin", s]
	)
	# Wide jaw
	_ell(Vector3(7.0, 14.3, 7.0), Vector3(3.3, 1.9, 2.7), &"goblin")
	# Long sweeping pointed goblin ears
	for side: int in [-1, 1]:
		var ex1 := 7.0 + float(side) * 9.8
		var ey1 := 18.8 if (side > 0 or not ear_notch_l) else 17.8
		_tube(Vector3(7.0 + float(side) * 3.5, 16.6, 5.8), Vector3(ex1, ey1, 4.4), 1.5, 0.92, &"goblin")
		# Dark inner ear crease
		_px(int(7.0 + float(side) * 6.0), 17, 6, &"goblin", 3)
	# Yellow glowing goblin eyes under heavy dark brow
	for side: int in [-1, 1]:
		var ex := 7 + side * 2 - (1 if side < 0 else 0)
		_px(ex, 17, 9, &"gobeye", 0)
		_px(ex, 18, 9, &"goblin", 3)
		_px(ex + side, 18, 9, &"goblin", 3)
	# Hooked goblin nose projecting forward
	_tube(Vector3(7.0, 16.4, 9.2), Vector3(7.0, 15.2, 11.2), 1.0, 0.92, &"goblin")
	# Grinning scowl + iconic white fang over lip
	for x in range(5, 10):
		_px(x, 14, 9, &"dark", 0)
	_px(5, 15, 9, &"bone", 0) # one fang over the lip!
	# Scrappy leather cap / tuft on top
	if posmod(seed, 2) == 1:
		_ell(Vector3(7.0, 19.6, 5.2), Vector3(3.4, 1.4, 3.0), &"leather")

	# Legs (bandy legs with ragged wraps & bare green feet grounded at y = 0)
	for side: int in [-1, 1]:
		var lx := 7.0 + float(side) * 2.3
		var pname := &"leg_l" if side < 0 else &"leg_r"
		_begin(pname, &"body", Vector3(lx, 6.0, 5.0), Vector3i(int(lx) - 2, 0, 2), Vector3i(5, 8, 7))
		_tube(Vector3(lx, 6.2, 5.0), Vector3(lx + float(side) * 0.4, 1.2, 5.2), 1.4, 1.1, &"rag")
		_ell(Vector3(lx + float(side) * 0.4, 1.0, 6.4), Vector3(1.3, 1.0, 2.0), &"goblin")

	# Left arm (wiry green arm holding rusty dagger/buckler)
	_begin(&"arm_l", &"body", Vector3(2.4, 11.2, 5.2), Vector3i(-2, 4, 2), Vector3i(6, 9, 9))
	_tube(Vector3(2.4, 11.2, 5.2), Vector3(1.2, 7.0, 6.6), 1.25, 1.05, &"goblin")
	_tube(Vector3(1.2, 7.0, 6.6), Vector3(1.4, 6.8, 9.8), 0.95, 0.92, &"iron") # crude dagger

	# Right arm (wiry green arm raising a blazing Underdeep torch — carries_light hook!)
	_begin(&"arm_r", &"body", Vector3(11.6, 11.2, 5.2), Vector3i(10, 6, 3), Vector3i(6, 14, 10))
	_tube(Vector3(11.6, 11.2, 5.2), Vector3(12.6, 8.8, 7.8), 1.25, 1.05, &"goblin")
	# Torch shaft, oil-rag head, glowing ember flame tip
	_tube(Vector3(12.6, 7.6, 8.4), Vector3(12.6, 15.2, 9.6), 0.95, 1.05, &"wood")
	_ell(Vector3(12.6, 15.8, 9.8), Vector3(1.4, 1.4, 1.4), &"rag")
	_ell(Vector3(12.6, 17.6, 9.8), Vector3(1.3, 1.8, 1.3), &"ember")
	_px(12, 18, 9, &"magmaglow", 0)


# ------------------------------------------------------------------ 3. SKELETON (`biped_barony`, SkeletonBuilder standing)

func _build_skeleton(seed: int) -> void:
	# 1/16m world grain, exact 26 vox (1.625m) human height! Distinct separate ribcage arcs, skull sockets, rusted sword.
	# Body: spine + 5 open rib arcs meeting sternum + collarbones + pelvis + tattered crypt rag
	_begin(&"body", &"", Vector3(8.0, 10.0, 5.0), Vector3i(2, 8, 1), Vector3i(13, 12, 9))
	# Spine column
	_tube(Vector3(8.0, 9.5, 3.8), Vector3(8.0, 19.0, 4.2), 1.05, 0.95, &"bone")
	# Pelvis bowl
	_ell(Vector3(8.0, 10.2, 4.8), Vector3(3.4, 1.5, 2.3), &"bone")
	# Tattered crypt rag hanging from waist
	for x in range(6, 11):
		for y in range(8, 11):
			if VoxelVolume.hash3(x + seed * 3, y, 7) > 0.25 or y >= 9:
				_px(x, y, 7, &"rag", 1 if y == 9 else 2)
				_px(x, y, 2, &"rag", 2)
	# Sternum (breastbone) in front
	_tube(Vector3(8.0, 13.0, 7.0), Vector3(8.0, 17.8, 7.0), 0.95, 0.95, &"bone")
	# 3 bold visible rib hoops wrapping spine -> sternum with crisp daylight gaps between them!
	for ry_i: int in [13, 15, 17]:
		var rw := 3.8 if ry_i == 15 else 3.3
		for a in range(0, 17):
			var ang := float(a) / 16.0 * PI
			for side: int in [-1, 1]:
				var rx := int(round(8.0 + float(side) * sin(ang) * rw))
				var rz := int(round(5.4 - cos(ang) * 1.9))
				_px(rx, ry_i, rz, &"bone", 0 if sin(ang) > 0.5 else 1)
				# Ensure 6-connectivity around curve
				_px(rx, ry_i, clampi(rz + (1 if cos(ang) > 0.0 else -1), 3, 7), &"bone", 1)
	# Collarbones across shoulders
	_tube(Vector3(3.5, 18.0, 5.0), Vector3(12.5, 18.0, 5.0), 1.0, 1.0, &"bone")

	# Skull head (domed cranium, deep black sockets, nasal cavity, teeth row, brow crack)
	_begin(&"head", &"body", Vector3(8.0, 18.8, 5.0), Vector3i(4, 18, 1), Vector3i(9, 9, 9))
	_ell(Vector3(8.0, 23.2, 5.2), Vector3(3.5, 3.2, 3.6), &"bone", func(x: int, y: int, z: int, n: Vector3) -> Array:
		var s := pal.shade_index(n, &"bone")
		if VoxelVolume.hash3(x + seed * 19, y, z) < 0.14:
			s = mini(s + 1, 3)
		return [&"bone", s]
	)
	_ell(Vector3(8.0, 20.4, 6.4), Vector3(2.4, 1.7, 2.2), &"bone")
	# Deep black eye sockets & nasal hole
	_px(6, 22, 8, &"black", 2)
	_px(6, 23, 8, &"black", 1)
	_px(9, 22, 8, &"black", 2)
	_px(9, 23, 8, &"black", 1)
	_px(7, 21, 8, &"black", 2)
	_px(8, 21, 8, &"black", 2)
	# Teeth row
	for x in range(6, 10):
		_px(x, 19, 8, &"bone", 0 if x % 2 == 0 else 2)
		_px(x, 20, 8, &"bone", 0)
	# Age crack across brow (only over existing skull surface voxels)
	if posmod(seed, 2) == 1:
		if _get_px(9, 25, 7) != 0:
			_px(9, 25, 7, &"black", 0)
		if _get_px(10, 24, 7) != 0:
			_px(10, 24, 7, &"black", 0)

	# Bony legs with knobbed knees grounded at y = 0
	for side: int in [-1, 1]:
		var lx := 8.0 + float(side) * 2.2
		var pname := &"leg_l" if side < 0 else &"leg_r"
		_begin(pname, &"body", Vector3(lx, 10.0, 4.8), Vector3i(int(lx) - 2, 0, 2), Vector3i(5, 11, 7))
		_tube(Vector3(lx, 10.0, 4.8), Vector3(lx, 5.2, 5.0), 1.0, 0.95, &"bone")
		_ell(Vector3(lx, 5.2, 5.1), Vector3(1.3, 1.1, 1.2), &"bone") # knee knob
		_tube(Vector3(lx, 5.2, 5.0), Vector3(lx, 1.0, 4.8), 0.95, 0.95, &"bone")
		_ell(Vector3(lx, 0.9, 6.0), Vector3(1.2, 0.9, 2.0), &"bone") # bony foot

	# Left arm + cracked wooden/iron crypt shield
	_begin(&"arm_l", &"body", Vector3(3.2, 17.6, 5.0), Vector3i(-1, 8, 2), Vector3i(6, 11, 10))
	_tube(Vector3(3.2, 17.6, 5.0), Vector3(2.2, 13.0, 5.5), 0.95, 0.92, &"bone")
	_tube(Vector3(2.2, 13.0, 5.5), Vector3(1.8, 11.4, 8.2), 0.92, 0.92, &"bone")
	_ell(Vector3(1.2, 11.8, 8.8), Vector3(1.1, 3.2, 2.8), &"plank") # wooden shield
	_px(0, 12, 9, &"rust", 0)
	_px(0, 11, 9, &"rust", 1)

	# Right arm + notched rusted iron sword
	_begin(&"arm_r", &"body", Vector3(12.8, 17.6, 5.0), Vector3i(11, 10, 3), Vector3i(5, 14, 14))
	_tube(Vector3(12.8, 17.6, 5.0), Vector3(13.4, 13.4, 6.2), 0.95, 0.92, &"bone")
	_tube(Vector3(13.4, 13.4, 6.2), Vector3(13.4, 12.6, 9.0), 0.92, 0.92, &"bone")
	# Hilt + crossguard + rusted blade
	_tube(Vector3(13.4, 12.0, 9.4), Vector3(13.4, 14.2, 9.4), 0.92, 0.92, &"leather")
	_tube(Vector3(12.0, 13.2, 9.6), Vector3(14.8, 13.2, 9.6), 0.92, 0.92, &"rust")
	_tube(Vector3(13.4, 13.6, 10.2), Vector3(13.4, 21.8, 14.2), 0.95, 0.92, &"rust")


# ------------------------------------------------------------------ 4. GIANT SPIDER (`insectoid_8`)

func _build_giant_spider(seed: int) -> void:
	# 1/32m grain, CritterModels.spider anatomy: big chevron abdomen + cephalothorax + 6 glowing red eyes + 8 banded high-kneed legs!
	var mark_period := 4 if (posmod(seed, 2) == 0) else 5

	# Cephalothorax + fangs + glowing crimson eye cluster + pedipalps
	_begin(&"cephalo", &"", Vector3(0.5, 7.5, 4.0), Vector3i(-6, 2, -3), Vector3i(13, 10, 16))
	_loft([
		[-2.2, 7.2, 1.8, 1.8],
		[-0.5, 7.4, 3.6, 2.8],
		[2.0, 7.6, 4.4, 3.4],
		[5.5, 7.4, 4.2, 3.2],
		[8.0, 7.0, 3.2, 2.5],
		[9.4, 6.6, 2.2, 1.8],
	], 0.5, &"spider")
	# 6 glowing crimson eyes seated directly on the cephalothorax front face (spidereye glow group)
	for e: Array in [[-1, 7, 8, 0], [2, 7, 8, 0], [-2, 8, 7, 1], [3, 8, 7, 1], [0, 8, 8, 0], [1, 8, 8, 0]]:
		_px(e[0], e[1], e[2], &"spidereye", e[3])
	# Curved crimson-tipped fangs & palps
	for side: int in [-1, 1]:
		var sx := float(side)
		_tube(Vector3(0.5 + sx * 1.3, 6.0, 8.8), Vector3(0.5 + sx * 1.1, 3.6, 10.2), 1.0, 0.92, &"spidereye", 1)
		_tube(Vector3(0.5 + sx * 2.4, 6.2, 8.2), Vector3(0.5 + sx * 4.0, 5.4, 11.2), 0.95, 0.92, &"chitin")

	# Bulbous chevron-marked abdomen + silk spinnerets
	_begin(&"abdomen", &"cephalo", Vector3(0.5, 8.0, -2.0), Vector3i(-8, 2, -21), Vector3i(17, 15, 21))
	var marks := func(x: int, _y: int, z: int, n: Vector3) -> Array:
		if n.y > 0.38 and (posmod(z + absi(x) + seed, mark_period) == 0 or (x == 0 and posmod(z, 2) == 0)):
			return [&"spidermark", 0 if n.y > 0.72 else 1]
		return []
	_loft([
		[-18.5, 8.8, 2.4, 2.4],
		[-16.0, 9.2, 5.6, 5.2],
		[-11.5, 9.8, 7.2, 6.4],
		[-7.0, 9.4, 6.6, 5.8],
		[-3.5, 8.4, 4.5, 4.0],
		[-1.5, 7.6, 2.4, 2.2],
	], 0.5, &"spider", marks)
	# Pale silk spinnerets at rear tip (MatterSim mon_web tell)
	_tube(Vector3(-0.6, 8.2, -18.2), Vector3(-1.0, 8.0, -19.8), 0.95, 0.92, &"silk", 0)
	_tube(Vector3(1.6, 8.2, -18.2), Vector3(2.0, 8.0, -19.8), 0.95, 0.92, &"silk", 0)

	# 8 high-kneed articulated spider legs (4 left, 4 right) grounded at y = 0
	var rakes := [13.0, 4.5, -4.5, -13.5]
	var leg_idx := 0
	for side: int in [-1, 1]:
		var sx := float(side)
		for i in 4:
			leg_idx += 1
			var hz := 6.0 - float(i) * 2.2
			var rk: float = float(rakes[i])
			var hip := Vector3(0.5 + sx * 3.4, 7.4, hz)
			var knee := Vector3(0.5 + sx * 12.2, 16.5 + (1.0 if i % 2 == 0 else -0.5), hz + rk * 0.48)
			var mid := Vector3(0.5 + sx * 17.5, 8.0, hz + rk * 0.82)
			var foot := Vector3(0.5 + sx * 20.5, 1.0, hz + rk)
			var xmin := mini(floori(hip.x), floori(foot.x)) - 2
			var xmax := maxi(ceili(hip.x), ceili(foot.x)) + 2
			var zmin := mini(floori(hip.z), floori(foot.z)) - 2
			var zmax := maxi(ceili(hip.z), ceili(foot.z)) + 2
			_begin(StringName("leg_%d" % leg_idx), &"cephalo", hip, Vector3i(xmin, 0, zmin), Vector3i(xmax - xmin + 1, 20, zmax - zmin + 1))
			_tube(hip, knee, 1.25, 1.05, &"spider", 1)
			_ell(knee, Vector3(1.3, 1.3, 1.3), &"spidermark") # pale banded knee joint
			_tube(knee, mid, 1.05, 0.95, &"spider", 2)
			_tube(mid, foot, 0.95, 0.92, &"chitin", 0)


# ------------------------------------------------------------------ 5. HEARTH DRAKE (`dragon_winged`, cat-sized chimney drake)

func _build_hearth_drake(seed: int) -> void:
	# 1/48m grain: charming cat-sized winged crimson-and-gold chimney drake with magma ember glow!
	var horn_broken := (posmod(seed, 3) == 2)

	# Body: plump drake torso in wyvernred scales + gleaming drakegold belly plates + horn spine ridge
	_begin(&"body", &"", Vector3(0.0, 9.0, 0.0), Vector3i(-8, 3, -13), Vector3i(17, 15, 25))
	var scale_paint := func(x: int, _y: int, z: int, n: Vector3) -> Array:
		if n.y < -0.35:
			return [&"drakegold", 0 if posmod(z, 3) == 0 else 1] # horizontal gold belly plates
		if n.y > 0.78 and absf(float(x)) <= 0.8 and posmod(z, 3) == 0:
			return [&"horn", 0] # dorsal ridge studs
		var s := pal.shade_index(n, &"wyvernred")
		if VoxelVolume.hash3(x + seed * 17, z, 3) < 0.14:
			s = mini(s + 1, 3)
		return [&"wyvernred", s]
	_loft([
		[-11.5, 8.6, 2.6, 2.5],
		[-8.0, 9.0, 5.0, 4.4],
		[-2.0, 9.4, 6.0, 5.2],
		[4.5, 9.8, 5.8, 5.2],
		[9.5, 10.6, 4.4, 4.2],
		[11.2, 11.4, 3.2, 3.2],
	], 0.0, &"wyvernred", scale_paint)
	# Glowing ember chest core hint
	_px(0, 8, 9, &"magmaglow", 1)

	# Arched serpentine neck
	_begin(&"neck", &"body", Vector3(0.0, 11.4, 10.0), Vector3i(-5, 9, 8), Vector3i(11, 13, 12))
	_tube(Vector3(0.0, 11.2, 9.6), Vector3(0.0, 16.2, 14.5), 3.0, 2.5, &"wyvernred")
	_tube(Vector3(0.0, 16.2, 14.5), Vector3(0.0, 19.2, 16.6), 2.5, 2.3, &"wyvernred")
	for k in 5:
		_px(0, 12 + k, 12 + k, &"drakegold", 0) # gold throat plates

	# Expressive Barony-charmed drake head + swept horns + glowing eyes
	_begin(&"head", &"neck", Vector3(0.0, 19.2, 16.8), Vector3i(-6, 15, 13), Vector3i(13, 12, 15))
	_ell(Vector3(0.0, 20.0, 18.6), Vector3(3.6, 3.2, 3.8), &"wyvernred")
	_loft([
		[20.2, 19.6, 3.0, 2.4],
		[23.5, 19.2, 2.4, 1.9],
		[26.5, 19.0, 1.8, 1.5],
	], 0.0, &"wyvernred")
	# Glowing magma eyes & smoke nostrils seated cleanly in drake skull/snout
	for side: int in [-1, 1]:
		var ex := side * 2
		_px(ex, 21, 21, &"magmaglow", 0)
		_px(ex, 22, 20, &"wyvernred", 3) # brow ridge
		_px(side * 1, 20, 25, &"dark", 0) # nostril
		# Curved swept-back dragon horns
		var hlen := 5.0 if (side > 0 or not horn_broken) else 2.6
		_tube(Vector3(float(side) * 2.2, 22.2, 17.5), Vector3(float(side) * 4.0, 22.2 + hlen * 0.7, 17.5 - hlen), 1.15, 0.92, &"horn")

	# Lower jaw with glowing magma ember breath port!
	_begin(&"jaw", &"head", Vector3(0.0, 17.6, 19.6), Vector3i(-3, 15, 19), Vector3i(7, 4, 8))
	_loft([
		[19.5, 17.4, 2.4, 1.1],
		[23.0, 17.2, 2.0, 1.0],
		[26.0, 17.2, 1.5, 0.9],
	], 0.0, &"drakegold")
	# Glowing ember throat / breath anchor (bodies.json: anchor 'breath' at jaw tip!)
	_px(0, 18, 22, &"magmaglow", 0)
	_px(0, 18, 23, &"magmaglow", 0)
	_px(0, 18, 24, &"ember", 0)

	# Flared bat-boned wings (plate membrane + batbone finger ribs, 100% 6-connected!)
	var wrist := Vector2(8.0, 4.0)
	var tips: Array[Vector2] = [Vector2(19.0, 3.0), Vector2(18.0, -3.5), Vector2(13.0, -7.5), Vector2(7.0, -7.5)]
	var wpoly := PackedVector2Array([Vector2(0, 2.0), wrist, tips[0], tips[1], tips[2], tips[3], Vector2(0, -5.0)])
	for side: int in [-1, 1]:
		var sx := float(side)
		var pname := &"wing_l" if side < 0 else &"wing_r"
		var lo_x := -23 if side < 0 else 2
		_begin(pname, &"body", Vector3(sx * 4.5, 13.0, 3.0), Vector3i(lo_x, 4, -8), Vector3i(22, 20, 18))
		_plate(Vector3(sx * 4.2, 13.0, 3.0), side, 0.42, 0.98, func(u: float, v: float) -> Array:
			var p := Vector2(u, v)
			if not _in_poly(p, wpoly):
				return []
			if _seg_dist(p, Vector2(0, 2.0), wrist) < 1.2:
				return [&"batbone", 0]
			for tp: Vector2 in tips:
				if _seg_dist(p, wrist, tp) < 0.95:
					return [&"batbone", 1]
			return [&"membrane", 1 if u < 11.0 else 2]
		)

	# 4 clawed drake legs grounded at y = 0
	var dlegs := [
		{name = &"leg_fl", sx = -1.0, z = 6.5},
		{name = &"leg_fr", sx = 1.0, z = 6.5},
		{name = &"leg_bl", sx = -1.0, z = -7.5},
		{name = &"leg_br", sx = 1.0, z = -7.5},
	]
	for dl: Dictionary in dlegs:
		var sx: float = float(dl.sx)
		var hx := sx * 4.5
		var hz: float = float(dl.z)
		var lo_x := -9 if sx < 0.0 else 2
		_begin(dl.name, &"body", Vector3(hx, 7.6, hz), Vector3i(lo_x, 0, int(hz) - 3), Vector3i(8, 10, 8))
		_tube(Vector3(hx, 7.6, hz), Vector3(hx + sx * 0.8, 1.4, hz + 0.8), 1.8, 1.2, &"wyvernred")
		_ell(Vector3(hx + sx * 0.8, 1.1, hz + 1.8), Vector3(1.6, 1.0, 2.1), &"horn")

	# Sinuous sweeping tail with spade tip
	_begin(&"tail", &"body", Vector3(0.0, 8.5, -11.0), Vector3i(-6, 4, -30), Vector3i(13, 10, 20))
	_tube(Vector3(0.0, 8.5, -10.5), Vector3(0.8, 7.4, -18.5), 2.5, 1.6, &"wyvernred")
	_tube(Vector3(0.8, 7.4, -18.5), Vector3(2.2, 8.4, -26.5), 1.6, 1.0, &"wyvernred")
	_ell(Vector3(2.5, 8.8, -27.8), Vector3(2.2, 1.1, 2.2), &"drakegold") # golden spade tip


# ------------------------------------------------------------------ 6. RESTLESS GHOST (`spirit`)

func _build_restless_ghost(seed: int) -> void:
	# 1/16m world grain: dead person's NpcLook remapped to translucent ecto shades, legs faded into tapering shroud
	# wisps (0 floating voxels!), glowing ghostlight eyes, holding warm golden locket (STYLE_RULES C2 human detail!).
	var hood_style := (posmod(seed, 2) == 0)

	# Body: villager torso + draped robe tapering smoothly into spectral wisp tail (no legs below y = 6, 100% 6-connected)
	_begin(&"body", &"", Vector3(6.0, 10.0, 4.0), Vector3i(0, 2, 0), Vector3i(13, 18, 9))
	for y in range(4, 19):
		var t := clampf(float(y - 4) / 14.0, 0.0, 1.0)
		var rx := lerpf(2.2, 5.2, sqrt(t))
		var rz := lerpf(1.6, 3.1, sqrt(t))
		var sway_z := sin(t * PI) * -0.8
		for z in range(1, 8):
			for x in range(1, 12):
				var nx := (float(x) + 0.5 - 6.5) / rx
				var nz := (float(z) + 0.5 - (4.2 + sway_z)) / rz
				if nx * nx + nz * nz > 1.0:
					continue
				var s := pal.shade_index(Vector3(nx, 0.2, nz), &"ecto")
				if y <= 6:
					s = 2
				elif y == 10 and nz > 0.4:
					s = 2 # ghostly belt line from their living coat
				_px(x, y, z, &"ecto", s)
	# Tapering spectral tail point at base (connected directly to y = 4)
	_tube(Vector3(6.5, 4.8, 3.8), Vector3(6.5, 2.6, 2.8), 1.6, 0.95, &"ecto", 2)
	# Faint glowing spectral heart inside chest
	_px(6, 14, 7, &"ghostlight", 1)
	_px(6, 15, 7, &"ghostlight", 0)

	# Spectral head (Barony 7x8x7 proportions in ecto + glowing ghostlight eyes + wispy hood/hair)
	_begin(&"head", &"body", Vector3(6.5, 18.2, 4.2), Vector3i(2, 18, 0), Vector3i(9, 9, 9))
	_ell(Vector3(6.5, 22.0, 4.2), Vector3(3.4, 3.7, 3.4), &"ecto")
	if hood_style:
		_ell(Vector3(6.5, 23.0, 3.4), Vector3(3.8, 3.6, 3.5), &"ecto", func(_x: int, _y: int, z: int, _n: Vector3) -> Array:
			if z >= 6:
				return []
			return [&"ecto", 2]
		)
	# Luminous ghostlight eyes (night signature!)
	_px(5, 22, 7, &"ghostlight", 0)
	_px(8, 22, 7, &"ghostlight", 0)
	# Hollow mourning mouth
	_px(6, 20, 7, &"ecto", 2)
	_px(7, 20, 7, &"ecto", 2)

	# Left spectral reaching arm
	_begin(&"arm_l", &"body", Vector3(2.2, 16.5, 4.2), Vector3i(0, 10, 2), Vector3i(4, 8, 8))
	_tube(Vector3(2.2, 16.5, 4.2), Vector3(1.5, 12.6, 7.6), 1.2, 0.95, &"ecto")

	# Right spectral arm cradling the warm golden locket/lantern-key (STYLE_RULES C2 warm human detail!)
	_begin(&"arm_r", &"body", Vector3(10.8, 16.5, 4.2), Vector3i(9, 10, 2), Vector3i(5, 8, 10))
	_tube(Vector3(10.8, 16.5, 4.2), Vector3(11.4, 13.0, 8.2), 1.2, 0.95, &"ecto")
	# Warm golden locket with faint warm lamp glint
	_ell(Vector3(11.4, 12.2, 9.6), Vector3(1.1, 1.3, 1.1), &"gold")
	_px(11, 12, 10, &"lamp", 0)


# ------------------------------------------------------------------ Human Scale Reference (13x26x8 @ 1/16m)

func _villager_body() -> void:
	# Canonical Barony villager silhouette (exact SCALE.md §0 26 vox = 1.625 m standing height).
	for x0: int in [3, 7]:
		for y in 9:
			for z in range(1, 6):
				for x in range(x0, x0 + 3):
					var g := &"boot" if y <= 2 else &"trous"
					var s := 2 if (y == 2 or x == x0 + (2 if x0 == 3 else 0)) else (1 if z < 5 else 0)
					_px(x, y, z, g, s)
		for x in range(x0, x0 + 3):
			_px(x, 0, 6, &"boot", 1)
			_px(x, 1, 6, &"boot", 0)
	for y in range(8, 19):
		for z in range(1, 7):
			for x in range(1, 12):
				if y >= 9 and y <= 12 and (x == 1 or x == 11):
					continue
				if y == 18 and (x <= 2 or x >= 10 or z == 1 or z == 6):
					continue
				var g := &"tunic"
				var s := 1 if z == 6 else 2
				if y == 9 or y == 10:
					g = &"belt"
					s = 0 if z == 6 else 1
				_px(x, y, z, g, s)
	_px(6, 9, 6, &"iron", 0)
	_px(6, 10, 6, &"iron", 1)
	for x0: int in [0, 11]:
		for y in range(10, 18):
			for z in range(2, 6):
				for x in range(x0, x0 + 2):
					var g := &"skin" if y <= 12 else &"tunic"
					_px(x, y, z, g, 1 if z == 5 else 2)
	for y in range(18, 26):
		for z in range(0, 7):
			for x in range(3, 10):
				if y == 18 and (z <= 1 or x == 3 or x == 9):
					continue
				if y == 25 and (x == 3 or x == 9 or z == 0 or z == 6):
					continue
				var top := y >= 24
				var back := z <= 1 and y >= 20
				var g := &"hair" if (top or back) else &"skin"
				_px(x, y, z, g, 1 if z >= 5 else 2)
	_px(4, 21, 6, &"eye", 1)
	_px(5, 21, 6, &"eye", 0)
	_px(7, 21, 6, &"eye", 0)
	_px(8, 21, 6, &"eye", 1)
	_px(6, 20, 7, &"skin", 1)
	_px(6, 21, 7, &"skin", 0)


# ------------------------------------------------------------------ Deterministic Wound / Status Overlays

func _apply_status_overlay(status: StringName, seed: int) -> void:
	# Recolours existing solid surface voxels deterministically — guarantees 0 floating voxels added!
	for p: Dictionary in _parts:
		var vol: VoxelVolume = p.vol
		var sz := vol.get_size()
		for y in sz.y:
			for z in sz.z:
				for x in sz.x:
					if vol.get_voxel(x, y, z) == 0:
						continue
					# Surface voxel test (at least one 6-neighbour is air or boundary)
					var on_surface := (
						x == 0 or x == sz.x - 1 or y == 0 or y == sz.y - 1 or z == 0 or z == sz.z - 1
						or vol.get_voxel(x - 1, y, z) == 0 or vol.get_voxel(x + 1, y, z) == 0
						or vol.get_voxel(x, y - 1, z) == 0 or vol.get_voxel(x, y + 1, z) == 0
						or vol.get_voxel(x, y, z - 1) == 0 or vol.get_voxel(x, y, z + 1) == 0
					)
					if not on_surface:
						continue
					var h := VoxelVolume.hash3(x + seed * 31, y * 7, z * 13)
					match status:
						&"wounded":
							if h < 0.14:
								vol.set_voxel(x, y, z, pal.voxel_id(&"stain", 0 if h < 0.07 else 1))
						&"burning":
							if h < 0.12:
								vol.set_voxel(x, y, z, pal.voxel_id(&"magmaglow", 0))
							elif h < 0.28:
								vol.set_voxel(x, y, z, pal.voxel_id(&"char", 0 if h < 0.20 else 1))
						&"sanctified":
							if h < 0.18:
								vol.set_voxel(x, y, z, pal.voxel_id(&"holy", 0 if h < 0.09 else 1))
						&"webbed":
							if posmod(x + y + z + seed, 5) == 0 and h < 0.55:
								vol.set_voxel(x, y, z, pal.voxel_id(&"silk", 0 if h < 0.28 else 1))
