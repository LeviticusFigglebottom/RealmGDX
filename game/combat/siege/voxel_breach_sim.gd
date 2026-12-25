class_name VoxelBreachSim
extends RefCounted
## Real Physical Destructible Voxel Fortification & Siege Artillery Simulation (`game/combat/siege/`).
##
## Integrated natively with:
##   - `M8CityStructureBuilder` real `curtain_wall` & `gatehouse` `VoxelVolume` fortifications
##   - `SiegeEngineBuilder` 4 medieval siege engines (`counterweight_trebuchet`, `roofed_battering_ram`,
##     `siege_assault_tower`, `flaming_pitch_cauldron`)
##   - Deterministic integer fixed-point parabolic ballistics -> physical voxel crater carving +
##     strict 6-connected zero-floater collapse + grounded rubble talus deposition
##   - Live C++ `MatterSim` + `MatterRegistry` + `MatterRegion` + `BlameTable` incendiary pitch coupling
##   - Live `M8EconomySiege` wall integrity (`100% -> breached -> repaired`) & `NoticeFeed` breach alerts
##   - 2-Player (`slot 0` attacker vs `slot 1` defender) isolated `CommandOps` enforcement
##   - Lossless `$i64` + `VOXD` voxel-edit delta persistence (`export_state_dict` / `import_state_dict`)
##     packed cleanly into canonical `SaveGame` Format-3 `.rlmsav` envelopes.
##
## Strictly ZERO raw RNG, ZERO player singletons, ZERO raw input keys, ZERO var_to_bytes, ZERO to_dict/from_dict.

const SCHEMA_FORMAT := "realm-voxel-siege-voxd/1"
const SCHEMA_VERSION := 1
const VOX_SCALE := 1.0 / 16.0

## Fixed-point millivoxel ballistic constants (1000 mv = 1 voxel; pure integer determinism).
const FP_SCALE := 1000
const GRAVITY_MV := 420

const VALID_ROLES := ["attacker", "defender"]
const VALID_AMMO := ["stone_shot", "pitch_pot", "fire_pot", "greek_fire"]  # theme-lint: ok (canonical siege ammo tokens)
const INCENDIARY_AMMO := ["pitch_pot", "fire_pot", "greek_fire"]  # theme-lint: ok (canonical siege ammo tokens)

## Slot-scoped siege CommandOps registered via CommandOps.register(...).
const SIEGE_COMMANDS := [
	[&"siege_fire_trebuchet", CommandOps.Route.BUBBLE, ["engine_id", "target_x", "target_y", "target_z", "ammo_kind"]],
	[&"siege_ram_gate",       CommandOps.Route.BUBBLE, ["engine_id"]],
	[&"siege_pour_pitch",     CommandOps.Route.BUBBLE, ["cauldron_id", "target_x", "target_y", "target_z"]],
	[&"siege_repair_breach",  CommandOps.Route.BUBBLE, ["section_id", "coin_budget"]],
]

var world_seed: int = 1
var current_tick: int = 1000
var settlement_id: int = 0
var attacker_faction_id: int = 101
var knob_destruction: String = "full"             # schema: combat.destruction ("off", "light", "full")
var systems_fire_spread_enabled: bool = true      # schema: systems.fire_spread (bool, default true)

var next_engine_seq: int = 1
var next_event_seq: int = 1
var next_notice_seq: int = 1

## Per-slot isolated state (slot_id: int -> Dictionary). ZERO player singletons.
var slots: Dictionary = {}

## Deployed siege engines & defensive cauldrons (engine_id: int -> Dictionary; 64-bit IDs > 2^53).
var engines: Dictionary = {}

## Destructible fortification sections bound to real M8CityStructureBuilder geometry.
var sections: Dictionary = {}

## Compact VOXD voxel-edit deltas keyed by "x,y,z" -> {x, y, z, orig, cur, tag}.
var vox_deltas: Dictionary = {}

## Deterministic logs for ballistics, MatterSim ignitions, repairs, and commands.
var shot_log: Array = []
var fire_log: Array = []
var command_history: Array = []

## Live runtime bindings (non-serialized object references; re-attached after load).
var volume: VoxelVolume = null
var palette: VoxelPalette = null
var lot_origin: Vector3i = Vector3i.ZERO
var lot_size: Vector3i = Vector3i.ZERO
var ground_pad_depth: int = 12
var ground_y: int = 0
var structure_type: String = ""

var economy_siege: M8EconomySiege = null
var notice_feed: NoticeFeed = null
var matter_registry: MatterRegistry = null
var matter_region: MatterRegion = null
var matter_box_origin: Vector3i = Vector3i.ZERO
var matter_box_size: Vector3i = Vector3i.ZERO


func _init(seed_val: int = 1, start_tick: int = 1000) -> void:
	world_seed = seed_val
	current_tick = start_tick
	ensure_commands_registered()


func apply_knobs(overrides: Dictionary) -> void:
	if overrides.is_empty():
		return
	if overrides.has("combat.destruction"):
		var raw_d: Variant = overrides["combat.destruction"]
		if raw_d is String or raw_d is StringName:
			var dk := String(raw_d).strip_edges().to_lower()
			if dk in ["off", "light", "full"]:
				knob_destruction = dk
	if overrides.has("systems.fire_spread"):
		systems_fire_spread_enabled = bool(overrides["systems.fire_spread"])


static func ensure_commands_registered() -> void:
	for row: Array in SIEGE_COMMANDS:
		CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array)


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k in d.keys():
		out.append(int(k))
	out.sort()
	return out


static func _sorted_str_keys(d: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k in d.keys():
		out.append(String(k))
	out.sort()
	return out


static func _vox_key(x: int, y: int, z: int) -> String:
	return "%d,%d,%d" % [x, y, z]


func _alloc_entity_id(kind_tag: int, seq: int) -> int:
	# High-bit tagged 64-bit entity ID (> 2^53) to exercise lossless $i64 JSON encoding!
	return (kind_tag << 56) | (seq & 0x00FFFFFF)


# ===================================================================== Slot & Coupling Setup

func join_slot(player_slot: int, person_id: int, role: String, display_name: String = "", coin_cp: int = 500) -> Dictionary:
	if player_slot < 0 or player_slot >= SaveGame.SHARED_SECTION:
		return {"ok": false, "error": "invalid_player_slot"}
	if not (role in VALID_ROLES):
		return {"ok": false, "error": "invalid_siege_role"}
	slots[player_slot] = {
		"player_slot": player_slot,
		"person_id": person_id,
		"role": role,
		"display_name": display_name if display_name != "" else ("SiegeCmdr_%d" % player_slot),
		"coin_cp": maxi(0, coin_cp),
		"shots_fired": 0,
		"ram_strikes": 0,
		"pitch_pours": 0,
		"repairs_completed": 0,
		"voxels_destroyed": 0,
		"voxels_repaired": 0,
		"command_seq": 0,
	}
	if notice_feed != null and not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	return {"ok": true, "slot": (slots[player_slot] as Dictionary).duplicate(true)}


func is_slot_active(player_slot: int) -> bool:
	return slots.has(player_slot)


func get_slot_state(player_slot: int) -> Dictionary:
	if not slots.has(player_slot):
		return {}
	return (slots[player_slot] as Dictionary).duplicate(true)


func attach_economy_siege(econ: M8EconomySiege, p_settlement_id: int, p_attacker_faction: int = 101) -> void:
	economy_siege = econ
	settlement_id = p_settlement_id
	attacker_faction_id = p_attacker_faction


func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)
	if economy_siege != null and economy_siege.notice_feed == null:
		economy_siege.attach_notice_feed(feed)


## Binds a live `M8CityStructureBuilder.build(...)` `curtain_wall` or `gatehouse` fortification.
func bind_fortification(build_res: Dictionary, primary_section_id: String = "south_wall", vol_override: VoxelVolume = null) -> Dictionary:
	if not (build_res is Dictionary):
		return {"ok": false, "error": "invalid_fortification_build_result"}
	var resolved_vol: VoxelVolume = vol_override if vol_override != null else (build_res.get("volume", null) as VoxelVolume)
	if resolved_vol == null:
		return {"ok": false, "error": "missing_fortification_volume"}
	volume = resolved_vol
	palette = build_res["palette"] as VoxelPalette
	lot_origin = build_res["lot_origin"] as Vector3i
	lot_size = build_res["lot_size"] as Vector3i
	ground_pad_depth = int(build_res.get("ground_pad_depth", M8CityStructureBuilder.GROUND_PAD_DEPTH))
	ground_y = lot_origin.y - 1
	structure_type = String(build_res.get("type", "curtain_wall"))

	SiegeEngineBuilder.ensure_siege_groups_on_volume(volume, palette)

	# Register targetable fortification wall / gate section bounds from canonical M8CityStructureBuilder layout
	var sec_id := primary_section_id if (primary_section_id in M8EconomySiege.WALL_SECTIONS) else "south_wall"
	var bmin: Vector3i
	var bmax: Vector3i
	var bctr: Vector3i
	var kind := "curtain"

	if structure_type == "gatehouse":
		# Gatehouse central archway vault (lx = 54..74, y = 0..31, lz = 54..62)
		sec_id = "gatehouse"
		kind = "gate"
		bmin = lot_origin + Vector3i(53, 0, 52)
		bmax = lot_origin + Vector3i(75, 32, 63)
		bctr = lot_origin + Vector3i(64, 14, 58)
	else:
		# Solid West Wing of M8CityStructureBuilder `curtain_wall` (lx = 18..50, y = 0..48, lz = 46..67)!
		bmin = lot_origin + Vector3i(18, 0, 46)
		bmax = lot_origin + Vector3i(50, 48, 67)
		bctr = lot_origin + Vector3i(34, 14, 56)

	var init_vox := _count_solid_in_box(volume, bmin, bmax)
	sections[sec_id] = {
		"section_id": sec_id,
		"kind": kind,
		"structure_type": structure_type,
		"box_min": [bmin.x, bmin.y, bmin.z],
		"box_max": [bmax.x, bmax.y, bmax.z],
		"breach_center": [bctr.x, bctr.y, bctr.z],
		"initial_voxels": maxi(1, init_vox),
		"removed_voxels": 0,
		"rubble_voxels": 0,
		"repaired_voxels": 0,
		"integrity_bps": 10000,
		"breached": false,
		"passable": false,
		"volleys_taken": 0,
		"breach_depth_progress": 0,
	}
	return {"ok": true, "section_id": sec_id, "initial_voxels": init_vox, "breach_center": bctr}


