class_name MountedCombatSim
extends RefCounted
## M13 Depth & Breadth — Mounted Combat & Mount Gear Simulation (native in `game/depth/`).
## Integrates cleanly with canonical `M9ArmourMaterials`, `M9DirectionalCombat`, `TravelSim`,
## `CommandOps`, and `RealmRng`:
##   - Mount gear: material-backed barding (`M9ArmourMaterials`), saddlebags (`TravelSim` carry sync),
##     spurs (charge acceleration & rearing control), stirrups (unhorsing stability & lance bracing)
##   - Velocity-scaled couched lance charges & horseback 4-way directional swings
##   - Mount poise, rearing shock states, and deterministic rider unhorsing checks
## Strictly `slot: int`-keyed (`MULTIPLAYER_READY.md`) with lossless `$i64` persistence via `RealmRng`.

const SCHEMA_FORMAT := "m13_mounted_combat/1"
const MAX_SLOT := 254
const MIN_COUCH_SPEED_MPS := 7.5
const MAX_MOUNT_SPEED_MPS := 18.0
const TICK_HZ := 60.0

const GAIT_SPEED_FRAC := {
	"halt": 0.0,
	"walk": 0.42,
	"trot": 0.68,
	"canter": 0.86,
	"gallop": 1.00,
}

const GAIT_STAMINA_PER_SEC := {
	"halt": -6.0,
	"walk": -2.5,
	"trot": 1.2,
	"canter": 4.2,
	"gallop": 8.5,
}

const SADDLEBAG_TIERS := {
	"none": {"label": "No Saddlebags", "bonus_cap_kg": 0.0, "mass_kg": 0.0},
	"light_pouches": {"label": "Leather Belt Pouches", "bonus_cap_kg": 15.0, "mass_kg": 1.4},
	"travel_bags": {"label": "Waxed Travel Saddlebags", "bonus_cap_kg": 30.0, "mass_kg": 3.0},
	"war_panniers": {"label": "Reinforced War Panniers", "bonus_cap_kg": 45.0, "mass_kg": 5.2},
	"pack_frame": {"label": "Timber Pack Frame", "bonus_cap_kg": 60.0, "mass_kg": 7.5},
}

const SPUR_TIERS := {
	"none": {"label": "Unspurred Boots", "accel_bonus": 0.0, "calm_bonus": 0.0, "stamina_mult": 1.0},
	"prick_iron": {"label": "Iron Prick Spurs", "accel_bonus": 0.14, "calm_bonus": 8.0, "stamina_mult": 1.05},
	"rowel_steel": {"label": "Steel Rowel Spurs", "accel_bonus": 0.24, "calm_bonus": 15.0, "stamina_mult": 1.08},
	"gilded_masterwork": {"label": "Masterwork Rowel Spurs", "accel_bonus": 0.32, "calm_bonus": 22.0, "stamina_mult": 1.02},
}

const STIRRUP_TIERS := {
	"none": {"label": "Bareback / No Stirrups", "stability_bonus": 0.0, "couch_bonus": 0.0, "poise_mit": 0.0},
	"rope_loops": {"label": "Braided Rope Stirrups", "stability_bonus": 14.0, "couch_bonus": 0.06, "poise_mit": 0.10},
	"iron_stirrups": {"label": "Forged Iron Stirrups", "stability_bonus": 28.0, "couch_bonus": 0.14, "poise_mit": 0.22},
	"high_cantle_war": {"label": "High-Cantle War Saddle & Stirrups", "stability_bonus": 44.0, "couch_bonus": 0.22, "poise_mit": 0.34},
}

const BARDING_BASE_MASS_KG := {
	"con.padded": 8.0,
	"con.leather": 12.0,
	"con.mail": 24.0,
	"con.scale": 28.0,
	"con.lamellar": 26.0,
	"con.brigandine": 25.0,
	"con.plate": 36.0,
}

var world_seed: int = 1313
var current_tick: int = 0
var armour_ref: M9ArmourMaterials
var combat_ref: M9DirectionalCombat
var travel_ref: TravelSim = null

var _next_mount_id: int = 41001
var _next_action_seq: int = 1
var _slots: Dictionary = {}  # int slot -> slot mounted state dict


func _init(
	p_seed: int = 1313,
	p_armour: M9ArmourMaterials = null,
	p_combat: M9DirectionalCombat = null,
	p_travel: TravelSim = null
) -> void:
	world_seed = p_seed
	armour_ref = p_armour if p_armour != null else M9ArmourMaterials.new()
	combat_ref = p_combat if p_combat != null else M9DirectionalCombat.new(p_seed)
	travel_ref = p_travel
	register_command_ops()


static func register_command_ops() -> void:
	CommandOps.register(&"m13_equip_mount_gear", CommandOps.Route.SIM, ["mount_id", "gear_slot"])
	CommandOps.register(&"m13_mount_accelerate", CommandOps.Route.BUBBLE, ["gait"])
	CommandOps.register(&"m13_couch_lance", CommandOps.Route.BUBBLE, ["weapon_id"])
	CommandOps.register(&"m13_lance_strike", CommandOps.Route.BUBBLE, ["target"])
	CommandOps.register(&"m13_mounted_swing", CommandOps.Route.BUBBLE, ["dir", "target"])
	CommandOps.register(&"m13_calm_mount", CommandOps.Route.BUBBLE, [])


static func is_valid_slot(v: Variant) -> bool:
	return v is int and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT


static func is_valid_finite(v: Variant) -> bool:
	return (v is int or v is float) and not (v is bool) and is_finite(float(v))


static func _parse_slot_key(k: Variant) -> Dictionary:
	if k is int and not (k is bool):
		var iv := int(k)
		return {"ok": iv >= 0 and iv <= MAX_SLOT, "slot": iv}
	if k is String or k is StringName:
		var s := String(k).strip_edges()
		if s.is_valid_int():
			var iv := s.to_int()
			return {"ok": iv >= 0 and iv <= MAX_SLOT, "slot": iv}
	return {"ok": false, "slot": -1}


