class_name DigMine
extends RefCounted
## Live VoxelVolume Digging & Mining Kernel (`game/gather/`).
## Operates directly on a C++ `VoxelVolume`:
##   - Enforces tool appropriateness (shovel vs pickaxe vs bare hands) & tool tier.
##   - Enforces structural safety (bedrock protection at `y <= 0` or `VOX_BEDROCK`).
##   - Tracks voxel hardness / hits-to-break deterministically.
##   - Drops verified `data/crafting/materials.json` IDs using canonical `RealmRng.STREAM_PLR_GATHER`.
##   - Removes voxels live, rebuilds collision geometry (`VoxelVolume.build_collision`), records `VOXD`
##     deltas (no base volume dump needed), and emits sound events into `StealthSim`.

const SCHEMA_VERSION := 1

const VOX_AIR := 0
const VOX_BEDROCK := 1
const VOX_TURF := 2
const VOX_SOIL := 3
const VOX_CLAY := 4
const VOX_STONE := 5
const VOX_VEIN_BOG_IRON := 6
const VOX_VEIN_IRON := 7
const VOX_VEIN_COPPER := 8
const VOX_VEIN_TIN := 9
const VOX_VEIN_SILVER := 10
const VOX_VEIN_COAL := 11
const VOX_VEIN_FLINT := 12
const VOX_VEIN_OBSIDIAN := 13
const VOX_MASONRY := 14
const VOX_TIMBER := 15
const VOX_TORCH_GLOW := 16

const BLOCK_DEFS: Dictionary = {
	VOX_BEDROCK: {
		name = "bedrock", kind = "indestructible", hardness = 9999.0, min_tier = 99,
		drop_id = "", base_qty = 0, noise_radius_m = 4.0, noise_loudness = 0.25,
		color = Color("#1e2028"), surface = 2,
	},
	VOX_TURF: {
		name = "turf", kind = "dig", hardness = 1.0, min_tier = 0,
		drop_id = "fuel.peat", base_qty = 1, noise_radius_m = 5.0, noise_loudness = 0.35,
		color = Color("#4a6b38"), surface = 10,
	},
	VOX_SOIL: {
		name = "soil", kind = "dig", hardness = 1.2, min_tier = 0,
		drop_id = "fuel.peat", base_qty = 1, noise_radius_m = 5.5, noise_loudness = 0.38,
		color = Color("#634932"), surface = 6,
	},
	VOX_CLAY: {
		name = "clay", kind = "dig", hardness = 2.0, min_tier = 1,
		drop_id = "add.lime", base_qty = 1, noise_radius_m = 6.5, noise_loudness = 0.45,
		color = Color("#8f6d52"), surface = 9,
	},
	VOX_STONE: {
		name = "stone", kind = "mine", hardness = 3.0, min_tier = 1,
		drop_id = "stone.flint", base_qty = 1, noise_radius_m = 16.0, noise_loudness = 0.88,
		color = Color("#5b616e"), surface = 2,
	},
	VOX_VEIN_BOG_IRON: {
		name = "bog_iron_vein", kind = "mine", hardness = 2.8, min_tier = 1,
		drop_id = "ferrous.bog", base_qty = 2, noise_radius_m = 17.5, noise_loudness = 0.92,
		color = Color("#7c4e36"), surface = 4,
	},
	VOX_VEIN_IRON: {
		name = "iron_vein", kind = "mine", hardness = 4.0, min_tier = 1,
		drop_id = "ferrous.bloom", base_qty = 2, noise_radius_m = 19.0, noise_loudness = 0.98,
		color = Color("#8d6552"), surface = 4,
	},
	VOX_VEIN_COPPER: {
		name = "copper_vein", kind = "mine", hardness = 3.2, min_tier = 1,
		drop_id = "cuprous.copper", base_qty = 2, noise_radius_m = 17.5, noise_loudness = 0.92,
		color = Color("#c87542"), surface = 4,
	},
	VOX_VEIN_TIN: {
		name = "tin_vein", kind = "mine", hardness = 2.6, min_tier = 1,
		drop_id = "cuprous.tin", base_qty = 2, noise_radius_m = 16.5, noise_loudness = 0.88,
		color = Color("#9ea9b5"), surface = 4,
	},
	VOX_VEIN_SILVER: {
		name = "silver_vein", kind = "mine", hardness = 4.5, min_tier = 2,
		drop_id = "noble.silver", base_qty = 1, noise_radius_m = 20.0, noise_loudness = 1.00,
		color = Color("#d8e2ee"), surface = 4,
	},
	VOX_VEIN_COAL: {
		name = "coal_vein", kind = "mine", hardness = 2.4, min_tier = 1,
		drop_id = "fuel.coal", base_qty = 2, noise_radius_m = 15.5, noise_loudness = 0.84,
		color = Color("#24262c"), surface = 2,
	},
	VOX_VEIN_FLINT: {
		name = "flint_vein", kind = "mine", hardness = 3.0, min_tier = 1,
		drop_id = "stone.flint", base_qty = 2, noise_radius_m = 17.0, noise_loudness = 0.90,
		color = Color("#464b54"), surface = 2,
	},
	VOX_VEIN_OBSIDIAN: {
		name = "obsidian_vein", kind = "mine", hardness = 5.5, min_tier = 2,
		drop_id = "glassy.obsidian", base_qty = 1, noise_radius_m = 21.0, noise_loudness = 1.05,
		color = Color("#231c30"), surface = 5,
	},
	VOX_MASONRY: {
		name = "masonry", kind = "mine", hardness = 4.5, min_tier = 1,
		drop_id = "add.lime", base_qty = 1, noise_radius_m = 18.0, noise_loudness = 0.94,
		color = Color("#717682"), surface = 2,
	},
	VOX_TIMBER: {
		name = "timber", kind = "mine", hardness = 2.5, min_tier = 1,
		drop_id = "wood.oak", base_qty = 1, noise_radius_m = 12.0, noise_loudness = 0.72,
		color = Color("#6a4b32"), surface = 3,
	},
	VOX_TORCH_GLOW: {
		name = "torch_flame", kind = "indestructible", hardness = 9999.0, min_tier = 99,
		drop_id = "", base_qty = 0, noise_radius_m = 2.0, noise_loudness = 0.1,
		color = Color("#ffaa38"), surface = 0, glow = true,
	},
}