## Installs a solid siege-time double-leaf iron-strapped oak gate sealing a `gatehouse` archway
## (blocking RigActor entry until battered open by a battering ram or burned by incendiary pitch!).
func install_siege_gate(section_id: String = "gatehouse") -> Dictionary:
	if volume == null or palette == null:
		return {"ok": false, "error": "no_bound_fortification"}
	if not sections.has(section_id):
		return {"ok": false, "error": "unknown_section_id"}
	var sec: Dictionary = sections[section_id]
	var mn_a: Array = sec["box_min"]
	var mx_a: Array = sec["box_max"]
	var gx0 := int(mn_a[0]) + 1
	var gx1 := int(mx_a[0]) - 1
	var gy0 := int(mn_a[1])
	var gy1 := int(mx_a[1]) - 1
	var gz0 := lot_origin.z + 56
	var gz1 := lot_origin.z + 60
	var mid_x := (gx0 + gx1) / 2

	var plank_g: StringName = &"plank" if palette.groups.has(&"plank") else &"wood"
	var oak_g: StringName = &"doak" if palette.groups.has(&"doak") else (&"oak" if palette.groups.has(&"oak") else plank_g)
	var iron_g: StringName = &"iron" if palette.groups.has(&"iron") else &"stone"

	var placed := 0
	for y in range(gy0, gy1 + 1):
		var is_strap := (y == gy0 + 4 or y == gy0 + 14 or y == gy0 + 24)
		var is_bar := (y >= gy0 + 11 and y <= gy0 + 13)
		for z in range(gz0, gz1 + 1):
			for x in range(gx0, gx1 + 1):
				var is_seam := (x == mid_x)
				var is_frame := (x <= gx0 + 1 or x >= gx1 - 1 or y <= gy0 + 1 or y >= gy1 - 1)
				var g: StringName = plank_g
				if is_strap and (z == gz0 or z == gz1):
					g = iron_g
				elif is_seam or is_frame or (is_bar and z == gz0):
					g = oak_g
				var id := palette.pick(g, x, y, z)
				volume.set_voxel(x, y, z, id)
				placed += 1

	# Recount solid gate voxels as pre-siege baseline (do not record gate installation as damage delta!)
	sec["initial_voxels"] = maxi(1, _count_solid_in_box(volume, Vector3i(gx0, gy0, gz0), Vector3i(gx1, gy1, gz1)))
	sec["box_min"] = [gx0, gy0, gz0]
	sec["box_max"] = [gx1, gy1, gz1]
	sec["breach_center"] = [mid_x, gy0 + 12, (gz0 + gz1) / 2]
	sec["integrity_bps"] = 10000
	sec["breached"] = false
	sec["passable"] = false
	return {"ok": true, "section_id": section_id, "gate_voxels": placed}