# ==============================================================================
# SLOT LIFECYCLE & MOUNT REGISTRATION
# ==============================================================================

func register_slot(slot: int, opts: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot"}
	if _slots.has(slot):
		return {"ok": false, "error": "slot_already_registered"}
	var riding_skill := float(opts.get("riding_skill", 50.0))
	if not is_valid_finite(riding_skill) or riding_skill < 0.0 or riding_skill > 100.0:
		return {"ok": false, "error": "invalid_riding_skill"}
	_slots[slot] = {
		"slot": slot,
		"riding_skill": snappedf(riding_skill, 0.1),
		"active_mount_id": 0,
		"mounted": false,
		"unhorsed_stun_ticks": 0,
		"unhorsed_count": 0,
		"lances_shattered": 0,
		"couched_hits": 0,
		"mounted_swings": 0,
		"mounts": {},  # int mount_id -> mount dict
		"combat_log": [],
	}
	return {"ok": true, "slot": slot}


func unregister_slot(slot: int) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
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


func get_slot_state(slot: int) -> Dictionary:
	if not _slots.has(slot):
		return {}
	return (_slots[slot] as Dictionary).duplicate(true)


func register_mount(slot: int, breed: String, mount_name: String = "", explicit_id: int = 0) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not TravelSim.MOUNT_BREEDS.has(breed):
		return {"ok": false, "error": "unknown_mount_breed", "breed": breed}
	var spec: Dictionary = TravelSim.MOUNT_BREEDS[breed]
	var mid := explicit_id if explicit_id > 0 else _next_mount_id
	if explicit_id <= 0:
		_next_mount_id += 1
	else:
		_next_mount_id = maxi(_next_mount_id, explicit_id + 1)

	var st: Dictionary = _slots[slot]
	var mounts: Dictionary = st["mounts"]
	if mounts.has(mid):
		return {"ok": false, "error": "mount_already_registered", "mount_id": mid}

	var base_hp := 160.0 if breed == "warhorse" else (140.0 if breed == "pack_mule" else 120.0)
	var base_poise := 75.0 if breed == "warhorse" else (55.0 if breed == "alpine_pony" else 48.0)
	var m := {
		"mount_id": mid,
		"owner_slot": slot,
		"breed": breed,
		"name": mount_name.strip_edges() if not mount_name.strip_edges().is_empty() else "%s #%d" % [String(spec["label"]), mid],
		"base_speed_mult": float(spec["speed_mult"]),
		"base_saddlebag_cap_kg": float(spec["saddlebag_cap_kg"]),
		"boldness": int(spec["boldness"]),
		"hp": base_hp,
		"max_hp": base_hp,
		"stamina": float(spec["max_stamina"]),
		"max_stamina": float(spec["max_stamina"]),
		"poise": base_poise,
		"max_poise": base_poise,
		"gait": "halt",
		"speed_mps": 0.0,
		"heading_deg": 0.0,
		"rearing_ticks": 0,
		"lance_couched": false,
		"couched_weapon_id": "",
		"charge_distance_m": 0.0,
		"barding": {},  # empty -> unarmoured
		"saddlebags": "none",
		"spurs": "none",
		"stirrups": "none",
	}
	mounts[mid] = m
	return {"ok": true, "mount_id": mid, "mount": m.duplicate(true)}


## Binds an existing mount owned in `TravelSim` into `MountedCombatSim` so gear & unhorsing stay synced.
func bind_travel_mount(slot: int, travel: TravelSim, mount_id: int) -> Dictionary:
	if not _slots.has(slot) or travel == null:
		return {"ok": false, "error": "invalid_slot_or_travel"}
	var tstate := travel.get_slot_state(slot)
	var owned: Dictionary = tstate.get("owned_mounts", {})
	if not owned.has(mount_id):
		return {"ok": false, "error": "travel_mount_not_owned", "mount_id": mount_id}
	travel_ref = travel
	var tm: Dictionary = owned[mount_id]
	var res := register_mount(slot, String(tm["breed"]), String(tm["name"]), mount_id)
	if not bool(res["ok"]):
		return res
	var m: Dictionary = (_slots[slot]["mounts"] as Dictionary)[mount_id]
	m["boldness"] = int(tm.get("boldness", m["boldness"]))
	m["stamina"] = float(tm.get("stamina", m["stamina"]))
	m["max_stamina"] = float(tm.get("max_stamina", m["max_stamina"]))
	if int(tstate.get("mounted_id", 0)) == mount_id:
		_slots[slot]["active_mount_id"] = mount_id
		_slots[slot]["mounted"] = true
	return {"ok": true, "mount_id": mount_id, "synced_from_travel": true}


func mount_up(slot: int, mount_id: int) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var st: Dictionary = _slots[slot]
	if int(st["unhorsed_stun_ticks"]) > 0:
		return {"ok": false, "error": "rider_stunned_from_fall", "stun_ticks": int(st["unhorsed_stun_ticks"])}
	var mounts: Dictionary = st["mounts"]
	if not mounts.has(mount_id):
		return {"ok": false, "error": "mount_not_owned", "mount_id": mount_id}
	var m: Dictionary = mounts[mount_id]
	if float(m["hp"]) <= 0.0:
		return {"ok": false, "error": "mount_incapacitated"}
	st["active_mount_id"] = mount_id
	st["mounted"] = true
	m["gait"] = "walk"
	m["speed_mps"] = snappedf(_target_speed_mps(m, "walk"), 0.01)
	if travel_ref != null and travel_ref.slots.has(slot):
		var ts: Dictionary = travel_ref.slots[slot]
		if (ts["owned_mounts"] as Dictionary).has(mount_id):
			travel_ref.mount_up(slot, mount_id)
	return {"ok": true, "mount_id": mount_id, "speed_mps": float(m["speed_mps"])}


func dismount(slot: int) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var st: Dictionary = _slots[slot]
	var mid := int(st["active_mount_id"])
	if mid != 0 and (st["mounts"] as Dictionary).has(mid):
		var m: Dictionary = (st["mounts"] as Dictionary)[mid]
		m["gait"] = "halt"
		m["speed_mps"] = 0.0
		m["lance_couched"] = false
		m["couched_weapon_id"] = ""
	st["active_mount_id"] = 0
	st["mounted"] = false
	if travel_ref != null and travel_ref.slots.has(slot):
		travel_ref.dismount(slot)
	return {"ok": true}


# ==============================================================================
# MOUNT GEAR (BARDING VIA M9ArmourMaterials, SADDLEBAGS, SPURS, STIRRUPS)
# ==============================================================================

func equip_barding(
	slot: int,
	mount_id: int,
	construction_id: String,
	material_id: String,
	opts: Dictionary = {}
) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var mounts: Dictionary = _slots[slot]["mounts"]
	if not mounts.has(mount_id):
		return {"ok": false, "error": "mount_not_owned", "mount_id": mount_id}
	if not armour_ref.constructions.has(construction_id):
		return {"ok": false, "error": "unknown_barding_construction", "construction": construction_id}
	var mat := armour_ref.resolve_material(material_id)
	if not bool(mat["ok"]):
		return mat
	var cov := float(opts.get("coverage", 0.85))
	var cond := float(opts.get("condition", 1.0))
	if not is_valid_finite(cov) or cov <= 0.0 or cov > 1.0 or not is_valid_finite(cond) or cond <= 0.0 or cond > 1.0:
		return {"ok": false, "error": "invalid_barding_params"}

	var base_mass := float(BARDING_BASE_MASS_KG.get(construction_id, 18.0))
	var mass_kg := snappedf(base_mass * float(mat["mass_mult"]) * cov, 0.1)
	var m: Dictionary = mounts[mount_id]
	m["barding"] = {
		"construction": construction_id,
		"gear_id": String(mat["gear_id"]),
		"material_label": String(mat["label"]),
		"matter_name": String(mat["matter_name"]),
		"armour_mult": float(mat["armour_mult"]),
		"mass_mult": float(mat["mass_mult"]),
		"mass_kg": mass_kg,
		"coverage": snappedf(cov, 0.01),
		"condition": snappedf(cond, 0.001),
		"dents": 0,
		"corrosion_steps": 0,
		"soak": 0.0,
		"burning": false,
		"matter_props": (mat["matter_props"] as Dictionary).duplicate(true),
	}
	return {
		"ok": true,
		"mount_id": mount_id,
		"barding_material": String(mat["label"]),
		"gear_id": String(mat["gear_id"]),
		"mass_kg": mass_kg,
		"max_gallop_mps": snappedf(_target_speed_mps(m, "gallop"), 0.01),
	}


func equip_mount_gear(slot: int, mount_id: int, gear_slot: String, tier_or_spec: Variant) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var mounts: Dictionary = _slots[slot]["mounts"]
	if not mounts.has(mount_id):
		return {"ok": false, "error": "mount_not_owned", "mount_id": mount_id}
	var m: Dictionary = mounts[mount_id]
	match gear_slot:
		"barding":
			if not (tier_or_spec is Dictionary):
				return {"ok": false, "error": "barding_requires_dict_spec"}
			var bs: Dictionary = tier_or_spec
			return equip_barding(slot, mount_id, String(bs.get("construction", "con.leather")), String(bs.get("material", "leather")), bs)
		"saddlebags":
			var tid := String(tier_or_spec)
			if not SADDLEBAG_TIERS.has(tid):
				return {"ok": false, "error": "unknown_saddlebags_tier", "tier": tid}
			m["saddlebags"] = tid
			var new_cap := effective_saddlebag_cap_kg(slot, mount_id)
			if travel_ref != null and travel_ref.slots.has(slot):
				var t_owned: Dictionary = travel_ref.slots[slot]["owned_mounts"]
				if t_owned.has(mount_id):
					(t_owned[mount_id] as Dictionary)["saddlebag_cap_kg"] = new_cap
			return {"ok": true, "mount_id": mount_id, "saddlebags": tid, "carry_cap_kg": new_cap}
		"spurs":
			var tid := String(tier_or_spec)
			if not SPUR_TIERS.has(tid):
				return {"ok": false, "error": "unknown_spurs_tier", "tier": tid}
			m["spurs"] = tid
			return {"ok": true, "mount_id": mount_id, "spurs": tid, "accel_bonus": float(SPUR_TIERS[tid]["accel_bonus"])}
		"stirrups":
			var tid := String(tier_or_spec)
			if not STIRRUP_TIERS.has(tid):
				return {"ok": false, "error": "unknown_stirrups_tier", "tier": tid}
			m["stirrups"] = tid
			return {"ok": true, "mount_id": mount_id, "stirrups": tid, "stability_bonus": float(STIRRUP_TIERS[tid]["stability_bonus"])}
		_:
			return {"ok": false, "error": "unknown_mount_gear_slot", "gear_slot": gear_slot}


func effective_saddlebag_cap_kg(slot: int, mount_id: int) -> float:
	if not _slots.has(slot) or not (_slots[slot]["mounts"] as Dictionary).has(mount_id):
		return 0.0
	var m: Dictionary = (_slots[slot]["mounts"] as Dictionary)[mount_id]
	var sb_spec: Dictionary = SADDLEBAG_TIERS.get(String(m["saddlebags"]), SADDLEBAG_TIERS["none"])
	return snappedf(float(m["base_saddlebag_cap_kg"]) + float(sb_spec["bonus_cap_kg"]), 0.1)


func mount_gear_mass_kg(m: Dictionary) -> float:
	var mass := 0.0
	var bard: Dictionary = m.get("barding", {})
	if not bard.is_empty():
		mass += float(bard.get("mass_kg", 0.0))
	var sb_spec: Dictionary = SADDLEBAG_TIERS.get(String(m.get("saddlebags", "none")), SADDLEBAG_TIERS["none"])
	mass += float(sb_spec["mass_kg"])
	return snappedf(mass, 0.1)


func _target_speed_mps(m: Dictionary, gait: String) -> float:
	var gfrac := float(GAIT_SPEED_FRAC.get(gait, 0.0))
	if gfrac <= 0.0 or int(m["rearing_ticks"]) > 0:
		return 0.0
	var raw_top := TravelSim.BASE_FOOT_SPEED_MPS * float(m["base_speed_mult"]) * 1.42
	# Heavy barding slows top speed modestly (up to -22% for full steel plate on a light mount)
	var mass := mount_gear_mass_kg(m)
	var mass_penalty := clampf(1.0 - (mass / 210.0), 0.76, 1.0)
	var stam_mult := 0.68 if float(m["stamina"]) < 12.0 else 1.0
	return clampf(raw_top * gfrac * mass_penalty * stam_mult, 0.0, MAX_MOUNT_SPEED_MPS)


# ==============================================================================
# MOUNT MOVEMENT, ACCELERATION & TICKING
# ==============================================================================

func accelerate_mount(slot: int, target_gait: String, dt_s: float = 1.0) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not GAIT_SPEED_FRAC.has(target_gait):
		return {"ok": false, "error": "invalid_gait", "gait": target_gait}
	if not is_valid_finite(dt_s) or dt_s <= 0.0 or dt_s > 10.0:
		return {"ok": false, "error": "invalid_dt_s"}
	var st: Dictionary = _slots[slot]
	if not bool(st["mounted"]):
		return {"ok": false, "error": "rider_not_mounted"}
	var m: Dictionary = (st["mounts"] as Dictionary)[int(st["active_mount_id"])]
	if int(m["rearing_ticks"]) > 0:
		return {"ok": false, "error": "mount_is_rearing", "rearing_ticks": int(m["rearing_ticks"])}

	var spur_spec: Dictionary = SPUR_TIERS.get(String(m["spurs"]), SPUR_TIERS["none"])
	var accel_rate := 4.4 * (1.0 + float(spur_spec["accel_bonus"]))
	var target_spd := _target_speed_mps(m, target_gait)
	var cur_spd := float(m["speed_mps"])
	var next_spd := move_toward(cur_spd, target_spd, accel_rate * dt_s)

	var stam_drain := float(GAIT_STAMINA_PER_SEC.get(target_gait, 0.0)) * float(spur_spec["stamina_mult"]) * dt_s
	m["stamina"] = snappedf(clampf(float(m["stamina"]) - stam_drain, 0.0, float(m["max_stamina"])), 0.1)
	m["gait"] = target_gait
	m["speed_mps"] = snappedf(next_spd, 0.01)
	m["charge_distance_m"] = snappedf(float(m["charge_distance_m"]) + next_spd * dt_s, 0.1)
	if float(m["speed_mps"]) < MIN_COUCH_SPEED_MPS:
		m["lance_couched"] = false
	if travel_ref != null and travel_ref.slots.has(slot) and target_gait in TravelSim.GAIT_MULTIPLIERS:
		travel_ref.set_gait(slot, target_gait)

	return {
		"ok": true,
		"mount_id": int(m["mount_id"]),
		"gait": target_gait,
		"speed_mps": float(m["speed_mps"]),
		"target_speed_mps": snappedf(target_spd, 0.01),
		"can_couch_lance": float(m["speed_mps"]) >= MIN_COUCH_SPEED_MPS,
		"stamina": float(m["stamina"]),
	}


func step_ticks(ticks: int) -> Dictionary:
	if ticks < 0:
		return {"ok": false, "error": "negative_ticks"}
	current_tick += ticks
	var dt_s := float(ticks) / TICK_HZ
	for slot: int in active_slots():
		var st: Dictionary = _slots[slot]
		if int(st["unhorsed_stun_ticks"]) > 0:
			st["unhorsed_stun_ticks"] = maxi(0, int(st["unhorsed_stun_ticks"]) - ticks)
		var mounts: Dictionary = st["mounts"]
		for mid_v in mounts:
			var m: Dictionary = mounts[mid_v]
			if int(m["rearing_ticks"]) > 0:
				m["rearing_ticks"] = maxi(0, int(m["rearing_ticks"]) - ticks)
				if int(m["rearing_ticks"]) == 0:
					m["poise"] = minf(float(m["max_poise"]), float(m["poise"]) + float(m["max_poise"]) * 0.45)
			else:
				m["poise"] = snappedf(minf(float(m["max_poise"]), float(m["poise"]) + 10.0 * dt_s), 0.1)
	return {"ok": true, "current_tick": current_tick}


# ==============================================================================
# VELOCITY-SCALED COUCHED LANCE & HORSEBACK DIRECTIONAL SWINGS
# ==============================================================================

func couch_lance(slot: int, weapon_id: String = "wpn.pole.spear") -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var st: Dictionary = _slots[slot]
	if not bool(st["mounted"]):
		return {"ok": false, "error": "rider_not_mounted"}
	var m: Dictionary = (st["mounts"] as Dictionary)[int(st["active_mount_id"])]
	if int(m["rearing_ticks"]) > 0:
		return {"ok": false, "error": "mount_is_rearing"}
	var spd := float(m["speed_mps"])
	if spd < MIN_COUCH_SPEED_MPS:
		return {
			"ok": false,
			"error": "insufficient_speed_for_couched_lance",
			"speed_mps": spd,
			"required_mps": MIN_COUCH_SPEED_MPS,
		}
	var is_lance := weapon_id.begins_with("wpn.pole.") or weapon_id == "lance"
	if not is_lance and combat_ref != null and combat_ref.weapons.has(weapon_id):
		var fam := String((combat_ref.weapons[weapon_id] as Dictionary).get("family", ""))
		is_lance = fam == "pole"
	if not is_lance:
		return {"ok": false, "error": "weapon_cannot_be_couched", "weapon_id": weapon_id}

	m["lance_couched"] = true
	m["couched_weapon_id"] = weapon_id
	return {
		"ok": true,
		"mount_id": int(m["mount_id"]),
		"weapon_id": weapon_id,
		"speed_mps": spd,
		"velocity_mult": snappedf(_velocity_damage_mult(spd, String(m["stirrups"])), 0.001),
	}


func _velocity_damage_mult(speed_mps: float, stirrup_tier: String) -> float:
	var st_spec: Dictionary = STIRRUP_TIERS.get(stirrup_tier, STIRRUP_TIERS["none"])
	var kinetic := 1.0 + pow(maxf(0.0, speed_mps) / 6.0, 1.45) * 0.65
	return kinetic * (1.0 + float(st_spec["couch_bonus"]))


func resolve_couched_lance(
	attacker_slot: int,
	defender_ref: Variant,
	armour_sys: M9ArmourMaterials = null,
	defender_armour_slot: int = -1
) -> Dictionary:
	if not _slots.has(attacker_slot):
		return {"ok": false, "error": "unregistered_slot"}
	var st: Dictionary = _slots[attacker_slot]
	if not bool(st["mounted"]):
		return {"ok": false, "error": "rider_not_mounted"}
	var m: Dictionary = (st["mounts"] as Dictionary)[int(st["active_mount_id"])]
	if not bool(m["lance_couched"]):
		return {"ok": false, "error": "lance_not_couched"}
	var spd := float(m["speed_mps"])
	if spd < MIN_COUCH_SPEED_MPS:
		m["lance_couched"] = false
		return {"ok": false, "error": "insufficient_speed_for_couched_lance", "speed_mps": spd}

	var v_mult := _velocity_damage_mult(spd, String(m["stirrups"]))
	var base_pierce := 26.0
	var base_crush := 12.0
	var raw_dmg := {
		"pierce": snappedf(base_pierce * v_mult, 0.01),
		"crush": snappedf(base_crush * v_mult, 0.01),
	}
	var raw_total := float(raw_dmg["pierce"]) + float(raw_dmg["crush"])
	var ap := clampf(0.18 + spd * 0.025, 0.18, 0.55)
	var final_dmg := raw_total
	var arm_used: M9ArmourMaterials = armour_sys if armour_sys != null else armour_ref
	var mit_res: Dictionary = {}
	if arm_used != null and defender_armour_slot >= 0 and arm_used.has_slot(defender_armour_slot):
		mit_res = arm_used.mitigate_physical(defender_armour_slot, "torso", raw_dmg, ap, true)
		if bool(mit_res.get("ok", false)):
			final_dmg = float(mit_res["final_damage"])

	var poise_impact := snappedf(26.0 * v_mult, 0.1)

	# If defender is another mounted slot, apply incoming mount poise & unhorsing check directly!
	var def_unhorsed := false
	var def_mount_res: Dictionary = {}
	if defender_ref is int and _slots.has(int(defender_ref)) and bool(_slots[int(defender_ref)]["mounted"]):
		def_mount_res = apply_incoming_hit_to_mount(int(defender_ref), raw_dmg, poise_impact, {
			"couched_lance": true,
			"attacker_speed_mps": spd,
		})
		def_unhorsed = bool(def_mount_res.get("unhorsed", false))

	# Deterministic lance shatter check on high-speed impact
	_next_action_seq += 1
	var shatter_p := clampf((spd - 8.0) * 0.075, 0.05, 0.45)
	var shattered := RealmRng.draw_chance(world_seed, int(m["mount_id"]), RealmRng.STREAM_POL_BATTLE, current_tick + attacker_slot * 31, _next_action_seq, shatter_p)
	if shattered:
		st["lances_shattered"] = int(st["lances_shattered"]) + 1

	# Couched impact consumes momentum & uncouches lance
	m["lance_couched"] = false
	m["speed_mps"] = snappedf(spd * 0.62, 0.01)
	st["couched_hits"] = int(st["couched_hits"]) + 1

	var rec := {
		"ok": true,
		"kind": "couched_lance",
		"attacker_slot": attacker_slot,
		"weapon_id": String(m["couched_weapon_id"]),
		"impact_speed_mps": spd,
		"velocity_mult": snappedf(v_mult, 0.001),
		"armor_penetration": snappedf(ap, 0.001),
		"raw_damage": snappedf(raw_total, 0.01),
		"final_damage": snappedf(final_dmg, 0.01),
		"poise_impact": poise_impact,
		"lance_shattered": shattered,
		"defender_unhorsed": def_unhorsed,
		"armour_mitigation": mit_res,
	}
	_append_log(st, rec)
	return rec


func resolve_mounted_swing(
	attacker_slot: int,
	direction: String,
	defender_ref: Variant,
	is_heavy: bool = false,
	target_mounted: bool = false,
	armour_sys: M9ArmourMaterials = null,
	defender_armour_slot: int = -1
) -> Dictionary:
	if not _slots.has(attacker_slot):
		return {"ok": false, "error": "unregistered_slot"}
	var st: Dictionary = _slots[attacker_slot]
	if not bool(st["mounted"]):
		return {"ok": false, "error": "rider_not_mounted"}
	var m: Dictionary = (st["mounts"] as Dictionary)[int(st["active_mount_id"])]
	if int(m["rearing_ticks"]) > 0:
		return {"ok": false, "error": "mount_is_rearing"}
	var ndir := M9DirectionalCombat.normalize_direction(direction)
	if ndir == "":
		return {"ok": false, "error": "invalid_direction", "direction": direction}

	var spd := float(m["speed_mps"])
	var speed_mult := 1.0 + clampf(spd * 0.045, 0.0, 0.65)
	var elev_mult := 1.15 if (not target_mounted and ndir in ["OVERHEAD", "LEFT", "RIGHT"]) else 1.0

	var base_outcome := "hit"
	var base_dmg := 18.0
	var base_poise := 12.0
	var blocked := false
	var chambered := false

	# Delegate natively to M9DirectionalCombat when both actors are registered there!
	if combat_ref != null and combat_ref.has_slot(attacker_slot) and not combat_ref.get_combatant(defender_ref).is_empty():
		var atk_res := combat_ref.start_attack(attacker_slot, ndir, is_heavy)
		if not bool(atk_res["ok"]):
			return atk_res
		var s_res := combat_ref.resolve_strike(attacker_slot, defender_ref, armour_sys if armour_sys != null else armour_ref, defender_armour_slot, true)
		if not bool(s_res["ok"]):
			return s_res
		base_outcome = String(s_res.get("outcome", "hit"))
		base_dmg = float(s_res.get("hp_damage", 0.0))
		base_poise = float(s_res.get("poise_damage", 10.0))
		blocked = bool(s_res.get("blocked", false))
		chambered = bool(s_res.get("chambered", false))
	else:
		var heavy_m := 1.65 if is_heavy else 1.0
		var raw := {"cut": 20.0 * heavy_m * speed_mult * elev_mult}
		var arm_used: M9ArmourMaterials = armour_sys if armour_sys != null else armour_ref
		if arm_used != null and defender_armour_slot >= 0 and arm_used.has_slot(defender_armour_slot):
			var mit := arm_used.mitigate_physical(defender_armour_slot, "head" if ndir == "OVERHEAD" else "torso", raw, 0.08, true)
			base_dmg = float(mit.get("final_damage", raw["cut"]))
		else:
			base_dmg = float(raw["cut"])
		base_poise = 14.0 * heavy_m

	var final_dmg := 0.0 if blocked else snappedf(base_dmg * speed_mult * elev_mult, 0.01)
	var final_poise := 0.0 if chambered else snappedf(base_poise * speed_mult, 0.1)
	st["mounted_swings"] = int(st["mounted_swings"]) + 1

	var rec := {
		"ok": true,
		"kind": "mounted_swing",
		"attacker_slot": attacker_slot,
		"direction": ndir,
		"is_heavy": is_heavy,
		"outcome": base_outcome,
		"blocked": blocked,
		"chambered": chambered,
		"speed_mps": spd,
		"speed_mult": snappedf(speed_mult, 0.001),
		"elevation_mult": snappedf(elev_mult, 0.001),
		"final_damage": final_dmg,
		"poise_damage": final_poise,
	}
	_append_log(st, rec)
	return rec


# ==============================================================================
# MOUNT POISE, REARING & UNHORSING CHECKS
# ==============================================================================

func apply_incoming_hit_to_mount(
	slot: int,
	damage_by_type: Dictionary,
	poise_impact: float,
	opts: Dictionary = {}
) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not is_valid_finite(poise_impact) or poise_impact < 0.0:
		return {"ok": false, "error": "invalid_poise_impact"}
	var st: Dictionary = _slots[slot]
	if not bool(st["mounted"]):
		return {"ok": false, "error": "rider_not_mounted"}
	var mid := int(st["active_mount_id"])
	var m: Dictionary = (st["mounts"] as Dictionary)[mid]

	# 1. Mitigate incoming damage through mount's M9ArmourMaterials barding!
	var raw_total := 0.0
	var final_total := 0.0
	var bard: Dictionary = m["barding"]
	var con: Dictionary = armour_ref.constructions.get(String(bard.get("construction", "")), {}) if not bard.is_empty() else {}
	var red_map: Dictionary = con.get("reduce", {})
	var ap := clampf(float(opts.get("ap", 0.0)), 0.0, 1.0)
	for dtype: String in ["cut", "pierce", "crush"]:
		var raw := float(damage_by_type.get(dtype, 0.0))
		if raw <= 0.0:
			continue
		raw_total += raw
		var red := 0.0
		if not bard.is_empty():
			var base_r := float(red_map.get(dtype, 0.0))
			var dent_m := maxf(0.5, 1.0 - 0.04 * float(int(bard.get("dents", 0))))
			red = clampf(base_r * float(bard["armour_mult"]) * float(bard["coverage"]) * float(bard["condition"]) * dent_m, 0.0, 0.88)
			red *= (1.0 - ap)
			var hardness := maxf(0.2, float((bard["matter_props"] as Dictionary).get("hardness", 0.5)))
			bard["condition"] = snappedf(maxf(0.15, float(bard["condition"]) - clampf((raw / 320.0) / hardness, 0.002, 0.08)), 0.001)
			if dtype == "crush" and raw >= 14.0 and String(bard["construction"]) in ["con.plate", "con.scale", "con.lamellar"]:
				bard["dents"] = mini(5, int(bard["dents"]) + 1)
		final_total += maxf(1.0, raw * (1.0 - red))

	m["hp"] = snappedf(maxf(0.0, float(m["hp"]) - final_total), 0.1)

	# 2. Mount poise & rearing check
	var spear_brace := bool(opts.get("spear_brace", false))
	var fire_shock := bool(opts.get("fire_shock", false))
	var barding_poise_mit := 0.28 if (not bard.is_empty() and String(bard["construction"]) in ["con.plate", "con.scale", "con.mail"]) else (0.12 if not bard.is_empty() else 0.0)
	var eff_poise_dmg := poise_impact * (1.0 - barding_poise_mit) * (1.45 if spear_brace else 1.0)
	if fire_shock:
		eff_poise_dmg += maxf(10.0, (100.0 - float(m["boldness"])) * 0.45)

	m["poise"] = snappedf(maxf(0.0, float(m["poise"]) - eff_poise_dmg), 0.1)
	var reared := false
	if float(m["poise"]) <= 0.0 or (fire_shock and int(m["boldness"]) < 75):
		reared = true
		var rear_t := clampi(int(round(48.0 - float(m["boldness"]) * 0.25)), 18, 54)
		m["rearing_ticks"] = maxi(int(m["rearing_ticks"]), rear_t)
		m["lance_couched"] = false
		m["speed_mps"] = 0.0
		m["gait"] = "halt"

	# 3. Deterministic rider unhorsing check (stirrups + boldness + riding skill vs force!)
	var stirrup_spec: Dictionary = STIRRUP_TIERS.get(String(m["stirrups"]), STIRRUP_TIERS["none"])
	var unhorse_force := eff_poise_dmg + (18.0 if reared else 0.0) + (16.0 if bool(opts.get("couched_lance", false)) else 0.0) + (14.0 if spear_brace else 0.0)
	var seat_stability := 22.0 + float(stirrup_spec["stability_bonus"]) + float(m["boldness"]) * 0.22 + float(st["riding_skill"]) * 0.20
	_next_action_seq += 1
	var roll_jit := RealmRng.draw_bell(world_seed, mid, RealmRng.STREAM_POL_BATTLE, current_tick + slot * 17, 3.0, _next_action_seq)
	var unhorsed := float(m["hp"]) <= 0.0 or (unhorse_force + roll_jit) > seat_stability
	var fall_damage := 0.0
	if unhorsed:
		var spd_before := float(opts.get("attacker_speed_mps", m["speed_mps"]))
		fall_damage = snappedf(8.0 + maxf(float(m["speed_mps"]), spd_before) * 1.35, 0.1)
		st["mounted"] = false
		st["active_mount_id"] = 0
		st["unhorsed_count"] = int(st["unhorsed_count"]) + 1
		st["unhorsed_stun_ticks"] = 45
		m["lance_couched"] = false
		m["speed_mps"] = 0.0
		m["gait"] = "halt"
		if travel_ref != null and travel_ref.slots.has(slot):
			travel_ref.dismount(slot)

	var res := {
		"ok": true,
		"mount_id": mid,
		"raw_damage": snappedf(raw_total, 0.01),
		"mount_damage_taken": snappedf(final_total, 0.01),
		"mount_hp_remaining": float(m["hp"]),
		"barding_mitigated": snappedf(maxf(0.0, raw_total - final_total), 0.01),
		"poise_remaining": float(m["poise"]),
		"reared": reared,
		"rearing_ticks": int(m["rearing_ticks"]),
		"unhorse_force": snappedf(unhorse_force, 0.1),
		"seat_stability": snappedf(seat_stability, 0.1),
		"unhorsed": unhorsed,
		"fall_damage": fall_damage,
	}
	_append_log(st, res)
	return res


func calm_mount(slot: int) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var st: Dictionary = _slots[slot]
	if not bool(st["mounted"]):
		return {"ok": false, "error": "rider_not_mounted"}
	var m: Dictionary = (st["mounts"] as Dictionary)[int(st["active_mount_id"])]
	var spur_spec: Dictionary = SPUR_TIERS.get(String(m["spurs"]), SPUR_TIERS["none"])
	var reduce_ticks := 18 + int(round(float(spur_spec["calm_bonus"]) + float(st["riding_skill"]) * 0.25))
	m["rearing_ticks"] = maxi(0, int(m["rearing_ticks"]) - reduce_ticks)
	m["poise"] = snappedf(minf(float(m["max_poise"]), float(m["poise"]) + 20.0), 0.1)
	return {
		"ok": true,
		"mount_id": int(m["mount_id"]),
		"rearing_ticks": int(m["rearing_ticks"]),
		"calmed": int(m["rearing_ticks"]) == 0,
		"poise": float(m["poise"]),
	}


func execute_command(cmd: GameCommand, armour_sys: M9ArmourMaterials = null, defender_armour_slot: int = -1) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	var err := CommandOps.check_args(cmd.op, cmd.args)
	if err != "":
		return {"ok": false, "error": err}
	var a: Dictionary = cmd.args
	match cmd.op:
		&"m13_equip_mount_gear":
			return equip_mount_gear(cmd.slot, int(a["mount_id"]), String(a["gear_slot"]), a.get("spec", a.get("tier", "none")))
		&"m13_mount_accelerate":
			return accelerate_mount(cmd.slot, String(a["gait"]), float(a.get("dt_s", 1.0)))
		&"m13_couch_lance":
			return couch_lance(cmd.slot, String(a["weapon_id"]))
		&"m13_lance_strike":
			return resolve_couched_lance(cmd.slot, a["target"], armour_sys, defender_armour_slot)
		&"m13_mounted_swing":
			return resolve_mounted_swing(cmd.slot, String(a["dir"]), a["target"], bool(a.get("heavy", false)), bool(a.get("target_mounted", false)), armour_sys, defender_armour_slot)
		&"m13_calm_mount":
			return calm_mount(cmd.slot)
		_:
			return {"ok": false, "error": "unsupported_mounted_op:%s" % String(cmd.op)}


func _append_log(st: Dictionary, rec: Dictionary) -> void:
	var log_arr: Array = st["combat_log"]
	log_arr.append(rec.duplicate(true))
	if log_arr.size() > 64:
		log_arr.pop_front()


# ==============================================================================
# DETERMINISTIC HASHING & LOSSLESS $i64 PERSISTENCE
# ==============================================================================

func _serialize_slot(slot: int) -> Dictionary:
	var st: Dictionary = _slots[slot]
	var mounts_out := {}
	var mids: Array[int] = []
	for k in (st["mounts"] as Dictionary):
		mids.append(int(k))
	mids.sort()
	for mid: int in mids:
		var md: Dictionary = ((st["mounts"] as Dictionary)[mid] as Dictionary).duplicate(true)
		md["mount_id_i64"] = RealmRng.to_hex64(mid)
		mounts_out[str(mid)] = md
	return {
		"slot_i64": RealmRng.to_hex64(slot),
		"riding_skill": float(st["riding_skill"]),
		"active_mount_id_i64": RealmRng.to_hex64(int(st["active_mount_id"])),
		"mounted": bool(st["mounted"]),
		"unhorsed_stun_ticks": int(st["unhorsed_stun_ticks"]),
		"unhorsed_count": int(st["unhorsed_count"]),
		"lances_shattered": int(st["lances_shattered"]),
		"couched_hits": int(st["couched_hits"]),
		"mounted_swings": int(st["mounted_swings"]),
		"mounts": mounts_out,
		"combat_log": (st["combat_log"] as Array).duplicate(true),
	}


func slot_hash(slot: int) -> String:
	if not _slots.has(slot):
		return ""
	return RealmRng.hash_variant(_serialize_slot(slot))


func state_hash() -> String:
	return RealmRng.hash_variant(to_dict())


func to_dict() -> Dictionary:
	var slots_out := {}
	for s: int in active_slots():
		slots_out[str(s)] = _serialize_slot(s)
	return {
		"format": SCHEMA_FORMAT,
		"world_seed_i64": RealmRng.to_hex64(world_seed),
		"current_tick_i64": RealmRng.to_hex64(current_tick),
		"next_mount_id_i64": RealmRng.to_hex64(_next_mount_id),
		"next_action_seq_i64": RealmRng.to_hex64(_next_action_seq),
		"slots": slots_out,
	}


func from_dict(snap: Variant) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = snap
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_mounted_format"}
	var p_seed := RealmRng.from_hex64(d.get("world_seed_i64", null))
	var p_tick := RealmRng.from_hex64(d.get("current_tick_i64", null))
	var p_nmid := RealmRng.from_hex64(d.get("next_mount_id_i64", null))
	var p_nseq := RealmRng.from_hex64(d.get("next_action_seq_i64", null))
	if not (bool(p_seed["ok"]) and bool(p_tick["ok"]) and bool(p_nmid["ok"]) and bool(p_nseq["ok"])):
		return {"ok": false, "error": "invalid_mounted_hex64"}
	if not (d.get("slots", null) is Dictionary):
		return {"ok": false, "error": "missing_slots"}

	var new_slots := {}
	for k in (d["slots"] as Dictionary):
		var pk := _parse_slot_key(k)
		if not bool(pk["ok"]):
			return {"ok": false, "error": "invalid_slot_key"}
		var sv: Variant = (d["slots"] as Dictionary)[k]
		if not (sv is Dictionary):
			return {"ok": false, "error": "slot_not_dict"}
		var sd: Dictionary = sv
		var slot_i := int(pk["slot"])
		var p_shex := RealmRng.from_hex64(sd.get("slot_i64", null))
		var p_amid := RealmRng.from_hex64(sd.get("active_mount_id_i64", null))
		if not bool(p_shex["ok"]) or int(p_shex["value"]) != slot_i or not bool(p_amid["ok"]):
			return {"ok": false, "error": "slot_hex_mismatch"}
		if not (sd.get("mounts", null) is Dictionary):
			return {"ok": false, "error": "missing_mounts"}
		var new_mounts := {}
		for mk in (sd["mounts"] as Dictionary):
			var mv: Variant = (sd["mounts"] as Dictionary)[mk]
			if not (mv is Dictionary):
				return {"ok": false, "error": "mount_not_dict"}
			var md: Dictionary = (mv as Dictionary).duplicate(true)
			var p_mhex := RealmRng.from_hex64(md.get("mount_id_i64", null))
			if not bool(p_mhex["ok"]):
				return {"ok": false, "error": "mount_hex_invalid"}
			var mid := int(p_mhex["value"])
			md.erase("mount_id_i64")
			md["mount_id"] = mid
			md["owner_slot"] = slot_i
			md["boldness"] = int(md.get("boldness", 60))
			md["rearing_ticks"] = int(md.get("rearing_ticks", 0))
			new_mounts[mid] = md
		new_slots[slot_i] = {
			"slot": slot_i,
			"riding_skill": float(sd.get("riding_skill", 50.0)),
			"active_mount_id": int(p_amid["value"]),
			"mounted": bool(sd.get("mounted", false)),
			"unhorsed_stun_ticks": int(sd.get("unhorsed_stun_ticks", 0)),
			"unhorsed_count": int(sd.get("unhorsed_count", 0)),
			"lances_shattered": int(sd.get("lances_shattered", 0)),
			"couched_hits": int(sd.get("couched_hits", 0)),
			"mounted_swings": int(sd.get("mounted_swings", 0)),
			"mounts": new_mounts,
			"combat_log": (sd.get("combat_log", []) as Array).duplicate(true),
		}

	world_seed = int(p_seed["value"])
	current_tick = int(p_tick["value"])
	_next_mount_id = int(p_nmid["value"])
	_next_action_seq = int(p_nseq["value"])
	_slots = new_slots
	return {"ok": true}


# ==============================================================================
# Lane N water: the walked valley's hook (ValleySaddle)
# ==============================================================================

## Sets the active mount's speed and gait from a body that moves itself (the valley's HorseBody), so the swing and
## lance rules read the speed she is really going. Speed is clamped to 0..MAX_MOUNT_SPEED_MPS; a lance stays couched
## only at MIN_COUCH_SPEED_MPS or more.
func sync_mount_motion(slot: int, speed_mps: float, gait: String = "") -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var st: Dictionary = _slots[slot]
	if not bool(st["mounted"]):
		return {"ok": false, "error": "rider_not_mounted"}
	if not is_valid_finite(speed_mps):
		return {"ok": false, "error": "invalid_speed"}
	var m: Dictionary = (st["mounts"] as Dictionary)[int(st["active_mount_id"])]
	m["speed_mps"] = snappedf(clampf(speed_mps, 0.0, MAX_MOUNT_SPEED_MPS), 0.01)
	if GAIT_SPEED_FRAC.has(gait):
		m["gait"] = gait
	if float(m["speed_mps"]) < MIN_COUCH_SPEED_MPS:
		m["lance_couched"] = false
	return {"ok": true, "speed_mps": float(m["speed_mps"])}
