class_name ForageHunt
extends RefCounted
## Foraging & Hunting Kernel (`game/gather/`).
## - Foraging: Biome-aware deterministic wild flora/herb/mushroom/berry gathering across all 6 biomes,
##   reading real IDs from `data/crafting/ingredients.json`, with node depletion, closed-form regrowth,
##   and skill + season modifiers via canonical `RealmRng.STREAM_CNT_FLORA` / `RealmRng.STREAM_PLR_GATHER`.
## - Hunting: Deterministic wildlife stalking, wind-direction scent checks, track decals, stealth-coupled
##   spook vs clean bow/spear takedown, and field dressing yielding verified `ingredients.json`/`materials.json` IDs.
## - Persistence: `to_save_dict()` / `from_save_dict(d)` plus `GATH` shared (section 255) & per-slot split helpers.

const SCHEMA_VERSION := 1

const SEASON_FORAGE_MOD: Dictionary = {
	"spring": {"herb": 1.30, "veg": 1.15, "fungus": 0.90, "fruit": 0.70, "grain": 0.80, "reagent": 1.10},
	"summer": {"herb": 1.15, "veg": 1.25, "fungus": 0.80, "fruit": 1.35, "grain": 1.20, "reagent": 1.00},
	"autumn": {"herb": 0.95, "veg": 1.05, "fungus": 1.45, "fruit": 1.30, "grain": 1.35, "reagent": 1.15},
	"winter": {"herb": 0.50, "veg": 0.55, "fungus": 0.75, "fruit": 0.40, "grain": 0.50, "reagent": 0.80},
}

const GAME_PROFILES: Dictionary = {
	"deer": {long_m = 1.5, high_m = 1.1, hp = 35.0, meat_qty = 3, fat_qty = 1, hide_id = "hide.raw", bone_qty = 2, spook_dist = 13.0, sight_m = 15.0, hear_m = 14.0},
	"red_deer": {long_m = 1.9, high_m = 1.35, hp = 42.0, meat_qty = 4, fat_qty = 2, hide_id = "hide.raw", bone_qty = 2, spook_dist = 14.0, sight_m = 16.0, hear_m = 15.0},
	"elk": {long_m = 2.4, high_m = 1.8, hp = 55.0, meat_qty = 5, fat_qty = 2, hide_id = "hide.raw", bone_qty = 3, spook_dist = 14.0, sight_m = 15.0, hear_m = 14.0},
	"boar": {long_m = 1.3, high_m = 0.8, hp = 48.0, meat_qty = 4, fat_qty = 3, hide_id = "hide.raw", bone_qty = 2, spook_dist = 11.0, sight_m = 12.0, hear_m = 13.0},
	"wild_boar": {long_m = 1.3, high_m = 0.8, hp = 52.0, meat_qty = 4, fat_qty = 3, hide_id = "hide.raw", bone_qty = 2, spook_dist = 11.0, sight_m = 12.0, hear_m = 13.0},
	"fox": {long_m = 0.8, high_m = 0.42, hp = 20.0, meat_qty = 1, fat_qty = 1, hide_id = "fur.pelt", bone_qty = 1, spook_dist = 15.0, sight_m = 16.0, hear_m = 17.0},
	"lynx": {long_m = 1.1, high_m = 0.7, hp = 32.0, meat_qty = 2, fat_qty = 1, hide_id = "fur.pelt", bone_qty = 1, spook_dist = 15.0, sight_m = 17.0, hear_m = 17.0},
	"otter": {long_m = 0.75, high_m = 0.28, hp = 18.0, meat_qty = 1, fat_qty = 1, hide_id = "fur.pelt", bone_qty = 1, spook_dist = 12.0, sight_m = 13.0, hear_m = 14.0},
	"aurochs": {long_m = 2.6, high_m = 1.7, hp = 75.0, meat_qty = 7, fat_qty = 4, hide_id = "hide.raw", bone_qty = 4, spook_dist = 12.0, sight_m = 13.0, hear_m = 12.0},
	"wolf": {long_m = 1.4, high_m = 0.85, hp = 40.0, meat_qty = 2, fat_qty = 1, hide_id = "fur.pelt", bone_qty = 2, spook_dist = 13.0, sight_m = 16.0, hear_m = 16.0},
	"blind_fish": {long_m = 0.5, high_m = 0.2, hp = 12.0, meat_qty = 2, fat_qty = 1, hide_id = "", bone_qty = 1, spook_dist = 8.0, sight_m = 2.0, hear_m = 12.0},
	"ibex": {long_m = 1.4, high_m = 1.0, hp = 34.0, meat_qty = 3, fat_qty = 1, hide_id = "hide.raw", bone_qty = 2, spook_dist = 15.0, sight_m = 18.0, hear_m = 14.0},
	"antelope": {long_m = 1.4, high_m = 1.0, hp = 30.0, meat_qty = 3, fat_qty = 1, hide_id = "hide.raw", bone_qty = 2, spook_dist = 17.0, sight_m = 20.0, hear_m = 15.0},
	"wild_horse": {long_m = 2.2, high_m = 1.55, hp = 70.0, meat_qty = 5, fat_qty = 1, hide_id = "hide.raw", bone_qty = 3, spook_dist = 16.0, sight_m = 18.0, hear_m = 16.0},
	"brown_bear": {long_m = 1.9, high_m = 1.05, hp = 120.0, meat_qty = 6, fat_qty = 5, hide_id = "fur.pelt", bone_qty = 3, spook_dist = 12.0, sight_m = 12.0, hear_m = 16.0},
	"jaguar": {long_m = 1.6, high_m = 0.86, hp = 60.0, meat_qty = 2, fat_qty = 1, hide_id = "fur.pelt", bone_qty = 2, spook_dist = 14.0, sight_m = 18.0, hear_m = 17.0},
	"tapir": {long_m = 1.8, high_m = 0.95, hp = 55.0, meat_qty = 5, fat_qty = 2, hide_id = "hide.raw", bone_qty = 2, spook_dist = 11.0, sight_m = 9.0, hear_m = 15.0},
	"hare": {net = true, long_m = 0.5, high_m = 0.3, hp = 9.0, meat_qty = 1, fat_qty = 0, hide_id = "fur.pelt", bone_qty = 0, spook_dist = 12.0, sight_m = 14.0, hear_m = 16.0},
	"fowl": {net = true, long_m = 0.5, high_m = 0.45, hp = 8.0, meat_id = "meat.fowl", meat_qty = 1, fat_qty = 0, hide_id = "", bone_qty = 0, spook_dist = 10.0, sight_m = 14.0, hear_m = 12.0},
	"swan": {long_m = 0.95, high_m = 0.8, hp = 18.0, meat_id = "meat.fowl", meat_qty = 2, fat_qty = 1, hide_id = "", bone_qty = 1, spook_dist = 10.0, sight_m = 16.0, hear_m = 12.0},
	"squirrel": {net = true, long_m = 0.25, high_m = 0.18, hp = 4.0, meat_qty = 1, fat_qty = 0, hide_id = "", bone_qty = 0, spook_dist = 8.0, sight_m = 12.0, hear_m = 14.0},
}

