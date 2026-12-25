class_name StealthSim
extends RefCounted
## Full Stealth Engine for M5 Track 6 (`M5_STEALTH_GATHER`, GAPS G-14 / G-51).
## Strictly MULTIPLAYER_READY: zero player singletons; all actors and per-observer
## suspicion/alert tables are keyed by `player_slot: int`.
##
## Models all four independent perception factors:
##   1. Light Exposure: ambient daylight + voxel roof occlusion + point lights (wall-occluded) + crouch/cloak.
##   2. Sound Propagation: posture x floor material footsteps + external sounds (mining/digging/pickpocket)
##      with 3D voxel wall attenuation.
##   3. Sight Cones & Live VoxelVolume Line-of-Sight DDA raycast.
##   4. Alert State Machine (`unaware` -> `suspicious` -> `searching` -> `alerted`) with deterministic decay.

const FLOOR_NOISE_MULT: Dictionary = {
	"grass": 0.55,
	"moss": 0.50,
	"soil": 0.65,
	"wood": 0.90,
	"stone": 1.10,
	"gravel": 1.45,
	"water": 1.55,
}

const POSTURE_VIS_MULT: Dictionary = {
	"crouch": 0.56,
	"stand": 1.00,
	"sprint": 1.20,
}

const POSTURE_SOUND: Dictionary = {
	"crouch": {"radius_m": 3.2, "loudness": 0.16},
	"stand": {"radius_m": 8.5, "loudness": 0.48},
	"sprint": {"radius_m": 22.0, "loudness": 1.00},
}

const VALID_STATES: PackedStringArray = ["unaware", "suspicious", "searching", "alerted"]

var world_seed: int = 1337
var voxel_scale: float = 0.25
var ambient_light: float = 0.14
var tick_index: int = 0

var actors_by_slot: Dictionary = {}       # int -> Dictionary
var observers_by_id: Dictionary = {}      # int -> Dictionary
var lights_by_id: Dictionary = {}         # int -> Dictionary
var recent_sounds: Array[Dictionary] = [] # bounded ring buffer (max 32)
var _sound_seq: int = 0
var _stimulated_this_tick: Dictionary = {} # "obs_id:slot" -> bool


func _init(p_seed: int = 1337, p_voxel_scale: float = 0.25, p_ambient_light: float = 0.14) -> void:
	world_seed = p_seed
	voxel_scale = p_voxel_scale if (is_finite(p_voxel_scale) and p_voxel_scale > 0.01) else 0.25
	ambient_light = clampf(p_ambient_light, 0.02, 1.0) if is_finite(p_ambient_light) else 0.14


static func _vec3_finite(v: Vector3) -> bool:
	return is_finite(v.x) and is_finite(v.y) and is_finite(v.z)


static func _sanitize_posture(p: String) -> String:
	if POSTURE_VIS_MULT.has(p):
		return p
	return "stand"


static func _sanitize_floor(m: String) -> String:
	if FLOOR_NOISE_MULT.has(m):
		return m
	return "stone"


func set_ambient_light(val: float) -> bool:
	if not is_finite(val) or val < 0.0:
		return false
	ambient_light = clampf(val, 0.02, 1.0)
	return true


func set_actor_slot(
	slot: int,
	pos: Vector3,
	posture: String = "stand",
	moving: bool = false,
	floor_material: String = "stone",
	carried_light: float = 0.0,
	armour_noise: float = 1.0,
	clothing_contrast: float = 1.0,
	stealth_skill: int = 40
) -> bool:
	if slot < 0 or not _vec3_finite(pos):
		return false
	if not is_finite(carried_light) or not is_finite(armour_noise) or not is_finite(clothing_contrast):
		return false
	if carried_light < 0.0 or armour_noise <= 0.0 or clothing_contrast <= 0.0:
		return false
	actors_by_slot[slot] = {
		slot = slot,
		pos = pos,
		posture = _sanitize_posture(posture),
		moving = moving,
		floor_material = _sanitize_floor(floor_material),
		carried_light = clampf(carried_light, 0.0, 1.0),
		armour_noise = clampf(armour_noise, 0.4, 2.0),
		clothing_contrast = clampf(clothing_contrast, 0.4, 1.6),
		stealth_skill = clampi(stealth_skill, 0, 100),
		active = true,
	}
	# Ensure every observer has an isolated suspicion entry for this slot.
	for obs_id: Variant in observers_by_id.keys():
		var obs: Dictionary = observers_by_id[obs_id]
		var tbl: Dictionary = obs.alert_by_slot
		if not tbl.has(slot):
			tbl[slot] = _default_alert_row()
	return true


func remove_actor_slot(slot: int) -> bool:
	if slot < 0 or not actors_by_slot.has(slot):
		return false
	actors_by_slot.erase(slot)
	return true


func get_actor_slot(slot: int) -> Dictionary:
	return actors_by_slot.get(slot, {})


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for k: Variant in actors_by_slot.keys():
		out.append(int(k))
	out.sort()
	return out


func add_light(light_id: int, pos: Vector3, radius_m: float, intensity: float, kind: String = "torch", enabled: bool = true) -> bool:
	if light_id < 0 or not _vec3_finite(pos):
		return false
	if not is_finite(radius_m) or radius_m <= 0.0 or not is_finite(intensity) or intensity < 0.0:
		return false
	lights_by_id[light_id] = {
		id = light_id,
		pos = pos,
		radius_m = clampf(radius_m, 0.25, 40.0),
		intensity = clampf(intensity, 0.0, 2.0),
		kind = kind if kind != "" else "torch",
		enabled = enabled,
	}
	return true


func set_light_enabled(light_id: int, enabled: bool) -> bool:
	if not lights_by_id.has(light_id):
		return false
	(lights_by_id[light_id] as Dictionary)["enabled"] = enabled
	return true


