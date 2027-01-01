class_name ThemeOpRegistry
extends RefCounted
## Pluggable Structure-Op Registry for Theme-Specific Voxel Operations.
## Theme modules register new operations through `register_op(...)` without modifying
## core `Masonry`, `VoxelPalette`, `VoxelVolume`, or planners.
## Ships universal role-token geometry primitives and a 4-way facing, lot-bounded `VoxelCanvas`
## backed directly by canonical `VoxelVolume` + `VoxelPalette` + `Masonry`.

const GROUND_PAD_DEPTH := 10
const _MasonryScript := preload("res://world/masonry.gd")


class VoxelCanvas extends RefCounted:
	var volume: VoxelVolume = null
	var palette: VoxelPalette = null
	var origin: Vector3i = Vector3i.ZERO
	var lot_size: Vector3i = Vector3i(96, 72, 96)          # canonical +Z-facing lot bounds
	var facing: Vector3i = Vector3i(0, 0, 1)               # quantized cardinal facing
	var rot_steps: int = 0                                 # 0:+Z, 1:+X, 2:-Z, 3:-X
	var rotated_lot_size: Vector3i = Vector3i(96, 72, 96)
	var ground_y: int = GROUND_PAD_DEPTH                   # local surface floor y in canonical lot
	var palette_groups: Dictionary = {}                    # role_name -> Array[int]
	var mat_role_by_id: Dictionary = {}                    # mat_id -> role_name
	var role_counts: Dictionary = {}                       # role_name -> live voxel count
	var voxels_written: int = 0
	var out_of_bounds_attempts: int = 0
	var lights: Array[Dictionary] = []
	var anchors: Dictionary = {}
	var seed_val: int = 1
	var _cells: Dictionary = {}                            # world Vector3i -> mat_id

	func _init(
		p_vol: VoxelVolume,
		p_lot_size: Vector3i,
		p_origin: Vector3i = Vector3i.ZERO,
		p_facing: Vector3i = Vector3i(0, 0, 1),
		p_seed: int = 1,
		p_ground_y: int = GROUND_PAD_DEPTH
	) -> void:
		volume = p_vol
		lot_size = p_lot_size
		origin = p_origin
		facing = ThemeOpRegistry.quantize_facing(p_facing)
		rot_steps = ThemeOpRegistry.facing_to_rot_steps(facing)
		rotated_lot_size = Vector3i(lot_size.z, lot_size.y, lot_size.x) if (rot_steps & 1) == 1 else lot_size
		ground_y = clampi(p_ground_y, 1, maxi(1, lot_size.y - 4))
		seed_val = p_seed
		palette = VoxelPalette.new(&"empty")

	func load_theme_palette(pal_dom: Dictionary) -> void:
		var groups: Dictionary = pal_dom.get("groups", {})
		var group_names: Array = groups.keys()
		group_names.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
		for gname_v: Variant in group_names:
			var gname := String(gname_v)
			var spec: Dictionary = groups[gname]
			var hexes: Array = spec.get("hex", [])
			var sway := float(spec.get("sway", 0.0))
			var glow := bool(spec.get("glow", false))
			var surface := int(round(float(spec.get("surface", 0.0))))
			var ids: Array[int] = palette.register_group(StringName(gname), hexes, sway, glow, surface)
			if not ids.is_empty():
				palette_groups[gname] = ids
				for mid: int in ids:
					mat_role_by_id[mid] = gname

		# Alias standard Masonry lookup groups to theme-registered IDs (no extra palette slots consumed).
		_alias_palette_group(&"stone", ["stone_primary", "stone_dark", "ground"])
		_alias_palette_group(&"ashlar", ["stone_primary", "wall_infill", "ground"])
		_alias_palette_group(&"mortar", ["stone_dark", "ash", "soil"])
		_alias_palette_group(&"dark", ["stone_dark", "ash", "wood_dark"])
		_alias_palette_group(&"dstone", ["stone_dark", "stone_primary"])
		_alias_palette_group(&"drock", ["stone_dark", "ash"])
		_alias_palette_group(&"dcobble", ["stone_primary", "stone_dark"])
		_alias_palette_group(&"plast", ["wall_infill", "cover_primary", "stone_primary"])
		_alias_palette_group(&"brick", ["accent", "stone_primary"])
		_alias_palette_group(&"nodule_stone", ["stone_dark", "stone_primary"])
		if is_instance_valid(volume):
			palette.apply_to(volume)

	func _alias_palette_group(target: StringName, candidates: Array) -> void:
		if palette.groups.has(target):
			return
		for cand_v: Variant in candidates:
			var cn := StringName(String(cand_v))
			if palette.groups.has(cn):
				palette.groups[target] = (palette.groups[cn] as Array).duplicate()
				return

	func in_canonical_lot(lx: int, ly: int, lz: int) -> bool:
		return (
			lx >= 0 and lx < lot_size.x
			and ly >= 0 and ly < lot_size.y
			and lz >= 0 and lz < lot_size.z
		)

	func local_to_world(lx: int, ly: int, lz: int) -> Vector3i:
		match rot_steps:
			1:
				return Vector3i(origin.x + lz, origin.y + ly, origin.z + lot_size.x - 1 - lx)
			2:
				return Vector3i(origin.x + lot_size.x - 1 - lx, origin.y + ly, origin.z + lot_size.z - 1 - lz)
			3:
				return Vector3i(origin.x + lot_size.z - 1 - lz, origin.y + ly, origin.z + lx)
			_:
				return Vector3i(origin.x + lx, origin.y + ly, origin.z + lz)

	func local_to_world_f(p: Vector3) -> Vector3:
		match rot_steps:
			1:
				return Vector3(float(origin.x) + p.z, float(origin.y) + p.y, float(origin.z + lot_size.x) - p.x)
			2:
				return Vector3(float(origin.x + lot_size.x) - p.x, float(origin.y) + p.y, float(origin.z + lot_size.z) - p.z)
			3:
				return Vector3(float(origin.x + lot_size.z) - p.z, float(origin.y) + p.y, float(origin.z) + p.x)
			_:
				return Vector3(float(origin.x) + p.x, float(origin.y) + p.y, float(origin.z) + p.z)

	func local_dir_to_world(d: Vector3i) -> Vector3i:
		match rot_steps:
			1:
				return Vector3i(d.z, d.y, -d.x)
			2:
				return Vector3i(-d.x, d.y, -d.z)
			3:
				return Vector3i(-d.z, d.y, d.x)
			_:
				return d

	func pick_mat(role: String, lx: int, ly: int, lz: int, fallback: String = "stone_primary") -> int:
		var ids: Array = palette_groups.get(role, palette_groups.get(fallback, []))
		if ids.is_empty():
			return 1
		var key := ((lx * 73856093) ^ (ly * 19349663) ^ (lz * 83492791))
		var h := RealmRng.draw_u64(seed_val, 0, RealmRng.STREAM_CNT_BUILDING_PLAN, key, 0) & 0x7fffffffffffffff
		return int(ids[h % ids.size()])

	func set_role(lx: int, ly: int, lz: int, role: String, fallback: String = "stone_primary") -> void:
		if not in_canonical_lot(lx, ly, lz):
			out_of_bounds_attempts += 1
			return
		var mid := pick_mat(role, lx, ly, lz, fallback)
		set_raw(lx, ly, lz, mid)

	func set_masonry(lx: int, ly: int, lz: int, style: StringName, group: StringName = &"stone_primary") -> void:
		if not in_canonical_lot(lx, ly, lz):
			out_of_bounds_attempts += 1
			return
		var use_group := group if palette.groups.has(group) else &"stone_primary"
		var scr: Script = _MasonryScript
		var mid := int(scr.call(style, palette, lx, ly, lz, use_group))
		set_raw(lx, ly, lz, mid)

	func clear_cell(lx: int, ly: int, lz: int) -> void:
		if not in_canonical_lot(lx, ly, lz):
			return
		set_raw(lx, ly, lz, 0)

	func set_raw(lx: int, ly: int, lz: int, mat_id: int) -> void:
		if not in_canonical_lot(lx, ly, lz):
			out_of_bounds_attempts += 1
			return
		var wp := local_to_world(lx, ly, lz)
		var prev := int(_cells.get(wp, 0))
		if prev != 0:
			var prev_role := String(mat_role_by_id.get(prev, ""))
			if not prev_role.is_empty():
				role_counts[prev_role] = maxi(0, int(role_counts.get(prev_role, 0)) - 1)
		if is_instance_valid(volume):
			volume.set_voxel(wp.x, wp.y, wp.z, mat_id)
		if mat_id == 0:
			_cells.erase(wp)
		else:
			_cells[wp] = mat_id
			voxels_written += 1
			var new_role := String(mat_role_by_id.get(mat_id, ""))
			if not new_role.is_empty():
				role_counts[new_role] = int(role_counts.get(new_role, 0)) + 1

	func fill_box(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, role: String, fallback: String = "stone_primary") -> void:
		var ax := mini(x0, x1)
		var bx := maxi(x0, x1)
		var ay := mini(y0, y1)
		var by := maxi(y0, y1)
		var az := mini(z0, z1)
		var bz := maxi(z0, z1)
		for y in range(ay, by + 1):
			for z in range(az, bz + 1):
				for x in range(ax, bx + 1):
					set_role(x, y, z, role, fallback)

	func clear_box(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int) -> void:
		var ax := mini(x0, x1)
		var bx := maxi(x0, x1)
		var ay := mini(y0, y1)
		var by := maxi(y0, y1)
		var az := mini(z0, z1)
		var bz := maxi(z0, z1)
		for y in range(ay, by + 1):
			for z in range(az, bz + 1):
				for x in range(ax, bx + 1):
					clear_cell(x, y, z)

	func fill_cylinder(cx: int, y0: int, y1: int, cz: int, r: float, role: String, fallback: String = "stone_primary") -> void:
		var ri := int(ceil(r))
		var r2 := r * r
		for y in range(mini(y0, y1), maxi(y0, y1) + 1):
			for dz in range(-ri, ri + 1):
				for dx in range(-ri, ri + 1):
					if float(dx * dx + dz * dz) <= r2:
						set_role(cx + dx, y, cz + dz, role, fallback)

	func clear_cylinder(cx: int, y0: int, y1: int, cz: int, r: float) -> void:
		var ri := int(ceil(r))
		var r2 := r * r
		for y in range(mini(y0, y1), maxi(y0, y1) + 1):
			for dz in range(-ri, ri + 1):
				for dx in range(-ri, ri + 1):
					if float(dx * dx + dz * dz) <= r2:
						clear_cell(cx + dx, y, cz + dz)

	## 6-connected rasterized 3D line (steps strictly one axis at a time so thin arches have zero floaters).
	func draw_line3d(a: Vector3i, b: Vector3i, role: String, thickness: int = 0, fallback: String = "wood_primary") -> void:
		var diff := Vector3(b - a)
		var steps := maxi(1, int(ceil(diff.length() * 2.5)))
		var prev := a
		_stamp_thick(prev.x, prev.y, prev.z, thickness, role, fallback)
		for i in range(1, steps + 1):
			var t := float(i) / float(steps)
			var p := Vector3(a) + diff * t
			var cur := Vector3i(int(round(p.x)), int(round(p.y)), int(round(p.z)))
			while prev != cur:
				if prev.x != cur.x:
					prev.x += signi(cur.x - prev.x)
					_stamp_thick(prev.x, prev.y, prev.z, thickness, role, fallback)
				if prev.y != cur.y:
					prev.y += signi(cur.y - prev.y)
					_stamp_thick(prev.x, prev.y, prev.z, thickness, role, fallback)
				if prev.z != cur.z:
					prev.z += signi(cur.z - prev.z)
					_stamp_thick(prev.x, prev.y, prev.z, thickness, role, fallback)

	func _stamp_thick(x: int, y: int, z: int, thickness: int, role: String, fallback: String) -> void:
		if thickness <= 0:
			set_role(x, y, z, role, fallback)
			return
		var r2 := thickness * thickness + 1
		for dy in range(-thickness, thickness + 1):
			for dz in range(-thickness, thickness + 1):
				for dx in range(-thickness, thickness + 1):
					if dx * dx + dy * dy + dz * dz <= r2:
						set_role(x + dx, y + dy, z + dz, role, fallback)

	func add_light(local_pos: Vector3, kind: StringName, energy: float = 1.6, range_m: float = 6.0) -> void:
		lights.append({
			"pos": local_to_world_f(local_pos),
			"local_pos": local_pos,
			"kind": kind,
			"energy": energy,
			"range": range_m,
		})

	func set_anchor(anchor_name: String, local_pt: Vector3i) -> void:
		anchors[anchor_name] = local_to_world(local_pt.x, local_pt.y, local_pt.z)

	func count_role_voxels(role: String) -> int:
		return int(role_counts.get(role, 0))

	func live_voxel_count() -> int:
		return _cells.size()

	func compute_voxel_hash() -> String:
		if not is_instance_valid(volume):
			return ""
		var ctx := HashingContext.new()
		ctx.start(HashingContext.HASH_SHA256)
		ctx.update(volume.get_data())
		return ctx.finish().hex_encode()