const TOOL_DEFS: Dictionary = {
	"bare_hands": {tool_class = "hands", tier = 0, dig_power = 0.5, mine_power = 0.0, noise_mult = 0.5},
	"wooden_shovel": {tool_class = "shovel", tier = 1, dig_power = 1.2, mine_power = 0.0, noise_mult = 0.9},
	"iron_shovel": {tool_class = "shovel", tier = 2, dig_power = 2.2, mine_power = 0.0, noise_mult = 1.0},
	"iron_pickaxe": {tool_class = "pickaxe", tier = 1, dig_power = 0.6, mine_power = 1.6, noise_mult = 1.0},
	"steel_pickaxe": {tool_class = "pickaxe", tier = 2, dig_power = 0.8, mine_power = 2.8, noise_mult = 1.05},
	"deep_iron_pickaxe": {tool_class = "pickaxe", tier = 3, dig_power = 1.0, mine_power = 3.5, noise_mult = 1.10},
}

var data: SgData
var world_seed: int = 1337
var voxel_scale: float = 0.25
var damage_by_cell: Dictionary = {}    # "x,y,z" -> float
var deltas: Array[Dictionary] = []     # append-only VOXD edit log
var op_serial_by_slot: Dictionary = {} # int -> int
var stats_by_slot: Dictionary = {}     # int -> {dug, mined, strikes}


func _init(p_data: SgData, p_seed: int = 1337, p_voxel_scale: float = 0.25) -> void:
	data = p_data
	world_seed = p_seed
	voxel_scale = p_voxel_scale if (is_finite(p_voxel_scale) and p_voxel_scale > 0.01) else 0.25


static func apply_palette(volume: VoxelVolume) -> void:
	if volume == null:
		return
	for vid: int in BLOCK_DEFS.keys():
		var bd: Dictionary = BLOCK_DEFS[vid]
		var is_glow := bool(bd.get("glow", false))
		volume.set_palette_entry(vid, bd.color, 0.0, is_glow)
		volume.set_palette_surface(vid, int(bd.get("surface", 0)))