func add_observer(
	observer_id: int,
	obs_name: String,
	role: String,
	pos: Vector3,
	facing: Vector3,
	fov_deg: float = 95.0,
	base_sight_m: float = 16.0,
	base_hearing_m: float = 14.0,
	trait_timid: float = 0.0,
	trait_hot: float = 0.0
) -> bool:
	if observer_id < 0 or not _vec3_finite(pos) or not _vec3_finite(facing):
		return false
	if not is_finite(fov_deg) or not is_finite(base_sight_m) or not is_finite(base_hearing_m):
		return false
	if fov_deg <= 0.0 or fov_deg > 360.0 or base_sight_m <= 0.0 or base_hearing_m <= 0.0:
		return false
	if not is_finite(trait_timid) or not is_finite(trait_hot):
		return false
	var fdir := Vector3(facing.x, 0.0, facing.z)
	if fdir.length_squared() < 1e-6:
		fdir = Vector3(0.0, 0.0, 1.0)
	else:
		fdir = fdir.normalized()
	var alerts: Dictionary = {}
	for s: int in active_slots():
		alerts[s] = _default_alert_row()
	observers_by_id[observer_id] = {
		id = observer_id,
		name = obs_name if obs_name != "" else ("Observer_%d" % observer_id),
		role = role if role != "" else "guard",
		pos = pos,
		facing = fdir,
		fov_deg = clampf(fov_deg, 20.0, 200.0),
		base_sight_m = clampf(base_sight_m, 2.0, 48.0),
		base_hearing_m = clampf(base_hearing_m, 2.0, 48.0),
		move_speed_m = 0.85,
		trait_timid = clampf(trait_timid, -1.0, 1.0),
		trait_hot = clampf(trait_hot, -1.0, 1.0),
		alert_by_slot = alerts,
	}
	return true


func get_observer(observer_id: int) -> Dictionary:
	return observers_by_id.get(observer_id, {})


func get_observer_alert(observer_id: int, slot: int) -> Dictionary:
	if not observers_by_id.has(observer_id):
		return _default_alert_row()
	var tbl: Dictionary = (observers_by_id[observer_id] as Dictionary).alert_by_slot
	if not tbl.has(slot):
		return _default_alert_row()
	return (tbl[slot] as Dictionary).duplicate(true)


func force_alert(observer_id: int, slot: int, known_pos: Vector3, reason: String = "witnessed") -> bool:
	if slot < 0 or not observers_by_id.has(observer_id) or not _vec3_finite(known_pos):
		return false
	var obs: Dictionary = observers_by_id[observer_id]
	var tbl: Dictionary = obs.alert_by_slot
	if not tbl.has(slot):
		tbl[slot] = _default_alert_row()
	var row: Dictionary = tbl[slot]
	var was_alerted := String(row.state) == "alerted"
	row["awareness"] = 1.0
	row["state"] = "alerted"
	row["last_known_pos"] = known_pos
	row["ticks_since_stimulus"] = 0
	row["last_reason"] = reason
	if not was_alerted:
		row["total_detections"] = int(row.total_detections) + 1
	var look := Vector3(known_pos.x - (obs.pos as Vector3).x, 0.0, known_pos.z - (obs.pos as Vector3).z)
	if look.length_squared() > 1e-6:
		obs["facing"] = look.normalized()
	_stimulated_this_tick["%d:%d" % [observer_id, slot]] = true
	return true