var _ops: Dictionary = {}  # StringName -> {op_id, handler, pack_id, doc}


func _init(register_defaults: bool = true) -> void:
	if register_defaults:
		_register_universal_ops()


static func quantize_facing(raw: Variant) -> Vector3i:
	if raw is Vector3i:
		var v: Vector3i = raw
		if absi(v.x) >= absi(v.z) and v.x != 0:
			return Vector3i(signi(v.x), 0, 0)
		if v.z != 0:
			return Vector3i(0, 0, signi(v.z))
	elif raw is Vector3:
		var vf: Vector3 = raw
		if absf(vf.x) >= absf(vf.z) and absf(vf.x) > 0.01:
			return Vector3i(1 if vf.x > 0.0 else -1, 0, 0)
		if absf(vf.z) > 0.01:
			return Vector3i(0, 0, 1 if vf.z > 0.0 else -1)
	return Vector3i(0, 0, 1)


static func facing_to_rot_steps(f: Vector3i) -> int:
	if f.x > 0:
		return 1
	if f.z < 0:
		return 2
	if f.x < 0:
		return 3
	return 0


func register_op(op_id: StringName, handler: Callable, meta: Dictionary = {}) -> Dictionary:
	if String(op_id).strip_edges().is_empty():
		return {"ok": false, "error": "empty_op_id"}
	if not handler.is_valid():
		return {"ok": false, "error": "invalid_callable:%s" % String(op_id)}
	_ops[op_id] = {
		"op_id": op_id,
		"handler": handler,
		"pack_id": String(meta.get("pack_id", "core")),
		"doc": String(meta.get("doc", "")),
		"data_defined": bool(meta.get("data_defined", false)),
	}
	return {"ok": true, "op_id": String(op_id)}