static func cell_key(cell: Vector3i) -> String:
	return "%d,%d,%d" % [cell.x, cell.y, cell.z]


func _next_serial(slot: int) -> int:
	var n := int(op_serial_by_slot.get(slot, 0)) + 1
	op_serial_by_slot[slot] = n
	return n


func _ensure_slot_stats(slot: int) -> Dictionary:
	if not stats_by_slot.has(slot):
		stats_by_slot[slot] = {dug = 0, mined = 0, strikes = 0}
	return stats_by_slot[slot]


func strike_voxel(
	slot: int,
	volume: VoxelVolume,
	cell: Vector3i,
	tool_id: String,
	skill: int = 40,
	stealth_sim: StealthSim = null,
	tick: int = 0
) -> Dictionary:
	if slot < 0:
		return {ok = false, error = "invalid_slot"}
	if tick < 0:
		return {ok = false, error = "invalid_tick"}
	if volume == null:
		return {ok = false, error = "null_volume"}
	if not TOOL_DEFS.has(tool_id):
		return {ok = false, error = "unknown_tool:%s" % tool_id}

	var sz: Vector3i = volume.get_size()
	if cell.y <= 0:
		return {ok = false, error = "bedrock_protected"}
	if cell.x < 0 or cell.z < 0 or cell.x >= sz.x or cell.y >= sz.y or cell.z >= sz.z:
		return {ok = false, error = "out_of_bounds"}

	var vox := volume.get_voxel(cell.x, cell.y, cell.z)
	if vox == VOX_AIR:
		return {ok = false, error = "empty_voxel"}
	if vox == VOX_BEDROCK:
		return {ok = false, error = "bedrock_protected"}
	if not BLOCK_DEFS.has(vox):
		return {ok = false, error = "unknown_voxel_id:%d" % vox}

	var blk: Dictionary = BLOCK_DEFS[vox]
	var bkind := String(blk.kind)
	if bkind == "indestructible":
		return {ok = false, error = "indestructible_voxel"}

	var tool: Dictionary = TOOL_DEFS[tool_id]
	var tclass := String(tool.tool_class)
	var ttier := int(tool.tier)

	var power := 0.0
	if bkind == "mine":
		if tclass != "pickaxe":
			return {ok = false, error = "wrong_tool:%s_cannot_mine_%s" % [tool_id, String(blk.name)]}
		if ttier < int(blk.min_tier):
			return {ok = false, error = "insufficient_tool_tier:need_%d_have_%d" % [int(blk.min_tier), ttier]}
		power = float(tool.mine_power)
	elif bkind == "dig":
		if tclass == "hands" and int(blk.min_tier) > 0:
			return {ok = false, error = "wrong_tool:bare_hands_cannot_dig_%s" % String(blk.name)}
		power = float(tool.dig_power)
		if power <= 0.0:
			return {ok = false, error = "wrong_tool:%s_cannot_dig_%s" % [tool_id, String(blk.name)]}

	var cl_skill := clampi(skill, 0, 100)
	var strike_dmg := power * (1.0 + float(cl_skill) * 0.0035)
	var ckey := cell_key(cell)
	var prev_dmg := float(damage_by_cell.get(ckey, 0.0))
	var new_dmg := prev_dmg + strike_dmg
	var hardness := float(blk.hardness)

	var st := _ensure_slot_stats(slot)
	st["strikes"] = int(st.strikes) + 1

	var world_pos := Vector3(
		(float(cell.x) + 0.5) * voxel_scale,
		(float(cell.y) + 0.5) * voxel_scale,
		(float(cell.z) + 0.5) * voxel_scale
	)
	var sound_res := {ok = false, heard_by = []}
	if stealth_sim != null:
		var s_rad := float(blk.noise_radius_m) * float(tool.noise_mult)
		var s_loud := float(blk.noise_loudness) * float(tool.noise_mult)
		var skind := "mining_strike" if bkind == "mine" else "digging_strike"
		sound_res = stealth_sim.emit_sound(slot, world_pos, s_rad, s_loud, skind, volume)

	var broken := new_dmg >= hardness
	if not broken:
		damage_by_cell[ckey] = new_dmg
		return {
			ok = true,
			broken = false,
			block_name = String(blk.name),
			kind = bkind,
			damage = new_dmg,
			hardness = hardness,
			hits_remaining = int(ceil((hardness - new_dmg) / maxf(0.01, strike_dmg))),
			drops = [],
			collision_updated = false,
			sound_heard_by = sound_res.get("heard_by", []),
		}

	var from_xz := Vector2i(maxi(0, cell.x - 2), maxi(0, cell.z - 2))
	var to_xz := Vector2i(mini(sz.x, cell.x + 3), mini(sz.z, cell.z + 3))
	var col_before: PackedVector3Array = volume.build_collision(from_xz, to_xz, voxel_scale, Vector3.ZERO)

	volume.set_voxel(cell.x, cell.y, cell.z, VOX_AIR)
	damage_by_cell.erase(ckey)

	var col_after: PackedVector3Array = volume.build_collision(from_xz, to_xz, voxel_scale, Vector3.ZERO)

	if bkind == "mine":
		st["mined"] = int(st.mined) + 1
	else:
		st["dug"] = int(st.dug) + 1

	deltas.append({
		tick = tick,
		slot = slot,
		x = cell.x,
		y = cell.y,
		z = cell.z,
		old_vox = vox,
		new_vox = VOX_AIR,
	})

	var serial := _next_serial(slot)
	var drop_id := String(blk.drop_id)
	var qty := int(blk.base_qty)
	var bonus_roll := RealmRng.draw_f01(world_seed, 1000 + slot, RealmRng.STREAM_PLR_GATHER, serial, 0)
	var bonus_threshold := clampf(0.15 + float(cl_skill) * 0.004, 0.10, 0.65)
	if bonus_roll < bonus_threshold:
		qty += 1
	var drops: Array[Dictionary] = []
	if drop_id != "" and qty > 0:
		var valid_repo_id := (data != null and data.has_crafting_id(drop_id))
		drops.append({
			item_id = drop_id,
			qty = qty,
			verified_repo_id = valid_repo_id,
			kind = "material" if (data != null and data.has_material(drop_id)) else "ingredient",
		})

	return {
		ok = true,
		broken = true,
		block_name = String(blk.name),
		kind = bkind,
		old_vox = vox,
		new_vox = VOX_AIR,
		drops = drops,
		collision_updated = true,
		collision_verts_before = col_before.size(),
		collision_verts_after = col_after.size(),
		sound_heard_by = sound_res.get("heard_by", []),
	}