## The beasts of the open country (data/themes/fantasy/lands/fauna.json `kinds`, WildlifeHerds' species) -> their row above;
## one that is not named and has no row of its own is no game.
const GAME_OF_KIND: Dictionary = {"wild_goat": "ibex", "highland_cattle": "aurochs", "rabbit": "hare", "marmot": "hare", "fennec": "fox", "heron": "fowl",
	"gamebird": "fowl", "crow": "fowl"}
const NAME_OF_KIND: Dictionary = {"red_deer": "stag", "wild_horse": "horse", "highland_cattle": "highland bull", "gamebird": "grouse", "brown_bear": "bear", "wild_goat": "goat"}
const GOOD_NAMES: Dictionary = {"meat.game": "game meat", "meat.fowl": "fowl", "fat.animal": "lard", "hide.raw": "rawhide", "fur.pelt": "pelt", "mon.bone": "bone", "fish.lean": "fish", "live.catch": "live beast"}
const HEAL_DAYS := 5                 # a land forgets one kill in so many days
const REGROW_DAYS := 9               # and another beast stands where one was killed
const LIES_DAYS := 3                 # an undressed carcass is gone after this (wolves, ravens)
const DOWN_MAX := 40

const WEAPON_PROFILES: Dictionary = {
	"bow": {max_range_m = 28.0, base_dmg = 32.0, stealth_mult = 1.85, noise_radius_m = 5.5, noise_loudness = 0.30},
	"spear": {max_range_m = 10.5, base_dmg = 38.0, stealth_mult = 1.65, noise_radius_m = 7.0, noise_loudness = 0.42},
}

const VALID_FORAGE_STATES: PackedStringArray = ["ready", "stubble"]
const VALID_WILDLIFE_STATES: PackedStringArray = ["grazing", "wary", "spooked", "fled", "downed", "dressed"]

var data: SgData
var world_seed: int = 1337
var current_tick: int = 0
var season: String = "autumn"
var wind_dir: Vector3 = Vector3(1.0, 0.0, 0.0)

var forage_nodes_by_id: Dictionary = {}       # int -> Dictionary
var wildlife_by_id: Dictionary = {}           # int -> Dictionary
var tracks: Array[Dictionary] = []            # surface track decals
var inspected_tracks_by_slot: Dictionary = {} # int -> Array[int]
var op_serial_by_slot: Dictionary = {}        # int -> int
var _track_seq: int = 0
## The open country's hunt (BeastHunt): what lies dead, which beasts of the herds are gone, which lands are hunted.
var down: Dictionary = {}                     # id -> {key, kind, game, creature, pos, yaw, s, wounds, burnt, slot, day, dressed, seen}
var fallen: Dictionary = {}                   # beast key -> the day it fell
var hunted: Dictionary = {}                   # land -> [kills still remembered, on which day]
var _down_seq: int = 0


func _init(p_data: SgData, p_seed: int = 1337, p_season: String = "autumn") -> void:
	data = p_data
	world_seed = p_seed
	season = p_season if SEASON_FORAGE_MOD.has(p_season) else "autumn"


static func _vec3_finite(v: Vector3) -> bool:
	return is_finite(v.x) and is_finite(v.y) and is_finite(v.z)


func set_season(p_season: String) -> bool:
	if not SEASON_FORAGE_MOD.has(p_season):
		return false
	season = p_season
	return true


func set_wind_dir(dir: Vector3) -> bool:
	if not _vec3_finite(dir):
		return false
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length_squared() < 1e-6:
		return false
	wind_dir = flat.normalized()
	return true


func _next_serial(slot: int) -> int:
	var n := int(op_serial_by_slot.get(slot, 0)) + 1
	op_serial_by_slot[slot] = n
	return n


# ==============================================================================
# FORAGING
# ==============================================================================

func pick_biome_ingredient(biome_id: String, node_id: int) -> Dictionary:
	if data == null or not data.has_biome(biome_id):
		return {ok = false, error = "unknown_biome:%s" % biome_id}
	var pool := data.biome_forage_pool(biome_id)
	if pool.is_empty():
		return {ok = false, error = "empty_forage_pool:%s" % biome_id}
	var s_mods: Dictionary = SEASON_FORAGE_MOD.get(season, {})
	var total_w := 0.0
	var weights: Array[float] = []
	for row: Dictionary in pool:
		var sm := float(s_mods.get(String(row.category), 1.0))
		var w := float(row.weight) * sm
		weights.append(w)
		total_w += w
	var roll := RealmRng.draw_f01(world_seed, node_id, RealmRng.STREAM_CNT_FLORA, current_tick, 0) * total_w
	var acc := 0.0
	var chosen: Dictionary = pool[0]
	for i in pool.size():
		acc += weights[i]
		if roll <= acc:
			chosen = pool[i]
			break
	return {
		ok = true,
		ingredient_id = String(chosen.ingredient_id),
		category = String(chosen.category),
		native = bool(chosen.native),
		good = String(chosen.good),
	}


func add_forage_node(
	node_id: int,
	biome_id: String,
	pos: Vector3,
	forced_ingredient_id: String = "",
	max_charges: int = 2,
	regrow_ticks: int = 120
) -> Dictionary:
	if node_id < 0 or not _vec3_finite(pos) or max_charges <= 0 or regrow_ticks <= 0:
		return {ok = false, error = "invalid_node_params"}
	if data == null or not data.has_biome(biome_id):
		return {ok = false, error = "unknown_biome:%s" % biome_id}
	var ing_id := forced_ingredient_id
	var cat := ""
	if ing_id != "":
		if not data.has_ingredient(ing_id):
			return {ok = false, error = "unknown_ingredient:%s" % ing_id}
		cat = String(data.get_ingredient(ing_id).get("category", "herb"))
	else:
		var picked := pick_biome_ingredient(biome_id, node_id)
		if not bool(picked.ok):
			return picked
		ing_id = String(picked.ingredient_id)
		cat = String(picked.category)

	var mc := maxi(1, max_charges)
	var rt := maxi(1, regrow_ticks)
	forage_nodes_by_id[node_id] = {
		node_id = node_id,
		biome = biome_id,
		pos = pos,
		ingredient_id = ing_id,
		category = cat,
		charges = mc,
		max_charges = mc,
		regrow_ticks = rt,
		depleted_at_tick = -1,
		regrow_at_tick = -1,
		state = "ready",
	}
	return {ok = true, node = (forage_nodes_by_id[node_id] as Dictionary).duplicate(true)}


func _sync_node_regrowth(node: Dictionary) -> void:
	if String(node.state) == "stubble" and int(node.regrow_at_tick) >= 0 and current_tick >= int(node.regrow_at_tick):
		node["state"] = "ready"
		node["charges"] = int(node.max_charges)
		node["depleted_at_tick"] = -1
		node["regrow_at_tick"] = -1


func get_forage_node(node_id: int) -> Dictionary:
	if not forage_nodes_by_id.has(node_id):
		return {}
	var node: Dictionary = forage_nodes_by_id[node_id]
	_sync_node_regrowth(node)
	return node.duplicate(true)


