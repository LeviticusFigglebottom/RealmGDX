class_name CottageCondition
extends RefCounted
## Post-build condition and ageing pass (docs/COTTAGE_GRAMMAR.md, STRUCTURES.md §8.6):
## new | rebuilt | worn (with optional abandoned) | burned | ruined.
##
## Operates in plan-local prefab space right after CottageBuilder.build(). Preserves walkability of
## every surviving floor and guarantees zero floating voxels (6-connected support prune from ground).

var c: CottageBuilder
var plan: BuildingPlan
var vol: VoxelVolume
var pal: VoxelPalette
var upper_gone := false
var removed_voxels := 0
var altered_voxels := 0

var _wood := PackedByteArray()
var _roof := PackedByteArray()
var _glass := PackedByteArray()
var _lamp := PackedByteArray()
var _ember := PackedByteArray()
var _plaster := PackedByteArray()
var _stone := PackedByteArray()
var _plant := PackedByteArray()


func _init(builder: CottageBuilder, building_plan: BuildingPlan) -> void:
	c = builder
	plan = building_plan
	vol = builder.vol
	pal = builder.pal
	_wood = _mask([&"oak", &"doak", &"goak", &"pinebark", &"freshoak", &"plank", &"wood", &"logwall",
			&"shingle", &"bark", &"ligger", &"dpaint", &"rpaint", &"paint", &"tunic", &"trunk"])
	_roof = _mask([&"straw", &"thatch", &"hay", &"reedthatch", &"freshthatch", &"shingle", &"bark",
			&"turf", &"ridge", &"ligger", &"slate", &"sridge", &"tile", &"slab"])
	_glass = _mask([&"pane", &"lead", &"glass"])
	_lamp = _mask([&"lamp"])
	_ember = _mask([&"ember"])
	_plaster = _mask([&"plast", &"whitewash", &"ochre", &"rosewash", &"bluewash", &"daub", &"sand", &"canvas"])
	_stone = _mask([&"ashlar", &"found", &"cobble", &"drystone", &"basalt", &"flint", &"brick",
			&"mortar", &"stone", &"dstone", &"slab"])
	_plant = _mask([&"flower", &"leaf", &"moss"])


func _mask(names: Array) -> PackedByteArray:
	var m := PackedByteArray()
	m.resize(256)
	for g: StringName in names:
		if pal.groups.has(g):
			for id: int in pal.groups[g]:
				if id > 0 and id < 256:
					m[id] = 1
	return m


func apply(opts := {}) -> void:
	var cond: StringName = StringName(opts.get("force_condition", CottageGrammar.plan_condition(plan)))
	var dmg: Dictionary = CottageGrammar.plan_damage(plan)
	var dmg_seed: int = int(dmg.get("seed", plan.seed)) & 0x7FFFFFFF
	var abandoned: bool = bool(dmg.get("abandoned", false))
	match cond:
		&"new":
			if CottageGrammar.plan_era(plan) == &"decline":
				_apply_decline(dmg_seed)
		&"rebuilt":
			_apply_rebuilt(dmg_seed)
		&"worn":
			_apply_worn(dmg_seed, abandoned)
		&"burned":
			_clear_uninhabited_furniture()
			_apply_burned(dmg_seed, clampf(float(dmg.get("burn", 0.85)), 0.25, 1.0))
		&"ruined":
			_clear_uninhabited_furniture()
			_apply_ruined(dmg_seed)
		_:
			pass
	if abandoned and cond in [&"new", &"rebuilt"]:
		_apply_abandoned_extinguish(dmg_seed)
	if cond in [&"burned", &"ruined"] or abandoned or plan.interior.is_empty():
		c.anchors[&"lamps"] = []
		c.anchors[&"candles"] = []
		c.anchors[&"hearth"] = []
		if cond in [&"burned", &"ruined"]:
			c.anchors[&"uses"] = []
	if cond in [&"burned", &"ruined"] or abandoned:
		_prune_floating()


