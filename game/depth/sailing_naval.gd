class_name SailingNavalSim
extends RefCounted
## M13 Depth & Breadth — Sailing, Voxel Ship Hull Builder & Naval Combat (native in `game/depth/`).
## Features:
##   - Voxel Longship & Cog hull builder (`VoxelVolume` + `VoxelPalette`, 0 floating voxels invariant!)
##   - Wind-angle sailing physics: points of sail (`in_irons` headwind stall, `close_hauled`, `beam_reach`,
##     `broad_reach`, `running`), tacking maneuver, rudder turning, sail trim, keel leeway drift
##   - Naval combat: bow ramming, grappling & boarding clashes, fire-pots igniting live C++ `MatterSim`
##     deck timber & oil, hull leaks, flooding & crew bailing/patching
##   - Multi-slot crew stations (`helm`, `sails`, `oars`, `lookout`, `bailer`, `boarder`, `fire_pots`)
## Strictly `slot: int`-keyed (`MULTIPLAYER_READY.md`) with deterministic `RealmRng` & `$i64` persistence.

const SCHEMA_FORMAT := "m13_sailing_naval/1"
const MAX_SLOT := 254
const KTS_TO_MPS := 0.514444
const IN_IRONS_HALF_ANGLE_DEG := 35.0
const MIN_TACK_SPEED_KTS := 2.2
const MIN_RAM_SPEED_KTS := 3.5
const MAX_GRAPPLE_RANGE_M := 14.0
const MAX_FIREPOT_RANGE_M := 45.0

const CREW_STATIONS: Array[String] = ["helm", "sails", "oars", "lookout", "bailer", "boarder", "fire_pots"]

const SHIP_CLASSES := {
	"longship": {
		"label": "Fjordfolk Dragon Longship",
		"max_hull_hp": 140.0,
		"mass_tons": 22.0,
		"top_sail_kts": 11.5,
		"oar_kts": 4.2,
		"keel_grip": 0.68,
		"turn_rate_dps": 28.0,
		"prow_ram_mult": 1.15,
		"max_crew": 16,
		"fire_pots_default": 6,
		"timber_patches_default": 5,
		"bounds": Vector3i(76, 54, 26),
	},
	"cog": {
		"label": "Hanseatic War Cog",
		"max_hull_hp": 240.0,
		"mass_tons": 68.0,
		"top_sail_kts": 9.2,
		"oar_kts": 0.0,
		"keel_grip": 0.86,
		"turn_rate_dps": 17.0,
		"prow_ram_mult": 1.45,
		"max_crew": 24,
		"fire_pots_default": 10,
		"timber_patches_default": 8,
		"bounds": Vector3i(64, 58, 30),
	},
}

var world_seed: int = 1313
var current_tick: int = 0
var wind_from_deg: float = 0.0   # Direction wind blows FROM (0 = North wind; heading 0 = dead into headwind!)
var wind_speed_kts: float = 14.0

var _next_ship_id: int = 51001
var _next_seq: int = 1
var _slots: Dictionary = {}      # int slot -> { "slot", "ship_id", "station", "owned_ship_ids", "actions_done" }
var _ships: Dictionary = {}      # int ship_id -> ship dict


func _init(p_seed: int = 1313, p_wind_from_deg: float = 0.0, p_wind_kts: float = 14.0) -> void:
	world_seed = p_seed
	wind_from_deg = _wrap_deg(p_wind_from_deg)
	wind_speed_kts = clampf(p_wind_kts, 0.0, 45.0)
	register_command_ops()


static func register_command_ops() -> void:
	CommandOps.register(&"m13_ship_launch", CommandOps.Route.SIM, ["ship_class"])
	CommandOps.register(&"m13_ship_station", CommandOps.Route.SIM, ["ship_id", "station"])
	CommandOps.register(&"m13_ship_helm", CommandOps.Route.BUBBLE, ["ship_id"])
	CommandOps.register(&"m13_ship_tack", CommandOps.Route.BUBBLE, ["ship_id", "side"])
	CommandOps.register(&"m13_ship_ram", CommandOps.Route.BUBBLE, ["ship_id", "target_ship_id"])
	CommandOps.register(&"m13_ship_grapple", CommandOps.Route.BUBBLE, ["ship_id", "target_ship_id"])
	CommandOps.register(&"m13_ship_firepot", CommandOps.Route.BUBBLE, ["ship_id", "target_ship_id"])
	CommandOps.register(&"m13_ship_bail", CommandOps.Route.BUBBLE, ["ship_id"])


static func is_valid_slot(v: Variant) -> bool:
	return v is int and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT


static func is_valid_finite(v: Variant) -> bool:
	return (v is int or v is float) and not (v is bool) and is_finite(float(v))


static func _wrap_deg(deg: float) -> float:
	var a := fmod(deg, 360.0)
	return a + 360.0 if a < 0.0 else a


static func relative_wind_angle_deg(heading_deg: float, wind_from: float) -> float:
	var diff := absf(_wrap_deg(heading_deg) - _wrap_deg(wind_from))
	return 360.0 - diff if diff > 180.0 else diff


static func point_of_sail(rel_wind_deg: float) -> String:
	if rel_wind_deg < IN_IRONS_HALF_ANGLE_DEG:
		return "in_irons"
	if rel_wind_deg < 65.0:
		return "close_hauled"
	if rel_wind_deg < 115.0:
		return "beam_reach"
	if rel_wind_deg < 155.0:
		return "broad_reach"
	return "running"


# ==============================================================================
# SLOT LIFECYCLE & MULTI-SLOT CREW STATIONS
# ==============================================================================

func register_slot(slot: int) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot"}
	if _slots.has(slot):
		return {"ok": false, "error": "slot_already_registered"}
	_slots[slot] = {
		"slot": slot,
		"ship_id": 0,
		"station": "",
		"owned_ship_ids": [],
		"actions_done": 0,
		"boarding_wins": 0,
	}
	return {"ok": true, "slot": slot}


func unregister_slot(slot: int) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var sid := int(_slots[slot]["ship_id"])
	if sid != 0 and _ships.has(sid):
		(_ships[sid]["crew_stations"] as Dictionary).erase(str(slot))
	_slots.erase(slot)
	return {"ok": true}


func has_slot(slot: int) -> bool:
	return _slots.has(slot)


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for k in _slots:
		out.append(int(k))
	out.sort()
	return out


func set_wind(from_deg: float, speed_kts: float) -> Dictionary:
	if not is_valid_finite(from_deg) or not is_valid_finite(speed_kts) or speed_kts < 0.0 or speed_kts > 60.0:
		return {"ok": false, "error": "invalid_wind_params"}
	wind_from_deg = _wrap_deg(from_deg)
	wind_speed_kts = snappedf(speed_kts, 0.1)
	return {"ok": true, "wind_from_deg": wind_from_deg, "wind_speed_kts": wind_speed_kts}