func harvest_forage_node(
	slot: int,
	node_id: int,
	actor_pos: Vector3,
	skill: int = 40,
	max_reach_m: float = 3.5
) -> Dictionary:
	if slot < 0 or not _vec3_finite(actor_pos):
		return {ok = false, error = "invalid_actor"}
	if not is_finite(max_reach_m) or max_reach_m <= 0.0:
		return {ok = false, error = "invalid_reach"}
	if not forage_nodes_by_id.has(node_id):
		return {ok = false, error = "unknown_node:%d" % node_id}
	var node: Dictionary = forage_nodes_by_id[node_id]
	_sync_node_regrowth(node)
	if String(node.state) != "ready" or int(node.charges) <= 0:
		return {
			ok = false,
			error = "node_depleted",
			regrow_in_ticks = maxi(0, int(node.regrow_at_tick) - current_tick),
		}
	var dist := actor_pos.distance_to(node.pos as Vector3)
	if dist > max_reach_m:
		return {ok = false, error = "too_far", dist = dist}

	var cl_skill := clampi(skill, 0, 100)
	var cat := String(node.category)
	var season_mult := float((SEASON_FORAGE_MOD.get(season, {}) as Dictionary).get(cat, 1.0))
	var serial := _next_serial(slot)
	var r := RealmRng.draw_f01(world_seed, 2000 + slot, RealmRng.STREAM_PLR_GATHER, serial, node_id)
	var expected := season_mult * (1.0 + float(cl_skill) * 0.012)
	var qty := maxi(1, int(floor(expected)) + (1 if r < (expected - floor(expected)) else 0))

	node["charges"] = int(node.charges) - 1
	if int(node.charges) <= 0:
		node["state"] = "stubble"
		node["depleted_at_tick"] = current_tick
		node["regrow_at_tick"] = current_tick + int(node.regrow_ticks)

	var iid := String(node.ingredient_id)
	return {
		ok = true,
		node_id = node_id,
		biome = String(node.biome),
		ingredient_id = iid,
		category = cat,
		qty = qty,
		season = season,
		season_mult = season_mult,
		verified_repo_id = (data != null and data.has_ingredient(iid)),
		node_state_after = String(node.state),
		charges_remaining = int(node.charges),
		regrow_at_tick = int(node.regrow_at_tick),
	}


# ==============================================================================
# HUNTING (STEALTH-INTEGRATED)
# ==============================================================================

func add_wildlife(
	entity_id: int,
	species: String,
	biome_id: String,
	pos: Vector3,
	facing: Vector3 = Vector3(1.0, 0.0, 0.0)
) -> Dictionary:
	if entity_id < 0 or not _vec3_finite(pos) or not _vec3_finite(facing):
		return {ok = false, error = "invalid_wildlife_params"}
	if data == null or not data.has_biome(biome_id):
		return {ok = false, error = "unknown_biome:%s" % biome_id}
	if not GAME_PROFILES.has(species):
		return {ok = false, error = "unknown_game_species:%s" % species}

	var prof: Dictionary = GAME_PROFILES[species]
	var f := Vector3(facing.x, 0.0, facing.z)
	f = f.normalized() if f.length_squared() > 1e-6 else Vector3(1.0, 0.0, 0.0)
	wildlife_by_id[entity_id] = {
		entity_id = entity_id,
		species = species,
		biome = biome_id,
		pos = pos,
		facing = f,
		hp = float(prof.hp),
		max_hp = float(prof.hp),
		state = "grazing",
		awareness_by_slot = {},
		spooked_by_slot = -1,
		downed_by_slot = -1,
		dressed_by_slot = -1,
		last_threat_pos = Vector3.ZERO,
		has_threat_pos = false,
		tracks_persist_ticks = 480 if biome_id == "pine_upland" else 240,
	}
	return {ok = true, wildlife = (wildlife_by_id[entity_id] as Dictionary).duplicate(true)}


func get_wildlife(entity_id: int) -> Dictionary:
	return (wildlife_by_id.get(entity_id, {}) as Dictionary).duplicate(true)


func _leave_track(w: Dictionary, dir: Vector3) -> void:
	_track_seq += 1
	tracks.append({
		track_id = _track_seq,
		entity_id = int(w.entity_id),
		species = String(w.species),
		pos = w.pos,
		dir = dir,
		created_tick = current_tick,
		expires_tick = current_tick + int(w.tracks_persist_ticks),
	})
	if tracks.size() > 64:
		tracks.remove_at(0)


func step_wildlife(stealth_sim: StealthSim, volume: VoxelVolume = null) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if stealth_sim == null:
		return events

	var slots := stealth_sim.active_slots()
	var wids: Array = wildlife_by_id.keys()
	wids.sort()

	for wid_v: Variant in wids:
		var wid := int(wid_v)
		var w: Dictionary = wildlife_by_id[wid]
		var st := String(w.state)
		if st == "downed" or st == "dressed" or st == "fled":
			continue
		var prof: Dictionary = GAME_PROFILES[String(w.species)]
		var wpos: Vector3 = w.pos
		var wfac: Vector3 = w.facing
		var aw_map: Dictionary = w.awareness_by_slot

		var spooking_slot := -1
		var flee_away_from := Vector3.ZERO
		var max_aw := 0.0

		for s: int in slots:
			var act := stealth_sim.get_actor_slot(s)
			var apos: Vector3 = act.pos
			var to_prey := Vector3(wpos.x - apos.x, 0.0, wpos.z - apos.z)
			var horiz_dist := to_prey.length()
			var dist := apos.distance_to(wpos)
			var prev_aw := float(aw_map.get(s, 0.0))

			var scent_gain := 0.0
			if horiz_dist > 0.1 and dist <= float(prof.spook_dist) * 1.25:
				var hunter_to_prey := to_prey / horiz_dist
				var upwind_dot := wind_dir.dot(hunter_to_prey)
				if upwind_dot > 0.35:
					scent_gain = 0.55 * upwind_dot * clampf(1.0 - dist / (float(prof.spook_dist) * 1.25), 0.1, 1.0)

			var fs := stealth_sim.compute_footstep_sound(s)
			var sound_gain := 0.0
			if bool(fs.audible) and dist <= maxf(float(fs.radius_m), float(prof.hear_m) * float(fs.loudness)):
				var atten := clampf(1.0 - dist / maxf(1.0, float(fs.radius_m)), 0.0, 1.0)
				sound_gain = float(fs.loudness) * atten * 1.35

			var light_info := stealth_sim.compute_light_exposure(s, volume)
			var exposure := float(light_info.exposure)
			var sight_gain := 0.0
			var eff_sight := float(prof.sight_m) * (0.18 + 0.90 * exposure)
			if dist <= eff_sight and (dist < 1.25 or absf(apos.y - wpos.y) / maxf(0.05, dist) <= 0.866):
				var prey_to_hunter := -to_prey / maxf(0.05, horiz_dist)
				var in_fov := horiz_dist < 0.05 or wfac.dot(prey_to_hunter) >= -0.20
				var los := stealth_sim.has_voxel_los(volume, wpos + Vector3(0, 1.0, 0), apos + Vector3(0, 1.0, 0))
				if in_fov and bool(los.clear):
					var posture := String(act.posture)
					if posture == "crouch" and exposure < 0.28 and dist > 4.5:
						sight_gain = 0.04
					else:
						sight_gain = clampf((1.0 - dist / eff_sight) * (0.35 + 0.90 * exposure), 0.08, 0.85)

			var total_gain := scent_gain + sound_gain + sight_gain
			var next_aw := clampf(prev_aw + total_gain, 0.0, 1.0) if total_gain > 0.05 else maxf(0.0, prev_aw - 0.08)
			aw_map[s] = next_aw
			if next_aw > max_aw:
				max_aw = next_aw
			if next_aw >= 0.85:
				spooking_slot = s
				flee_away_from = apos

		if spooking_slot >= 0 or st == "spooked":
			if spooking_slot >= 0:
				w["last_threat_pos"] = flee_away_from
				w["has_threat_pos"] = true
			var flee_dir := wfac
			if spooking_slot >= 0:
				var fd := Vector3(wpos.x - flee_away_from.x, 0.0, wpos.z - flee_away_from.z)
				if fd.length_squared() > 1e-6:
					flee_dir = fd.normalized()
			elif bool(w.get("has_threat_pos", false)):
				var tpos: Vector3 = w.last_threat_pos
				var fd := Vector3(wpos.x - tpos.x, 0.0, wpos.z - tpos.z)
				if fd.length_squared() > 1e-6:
					flee_dir = fd.normalized()
			_leave_track(w, flee_dir)
			w["pos"] = wpos + flee_dir * 7.5
			w["facing"] = flee_dir
			w["spooked_by_slot"] = spooking_slot if spooking_slot >= 0 else int(w.spooked_by_slot)
			w["state"] = "fled" if st == "spooked" or max_aw >= 0.95 else "spooked"
			events.append({
				tick = current_tick,
				entity_id = wid,
				species = String(w.species),
				kind = "spooked",
				by_slot = int(w.spooked_by_slot),
				state = String(w.state),
				pos = w.pos,
			})
		elif max_aw >= 0.35:
			w["state"] = "wary"
		else:
			w["state"] = "grazing"

	return events