## Strips furniture placed by canonical CottageInterior inside burned/ruined shells while keeping stone hearth masonry.
func _clear_uninhabited_furniture() -> void:
	var G := c.y0 + 7
	var sz := vol.get_size()
	var rooms := CottageGrammar.room_rects(plan, c)
	for k: String in rooms:
		var r: Rect2i = rooms[k]
		var y_lo := c._y_up if k == "up" else G
		var y_hi := mini(sz.y, (c.wall_top + 2) if k != "up" else sz.y)
		for y in range(y_lo, y_hi):
			for z in range(maxi(0, r.position.y), mini(sz.z, r.end.y)):
				for x in range(maxi(0, r.position.x), mini(sz.x, r.end.x)):
					var id := vol.get_voxel(x, y, z)
					if id != 0 and _stone[id] == 0:
						vol.set_voxel(x, y, z, 0)
						removed_voxels += 1


# ---- decline (minor mismatched repair patches on an intact house) ----

func _apply_decline(seed: int) -> void:
	var sz := vol.get_size()
	var patch_g: StringName = &"daub" if str(plan.materials.plaster) != "daub" else &"plast"
	for y in range(c.y0 + 10, mini(sz.y, c.wall_top + 2)):
		for z in range(c.rz0 - 2, c.rz1 + 3):
			for x in range(c.x0 - 2, c.x1 + 3):
				var id := vol.get_voxel(x, y, z)
				if id != 0 and _plaster[id] == 1:
					var n := VoxelVolume.value_noise(x / 7.0 + y * 0.11, z / 7.0, seed + 19)
					if n > 0.78:
						vol.set_voxel(x, y, z, pal.pick(patch_g, x, y, z))
						altered_voxels += 1


# ---- rebuilt (newer upper infill band + subtle historic soot marks on the surviving lower plinth/base) ----

func _apply_rebuilt(seed: int) -> void:
	var band: Dictionary = CottageGrammar.plan_band(plan)
	var band_h := int(band.get("h", 34))
	var band_infill := StringName(band.get("infill", &""))
	var max_y := mini(c.y0 + band_h - 3, c.y0 + 20)
	var sz := vol.get_size()
	var lo_x := maxi(0, c.x0 - 24)
	var hi_x := mini(sz.x - 1, c.x1 + 24)
	var lo_z := maxi(0, c.rz0 - 16)
	var hi_z := mini(sz.z - 1, c.rz1 + 4 * plan.bay + 16)
	# Paint the rebuilt upper infill band (since canonical CottageBuilder does not read plan.band).
	if band_infill != &"" and pal.groups.has(band_infill):
		for y in range(c.y0 + band_h, mini(sz.y, c.wall_top + 1)):
			for z in range(lo_z, hi_z + 1):
				for x in range(lo_x, hi_x + 1):
					var id := vol.get_voxel(x, y, z)
					if id != 0 and _plaster[id] == 1:
						vol.set_voxel(x, y, z, pal.ppick(band_infill, x, y, z, 8.0))
						altered_voxels += 1
	for y in range(c.y0 + 1, max_y):
		for z in range(lo_z, hi_z + 1):
			for x in range(lo_x, hi_x + 1):
				var id := vol.get_voxel(x, y, z)
				if id != 0 and (_stone[id] == 1 or _plaster[id] == 1):
					var n := VoxelVolume.value_noise(x / 5.0 + y * 0.19, z / 5.0, seed + 31)
					if n > 0.82 and _exposed(x, y, z):
						vol.set_voxel(x, y, z, pal.pick(&"soot", x, y, z))
						altered_voxels += 1


# ---- worn (weathered roof moss, damp plinth, chimney soot; abandoned dims glass/lights) ----