func unregister_op(op_id: StringName) -> bool:
	if not _ops.has(op_id):
		return false
	_ops.erase(op_id)
	return true


func unregister_pack(pack_id: String) -> int:
	var to_remove: Array[StringName] = []
	for k: Variant in _ops.keys():
		var row: Dictionary = _ops[k]
		if String(row.get("pack_id", "")) == pack_id:
			to_remove.append(k as StringName)
	for op_id: StringName in to_remove:
		_ops.erase(op_id)
	return to_remove.size()


func has_op(op_id: StringName) -> bool:
	return _ops.has(op_id)


func get_op_meta(op_id: StringName) -> Dictionary:
	if not _ops.has(op_id):
		return {}
	var row: Dictionary = _ops[op_id]
	return {
		"op_id": String(row["op_id"]),
		"pack_id": String(row["pack_id"]),
		"doc": String(row["doc"]),
		"data_defined": bool(row.get("data_defined", false)),
	}


func list_ops() -> Array[StringName]:
	var names: Array[StringName] = []
	for k: Variant in _ops.keys():
		names.append(k as StringName)
	names.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return names


## Fixed theme-module interface: a pack names its script in `ops_module`; the module exposes
## `static func register_into(registry: ThemeOpRegistry) -> Dictionary` and `unregister_from`.
## Core never imports a theme module by path or class name.
## A pack may also name a data file of builder ops in `structures.data_ops` (relative to its manifest's folder):
## those are registered through `register_data_ops`, with no script at all.
func register_pack_module(pack: Dictionary) -> Dictionary:
	var data_res := register_pack_data_ops(pack)
	if not bool(data_res.get("ok", true)):
		return {"ok": false, "error": "bad_data_ops:%s" % ", ".join(PackedStringArray(data_res.get("errors", [])))}
	var path := String(pack.get("ops_module", ""))
	if path.is_empty():
		return {"ok": true, "pack_id": String(pack.get("id", "")), "registered": data_res.get("registered", [])}
	if not ResourceLoader.exists(path):
		return {"ok": false, "error": "missing_ops_module:%s" % path}
	var scr: Variant = load(path)
	if not (scr is Script):
		return {"ok": false, "error": "invalid_ops_module:%s" % path}
	var res: Variant = (scr as Script).call("register_into", self)
	if res is Dictionary:
		var d: Dictionary = res
		if not (data_res.get("registered", []) as Array).is_empty():
			var all: Array = (d.get("registered", []) as Array).duplicate()
			all.append_array(data_res["registered"] as Array)
			d["registered"] = all
		return d
	return {"ok": false, "error": "ops_module_bad_return:%s" % path}


