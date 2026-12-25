class_name CityFire
extends Node3D
## Lane N, a fire in a town of the country while the Chronicle has one there (docs/cloud/n/CITY_LIFE.md): one dwelling house of it
## stands in flames, smoke over it, a light round it. Which house is a function of the town and of the fire's own event, so a
## load finds the same one burning. Only a sight: what a fire costs a town is the Chronicle's, and the houses it has lost stand
## in ruins by SettlementPlanner.ruined_of. At most one node in the world, made when he is near and dropped when the fire is out
## (TownCity). Numbers: data/world/city_day.json "fire".

var house := ""
var bodies := 0          # the flames, for tests


## The house that burns: a dwelling, not of the square's front row where the record says which those are.
static func house_of(rec: Dictionary, event: int) -> Dictionary:
	var homes: Array = (rec.get("buildings", []) as Array).filter(func(b: Dictionary) -> bool: return String(b.get("role", "")) == "home" and String(b.get("mark", "")) == "")
	if homes.is_empty():
		return {}
	return homes[absi(RealmRng.hash_string("cityfire:%s:%d" % [String(rec["id"]), event])) % homes.size()]


static func raise(host: Node, b: Dictionary, ground_y: float) -> CityFire:
	var c := CityDay._r("fire")
	var f := CityFire.new()
	f.name = "CityFire"
	f.house = String(b["id"])
	host.add_child(f)
	var p: Vector2 = b["pos"]
	f.global_position = Vector3(p.x, maxf(ground_y, float(b.get("y", ground_y))), p.y)
	var front := (Vector2(b["door"]) - p).normalized()
	var along := Vector2(-front.y, front.x)
	var eaves := float(c.get("eaves_m", 4.2))
	var out_m := Vector2(b["door"]).distance_to(p)
	# From the ridge, from under the eaves on the street side, and out of the windows beside the door.
	for row: Array in [[0.0, 0.0, eaves + 1.6, 3.4], [1.8, 0.3, eaves + 1.0, 2.8], [-1.9, -0.2, eaves + 1.1, 3.0], [1.4, out_m + 0.1, eaves - 1.6, 1.8], [-1.5, out_m + 0.1, eaves - 1.7, 1.7]]:
		var fl := VoxelFlame.new()
		fl.size = float(row[3])
		fl.cubes = 24
		fl.voxel = 1.0 / 8.0
		var at := along * float(row[0]) + front * float(row[1])
		fl.position = Vector3(at.x, float(row[2]), at.y)
		f.add_child(fl)
		f.bodies += 1
	var l := OmniLight3D.new()
	l.light_color = Color.html(String(c["light"]))
	l.light_energy = 3.2
	l.omni_range = 18.0
	l.shadow_enabled = false
	l.position = Vector3(front.x * (out_m + 1.5), eaves, front.y * (out_m + 1.5))
	f.add_child(l)
	f.add_child(SettlementDress._smoke(PackedVector3Array([Vector3(0, eaves + 2.2, 0), Vector3(along.x * 1.6, eaves + 1.8, along.y * 1.6)])))
	return f