func _apply_worn(seed: int, abandoned: bool) -> void:
	var sz := vol.get_size()
	var dmg: Dictionary = CottageGrammar.plan_damage(plan)
	var wear := clampf(float(dmg.get("wear", 0.45)), 0.25, 1.0)
	var moss_thr := 0.80 - 0.08 * wear
	var ch_top: Vector3i = c.anchors.get(&"chimney", Vector3i(-1000, -1000, -1000))
	for y in range(c.y0, sz.y - 1):
		for z in range(1, sz.z - 1):
			for x in range(1, sz.x - 1):
				var id := vol.get_voxel(x, y, z)
				if id == 0:
					continue
				# Roof moss & dark weathering on exposed top faces (subtler moss streaks + weathered slate/soot on tile/stone).
				if y >= c.wall_top - 6 and _roof[id] == 1 and vol.get_voxel(x, y + 1, z) == 0:
					var n := VoxelVolume.value_noise(x / 6.5, z / 6.5, seed + 7)
					if n > moss_thr:
						var is_tile_or_stone: bool = str(plan.roof.get("style", &"thatch")) in ["tile", "slate"]
						var wg: StringName = &"soot" if (is_tile_or_stone and n < moss_thr + 0.07) else &"moss"
						vol.set_voxel(x, y, z, pal.pick(wg, x, y, z))
						altered_voxels += 1
						continue
				# Damp moss/grime on lower plinth exterior.
				if y >= c.y0 and y <= c.y0 + 8 and _stone[id] == 1 and _exposed(x, y, z):
					var n := VoxelVolume.value_noise(x / 5.0 + y * 0.2, z / 5.0, seed + 13)
					if n > 0.78:
						vol.set_voxel(x, y, z, pal.pick(&"moss" if y <= c.y0 + 4 else &"soot", x, y, z))
						altered_voxels += 1
						continue
				# Chimney cap soot.
				if ch_top.y > 0 and y >= ch_top.y - 9 and absi(x - ch_top.x) <= 7 and absi(z - ch_top.z) <= 7 and _stone[id] == 1:
					if VoxelVolume.hash3(x, y, z) < 0.45:
						vol.set_voxel(x, y, z, pal.pick(&"soot", x, y, z))
						altered_voxels += 1
						continue
				# Plaster patches of weathered daub/soot.
				if y >= c.y0 + 9 and y <= c.wall_top and _plaster[id] == 1 and _exposed(x, y, z):
					var n := VoxelVolume.value_noise(x / 7.0 + y * 0.13, z / 7.0, seed + 29)
					if n > 0.80:
						vol.set_voxel(x, y, z, pal.pick(&"daub", x, y, z))
						altered_voxels += 1
						continue
				if abandoned:
					if _lamp[id] == 1 or _ember[id] == 1:
						vol.set_voxel(x, y, z, pal.pick(&"ash", x, y, z) if _ember[id] == 1 else pal.groups[&"dark"][0])
						altered_voxels += 1
					elif _glass[id] == 1:
						# Unlit, partially broken panes in an abandoned house.
						var hv := VoxelVolume.hash3(x + seed, y * 3, z)
						vol.set_voxel(x, y, z, 0 if hv < 0.35 else pal.groups[&"dark"][0])
						altered_voxels += 1
					elif _plant[id] == 1 and y > c.y0 + 10 and y < c.wall_top - 4:
						vol.set_voxel(x, y, z, 0)
						removed_voxels += 1


func _apply_abandoned_extinguish(seed: int) -> void:
	var sz := vol.get_size()
	for y in range(c.y0, sz.y - 1):
		for z in range(1, sz.z - 1):
			for x in range(1, sz.x - 1):
				var id := vol.get_voxel(x, y, z)
				if id == 0:
					continue
				if _lamp[id] == 1 or _ember[id] == 1:
					vol.set_voxel(x, y, z, pal.pick(&"ash", x, y, z) if _ember[id] == 1 else pal.groups[&"dark"][0])
					altered_voxels += 1
				elif _glass[id] == 1:
					var hv := VoxelVolume.hash3(x + seed, y * 3, z)
					vol.set_voxel(x, y, z, 0 if hv < 0.35 else pal.groups[&"dark"][0])
					altered_voxels += 1
				elif _plant[id] == 1 and y > c.y0 + 10 and y < c.wall_top - 4:
					vol.set_voxel(x, y, z, 0)
					removed_voxels += 1