func inspect_tracks(slot: int, actor_pos: Vector3, search_radius_m: float = 4.0) -> Dictionary:
	if slot < 0 or not _vec3_finite(actor_pos) or not is_finite(search_radius_m) or search_radius_m <= 0.0:
		return {ok = false, error = "invalid_params", found = []}
	if not inspected_tracks_by_slot.has(slot):
		inspected_tracks_by_slot[slot] = []
	var seen: Array = inspected_tracks_by_slot[slot]
	var found: Array[Dictionary] = []
	for tr: Dictionary in tracks:
		if current_tick > int(tr.expires_tick):
			continue
		if actor_pos.distance_to(tr.pos as Vector3) <= search_radius_m:
			found.append(tr.duplicate(true))
			var tid := int(tr.track_id)
			if not seen.has(tid):
				seen.append(tid)
	return {ok = true, found = found, total_known_by_slot = seen.size()}


func attempt_hunt_shot(
	slot: int,
	entity_id: int,
	weapon_kind: String,
	hunting_skill: int,
	stealth_sim: StealthSim,
	volume: VoxelVolume = null
) -> Dictionary:
	if slot < 0:
		return {ok = false, error = "invalid_slot"}
	if not wildlife_by_id.has(entity_id):
		return {ok = false, error = "unknown_wildlife:%d" % entity_id}
	if not WEAPON_PROFILES.has(weapon_kind):
		return {ok = false, error = "unknown_weapon:%s" % weapon_kind}
	if stealth_sim == null or stealth_sim.get_actor_slot(slot).is_empty():
		return {ok = false, error = "unregistered_actor_slot"}

	var w: Dictionary = wildlife_by_id[entity_id]
	var st := String(w.state)
	if st == "fled":
		return {ok = false, error = "target_fled"}
	if st == "downed" or st == "dressed":
		return {ok = false, error = "target_already_downed"}

	var act := stealth_sim.get_actor_slot(slot)
	var apos: Vector3 = act.pos
	var wpos: Vector3 = w.pos
	var wp: Dictionary = WEAPON_PROFILES[weapon_kind]
	var dist := apos.distance_to(wpos)
	if dist > float(wp.max_range_m):
		return {ok = false, error = "out_of_range", dist = dist, max_range = float(wp.max_range_m)}

	var los := stealth_sim.has_voxel_los(volume, apos + Vector3(0, 1.1, 0), wpos + Vector3(0, 0.9, 0))
	if not bool(los.clear):
		return {ok = false, error = "line_of_sight_blocked"}

	stealth_sim.emit_sound(slot, apos, float(wp.noise_radius_m), float(wp.noise_loudness), "hunt_" + weapon_kind, volume)

	var clean_stalk := (st == "grazing" and String(act.posture) == "crouch")
	var cl_skill := clampi(hunting_skill, 0, 100)
	var dmg := float(wp.base_dmg) * (1.0 + float(cl_skill) * 0.006) * (float(wp.stealth_mult) if clean_stalk else 1.0)
	w["hp"] = maxf(0.0, float(w.hp) - dmg)
	var downed := float(w.hp) <= 0.0
	if downed:
		w["state"] = "downed"
		w["downed_by_slot"] = slot
	else:
		w["state"] = "spooked"
		w["spooked_by_slot"] = slot
		w["last_threat_pos"] = apos
		w["has_threat_pos"] = true
	return {
		ok = true,
		entity_id = entity_id,
		species = String(w.species),
		weapon = weapon_kind,
		clean_stalk = clean_stalk,
		damage = dmg,
		hp_remaining = float(w.hp),
		downed = downed,
		state = String(w.state),
	}


func field_dress(
	slot: int,
	entity_id: int,
	actor_pos: Vector3,
	has_knife: bool = true,
	skill: int = 40,
	hunting_rights_poaching: bool = false
) -> Dictionary:
	if slot < 0 or not _vec3_finite(actor_pos):
		return {ok = false, error = "invalid_actor"}
	if not wildlife_by_id.has(entity_id):
		return {ok = false, error = "unknown_wildlife:%d" % entity_id}
	var w: Dictionary = wildlife_by_id[entity_id]
	var st := String(w.state)
	if st == "dressed":
		return {ok = false, error = "already_dressed"}
	if st != "downed":
		return {ok = false, error = "target_not_downed"}
	if not has_knife:
		return {ok = false, error = "knife_required"}
	if actor_pos.distance_to(w.pos as Vector3) > 3.5:
		return {ok = false, error = "too_far"}

	var prof: Dictionary = GAME_PROFILES[String(w.species)]
	var cl_skill := clampi(skill, 0, 100)
	var bonus := 1 if cl_skill >= 60 else 0
	var drops: Array[Dictionary] = []

	var meat_id := "fish.lean" if String(w.species) == "blind_fish" else "meat.game"
	drops.append({
		item_id = meat_id,
		qty = int(prof.meat_qty) + bonus,
		verified_repo_id = (data != null and data.has_ingredient(meat_id)),
		kind = "ingredient",
	})
	drops.append({
		item_id = "fat.animal",
		qty = int(prof.fat_qty),
		verified_repo_id = (data != null and data.has_ingredient("fat.animal")),
		kind = "ingredient",
	})
	var hide_id := String(prof.hide_id)
	if hide_id != "":
		drops.append({
			item_id = hide_id,
			qty = 1,
			verified_repo_id = (data != null and data.has_material(hide_id)),
			kind = "material",
		})
	drops.append({
		item_id = "mon.bone",
		qty = int(prof.bone_qty),
		verified_repo_id = (data != null and data.has_material("mon.bone")),
		kind = "material",
	})

	w["state"] = "dressed"
	w["dressed_by_slot"] = slot
	return {
		ok = true,
		entity_id = entity_id,
		species = String(w.species),
		drops = drops,
		poaching_deed = hunting_rights_poaching,
	}