## Live exact 3D Amanatides-Woo DDA voxel line-of-sight against a C++ VoxelVolume.
## Catches 1-voxel walls, short <0.35-voxel crossings, grazing pillar corners, and sealed diagonal corners.
func has_voxel_los(volume: VoxelVolume, from_m: Vector3, to_m: Vector3) -> Dictionary:
	if not _vec3_finite(from_m) or not _vec3_finite(to_m):
		return {clear = false, solid_count = 0, hit_cell = Vector3i(-1, -1, -1), hit_vox = 0}
	if volume == null:
		return {clear = true, solid_count = 0, hit_cell = Vector3i(-1, -1, -1), hit_vox = 0}
	var sz: Vector3i = volume.get_size()
	if sz.x <= 0 or sz.y <= 0 or sz.z <= 0:
		return {clear = true, solid_count = 0, hit_cell = Vector3i(-1, -1, -1), hit_vox = 0}
	var inv := 1.0 / voxel_scale
	var p0 := from_m * inv
	var p1 := to_m * inv
	var delta := p1 - p0
	if delta.length_squared() < 1e-6:
		return {clear = true, solid_count = 0, hit_cell = Vector3i(-1, -1, -1), hit_vox = 0}

	var vx := int(floor(p0.x))
	var vy := int(floor(p0.y))
	var vz := int(floor(p0.z))
	var ex := int(floor(p1.x))
	var ey := int(floor(p1.y))
	var ez := int(floor(p1.z))

	var step_x := 1 if delta.x > 1e-9 else (-1 if delta.x < -1e-9 else 0)
	var step_y := 1 if delta.y > 1e-9 else (-1 if delta.y < -1e-9 else 0)
	var step_z := 1 if delta.z > 1e-9 else (-1 if delta.z < -1e-9 else 0)

	var t_delta_x := (1.0 / absf(delta.x)) if step_x != 0 else INF
	var t_delta_y := (1.0 / absf(delta.y)) if step_y != 0 else INF
	var t_delta_z := (1.0 / absf(delta.z)) if step_z != 0 else INF

	var t_max_x := INF
	if step_x > 0:
		t_max_x = (float(vx + 1) - p0.x) / delta.x
	elif step_x < 0:
		t_max_x = (p0.x - float(vx)) / (-delta.x)

	var t_max_y := INF
	if step_y > 0:
		t_max_y = (float(vy + 1) - p0.y) / delta.y
	elif step_y < 0:
		t_max_y = (p0.y - float(vy)) / (-delta.y)

	var t_max_z := INF
	if step_z > 0:
		t_max_z = (float(vz + 1) - p0.z) / delta.z
	elif step_z < 0:
		t_max_z = (p0.z - float(vz)) / (-delta.z)

	var visited: Dictionary = {}
	var solid_count := 0
	var first_hit := Vector3i(-1, -1, -1)
	var first_vox := 0

	var max_iters := absi(ex - vx) + absi(ey - vy) + absi(ez - vz) + 4
	for _iter in max_iters:
		if vx == ex and vy == ey and vz == ez:
			break
		var cx_t := t_max_x if (step_x != 0 and vx != ex) else INF
		var cy_t := t_max_y if (step_y != 0 and vy != ey) else INF
		var cz_t := t_max_z if (step_z != 0 and vz != ez) else INF
		var t_next := minf(cx_t, minf(cy_t, cz_t))
		if not is_finite(t_next) or t_next > 1.0 + 1e-6:
			break
		var tie_x := is_finite(cx_t) and absf(cx_t - t_next) <= 1e-6
		var tie_y := is_finite(cy_t) and absf(cy_t - t_next) <= 1e-6
		var tie_z := is_finite(cz_t) and absf(cz_t - t_next) <= 1e-6

		# Corner-sealed supercover checks: prevent diagonal peeking through two walls meeting at an edge.
		if tie_x and tie_z:
			var ax := vx + step_x
			var bz := vz + step_z
			var a_solid := (ax >= 0 and vy >= 0 and vz >= 0 and ax < sz.x and vy < sz.y and vz < sz.z and volume.get_voxel(ax, vy, vz) != 0)
			var b_solid := (vx >= 0 and vy >= 0 and bz >= 0 and vx < sz.x and vy < sz.y and bz < sz.z and volume.get_voxel(vx, vy, bz) != 0)
			if a_solid and b_solid:
				for c: Vector3i in [Vector3i(ax, vy, vz), Vector3i(vx, vy, bz)]:
					var ck := (c.y * sz.z + c.z) * sz.x + c.x
					if not visited.has(ck):
						visited[ck] = true
						var cv := volume.get_voxel(c.x, c.y, c.z)
						solid_count += 1
						if first_vox == 0:
							first_vox = cv
							first_hit = c
		if tie_x and tie_y:
			var ax := vx + step_x
			var by := vy + step_y
			var a_solid := (ax >= 0 and vy >= 0 and vz >= 0 and ax < sz.x and vy < sz.y and vz < sz.z and volume.get_voxel(ax, vy, vz) != 0)
			var b_solid := (vx >= 0 and by >= 0 and vz >= 0 and vx < sz.x and by < sz.y and vz < sz.z and volume.get_voxel(vx, by, vz) != 0)
			if a_solid and b_solid:
				for c: Vector3i in [Vector3i(ax, vy, vz), Vector3i(vx, by, vz)]:
					var ck := (c.y * sz.z + c.z) * sz.x + c.x
					if not visited.has(ck):
						visited[ck] = true
						var cv := volume.get_voxel(c.x, c.y, c.z)
						solid_count += 1
						if first_vox == 0:
							first_vox = cv
							first_hit = c
		if tie_y and tie_z:
			var ay := vy + step_y
			var bz := vz + step_z
			var a_solid := (vx >= 0 and ay >= 0 and vz >= 0 and vx < sz.x and ay < sz.y and vz < sz.z and volume.get_voxel(vx, ay, vz) != 0)
			var b_solid := (vx >= 0 and vy >= 0 and bz >= 0 and vx < sz.x and vy < sz.y and bz < sz.z and volume.get_voxel(vx, vy, bz) != 0)
			if a_solid and b_solid:
				for c: Vector3i in [Vector3i(vx, ay, vz), Vector3i(vx, vy, bz)]:
					var ck := (c.y * sz.z + c.z) * sz.x + c.x
					if not visited.has(ck):
						visited[ck] = true
						var cv := volume.get_voxel(c.x, c.y, c.z)
						solid_count += 1
						if first_vox == 0:
							first_vox = cv
							first_hit = c

		if tie_x:
			vx += step_x
			t_max_x += t_delta_x
		if tie_y:
			vy += step_y
			t_max_y += t_delta_y
		if tie_z:
			vz += step_z
			t_max_z += t_delta_z

		if vx < 0 or vy < 0 or vz < 0 or vx >= sz.x or vy >= sz.y or vz >= sz.z:
			continue
		var key := (vy * sz.z + vz) * sz.x + vx
		if visited.has(key):
			continue
		visited[key] = true
		var v := volume.get_voxel(vx, vy, vz)
		if v != 0:
			solid_count += 1
			if first_vox == 0:
				first_vox = v
				first_hit = Vector3i(vx, vy, vz)
	return {
		clear = (solid_count == 0),
		solid_count = solid_count,
		hit_cell = first_hit,
		hit_vox = first_vox,
	}