# ---- burned (gutted roof, charred timbers, shattered panes, soot streaks, ash floor) ----

func _apply_burned(seed: int, burn: float) -> void:
	var sz := vol.get_size()
	var G := c.y0 + 7
	var plate_y := c.y0 + c._plate
	upper_gone = c._up_h > 0
	var ch_top: Vector3i = c.anchors.get(&"chimney", Vector3i(-1000, -1000, -1000))
	var ch_gable: bool = str(plan.chimney.side) != "" and str(plan.chimney.get("style", &"gable")) == "gable"
	var ch_x := (c.x1 + 4) if str(plan.chimney.side) == "east" else (c.x0 - 4)
	var ch_z := (c.rz0 + c.rz1) / 2

	var pot_mask := _mask([&"pot"])
	# 1. Collapse roof, upper storey (leaving ragged charred wall/joist stubs), glass, lamps, plants.
	for y in range(G, sz.y):
		for z in range(0, sz.z):
			for x in range(0, sz.x):
				var id := vol.get_voxel(x, y, z)
				if id == 0:
					continue
				if pot_mask[id] == 1:
					vol.set_voxel(x, y, z, 0)
					removed_voxels += 1
					continue
				# Keep stone chimney standing as a fire-broken stump (capped well below an obelisk spire).
				var near_chim := false
				if ch_top.y > 0:
					if ch_gable and absi(x - ch_x) <= int(plan.chimney.breast_depth) + 3 and absi(z - ch_z) <= int(plan.chimney.breast_half) + 3:
						near_chim = _stone[id] == 1
					elif not ch_gable and absi(x - ch_top.x) <= int(plan.chimney.stack_half) + 3 and absi(z - ch_top.z) <= int(plan.chimney.stack_depth) + 3:
						near_chim = _stone[id] == 1
				if near_chim:
					var chim_cap := plate_y + 13 + int((VoxelVolume.value_noise(x / 4.0, z / 4.0, seed + 59) - 0.5) * 6.0)
					if y > chim_cap:
						vol.set_voxel(x, y, z, 0)
						removed_voxels += 1
					elif VoxelVolume.value_noise(x / 5.0 + y * 0.17, z / 5.0, seed + 53) > 0.36:
						vol.set_voxel(x, y, z, pal.pick(&"soot", x, y, z))
						altered_voxels += 1
					continue
				# Shatter glass, remove lamps/flowers/embers.
				if _glass[id] == 1 or _lamp[id] == 1 or _plant[id] == 1:
					vol.set_voxel(x, y, z, 0)
					removed_voxels += 1
					continue
				if _ember[id] == 1:
					vol.set_voxel(x, y, z, pal.pick(&"ash", x, y, z))
					altered_voxels += 1
					continue
				# Compute ragged burn ceiling around plate_y (higher near corners, lower mid-span).
				var n := VoxelVolume.value_noise(x / 9.0, z / 9.0, seed + 41)
				var corner_boost := 0
				for cx: int in [c.x0, c.x1]:
					for cz: int in [c.z0, c.z1]:
						var d := absi(x - cx) + absi(z - cz)
						if d < 18:
							corner_boost = maxi(corner_boost, (18 - d) / 3)
				var wall_cap := plate_y + corner_boost + int((n - 0.45) * 12.0 * burn)
				# Roof voxels burn away except rare charred eave stubs attached to surviving walls.
				if _roof[id] == 1:
					var stub := y <= plate_y + 2 and n > 0.72 and _near_wall(x, z, 3)
					if stub:
						vol.set_voxel(x, y, z, pal.pick(&"char", x, y, z))
						altered_voxels += 1
					else:
						vol.set_voxel(x, y, z, 0)
						removed_voxels += 1
					continue
				# Upper storey collapses above wall_cap; interior upper floor deck burns out (leave joist stubs near walls).
				if y > wall_cap:
					vol.set_voxel(x, y, z, 0)
					removed_voxels += 1
					continue
				if upper_gone and y >= plate_y + 1:
					var inside_deck := x > c.x0 + 3 and x < c.x1 - 3 and z > c.rz0 + 3 and z < c.rz1 - 3
					if inside_deck:
						vol.set_voxel(x, y, z, 0)
						removed_voxels += 1
						continue
				# Char remaining timbers and soot plaster/stone.
				if _wood[id] == 1:
					var char_p := clampf(0.55 + 0.45 * burn + (y - G) * 0.012, 0.0, 1.0)
					if VoxelVolume.hash3(x + seed, y, z) < char_p:
						vol.set_voxel(x, y, z, pal.pick(&"char", x, y, z))
						altered_voxels += 1
				elif _plaster[id] == 1:
					var soot_n := VoxelVolume.value_noise(x / 5.0, z / 5.0 + y * 0.08, seed + 61)
					var h_bias := clampf(float(y - G) / maxf(1.0, float(plate_y - G)), 0.0, 1.0)
					var score := soot_n * 0.7 + h_bias * 0.35 + VoxelVolume.hash3(x + seed, y, z) * 0.2
					# Smoke-blacken or ash-scorch all plaster on a burned shell (no bright untouched patches).
					var target_g: StringName = &"char" if score > 0.85 else (&"soot" if score > 0.46 else &"ash")
					vol.set_voxel(x, y, z, pal.pick(target_g, x, y, z))
					altered_voxels += 1
				elif _stone[id] == 1 and y >= G + 4:
					if VoxelVolume.value_noise(x / 6.0 + y * 0.11, z / 6.0, seed + 67) > 0.62:
						vol.set_voxel(x, y, z, pal.pick(&"soot", x, y, z))
						altered_voxels += 1

	# 2. Remove dangling stairs and burned door leaf inside ground floor.
	if upper_gone:
		_clear_stairs(G, plate_y + 3)
	_clear_door_leaf(G)

	# 3. Scorch ground floor planks (keeping every floor voxel solid and level) + low ash drifts along walls.
	_scorch_floor(G, seed, false, burn)
	_scatter_debris(G, seed, &"ash", &"char", 2)