# ==============================================================================
# THE OPEN COUNTRY'S HERDS (BeastHunt)
# ==============================================================================

## A beast of the herds has fallen at `at`. Returns the carcass's id.
func beast_down(key: String, at: Vector3, row: Dictionary) -> int:
	var today := int(row.get("day", 0))
	tidy(today)
	_down_seq += 1
	down[_down_seq] = {"key": key, "kind": String(row.get("kind", "")), "game": String(row.get("game", "")), "creature": String(row.get("creature", "")), "pos": at,
		"yaw": float(row.get("yaw", 0.0)), "s": float(row.get("s", 1.0)), "wounds": maxi(1, int(row.get("wounds", 1))), "burnt": bool(row.get("burnt", false)),
		"slot": int(row.get("slot", 0)), "day": today, "dressed": false, "alive": bool(row.get("alive", false))}
	fallen[key] = today
	var land := String(row.get("land", ""))
	hunted[land] = [hunted_now(land, today) + 1.0, today]
	while down.size() > DOWN_MAX:
		down.erase(down.keys()[0])
	return _down_seq


## What the land still remembers of its dead.
func hunted_now(land: String, today: int) -> float:
	var h: Array = hunted.get(land, [])
	return maxf(0.0, float(h[0]) - float(maxi(0, today - int(h[1]))) / HEAL_DAYS) if h.size() == 2 else 0.0


func is_fallen(key: String, today: int) -> bool:
	return fallen.has(key) and today - int(fallen[key]) < REGROW_DAYS


## Lets go of what time has mended.
func tidy(today: int) -> void:
	for id: int in down.keys():
		if today - int(down[id].day) >= (1 if bool(down[id].dressed) or bool(down[id].get("alive", false)) else LIES_DAYS):
			if bool(down[id].get("alive", false)):
				fallen.erase(down[id].key)       # nobody came for it: it has worked itself free
			down.erase(id)
	for k: String in fallen.keys():
		if today - int(fallen[k]) >= REGROW_DAYS:
			fallen.erase(k)
	for l: String in hunted.keys():
		if hunted_now(l, today) <= 0.0:
			hunted.erase(l)


## Dresses a carcass. A beast killed at one stroke gives everything; every wound more costs meat, the third the hide, and
## fire the hide at once. One half grown gives half.
func dress_down(id: int, slot: int, actor_pos: Vector3) -> Dictionary:
	if slot < 0 or not down.has(id) or not _vec3_finite(actor_pos):
		return {ok = false, error = "unknown_carcass:%d" % id}
	var r: Dictionary = down[id]
	if bool(r.dressed):
		return {ok = false, error = "already_dressed"}
	if Vector2(actor_pos.x, actor_pos.z).distance_to(Vector2((r.pos as Vector3).x, (r.pos as Vector3).z)) > 3.5:
		return {ok = false, error = "too_far"}
	var prof: Dictionary = GAME_PROFILES.get(String(r.game), {})
	if prof.is_empty():
		return {ok = false, error = "no_game"}
	if bool(r.get("alive", false)):
		down.erase(id)                       # it goes along, alive
		return {ok = true, id = id, kind = String(r.kind), drops = [{item_id = "live.catch", qty = 1}], hide = "none", clean = true, alive = true}
	var part := 0.5 if float(r.s) < 0.7 else 1.0
	var over := int(r.wounds) - 1
	var hide := "burnt" if bool(r.burnt) else ("torn" if over >= 2 else "whole")
	var drops: Array[Dictionary] = []
	for row: Array in [[String(prof.get("meat_id", "meat.game")), maxi(1, int(ceilf(float(prof.meat_qty) * part)) - over)], ["fat.animal", int(float(prof.fat_qty) * part)],
			[String(prof.hide_id), 1 if hide == "whole" else 0], ["mon.bone", int(float(prof.bone_qty) * part)]]:
		if String(row[0]) != "" and int(row[1]) > 0:
			drops.append({item_id = String(row[0]), qty = int(row[1])})
	r["dressed"] = true
	return {ok = true, id = id, kind = String(r.kind), drops = drops, hide = hide if String(prof.hide_id) != "" else "none", clean = over == 0 and not bool(r.burnt)}


func _down_out() -> Dictionary:
	var out := {}
	for id: int in down:
		var r: Dictionary = (down[id] as Dictionary).duplicate()
		var p: Vector3 = r.pos
		r["pos"] = [p.x, p.y, p.z]
		r.erase("seen")
		out[str(id)] = r
	return out


## Reads the three back, one bad row at a time left out: a carcass is not worth a save that will not load.
func _hunt_in(src: Dictionary) -> void:
	var d_v: Variant = src.get("down", {})
	for k: Variant in ((d_v as Dictionary) if d_v is Dictionary else {}):
		var r_v: Variant = (d_v as Dictionary)[k]
		if not String(k).is_valid_int() or not r_v is Dictionary:
			continue
		var r: Dictionary = r_v
		var pv := _parse_vec3(r.get("pos", null))
		var day_p := SgData.as_int(r.get("day", 0))
		var yaw_p := SgData.as_float(r.get("yaw", 0.0))
		var s_p := SgData.as_float(r.get("s", 1.0))
		var w_p := SgData.as_int(r.get("wounds", 1))
		var sl_p := SgData.as_int(r.get("slot", 0))
		if not (bool(pv.ok) and bool(day_p.ok) and bool(yaw_p.ok) and bool(s_p.ok) and bool(w_p.ok) and bool(sl_p.ok)) or not GAME_PROFILES.has(String(r.get("game", ""))):
			continue
		var id := String(k).to_int()
		down[id] = {"key": String(r.get("key", "")), "kind": String(r.get("kind", "")), "game": String(r.get("game", "")), "creature": String(r.get("creature", "")),
			"pos": pv.value, "yaw": float(yaw_p.value), "s": clampf(float(s_p.value), 0.1, 3.0), "wounds": maxi(1, int(w_p.value)), "burnt": bool(r.get("burnt", false)),
			"slot": maxi(0, int(sl_p.value)), "day": int(day_p.value), "dressed": bool(r.get("dressed", false)), "alive": bool(r.get("alive", false)), "seen": true}
		_down_seq = maxi(_down_seq, id)
	var f_v: Variant = src.get("fallen", {})
	for k: Variant in ((f_v as Dictionary) if f_v is Dictionary else {}):
		var fp := SgData.as_int((f_v as Dictionary)[k])
		if bool(fp.ok):
			fallen[String(k)] = int(fp.value)
	var h_v: Variant = src.get("hunted", {})
	for k: Variant in ((h_v as Dictionary) if h_v is Dictionary else {}):
		var row: Variant = (h_v as Dictionary)[k]
		if row is Array and (row as Array).size() == 2:
			var np := SgData.as_float((row as Array)[0])
			var hp := SgData.as_int((row as Array)[1])
			if bool(np.ok) and bool(hp.ok):
				hunted[String(k)] = [maxf(0.0, float(np.value)), int(hp.value)]