func excavate_voxel(
	slot: int,
	volume: VoxelVolume,
	cell: Vector3i,
	tool_id: String,
	skill: int = 40,
	stealth_sim: StealthSim = null,
	tick: int = 0,
	max_strikes: int = 12
) -> Dictionary:
	if max_strikes <= 0:
		return {ok = false, error = "invalid_max_strikes", strikes_used = 0}
	var strikes := 0
	var last_res: Dictionary = {ok = false, error = "no_strikes"}
	for _i in max_strikes:
		strikes += 1
		last_res = strike_voxel(slot, volume, cell, tool_id, skill, stealth_sim, tick)
		if not bool(last_res.get("ok", false)):
			last_res["strikes_used"] = strikes
			return last_res
		if bool(last_res.get("broken", false)):
			last_res["strikes_used"] = strikes
			return last_res
	last_res["strikes_used"] = strikes
	return last_res


func replay_deltas(volume: VoxelVolume) -> int:
	if volume == null:
		return 0
	var sz: Vector3i = volume.get_size()
	var applied := 0
	for d: Dictionary in deltas:
		var x := int(d.x)
		var y := int(d.y)
		var z := int(d.z)
		if x >= 0 and y >= 1 and z >= 0 and x < sz.x and y < sz.y and z < sz.z:
			volume.set_voxel(x, y, z, int(d.new_vox))
			applied += 1
	return applied


## SaveGame `VOXD` chunk payload: ONLY voxel deltas and partial cell damage (ZERO base volume dump).
func to_voxd_dict() -> Dictionary:
	var dmg_out: Dictionary = {}
	var dkeys: Array = damage_by_cell.keys()
	dkeys.sort()
	for k: Variant in dkeys:
		dmg_out[String(k)] = float(damage_by_cell[k])
	return {
		schema_version = SCHEMA_VERSION,
		world_seed = world_seed,
		voxel_scale = voxel_scale,
		damage_by_cell = dmg_out,
		deltas = deltas.duplicate(true),
	}