# ---- ruined (crumbled walls, standing chimney stump, mossy tops, rubble, solid walkable floor) ----

func _apply_ruined(seed: int) -> void:
	var sz := vol.get_size()
	var G := c.y0 + 7
	var plate_y := c.y0 + c._plate
	var dmg: Dictionary = CottageGrammar.plan_damage(plan)
	var burn := clampf(float(dmg.get("burn", 0.0)), 0.0, 1.0)
	upper_gone = c._up_h > 0
	var ch_gable: bool = str(plan.chimney.side) != "" and str(plan.chimney.get("style", &"gable")) == "gable"
	var ch_x := (c.x1 + 4) if str(plan.chimney.side) == "east" else (c.x0 - 4)
	var ch_z := (c.rz0 + c.rz1) / 2
	var ch_top: Vector3i = c.anchors.get(&"chimney", Vector3i(-1000, -1000, -1000))
	var db := plan.door_bay()
	var da := c.x0 + db * plan.bay + 2
	var dbb := da + plan.bay - 3

	# Precompute survival height cap per (x, z) column.
	for z in range(0, sz.z):
		for x in range(0, sz.x):
			var n := VoxelVolume.value_noise(x / 12.0, z / 12.0, seed + 71)
			var n2 := VoxelVolume.value_noise(x / 5.0, z / 5.0, seed + 79)
			var cap := c.y0 + 14 + int(n * 14.0 + n2 * 6.0)
			# Corners stand taller (masonry/post quoins).
			for cx: int in [c.x0, c.x1]:
				for cz: int in [c.z0, c.z1]:
					var d := absi(x - cx) + absi(z - cz)
					if d < 16:
						cap = maxi(cap, c.y0 + 22 + (16 - d) + int(n * 6.0))
			# Chimney breast survives tallest as a ruined stone stack.
			if ch_top.y > 0:
				var dc := absi(x - (ch_x if ch_gable else ch_top.x)) + absi(z - ch_z)
				if dc < 14:
					cap = maxi(cap, c.y0 + 34 + (14 - dc) + int(n2 * 8.0))
			# Keep the front doorway open to the sky (no low broken lintel blocking D1 >= 32!).
			if z >= c.z1 - 2 and z <= c.z1 + 2 and x >= da + 1 and x <= dbb - 1:
				cap = G - 1
			for y in range(G, sz.y):
				var id := vol.get_voxel(x, y, z)
				if id == 0:
					continue
				if y > cap or _roof[id] == 1 or _glass[id] == 1 or _lamp[id] == 1 or _plant[id] == 1 or _ember[id] == 1:
					vol.set_voxel(x, y, z, 0)
					removed_voxels += 1
				elif _wood[id] == 1:
					# Weathered silvered timber (or charred timber if ruined after a fire) near broken top.
					if y >= cap - 3 and VoxelVolume.hash3(x, y, z) < 0.45:
						vol.set_voxel(x, y, z, 0)
						removed_voxels += 1
					elif burn > 0.0 and VoxelVolume.hash3(x + seed, y, z) < 0.35 + 0.55 * burn:
						vol.set_voxel(x, y, z, pal.pick(&"char", x, y, z))
						altered_voxels += 1
					else:
						vol.set_voxel(x, y, z, pal.pick(&"goak", x, y, z))
						altered_voxels += 1
				elif _plaster[id] == 1:
					# Crumbled plaster exposes drystone/rubble core near broken edges (soot-stained if burned).
					if y >= cap - 4:
						vol.set_voxel(x, y, z, pal.pick(&"soot" if burn > 0.2 and VoxelVolume.hash3(x, y, z) < 0.5 else (&"rubble" if VoxelVolume.hash3(x, y, z) < 0.65 else &"drystone"), x, y, z))
						altered_voxels += 1
					elif burn > 0.2 and VoxelVolume.value_noise(x / 6.0 + y * 0.1, z / 6.0, seed + 83) > 0.45:
						vol.set_voxel(x, y, z, pal.pick(&"soot", x, y, z))
						altered_voxels += 1
					elif VoxelVolume.value_noise(x / 6.0 + y * 0.1, z / 6.0, seed + 83) > 0.62:
						vol.set_voxel(x, y, z, pal.pick(&"daub", x, y, z))
						altered_voxels += 1
				elif _stone[id] == 1 and burn > 0.2 and y >= G + 2:
					if VoxelVolume.value_noise(x / 5.5 + y * 0.13, z / 5.5, seed + 89) > 0.55:
						vol.set_voxel(x, y, z, pal.pick(&"soot" if VoxelVolume.hash3(x, y, z) < 0.7 else &"char", x, y, z))
						altered_voxels += 1

	# Remove stairs and door leaf.
	if upper_gone:
		_clear_stairs(G, plate_y + 3)
	_clear_door_leaf(G)

	# Moss-cap exposed broken wall tops (y >= G + 2).
	for y in range(G + 2, sz.y - 1):
		for z in range(1, sz.z - 1):
			for x in range(1, sz.x - 1):
				var id := vol.get_voxel(x, y, z)
				if id != 0 and vol.get_voxel(x, y + 1, z) == 0:
					var hv := VoxelVolume.hash3(x + seed, y, z)
					if hv < 0.55:
						vol.set_voxel(x, y, z, pal.pick(&"moss", x, y, z))
						altered_voxels += 1
					elif hv < 0.78:
						vol.set_voxel(x, y, z, pal.pick(&"rubble", x, y, z))
						altered_voxels += 1

	# Ruined floor (solid & flat at G - 1) + low mossy rubble piles along walls.
	_scorch_floor(G, seed, true, burn)
	_scatter_debris(G, seed, &"rubble" if burn <= 0.2 else &"ash", &"moss" if burn <= 0.2 else &"char", 2)