func advance_ticks(delta_ticks: int) -> void:
	if delta_ticks <= 0:
		return
	current_tick += delta_ticks
	for nid: Variant in forage_nodes_by_id.keys():
		_sync_node_regrowth(forage_nodes_by_id[nid] as Dictionary)


# ==============================================================================
# SERIALIZATION (`GATH` shared + per-slot & full `to_save_dict` / `from_save_dict`)
# ==============================================================================

func to_shared_save_dict() -> Dictionary:
	var fn_out: Dictionary = {}
	var fkeys: Array = forage_nodes_by_id.keys()
	fkeys.sort()
	for k: Variant in fkeys:
		var n: Dictionary = forage_nodes_by_id[k]
		var p: Vector3 = n.pos
		fn_out[str(k)] = {
			node_id = int(n.node_id),
			biome = String(n.biome),
			pos = [p.x, p.y, p.z],
			ingredient_id = String(n.ingredient_id),
			category = String(n.category),
			charges = int(n.charges),
			max_charges = int(n.max_charges),
			regrow_ticks = int(n.regrow_ticks),
			depleted_at_tick = int(n.depleted_at_tick),
			regrow_at_tick = int(n.regrow_at_tick),
			state = String(n.state),
		}

	var wl_out: Dictionary = {}
	var wkeys: Array = wildlife_by_id.keys()
	wkeys.sort()
	for k: Variant in wkeys:
		var w: Dictionary = wildlife_by_id[k]
		var p: Vector3 = w.pos
		var f: Vector3 = w.facing
		var aw_out: Dictionary = {}
		var akeys: Array = (w.awareness_by_slot as Dictionary).keys()
		akeys.sort()
		for ak: Variant in akeys:
			aw_out[str(ak)] = float((w.awareness_by_slot as Dictionary)[ak])
		var ltp: Vector3 = w.get("last_threat_pos", Vector3.ZERO)
		wl_out[str(k)] = {
			entity_id = int(w.entity_id),
			species = String(w.species),
			biome = String(w.biome),
			pos = [p.x, p.y, p.z],
			facing = [f.x, f.y, f.z],
			hp = float(w.hp),
			max_hp = float(w.max_hp),
			state = String(w.state),
			awareness_by_slot = aw_out,
			spooked_by_slot = int(w.spooked_by_slot),
			downed_by_slot = int(w.downed_by_slot),
			dressed_by_slot = int(w.dressed_by_slot),
			last_threat_pos = [ltp.x, ltp.y, ltp.z],
			has_threat_pos = bool(w.get("has_threat_pos", false)),
			tracks_persist_ticks = int(w.tracks_persist_ticks),
		}

	var tr_out: Array[Dictionary] = []
	for t: Dictionary in tracks:
		var tp: Vector3 = t.pos
		var td: Vector3 = t.dir
		tr_out.append({
			track_id = int(t.track_id),
			entity_id = int(t.entity_id),
			species = String(t.species),
			pos = [tp.x, tp.y, tp.z],
			dir = [td.x, td.y, td.z],
			created_tick = int(t.created_tick),
			expires_tick = int(t.expires_tick),
		})

	return {
		schema_version = SCHEMA_VERSION,
		world_seed = world_seed,
		current_tick = current_tick,
		season = season,
		wind_dir = [wind_dir.x, wind_dir.y, wind_dir.z],
		track_seq = _track_seq,
		forage_nodes_by_id = fn_out,
		wildlife_by_id = wl_out,
		tracks = tr_out,
		down = _down_out(),
		fallen = fallen.duplicate(),
		hunted = hunted.duplicate(true),
	}


func to_slot_save_dict(slot: int) -> Dictionary:
	var insp: Array = (inspected_tracks_by_slot.get(slot, []) as Array).duplicate()
	return {
		inspected_tracks = insp,
		op_serial = int(op_serial_by_slot.get(slot, 0)),
	}


func from_slot_save_dict(slot: int, d: Dictionary) -> Dictionary:
	if slot < 0:
		return {ok = false, error = "invalid_slot"}
	var raw_a: Variant = d.get("inspected_tracks", [])
	if not (raw_a is Array):
		return {ok = false, error = "invalid_inspected_list"}
	var arr: Array = []
	for x: Variant in (raw_a as Array):
		var xp := SgData.as_int(x)
		if not bool(xp.ok):
			return {ok = false, error = "invalid_inspected_id"}
		arr.append(int(xp.value))
	var ser_p := SgData.as_int(d.get("op_serial", 0))
	if not bool(ser_p.ok) or int(ser_p.value) < 0:
		return {ok = false, error = "invalid_serial_value"}
	if not arr.is_empty():
		inspected_tracks_by_slot[slot] = arr
	else:
		inspected_tracks_by_slot.erase(slot)
	if int(ser_p.value) > 0:
		op_serial_by_slot[slot] = int(ser_p.value)
	else:
		op_serial_by_slot.erase(slot)
	return {ok = true, error = ""}


func to_save_dict() -> Dictionary:
	var out := to_shared_save_dict()
	var insp_out: Dictionary = {}
	var ikeys: Array = inspected_tracks_by_slot.keys()
	ikeys.sort()
	for k: Variant in ikeys:
		insp_out[str(k)] = (inspected_tracks_by_slot[k] as Array).duplicate()

	var ser_out: Dictionary = {}
	var skeys: Array = op_serial_by_slot.keys()
	skeys.sort()
	for k: Variant in skeys:
		ser_out[str(k)] = int(op_serial_by_slot[k])

	out["inspected_tracks_by_slot"] = insp_out
	out["op_serial_by_slot"] = ser_out
	return out


func to_dict() -> Dictionary:
	return to_save_dict()


func state_hash() -> int:
	return SgData.hash64_variant(to_save_dict())


static func _parse_vec3(v: Variant) -> Dictionary:
	if v is Array and (v as Array).size() == 3:
		var a: Array = v
		if (a[0] is int or a[0] is float) and (a[1] is int or a[1] is float) and (a[2] is int or a[2] is float) and not (a[0] is bool) and not (a[1] is bool) and not (a[2] is bool):
			var out := Vector3(float(a[0]), float(a[1]), float(a[2]))
			if _vec3_finite(out):
				return {ok = true, value = out}
	return {ok = false, value = Vector3.ZERO}