## The pack's data-defined ops (`structures.data_ops`, a file beside the pack's manifest), {ok, registered, errors}.
func register_pack_data_ops(pack: Dictionary) -> Dictionary:
	var rel := String((pack.get("structures", {}) as Dictionary).get("data_ops", "")) if pack.get("structures") is Dictionary else ""
	if rel == "":
		return {"ok": true, "registered": []}
	var src := String(pack.get("pack_source", ""))
	var doc: Variant = DataRoot.load_json(src.get_base_dir().path_join(rel) if src != "" else rel)
	if not (doc is Dictionary):
		return {"ok": false, "registered": [], "errors": ["missing_data_ops:%s" % rel]}
	return register_data_ops(String(pack.get("id", "")), doc as Dictionary)


func unregister_pack_module(pack: Dictionary) -> int:
	return unregister_pack(String(pack.get("id", "")))


func execute_op(op_id: StringName, ctx: Dictionary) -> Dictionary:
	if not _ops.has(op_id):
		return {"ok": false, "error": "unknown_op:%s" % String(op_id)}
	var handler: Callable = _ops[op_id]["handler"]
	var res: Variant = handler.call(ctx)
	if res is Dictionary:
		var d: Dictionary = res
		if not d.has("ok"):
			d["ok"] = true
		d["op_id"] = String(op_id)
		return d
	return {"ok": true, "op_id": String(op_id)}


# ===================================================================== Data-defined ops