## Registers a deployed siege engine or defensive parapet cauldron owned by `owner_slot`.
func register_engine(
	owner_slot: int,
	engine_kind: String,
	anchor_pos: Vector3i,
	facing: Vector3i = Vector3i(0, 0, -1),
	target_section_id: String = "south_wall"
) -> Dictionary:
	if not is_slot_active(owner_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var role := String((slots[owner_slot] as Dictionary)["role"])
	var is_defensive := (engine_kind == "flaming_pitch_cauldron")
	if is_defensive and role != "defender":
		return {"ok": false, "error": "only_defender_owns_pitch_cauldron"}
	if (not is_defensive) and role != "attacker":
		return {"ok": false, "error": "only_attacker_owns_siege_artillery"}

	var eid := _alloc_entity_id(0x22, next_engine_seq)
	next_engine_seq += 1
	engines[eid] = {
		"engine_id": eid,
		"owner_slot": owner_slot,
		"kind": engine_kind,
		"anchor_pos": [anchor_pos.x, anchor_pos.y, anchor_pos.z],
		"facing": [facing.x, facing.y, facing.z],
		"target_section_id": target_section_id,
		"shots_fired": 0,
		"stone_ammo": 20,
		"pitch_ammo": 8,
		"hp": 100,
	}
	return {"ok": true, "engine_id": eid, "engine": (engines[eid] as Dictionary).duplicate(true)}


## Initializes a live C++ `MatterRegion` over a sub-volume (e.g. wooden gatehouse gate or battering ram roof)
## so incendiary pitch pots & defensive boiling pitch run real C++ MatterSim fire/smoke/char with BlameTable!
func bind_matter_zone(box_origin: Vector3i, box_size: Vector3i, p_registry: MatterRegistry = null) -> Dictionary:
	if volume == null or palette == null:
		return {"ok": false, "error": "no_bound_fortification"}
	var vsz := volume.get_size()
	var orig := box_origin.clamp(Vector3i.ZERO, vsz - Vector3i.ONE)
	var bsz := box_size.min(vsz - orig)
	if bsz.x < 8 or bsz.y < 8 or bsz.z < 8:
		return {"ok": false, "error": "matter_zone_too_small"}

	# Use a clean compact MatterSim-safe palette copy so add_custom_shades ALWAYS fits <= 255!
	var m_pal := palette.clone_with_same_ids()
	matter_registry = p_registry if p_registry != null else MatterRegistry.new().load_all()
	matter_region = MatterRegion.new()
	matter_region.create_from_volume(volume, m_pal, orig, bsz, matter_registry, false)
	matter_region.settle(6)
	matter_box_origin = orig
	matter_box_size = bsz
	return {"ok": true, "origin": orig, "size": bsz, "materials": matter_registry.count()}


# ===================================================================== CommandOps Unified Dispatch

func submit_command(player_slot: int, op: StringName, args: Dictionary) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	match op:
		&"siege_fire_trebuchet":
			return fire_trebuchet(
				player_slot,
				int(args["engine_id"]),
				Vector3i(int(args["target_x"]), int(args["target_y"]), int(args["target_z"])),
				String(args["ammo_kind"])
			)
		&"siege_ram_gate":
			return strike_ram(player_slot, int(args["engine_id"]))
		&"siege_pour_pitch":
			return pour_boiling_pitch(
				player_slot,
				int(args["cauldron_id"]),
				Vector3i(int(args["target_x"]), int(args["target_y"]), int(args["target_z"]))
			)
		&"siege_repair_breach":
			return repair_breach(player_slot, String(args["section_id"]), int(args["coin_budget"]))
		_:
			return {"ok": false, "error": "unsupported_siege_op"}


# ===================================================================== 1. Fixed-Point Ballistics & Trebuchet Fire

## Pure integer fixed-point parabolic trajectory solver (millivoxels, 100% deterministic).
func compute_ballistic_arc(muzzle: Vector3i, target: Vector3i, vol_ref: VoxelVolume = null) -> Dictionary:
	var dx := target.x - muzzle.x
	var dy := target.y - muzzle.y
	var dz := target.z - muzzle.z
	var horiz_sq := dx * dx + dz * dz
	var horiz := int(isqrt(maxi(1, horiz_sq)))
	var steps := clampi(maxi(18, horiz / 2), 18, 44)

	var vx_mv := (dx * FP_SCALE) / steps
	var vz_mv := (dz * FP_SCALE) / steps
	var vy_mv := (dy * FP_SCALE + (GRAVITY_MV * steps * steps) / 2) / steps

	var arc_points: Array = []
	var impact_pos := target
	var hit_solid := false
	var apex_y := muzzle.y
	var hit_step := steps

	var vsz := vol_ref.get_size() if vol_ref != null else Vector3i.ZERO
	var prev_pt := muzzle
	arc_points.append([muzzle.x, muzzle.y, muzzle.z])

	for t in range(1, steps + 8):
		var px := muzzle.x + (vx_mv * t) / FP_SCALE
		var pz := muzzle.z + (vz_mv * t) / FP_SCALE
		var py := muzzle.y + (vy_mv * t - (GRAVITY_MV * t * t) / 2) / FP_SCALE
		var pt := Vector3i(px, py, pz)
		apex_y = maxi(apex_y, py)

		if vol_ref != null and t >= 4:
			# Sub-sample integer steps between prev_pt and pt so fast stone shots never tunnel through thin walls!
			var sub_n := maxi(1, absi(pt.x - prev_pt.x) + absi(pt.y - prev_pt.y) + absi(pt.z - prev_pt.z))
			for s in range(1, sub_n + 1):
				var sx := prev_pt.x + ((pt.x - prev_pt.x) * s) / sub_n
				var sy := prev_pt.y + ((pt.y - prev_pt.y) * s) / sub_n
				var sz := prev_pt.z + ((pt.z - prev_pt.z) * s) / sub_n
				if sx >= 0 and sy >= 0 and sz >= 0 and sx < vsz.x and sy < vsz.y and sz < vsz.z:
					if vol_ref.get_voxel(sx, sy, sz) != 0 and sy >= ground_y:
						impact_pos = Vector3i(sx, sy, sz)
						hit_solid = true
						hit_step = t
						arc_points.append([sx, sy, sz])
						break
			if hit_solid:
				break
		arc_points.append([pt.x, pt.y, pt.z])
		prev_pt = pt
		if py <= ground_y:
			impact_pos = Vector3i(px, maxi(ground_y + 1, py), pz)
			hit_step = t
			break

	return {
		"ok": true,
		"muzzle": [muzzle.x, muzzle.y, muzzle.z],
		"target": [target.x, target.y, target.z],
		"impact_pos": impact_pos,
		"hit_solid": hit_solid,
		"flight_steps": hit_step,
		"apex_y": apex_y,
		"launch_vel_mv": [vx_mv, vy_mv, vz_mv],
		"arc_points": arc_points,
	}


## Integer square root for pure fixed-point math (ZERO float nondeterminism).
static func isqrt(n: int) -> int:
	if n <= 0:
		return 0
	var x := n
	var y := (x + 1) >> 1
	while y < x:
		x = y
		y = (x + n / x) >> 1
	return x


func fire_trebuchet(player_slot: int, engine_id: int, target: Vector3i, ammo_kind: String = "stone_shot") -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var sl: Dictionary = slots[player_slot]
	if String(sl["role"]) != "attacker":
		return {"ok": false, "error": "role_forbidden_attacker_only"}
	if not engines.has(engine_id):
		return {"ok": false, "error": "unknown_engine_id"}
	var eng: Dictionary = engines[engine_id]
	if int(eng["owner_slot"]) != player_slot:
		return {"ok": false, "error": "not_engine_owner"}
	if String(eng["kind"]) != "counterweight_trebuchet":
		return {"ok": false, "error": "engine_not_trebuchet"}
	if not (ammo_kind in VALID_AMMO):
		return {"ok": false, "error": "invalid_ammo_kind"}
	if volume == null:
		return {"ok": false, "error": "no_bound_fortification"}

	var ammo_key := "stone_ammo" if ammo_kind == "stone_shot" else "pitch_ammo"
	if int(eng[ammo_key]) <= 0:
		return {"ok": false, "error": "out_of_ammunition"}

	var sec_id := String(eng.get("target_section_id", "south_wall"))
	if not sections.has(sec_id):
		return {"ok": false, "error": "unknown_target_section"}
	var sec: Dictionary = sections[sec_id]

	eng[ammo_key] = int(eng[ammo_key]) - 1
	eng["shots_fired"] = int(eng["shots_fired"]) + 1
	sl["shots_fired"] = int(sl["shots_fired"]) + 1
	sl["command_seq"] = int(sl["command_seq"]) + 1
	current_tick += 6

	var anc: Array = eng["anchor_pos"]
	var muzzle := Vector3i(int(anc[0]), int(anc[1]), int(anc[2]))
	var arc := compute_ballistic_arc(muzzle, target, volume)
	var impact: Vector3i = arc["impact_pos"]

	var shot_seq := next_event_seq
	next_event_seq += 1

	var removed_vox := 0
	var rubble_vox := 0
	var floating_after := 0
	var matter_res := {}

	if ammo_kind == "stone_shot":
		var bctr_a: Array = sec["breach_center"]
		var bctr := Vector3i(int(bctr_a[0]), int(bctr_a[1]), int(bctr_a[2]))
		var volley_n := int(sec["volleys_taken"]) + 1
		sec["volleys_taken"] = volley_n

		# Each successive stone volley penetrates deeper through the 21-vox curtain wall thickness!
		var bmin_a: Array = sec["box_min"]
		var bmax_a: Array = sec["box_max"]
		var z_front := int(bmax_a[2])
		var z_back := int(bmin_a[2])
		var carve_center := impact
		# Pull successive volleys cleanly inward through the breach shaft so sustained bombardment punches all the way through!
		var depth_span := maxi(1, z_front - z_back)
		var target_z := z_front - mini(depth_span, 4 + (volley_n - 1) * 7)
		carve_center.z = clampi(mini(impact.z, target_z), z_back, z_front)
		carve_center.x = clampi(impact.x, int(bmin_a[0]) + 4, int(bmax_a[0]) - 4)
		carve_center.y = clampi(impact.y, ground_y + 7, ground_y + 22)

		var cr := _carve_crater_and_ground(carve_center, Vector3i(10, 14, 9), bctr, "stone", shot_seq, volley_n >= 3)
		removed_vox = int(cr["removed_vox"])
		rubble_vox = int(cr["rubble_vox"])
		floating_after = int(cr["floating_after"])
		sec["removed_voxels"] = int(sec["removed_voxels"]) + removed_vox
		sec["rubble_voxels"] = int(sec["rubble_voxels"]) + rubble_vox
		sl["voxels_destroyed"] = int(sl["voxels_destroyed"]) + removed_vox
	else:
		# Incendiary pitch/fire pot: light masonry chip + live C++ MatterSim fire/smoke/char with BlameTable attribution!
		var bctr_a: Array = sec["breach_center"]
		var bctr := Vector3i(int(bctr_a[0]), int(bctr_a[1]), int(bctr_a[2]))
		var cr := _carve_crater_and_ground(impact, Vector3i(4, 4, 4), bctr, "stone", shot_seq, false)
		removed_vox = int(cr["removed_vox"])
		rubble_vox = int(cr["rubble_vox"])
		floating_after = int(cr["floating_after"])
		matter_res = _ignite_matter_pitch(int(sl["person_id"]), &"siege_pitch_pot", impact, 5.0, 60)

	var econ_res := _sync_section_integrity_and_economy(sec_id, "trebuchet" if ammo_kind == "stone_shot" else "fire_pots", 1, player_slot)

	var rec := {
		"event_id": _alloc_entity_id(0x23, shot_seq),
		"kind": "trebuchet_" + ammo_kind,
		"player_slot": player_slot,
		"engine_id": engine_id,
		"section_id": sec_id,
		"ammo_kind": ammo_kind,
		"muzzle": arc["muzzle"],
		"target": arc["target"],
		"impact": [impact.x, impact.y, impact.z],
		"apex_y": int(arc["apex_y"]),
		"flight_steps": int(arc["flight_steps"]),
		"removed_vox": removed_vox,
		"carved_voxels": removed_vox,
		"rubble_vox": rubble_vox,
		"floating_after": floating_after,
		"integrity_bps": int(sec["integrity_bps"]),
		"breached": bool(sec["breached"]),
		"passable": bool(sec["passable"]),
		"tick": current_tick,
	}
	shot_log.append(rec)
	command_history.append({
		"op": "siege_fire_trebuchet",
		"player_slot": player_slot,
		"engine_id": engine_id,
		"ammo_kind": ammo_kind,
		"impact": [impact.x, impact.y, impact.z],
		"tick": current_tick,
	})

	return {
		"ok": true,
		"event_id": int(rec["event_id"]),
		"impact_pos": impact,
		"arc_points": arc["arc_points"],
		"apex_y": int(arc["apex_y"]),
		"flight_steps": int(arc["flight_steps"]),
		"removed_vox": removed_vox,
		"carved_voxels": removed_vox,
		"rubble_vox": rubble_vox,
		"floating_after": floating_after,
		"integrity_bps": int(sec["integrity_bps"]),
		"breached": bool(sec["breached"]),
		"passable": bool(sec["passable"]),
		"economy_res": econ_res,
		"matter_res": matter_res,
	}


# ===================================================================== 2. Roofed Battering Ram Gate Breaching

func strike_ram(player_slot: int, engine_id: int) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var sl: Dictionary = slots[player_slot]
	if String(sl["role"]) != "attacker":
		return {"ok": false, "error": "role_forbidden_attacker_only"}
	if not engines.has(engine_id):
		return {"ok": false, "error": "unknown_engine_id"}
	var eng: Dictionary = engines[engine_id]
	if int(eng["owner_slot"]) != player_slot:
		return {"ok": false, "error": "not_engine_owner"}
	if String(eng["kind"]) != "roofed_battering_ram":
		return {"ok": false, "error": "engine_not_battering_ram"}
	if volume == null:
		return {"ok": false, "error": "no_bound_fortification"}

	var sec_id := String(eng.get("target_section_id", "gatehouse"))
	if not sections.has(sec_id):
		return {"ok": false, "error": "unknown_target_section"}
	var sec: Dictionary = sections[sec_id]

	eng["shots_fired"] = int(eng["shots_fired"]) + 1
	sl["ram_strikes"] = int(sl["ram_strikes"]) + 1
	sl["command_seq"] = int(sl["command_seq"]) + 1
	current_tick += 4

	var strike_seq := next_event_seq
	next_event_seq += 1
	var volley_n := int(sec["volleys_taken"]) + 1
	sec["volleys_taken"] = volley_n

	var bctr_a: Array = sec["breach_center"]
	var bctr := Vector3i(int(bctr_a[0]), int(bctr_a[1]), int(bctr_a[2]))
	var rad := Vector3i(8 + mini(3, volley_n), 13 + mini(5, volley_n * 2), 6)
	var mat_kind := "timber" if String(sec["kind"]) == "gate" else "stone"

	var cr := _carve_crater_and_ground(bctr, rad, bctr, mat_kind, strike_seq, volley_n >= 3)
	var removed_vox := int(cr["removed_vox"])
	var rubble_vox := int(cr["rubble_vox"])
	var floating_after := int(cr["floating_after"])
	sec["removed_voxels"] = int(sec["removed_voxels"]) + removed_vox
	sec["rubble_voxels"] = int(sec["rubble_voxels"]) + rubble_vox
	sl["voxels_destroyed"] = int(sl["voxels_destroyed"]) + removed_vox

	var econ_res := _sync_section_integrity_and_economy(sec_id, "battering_ram", 1, player_slot)

	var rec := {
		"event_id": _alloc_entity_id(0x23, strike_seq),
		"kind": "battering_ram_strike",
		"player_slot": player_slot,
		"engine_id": engine_id,
		"section_id": sec_id,
		"impact": [bctr.x, bctr.y, bctr.z],
		"removed_vox": removed_vox,
		"rubble_vox": rubble_vox,
		"floating_after": floating_after,
		"integrity_bps": int(sec["integrity_bps"]),
		"breached": bool(sec["breached"]),
		"passable": bool(sec["passable"]),
		"tick": current_tick,
	}
	shot_log.append(rec)
	command_history.append({
		"op": "siege_ram_gate",
		"player_slot": player_slot,
		"engine_id": engine_id,
		"section_id": sec_id,
		"tick": current_tick,
	})

	return {
		"ok": true,
		"event_id": int(rec["event_id"]),
		"impact_pos": bctr,
		"removed_vox": removed_vox,
		"carved_voxels": removed_vox,
		"rubble_vox": rubble_vox,
		"floating_after": floating_after,
		"integrity_bps": int(sec["integrity_bps"]),
		"breached": bool(sec["breached"]),
		"passable": bool(sec["passable"]),
		"economy_res": econ_res,
	}


# ===================================================================== 3. Defensive Boiling Pitch Pour (MatterSim + BlameTable)

func pour_boiling_pitch(player_slot: int, cauldron_id: int, target: Vector3i) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var sl: Dictionary = slots[player_slot]
	if String(sl["role"]) != "defender":
		return {"ok": false, "error": "role_forbidden_defender_only"}
	if not engines.has(cauldron_id):
		return {"ok": false, "error": "unknown_cauldron_id"}
	var eng: Dictionary = engines[cauldron_id]
	if int(eng["owner_slot"]) != player_slot:
		return {"ok": false, "error": "not_defender_owner"}
	if String(eng["kind"]) != "flaming_pitch_cauldron":
		return {"ok": false, "error": "engine_not_pitch_cauldron"}
	if int(eng["pitch_ammo"]) <= 0:
		return {"ok": false, "error": "out_of_boiling_pitch"}

	eng["pitch_ammo"] = int(eng["pitch_ammo"]) - 1
	eng["shots_fired"] = int(eng["shots_fired"]) + 1
	sl["pitch_pours"] = int(sl["pitch_pours"]) + 1
	sl["command_seq"] = int(sl["command_seq"]) + 1
	current_tick += 5

	var matter_res := _ignite_matter_pitch(int(sl["person_id"]), &"siege_boiling_pitch", target, 5.5, 60)

	# Damage attacker battering ram HP if poured onto it
	var ram_damaged_id := 0
	for eid: int in _sorted_int_keys(engines):
		var e: Dictionary = engines[eid]
		if String(e["kind"]) == "roofed_battering_ram":
			e["hp"] = maxi(0, int(e["hp"]) - 28)
			ram_damaged_id = eid
			break

	command_history.append({
		"op": "siege_pour_pitch",
		"player_slot": player_slot,
		"cauldron_id": cauldron_id,
		"target": [target.x, target.y, target.z],
		"tick": current_tick,
	})
	return {
		"ok": true,
		"cauldron_id": cauldron_id,
		"target": target,
		"ram_damaged_id": ram_damaged_id,
		"matter_res": matter_res,
	}


# ===================================================================== 4. Defender Breach Repair (Physical Voxel Rebuild + M8EconomySiege)

func repair_breach(player_slot: int, section_id: String, coin_budget: int) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var sl: Dictionary = slots[player_slot]
	if String(sl["role"]) != "defender":
		return {"ok": false, "error": "role_forbidden_defender_only"}
	if coin_budget <= 0:
		return {"ok": false, "error": "invalid_coin_budget"}
	if int(sl["coin_cp"]) < coin_budget:
		return {"ok": false, "error": "insufficient_defender_coin"}
	if not sections.has(section_id):
		return {"ok": false, "error": "unknown_section_id"}
	var sec: Dictionary = sections[section_id]
	if int(sec["integrity_bps"]) >= 10000 and not bool(sec["breached"]):
		return {"ok": false, "error": "section_already_intact"}

	sl["command_seq"] = int(sl["command_seq"]) + 1
	current_tick += 8

	# Lift active barrage pause on M8EconomySiege if currently marked under_siege so defender masonry repair applies cleanly
	var econ_res := {"ok": true, "coupled": false}
	if economy_siege != null and settlement_id != 0 and economy_siege.fortifications.has(settlement_id):
		if bool((economy_siege.fortifications[settlement_id] as Dictionary)["under_siege"]):
			economy_siege.lift_siege(settlement_id)
		econ_res = economy_siege.repair_wall(player_slot, settlement_id, section_id, coin_budget)
		if not bool(econ_res.get("ok", false)):
			return econ_res
		econ_res["coupled"] = true

	var spent := int(econ_res.get("coin_spent", coin_budget))
	sl["coin_cp"] = maxi(0, int(sl["coin_cp"]) - spent)
	sl["repairs_completed"] = int(sl["repairs_completed"]) + 1

	# Physically rebuild damaged wall/gate voxels directly in VoxelVolume from recorded VOXD deltas!
	var rebuilt := 0
	var rubble_cleared := 0
	if volume != null and palette != null:
		var repair_mat_g: StringName = &"freshoak" if (String(sec["kind"]) == "gate" and palette.groups.has(&"freshoak")) else (
			&"plank" if String(sec["kind"]) == "gate" else (&"ashlar" if palette.groups.has(&"ashlar") else &"stone"))
		var bmin_a: Array = sec["box_min"]
		var bmax_a: Array = sec["box_max"]
		var restore_frac := clampf(float(spent) / 200.0, 0.35, 1.0)
		var keys := _sorted_str_keys(vox_deltas)
		var repair_candidates: Array = []
		for dk: String in keys:
			var rec: Dictionary = vox_deltas[dk]
			var rx := int(rec["x"])
			var ry := int(rec["y"])
			var rz := int(rec["z"])
			if int(rec["orig"]) != 0 and int(rec["cur"]) == 0:
				if rx >= int(bmin_a[0]) - 6 and rx <= int(bmax_a[0]) + 6 and rz >= int(bmin_a[2]) - 6 and rz <= int(bmax_a[2]) + 6:
					repair_candidates.append(rec)
			elif int(rec["orig"]) == 0 and int(rec["cur"]) != 0 and String(rec.get("tag", "")) == "rubble":
				# Clear loose breach rubble inside rebuild footprint
				if rx >= int(bmin_a[0]) - 6 and rx <= int(bmax_a[0]) + 6 and rz >= int(bmin_a[2]) - 10 and rz <= int(bmax_a[2]) + 10:
					_set_tracked_voxel(rx, ry, rz, 0, "repaired_clear")
					rubble_cleared += 1

		# Rebuild bottom-up (y ascending) so every restored repair block is strictly 6-connected to ground!
		repair_candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if int(a["y"]) != int(b["y"]):
				return int(a["y"]) < int(b["y"])
			if int(a["z"]) != int(b["z"]):
				return int(a["z"]) < int(b["z"])
			return int(a["x"]) < int(b["x"])
		)
		var target_rebuilds := int(ceil(float(repair_candidates.size()) * restore_frac))
		for i in mini(target_rebuilds, repair_candidates.size()):
			var rec: Dictionary = repair_candidates[i]
			var rx := int(rec["x"])
			var ry := int(rec["y"])
			var rz := int(rec["z"])
			var new_id := palette.pick(repair_mat_g, rx, ry, rz)
			_set_tracked_voxel(rx, ry, rz, new_id, "repaired_masonry")
			rebuilt += 1

		# Ensure zero floaters after partial rebuild
		var flt_chk := _collapse_floating_voxels_only()
		if int(flt_chk["detached"]) > 0:
			rebuilt = maxi(0, rebuilt - int(flt_chk["detached"]))

	sec["repaired_voxels"] = int(sec["repaired_voxels"]) + rebuilt
	sl["voxels_repaired"] = int(sl["voxels_repaired"]) + rebuilt

	# Recompute physical integrity & sync with M8EconomySiege
	var bmin_v := Vector3i(int((sec["box_min"] as Array)[0]), int((sec["box_min"] as Array)[1]), int((sec["box_min"] as Array)[2]))
	var bmax_v := Vector3i(int((sec["box_max"] as Array)[0]), int((sec["box_max"] as Array)[1]), int((sec["box_max"] as Array)[2]))
	var cur_solid := _count_solid_in_box(volume, bmin_v, bmax_v) if volume != null else 0
	var init_v := maxi(1, int(sec["initial_voxels"]))
	var phys_bps := clampi((cur_solid * 10000) / init_v, 0, 10000)
	if economy_siege != null and settlement_id != 0 and bool(econ_res.get("coupled", false)):
		var e_hp := float(econ_res.get("hp_after", 100.0))
		sec["integrity_bps"] = clampi(int(round(e_hp * 100.0)), 0, 10000)
		sec["breached"] = bool(econ_res.get("section_breached", false))
	else:
		sec["integrity_bps"] = phys_bps
		sec["breached"] = phys_bps < 5000
	sec["passable"] = _evaluate_breach_passable(sec)

	command_history.append({
		"op": "siege_repair_breach",
		"player_slot": player_slot,
		"section_id": section_id,
		"coin_spent": spent,
		"rebuilt_voxels": rebuilt,
		"tick": current_tick,
	})

	return {
		"ok": true,
		"section_id": section_id,
		"coin_spent": spent,
		"rebuilt_voxels": rebuilt,
		"rubble_cleared": rubble_cleared,
		"integrity_bps": int(sec["integrity_bps"]),
		"breached": bool(sec["breached"]),
		"passable": bool(sec["passable"]),
		"economy_res": econ_res,
	}