func from_shared_save_dict(d: Dictionary) -> Dictionary:
	var res := ForageHunt.from_dict(d, data)
	if not bool(res.get("ok", false)) or res.get("kernel", null) == null:
		return {ok = false, error = String(res.get("error", "invalid_forage_shared"))}
	var other: ForageHunt = res["kernel"]
	world_seed = other.world_seed
	current_tick = other.current_tick
	season = other.season
	wind_dir = other.wind_dir
	_track_seq = other._track_seq
	forage_nodes_by_id = other.forage_nodes_by_id
	wildlife_by_id = other.wildlife_by_id
	tracks = other.tracks
	down = other.down
	fallen = other.fallen
	hunted = other.hunted
	_down_seq = other._down_seq
	inspected_tracks_by_slot.clear()
	op_serial_by_slot.clear()
	return {ok = true, error = ""}


func from_save_dict(d: Dictionary) -> void:
	var res := ForageHunt.from_dict(d, data)
	if not bool(res.get("ok", false)) or res.get("kernel", null) == null:
		return
	var other: ForageHunt = res["kernel"]
	world_seed = other.world_seed
	current_tick = other.current_tick
	season = other.season
	wind_dir = other.wind_dir
	_track_seq = other._track_seq
	forage_nodes_by_id = other.forage_nodes_by_id
	wildlife_by_id = other.wildlife_by_id
	tracks = other.tracks
	down = other.down
	fallen = other.fallen
	hunted = other.hunted
	_down_seq = other._down_seq
	inspected_tracks_by_slot = other.inspected_tracks_by_slot
	op_serial_by_slot = other.op_serial_by_slot