## Registers the builder ops a theme declares in data (`data/themes/<theme>/structures/ops.json`, read by the caller):
##   {"ops": {"<op_id>": {"doc": "...", "params": {<name>: <default>}, "steps": [<step>, ...]}}}
## No theme is named in code: every op is the same interpreter (`_run_data_op`) over the canvas. Steps (lot-local
## voxel coordinates; every `y` counts from the lot's ground, so y 0 is the first voxel above the pad; a number may be
## written "$name" to take the op's param):
##   {"box": [x0, y0, z0, x1, y1, z1], "role": r}             solid box
##   {"clear": [x0, y0, z0, x1, y1, z1]}                       emptied box
##   {"disc": [cx, cz, radius, y0, y1], "role": r}             solid upright cylinder
##   {"ring": [cx, cz, radius, width, y0, y1], "role": r}      annulus (a wall ring)
##   {"posts": [cx, cz, radius, count, height, thick], "role": r, "cap_role": r2, "gap_at": i}  posts round a circle
##   {"line": [x0, y0, z0, x1, y1, z1, thick], "role": r}      6-connected line (a lintel, a pole, a rib)
##   {"light": [x, y, z, energy, range, flame]}                a fire light; `flame` (m, optional) draws a fire there
##   {"cone": [cx, cz, radius, y0, y1, thick, top], "role": r}  hollow cone skin (a tent), `top` its radius at y1
##   {"dome": [cx, cz, rx, rz, height, thick], "role": r}      hollow half ellipsoid (a bent-pole hut)
##   {"gable": [x0, z0, x1, z1, y0, y1, thick], "along": "x"|"z", "role": r}  two roof planes meeting at a ridge
##   {"lean": [x0, z0, x1, z1, y at z0, y at z1, thick], "role": r}  one sloped plane
##   {"arch": [x0, z0, x1, z1, height, thick], "role": r}      a curved rib between two feet
##   {"scatter": [x0, z0, x1, z1, count, size], "role": r}     small pieces lying about, placed by the plan's seed
## cone, dome, gable and lean take a second look: "role2" with "panels" (n sectors, or strips n voxels wide on a roof),
## "band_role" with "band" [y0, y1]; cone and dome a doorway towards +Z: "door" [half width, height],
## and "door_hide", the role of what hangs in it. A doorway lower than a person, or before a room he cannot stand up in, needs one:
## who pushed in was caught there (test_camp_no_trap).
##   {"anchor": [x, y, z], "name": n}                          a named anchor (door, interior, hearth...)
## Returns {ok, registered: [op ids], errors: [..]}. A step kind it does not know is an error at registration.
func register_data_ops(pack_id: String, doc: Dictionary) -> Dictionary:
	var out: Array[String] = []
	var errs: Array[String] = []
	var ops_v: Variant = doc.get("ops", {})
	if not (ops_v is Dictionary):
		return {"ok": false, "registered": out, "errors": ["ops_not_a_dictionary"]}
	for op_k: Variant in (ops_v as Dictionary):
		var spec: Variant = (ops_v as Dictionary)[op_k]
		var steps: Variant = (spec as Dictionary).get("steps", []) if spec is Dictionary else null
		if not (steps is Array) or (steps as Array).is_empty():
			errs.append("op_without_steps:%s" % String(op_k))
			continue
		var bad := ""
		for st: Variant in steps:
			if not (st is Dictionary) or _data_step_kind(st as Dictionary) == "":
				bad = str(st).substr(0, 60)
				break
		if bad != "":
			errs.append("op_unknown_step:%s:%s" % [String(op_k), bad])
			continue
		var defaults: Dictionary = ((spec as Dictionary).get("params", {}) as Dictionary).duplicate(true)
		var steps_c: Array = (steps as Array).duplicate(true)
		register_op(StringName(String(op_k)), func(ctx: Dictionary) -> Dictionary:
			return _run_data_op(ctx, steps_c, defaults), {
			"pack_id": pack_id, "doc": String((spec as Dictionary).get("doc", "")), "data_defined": true})
		out.append(String(op_k))
	out.sort()
	return {"ok": errs.is_empty(), "registered": out, "errors": errs}


const _DATA_STEP_KINDS := ["box", "clear", "disc", "ring", "posts", "line", "light", "anchor", "cone", "dome", "gable", "lean", "arch", "scatter"]
## How many numbers a step of each kind needs at least (a short list is refused at registration, not at build).
const _DATA_STEP_MIN := {"box": 6, "clear": 6, "disc": 5, "ring": 6, "posts": 6, "line": 6, "light": 3, "anchor": 3,
	"cone": 6, "dome": 6, "gable": 7, "lean": 7, "arch": 6, "scatter": 6}


static func _data_step_kind(st: Dictionary) -> String:
	for k: String in _DATA_STEP_KINDS:
		if st.has(k) and st[k] is Array and (st[k] as Array).size() >= int(_DATA_STEP_MIN[k]):
			return k
	return ""


## The role of one cell of a skin: its band, its panel, or the step's own.
static func _skin_role(st: Dictionary, y: int, panel: int) -> String:
	var bd: Variant = st.get("band")
	if bd is Array and (bd as Array).size() == 2 and y >= int(bd[0]) and y <= int(bd[1]):
		return String(st.get("band_role", st.get("role", "stone_primary")))
	if st.has("role2") and (panel & 1) == 1:
		return String(st["role2"])
	return String(st.get("role", "stone_primary"))


