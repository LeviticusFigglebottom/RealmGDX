class_name DungeonLairReactor
extends SimReactor
## WS8: the MatterSim arena of a dungeon lair (a spider's web hollow, a goblin warren's bedding).
##
## Same arena and monster operations as SimReactor; only sense_environment is leaner, because MonsterAI calls it
## for every body and quarry each time it senses the lair. SimReactor probes every non-air cell for its burning
## flag (a Dictionary per call: most of the cost, mostly on the stone floor). MatterSim sets that flag only on a
## fuel material or on a solid soaked in a fuel liquid; a lair arena holds no fuel liquid (straw, silk, wood and
## the torch's embers only), so probing just the fuel cells returns the same answer for a third of the cost.

var _fuel_ids: Dictionary = {}
var _count_ids: Dictionary = {}


func create_arena(size := Vector3i(48, 24, 48), vox_s := 1.0 / 16.0, ambient_c := 20.0) -> Dictionary:
	var res := super.create_arena(size, vox_s, ambient_c)
	_fuel_ids.clear()
	for nm: String in mat_defs:
		if float((mat_defs[nm] as Dictionary).get("fuel", 0.0)) > 0.0:
			_fuel_ids[mid(nm)] = true
	return res


func sense_environment(center: Vector3, radius: float = 8.0) -> Dictionary:
	var counts := {
		"mon_web": 0, "thatch": 0, "wood": 0, "lamp_oil": 0,
		"fire": 0, "smoke": 0, "ash": 0, "char": 0,
		"sanctified_water": 0, "sanctity_motes": 0, "mon_gravebone": 0, "mon_ectoplasm": 0,
	}
	if sim == null or not center.is_finite() or not is_finite(radius) or radius <= 0.0:
		return super.sense_environment(center, radius)
	var lo := Vector3i(maxi(0, floori(center.x - radius)), maxi(0, floori(center.y - radius)), maxi(0, floori(center.z - radius)))
	var hi := Vector3i(mini(arena_size.x - 1, ceili(center.x + radius)), mini(arena_size.y - 1, ceili(center.y + radius)),
			mini(arena_size.z - 1, ceili(center.z + radius)))
	if lo.x > hi.x or lo.y > hi.y or lo.z > hi.z:
		return super.sense_environment(center, radius)
	if _count_ids.is_empty():
		for k: String in counts:
			var m := mid(k)
			if m > 0:
				_count_ids[m] = k
	var s := sim.sample(center, radius)
	var hottest := float(s.get("hottest", ambient_temp_c))
	if not is_finite(hottest) or hottest < -1e6 or hottest > 1e6:
		hottest = ambient_temp_c
	var coldest := float(s.get("coldest", ambient_temp_c))
	if not is_finite(coldest) or coldest < -1e6 or coldest > 1e6:
		coldest = ambient_temp_c
	var burning_solids := 0
	var c := Vector3i.ZERO
	for y in range(lo.y, hi.y + 1):
		c.y = y
		for z in range(lo.z, hi.z + 1):
			c.z = z
			for x in range(lo.x, hi.x + 1):
				c.x = x
				var m := sim.get_cell(c)
				if m == 0:
					continue
				var kn: Variant = _count_ids.get(m)
				if kn != null:
					counts[kn] = int(counts[kn]) + 1
				if _fuel_ids.has(m) and bool(sim.probe(c).get("burning", false)):
					burning_solids += 1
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
		"blame_histogram": sim.blame_histogram(lo, hi),
	}