# ===================================================================== Physical Voxel Carving, Collapse & Rubble Talus

func _set_tracked_voxel(x: int, y: int, z: int, new_id: int, tag: String) -> void:
	if volume == null:
		return
	var sz := volume.get_size()
	if x < 0 or y < 0 or z < 0 or x >= sz.x or y >= sz.y or z >= sz.z:
		return
	var prev_id := volume.get_voxel(x, y, z)
	if prev_id == new_id:
		return
	var key := _vox_key(x, y, z)
	var orig_id := prev_id
	if vox_deltas.has(key):
		orig_id = int((vox_deltas[key] as Dictionary)["orig"])
	volume.set_voxel(x, y, z, new_id)
	if new_id == orig_id:
		vox_deltas.erase(key)
	else:
		vox_deltas[key] = {
			"x": x,
			"y": y,
			"z": z,
			"orig": orig_id,
			"cur": new_id,
			"tag": tag,
		}


func _carve_crater_and_ground(
	center: Vector3i,
	radii: Vector3i,
	breach_ctr: Vector3i,
	mat_kind: String,
	shot_seq: int,
	open_full_breach: bool
) -> Dictionary:
	if knob_destruction == "off":
		return {
			"removed_vox": 0,
			"carved_voxels": 0,
			"detached_floaters": 0,
			"rubble_vox": 0,
			"floating_after": 0,
			"destruction_disabled": true,
		}
	var eff_radii := radii
	var eff_open_full := open_full_breach
	if knob_destruction == "light":
		eff_radii = Vector3i(maxi(2, radii.x / 2), maxi(2, radii.y / 2), maxi(2, radii.z / 2))
		eff_open_full = false
	var vsz := volume.get_size()
	var rx := maxi(2, eff_radii.x)
	var ry := maxi(2, eff_radii.y)
	var rz := maxi(2, eff_radii.z)

	var x_min := clampi(center.x - rx - 3, lot_origin.x + 1, lot_origin.x + lot_size.x - 2)
	var x_max := clampi(center.x + rx + 3, lot_origin.x + 1, lot_origin.x + lot_size.x - 2)
	var y_min := ground_y + 1
	var y_max := clampi(center.y + ry + 6, ground_y + 1, lot_origin.y + lot_size.y - 2)
	var z_min := clampi(center.z - rz - 3, lot_origin.z + 1, lot_origin.z + lot_size.z - 2)
	var z_max := clampi(center.z + rz + 3, lot_origin.z + 1, lot_origin.z + lot_size.z - 2)

	var removed := 0

	# 1. Irregular jagged masonry crater carving (course-stepped deterministic noise so breach looks broken, not spherical!)
	for y in range(y_min, y_max + 1):
		var dy := float(y - center.y) / float(ry)
		# Taper slightly narrower toward top like a collapsed medieval arch breach
		var top_pinch := 1.0 + maxf(0.0, dy) * 0.25
		for z in range(z_min, z_max + 1):
			var dz := float(z - center.z) / float(rz)
			for x in range(x_min, x_max + 1):
				if volume.get_voxel(x, y, z) == 0:
					continue
				var dx := (float(x - center.x) / float(rx)) * top_pinch
				var d2 := dx * dx + dy * dy + dz * dz
				var course_jag := (VoxelVolume.hash3(x / 2 + shot_seq * 7, y / 3, z / 2 + world_seed % 97) - 0.5) * 0.38
				if d2 + course_jag <= 1.0:
					_set_tracked_voxel(x, y, z, 0, "breach_crater")
					removed += 1

	# 2. On sustained bombardment (eff_open_full), punch clean jagged V-notch breach daylight all the way
	# through the full wall thickness AND upper crenellated battlements (leaving broken stone cheeks, 0 floaters)!
	if eff_open_full:
		var bx0 := clampi(breach_ctr.x - 12, lot_origin.x + 2, lot_origin.x + lot_size.x - 3)
		var bx1 := clampi(breach_ctr.x + 12, lot_origin.x + 2, lot_origin.x + lot_size.x - 3)
		var bz0 := clampi(breach_ctr.z - 12, lot_origin.z + 2, lot_origin.z + lot_size.z - 3)
		var bz1 := clampi(breach_ctr.z + 15, lot_origin.z + 2, lot_origin.z + lot_size.z - 3)
		var top_y := lot_origin.y + lot_size.y - 2
		for y in range(ground_y + 1, top_y + 1):
			var h_above := y - ground_y
			for z in range(bz0, bz1 + 1):
				for x in range(bx0 - 5, bx1 + 6):
					if volume.get_voxel(x, y, z) == 0:
						continue
					var dist_x := absi(x - breach_ctr.x)
					var jag := int(VoxelVolume.hash3(x + shot_seq * 11, y / 3, z) * 4.0)
					# Clear walkable core >= 18 vox wide at base, flaring out in a jagged V-notch through upper battlements!
					var half_w := 9 + (2 if h_above <= 32 else (2 + mini(7, (h_above - 32) / 4)))
					if dist_x <= half_w - (jag if dist_x >= 8 else 0):
						_set_tracked_voxel(x, y, z, 0, "breach_corridor")
						removed += 1

	# 3. Full-lot 6-connected BFS grounding pass: detach ANY floating wall fragment / overhanging merlon & convert to rubble!
	var col_res := _collapse_floating_voxels_only()
	var detached := int(col_res["detached"])
	removed += detached

	# 4. Deposit grounded stone/timber rubble talus at the base of the breach (0 floaters guaranteed!)
	var rubble_placed := _deposit_grounded_rubble_talus(
		breach_ctr,
		mini(950, maxi(60, (removed / 4) + detached)),
		mat_kind,
		shot_seq,
		eff_open_full
	)

	# 5. Final strict 6-connected verification over entire fortification lot!
	var verify_flt := SiegeEngineBuilder.count_floating_voxels(volume, lot_origin, lot_size, ground_pad_depth, ground_y)
	return {
		"removed_vox": removed,
		"detached_floaters": detached,
		"rubble_vox": rubble_placed,
		"floating_after": int(verify_flt["floating"]),
	}