static func _in_doorway(st: Dictionary, dx: int, y: int, dz: int) -> bool:
	var d: Variant = st.get("door")
	return d is Array and (d as Array).size() == 2 and dz > 0 and absi(dx) <= int(d[0]) and y <= int(d[1])


## The hollow and sloped shapes of the data steps.
static func _run_skin(c: VoxelCanvas, kind: String, a: Array, st: Dictionary, gy: int, seed_v: int) -> void:
	match kind:
		"cone", "dome":
			var cone := kind == "cone"
			var rx := maxf(1.0, float(a[2]))
			var rz := rx if cone else maxf(1.0, float(a[3]))
			var y0 := int(a[3]) if cone else 0
			var y1 := int(a[4])
			var t := float(a[5])
			var top := float(a[6]) if cone and a.size() > 6 else 0.0
			var panels := maxi(1, int(st.get("panels", 8)))
			for y in range(y0, y1 + 1):
				var k := float(y - y0) / float(maxi(1, y1 - y0))
				# Outer and inner size of the skin at this height, as a share of the foot's.
				var f_out := lerpf(1.0, top / rx, k) if cone else sqrt(maxf(0.0, 1.0 - k * k))
				var f_in := f_out - t / minf(rx, rz)
				if not cone:
					var ki := float(y - y0) / maxf(1.0, float(y1 - y0) - t)
					f_in = (1.0 - t / minf(rx, rz)) * sqrt(maxf(0.0, 1.0 - ki * ki)) if ki < 1.0 else 0.0
				for dz in range(-int(ceil(rz)), int(ceil(rz)) + 1):
					for dx in range(-int(ceil(rx)), int(ceil(rx)) + 1):
						var d := sqrt(float(dx * dx) / (rx * rx) + float(dz * dz) / (rz * rz))
						if d > f_out or (d <= f_in and f_in > 0.0):
							continue
						if _in_doorway(st, dx, y, dz):
							if st.has("door_hide"):      # what hangs before the door: seen as a door, and nobody walks in
								c.set_role(int(a[0]) + dx, gy + y, int(a[1]) + dz, String(st["door_hide"]))
							continue
						var sector := int((atan2(float(dz), float(dx)) + PI) / TAU * float(panels))
						c.set_role(int(a[0]) + dx, gy + y, int(a[1]) + dz, _skin_role(st, y, sector))
		"gable", "lean":
			var x0 := int(a[0])
			var z0 := int(a[1])
			var x1 := int(a[2])
			var z1 := int(a[3])
			var th := maxi(1, int(a[6]))
			var strip := maxi(1, int(st.get("panels", 16)))
			var along_x := String(st.get("along", "x")) == "x"
			for z in range(mini(z0, z1), maxi(z0, z1) + 1):
				for x in range(mini(x0, x1), maxi(x0, x1) + 1):
					var ry := 0.0
					if kind == "lean":
						ry = lerpf(float(a[4]), float(a[5]), float(z - z0) / float(maxi(1, absi(z1 - z0))) * signf(float(z1 - z0) + 0.001))
					else:
						var off := absf(float(z) - float(z0 + z1) * 0.5) / maxf(1.0, absf(float(z1 - z0)) * 0.5) if along_x \
							else absf(float(x) - float(x0 + x1) * 0.5) / maxf(1.0, absf(float(x1 - x0)) * 0.5)
						ry = lerpf(float(a[5]), float(a[4]), off)
					var yt := int(round(ry))
					for y in range(yt, yt + th):
						c.set_role(x, gy + y, z, _skin_role(st, y, (x if along_x else z) / strip))
		"arch":
			var prev := Vector3i(int(a[0]), gy, int(a[1]))
			for i in range(1, 25):
				var u := float(i) / 24.0
				# A rib: steep at the feet, flat at the top.
				var cur := Vector3i(int(round(lerpf(float(a[0]), float(a[2]), u))), gy + int(round(float(a[4]) * pow(sin(u * PI), 0.62))),
					int(round(lerpf(float(a[1]), float(a[3]), u))))
				c.draw_line3d(prev, cur, String(st.get("role", "bone_ivory")), int(a[5]))
				prev = cur
		"scatter":
			for i in int(a[4]):
				var hx := RealmRng.draw_u64(seed_v, i, RealmRng.STREAM_CNT_BUILDING_PLAN, 41, 0) & 0x7fffffff
				var hz := RealmRng.draw_u64(seed_v, i, RealmRng.STREAM_CNT_BUILDING_PLAN, 43, 0) & 0x7fffffff
				var px := int(a[0]) + hx % maxi(1, int(a[2]) - int(a[0]) + 1)
				var pz := int(a[1]) + hz % maxi(1, int(a[3]) - int(a[1]) + 1)
				var sz := (hx >> 8) % maxi(1, int(a[5]))
				c.fill_box(px, gy, pz, px + sz, gy + ((hz >> 8) % maxi(1, int(a[5]))) / 2, pz + ((hz >> 12) % maxi(1, int(a[5]))),
					String(st.get("role", "stone_primary")))