# ---- shared helpers ----

func _exposed(x: int, y: int, z: int) -> bool:
	var sz := vol.get_size()
	if x <= 0 or z <= 0 or y <= 0 or x >= sz.x - 1 or z >= sz.z - 1 or y >= sz.y - 1:
		return true
	return (vol.get_voxel(x + 1, y, z) == 0 or vol.get_voxel(x - 1, y, z) == 0
			or vol.get_voxel(x, y, z + 1) == 0 or vol.get_voxel(x, y, z - 1) == 0
			or vol.get_voxel(x, y + 1, z) == 0)


func _near_wall(x: int, z: int, tol: int) -> bool:
	return (absi(x - c.x0) <= tol or absi(x - c.x1) <= tol or absi(z - c.z0) <= tol or absi(z - c.z1) <= tol)


func _clear_stairs(G: int, top_y: int) -> void:
	for st: Dictionary in c.anchors.get(&"stairs", []):
		if st.is_empty():
			continue
		for p: Vector3i in st.get("path", []):
			for dz in range(-9, 10):
				for dx in range(-9, 10):
					var xx := p.x + dx
					var zz := p.z + dz
					if xx > c.x0 and xx < c.x1 and zz > c.z0 and zz < c.z1:
						for y in range(G, mini(vol.get_size().y, top_y + 1)):
							if vol.get_voxel(xx, y, zz) != 0 and not _stone[vol.get_voxel(xx, y, zz)] == 1:
								vol.set_voxel(xx, y, zz, 0)
								removed_voxels += 1