func from_voxd_dict(d: Dictionary) -> Dictionary:
	var seed_p := SgData.as_int(d.get("world_seed", world_seed))
	if not bool(seed_p.ok):
		return {ok = false, error = "invalid_world_seed"}
	var vs_p := SgData.as_float(d.get("voxel_scale", voxel_scale))
	if not bool(vs_p.ok) or float(vs_p.value) <= 0.01:
		return {ok = false, error = "invalid_voxel_scale"}

	var dmg_clean: Dictionary = {}
	var dmg_map: Variant = d.get("damage_by_cell", {})
	if not (dmg_map is Dictionary):
		return {ok = false, error = "invalid_damage_map"}
	for k: Variant in (dmg_map as Dictionary).keys():
		var ks := SgData.as_string(k)
		if not bool(ks.ok):
			return {ok = false, error = "invalid_damage_key"}
		var vp := SgData.as_float((dmg_map as Dictionary)[k])
		if not bool(vp.ok) or float(vp.value) < 0.0:
			return {ok = false, error = "invalid_damage_value"}
		dmg_clean[String(ks.value)] = float(vp.value)

	var deltas_clean: Array[Dictionary] = []
	var dlist: Variant = d.get("deltas", [])
	if not (dlist is Array):
		return {ok = false, error = "invalid_deltas"}
	for item: Variant in (dlist as Array):
		if not (item is Dictionary):
			return {ok = false, error = "invalid_delta_row"}
		var row: Dictionary = item
		var sl_p := SgData.as_int(row.get("slot", -1))
		var tk_p := SgData.as_int(row.get("tick", 0))
		var xp := SgData.as_int(row.get("x", null))
		var yp := SgData.as_int(row.get("y", null))
		var zp := SgData.as_int(row.get("z", null))
		var ov_p := SgData.as_int(row.get("old_vox", 0))
		var nv_p := SgData.as_int(row.get("new_vox", 0))
		if not (bool(sl_p.ok) and bool(tk_p.ok) and bool(xp.ok) and bool(yp.ok) and bool(zp.ok) and bool(ov_p.ok) and bool(nv_p.ok)):
			return {ok = false, error = "invalid_delta_field_type"}
		if int(sl_p.value) < 0 or int(yp.value) <= 0 or int(tk_p.value) < 0 or int(ov_p.value) < 0 or int(nv_p.value) < 0:
			return {ok = false, error = "invalid_delta_slot_or_bedrock"}
		deltas_clean.append({
			tick = int(tk_p.value),
			slot = int(sl_p.value),
			x = int(xp.value),
			y = int(yp.value),
			z = int(zp.value),
			old_vox = int(ov_p.value),
			new_vox = int(nv_p.value),
		})

	world_seed = int(seed_p.value)
	voxel_scale = float(vs_p.value)
	damage_by_cell = dmg_clean
	deltas = deltas_clean
	return {ok = true, error = ""}


func to_slot_save_dict(slot: int) -> Dictionary:
	var st: Dictionary = stats_by_slot.get(slot, {dug = 0, mined = 0, strikes = 0})
	return {
		op_serial = int(op_serial_by_slot.get(slot, 0)),
		stats = {dug = int(st.dug), mined = int(st.mined), strikes = int(st.strikes)},
	}


func from_slot_save_dict(slot: int, d: Dictionary) -> Dictionary:
	if slot < 0:
		return {ok = false, error = "invalid_slot"}
	var ser_p := SgData.as_int(d.get("op_serial", 0))
	if not bool(ser_p.ok) or int(ser_p.value) < 0:
		return {ok = false, error = "invalid_serial_value"}
	var st_v: Variant = d.get("stats", {})
	if not (st_v is Dictionary):
		return {ok = false, error = "invalid_stats_row"}
	var sd: Dictionary = st_v
	var dp := SgData.as_int(sd.get("dug", 0))
	var mp := SgData.as_int(sd.get("mined", 0))
	var sp := SgData.as_int(sd.get("strikes", 0))
	if not (bool(dp.ok) and bool(mp.ok) and bool(sp.ok)) or int(dp.value) < 0 or int(mp.value) < 0 or int(sp.value) < 0:
		return {ok = false, error = "invalid_stats_value"}
	if int(ser_p.value) > 0:
		op_serial_by_slot[slot] = int(ser_p.value)
	else:
		op_serial_by_slot.erase(slot)
	if int(dp.value) > 0 or int(mp.value) > 0 or int(sp.value) > 0:
		stats_by_slot[slot] = {dug = int(dp.value), mined = int(mp.value), strikes = int(sp.value)}
	else:
		stats_by_slot.erase(slot)
	return {ok = true, error = ""}