## Computes a player slot's light exposure in [0.03, 1.0] from ambient sky (with voxel roof cover),
## nearby point lights (with live voxel wall occlusion), carried light, posture, and stealth skill.
func compute_light_exposure(slot: int, volume: VoxelVolume = null) -> Dictionary:
	if not actors_by_slot.has(slot):
		return {ok = false, exposure = 0.0, sky_light = 0.0, point_light = 0.0, roof_cover = 0.0}
	var act: Dictionary = actors_by_slot[slot]
	var pos: Vector3 = act.pos
	var posture := String(act.posture)
	var torso_h := 0.80 if posture == "crouch" else 1.30
	var torso_pos := pos + Vector3(0.0, torso_h, 0.0)

	# 1. Overhead voxel sky cover check (3x3 column footprint above actor)
	var roof_cover := 0.0
	if volume != null:
		var sz: Vector3i = volume.get_size()
		if sz.x > 0 and sz.y > 0 and sz.z > 0:
			var inv := 1.0 / voxel_scale
			var cx := int(floor(pos.x * inv))
			var cz := int(floor(pos.z * inv))
			var start_y := clampi(int(floor((pos.y + 1.55) * inv)), 0, sz.y - 1)
			var covered := 0
			var total_cols := 0
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					var xx := cx + dx
					var zz := cz + dz
					if xx < 0 or zz < 0 or xx >= sz.x or zz >= sz.z:
						continue
					total_cols += 1
					for yy in range(start_y, sz.y):
						if volume.get_voxel(xx, yy, zz) != 0:
							covered += 1
							break
			if total_cols > 0:
				roof_cover = float(covered) / float(total_cols)

	var sky_contrib := ambient_light * (1.0 - 0.78 * roof_cover)

	# 2. Point lights (torches, hearths, lanterns) with live VoxelVolume wall occlusion
	var point_contrib := 0.0
	var light_ids: Array = lights_by_id.keys()
	light_ids.sort()
	for lid: Variant in light_ids:
		var l: Dictionary = lights_by_id[lid]
		if not bool(l.enabled):
			continue
		var lpos: Vector3 = l.pos
		var rad := float(l.radius_m)
		var d := torso_pos.distance_to(lpos)
		if d >= rad:
			continue
		var los := has_voxel_los(volume, lpos, torso_pos)
		var falloff := pow(clampf(1.0 - (d / rad), 0.0, 1.0), 1.5)
		if bool(los.clear):
			point_contrib += float(l.intensity) * falloff
		else:
			# Blocked by solid wall: negligible ambient bounce
			point_contrib += float(l.intensity) * falloff * 0.03

	var raw_light := clampf(sky_contrib + point_contrib + float(act.carried_light), 0.04, 1.0)
	var post_vis := float(POSTURE_VIS_MULT.get(posture, 1.0))
	var skill_vis := 1.0 - float(int(act.stealth_skill)) * 0.0020
	var exposure := clampf(raw_light * post_vis * float(act.clothing_contrast) * skill_vis, 0.03, 1.0)
	return {
		ok = true,
		exposure = exposure,
		raw_light = raw_light,
		sky_light = sky_contrib,
		point_light = point_contrib,
		carried_light = float(act.carried_light),
		roof_cover = roof_cover,
	}


## Computes footstep noise profile for an actor slot.
func compute_footstep_sound(slot: int) -> Dictionary:
	if not actors_by_slot.has(slot):
		return {audible = false, radius_m = 0.0, loudness = 0.0}
	var act: Dictionary = actors_by_slot[slot]
	if not bool(act.moving):
		return {audible = false, radius_m = 0.0, loudness = 0.0}
	var posture := String(act.posture)
	var base: Dictionary = POSTURE_SOUND.get(posture, POSTURE_SOUND["stand"])
	var fmult := float(FLOOR_NOISE_MULT.get(String(act.floor_material), 1.0))
	var skill_mult := 1.0 - float(int(act.stealth_skill)) * 0.0035
	var arm_mult := float(act.armour_noise)
	var radius_m := float(base.radius_m) * fmult * arm_mult * skill_mult
	var loudness := clampf(float(base.loudness) * fmult * arm_mult * skill_mult, 0.04, 1.40)
	return {
		audible = true,
		radius_m = radius_m,
		loudness = loudness,
		kind = "footstep_%s_%s" % [posture, String(act.floor_material)],
	}


## Emits a radius-attenuated sound event into all observers (with voxel wall muffling).
func emit_sound(
	source_slot: int,
	origin: Vector3,
	radius_m: float,
	loudness: float,
	kind: String = "noise",
	volume: VoxelVolume = null
) -> Dictionary:
	if source_slot < 0 or not _vec3_finite(origin):
		return {ok = false, error = "invalid_sound_source", alerted_observers = []}
	if not is_finite(radius_m) or radius_m <= 0.0 or not is_finite(loudness) or loudness <= 0.0:
		return {ok = false, error = "invalid_sound_params", alerted_observers = []}

	_sound_seq += 1
	var evt := {
		seq = _sound_seq,
		tick = tick_index,
		slot = source_slot,
		pos = origin,
		radius_m = radius_m,
		loudness = loudness,
		kind = kind,
	}
	recent_sounds.append(evt)
	if recent_sounds.size() > 32:
		recent_sounds.remove_at(0)

	var heard_by: Array[int] = []
	var obs_ids: Array = observers_by_id.keys()
	obs_ids.sort()
	for oid_v: Variant in obs_ids:
		var oid := int(oid_v)
		var obs: Dictionary = observers_by_id[oid]
		var opos: Vector3 = obs.pos
		var d := opos.distance_to(origin)
		var eff_radius := radius_m * (float(obs.base_hearing_m) / 14.0)
		if d > eff_radius:
			continue
		var los := has_voxel_los(volume, origin + Vector3(0.0, 0.75, 0.0), opos + Vector3(0.0, 1.40, 0.0))
		var wall_atten := pow(0.80, float(mini(int(los.solid_count), 10)))
		var dist_atten := clampf(1.0 - (d / eff_radius), 0.0, 1.0)
		var heard := loudness * dist_atten * wall_atten
		if heard < 0.12:
			continue

		var tbl: Dictionary = obs.alert_by_slot
		if not tbl.has(source_slot):
			tbl[source_slot] = _default_alert_row()
		var row: Dictionary = tbl[source_slot]
		var trait_mod := 1.0 + 0.15 * float(obs.trait_timid) + 0.15 * float(obs.trait_hot)
		var gain := heard * 0.75 * trait_mod
		row["awareness"] = clampf(float(row.awareness) + gain, 0.0, 1.0)
		row["last_known_pos"] = origin
		row["last_sound"] = heard
		row["ticks_since_stimulus"] = 0
		row["last_reason"] = "sound:" + kind
		_stimulated_this_tick["%d:%d" % [oid, source_slot]] = true

		# Orient observer toward sound origin when investigating
		var look := Vector3(origin.x - opos.x, 0.0, origin.z - opos.z)
		if look.length_squared() > 1e-6:
			obs["facing"] = look.normalized()

		if String(row.state) != "alerted":
			if float(row.awareness) >= 0.48 or (loudness >= 0.75 and heard >= 0.24):
				row["state"] = "searching"
				row["awareness"] = maxf(float(row.awareness), 0.58)
				row["search_ticks"] = 6
			elif float(row.awareness) >= 0.22:
				row["state"] = "suspicious"
		heard_by.append(oid)

	return {ok = true, seq = _sound_seq, heard_by = heard_by}