func _clear_door_leaf(G: int) -> void:
	var doors: Array = c.anchors.get(&"doors", [])
	var sz := vol.get_size()
	for d: Dictionary in doors:
		if d.has("hinge"):
			var h: Vector3i = d.hinge
			var n: Vector3i = d.get("n", Vector3i(0, 0, 1))
			var inward := Vector3i(-n.x, 0, -n.z)
			if inward == Vector3i.ZERO:
				inward = Vector3i(0, 0, -1)
			for j in range(0, int(d.w) + 2):
				var p := h + inward * j
				if p.x < 0 or p.x >= sz.x or p.z < 0 or p.z >= sz.z:
					continue
				for y in range(G, mini(sz.y, G + int(d.h) + 1)):
					if vol.get_voxel(p.x, y, p.z) != 0:
						vol.set_voxel(p.x, y, p.z, 0)
						removed_voxels += 1


func _scorch_floor(G: int, seed: int, ruined: bool, burn := 0.0) -> void:
	var rooms := CottageGrammar.room_rects(plan, c)
	for k: String in rooms:
		if k == "up":
			continue
		var r: Rect2i = rooms[k]
		for z in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if vol.get_voxel(x, G - 1, z) == 0:
					continue
				# Fine multi-scale grain + micro-dither (avoids smooth 3-band leopard/camo blobs).
				var n_macro := VoxelVolume.value_noise(x / 9.0, z / 9.0, seed + 97)
				var n_micro := VoxelVolume.hash3(x + seed, G, z * 3)
				var n := n_macro * 0.55 + n_micro * 0.45
				if ruined:
					if burn > 0.2 and n < 0.28 + 0.25 * burn:
						vol.set_voxel(x, G - 1, z, pal.pick(&"char" if n_micro < 0.5 else &"soot", x, G - 1, z))
					elif n > 0.72:
						vol.set_voxel(x, G - 1, z, pal.pick(&"moss", x, G - 1, z))
					elif n > 0.44:
						vol.set_voxel(x, G - 1, z, pal.pick(&"rubble", x, G - 1, z))
					elif n > 0.24:
						vol.set_voxel(x, G - 1, z, pal.pick(&"drystone", x, G - 1, z))
					else:
						vol.set_voxel(x, G - 1, z, pal.pick(&"dirt", x, G - 1, z))
				else:
					# Burned floor: charred beams, soot, and pale ash dust (no pristine bright wood patches).
					if n > 0.64:
						vol.set_voxel(x, G - 1, z, pal.pick(&"ash", x, G - 1, z))
					elif n > 0.34:
						vol.set_voxel(x, G - 1, z, pal.pick(&"soot", x, G - 1, z))
					else:
						vol.set_voxel(x, G - 1, z, pal.pick(&"char", x, G - 1, z))
				altered_voxels += 1