func to_save_dict() -> Dictionary:
	var out := to_voxd_dict()
	var ser_out: Dictionary = {}
	var skeys: Array = op_serial_by_slot.keys()
	skeys.sort()
	for k: Variant in skeys:
		ser_out[str(k)] = int(op_serial_by_slot[k])

	var st_out: Dictionary = {}
	var stkeys: Array = stats_by_slot.keys()
	stkeys.sort()
	for k: Variant in stkeys:
		var s: Dictionary = stats_by_slot[k]
		st_out[str(k)] = {dug = int(s.dug), mined = int(s.mined), strikes = int(s.strikes)}

	out["op_serial_by_slot"] = ser_out
	out["stats_by_slot"] = st_out
	return out


func to_dict() -> Dictionary:
	return to_save_dict()


func state_hash() -> int:
	return SgData.hash64_variant(to_save_dict())


func from_save_dict(d: Dictionary) -> void:
	var res := DigMine.from_dict(d, data)
	if not bool(res.get("ok", false)) or res.get("kernel", null) == null:
		return
	var other: DigMine = res["kernel"]
	world_seed = other.world_seed
	voxel_scale = other.voxel_scale
	damage_by_cell = other.damage_by_cell
	deltas = other.deltas
	op_serial_by_slot = other.op_serial_by_slot
	stats_by_slot = other.stats_by_slot


static func from_dict(d: Variant, p_data: SgData) -> Dictionary:
	if not (d is Dictionary):
		return {ok = false, error = "dig_mine_not_dict", kernel = null}
	var src: Dictionary = d
	var dm := DigMine.new(p_data, 1337, 0.25)
	var vres := dm.from_voxd_dict(src)
	if not bool(vres.get("ok", false)):
		return {ok = false, error = String(vres.get("error", "invalid_voxd")), kernel = null}

	var ser_map: Variant = src.get("op_serial_by_slot", {})
	if not (ser_map is Dictionary):
		return {ok = false, error = "invalid_serial_map", kernel = null}
	for sk: Variant in (ser_map as Dictionary).keys():
		if not String(sk).is_valid_int() or String(sk).to_int() < 0:
			return {ok = false, error = "invalid_serial_slot", kernel = null}
		var sv_p := SgData.as_int((ser_map as Dictionary)[sk])
		if not bool(sv_p.ok) or int(sv_p.value) < 0:
			return {ok = false, error = "invalid_serial_value", kernel = null}
		dm.op_serial_by_slot[String(sk).to_int()] = int(sv_p.value)

	var st_map: Variant = src.get("stats_by_slot", {})
	if not (st_map is Dictionary):
		return {ok = false, error = "invalid_stats_map", kernel = null}
	for sk: Variant in (st_map as Dictionary).keys():
		if not String(sk).is_valid_int() or String(sk).to_int() < 0:
			return {ok = false, error = "invalid_stats_slot", kernel = null}
		var sv: Variant = (st_map as Dictionary)[sk]
		if not (sv is Dictionary):
			return {ok = false, error = "invalid_stats_row", kernel = null}
		var sd: Dictionary = sv
		var dp := SgData.as_int(sd.get("dug", 0))
		var mp := SgData.as_int(sd.get("mined", 0))
		var sp := SgData.as_int(sd.get("strikes", 0))
		if not (bool(dp.ok) and bool(mp.ok) and bool(sp.ok)) or int(dp.value) < 0 or int(mp.value) < 0 or int(sp.value) < 0:
			return {ok = false, error = "invalid_stats_value", kernel = null}
		dm.stats_by_slot[String(sk).to_int()] = {
			dug = int(dp.value),
			mined = int(mp.value),
			strikes = int(sp.value),
		}

	return {ok = true, error = "", kernel = dm}