## Detaches EVERY solid voxel in the fortification lot not 6-connected to ground (y <= ground_y).
func _collapse_floating_voxels_only() -> Dictionary:
	if volume == null:
		return {"detached": 0}
	var sz := volume.get_size()
	var data := volume.get_data()
	var x0 := clampi(lot_origin.x, 0, sz.x)
	var x1 := clampi(lot_origin.x + lot_size.x, 0, sz.x)
	var y0 := clampi(lot_origin.y - ground_pad_depth, 0, sz.y)
	var y1 := clampi(lot_origin.y + lot_size.y, 0, sz.y)
	var z0 := clampi(lot_origin.z, 0, sz.z)
	var z1 := clampi(lot_origin.z + lot_size.z, 0, sz.z)
	var lx := x1 - x0
	var ly := y1 - y0
	var lz := z1 - z0
	if lx <= 0 or ly <= 0 or lz <= 0:
		return {"detached": 0}
	var n := lx * ly * lz
	var stride_z := lx
	var stride_y := lx * lz

	var is_s := PackedByteArray()
	is_s.resize(n)
	is_s.fill(0)
	var visited := PackedByteArray()
	visited.resize(n)
	visited.fill(0)
	var q := PackedInt32Array()
	q.resize(n)
	var q_tail := 0

	for y in range(y0, y1):
		var vy := y * sz.z
		var ly_off := (y - y0) * stride_y
		var grounded := y <= ground_y
		for z in range(z0, z1):
			var row_v := sz.x * (z + vy)
			var lz_off := ly_off + (z - z0) * stride_z
			for x in range(x0, x1):
				if data[x + row_v] != 0:
					var idx := lz_off + (x - x0)
					is_s[idx] = 1
					if grounded:
						visited[idx] = 1
						q[q_tail] = idx
						q_tail += 1

	var head := 0
	while head < q_tail:
		var idx := q[head]
		head += 1
		var rem := idx % stride_y
		var cy := idx / stride_y
		var cz := rem / stride_z
		var cx := rem % stride_z
		if cx > 0 and visited[idx - 1] == 0 and is_s[idx - 1] == 1:
			visited[idx - 1] = 1; q[q_tail] = idx - 1; q_tail += 1
		if cx + 1 < lx and visited[idx + 1] == 0 and is_s[idx + 1] == 1:
			visited[idx + 1] = 1; q[q_tail] = idx + 1; q_tail += 1
		if cz > 0 and visited[idx - stride_z] == 0 and is_s[idx - stride_z] == 1:
			visited[idx - stride_z] = 1; q[q_tail] = idx - stride_z; q_tail += 1
		if cz + 1 < lz and visited[idx + stride_z] == 0 and is_s[idx + stride_z] == 1:
			visited[idx + stride_z] = 1; q[q_tail] = idx + stride_z; q_tail += 1
		if cy > 0 and visited[idx - stride_y] == 0 and is_s[idx - stride_y] == 1:
			visited[idx - stride_y] = 1; q[q_tail] = idx - stride_y; q_tail += 1
		if cy + 1 < ly and visited[idx + stride_y] == 0 and is_s[idx + stride_y] == 1:
			visited[idx + stride_y] = 1; q[q_tail] = idx + stride_y; q_tail += 1

	var detached := 0
	for y in range(ground_y + 1, y1):
		var ly_off := (y - y0) * stride_y
		for z in range(z0, z1):
			var lz_off := ly_off + (z - z0) * stride_z
			for x in range(x0, x1):
				var idx := lz_off + (x - x0)
				if is_s[idx] == 1 and visited[idx] == 0:
					_set_tracked_voxel(x, y, z, 0, "collapsed_floater")
					detached += 1
	return {"detached": detached}