static func _dnum(v: Variant, params: Dictionary) -> float:
	if v is String and String(v).begins_with("$"):
		v = params.get(String(v).substr(1), 0)
	if v is float or v is int:
		return float(v)
	return 0.0


func _run_data_op(ctx: Dictionary, steps: Array, defaults: Dictionary) -> Dictionary:
	var c: VoxelCanvas = ctx["canvas"]
	var params := defaults.duplicate(true)
	var given: Dictionary = ctx.get("params", {})
	for k: Variant in given:
		params[k] = given[k]
	var gy := c.ground_y + 1
	var before := c.voxels_written
	for st_v: Variant in steps:
		var st: Dictionary = st_v
		var kind := _data_step_kind(st)
		var a: Array[float] = []
		for x: Variant in (st[kind] as Array):
			a.append(_dnum(x, params))
		var role := String(st.get("role", "stone_primary"))
		match kind:
			"box":
				c.fill_box(int(a[0]), gy + int(a[1]), int(a[2]), int(a[3]), gy + int(a[4]), int(a[5]), role)
			"clear":
				c.clear_box(int(a[0]), gy + int(a[1]), int(a[2]), int(a[3]), gy + int(a[4]), int(a[5]))
			"disc":
				c.fill_cylinder(int(a[0]), gy + int(a[3]), gy + int(a[4]), int(a[1]), a[2], role)
			"ring":
				var ri := int(ceil(a[2] + a[3]))
				for y in range(gy + int(a[4]), gy + int(a[5]) + 1):
					for dz in range(-ri, ri + 1):
						for dx in range(-ri, ri + 1):
							var d := sqrt(float(dx * dx + dz * dz))
							if d >= a[2] and d < a[2] + a[3]:
								c.set_role(int(a[0]) + dx, y, int(a[1]) + dz, role)
			"posts":
				var n := maxi(1, int(a[3]))
				var gap := int(st.get("gap_at", -1))
				for i in n:
					if i == gap:
						continue
					var ang := TAU * float(i) / float(n)
					var px := int(round(a[0] + cos(ang) * a[2]))
					var pz := int(round(a[1] + sin(ang) * a[2]))
					c.fill_cylinder(px, gy, gy + int(a[4]) - 1, pz, a[5], role)
					if st.has("cap_role"):
						c.fill_cylinder(px, gy + int(a[4]), gy + int(a[4]), pz, a[5] + 0.6, String(st["cap_role"]))
			"line":
				c.draw_line3d(Vector3i(int(a[0]), gy + int(a[1]), int(a[2])), Vector3i(int(a[3]), gy + int(a[4]), int(a[5])),
					role, int(a[6]) if a.size() > 6 else 0)
			"light":
				c.add_light(Vector3(a[0], gy + a[1], a[2]), &"FIRE", a[3] if a.size() > 3 else 1.6, a[4] if a.size() > 4 else 6.0)
				if a.size() > 5:
					c.lights[-1]["flame"] = a[5]
			"anchor":
				c.set_anchor(String(st.get("name", "anchor")), Vector3i(int(a[0]), gy + int(a[1]), int(a[2])))
			_:
				_run_skin(c, kind, a, st, gy, int(ctx.get("seed", 1)))
	return {"ok": true, "data_defined": true, "voxels_written": c.voxels_written - before}


# ===================================================================== Universal Theme-Agnostic Ops

func _register_universal_ops() -> void:
	register_op(&"ground_pad", Callable(self, "_op_ground_pad"), {
		"pack_id": "core",
		"doc": "Solid graded earth and turf plinth across the lot using ground/soil/stone role tokens.",
	})
	register_op(&"storage_cache", Callable(self, "_op_storage_cache"), {
		"pack_id": "core",
		"doc": "Grounded raised supply platform with bundled provisions.",
	})
	register_op(&"canopy_tree", Callable(self, "_op_canopy_tree"), {
		"pack_id": "core",
		"doc": "Seeded 6-connected voxel tree using bark and foliage role tokens.",
	})
	register_op(&"rock_outcrop", Callable(self, "_op_rock_outcrop"), {
		"pack_id": "core",
		"doc": "Grounded cluster of weathered rock boulders with moss cap.",
	})