## Evaluates whether observer `observer_id` currently has clear visual sight of `slot`.
func evaluate_sight(observer_id: int, slot: int, volume: VoxelVolume = null) -> Dictionary:
	if not observers_by_id.has(observer_id) or not actors_by_slot.has(slot):
		return {in_cone = false, has_los = false, visible = false, dist = INF, eff_sight_m = 0.0, exposure = 0.0}
	var obs: Dictionary = observers_by_id[observer_id]
	var act: Dictionary = actors_by_slot[slot]
	var opos: Vector3 = obs.pos
	var apos: Vector3 = act.pos
	var light_info := compute_light_exposure(slot, volume)
	var exposure := float(light_info.exposure)

	var eye_pos := opos + Vector3(0.0, 1.45, 0.0)
	var target_h := 0.80 if String(act.posture) == "crouch" else 1.35
	var target_pos := apos + Vector3(0.0, target_h, 0.0)
	var to_target := target_pos - eye_pos
	var dist := to_target.length()
	var flat := Vector3(apos.x - opos.x, 0.0, apos.z - opos.z)
	var flat_dist := flat.length()
	var fdir: Vector3 = obs.facing
	var in_cone := false
	if dist < 0.05:
		in_cone = true
	else:
		var sin_pitch := absf(to_target.y) / dist
		var vert_ok := (sin_pitch <= 0.866) or (dist < 1.25 and absf(to_target.y) <= 1.2)
		var cos_half := cos(deg_to_rad(float(obs.fov_deg) * 0.5))
		var horiz_ok := false
		if flat_dist >= 0.05:
			horiz_ok = fdir.dot(flat / flat_dist) >= cos_half
		in_cone = horiz_ok and vert_ok

	var eff_sight_m := float(obs.base_sight_m) * (0.12 + 0.95 * exposure)
	var los := has_voxel_los(volume, eye_pos, target_pos)
	var has_los := bool(los.clear)
	var visible := in_cone and has_los and dist <= eff_sight_m
	return {
		in_cone = in_cone,
		has_los = has_los,
		visible = visible,
		dist = dist,
		eff_sight_m = eff_sight_m,
		exposure = exposure,
		hit_cell = los.hit_cell,
		solid_count = int(los.solid_count),
	}


## Steps all observers and actor footsteps forward by one deterministic tick.
func step_tick(volume: VoxelVolume = null) -> Dictionary:
	tick_index += 1
	var slots := active_slots()

	# 1. Emit footsteps for all moving actors
	for s: int in slots:
		var fs := compute_footstep_sound(s)
		if bool(fs.audible):
			var act: Dictionary = actors_by_slot[s]
			emit_sound(s, act.pos, float(fs.radius_m), float(fs.loudness), String(fs.kind), volume)

	# 2. Evaluate sight & state transitions per observer x slot (strictly sorted order)
	var obs_ids: Array = observers_by_id.keys()
	obs_ids.sort()
	var transitions: Array[Dictionary] = []

	for oid_v: Variant in obs_ids:
		var oid := int(oid_v)
		var obs: Dictionary = observers_by_id[oid]
		var tbl: Dictionary = obs.alert_by_slot
		var best_search_pos := Vector3.ZERO
		var has_search_target := false
		var best_search_aw := -1.0

		for s: int in slots:
			if not tbl.has(s):
				tbl[s] = _default_alert_row()
			var row: Dictionary = tbl[s]
			var prev_state := String(row.state)
			var sight := evaluate_sight(oid, s, volume)
			row["has_los"] = bool(sight.has_los)
			row["in_cone"] = bool(sight.in_cone)
			row["last_light"] = float(sight.exposure)

			var stim_key := "%d:%d" % [oid, s]
			var heard_now := _stimulated_this_tick.has(stim_key)

			if bool(sight.visible):
				var prox := clampf(1.0 - (float(sight.dist) / maxf(0.25, float(sight.eff_sight_m))), 0.05, 1.0)
				var trait_mod := 1.0 + 0.15 * float(obs.trait_timid) + 0.15 * float(obs.trait_hot)
				var gain := clampf((0.22 + 0.72 * prox) * (0.40 + 0.85 * float(sight.exposure)) * trait_mod, 0.12, 0.65)
				row["awareness"] = clampf(float(row.awareness) + gain, 0.0, 1.0)
				row["last_known_pos"] = (actors_by_slot[s] as Dictionary).pos
				row["ticks_since_stimulus"] = 0
				row["last_reason"] = "sight"
				var aw := float(row.awareness)
				if aw >= 0.90:
					if prev_state != "alerted":
						row["total_detections"] = int(row.total_detections) + 1
					row["state"] = "alerted"
				elif aw >= 0.55 and prev_state != "alerted":
					row["state"] = "searching"
				elif aw >= 0.25 and prev_state == "unaware":
					row["state"] = "suspicious"
			else:
				if not heard_now:
					row["ticks_since_stimulus"] = int(row.ticks_since_stimulus) + 1
					row["last_sound"] = 0.0
					if int(row.ticks_since_stimulus) >= 3:
						var decay := 0.045 if String(row.state) == "alerted" else 0.075
						row["awareness"] = maxf(0.0, float(row.awareness) - decay)
						var aw := float(row.awareness)
						if aw <= 0.05:
							row["awareness"] = 0.0
							row["state"] = "unaware"
						elif aw < 0.25:
							row["state"] = "unaware"
						elif aw < 0.52:
							row["state"] = "suspicious"
						elif aw < 0.86:
							row["state"] = "searching"

			if String(row.state) == "searching" and not bool(sight.visible):
				if float(row.awareness) > best_search_aw:
					best_search_aw = float(row.awareness)
					best_search_pos = row.last_known_pos
					has_search_target = true

			if String(row.state) != prev_state:
				transitions.append({
					tick = tick_index,
					observer_id = oid,
					slot = s,
					from = prev_state,
					to = String(row.state),
					awareness = float(row.awareness),
				})

		# Move investigating observer deterministically toward highest-priority sound/last-seen origin
		if has_search_target:
			var cur: Vector3 = obs.pos
			var delta := Vector3(best_search_pos.x - cur.x, 0.0, best_search_pos.z - cur.z)
			var dist := delta.length()
			if dist > 0.35:
				var step_d := minf(float(obs.move_speed_m), dist - 0.25)
				var dir := delta / dist
				obs["facing"] = dir
				var candidate := cur + dir * step_d
				# Do not step into a solid wall voxel
				var blocked := false
				if volume != null:
					var sz: Vector3i = volume.get_size()
					var inv := 1.0 / voxel_scale
					var vx := int(floor(candidate.x * inv))
					var vy := int(floor((candidate.y + 0.6) * inv))
					var vz := int(floor(candidate.z * inv))
					if vx >= 0 and vy >= 0 and vz >= 0 and vx < sz.x and vy < sz.y and vz < sz.z:
						blocked = volume.get_voxel(vx, vy, vz) != 0
				if not blocked:
					obs["pos"] = candidate

	_stimulated_this_tick.clear()
	return {tick = tick_index, transitions = transitions}