func launch_ship(
	owner_slot: int,
	ship_class: String,
	ship_name: String = "",
	pos_xz: Vector2 = Vector2.ZERO,
	heading_deg: float = 90.0
) -> Dictionary:
	if not _slots.has(owner_slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not SHIP_CLASSES.has(ship_class):
		return {"ok": false, "error": "unknown_ship_class", "ship_class": ship_class}
	if not pos_xz.is_finite() or not is_valid_finite(heading_deg):
		return {"ok": false, "error": "invalid_ship_transform"}

	var spec: Dictionary = SHIP_CLASSES[ship_class]
	var sid := _next_ship_id
	_next_ship_id += 1
	var clean_name := ship_name.strip_edges()
	if clean_name.is_empty():
		clean_name = "%s #%d" % [String(spec["label"]), sid]

	var ship := {
		"ship_id": sid,
		"owner_slot": owner_slot,
		"ship_class": ship_class,
		"name": clean_name,
		"pos_x": snappedf(pos_xz.x, 0.01),
		"pos_z": snappedf(pos_xz.y, 0.01),
		"heading_deg": snappedf(_wrap_deg(heading_deg), 0.1),
		"speed_kts": 0.0,
		"leeway_mps": 0.0,
		"rudder_deg": 0.0,
		"sail_trim": 0.8,
		"oars_active": false,
		"point_of_sail": point_of_sail(relative_wind_angle_deg(heading_deg, wind_from_deg)),
		"hull_hp": float(spec["max_hull_hp"]),
		"max_hull_hp": float(spec["max_hull_hp"]),
		"leaks": 0,
		"flooding_pct": 0.0,
		"deck_fire_intensity": 0.0,
		"sunk": false,
		"grappled_to": 0,
		"fire_pots": int(spec["fire_pots_default"]),
		"timber_patches": int(spec["timber_patches_default"]),
		"crew_morale": 100.0,
		"crew_stations": {},  # str(slot) -> station name
		"event_log": [],
	}
	_ships[sid] = ship
	(_slots[owner_slot]["owned_ship_ids"] as Array).append(sid)
	assign_crew_station(sid, owner_slot, "helm")
	return {"ok": true, "ship_id": sid, "ship": ship.duplicate(true)}


func get_ship(ship_id: int) -> Dictionary:
	if not _ships.has(ship_id):
		return {}
	return (_ships[ship_id] as Dictionary).duplicate(true)


func assign_crew_station(ship_id: int, slot: int, station: String) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not _ships.has(ship_id):
		return {"ok": false, "error": "unknown_ship_id", "ship_id": ship_id}
	if not (station in CREW_STATIONS):
		return {"ok": false, "error": "unknown_crew_station", "station": station}
	var ship: Dictionary = _ships[ship_id]
	if bool(ship["sunk"]):
		return {"ok": false, "error": "ship_sunk"}

	# Leave previous ship station if slot was on another ship
	var prev_sid := int(_slots[slot]["ship_id"])
	if prev_sid != 0 and prev_sid != ship_id and _ships.has(prev_sid):
		(_ships[prev_sid]["crew_stations"] as Dictionary).erase(str(slot))

	(ship["crew_stations"] as Dictionary)[str(slot)] = station
	_slots[slot]["ship_id"] = ship_id
	_slots[slot]["station"] = station
	_slots[slot]["actions_done"] = int(_slots[slot]["actions_done"]) + 1
	return {
		"ok": true,
		"ship_id": ship_id,
		"slot": slot,
		"station": station,
		"station_roster": (ship["crew_stations"] as Dictionary).duplicate(true),
	}


func _station_count(ship: Dictionary, station: String) -> int:
	var n := 0
	var cs: Dictionary = ship["crew_stations"]
	for k in cs:
		if String(cs[k]) == station:
			n += 1
	return n


# ==============================================================================
# WIND-ANGLE SAILING PHYSICS, RUDDER, TRIM, TACKING & KEEL DRIFT
# ==============================================================================

func set_helm_controls(ship_id: int, rudder_deg: float, sail_trim: float, oars_active: bool = false) -> Dictionary:
	if not _ships.has(ship_id):
		return {"ok": false, "error": "unknown_ship_id"}
	if not is_valid_finite(rudder_deg) or not is_valid_finite(sail_trim):
		return {"ok": false, "error": "invalid_helm_controls"}
	var ship: Dictionary = _ships[ship_id]
	if bool(ship["sunk"]):
		return {"ok": false, "error": "ship_sunk"}
	var spec: Dictionary = SHIP_CLASSES[String(ship["ship_class"])]
	ship["rudder_deg"] = snappedf(clampf(rudder_deg, -35.0, 35.0), 0.1)
	ship["sail_trim"] = snappedf(clampf(sail_trim, 0.0, 1.0), 0.01)
	ship["oars_active"] = oars_active and float(spec["oar_kts"]) > 0.0
	return {
		"ok": true,
		"ship_id": ship_id,
		"rudder_deg": float(ship["rudder_deg"]),
		"sail_trim": float(ship["sail_trim"]),
		"oars_active": bool(ship["oars_active"]),
	}


func _sail_efficiency(pos_name: String, trim: float) -> float:
	if trim <= 0.001:
		return 0.0
	var ideal_trim := 0.82
	var peak_eff := 0.0
	match pos_name:
		"in_irons":
			return 0.0
		"close_hauled":
			ideal_trim = 0.85
			peak_eff = 0.68
		"beam_reach":
			ideal_trim = 0.95
			peak_eff = 1.02
		"broad_reach":
			ideal_trim = 1.00
			peak_eff = 0.96
		"running":
			ideal_trim = 1.00
			peak_eff = 0.82
	var trim_match := clampf(1.0 - absf(trim - ideal_trim) * 0.65, 0.25, 1.0)
	return peak_eff * trim * trim_match


func attempt_tack(ship_id: int, target_side: String = "starboard") -> Dictionary:
	if not _ships.has(ship_id):
		return {"ok": false, "error": "unknown_ship_id"}
	var ship: Dictionary = _ships[ship_id]
	if bool(ship["sunk"]):
		return {"ok": false, "error": "ship_sunk"}
	if int(ship["grappled_to"]) != 0:
		return {"ok": false, "error": "cannot_tack_while_grappled"}
	var side := target_side.strip_edges().to_lower()
	if not (side in ["port", "starboard"]):
		return {"ok": false, "error": "invalid_tack_side", "side": target_side}

	var spec: Dictionary = SHIP_CLASSES[String(ship["ship_class"])]
	var has_oar_help := bool(ship["oars_active"]) and float(spec["oar_kts"]) > 0.0
	var spd := float(ship["speed_kts"])
	if spd < MIN_TACK_SPEED_KTS and not has_oar_help:
		# Insufficient momentum -> stalled in irons!
		ship["heading_deg"] = snappedf(wind_from_deg, 0.1)
		ship["speed_kts"] = 0.0
		ship["point_of_sail"] = "in_irons"
		return {
			"ok": false,
			"error": "tack_stalled_in_irons",
			"speed_kts": spd,
			"required_kts": MIN_TACK_SPEED_KTS,
			"point_of_sail": "in_irons",
		}

	var offset_deg := 48.0 if side == "starboard" else -48.0
	var new_heading := _wrap_deg(wind_from_deg + offset_deg)
	var sails_bonus := 1.08 if _station_count(ship, "sails") > 0 else 1.0
	ship["heading_deg"] = snappedf(new_heading, 0.1)
	ship["speed_kts"] = snappedf(maxf(1.6, spd * 0.68 * sails_bonus), 0.02)
	ship["point_of_sail"] = point_of_sail(relative_wind_angle_deg(new_heading, wind_from_deg))
	return {
		"ok": true,
		"ship_id": ship_id,
		"new_heading_deg": float(ship["heading_deg"]),
		"speed_kts": float(ship["speed_kts"]),
		"point_of_sail": String(ship["point_of_sail"]),
	}


func step_ship(ship_id: int, dt_s: float = 1.0) -> Dictionary:
	if not _ships.has(ship_id):
		return {"ok": false, "error": "unknown_ship_id"}
	if not is_valid_finite(dt_s) or dt_s <= 0.0 or dt_s > 20.0:
		return {"ok": false, "error": "invalid_dt_s"}
	var ship: Dictionary = _ships[ship_id]
	if bool(ship["sunk"]):
		return {"ok": true, "ship_id": ship_id, "sunk": true, "speed_kts": 0.0}

	var spec: Dictionary = SHIP_CLASSES[String(ship["ship_class"])]
	var helm_bonus := 1.15 if _station_count(ship, "helm") > 0 else 0.72
	var sails_bonus := 1.12 if _station_count(ship, "sails") > 0 else 0.92
	var oar_crew := _station_count(ship, "oars")

	# 1. Rudder turn proportional to steering flow
	var spd := float(ship["speed_kts"])
	var rudder := float(ship["rudder_deg"])
	if int(ship["grappled_to"]) == 0 and absf(rudder) > 0.05:
		var flow_factor := clampf((maxf(spd, 1.0 if bool(ship["oars_active"]) else 0.3)) / 5.0, 0.18, 1.25)
		var turn_deg := (rudder / 35.0) * float(spec["turn_rate_dps"]) * flow_factor * helm_bonus * dt_s
		ship["heading_deg"] = snappedf(_wrap_deg(float(ship["heading_deg"]) + turn_deg), 0.1)

	# 2. Wind-angle thrust, headwind stall & keel leeway drift
	var hdg := float(ship["heading_deg"])
	var rel_ang := relative_wind_angle_deg(hdg, wind_from_deg)
	var pos_name := point_of_sail(rel_ang)
	ship["point_of_sail"] = pos_name

	var wind_factor := clampf(wind_speed_kts / 14.0, 0.0, 1.65)
	var sail_eff := _sail_efficiency(pos_name, float(ship["sail_trim"]))
	var fire_pen := clampf(1.0 - float(ship["deck_fire_intensity"]) * 0.006, 0.35, 1.0)
	var flood_pen := clampf(1.0 - float(ship["flooding_pct"]) * 0.006, 0.25, 1.0)
	var target_kts := float(spec["top_sail_kts"]) * wind_factor * sail_eff * sails_bonus * fire_pen * flood_pen

	if pos_name == "in_irons":
		# Dead into headwind: ZERO forward sail propulsion (strict headwind stall!)
		target_kts = -0.35 * wind_factor if float(ship["sail_trim"]) > 0.25 else 0.0
		if bool(ship["oars_active"]) and float(spec["oar_kts"]) > 0.0:
			target_kts = float(spec["oar_kts"]) * (0.65 + 0.25 * float(mini(2, oar_crew))) * flood_pen
	elif bool(ship["oars_active"]) and float(spec["oar_kts"]) > 0.0:
		target_kts += float(spec["oar_kts"]) * 0.45 * (1.0 + 0.15 * float(oar_crew))

	if int(ship["grappled_to"]) != 0:
		target_kts *= 0.15

	var next_kts := move_toward(spd, target_kts, 3.2 * dt_s)
	ship["speed_kts"] = snappedf(next_kts, 0.02)

	# Keel leeway drift perpendicular to heading (strongest on close_hauled/beam_reach, dampened by keel_grip)
	var side_wind := sin(deg_to_rad(rel_ang))
	var leeway_mps := (wind_speed_kts * KTS_TO_MPS) * 0.18 * side_wind * (1.0 - float(spec["keel_grip"])) * float(ship["sail_trim"])
	ship["leeway_mps"] = snappedf(leeway_mps, 0.001)

	# Integrate XZ world position (heading 0 = -Z North, 90 = +X East)
	var rad := deg_to_rad(hdg)
	var fwd := Vector2(sin(rad), -cos(rad))
	var right := Vector2(cos(rad), sin(rad))
	var wind_push_sign := 1.0 if fmod(_wrap_deg(hdg - wind_from_deg), 360.0) < 180.0 else -1.0
	var disp := (fwd * (next_kts * KTS_TO_MPS) + right * (leeway_mps * wind_push_sign)) * dt_s
	ship["pos_x"] = snappedf(float(ship["pos_x"]) + disp.x, 0.01)
	ship["pos_z"] = snappedf(float(ship["pos_z"]) + disp.y, 0.01)

	# 3. Hull leaks flooding & deck fire damage
	if int(ship["leaks"]) > 0:
		var ingress := float(int(ship["leaks"])) * 2.8 * dt_s
		ship["flooding_pct"] = snappedf(clampf(float(ship["flooding_pct"]) + ingress, 0.0, 100.0), 0.1)
	if float(ship["deck_fire_intensity"]) > 0.0:
		var fire_dmg := float(ship["deck_fire_intensity"]) * 0.16 * dt_s
		ship["hull_hp"] = snappedf(maxf(0.0, float(ship["hull_hp"]) - fire_dmg), 0.1)
	if float(ship["flooding_pct"]) >= 100.0 or float(ship["hull_hp"]) <= 0.0:
		ship["sunk"] = true
		ship["speed_kts"] = 0.0
		_release_grapple(ship_id)

	current_tick += maxi(1, int(round(dt_s * 60.0)))
	return {
		"ok": true,
		"ship_id": ship_id,
		"point_of_sail": pos_name,
		"relative_wind_deg": snappedf(rel_ang, 0.1),
		"speed_kts": float(ship["speed_kts"]),
		"leeway_mps": float(ship["leeway_mps"]),
		"pos": Vector2(float(ship["pos_x"]), float(ship["pos_z"])),
		"flooding_pct": float(ship["flooding_pct"]),
		"hull_hp": float(ship["hull_hp"]),
		"sunk": bool(ship["sunk"]),
		"stalled_in_irons": pos_name == "in_irons" and float(ship["speed_kts"]) <= 0.05,
	}


# ==============================================================================
# NAVAL COMBAT: RAMMING, GRAPPLING/BOARDING, MATTERSIM FIRE-POTS, BAILING
# ==============================================================================

func ship_distance_m(ship_a_id: int, ship_b_id: int) -> float:
	if not _ships.has(ship_a_id) or not _ships.has(ship_b_id):
		return INF
	var a: Dictionary = _ships[ship_a_id]
	var b: Dictionary = _ships[ship_b_id]
	return Vector2(float(a["pos_x"]), float(a["pos_z"])).distance_to(Vector2(float(b["pos_x"]), float(b["pos_z"])))


func ram_ship(attacker_id: int, defender_id: int) -> Dictionary:
	if attacker_id == defender_id or not _ships.has(attacker_id) or not _ships.has(defender_id):
		return {"ok": false, "error": "invalid_ship_pair"}
	var atk: Dictionary = _ships[attacker_id]
	var def: Dictionary = _ships[defender_id]
	if bool(atk["sunk"]) or bool(def["sunk"]):
		return {"ok": false, "error": "ship_already_sunk"}
	var dist := ship_distance_m(attacker_id, defender_id)
	if dist > 20.0:
		return {"ok": false, "error": "target_out_of_ram_range", "distance_m": snappedf(dist, 0.1)}
	var spd := float(atk["speed_kts"])
	if spd < MIN_RAM_SPEED_KTS:
		return {"ok": false, "error": "insufficient_ram_speed", "speed_kts": spd, "required_kts": MIN_RAM_SPEED_KTS}

	var a_spec: Dictionary = SHIP_CLASSES[String(atk["ship_class"])]
	var mass_factor := clampf(float(a_spec["mass_tons"]) / 30.0, 0.7, 2.5)
	var hull_dmg := snappedf(14.0 * mass_factor * pow(spd / 5.0, 1.55) * float(a_spec["prow_ram_mult"]), 0.1)
	var recoil_dmg := snappedf(hull_dmg * 0.18, 0.1)
	var leaks_opened := clampi(int(floor(hull_dmg / 22.0)), 1, 3)

	def["hull_hp"] = snappedf(maxf(0.0, float(def["hull_hp"]) - hull_dmg), 0.1)
	def["leaks"] = int(def["leaks"]) + leaks_opened
	def["crew_morale"] = snappedf(maxf(0.0, float(def["crew_morale"]) - 12.0), 0.1)
	atk["hull_hp"] = snappedf(maxf(0.0, float(atk["hull_hp"]) - recoil_dmg), 0.1)
	atk["speed_kts"] = snappedf(spd * 0.35, 0.02)
	if float(def["hull_hp"]) <= 0.0:
		def["sunk"] = true
		_release_grapple(defender_id)

	return {
		"ok": true,
		"attacker_ship_id": attacker_id,
		"defender_ship_id": defender_id,
		"impact_speed_kts": spd,
		"hull_damage": hull_dmg,
		"recoil_damage": recoil_dmg,
		"leaks_opened": leaks_opened,
		"defender_leaks_total": int(def["leaks"]),
		"defender_hull_hp": float(def["hull_hp"]),
		"defender_sunk": bool(def["sunk"]),
	}


func grapple_ship(attacker_id: int, defender_id: int) -> Dictionary:
	if attacker_id == defender_id or not _ships.has(attacker_id) or not _ships.has(defender_id):
		return {"ok": false, "error": "invalid_ship_pair"}
	var atk: Dictionary = _ships[attacker_id]
	var def: Dictionary = _ships[defender_id]
	if bool(atk["sunk"]) or bool(def["sunk"]):
		return {"ok": false, "error": "ship_already_sunk"}
	var dist := ship_distance_m(attacker_id, defender_id)
	if dist > MAX_GRAPPLE_RANGE_M:
		return {"ok": false, "error": "target_out_of_grapple_range", "distance_m": snappedf(dist, 0.1)}
	var rel_spd := absf(float(atk["speed_kts"]) - float(def["speed_kts"]))
	if rel_spd > 4.5:
		return {"ok": false, "error": "relative_speed_too_high_for_grapple", "rel_speed_kts": snappedf(rel_spd, 0.1)}

	atk["grappled_to"] = defender_id
	def["grappled_to"] = attacker_id
	var avg_kts := snappedf((float(atk["speed_kts"]) + float(def["speed_kts"])) * 0.35, 0.02)
	atk["speed_kts"] = avg_kts
	def["speed_kts"] = avg_kts
	return {"ok": true, "grappled_pair": [attacker_id, defender_id], "matched_speed_kts": avg_kts}


func resolve_boarding_round(attacker_id: int, defender_id: int, acting_slot: int) -> Dictionary:
	if not _ships.has(attacker_id) or not _ships.has(defender_id):
		return {"ok": false, "error": "invalid_ship_pair"}
	var atk: Dictionary = _ships[attacker_id]
	var def: Dictionary = _ships[defender_id]
	if int(atk["grappled_to"]) != defender_id:
		return {"ok": false, "error": "ships_not_grappled"}
	_next_seq += 1
	var atk_boarders := 1 + _station_count(atk, "boarder")
	var def_boarders := 1 + _station_count(def, "boarder")
	var atk_roll := float(atk_boarders) * 16.0 + float(atk["crew_morale"]) * 0.25 + RealmRng.draw_bell(world_seed, attacker_id, RealmRng.STREAM_POL_BATTLE, current_tick + defender_id, 6.0, _next_seq)
	var def_roll := float(def_boarders) * 14.0 + float(def["crew_morale"]) * 0.25 + RealmRng.draw_bell(world_seed, defender_id, RealmRng.STREAM_POL_BATTLE, current_tick + attacker_id, 6.0, _next_seq + 1)
	var attacker_won := atk_roll >= def_roll
	if attacker_won:
		def["crew_morale"] = snappedf(maxf(0.0, float(def["crew_morale"]) - 32.0), 0.1)
		if _slots.has(acting_slot):
			_slots[acting_slot]["boarding_wins"] = int(_slots[acting_slot]["boarding_wins"]) + 1
	else:
		atk["crew_morale"] = snappedf(maxf(0.0, float(atk["crew_morale"]) - 24.0), 0.1)
	var captured := float(def["crew_morale"]) <= 15.0
	if captured:
		def["owner_slot"] = int(atk["owner_slot"])
		_release_grapple(attacker_id)
	return {
		"ok": true,
		"attacker_won_round": attacker_won,
		"captured": captured,
		"attacker_morale": float(atk["crew_morale"]),
		"defender_morale": float(def["crew_morale"]),
	}


func _release_grapple(ship_id: int) -> void:
	if not _ships.has(ship_id):
		return
	var other_id := int(_ships[ship_id]["grappled_to"])
	_ships[ship_id]["grappled_to"] = 0
	if other_id != 0 and _ships.has(other_id):
		_ships[other_id]["grappled_to"] = 0


## Launches a pitch/oil fire-pot; when `arena` (`M9SpellComposer.MatterArena`) is supplied, executes REAL C++ MatterSim deck ignition!
func launch_fire_pot(attacker_id: int, defender_id: int, arena: M9SpellComposer.MatterArena = null) -> Dictionary:
	if attacker_id == defender_id or not _ships.has(attacker_id) or not _ships.has(defender_id):
		return {"ok": false, "error": "invalid_ship_pair"}
	var atk: Dictionary = _ships[attacker_id]
	var def: Dictionary = _ships[defender_id]
	if bool(atk["sunk"]) or bool(def["sunk"]):
		return {"ok": false, "error": "ship_already_sunk"}
	if int(atk["fire_pots"]) <= 0:
		return {"ok": false, "error": "no_fire_pots_remaining"}
	var dist := ship_distance_m(attacker_id, defender_id)
	if dist > MAX_FIREPOT_RANGE_M:
		return {"ok": false, "error": "target_out_of_firepot_range", "distance_m": snappedf(dist, 0.1)}

	atk["fire_pots"] = int(atk["fire_pots"]) - 1
	var matter_fire_cells := 0
	var matter_peak_temp := 18.0
	var blame_slot := clampi(10 + (int(atk["owner_slot"]) % 200), 1, 250)

	if arena != null and arena.sim != null:
		# Build wooden deck planks + pitch/lamp_oil splash inside live C++ MatterSim and ignite!
		var cx := arena.arena_size.x / 2
		var cz := arena.arena_size.z / 2
		arena.paint_box_named(Vector3i(cx - 6, 2, cz - 4), Vector3i(cx + 6, 3, cz + 4), "wood", true, 0)
		arena.paint_box_named(Vector3i(cx - 4, 4, cz - 3), Vector3i(cx + 4, 4, cz + 3), "thatch", true, 0)
		arena.paint_box_named(Vector3i(cx - 3, 5, cz - 2), Vector3i(cx + 3, 5, cz + 2), "lamp_oil", false, blame_slot)
		arena.sim.call(&"set_op_blame", blame_slot)
		arena.sim.call(&"add_heat", Vector3(float(cx), 4.5, float(cz)), 5.0, 720.0)
		arena.step_ticks(16)
		matter_fire_cells = arena.peak_fire_cells
		matter_peak_temp = arena.peak_temp_c

	def["deck_fire_intensity"] = snappedf(clampf(float(def["deck_fire_intensity"]) + 42.0, 0.0, 100.0), 0.1)
	def["hull_hp"] = snappedf(maxf(0.0, float(def["hull_hp"]) - 12.0), 0.1)
	return {
		"ok": true,
		"attacker_ship_id": attacker_id,
		"defender_ship_id": defender_id,
		"fire_pots_left": int(atk["fire_pots"]),
		"deck_fire_intensity": float(def["deck_fire_intensity"]),
		"matter_fire_cells": matter_fire_cells,
		"matter_peak_temp_c": snappedf(matter_peak_temp, 0.1),
		"blame_slot": blame_slot,
	}


func bail_and_patch(ship_id: int, slot: int, dt_s: float = 1.0, plug_leak: bool = true) -> Dictionary:
	if not _ships.has(ship_id) or not _slots.has(slot):
		return {"ok": false, "error": "invalid_ship_or_slot"}
	if not is_valid_finite(dt_s) or dt_s <= 0.0:
		return {"ok": false, "error": "invalid_dt_s"}
	var ship: Dictionary = _ships[ship_id]
	if bool(ship["sunk"]):
		return {"ok": false, "error": "ship_sunk"}

	var bailers := maxi(1, _station_count(ship, "bailer"))
	var pumped := snappedf(minf(float(ship["flooding_pct"]), 9.5 * float(bailers) * dt_s), 0.1)
	ship["flooding_pct"] = snappedf(maxf(0.0, float(ship["flooding_pct"]) - pumped), 0.1)
	var fire_doused := snappedf(minf(float(ship["deck_fire_intensity"]), 18.0 * float(bailers) * dt_s), 0.1)
	ship["deck_fire_intensity"] = snappedf(maxf(0.0, float(ship["deck_fire_intensity"]) - fire_doused), 0.1)

	var leak_plugged := false
	if plug_leak and int(ship["leaks"]) > 0 and int(ship["timber_patches"]) > 0:
		ship["leaks"] = int(ship["leaks"]) - 1
		ship["timber_patches"] = int(ship["timber_patches"]) - 1
		leak_plugged = true

	_slots[slot]["actions_done"] = int(_slots[slot]["actions_done"]) + 1
	return {
		"ok": true,
		"ship_id": ship_id,
		"water_bailed_pct": pumped,
		"fire_doused": fire_doused,
		"leak_plugged": leak_plugged,
		"flooding_pct": float(ship["flooding_pct"]),
		"leaks_remaining": int(ship["leaks"]),
		"deck_fire_intensity": float(ship["deck_fire_intensity"]),
	}


func execute_command(cmd: GameCommand, arena: M9SpellComposer.MatterArena = null) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	var err := CommandOps.check_args(cmd.op, cmd.args)
	if err != "":
		return {"ok": false, "error": err}
	var a: Dictionary = cmd.args
	match cmd.op:
		&"m13_ship_launch":
			return launch_ship(cmd.slot, String(a["ship_class"]), String(a.get("name", "")),
				Vector2(float(a.get("x", 0.0)), float(a.get("z", 0.0))), float(a.get("heading_deg", 90.0)))
		&"m13_ship_station":
			return assign_crew_station(int(a["ship_id"]), cmd.slot, String(a["station"]))
		&"m13_ship_helm":
			return set_helm_controls(int(a["ship_id"]), float(a.get("rudder_deg", 0.0)), float(a.get("sail_trim", 0.8)), bool(a.get("oars", false)))
		&"m13_ship_tack":
			return attempt_tack(int(a["ship_id"]), String(a["side"]))
		&"m13_ship_ram":
			return ram_ship(int(a["ship_id"]), int(a["target_ship_id"]))
		&"m13_ship_grapple":
			return grapple_ship(int(a["ship_id"]), int(a["target_ship_id"]))
		&"m13_ship_firepot":
			return launch_fire_pot(int(a["ship_id"]), int(a["target_ship_id"]), arena)
		&"m13_ship_bail":
			return bail_and_patch(int(a["ship_id"]), cmd.slot, float(a.get("dt_s", 1.0)), bool(a.get("plug_leak", true)))
		_:
			return {"ok": false, "error": "unsupported_naval_op:%s" % String(cmd.op)}


# ==============================================================================
# VOXEL LONGSHIP & COG HULL BUILDER (0 FLOATING VOXELS INVARIANT!)
# ==============================================================================

static func build_ship_volume(
	ship_class: String,
	seed_val: int,
	vol: VoxelVolume,
	origin: Vector3i,
	pal: VoxelPalette = null
) -> Dictionary:
	if not SHIP_CLASSES.has(ship_class):
		return {"ok": false, "error": "unknown_ship_class"}
	var use_pal: VoxelPalette = pal if pal != null else VoxelPalette.new(&"town")
	use_pal.apply_to(vol)

	var p_oak := _pal_id(use_pal, &"doak", &"oak", 0)
	var p_oak_mid := _pal_id(use_pal, &"oak", &"wood", 0)
	var p_plank := _pal_id(use_pal, &"plank", &"wood", 0)
	var p_plank_lt := _pal_id(use_pal, &"plank", &"wood", 2)
	var p_canvas := _pal_id(use_pal, &"canvas", &"linen", 0)
	var p_stripe := _pal_id(use_pal, &"rpaint", &"paint", 0)
	var p_blue := _pal_id(use_pal, &"dpaint", &"paint", 1)
	var p_iron := _pal_id(use_pal, &"iron", &"dstone", 0)
	var p_gold := _pal_id(use_pal, &"ochre", &"straw", 0)
	var p_lamp := _pal_id(use_pal, &"lamp", &"glass", 0)
	var p_rope := _pal_id(use_pal, &"rope", &"plank", 0)

	var bounds: Vector3i = SHIP_CLASSES[ship_class]["bounds"]
	var voxels_placed := 0
	var lights: Array[Dictionary] = []

	if ship_class == "longship":
		var lx := bounds.x  # 76
		var lz := bounds.z  # 26
		var cz := lz / 2    # 13
		var keel_x0 := 10
		var keel_x1 := lx - 11

		# 1. Continuous keel at y=0..1 (ground anchor plane for 0-floater BFS!)
		for x in range(keel_x0, keel_x1 + 1):
			_set_v(vol, origin + Vector3i(x, 0, cz), p_oak)
			_set_v(vol, origin + Vector3i(x, 1, cz), p_oak)
			_set_v(vol, origin + Vector3i(x, 1, cz - 1), p_oak)
			_set_v(vol, origin + Vector3i(x, 1, cz + 1), p_oak)
			voxels_placed += 4

		# 2. Tapered clinker hull shell (y=1..10) + solid floor & deck benches
		for x in range(keel_x0, keel_x1 + 1):
			var u := float(x - keel_x0) / float(maxi(1, keel_x1 - keel_x0))
			var beam_f := sin(u * PI)
			var half_w := clampi(int(round(1.0 + 7.2 * pow(beam_f, 0.72))), 1, 9)
			var sheer := int(round(pow(absf(u - 0.5) * 2.0, 2.2) * 4.5))
			var gunwale_y := 8 + sheer

			# Bottom bilge floor (y=2) connected to keel at y=1
			var bilge_w := maxi(1, half_w - 2)
			for dz in range(-bilge_w, bilge_w + 1):
				_set_v(vol, origin + Vector3i(x, 2, cz + dz), p_oak_mid if (x % 6 == 0) else p_plank)
				voxels_placed += 1

			# Stepping hull strakes outward & upward with continuous vertical overlap (zero floaters!)
			for y in range(2, gunwale_y + 1):
				var y_frac := float(y - 2) / float(maxi(1, gunwale_y - 2))
				var wy := clampi(int(round(lerpf(float(bilge_w), float(half_w), pow(y_frac, 0.75)))), 1, 9)
				var strake_id := p_oak if (y == gunwale_y or y % 3 == 0) else p_plank
				# Fill horizontal step from previous y so diagonal strakes stay 6-connected!
				var prev_wy := clampi(int(round(lerpf(float(bilge_w), float(half_w), pow(maxf(0.0, float(y - 3) / float(maxi(1, gunwale_y - 2))), 0.75)))), 1, 9)
				for dz_s in range(mini(wy, prev_wy), maxi(wy, prev_wy) + 1):
					_set_v(vol, origin + Vector3i(x, y, cz - dz_s), strake_id)
					_set_v(vol, origin + Vector3i(x, y, cz + dz_s), strake_id)
					voxels_placed += 2

			# Decking at y=5 across interior + rowing thwarts at y=6 every 7 voxels
			if half_w >= 3:
				for dz in range(-(half_w - 1), half_w):
					_set_v(vol, origin + Vector3i(x, 5, cz + dz), p_plank_lt if (x + dz) % 2 == 0 else p_plank)
					voxels_placed += 1
				if x >= keel_x0 + 10 and x <= keel_x1 - 10 and (x % 7 == 0):
					for dz in range(-(half_w - 1), half_w):
						_set_v(vol, origin + Vector3i(x, 6, cz + dz), p_oak_mid)
						voxels_placed += 1

			# Painted round shields along midship gunwales (directly attached to gunwale strake!)
			if x >= keel_x0 + 11 and x <= keel_x1 - 11 and ((x - keel_x0) % 6 == 0):
				var sh_col := p_stripe if ((x / 6) % 2 == 0) else p_gold
				if ((x / 6) % 3 == 0):
					sh_col = p_blue
				for sy in range(gunwale_y - 1, gunwale_y + 2):
					for sx in range(-1, 2):
						var col := p_iron if (sx == 0 and sy == gunwale_y) else sh_col
						_set_v(vol, origin + Vector3i(x + sx, sy, cz - half_w - 1), col)
						_set_v(vol, origin + Vector3i(x + sx, sy, cz + half_w + 1), col)
						voxels_placed += 2
				# Anchor shield center directly into gunwale rim
				_set_v(vol, origin + Vector3i(x, gunwale_y, cz - half_w), p_oak)
				_set_v(vol, origin + Vector3i(x, gunwale_y, cz + half_w), p_oak)

			# Oars projecting cleanly from hull (6-connected horizontal timber shafts)
			if x >= keel_x0 + 14 and x <= keel_x1 - 14 and ((x - keel_x0) % 8 == 2):
				for ox in range(1, 5):
					var oy := maxi(3, gunwale_y - 2 - (ox / 2))
					_set_v(vol, origin + Vector3i(x, oy, cz - half_w - ox), p_oak_mid)
					_set_v(vol, origin + Vector3i(x, oy + 1, cz - half_w - ox), p_oak_mid)
					_set_v(vol, origin + Vector3i(x, oy, cz + half_w + ox), p_oak_mid)
					_set_v(vol, origin + Vector3i(x, oy + 1, cz + half_w + ox), p_oak_mid)
					voxels_placed += 4

		# 3. Sweeping curved dragon prow (bow, x = keel_x1..lx-2) & matching sternpost (x = 2..keel_x0)
		var prow_pts := [
			Vector2i(keel_x1, 10), Vector2i(keel_x1 + 1, 11), Vector2i(keel_x1 + 2, 13),
			Vector2i(keel_x1 + 3, 15), Vector2i(keel_x1 + 4, 17), Vector2i(keel_x1 + 5, 20),
			Vector2i(keel_x1 + 6, 22), Vector2i(keel_x1 + 5, 24), Vector2i(keel_x1 + 4, 26),
			Vector2i(keel_x1 + 6, 27), Vector2i(keel_x1 + 8, 27),
		]
		var prev_p := Vector2i(keel_x1, 1)
		for pt: Vector2i in prow_pts:
			voxels_placed += _carve_connected_stem(vol, origin, prev_p, pt, cz, p_oak)
			prev_p = pt
		# Dragon snout & crest accent
		_set_v(vol, origin + Vector3i(keel_x1 + 8, 28, cz), p_gold)
		_set_v(vol, origin + Vector3i(keel_x1 + 7, 26, cz), p_stripe)
		_set_v(vol, origin + Vector3i(keel_x1 + 5, 27, cz), p_gold)
		voxels_placed += 3

		var stern_pts := [
			Vector2i(keel_x0, 10), Vector2i(keel_x0 - 1, 12), Vector2i(keel_x0 - 2, 14),
			Vector2i(keel_x0 - 3, 17), Vector2i(keel_x0 - 4, 20), Vector2i(keel_x0 - 3, 23),
			Vector2i(keel_x0 - 1, 24),
		]
		var prev_s := Vector2i(keel_x0, 1)
		for pt: Vector2i in stern_pts:
			voxels_placed += _carve_connected_stem(vol, origin, prev_s, pt, cz, p_oak)
			prev_s = pt

		# 4. Mast stepped into keelson (x = lx/2, y = 1..46), yardarm, billowing striped square sail & masthead lamp!
		var mx := lx / 2
		for y in range(1, 47):
			_set_v(vol, origin + Vector3i(mx, y, cz), p_oak_mid)
			if y <= 24:
				_set_v(vol, origin + Vector3i(mx - 1, y, cz), p_oak)
			voxels_placed += 2
		# Yardarm at y=39 spanning z = cz-10 .. cz+10
		var yard_y := 39
		for dz in range(-10, 11):
			_set_v(vol, origin + Vector3i(mx + 1, yard_y, cz + dz), p_oak)
			_set_v(vol, origin + Vector3i(mx, yard_y, cz + dz), p_oak)
			voxels_placed += 2
		# Billowing square sail (y=17..38) anchored continuously down from yardarm (0 floaters!)
		for y in range(17, yard_y):
			var v_f := float(y - 17) / float(yard_y - 17)
			var belly := int(round(sin(v_f * PI) * 5.0))
			var prev_belly := int(round(sin(maxf(0.0, float(y - 18) / float(yard_y - 17)) * PI) * 5.0))
			var x_lo := mini(mx + 1 + belly, mx + 1 + prev_belly)
			var x_hi := maxi(mx + 1 + belly, mx + 1 + prev_belly)
			for dz in range(-10, 11):
				var stripe_col := p_stripe if (posmod(dz + 10, 4) < 2) else p_canvas
				for sx in range(x_lo, x_hi + 1):
					_set_v(vol, origin + Vector3i(sx, y, cz + dz), stripe_col)
					voxels_placed += 1
		# Red/gold pennant streaming from masthead (connected horizontally from mx)
		for px in range(1, 8):
			_set_v(vol, origin + Vector3i(mx - px, 46, cz), p_stripe if px % 2 == 0 else p_gold)
			voxels_placed += 1
		# Glowing prow/masthead lanterns (6-connected to mast & prow stem!)
		_set_v(vol, origin + Vector3i(mx + 1, 43, cz), p_iron)
		_set_v(vol, origin + Vector3i(mx + 1, 42, cz), p_lamp)
		_set_v(vol, origin + Vector3i(keel_x1 + 4, 18, cz), p_iron)
		_set_v(vol, origin + Vector3i(keel_x1 + 3, 18, cz), p_lamp)
		lights.append({"pos": Vector3(origin + Vector3i(mx + 1, 42, cz)), "color": Color(1.0, 0.82, 0.45), "energy": 1.6, "range": 3.5})
		lights.append({"pos": Vector3(origin + Vector3i(keel_x1 + 3, 18, cz)), "color": Color(1.0, 0.72, 0.35), "energy": 1.3, "range": 3.0})
		# Stay rope from prow to masthead (6-connected diagonal stair)
		voxels_placed += _carve_connected_stem(vol, origin, Vector2i(mx, 44), Vector2i(keel_x1 + 2, 16), cz, p_rope)

	else:
		# Hanseatic War Cog: deep broad hull + forecastle + sterncastle + mast + crow's nest + square sail
		var lx := bounds.x  # 64
		var lz := bounds.z  # 30
		var cz := lz / 2    # 15
		var keel_x0 := 8
		var keel_x1 := lx - 9
		for x in range(keel_x0, keel_x1 + 1):
			for dz in range(-2, 3):
				_set_v(vol, origin + Vector3i(x, 0, cz + dz), p_oak)
				_set_v(vol, origin + Vector3i(x, 1, cz + dz), p_oak)
				voxels_placed += 2
			var u := float(x - keel_x0) / float(maxi(1, keel_x1 - keel_x0))
			var half_w := clampi(int(round(2.5 + 8.5 * pow(sin(u * PI), 0.55))), 2, 11)
			var wall_h := 13
			if x <= keel_x0 + 12:
				wall_h = 20  # Sterncastle
			elif x >= keel_x1 - 10:
				wall_h = 18  # Forecastle
			for dz in range(-(half_w - 1), half_w):
				_set_v(vol, origin + Vector3i(x, 2, cz + dz), p_oak_mid)
				_set_v(vol, origin + Vector3i(x, 9, cz + dz), p_plank)
				if wall_h > 13:
					_set_v(vol, origin + Vector3i(x, wall_h - 3, cz + dz), p_plank_lt)
				voxels_placed += 2
			for y in range(2, wall_h + 1):
				var is_crenel := (y == wall_h) and (wall_h > 13) and (x % 2 == 1)
				if is_crenel:
					continue
				var col := p_oak if (y == wall_h or y % 4 == 0) else p_plank
				_set_v(vol, origin + Vector3i(x, y, cz - half_w), col)
				_set_v(vol, origin + Vector3i(x, y, cz + half_w), col)
				voxels_placed += 2
				# Close stern transom & bow bulkhead solidly so castles & stern lantern are 6-connected!
				if x == keel_x0 or x == keel_x1:
					for dz_b in range(-(half_w - 1), half_w):
						_set_v(vol, origin + Vector3i(x, y, cz + dz_b), col)
						voxels_placed += 1
		# Stern rudder + stern lantern anchored cleanly into stern transom
		for y in range(1, 14):
			_set_v(vol, origin + Vector3i(keel_x0 - 1, y, cz), p_oak)
			_set_v(vol, origin + Vector3i(keel_x0 - 2, y, cz), p_oak)
			voxels_placed += 2
		_set_v(vol, origin + Vector3i(keel_x0, 20, cz), p_oak)
		_set_v(vol, origin + Vector3i(keel_x0 - 1, 20, cz), p_iron)
		_set_v(vol, origin + Vector3i(keel_x0 - 1, 19, cz), p_lamp)
		lights.append({"pos": Vector3(origin + Vector3i(keel_x0 - 1, 19, cz)), "color": Color(1.0, 0.78, 0.40), "energy": 1.5, "range": 3.2})

		# Mast + Crow's Nest + Square Sail
		var mx := lx / 2
		for y in range(1, 52):
			_set_v(vol, origin + Vector3i(mx, y, cz), p_oak_mid)
			_set_v(vol, origin + Vector3i(mx - 1, y, cz), p_oak)
			voxels_placed += 2
		# Crow's nest at y=44..46
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				_set_v(vol, origin + Vector3i(mx + dx, 44, cz + dz), p_oak)
				if abs(dx) == 2 or abs(dz) == 2:
					_set_v(vol, origin + Vector3i(mx + dx, 45, cz + dz), p_plank)
					_set_v(vol, origin + Vector3i(mx + dx, 46, cz + dz), p_oak)
				voxels_placed += 3
		# Yardarm & Sail
		for dz in range(-11, 12):
			_set_v(vol, origin + Vector3i(mx + 1, 40, cz + dz), p_oak)
			_set_v(vol, origin + Vector3i(mx, 40, cz + dz), p_oak)
			voxels_placed += 2
		for y in range(18, 40):
			var v_f := float(y - 18) / 22.0
			var belly := int(round(sin(v_f * PI) * 4.0))
			var prev_belly := int(round(sin(maxf(0.0, float(y - 19) / 22.0) * PI) * 4.0))
			for dz in range(-11, 12):
				var scol := p_blue if (abs(dz) <= 2 or abs(y - 29) <= 2) else p_canvas
				for sx in range(mini(mx + 1 + belly, mx + 1 + prev_belly), maxi(mx + 1 + belly, mx + 1 + prev_belly) + 1):
					_set_v(vol, origin + Vector3i(sx, y, cz + dz), scol)
					voxels_placed += 1

	var audit := audit_ship_floaters(vol, origin, bounds)
	var ship_hash := RealmRng.hash_variant({
		"ship_class": ship_class,
		"seed": seed_val,
		"voxels_placed": voxels_placed,
		"solid_total": int(audit["solid_total"]),
		"floating": int(audit["floating"]),
	})
	return {
		"ok": int(audit["floating"]) == 0,
		"ship_class": ship_class,
		"bounds": bounds,
		"voxels_placed": voxels_placed,
		"solid_total": int(audit["solid_total"]),
		"floating": int(audit["floating"]),
		"palette": use_pal,
		"lights": lights,
		"hash": ship_hash,
	}


static func _carve_connected_stem(vol: VoxelVolume, origin: Vector3i, a: Vector2i, b: Vector2i, cz: int, mat_id: int) -> int:
	var placed := 0
	var x := a.x
	var y := a.y
	_set_v(vol, origin + Vector3i(x, y, cz), mat_id)
	placed += 1
	while x != b.x or y != b.y:
		if x != b.x:
			x += 1 if b.x > x else -1
			_set_v(vol, origin + Vector3i(x, y, cz), mat_id)
			placed += 1
		if y != b.y:
			y += 1 if b.y > y else -1
			_set_v(vol, origin + Vector3i(x, y, cz), mat_id)
			placed += 1
	return placed


static func _set_v(vol: VoxelVolume, p: Vector3i, id: int) -> void:
	var sz := vol.get_size()
	if p.x >= 0 and p.y >= 0 and p.z >= 0 and p.x < sz.x and p.y < sz.y and p.z < sz.z:
		vol.set_voxel(p.x, p.y, p.z, id)


static func _pal_id(pal: VoxelPalette, primary: StringName, fallback: StringName, idx: int) -> int:
	var arr: Array = pal.groups.get(primary, pal.groups.get(fallback, [1]))
	if arr.is_empty():
		return 1
	return int(arr[clampi(idx, 0, arr.size() - 1)])


## Verifies 6-connected support of every solid voxel in the ship region down to the keel plane `origin.y`.
static func audit_ship_floaters(vol: VoxelVolume, origin: Vector3i, bounds: Vector3i) -> Dictionary:
	var vsz := vol.get_size()
	var data := vol.get_data()
	var x0 := clampi(origin.x, 0, vsz.x)
	var y0 := clampi(origin.y, 0, vsz.y)
	var z0 := clampi(origin.z, 0, vsz.z)
	var x1 := clampi(origin.x + bounds.x, 0, vsz.x)
	var y1 := clampi(origin.y + bounds.y, 0, vsz.y)
	var z1 := clampi(origin.z + bounds.z, 0, vsz.z)
	var sx := x1 - x0
	var sy := y1 - y0
	var sz := z1 - z0
	if sx <= 0 or sy <= 0 or sz <= 0:
		return {"solid_total": 0, "floating": 0}
	var n := sx * sy * sz
	var is_s := PackedByteArray(); is_s.resize(n); is_s.fill(0)
	var vis := PackedByteArray(); vis.resize(n); vis.fill(0)
	var stride_z := sx
	var stride_y := sx * sz
	var solid_total := 0
	var q := PackedInt32Array()
	var q_list: Array[int] = []

	for ly in sy:
		var vy := (y0 + ly) * vsz.z
		var off_y := ly * stride_y
		for lz in sz:
			var row := vsz.x * ((z0 + lz) + vy)
			var off_z := off_y + lz * stride_z
			for lx in sx:
				if data[(x0 + lx) + row] != 0:
					var idx := off_z + lx
					is_s[idx] = 1
					solid_total += 1
					if ly == 0:
						vis[idx] = 1
						q_list.append(idx)

	q.resize(maxi(1, solid_total))
	var q_tail := 0
	for idx: int in q_list:
		q[q_tail] = idx
		q_tail += 1
	var head := 0
	while head < q_tail:
		var idx := q[head]
		head += 1
		var rem := idx % stride_y
		var ly := idx / stride_y
		var lz := rem / stride_z
		var lx := rem % stride_z
		if lx > 0 and is_s[idx - 1] == 1 and vis[idx - 1] == 0:
			vis[idx - 1] = 1; q[q_tail] = idx - 1; q_tail += 1
		if lx + 1 < sx and is_s[idx + 1] == 1 and vis[idx + 1] == 0:
			vis[idx + 1] = 1; q[q_tail] = idx + 1; q_tail += 1
		if lz > 0 and is_s[idx - stride_z] == 1 and vis[idx - stride_z] == 0:
			vis[idx - stride_z] = 1; q[q_tail] = idx - stride_z; q_tail += 1
		if lz + 1 < sz and is_s[idx + stride_z] == 1 and vis[idx + stride_z] == 0:
			vis[idx + stride_z] = 1; q[q_tail] = idx + stride_z; q_tail += 1
		if ly > 0 and is_s[idx - stride_y] == 1 and vis[idx - stride_y] == 0:
			vis[idx - stride_y] = 1; q[q_tail] = idx - stride_y; q_tail += 1
		if ly + 1 < sy and is_s[idx + stride_y] == 1 and vis[idx + stride_y] == 0:
			vis[idx + stride_y] = 1; q[q_tail] = idx + stride_y; q_tail += 1

	var floating := 0
	for idx in n:
		if is_s[idx] == 1 and vis[idx] == 0:
			floating += 1
	return {"solid_total": solid_total, "floating": floating}


## Builds a live undulating `VoxelLiquid` wave surface mesh for Forward+ ocean rendering!
static func build_ocean_wave_mesh(
	grid_xz: Vector2i,
	base_level_vox: float,
	voxel_size: float,
	offset_vox: Vector3,
	wave_phase: float = 0.0,
	swell_amp_vox: float = 0.75
) -> ArrayMesh:
	var levels := PackedFloat32Array()
	levels.resize(grid_xz.x * grid_xz.y)
	for z in grid_xz.y:
		for x in grid_xz.x:
			var w1 := sin(float(x) * 0.14 + float(z) * 0.06 + wave_phase) * swell_amp_vox
			var w2 := cos(float(z) * 0.19 - float(x) * 0.05 + wave_phase * 1.3) * (swell_amp_vox * 0.45)
			levels[z * grid_xz.x + x] = base_level_vox + w1 + w2
	return VoxelLiquid.build_mesh(levels, grid_xz, voxel_size, offset_vox)


# ==============================================================================
# DETERMINISTIC HASHING & LOSSLESS $i64 PERSISTENCE
# ==============================================================================

func _serialize_slot(slot: int) -> Dictionary:
	var st: Dictionary = _slots[slot]
	var owned_hex: Array[String] = []
	for sid_v in (st["owned_ship_ids"] as Array):
		owned_hex.append(RealmRng.to_hex64(int(sid_v)))
	owned_hex.sort()
	return {
		"slot_i64": RealmRng.to_hex64(slot),
		"ship_id_i64": RealmRng.to_hex64(int(st["ship_id"])),
		"station": String(st["station"]),
		"owned_ship_ids_i64": owned_hex,
		"actions_done": int(st["actions_done"]),
		"boarding_wins": int(st["boarding_wins"]),
	}


func slot_hash(slot: int) -> String:
	if not _slots.has(slot):
		return ""
	var own_ships := {}
	for sid_v in (_slots[slot]["owned_ship_ids"] as Array):
		var sid := int(sid_v)
		if _ships.has(sid):
			own_ships[str(sid)] = _serialize_ship(sid)
	return RealmRng.hash_variant({"slot": _serialize_slot(slot), "owned_ships": own_ships})


func _serialize_ship(sid: int) -> Dictionary:
	var sh: Dictionary = (_ships[sid] as Dictionary).duplicate(true)
	sh["ship_id_i64"] = RealmRng.to_hex64(sid)
	sh["owner_slot_i64"] = RealmRng.to_hex64(int(sh["owner_slot"]))
	sh["grappled_to_i64"] = RealmRng.to_hex64(int(sh["grappled_to"]))
	return sh


func state_hash() -> String:
	return RealmRng.hash_variant(to_dict())


func to_dict() -> Dictionary:
	var slots_out := {}
	for s: int in active_slots():
		slots_out[str(s)] = _serialize_slot(s)
	var ships_out := {}
	var sids: Array[int] = []
	for k in _ships:
		sids.append(int(k))
	sids.sort()
	for sid: int in sids:
		ships_out[str(sid)] = _serialize_ship(sid)
	return {
		"format": SCHEMA_FORMAT,
		"world_seed_i64": RealmRng.to_hex64(world_seed),
		"current_tick_i64": RealmRng.to_hex64(current_tick),
		"next_ship_id_i64": RealmRng.to_hex64(_next_ship_id),
		"next_seq_i64": RealmRng.to_hex64(_next_seq),
		"wind_from_deg": wind_from_deg,
		"wind_speed_kts": wind_speed_kts,
		"slots": slots_out,
		"ships": ships_out,
	}


func from_dict(snap: Variant) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = snap
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_naval_format"}
	var p_seed := RealmRng.from_hex64(d.get("world_seed_i64", null))
	var p_tick := RealmRng.from_hex64(d.get("current_tick_i64", null))
	var p_nsid := RealmRng.from_hex64(d.get("next_ship_id_i64", null))
	var p_nseq := RealmRng.from_hex64(d.get("next_seq_i64", null))
	if not (bool(p_seed["ok"]) and bool(p_tick["ok"]) and bool(p_nsid["ok"]) and bool(p_nseq["ok"])):
		return {"ok": false, "error": "invalid_naval_hex64"}
	if not (d.get("slots", null) is Dictionary) or not (d.get("ships", null) is Dictionary):
		return {"ok": false, "error": "missing_slots_or_ships"}

	var new_slots := {}
	for k in (d["slots"] as Dictionary):
		var sv: Variant = (d["slots"] as Dictionary)[k]
		if not (sv is Dictionary):
			return {"ok": false, "error": "slot_not_dict"}
		var sd: Dictionary = sv
		var p_shex := RealmRng.from_hex64(sd.get("slot_i64", null))
		var p_shid := RealmRng.from_hex64(sd.get("ship_id_i64", null))
		if not bool(p_shex["ok"]) or not bool(p_shid["ok"]):
			return {"ok": false, "error": "slot_hex_invalid"}
		var slot_i := int(p_shex["value"])
		var owned_ids: Array = []
		for oh in (sd.get("owned_ship_ids_i64", []) as Array):
			var p_oh := RealmRng.from_hex64(oh)
			if not bool(p_oh["ok"]):
				return {"ok": false, "error": "owned_ship_hex_invalid"}
			owned_ids.append(int(p_oh["value"]))
		new_slots[slot_i] = {
			"slot": slot_i,
			"ship_id": int(p_shid["value"]),
			"station": String(sd.get("station", "")),
			"owned_ship_ids": owned_ids,
			"actions_done": int(sd.get("actions_done", 0)),
			"boarding_wins": int(sd.get("boarding_wins", 0)),
		}

	var new_ships := {}
	for k in (d["ships"] as Dictionary):
		var shv: Variant = (d["ships"] as Dictionary)[k]
		if not (shv is Dictionary):
			return {"ok": false, "error": "ship_not_dict"}
		var shd: Dictionary = (shv as Dictionary).duplicate(true)
		var p_id := RealmRng.from_hex64(shd.get("ship_id_i64", null))
		var p_own := RealmRng.from_hex64(shd.get("owner_slot_i64", null))
		var p_grp := RealmRng.from_hex64(shd.get("grappled_to_i64", null))
		if not (bool(p_id["ok"]) and bool(p_own["ok"]) and bool(p_grp["ok"])):
			return {"ok": false, "error": "ship_hex_invalid"}
		var sid := int(p_id["value"])
		shd.erase("ship_id_i64")
		shd.erase("owner_slot_i64")
		shd.erase("grappled_to_i64")
		shd["ship_id"] = sid
		shd["owner_slot"] = int(p_own["value"])
		shd["grappled_to"] = int(p_grp["value"])
		shd["leaks"] = int(shd.get("leaks", 0))
		shd["fire_pots"] = int(shd.get("fire_pots", 0))
		shd["timber_patches"] = int(shd.get("timber_patches", 0))
		new_ships[sid] = shd

	world_seed = int(p_seed["value"])
	current_tick = int(p_tick["value"])
	_next_ship_id = int(p_nsid["value"])
	_next_seq = int(p_nseq["value"])
	wind_from_deg = _wrap_deg(float(d.get("wind_from_deg", 0.0)))
	wind_speed_kts = float(d.get("wind_speed_kts", 14.0))
	_slots = new_slots
	_ships = new_ships
	return {"ok": true}