## Deposits grounded stone/timber rubble talus at the base of the breach:
##   - Central assault floor (|dx| <= 7): gentle low stepped rubble ramp (<= 2 vox high) so RigActor walks right through!
##   - Flanks (|dx| = 8..17): dramatic sloped stone/timber talus mounds (3..12 vox high) hugging broken wall cheeks!
func _deposit_grounded_rubble_talus(
	breach_ctr: Vector3i,
	budget: int,
	mat_kind: String,
	shot_seq: int,
	keep_walkway_ramp: bool
) -> int:
	if volume == null or palette == null or budget <= 0:
		return 0
	var g_primary: StringName = &"rubble" if palette.groups.has(&"rubble") else (&"cobble" if palette.groups.has(&"cobble") else &"stone")
	var g_alt: StringName = &"dstone" if palette.groups.has(&"dstone") else &"stone"
	if mat_kind == "timber":
		g_primary = &"plank" if palette.groups.has(&"plank") else &"wood"
		g_alt = &"char" if palette.groups.has(&"char") else (&"doak" if palette.groups.has(&"doak") else g_primary)

	var placed := 0
	var max_attempts := budget * 3
	for k in max_attempts:
		if placed >= budget:
			break
		var rx := RealmRng.draw_int_range(world_seed, shot_seq * 97 + 1, RealmRng.STREAM_POL_BATTLE, k, 0, -17, 17)
		var rz := RealmRng.draw_int_range(world_seed, shot_seq * 97 + 2, RealmRng.STREAM_POL_BATTLE, k, 1, -18, 18)
		var wx := clampi(breach_ctr.x + rx, lot_origin.x + 2, lot_origin.x + lot_size.x - 3)
		var wz := clampi(breach_ctr.z + rz, lot_origin.z + 2, lot_origin.z + lot_size.z - 3)

		var abs_x := absi(wx - breach_ctr.x)
		var abs_z := absi(wz - breach_ctr.z)
		var max_pile_h := 0
		if abs_x <= 7:
			# Low walkable stepped rubble scatter across breach floor (<= 2 vox high -> RigActor MAX_STEP=4 strides cleanly!)
			if keep_walkway_ramp:
				max_pile_h = 2 if abs_z <= 10 else 1
			else:
				max_pile_h = 3 if abs_z <= 12 else 1
		else:
			# Sloped dramatic cheek talus mounds hugging left & right shattered wall piers!
			var cheek_dist := abs_x - 8
			var radial_falloff := maxi(0, 11 - cheek_dist - (abs_z / 2))
			max_pile_h = clampi(radial_falloff, 1, 11)

		# Find solid grounded top surface starting from ground_y up to ground_y + max_pile_h
		var place_y := -1
		if volume.get_voxel(wx, ground_y, wz) == 0:
			continue
		for y in range(ground_y + 1, ground_y + max_pile_h + 1):
			if volume.get_voxel(wx, y, wz) == 0:
				if volume.get_voxel(wx, y - 1, wz) != 0:
					place_y = y
				break
		if place_y < ground_y + 1:
			continue
		var g_use: StringName = g_primary if (k % 3 != 0) else g_alt
		_set_tracked_voxel(wx, place_y, wz, palette.pick(g_use, wx, place_y, wz), "rubble")
		placed += 1

	return placed


func _count_solid_in_box(vol: VoxelVolume, mn: Vector3i, mx: Vector3i) -> int:
	var sz := vol.get_size()
	var x0 := clampi(mn.x, 0, sz.x - 1)
	var y0 := clampi(mn.y, 0, sz.y - 1)
	var z0 := clampi(mn.z, 0, sz.z - 1)
	var x1 := clampi(mx.x, 0, sz.x - 1)
	var y1 := clampi(mx.y, 0, sz.y - 1)
	var z1 := clampi(mx.z, 0, sz.z - 1)
	var data := vol.get_data()
	var c := 0
	for y in range(y0, y1 + 1):
		var vy := y * sz.z
		for z in range(z0, z1 + 1):
			var row := sz.x * (z + vy)
			for x in range(x0, x1 + 1):
				if data[x + row] != 0:
					c += 1
	return c


## Checks whether a front-to-back breach corridor is clear for a RigActor (width >= 12 vox, headroom >= 26 vox, steps <= 3 vox).
func _evaluate_breach_passable(sec: Dictionary) -> bool:
	if volume == null:
		return false
	var bctr_a: Array = sec["breach_center"]
	var bmin_a: Array = sec["box_min"]
	var bmax_a: Array = sec["box_max"]
	var cx := int(bctr_a[0])
	var z0 := int(bmin_a[2])
	var z1 := int(bmax_a[2])
	for z in range(z0, z1 + 1):
		var clear_cols := 0
		for x in range(cx - 7, cx + 8):
			# Find floor surface y <= ground_y + 3 and verify 26 voxels clear headroom above it!
			var surf_y := -1
			for y in range(ground_y + 3, ground_y - 1, -1):
				if volume.get_voxel(x, y, z) != 0:
					surf_y = y
					break
			if surf_y < ground_y:
				continue
			var head_ok := true
			for hy in range(surf_y + 1, surf_y + 27):
				if volume.get_voxel(x, hy, z) != 0:
					head_ok = false
					break
			if head_ok:
				clear_cols += 1
		if clear_cols < 11:
			return false
	return true


# ===================================================================== Live C++ MatterSim Fire + BlameTable Coupling