func step_ticks(count: int, volume: VoxelVolume = null) -> Array[Dictionary]:
	var all_trans: Array[Dictionary] = []
	if count <= 0:
		return all_trans
	for _i in count:
		var r := step_tick(volume)
		for tr: Dictionary in (r.transitions as Array):
			all_trans.append(tr)
	return all_trans


func _default_alert_row() -> Dictionary:
	return {
		awareness = 0.0,
		state = "unaware",
		last_known_pos = Vector3.ZERO,
		has_los = false,
		in_cone = false,
		last_light = 0.0,
		last_sound = 0.0,
		ticks_since_stimulus = 99,
		search_ticks = 0,
		total_detections = 0,
		last_reason = "none",
	}


func to_dict() -> Dictionary:
	var actors_out: Dictionary = {}
	for s: int in active_slots():
		var a: Dictionary = actors_by_slot[s]
		var p: Vector3 = a.pos
		actors_out[str(s)] = {
			slot = s,
			pos = [p.x, p.y, p.z],
			posture = String(a.posture),
			moving = bool(a.moving),
			floor_material = String(a.floor_material),
			carried_light = float(a.carried_light),
			armour_noise = float(a.armour_noise),
			clothing_contrast = float(a.clothing_contrast),
			stealth_skill = int(a.stealth_skill),
			active = bool(a.active),
		}

	var lights_out: Dictionary = {}
	var lids: Array = lights_by_id.keys()
	lids.sort()
	for lid: Variant in lids:
		var l: Dictionary = lights_by_id[lid]
		var lp: Vector3 = l.pos
		lights_out[str(lid)] = {
			id = int(l.id),
			pos = [lp.x, lp.y, lp.z],
			radius_m = float(l.radius_m),
			intensity = float(l.intensity),
			kind = String(l.kind),
			enabled = bool(l.enabled),
		}

	var obs_out: Dictionary = {}
	var oids: Array = observers_by_id.keys()
	oids.sort()
	for oid: Variant in oids:
		var o: Dictionary = observers_by_id[oid]
		var op: Vector3 = o.pos
		var of: Vector3 = o.facing
		var alerts_out: Dictionary = {}
		var akeys: Array = (o.alert_by_slot as Dictionary).keys()
		akeys.sort()
		for ak: Variant in akeys:
			var ar: Dictionary = (o.alert_by_slot as Dictionary)[ak]
			var lkp: Vector3 = ar.last_known_pos
			alerts_out[str(ak)] = {
				awareness = float(ar.awareness),
				state = String(ar.state),
				last_known_pos = [lkp.x, lkp.y, lkp.z],
				has_los = bool(ar.has_los),
				in_cone = bool(ar.in_cone),
				last_light = float(ar.last_light),
				last_sound = float(ar.last_sound),
				ticks_since_stimulus = int(ar.ticks_since_stimulus),
				search_ticks = int(ar.search_ticks),
				total_detections = int(ar.total_detections),
				last_reason = String(ar.last_reason),
			}
		obs_out[str(oid)] = {
			id = int(o.id),
			name = String(o.name),
			role = String(o.role),
			pos = [op.x, op.y, op.z],
			facing = [of.x, of.y, of.z],
			fov_deg = float(o.fov_deg),
			base_sight_m = float(o.base_sight_m),
			base_hearing_m = float(o.base_hearing_m),
			move_speed_m = float(o.move_speed_m),
			trait_timid = float(o.trait_timid),
			trait_hot = float(o.trait_hot),
			alert_by_slot = alerts_out,
		}

	var sounds_out: Array[Dictionary] = []
	for se: Dictionary in recent_sounds:
		var sp: Vector3 = se.pos
		sounds_out.append({
			seq = int(se.seq),
			tick = int(se.tick),
			slot = int(se.slot),
			pos = [sp.x, sp.y, sp.z],
			radius_m = float(se.radius_m),
			loudness = float(se.loudness),
			kind = String(se.kind),
		})

	return {
		world_seed = world_seed,
		voxel_scale = voxel_scale,
		ambient_light = ambient_light,
		tick_index = tick_index,
		sound_seq = _sound_seq,
		actors_by_slot = actors_out,
		lights_by_id = lights_out,
		observers_by_id = obs_out,
		recent_sounds = sounds_out,
	}


func state_hash() -> int:
	return SgRng.hash_variant(to_dict())


static func _parse_vec3(v: Variant, fallback: Vector3 = Vector3.ZERO) -> Dictionary:
	if v is Array and (v as Array).size() == 3:
		var a: Array = v
		if (a[0] is int or a[0] is float) and (a[1] is int or a[1] is float) and (a[2] is int or a[2] is float):
			var out := Vector3(float(a[0]), float(a[1]), float(a[2]))
			if _vec3_finite(out):
				return {ok = true, value = out}
	return {ok = false, value = fallback}


