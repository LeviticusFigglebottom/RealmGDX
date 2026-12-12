class_name SimReactor
extends RefCounted
## Live C++ MatterSim arena and material-reaction bridge for M5 Bestiary v1.
## Registers canonical base materials (`res://data/base_materials.json`), all 27 monster materials
## (`data/monsters/materials.json`), and magic reagent materials (`data/magic/materials.json`) into a
## live `MatterSim` backed by a `VoxelVolume`, enabling genuine voxel-level monster physics exploitation.

const DataRoot := preload("res://core/data_root.gd")

const DEFINE_KEYS := [
	"name", "phase", "density", "viscosity", "slide", "heat_capacity", "conductivity", "spawn_temp",
	"emit_temp", "melt", "freeze", "boil", "condense", "ignite", "fuel", "burn_temp", "smoke_rate",
	"oxidizer", "electric", "power", "corrosive", "resist", "porosity", "hardness", "brittle",
	"sanctity", "lifetime", "glow_temp", "emission", "shades", "color", "style",
	"melt_into", "freeze_into", "boil_into", "condense_into", "burn_into", "flame", "smoke",
	"corrode_into", "spent_into", "fumes", "decay_into", "shatter_into",
]

const LINK_KEYS := [
	"melt_into", "freeze_into", "boil_into", "condense_into", "burn_into",
	"flame", "smoke", "corrode_into", "spent_into", "fumes", "decay_into", "shatter_into",
]

var pal: MonsterPalette
var vol: VoxelVolume
var sim: MatterSim
var arena_size := Vector3i(48, 24, 48)
var voxel_size := 1.0 / 16.0
var ambient_temp_c := 20.0

var mat_ids: Dictionary = {}        # material name -> MatterSim id
var mat_defs: Dictionary = {}       # material name -> clean define dict
var ticks_run := 0
var peak_temp_c := 20.0
var peak_fire_cells := 0
var ignited_ticks := 0


func _init(palette: MonsterPalette = null) -> void:
	pal = palette if palette != null else MonsterPalette.new()