## Low (<= max_h <= STEP 4) rubble/ash drifts tucked against interior walls, outside every doorway keep-clear.
func _scatter_debris(G: int, seed: int, g_main: StringName, g_top: StringName, max_h: int) -> void:
	var doors: Array = c.anchors.get(&"doors", [])
	var rooms := CottageGrammar.room_rects(plan, c)
	for k: String in rooms:
		if k == "up":
			continue
		var r: Rect2i = rooms[k]
		for z in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var edge_d := mini(mini(x - r.position.x, r.end.x - 1 - x), mini(z - r.position.y, r.end.y - 1 - z))
				if edge_d > 4:
					continue
				var near_door := false
				for d: Dictionary in doors:
					var at: Vector3i = d.at
					if absi(x - at.x) <= 10 and absi(z - at.z) <= 14:
						near_door = true
						break
				if near_door:
					continue
				if vol.get_voxel(x, G - 1, z) == 0 or vol.get_voxel(x, G, z) != 0:
					continue
				var n := VoxelVolume.value_noise(x / 4.5, z / 4.5, seed + 109)
				if n > 0.62 + edge_d * 0.05:
					var h := 1 if edge_d >= 2 or n < 0.78 else mini(max_h, 2)
					for dy in h:
						vol.set_voxel(x, G + dy, z, pal.pick(g_top if dy == h - 1 and VoxelVolume.hash3(x, dy, z) > 0.5 else g_main, x, G + dy, z))
						altered_voxels += 1


## 6-connected ground-support flood from y == c.y0: removes any disconnected floating voxels above ground.
func _prune_floating() -> void:
	var sz := vol.get_size()
	var sx := sz.x
	var sy := sz.y
	var szz := sz.z
	var stride_y := sx * szz
	var data := vol.get_data()
	var n := data.size()
	var vis := PackedByteArray()
	vis.resize(n)
	var q := PackedInt32Array()
	var y_seed := clampi(c.y0, 1, sy - 1)
	var ybase := y_seed * stride_y
	for z in range(0, szz):
		var row := ybase + z * sx
		for x in range(0, sx):
			var idx := row + x
			if data[idx] != 0 and data[idx - stride_y] != 0:
				vis[idx] = 1
				q.append(idx)
	var head := 0
	while head < q.size():
		var idx := q[head]
		head += 1
		var x := idx % sx
		var rem := idx / sx
		var z := rem % szz
		var y := rem / szz
		if x + 1 < sx:
			var j := idx + 1
			if vis[j] == 0 and data[j] != 0:
				vis[j] = 1; q.append(j)
		if x > 0:
			var j := idx - 1
			if vis[j] == 0 and data[j] != 0:
				vis[j] = 1; q.append(j)
		if z + 1 < szz:
			var j := idx + sx
			if vis[j] == 0 and data[j] != 0:
				vis[j] = 1; q.append(j)
		if z > 0:
			var j := idx - sx
			if vis[j] == 0 and data[j] != 0:
				vis[j] = 1; q.append(j)
		if y + 1 < sy:
			var j := idx + stride_y
			if vis[j] == 0 and data[j] != 0:
				vis[j] = 1; q.append(j)
		if y > y_seed:
			var j := idx - stride_y
			if vis[j] == 0 and data[j] != 0:
				vis[j] = 1; q.append(j)
	var pruned := 0
	for idx in range(ybase, n):
		if data[idx] != 0 and vis[idx] == 0:
			data[idx] = 0
			pruned += 1
	if pruned > 0:
		vol.set_data(data)
		removed_voxels += pruned