static func from_dict(d: Variant) -> Dictionary:
	if not (d is Dictionary):
		return {ok = false, error = "stealth_not_dict", sim = null}
	var src: Dictionary = d
	var seed_p := SgRng.as_int(src.get("world_seed", 1337))
	if not bool(seed_p.ok):
		return {ok = false, error = "invalid_world_seed", sim = null}
	var vs_p := SgRng.as_float(src.get("voxel_scale", 0.25))
	if not bool(vs_p.ok) or float(vs_p.value) <= 0.01:
		return {ok = false, error = "invalid_voxel_scale", sim = null}
	var amb_p := SgRng.as_float(src.get("ambient_light", 0.14))
	if not bool(amb_p.ok) or float(amb_p.value) < 0.0:
		return {ok = false, error = "invalid_ambient_light", sim = null}
	var tick_p := SgRng.as_int(src.get("tick_index", 0))
	if not bool(tick_p.ok) or int(tick_p.value) < 0:
		return {ok = false, error = "invalid_tick_index", sim = null}
	var sseq_p := SgRng.as_int(src.get("sound_seq", 0))
	if not bool(sseq_p.ok) or int(sseq_p.value) < 0:
		return {ok = false, error = "invalid_sound_seq", sim = null}

	var sim := StealthSim.new(int(seed_p.value), float(vs_p.value), float(amb_p.value))
	sim.tick_index = int(tick_p.value)
	sim._sound_seq = int(sseq_p.value)

	# Restore lights
	var lmap: Variant = src.get("lights_by_id", {})
	if not (lmap is Dictionary):
		return {ok = false, error = "invalid_lights_map", sim = null}
	for lk: Variant in (lmap as Dictionary).keys():
		if not String(lk).is_valid_int():
			return {ok = false, error = "invalid_light_key", sim = null}
		var lid := String(lk).to_int()
		var lv: Variant = (lmap as Dictionary)[lk]
		if lid < 0 or not (lv is Dictionary):
			return {ok = false, error = "invalid_light_entry", sim = null}
		var ld: Dictionary = lv
		var pv := _parse_vec3(ld.get("pos", null))
		if not bool(pv.ok):
			return {ok = false, error = "invalid_light_pos", sim = null}
		var rad_p := SgRng.as_float(ld.get("radius_m", 6.0))
		var int_p := SgRng.as_float(ld.get("intensity", 0.8))
		var knd_p := SgRng.as_string(ld.get("kind", "torch"))
		var en_p := SgRng.as_bool(ld.get("enabled", true))
		if not (bool(rad_p.ok) and bool(int_p.ok) and bool(knd_p.ok) and bool(en_p.ok)):
			return {ok = false, error = "invalid_light_types", sim = null}
		if not sim.add_light(lid, pv.value, float(rad_p.value), float(int_p.value), String(knd_p.value), bool(en_p.value)):
			return {ok = false, error = "invalid_light_params", sim = null}

	# Restore actors
	var amap: Variant = src.get("actors_by_slot", {})
	if not (amap is Dictionary):
		return {ok = false, error = "invalid_actors_map", sim = null}
	for ak: Variant in (amap as Dictionary).keys():
		if not String(ak).is_valid_int():
			return {ok = false, error = "invalid_slot_key", sim = null}
		var slot := String(ak).to_int()
		var av: Variant = (amap as Dictionary)[ak]
		if slot < 0 or not (av is Dictionary):
			return {ok = false, error = "negative_or_bad_actor_slot", sim = null}
		var ad: Dictionary = av
		var pv := _parse_vec3(ad.get("pos", null))
		if not bool(pv.ok):
			return {ok = false, error = "invalid_actor_pos", sim = null}
		var pos_p := SgRng.as_string(ad.get("posture", "stand"))
		var mov_p := SgRng.as_bool(ad.get("moving", false))
		var flr_p := SgRng.as_string(ad.get("floor_material", "stone"))
		var cl_p := SgRng.as_float(ad.get("carried_light", 0.0))
		var an_p := SgRng.as_float(ad.get("armour_noise", 1.0))
		var cc_p := SgRng.as_float(ad.get("clothing_contrast", 1.0))
		var sk_p := SgRng.as_int(ad.get("stealth_skill", 40))
		if not (bool(pos_p.ok) and bool(mov_p.ok) and bool(flr_p.ok) and bool(cl_p.ok) and bool(an_p.ok) and bool(cc_p.ok) and bool(sk_p.ok)):
			return {ok = false, error = "invalid_actor_types", sim = null}
		if not sim.set_actor_slot(
			slot, pv.value, String(pos_p.value), bool(mov_p.value),
			String(flr_p.value), float(cl_p.value),
			float(an_p.value), float(cc_p.value),
			int(sk_p.value)
		):
			return {ok = false, error = "invalid_actor_params", sim = null}

	# Restore observers
	var omap: Variant = src.get("observers_by_id", {})
	if not (omap is Dictionary):
		return {ok = false, error = "invalid_observers_map", sim = null}
	for ok_k: Variant in (omap as Dictionary).keys():
		if not String(ok_k).is_valid_int():
			return {ok = false, error = "invalid_observer_key", sim = null}
		var oid := String(ok_k).to_int()
		var ov: Variant = (omap as Dictionary)[ok_k]
		if oid < 0 or not (ov is Dictionary):
			return {ok = false, error = "invalid_observer_entry", sim = null}
		var od: Dictionary = ov
		var pv := _parse_vec3(od.get("pos", null))
		var fv := _parse_vec3(od.get("facing", [0.0, 0.0, 1.0]))
		if not bool(pv.ok) or not bool(fv.ok):
			return {ok = false, error = "invalid_observer_vec", sim = null}
		var nm_p := SgRng.as_string(od.get("name", ""))
		var rl_p := SgRng.as_string(od.get("role", "guard"))
		var fov_p := SgRng.as_float(od.get("fov_deg", 95.0))
		var bs_p := SgRng.as_float(od.get("base_sight_m", 16.0))
		var bh_p := SgRng.as_float(od.get("base_hearing_m", 14.0))
		var tt_p := SgRng.as_float(od.get("trait_timid", 0.0))
		var th_p := SgRng.as_float(od.get("trait_hot", 0.0))
		var ms_p := SgRng.as_float(od.get("move_speed_m", 0.85))
		if not (bool(nm_p.ok) and bool(rl_p.ok) and bool(fov_p.ok) and bool(bs_p.ok) and bool(bh_p.ok) and bool(tt_p.ok) and bool(th_p.ok) and bool(ms_p.ok)):
			return {ok = false, error = "invalid_observer_types", sim = null}
		if float(ms_p.value) <= 0.0:
			return {ok = false, error = "invalid_observer_speed", sim = null}
		if not sim.add_observer(
			oid, String(nm_p.value), String(rl_p.value),
			pv.value, fv.value, float(fov_p.value),
			float(bs_p.value), float(bh_p.value),
			float(tt_p.value), float(th_p.value)
		):
			return {ok = false, error = "invalid_observer_params", sim = null}
		var obs: Dictionary = sim.observers_by_id[oid]
		obs["move_speed_m"] = clampf(float(ms_p.value), 0.1, 4.0)
		var al_src: Variant = od.get("alert_by_slot", {})
		if not (al_src is Dictionary):
			return {ok = false, error = "invalid_alert_map", sim = null}
		for sl_k: Variant in (al_src as Dictionary).keys():
			if not String(sl_k).is_valid_int():
				return {ok = false, error = "invalid_alert_slot_key", sim = null}
			var sl := String(sl_k).to_int()
			var al_v: Variant = (al_src as Dictionary)[sl_k]
			if sl < 0 or not (al_v is Dictionary):
				return {ok = false, error = "invalid_alert_slot_entry", sim = null}
			var ald: Dictionary = al_v
			var lkp := _parse_vec3(ald.get("last_known_pos", [0.0, 0.0, 0.0]))
			if not bool(lkp.ok):
				return {ok = false, error = "invalid_last_known_pos", sim = null}
			var aw_p := SgRng.as_float(ald.get("awareness", 0.0))
			var ll_p := SgRng.as_float(ald.get("last_light", 0.0))
			var ls_p := SgRng.as_float(ald.get("last_sound", 0.0))
			var st_p := SgRng.as_string(ald.get("state", "unaware"))
			var lr_p := SgRng.as_string(ald.get("last_reason", "none"))
			var hl_p := SgRng.as_bool(ald.get("has_los", false))
			var ic_p := SgRng.as_bool(ald.get("in_cone", false))
			var tss_p := SgRng.as_int(ald.get("ticks_since_stimulus", 99))
			var srt_p := SgRng.as_int(ald.get("search_ticks", 0))
			var td_p := SgRng.as_int(ald.get("total_detections", 0))
			if not (bool(aw_p.ok) and bool(ll_p.ok) and bool(ls_p.ok) and bool(st_p.ok) and bool(lr_p.ok) and bool(hl_p.ok) and bool(ic_p.ok) and bool(tss_p.ok) and bool(srt_p.ok) and bool(td_p.ok)):
				return {ok = false, error = "invalid_alert_types", sim = null}
			if int(tss_p.value) < 0 or int(srt_p.value) < 0 or int(td_p.value) < 0:
				return {ok = false, error = "invalid_alert_counts", sim = null}
			var st := String(st_p.value)
			if not VALID_STATES.has(st):
				return {ok = false, error = "invalid_alert_state", sim = null}
			(obs.alert_by_slot as Dictionary)[sl] = {
				awareness = clampf(float(aw_p.value), 0.0, 1.0),
				state = st,
				last_known_pos = lkp.value,
				has_los = bool(hl_p.value),
				in_cone = bool(ic_p.value),
				last_light = clampf(float(ll_p.value), 0.0, 1.0),
				last_sound = clampf(float(ls_p.value), 0.0, 2.0),
				ticks_since_stimulus = int(tss_p.value),
				search_ticks = int(srt_p.value),
				total_detections = int(td_p.value),
				last_reason = String(lr_p.value),
			}

	var snds: Variant = src.get("recent_sounds", [])
	if not (snds is Array):
		return {ok = false, error = "invalid_recent_sounds", sim = null}
	for sv: Variant in (snds as Array):
		if not (sv is Dictionary):
			return {ok = false, error = "invalid_sound_entry", sim = null}
		var sd: Dictionary = sv
		var spv := _parse_vec3(sd.get("pos", null))
		if not bool(spv.ok):
			return {ok = false, error = "invalid_sound_pos", sim = null}
		var seq_p := SgRng.as_int(sd.get("seq", 0))
		var stk_p := SgRng.as_int(sd.get("tick", 0))
		var ssl_p := SgRng.as_int(sd.get("slot", 0))
		var srad_p := SgRng.as_float(sd.get("radius_m", 4.0))
		var sld_p := SgRng.as_float(sd.get("loudness", 0.5))
		var skd_p := SgRng.as_string(sd.get("kind", "noise"))
		if not (bool(seq_p.ok) and bool(stk_p.ok) and bool(ssl_p.ok) and bool(srad_p.ok) and bool(sld_p.ok) and bool(skd_p.ok)):
			return {ok = false, error = "invalid_sound_types", sim = null}
		if int(ssl_p.value) < 0 or float(srad_p.value) <= 0.0 or float(sld_p.value) <= 0.0:
			return {ok = false, error = "invalid_sound_values", sim = null}
		sim.recent_sounds.append({
			seq = int(seq_p.value),
			tick = int(stk_p.value),
			slot = int(ssl_p.value),
			pos = spv.value,
			radius_m = float(srad_p.value),
			loudness = clampf(float(sld_p.value), 0.01, 2.0),
			kind = String(skd_p.value),
		})

	return {ok = true, error = "", sim = sim}