static func _read_json_abs(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var j := JSON.new()
	if j.parse(f.get_as_text()) != OK or typeof(j.data) != TYPE_DICTIONARY:
		return {}
	return j.data


## Creates a live MatterSim + VoxelVolume arena with all base, monster, and magic materials registered.
func create_arena(size := Vector3i(48, 24, 48), vox_s := 1.0 / 16.0, ambient_c := 20.0) -> Dictionary:
	if size.x <= 0 or size.y <= 0 or size.z <= 0 or not is_finite(vox_s) or vox_s <= 0.0 or not is_finite(ambient_c):
		vol = null
		sim = null
		mat_ids.clear()
		mat_defs.clear()
		return {"ok": false, "error": "invalid_arena_params", "material_count": 0}
	arena_size = size
	voxel_size = vox_s
	ambient_temp_c = ambient_c
	ticks_run = 0
	peak_temp_c = ambient_c
	peak_fire_cells = 0
	ignited_ticks = 0
	mat_ids.clear()
	mat_defs.clear()

	vol = VoxelVolume.new()
	vol.create(arena_size)
	pal.apply_to(vol)

	sim = MatterSim.new()
	sim.set_ambient(ambient_c)
	sim.create(arena_size, voxel_size)
	sim.set_step_rate(20.0)

	var order: Array[String] = []
	var raw_rows: Dictionary = {}

	# 1. Base materials (air MUST be material id 0).
	var base_doc := _read_json_abs(ProjectSettings.globalize_path("res://data/base_materials.json"))
	var base_colors: Dictionary = base_doc.get("colors", {})
	for r: Dictionary in base_doc.get("materials", []):
		var nm := String(r.get("name", ""))
		if nm == "" or raw_rows.has(nm):
			continue
		raw_rows[nm] = _clean_row(r)
		order.append(nm)

	# 2. All 27 monster materials from canonical `data/monsters/materials.json`.
	var mon_doc := _read_json_abs(DataRoot.dir().path_join("monsters/materials.json"))
	var mon_mats: Dictionary = mon_doc.get("materials", {})
	for nm: String in mon_mats:
		if raw_rows.has(nm):
			continue
		var r: Dictionary = (mon_mats[nm] as Dictionary).duplicate(true)
		r["name"] = nm
		# Give mon_web and flammable monster solids crisp burn_temp so fire spreads visibly.
		if float(r.get("fuel", 0.0)) > 0.0 and not r.has("burn_temp"):
			r["burn_temp"] = 720.0
		raw_rows[nm] = _clean_row(r)
		order.append(nm)

	# 3. Magic materials from canonical `data/magic/materials.json` (lamp_oil, sanctified_water, etc.).
	var mag_doc := _read_json_abs(DataRoot.dir().path_join("magic/materials.json"))
	for r: Dictionary in mag_doc.get("materials", []):
		var nm := String(r.get("name", ""))
		if nm == "" or raw_rows.has(nm):
			continue
		raw_rows[nm] = _clean_row(r)
		order.append(nm)

	# Resolve flame/smoke defaults, unknown links, colors, and palette shade arrays.
	for nm: String in order:
		var d: Dictionary = raw_rows[nm]
		if float(d.get("fuel", 0.0)) > 0.0:
			if not d.has("flame"):
				d["flame"] = "fire"
			if not d.has("smoke"):
				d["smoke"] = "smoke"
		for lk: String in LINK_KEYS:
			if d.has(lk):
				var target := String(d[lk])
				if target != "" and target != "none" and not raw_rows.has(target):
					d.erase(lk)
		# Fluid / gas colors for build_liquid_mesh / build_gas_mesh.
		if not d.has("color") and nm != "air":
			var ph := String(d.get("phase", "solid"))
			if nm == "mon_ectoplasm":
				d["color"] = Color.html("#b4e4dca0")
			elif nm == "mon_slime":
				d["color"] = Color.html("#7a9a2acc")
			elif base_colors.has(nm):
				d["color"] = Color.html(String(base_colors[nm]))
			elif ph == "liquid":
				d["color"] = Color.html("#3d6f8ecc")
			elif ph == "gas":
				d["color"] = Color.html("#80808080")
		elif d.has("color") and typeof(d.color) == TYPE_STRING:
			d["color"] = Color.html(String(d.color))

		# Palette shade ids for solid/powder voxels rendered into VoxelVolume.
		var shades_arr := _shades_for_material(nm, d)
		if not shades_arr.is_empty():
			d["shades"] = shades_arr
		else:
			d.erase("shades")

		var id := sim.define_material(d)
		mat_ids[nm] = id
		mat_defs[nm] = d

	sim.link_materials()
	var hot_ids := pal.ids_of(&"hot")
	if not hot_ids.is_empty():
		sim.set_hot_shades(hot_ids)

	sim.set_target(vol, 16)
	sim.set_focus(Vector3(arena_size) * 0.5, float(maxi(arena_size.x, arena_size.z)))
	build_stone_floor()

	return {
		"ok": mat_ids.has("air") and int(mat_ids["air"]) == 0 and mat_ids.has("mon_web") and mat_ids.has("mon_hide"),
		"material_count": mat_ids.size(),
	}


func _clean_row(r: Dictionary) -> Dictionary:
	var out := {}
	for k: String in r:
		if k in DEFINE_KEYS:
			out[k] = r[k]
	return out


func _shades_for_material(nm: String, d: Dictionary) -> PackedInt32Array:
	var ph := String(d.get("phase", "solid"))
	if ph == "liquid" or ph == "gas":
		return PackedInt32Array()
	match nm:
		"stone", "rubble":
			return pal.ids_of(&"dcobble")
		"dirt":
			return pal.ids_of(&"dirt")
		"wood":
			return pal.ids_of(&"plank")
		"thatch", "mon_straw":
			return pal.ids_of(&"thatch")
		"foliage":
			return pal.ids_of(&"grass")
		"iron", "scrap":
			return pal.ids_of(&"iron")
		"ash", "mulch":
			return pal.ids_of(&"ash")
		"char":
			return pal.ids_of(&"char")
		"mon_web":
			return pal.ids_of(&"silk")
		"mon_gravebone", "mon_bone":
			return pal.ids_of(&"bone")
		"mon_fur":
			return pal.ids_of(&"wolfgrey")
		"mon_hide":
			return pal.ids_of(&"leather")
		"mon_scale":
			return pal.ids_of(&"wyvernred")
		"mon_chitin":
			return pal.ids_of(&"chitin")
		"mon_ember_core":
			return pal.ids_of(&"magmaglow")
		_:
			if d.has("shades") and typeof(d.shades) == TYPE_STRING and pal.has_group(StringName(d.shades)):
				return pal.ids_of(StringName(d.shades))
			return pal.ids_of(&"stone")


func mid(name: String) -> int:
	return int(mat_ids.get(name, -1))


## MULTIPLAYER_READY.md Rule 5: accepts a dictionary of active player_slot -> cell Vector3 focus points.
func set_focus_slots(slot_cells: Dictionary, radius: float = 48.0) -> void:
	if sim == null:
		return
	var safe_radius := radius if (is_finite(radius) and radius > 0.0) else 48.0
	var valid_slots: Array[int] = []
	for s_var in slot_cells:
		if typeof(s_var) == TYPE_INT and int(s_var) >= 0:
			valid_slots.append(int(s_var))
	valid_slots.sort()
	var pts := PackedVector3Array()
	for s: int in valid_slots:
		var v = slot_cells[s]
		if typeof(v) == TYPE_VECTOR3 and (v as Vector3).is_finite():
			pts.append(v as Vector3)
	if pts.is_empty():
		sim.set_focus(Vector3(arena_size) * 0.5, safe_radius)
	else:
		sim.set_focus_points(pts, safe_radius)


# ------------------------------------------------------------------ Arena Setups & Monster MatterSim Ops

func build_stone_floor(thickness := 2) -> void:
	if sim == null or thickness <= 0:
		return
	var th := mini(thickness, arena_size.y)
	sim.set_op_blame(0)
	sim.paint_box(Vector3i(0, 0, 0), Vector3i(arena_size.x - 1, th - 1, arena_size.z - 1), mid("stone"), true)


## Builds a realistic thatched timber stall + lamp_oil spill in the arena (positive control for hearth_drake).
func place_thatch_and_oil(center: Vector3i) -> Dictionary:
	if sim == null:
		return {"thatch_cells": 0, "wood_cells": 0, "oil_cells": 0}
	sim.set_op_blame(0)
	var cx := center.x
	var cy := center.y
	var cz := center.z
	# Timber corner posts
	for dx: int in [-4, 4]:
		for dz: int in [-3, 3]:
			sim.paint_box(Vector3i(cx + dx, cy, cz + dz), Vector3i(cx + dx, cy + 5, cz + dz), mid("wood"), true)
	# Dry thatch pile + roof eaves (ignite = 200 C, fuel = 3.0 -> burns into ash + fire + smoke!)
	sim.paint_box(Vector3i(cx - 4, cy + 5, cz - 3), Vector3i(cx + 4, cy + 6, cz + 3), mid("thatch"), true)
	sim.paint_box(Vector3i(cx - 2, cy, cz - 2), Vector3i(cx + 2, cy + 2, cz + 2), mid("thatch"), true)
	# Lamp oil pool right beside the thatch (ignite = 180 C, fuel = 4.0)
	if mid("lamp_oil") > 0:
		sim.paint_box(Vector3i(cx - 3, cy, cz + 3), Vector3i(cx + 3, cy, cz + 5), mid("lamp_oil"), false)
	return {
		"thatch_cells": count_material("thatch"),
		"wood_cells": count_material("wood"),
		"oil_cells": count_material("lamp_oil"),
	}


## Builds an inert stone block in the exact same footprint (negative control for hearth_drake).
func place_stone_block(center: Vector3i) -> Dictionary:
	if sim == null:
		return {"stone_cells": 0}
	sim.set_op_blame(0)
	var cx := center.x
	var cy := center.y
	var cz := center.z
	sim.paint_box(Vector3i(cx - 4, cy, cz - 3), Vector3i(cx + 4, cy + 6, cz + 3), mid("stone"), true)
	return {"stone_cells": count_material("stone")}


## Giant Spider MatterSim exploit (`web_trap` / `builds: mon_web`): strings live flammable `mon_web` cells across a lane.
func spin_spider_web(center: Vector3i, half_span_x := 6, height := 5, blame_slot := 4) -> int:
	if sim == null or half_span_x < 0 or height <= 0:
		return 0
	var web_id := mid("mon_web")
	if web_id <= 0:
		return 0
	sim.set_op_blame(clampi(blame_slot, 0, 255))
	var placed := 0
	for dx in range(-half_span_x, half_span_x + 1):
		for dy in range(0, height):
			# Crossed web curtain + diagonal anchor strands (thick enough to catch fire & snare cleanly!)
			var is_strand := (dy == 0 or dy == height - 1 or (dx + dy) % 2 == 0 or (dx - dy) % 3 == 0)
			if not is_strand:
				continue
			for dz: int in [-1, 0, 1]:
				if dz != 0 and (dx + dy) % 2 != 0:
					continue
				var c := Vector3i(center.x + dx, center.y + dy, center.z + dz)
				if _inside(c) and sim.get_cell(c) == 0:
					sim.set_cell(c, web_id, true)
					placed += 1
	sim.set_op_blame(0)
	return placed


## Hearth Drake MatterSim exploit (`emits: heat`, `ignites_when_angered`): fire breath heat cone + ember motes.
## Deliberately emits heat + ember_motes (not raw fuel-free fire), so sustained `fire` + `ash` ONLY occur
## when real flammable MatterSim materials (thatch, lamp_oil, wood, mon_web) ignite!
func drake_fire_breath(target_cell: Vector3, radius := 6.0, heat_deg := 780.0, blame_slot := 5) -> void:
	if sim == null or not target_cell.is_finite() or not is_finite(radius) or radius <= 0.0 or not is_finite(heat_deg):
		return
	sim.set_op_blame(clampi(blame_slot, 0, 255))
	sim.add_heat(target_cell, radius, heat_deg)
	var em := mid("ember_motes")
	if em > 0:
		sim.paint(target_cell + Vector3(0, 1.0, 0), maxf(radius * 0.45, 2.0), em, false, false)
	sim.set_op_blame(0)


## Goblin Tribe MatterSim op (`torch_throw`): applies heat + embers to ignite webs or thatch.
func goblin_throw_torch(target_cell: Vector3, blame_slot := 2) -> void:
	if sim == null or not target_cell.is_finite():
		return
	sim.set_op_blame(clampi(blame_slot, 0, 255))
	sim.add_heat(target_cell, 5.0, 560.0)
	var em := mid("ember_motes")
	if em > 0:
		sim.paint(target_cell + Vector3(0, 1.0, 0), 2.0, em, false, false)
	sim.set_op_blame(0)


## Places a wood campfire (lit or unlit negative control) for Wolf `repelled_by: heat > 200 C`.
func place_campfire(center: Vector3i, lit: bool, blame_slot := 1) -> void:
	if sim == null:
		return
	sim.set_op_blame(clampi(blame_slot, 0, 255))
	sim.paint_box(Vector3i(center.x - 2, center.y, center.z - 2), Vector3i(center.x + 2, center.y + 1, center.z + 2), mid("wood"), true)
	if lit:
		sim.add_heat(Vector3(center) + Vector3(0.5, 1.5, 0.5), 4.5, 760.0)
		sim.paint(Vector3(center) + Vector3(0.5, 2.5, 0.5), 2.0, mid("fire"), false, false)
	sim.set_op_blame(0)


## Places a sanctity zone (`sanctified_water` + `sanctity_motes`, OR plain `water` negative control) plus a
## `mon_gravebone` sample block so live MatterSim sanctity corrosion is directly observable!
func place_sanctity_zone(center: Vector3i, consecrated: bool, blame_slot := 1) -> Vector3i:
	var bone_cell := Vector3i(center.x, center.y + 1, center.z)
	if sim == null:
		return bone_cell
	sim.set_op_blame(clampi(blame_slot, 0, 255))
	# Shallow stone basin containing water or sanctified_water around a mon_gravebone column.
	sim.paint_box(Vector3i(center.x - 3, center.y, center.z - 3), Vector3i(center.x + 3, center.y, center.z + 3), mid("stone"), true)
	var liq := mid("sanctified_water") if consecrated else mid("water")
	sim.paint_box(Vector3i(center.x - 2, center.y + 1, center.z - 2), Vector3i(center.x + 2, center.y + 1, center.z + 2), liq, false)
	if consecrated and mid("sanctity_motes") > 0:
		sim.paint_box(Vector3i(center.x - 2, center.y + 2, center.z - 2), Vector3i(center.x + 2, center.y + 3, center.z + 2), mid("sanctity_motes"), false)
	# Place mon_gravebone (sanctity = -0.4) right inside the zone to prove live MatterSim sanctity corrosion!
	if _inside(bone_cell):
		sim.set_cell(bone_cell, mid("mon_gravebone"), true)
	if _inside(bone_cell + Vector3i(0, 1, 0)):
		sim.set_cell(bone_cell + Vector3i(0, 1, 0), mid("mon_gravebone"), true)
	sim.set_op_blame(0)
	return bone_cell


## Applies live Flame heat to a zone (e.g., player torch/Flame bolt clearing a giant spider's `mon_web`).
func apply_fire_to_zone(center: Vector3, radius := 6.5, blame_slot := 1) -> void:
	if sim == null or not center.is_finite() or not is_finite(radius) or radius <= 0.0:
		return
	sim.set_op_blame(clampi(blame_slot, 0, 255))
	sim.add_heat(center, radius, 680.0)
	sim.paint(center + Vector3(0, 1.0, 0), 2.4, mid("fire"), false, false)
	sim.set_op_blame(0)


# ------------------------------------------------------------------ Stepping & Sensing

func step_ticks(n: int) -> void:
	if sim == null or n <= 0:
		return
	for _i in n:
		sim.step_once()
		ticks_run += 1
		var fire_n := count_material("fire")
		if fire_n > 0:
			ignited_ticks += 1
		if fire_n > peak_fire_cells:
			peak_fire_cells = fire_n
		var s := sim.sample(Vector3(arena_size) * 0.5, float(maxi(arena_size.x, arena_size.z)) * 0.5)
		var hot := float(s.get("hottest", ambient_temp_c))
		if is_finite(hot) and hot > -1e6 and hot < 1e6 and hot > peak_temp_c:
			peak_temp_c = hot


func sense_environment(center: Vector3, radius: float = 8.0) -> Dictionary:
	var counts := {
		"mon_web": 0, "thatch": 0, "wood": 0, "lamp_oil": 0,
		"fire": 0, "smoke": 0, "ash": 0, "char": 0,
		"sanctified_water": 0, "sanctity_motes": 0, "mon_gravebone": 0, "mon_ectoplasm": 0,
	}
	if sim == null or not center.is_finite() or not is_finite(radius) or radius <= 0.0:
		return {
			"hottest": ambient_temp_c,
			"coldest": ambient_temp_c,
			"fire_frac": 0.0,
			"sanctity": 0.0,
			"corrosive": 0.0,
			"liquid_frac": 0.0,
			"burning_solids": 0,
			"fuel_cells": 0,
			"counts": counts,
			"blame_histogram": PackedInt32Array(),
		}

	var lo := Vector3i(
		maxi(0, floori(center.x - radius)),
		maxi(0, floori(center.y - radius)),
		maxi(0, floori(center.z - radius))
	)
	var hi := Vector3i(
		mini(arena_size.x - 1, ceili(center.x + radius)),
		mini(arena_size.y - 1, ceili(center.y + radius)),
		mini(arena_size.z - 1, ceili(center.z + radius))
	)
	if lo.x > hi.x or lo.y > hi.y or lo.z > hi.z:
		return {
			"hottest": ambient_temp_c,
			"coldest": ambient_temp_c,
			"fire_frac": 0.0,
			"sanctity": 0.0,
			"corrosive": 0.0,
			"liquid_frac": 0.0,
			"burning_solids": 0,
			"fuel_cells": 0,
			"counts": counts,
			"blame_histogram": PackedInt32Array(),
		}

	var s := sim.sample(center, radius)
	var hottest := float(s.get("hottest", ambient_temp_c))
	if not is_finite(hottest) or hottest < -1e6 or hottest > 1e6:
		hottest = ambient_temp_c
	var coldest := float(s.get("coldest", ambient_temp_c))
	if not is_finite(coldest) or coldest < -1e6 or coldest > 1e6:
		coldest = ambient_temp_c

	var id_to_key := {}
	for k: String in counts:
		var m := mid(k)
		if m > 0:
			id_to_key[m] = k

	var burning_solids := 0
	for y in range(lo.y, hi.y + 1):
		for z in range(lo.z, hi.z + 1):
			for x in range(lo.x, hi.x + 1):
				var c := Vector3i(x, y, z)
				var m := sim.get_cell(c)
				if id_to_key.has(m):
					var kn: String = id_to_key[m]
					counts[kn] = int(counts[kn]) + 1
				if m > 0:
					var p := sim.probe(c)
					if bool(p.get("burning", false)):
						burning_solids += 1

	var hist := sim.blame_histogram(lo, hi)
	var fuel_cells := int(counts["thatch"]) + int(counts["wood"]) + int(counts["lamp_oil"]) + int(counts["mon_web"])
	return {
		"hottest": hottest,
		"coldest": coldest,
		"fire_frac": float(s.get("fire", 0.0)),
		"sanctity": float(s.get("sanctity", 0.0)),
		"corrosive": float(s.get("corrosive", 0.0)),
		"liquid_frac": float(s.get("liquid", 0.0)),
		"burning_solids": burning_solids,
		"fuel_cells": fuel_cells,
		"counts": counts,
		"blame_histogram": hist,
	}


func count_material(mat_name: String) -> int:
	if sim == null:
		return 0
	var target_id := mid(mat_name)
	if target_id < 0:
		return 0
	var n := 0
	for y in arena_size.y:
		for z in arena_size.z:
			for x in arena_size.x:
				if sim.get_cell(Vector3i(x, y, z)) == target_id:
					n += 1
	return n


func blame_cells_for(blame_slot: int) -> int:
	if sim == null or blame_slot < 0:
		return 0
	var hist := sim.blame_histogram(Vector3i.ZERO, arena_size - Vector3i.ONE)
	if blame_slot >= hist.size():
		return 0
	return int(hist[blame_slot])


func probe_cell(c: Vector3i) -> Dictionary:
	if sim == null or not _inside(c):
		return {}
	return sim.probe(c)


func _inside(c: Vector3i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.z >= 0 and c.x < arena_size.x and c.y < arena_size.y and c.z < arena_size.z