func _ignite_matter_pitch(
	actor_id: int,
	act_name: StringName,
	world_vox: Vector3i,
	radius_cells: float,
	sim_steps: int
) -> Dictionary:
	if not systems_fire_spread_enabled:
		return {
			"ok": true,
			"fire_spread_disabled": true,
			"act": String(act_name),
			"actor_id": actor_id,
			"world_vox": [world_vox.x, world_vox.y, world_vox.z],
			"fire_cells": 0,
			"smoke_cells": 0,
			"char_ash_cells": 0,
			"blamed_cells": 0,
			"live_blame_cells": 0,
			"peak_temp_c": 0,
			"scorched_vox": 0,
			"tick": current_tick,
		}
	if matter_region == null:
		# Auto-bind a compact 40x36x40 MatterRegion centered around the target impact!
		var bsz := Vector3i(40, 36, 40)
		var orig := Vector3i(
			clampi(world_vox.x - 20, 0, maxi(0, volume.get_size().x - bsz.x)),
			clampi(ground_y - 2, 0, maxi(0, volume.get_size().y - bsz.y)),
			clampi(world_vox.z - 20, 0, maxi(0, volume.get_size().z - bsz.z))
		)
		var bres := bind_matter_zone(orig, bsz, matter_registry)
		if not bool(bres.get("ok", false)):
			return {"ok": false, "error": String(bres.get("error", "matter_bind_failed"))}

	var local_c := Vector3(world_vox - matter_box_origin)
	local_c.x = clampf(local_c.x, 3.0, float(matter_box_size.x - 4))
	local_c.y = clampf(local_c.y, 3.0, float(matter_box_size.y - 4))
	local_c.z = clampf(local_c.z, 3.0, float(matter_box_size.z - 4))
	var impact_world := matter_region.cell_to_world(local_c)

	# Keep MatterSim focus tightly pinned over the ignition zone
	matter_region.set_focus_points([impact_world], 12.0)

	# Acquire BlameTable slot attributed directly to the firing actor_id!
	var blame_slot := matter_region.begin_act(actor_id, act_name, current_tick)
	# Seed burning pitch/fire heat directly into timber & adjacent air cells under blame_slot
	matter_region.add_heat(blame_slot, impact_world, radius_cells, 860.0)
	matter_region.paint(blame_slot, impact_world + Vector3(0.0, VOX_SCALE * 1.5, 0.0), 2.5, "fire", false, false)

	var peak_fire := 0
	var peak_smoke := 0
	var peak_temp_c := 0.0
	var blamed_fire_cells := 0

	var probe_r := 10
	var px0 := clampi(int(local_c.x) - probe_r, 0, matter_box_size.x - 1)
	var px1 := clampi(int(local_c.x) + probe_r, 0, matter_box_size.x - 1)
	var py0 := clampi(int(local_c.y) - 6, 0, matter_box_size.y - 1)
	var py1 := clampi(int(local_c.y) + 12, 0, matter_box_size.y - 1)
	var pz0 := clampi(int(local_c.z) - probe_r, 0, matter_box_size.z - 1)
	var pz1 := clampi(int(local_c.z) + probe_r, 0, matter_box_size.z - 1)

	for st_i in sim_steps:
		matter_region.step_once()
		if st_i % 15 == 14 or st_i == sim_steps - 1:
			var f_cnt := 0
			var s_cnt := 0
			var b_cnt := 0
			for y in range(py0, py1 + 1):
				for z in range(pz0, pz1 + 1):
					for x in range(px0, px1 + 1):
						var c := Vector3i(x, y, z)
						var mname: String = matter_region.sim.get_material_name(matter_region.sim.get_cell(c))
						var tc: float = float(matter_region.sim.get_temperature(c))
						if tc > peak_temp_c:
							peak_temp_c = tc
						if mname == "fire":
							f_cnt += 1
							if int(matter_region.sim.get_blame(c)) == blame_slot:
								b_cnt += 1
						elif mname == "smoke":
							s_cnt += 1
							if int(matter_region.sim.get_blame(c)) == blame_slot:
								b_cnt += 1
			peak_fire = maxi(peak_fire, f_cnt)
			peak_smoke = maxi(peak_smoke, s_cnt)
			blamed_fire_cells = maxi(blamed_fire_cells, b_cnt)

	# Count final char / ash / burned products + census BlameTable!
	var char_ash := 0
	var blamed_total := 0
	for y in range(py0, py1 + 1):
		for z in range(pz0, pz1 + 1):
			for x in range(px0, px1 + 1):
				var c := Vector3i(x, y, z)
				var mname: String = matter_region.sim.get_material_name(matter_region.sim.get_cell(c))
				var bl: int = int(matter_region.sim.get_blame(c))
				if bl == blame_slot:
					blamed_total += 1
				if mname == "char" or mname == "ash":
					char_ash += 1

	matter_region.census()
	var resolved := matter_region.blame.resolve(blame_slot)
	var live_blamed := int((matter_region.blame.slots.get(blame_slot, {}) as Dictionary).get("live_cells", blamed_total))

	# Paint scorched char/ember marks onto exposed fortification voxels around ignition site & record VOXD deltas!
	var char_id := palette.pick(&"char", world_vox.x, world_vox.y, world_vox.z) if palette.groups.has(&"char") else palette.pick(&"dark", world_vox.x, world_vox.y, world_vox.z)
	var hot_id := palette.pick(&"hot", world_vox.x, world_vox.y, world_vox.z) if palette.groups.has(&"hot") else palette.pick(&"ember", world_vox.x, world_vox.y, world_vox.z)
	var scorched_vox := 0
	for dy in range(-4, 5):
		for dz in range(-4, 5):
			for dx in range(-4, 5):
				if dx * dx + dy * dy + dz * dz <= 20:
					var wx := world_vox.x + dx
					var wy := world_vox.y + dy
					var wz := world_vox.z + dz
					if wy >= ground_y + 1 and volume.get_voxel(wx, wy, wz) != 0:
						var is_ember_core := (dx * dx + dy * dy + dz * dz <= 4)
						_set_tracked_voxel(wx, wy, wz, hot_id if is_ember_core else char_id, "pitch_char")
						scorched_vox += 1

	# Surface fire situation notice on NoticeFeed
	if notice_feed != null:
		var msg := "Incendiary pitch ignites timber fortifications (%dC)!" % int(round(peak_temp_c))
		for sl_id: int in notice_feed.slot_ids():
			notice_feed.push_situation(sl_id, "fire", "crisis", _make_notice_ctx(sl_id, 0.88, msg, true))

	var frec := {
		"act": String(act_name),
		"actor_id": actor_id,
		"blame_slot": blame_slot,
		"resolved_actor": int(resolved.get("actor", 0)),
		"resolved_act": String(resolved.get("act", "")),
		"world_vox": [world_vox.x, world_vox.y, world_vox.z],
		"fire_cells": peak_fire,
		"smoke_cells": peak_smoke,
		"char_ash_cells": char_ash,
		"blamed_cells": maxi(blamed_total, blamed_fire_cells),
		"live_blame_cells": live_blamed,
		"peak_temp_c": int(round(peak_temp_c)),
		"scorched_vox": scorched_vox,
		"tick": current_tick,
	}
	fire_log.append(frec)
	var out := frec.duplicate(true)
	out["ok"] = true
	return out


# ===================================================================== M8EconomySiege & NoticeFeed Coupling

func _sync_section_integrity_and_economy(
	section_id: String,
	econ_engine_kind: String,
	volleys: int,
	acting_slot: int
) -> Dictionary:
	if knob_destruction == "off":
		return {"ok": true, "coupled": false, "destruction_disabled": true}
	var sec: Dictionary = sections[section_id]
	var bmin_a: Array = sec["box_min"]
	var bmax_a: Array = sec["box_max"]
	var cur_solid := _count_solid_in_box(
		volume,
		Vector3i(int(bmin_a[0]), int(bmin_a[1]), int(bmin_a[2])),
		Vector3i(int(bmax_a[0]), int(bmax_a[1]), int(bmax_a[2]))
	)
	var init_v := maxi(1, int(sec["initial_voxels"]))
	var phys_bps := clampi((cur_solid * 10000) / init_v, 0, 10000)
	var was_breached := bool(sec["breached"])
	var passable := _evaluate_breach_passable(sec)

	sec["passable"] = passable
	if passable:
		sec["breached"] = true
		sec["integrity_bps"] = mini(phys_bps, 2200)
	else:
		sec["integrity_bps"] = phys_bps
		if phys_bps <= 3500:
			sec["breached"] = true

	var econ_res := {"ok": true, "coupled": false}
	if economy_siege != null and settlement_id != 0 and economy_siege.fortifications.has(settlement_id):
		var fort: Dictionary = economy_siege.fortifications[settlement_id]
		if not bool(fort["under_siege"]):
			economy_siege.start_siege(settlement_id, attacker_faction_id, econ_engine_kind, -1)
		# Apply bombardment volleys; if physically breached through, ensure M8EconomySiege also crosses breached=true!
		var use_volleys := volleys
		if bool(sec["breached"]) and economy_siege.fortifications[settlement_id]["sections"].has(section_id):
			var cur_hp := float((economy_siege.fortifications[settlement_id]["sections"][section_id] as Dictionary)["hp"])
			var eng_info: Dictionary = M8EconomySiege.SIEGE_ENGINES.get(econ_engine_kind, {"curtain_dmg": 34.0, "gate_dmg": 38.0})
			var per_v := float(eng_info["gate_dmg"]) if String(sec["kind"]) == "gate" else float(eng_info["curtain_dmg"])
			if cur_hp > per_v * float(use_volleys):
				use_volleys = clampi(int(ceil(cur_hp / maxf(1.0, per_v))), 1, 10)
		econ_res = economy_siege.bombard_wall(settlement_id, section_id, econ_engine_kind, use_volleys, -1)
		econ_res["coupled"] = true
		if bool(econ_res.get("ok", false)):
			var e_hp := float(econ_res.get("hp_after", 0.0))
			sec["integrity_bps"] = mini(int(sec["integrity_bps"]), int(round(e_hp * 100.0)))
			if bool(econ_res.get("section_breached", false)):
				sec["breached"] = true

	# Emit direct NoticeFeed breach alert if not already emitted by M8EconomySiege
	if (not was_breached) and bool(sec["breached"]) and notice_feed != null and economy_siege == null:
		var msg := "Fortification %s breached under siege bombardment!" % section_id.replace("_", " ")
		for sl_id: int in notice_feed.slot_ids():
			notice_feed.push_situation(sl_id, "siege", "crisis", _make_notice_ctx(sl_id, 0.96, msg, sl_id == acting_slot))

	return econ_res


func _make_notice_ctx(player_slot: int, importance: float, text: String, player_caused: bool) -> Dictionary:
	var eid := _alloc_entity_id(0x24, next_notice_seq)
	next_notice_seq += 1
	return {
		"event_id": eid,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"is_actor": player_caused,
		"witnessed": true,
		"tick": current_tick,
		"now_ms": (current_tick + next_notice_seq * 4) * 1000,
		"importance": importance,
		"player_caused": player_caused,
		"text": text,
	}


# ===================================================================== Queries & Volume Verification

func get_section_status(section_id: String) -> Dictionary:
	if not sections.has(section_id):
		return {"ok": false, "error": "unknown_section_id"}
	var out := (sections[section_id] as Dictionary).duplicate(true)
	out["ok"] = true
	return out


func get_voxd_delta_count() -> int:
	return vox_deltas.size()


func compute_volume_sha256() -> String:
	if volume == null:
		return ""
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(volume.get_data())
	return ctx.finish().hex_encode()