static func from_dict(d: Variant, p_data: SgData) -> Dictionary:
	if not (d is Dictionary):
		return {ok = false, error = "forage_hunt_not_dict", kernel = null}
	var src: Dictionary = d
	var seed_p := SgData.as_int(src.get("world_seed", 1337))
	if not bool(seed_p.ok):
		return {ok = false, error = "invalid_world_seed", kernel = null}
	var season_p := SgData.as_string(src.get("season", "autumn"))
	if not bool(season_p.ok) or not SEASON_FORAGE_MOD.has(String(season_p.value)):
		return {ok = false, error = "invalid_season", kernel = null}
	var tick_p := SgData.as_int(src.get("current_tick", 0))
	if not bool(tick_p.ok) or int(tick_p.value) < 0:
		return {ok = false, error = "invalid_current_tick", kernel = null}
	var tseq_p := SgData.as_int(src.get("track_seq", 0))
	if not bool(tseq_p.ok) or int(tseq_p.value) < 0:
		return {ok = false, error = "invalid_track_seq", kernel = null}

	var fh := ForageHunt.new(p_data, int(seed_p.value), String(season_p.value))
	fh.current_tick = int(tick_p.value)
	fh._track_seq = int(tseq_p.value)
	var wv := _parse_vec3(src.get("wind_dir", [1.0, 0.0, 0.0]))
	if not bool(wv.ok) or not fh.set_wind_dir(wv.value):
		return {ok = false, error = "invalid_wind_dir", kernel = null}
	var wexact := Vector3((wv.value as Vector3).x, 0.0, (wv.value as Vector3).z)
	if wexact.length_squared() >= 1e-6:
		fh.wind_dir = wexact

	var fn_map: Variant = src.get("forage_nodes_by_id", {})
	if not (fn_map is Dictionary):
		return {ok = false, error = "invalid_forage_nodes", kernel = null}
	for nk: Variant in (fn_map as Dictionary).keys():
		if not String(nk).is_valid_int() or String(nk).to_int() < 0:
			return {ok = false, error = "invalid_forage_node_key", kernel = null}
		var nv: Variant = (fn_map as Dictionary)[nk]
		if not (nv is Dictionary):
			return {ok = false, error = "invalid_forage_node_row", kernel = null}
		var nd: Dictionary = nv
		var pv := _parse_vec3(nd.get("pos", null))
		if not bool(pv.ok):
			return {ok = false, error = "invalid_forage_node_pos", kernel = null}
		var biome_p := SgData.as_string(nd.get("biome", ""))
		var ing_p := SgData.as_string(nd.get("ingredient_id", ""))
		var cat_p := SgData.as_string(nd.get("category", "herb"))
		var st_p := SgData.as_string(nd.get("state", "ready"))
		if not (bool(biome_p.ok) and bool(ing_p.ok) and bool(cat_p.ok) and bool(st_p.ok)):
			return {ok = false, error = "invalid_forage_node_strings", kernel = null}
		var biome := String(biome_p.value)
		var ing := String(ing_p.value)
		var nstate := String(st_p.value)
		if not VALID_FORAGE_STATES.has(nstate):
			return {ok = false, error = "invalid_forage_node_state", kernel = null}
		if p_data != null and (not p_data.has_biome(biome) or not p_data.has_ingredient(ing)):
			return {ok = false, error = "unknown_biome_or_ingredient", kernel = null}
		var ch_p := SgData.as_int(nd.get("charges", 0))
		var mc_p := SgData.as_int(nd.get("max_charges", 1))
		var rt_p := SgData.as_int(nd.get("regrow_ticks", 120))
		var dep_p := SgData.as_int(nd.get("depleted_at_tick", -1))
		var reg_p := SgData.as_int(nd.get("regrow_at_tick", -1))
		if not (bool(ch_p.ok) and bool(mc_p.ok) and bool(rt_p.ok) and bool(dep_p.ok) and bool(reg_p.ok)):
			return {ok = false, error = "invalid_forage_node_ints", kernel = null}
		if int(ch_p.value) < 0 or int(mc_p.value) < 1 or int(rt_p.value) < 1:
			return {ok = false, error = "invalid_forage_node_range", kernel = null}
		fh.forage_nodes_by_id[String(nk).to_int()] = {
			node_id = String(nk).to_int(),
			biome = biome,
			pos = pv.value,
			ingredient_id = ing,
			category = String(cat_p.value),
			charges = int(ch_p.value),
			max_charges = int(mc_p.value),
			regrow_ticks = int(rt_p.value),
			depleted_at_tick = int(dep_p.value),
			regrow_at_tick = int(reg_p.value),
			state = nstate,
		}

	var wl_map: Variant = src.get("wildlife_by_id", {})
	if not (wl_map is Dictionary):
		return {ok = false, error = "invalid_wildlife_map", kernel = null}
	for wk: Variant in (wl_map as Dictionary).keys():
		if not String(wk).is_valid_int() or String(wk).to_int() < 0:
			return {ok = false, error = "invalid_wildlife_key", kernel = null}
		var wval: Variant = (wl_map as Dictionary)[wk]
		if not (wval is Dictionary):
			return {ok = false, error = "invalid_wildlife_row", kernel = null}
		var wd: Dictionary = wval
		var pv := _parse_vec3(wd.get("pos", null))
		var fv := _parse_vec3(wd.get("facing", [1.0, 0.0, 0.0]))
		var ltp := _parse_vec3(wd.get("last_threat_pos", [0.0, 0.0, 0.0]))
		if not bool(pv.ok) or not bool(fv.ok) or not bool(ltp.ok):
			return {ok = false, error = "invalid_wildlife_vec", kernel = null}
		var sp_p := SgData.as_string(wd.get("species", ""))
		var wb_p := SgData.as_string(wd.get("biome", "mixed_forest"))
		var wst_p := SgData.as_string(wd.get("state", "grazing"))
		var htp_p := SgData.as_bool(wd.get("has_threat_pos", false))
		if not (bool(sp_p.ok) and bool(wb_p.ok) and bool(wst_p.ok) and bool(htp_p.ok)):
			return {ok = false, error = "invalid_wildlife_types", kernel = null}
		var sp := String(sp_p.value)
		var wbiome := String(wb_p.value)
		var wstate := String(wst_p.value)
		if not GAME_PROFILES.has(sp):
			return {ok = false, error = "unknown_wildlife_species", kernel = null}
		if not VALID_WILDLIFE_STATES.has(wstate):
			return {ok = false, error = "invalid_wildlife_state", kernel = null}
		if p_data != null and not p_data.has_biome(wbiome):
			return {ok = false, error = "unknown_wildlife_biome", kernel = null}
		var hp_p := SgData.as_float(wd.get("hp", 30.0))
		var mhp_p := SgData.as_float(wd.get("max_hp", 30.0))
		if not bool(hp_p.ok) or not bool(mhp_p.ok) or float(hp_p.value) < 0.0 or float(mhp_p.value) < 1.0:
			return {ok = false, error = "invalid_wildlife_hp", kernel = null}
		var spk_p := SgData.as_int(wd.get("spooked_by_slot", -1))
		var dwn_p := SgData.as_int(wd.get("downed_by_slot", -1))
		var drs_p := SgData.as_int(wd.get("dressed_by_slot", -1))
		var tpt_p := SgData.as_int(wd.get("tracks_persist_ticks", 240))
		if not (bool(spk_p.ok) and bool(dwn_p.ok) and bool(drs_p.ok) and bool(tpt_p.ok)):
			return {ok = false, error = "invalid_wildlife_ints", kernel = null}
		if int(spk_p.value) < -1 or int(dwn_p.value) < -1 or int(drs_p.value) < -1 or int(tpt_p.value) < 1:
			return {ok = false, error = "invalid_wildlife_int_range", kernel = null}
		var aw_in: Variant = wd.get("awareness_by_slot", {})
		if not (aw_in is Dictionary):
			return {ok = false, error = "invalid_wildlife_awareness_map", kernel = null}
		var aw_out: Dictionary = {}
		for ak: Variant in (aw_in as Dictionary).keys():
			if not String(ak).is_valid_int() or String(ak).to_int() < 0:
				return {ok = false, error = "invalid_wildlife_slot", kernel = null}
			var awp := SgData.as_float((aw_in as Dictionary)[ak])
			if not bool(awp.ok):
				return {ok = false, error = "nan_wildlife_awareness", kernel = null}
			aw_out[String(ak).to_int()] = clampf(float(awp.value), 0.0, 1.0)
		fh.wildlife_by_id[String(wk).to_int()] = {
			entity_id = String(wk).to_int(),
			species = sp,
			biome = wbiome,
			pos = pv.value,
			facing = fv.value,
			hp = float(hp_p.value),
			max_hp = float(mhp_p.value),
			state = wstate,
			awareness_by_slot = aw_out,
			spooked_by_slot = int(spk_p.value),
			downed_by_slot = int(dwn_p.value),
			dressed_by_slot = int(drs_p.value),
			last_threat_pos = ltp.value,
			has_threat_pos = bool(htp_p.value),
			tracks_persist_ticks = int(tpt_p.value),
		}

	var tr_arr: Variant = src.get("tracks", [])
	if not (tr_arr is Array):
		return {ok = false, error = "invalid_tracks_list", kernel = null}
	for tv: Variant in (tr_arr as Array):
		if not (tv is Dictionary):
			return {ok = false, error = "invalid_track_row", kernel = null}
		var td: Dictionary = tv
		var tp := _parse_vec3(td.get("pos", null))
		var tdir := _parse_vec3(td.get("dir", [1.0, 0.0, 0.0]))
		if not bool(tp.ok) or not bool(tdir.ok):
			return {ok = false, error = "invalid_track_vec", kernel = null}
		var tid_p := SgData.as_int(td.get("track_id", 0))
		var eid_p := SgData.as_int(td.get("entity_id", 0))
		var ct_p := SgData.as_int(td.get("created_tick", 0))
		var et_p := SgData.as_int(td.get("expires_tick", 0))
		var tsp_p := SgData.as_string(td.get("species", ""))
		if not (bool(tid_p.ok) and bool(eid_p.ok) and bool(ct_p.ok) and bool(et_p.ok) and bool(tsp_p.ok)):
			return {ok = false, error = "invalid_track_fields", kernel = null}
		if int(ct_p.value) < 0 or int(et_p.value) < 0:
			return {ok = false, error = "invalid_track_ticks", kernel = null}
		fh.tracks.append({
			track_id = int(tid_p.value),
			entity_id = int(eid_p.value),
			species = String(tsp_p.value),
			pos = tp.value,
			dir = tdir.value,
			created_tick = int(ct_p.value),
			expires_tick = int(et_p.value),
		})

	var insp_map: Variant = src.get("inspected_tracks_by_slot", {})
	if not (insp_map is Dictionary):
		return {ok = false, error = "invalid_inspected_map", kernel = null}
	for ik: Variant in (insp_map as Dictionary).keys():
		if not String(ik).is_valid_int() or String(ik).to_int() < 0:
			return {ok = false, error = "invalid_inspected_slot", kernel = null}
		var raw_a: Variant = (insp_map as Dictionary)[ik]
		if not (raw_a is Array):
			return {ok = false, error = "invalid_inspected_list", kernel = null}
		var arr: Array = []
		for x: Variant in (raw_a as Array):
			var xp := SgData.as_int(x)
			if not bool(xp.ok):
				return {ok = false, error = "invalid_inspected_id", kernel = null}
			arr.append(int(xp.value))
		fh.inspected_tracks_by_slot[String(ik).to_int()] = arr

	var ser_map: Variant = src.get("op_serial_by_slot", {})
	if not (ser_map is Dictionary):
		return {ok = false, error = "invalid_serial_map", kernel = null}
	for sk: Variant in (ser_map as Dictionary).keys():
		if not String(sk).is_valid_int() or String(sk).to_int() < 0:
			return {ok = false, error = "invalid_serial_slot", kernel = null}
		var sv_p := SgData.as_int((ser_map as Dictionary)[sk])
		if not bool(sv_p.ok) or int(sv_p.value) < 0:
			return {ok = false, error = "invalid_serial_value", kernel = null}
		fh.op_serial_by_slot[String(sk).to_int()] = int(sv_p.value)

	fh._hunt_in(src)
	return {ok = true, error = "", kernel = fh}