func _op_ground_pad(ctx: Dictionary) -> Dictionary:
	var c: VoxelCanvas = ctx["canvas"]
	var p: Dictionary = ctx.get("params", {})
	var sx := mini(c.lot_size.x, int(p.get("sx", c.lot_size.x)))
	var sz := mini(c.lot_size.z, int(p.get("sz", c.lot_size.z)))
	var gy := c.ground_y
	var seed_val := int(ctx.get("seed", 1))
	var cx := float(sx) * 0.5
	var cz := float(sz) * 0.5
	var cleared_r := float(p.get("cleared_radius", minf(cx, cz) * 0.62))
	var path_role := String(p.get("path_role", "soil"))
	var turf_role := String(p.get("turf_role", "ground"))
	var sub_role := String(p.get("sub_role", "soil"))

	for z in range(sz):
		for x in range(sx):
			var dx := float(x) - cx
			var dz := float(z) - cz
			var dist := sqrt(dx * dx + dz * dz)
			var h := RealmRng.draw_u64(seed_val, 1, RealmRng.STREAM_CNT_BUILDING_PLAN, x * 73856093 ^ z * 83492791, 0) & 0x7fffffff
			for y in range(0, gy):
				var sub := "stone_primary" if (y < 3 and (h & 3) == 0) else sub_role
				c.set_role(x, y, z, sub, "soil")
			var jitter := float((h % 7) - 3) * 0.7
			var top_role := path_role if (dist + jitter < cleared_r) else turf_role
			if top_role == turf_role and (h % 23) == 0:
				top_role = "moss"
			c.set_role(x, gy, z, top_role, "ground")
	return {"ok": true, "footprint": Vector2i(sx, sz), "ground_y": gy}


func _op_storage_cache(ctx: Dictionary) -> Dictionary:
	var c: VoxelCanvas = ctx["canvas"]
	var p: Dictionary = ctx.get("params", {})
	var bx := int(p.get("x", 8))
	var by := c.ground_y + 1
	var bz := int(p.get("z", 10))
	var w := int(p.get("w", 10))
	var d := int(p.get("d", 8))

	for dx: int in [0, w - 1]:
		for dz: int in [0, d - 1]:
			c.fill_box(bx + dx, by, bz + dz, bx + dx, by + 5, bz + dz, "wood_dark", "wood_primary")
	c.fill_box(bx, by + 5, bz, bx + w - 1, by + 5, bz + d - 1, "wood_primary", "wood_primary")
	c.fill_box(bx + 1, by + 6, bz + 1, bx + 4, by + 8, bz + 3, "cover_secondary", "cover_primary")
	c.fill_box(bx + 5, by + 6, bz + 1, bx + w - 2, by + 7, bz + d - 2, "accent", "cover_primary")
	c.fill_box(bx + 1, by + 6, bz + 4, bx + 4, by + 7, bz + d - 2, "wood_dark", "wood_primary")
	return {"ok": true}


func _op_canopy_tree(ctx: Dictionary) -> Dictionary:
	var c: VoxelCanvas = ctx["canvas"]
	var p: Dictionary = ctx.get("params", {})
	var tx := int(p.get("x", 10))
	var ty := c.ground_y + 1
	var tz := int(p.get("z", 10))
	var h_trunk := int(p.get("height", 20))
	var crown_r := float(p.get("crown_r", 6.5))  # theme-lint: ok (tree canopy radius)
	var bark_role := String(p.get("bark_role", "wood_primary"))
	var leaf_role := String(p.get("leaf_role", "foliage"))
	var seed_val := int(ctx.get("seed", 1))

	for y in range(h_trunk):
		var rad := 1.6 if y < 4 else 1.0
		c.fill_cylinder(tx, ty + y, ty + y, tz, rad, bark_role, "wood_primary")
	# Connected foliage sphere (no noise-detached outer floaters; core sphere guaranteed 6-connected).
	var cy := ty + h_trunk
	var ri := int(ceil(crown_r))
	for dy in range(-ri + 1, ri + 1):
		for dz in range(-ri, ri + 1):
			for dx in range(-ri, ri + 1):
				var nd := sqrt(float(dx * dx + dz * dz) + float(dy * dy) * 1.35)
				if nd <= crown_r - 0.8:
					c.set_role(tx + dx, cy + dy, tz + dz, leaf_role, "ground")
				elif nd <= crown_r:
					var h := RealmRng.draw_u64(seed_val, 2, RealmRng.STREAM_CNT_FLORA, (tx + dx) * 73856093 ^ (cy + dy) * 19349663 ^ (tz + dz) * 83492791, 0) & 3
					if h != 0:
						c.set_role(tx + dx, cy + dy, tz + dz, leaf_role, "ground")
	return {"ok": true}


func _op_rock_outcrop(ctx: Dictionary) -> Dictionary:
	var c: VoxelCanvas = ctx["canvas"]
	var p: Dictionary = ctx.get("params", {})
	var rx := int(p.get("x", 12))
	var ry := c.ground_y + 1
	var rz := int(p.get("z", 12))
	var rad := float(p.get("radius", 4.5))
	var ri := int(ceil(rad))
	for dy in range(0, ri + 1):
		for dz in range(-ri, ri + 1):
			for dx in range(-ri, ri + 1):
				var d := sqrt(float(dx * dx + dz * dz) + float(dy * dy) * 1.25)
				if d <= rad:
					var role := "moss" if (dy >= ri - 1 and ((dx + dz) & 1) == 0) else "stone_primary"
					c.set_role(rx + dx, ry + dy, rz + dz, role, "stone_primary")
	return {"ok": true}