## Applies all stored compact VOXD voxel-edit deltas onto `target_vol` (used after Format-3 reload!).
func apply_vox_deltas_to_volume(target_vol: VoxelVolume) -> Dictionary:
	if target_vol == null:
		return {"ok": false, "error": "null_target_volume"}
	var sz := target_vol.get_size()
	var applied := 0
	for dk: String in _sorted_str_keys(vox_deltas):
		var rec: Dictionary = vox_deltas[dk]
		var x := int(rec["x"])
		var y := int(rec["y"])
		var z := int(rec["z"])
		var cur_id := int(rec["cur"])
		if x >= 0 and y >= 0 and z >= 0 and x < sz.x and y < sz.y and z < sz.z:
			target_vol.set_voxel(x, y, z, cur_id)
			applied += 1
	volume = target_vol
	return {"ok": true, "applied_deltas": applied, "volume_sha256": compute_volume_sha256()}


# ===================================================================== Lossless $i64 + VOXD Persistence (ZERO to_dict/from_dict!)

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64` + `VOXD` state export (strictly export_state_dict; ZERO to_dict/from_dict, ZERO var_to_bytes!).
func export_state_dict(include_checksum: bool = true) -> Dictionary:
	var slots_out := {}
	for sl: int in _sorted_int_keys(slots):
		slots_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	var eng_out := {}
	for eid: int in _sorted_int_keys(engines):
		eng_out[RealmRng.to_hex64(eid)] = (engines[eid] as Dictionary).duplicate(true)

	var sec_out := {}
	for sk: String in _sorted_str_keys(sections):
		sec_out[sk] = (sections[sk] as Dictionary).duplicate(true)

	# Compact sorted VOXD delta array: [x, y, z, orig_id, cur_id, tag]
	var deltas_packed: Array = []
	for dk: String in _sorted_str_keys(vox_deltas):
		var r: Dictionary = vox_deltas[dk]
		deltas_packed.append([int(r["x"]), int(r["y"]), int(r["z"]), int(r["orig"]), int(r["cur"]), String(r.get("tag", ""))])

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"settlement_id": settlement_id,
		"attacker_faction_id": attacker_faction_id,
		"next_engine_seq": next_engine_seq,
		"next_event_seq": next_event_seq,
		"next_notice_seq": next_notice_seq,
		"structure_type": structure_type,
		"lot_origin": [lot_origin.x, lot_origin.y, lot_origin.z],
		"lot_size": [lot_size.x, lot_size.y, lot_size.z],
		"ground_pad_depth": ground_pad_depth,
		"ground_y": ground_y,
		"slots": slots_out,
		"engines": eng_out,
		"sections": sec_out,
		"vox_deltas": deltas_packed,
		"shot_log": shot_log.duplicate(true),
		"fire_log": fire_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if knob_destruction != "full":
		body["knob_destruction"] = knob_destruction
	if not systems_fire_spread_enabled:
		body["systems_fire_spread_enabled"] = false
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Restores exact `VoxelBreachSim` + `VOXD` delta state from `export_state_dict`, rejecting tampered payloads!
func import_state_dict(snap: Variant, require_checksum: bool = true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_siege_voxd_format"}
	if int(d.get("schema_version", -1)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}

	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String):
			return {"ok": false, "error": "missing_checksum"}
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return {"ok": false, "error": "checksum_mismatch"}

	world_seed = int(d.get("world_seed", 1))
	current_tick = int(d.get("current_tick", 1000))
	settlement_id = int(d.get("settlement_id", 0))
	attacker_faction_id = int(d.get("attacker_faction_id", 101))
	var kd_str := String(d.get("knob_destruction", "full")).strip_edges().to_lower()
	knob_destruction = kd_str if (kd_str in ["off", "light", "full"]) else "full"
	systems_fire_spread_enabled = bool(d.get("systems_fire_spread_enabled", true))
	next_engine_seq = int(d.get("next_engine_seq", 1))
	next_event_seq = int(d.get("next_event_seq", 1))
	next_notice_seq = int(d.get("next_notice_seq", 1))
	structure_type = String(d.get("structure_type", ""))

	var lo: Array = d.get("lot_origin", [0, 0, 0])
	var ls: Array = d.get("lot_size", [0, 0, 0])
	lot_origin = Vector3i(int(lo[0]), int(lo[1]), int(lo[2]))
	lot_size = Vector3i(int(ls[0]), int(ls[1]), int(ls[2]))
	ground_pad_depth = int(d.get("ground_pad_depth", 12))
	ground_y = int(d.get("ground_y", 0))

	slots.clear()
	var sl_in: Dictionary = d.get("slots", {})
	for sk: String in sl_in.keys():
		var sld: Dictionary = (sl_in[sk] as Dictionary).duplicate(true)
		slots[int(sld["player_slot"])] = sld

	engines.clear()
	var eng_in: Dictionary = d.get("engines", {})
	for ek: String in eng_in.keys():
		var ed: Dictionary = (eng_in[ek] as Dictionary).duplicate(true)
		engines[int(ed["engine_id"])] = ed

	sections.clear()
	var sec_in: Dictionary = d.get("sections", {})
	for sk: String in sec_in.keys():
		sections[sk] = (sec_in[sk] as Dictionary).duplicate(true)

	vox_deltas.clear()
	for row_v in (d.get("vox_deltas", []) as Array):
		if row_v is Array and (row_v as Array).size() >= 5:
			var r: Array = row_v
			var x := int(r[0])
			var y := int(r[1])
			var z := int(r[2])
			vox_deltas[_vox_key(x, y, z)] = {
				"x": x,
				"y": y,
				"z": z,
				"orig": int(r[3]),
				"cur": int(r[4]),
				"tag": String(r[5]) if r.size() >= 6 else "",
			}

	shot_log.clear()
	for r in (d.get("shot_log", []) as Array):
		if r is Dictionary:
			shot_log.append((r as Dictionary).duplicate(true))
	fire_log.clear()
	for r in (d.get("fire_log", []) as Array):
		if r is Dictionary:
			fire_log.append((r as Dictionary).duplicate(true))
	command_history.clear()
	for r in (d.get("command_history", []) as Array):
		if r is Dictionary:
			command_history.append((r as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash(), "delta_count": vox_deltas.size()}


## Packs this `VoxelBreachSim` (`VOXD` chunk) and optional `M8EconomySiege` (`ECON` chunk) into
## a canonical `SaveGame` Format-3 `.rlmsav` binary envelope (`KNOB`, `PSLT`, `VOXD`, optional `ECON`, `END_`).
func pack_format3_envelope(active_slots: Array = [0, 1], econ_ref: M8EconomySiege = null) -> Dictionary:
	var slots_clean: Array[int] = []
	for sv: Variant in active_slots:
		var si := int(sv)
		if si >= 0 and not (si in slots_clean):
			slots_clean.append(si)
	slots_clean.sort()
	if slots_clean.is_empty():
		slots_clean.append(0)

	var max_slot := slots_clean[-1]
	var header := {
		"world_seed": world_seed,
		"tick": current_tick,
		"theme_id": "fantasy",
		"registry_hash": RealmRng.hash_string(SCHEMA_FORMAT),
		"game_build": "realmgdx-voxel-siege",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "voxel_siege_voxd_state",
	}

	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
		SaveGame.make_json_chunk("VOXD", export_state_dict(true), 1, SaveGame.F_OPTIONAL),
	]
	var use_econ := econ_ref if econ_ref != null else economy_siege
	if use_econ != null:
		chunks.append(SaveGame.make_sectioned_chunk("ECON", use_econ.to_econ_sections(), 1, SaveGame.F_OPTIONAL))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores a `VoxelBreachSim` (and optional `M8EconomySiege`) from a Format-3 `.rlmsav` binary envelope.
static func unpack_format3_envelope(bytes: PackedByteArray, restore_econ: M8EconomySiege = null) -> Dictionary:
	var read_res := SaveGame.read_envelope(bytes)
	if not bool(read_res.get("ok", false)):
		return {"ok": false, "error": String(read_res.get("error", "read_envelope_failed")), "code": String(read_res.get("code", ""))}
	var env: Dictionary = read_res["envelope"]
	var by_tag: Dictionary = env.get("chunks_by_tag", {})
	if not by_tag.has("VOXD"):
		return {"ok": false, "error": "missing_VOXD_chunk"}
	var voxd: Dictionary = by_tag["VOXD"]
	var voxd_json: Variant = voxd.get("json", null)
	if not (voxd_json is Dictionary):
		return {"ok": false, "error": "missing_VOXD_json_payload"}

	var sim := VoxelBreachSim.new(1, 1000)
	var imp := sim.import_state_dict(voxd_json, true)
	if not bool(imp.get("ok", false)):
		return {"ok": false, "error": String(imp.get("error", "voxd_import_failed"))}

	var econ_restored := false
	if restore_econ != null and by_tag.has("ECON"):
		var eres := restore_econ.load_econ_chunk(by_tag["ECON"])
		if not bool(eres.get("ok", false)):
			return {"ok": false, "error": String(eres.get("error", "econ_restore_failed"))}
		econ_restored = true

	return {
		"ok": true,
		"sim": sim,
		"econ_restored": econ_restored,
		"state_hash": sim.state_hash(),
		"delta_count": sim.get_voxd_delta_count(),
		"header": env.get("header", {}),
		"chunks_by_tag": by_tag,
	}
