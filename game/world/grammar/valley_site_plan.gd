extends RefCounted
## Where every voxel-craft thing in the valley stands (docs/VOXEL_WORLD_OVERHAUL_SPEC.md 5): the town's buildings,
## landmark craft, the roadside vignettes the WorldGrammar planner picked, lamp posts and field boundaries. Computed
## once in ValleyLandscapeBuilder.prepare(), before the terrain pads are cut, and read by VoxelOverworld.
##
## A site: {id, kind ("structure" | "prop"), type, pos: Vector2, rot (quarter turns; local +Z is the front), seed,
## radius (pad, m), pad_mat (VoxelTerrainField.Mat or -1), vignette: bool, hooks: Array (planner's), lights: bool}

const Grammar := preload("res://world/grammar/world_grammar.gd")
const F := preload("res://world/grammar/voxel_terrain_field.gd")

## Pad radius (m) and pad ground per vignette type.
const VIGNETTE_PAD := {
	"milestone": [1.0, -1], "junction_signpost": [1.5, -1], "wayside_shrine": [2.0, -1],
	"roadside_well": [2.75, F.Mat.DIRT], "roadside_campfire": [2.75, F.Mat.DIRT], "cart_rest": [4.75, F.Mat.DIRT],
	"beehive_garden": [4.0, -1], "field_corner_scarecrow": [4.25, -1], "woodcutters_camp": [6.5, F.Mat.DIRT],
	"fallen_tree_detour": [3.0, -1], "shepherd_fold": [7.75, -1], "hay_rick_and_wain": [4.0, -1],
	"hunters_lean_to": [3.75, F.Mat.DIRT], "standing_stones_or_fairy_ring": [6.0, -1],
}

var sites: Array[Dictionary] = []
var runs: Array[Dictionary] = []        # field boundaries: {type: wall|hedge|fence, pts: PackedVector2Array (1 m steps)}
var grammar: Grammar


static func quarter(dir: Vector2) -> int:
	# Basis(UP, rot * 90 deg) turns local +Z to (sin, cos): 0 = +Z, 1 = +X, 2 = -Z, 3 = -X.
	if absf(dir.x) > absf(dir.y):
		return 1 if dir.x > 0.0 else 3
	return 0 if dir.y > 0.0 else 2


func compute(landscape: ValleyLandscapeBuilder, world_seed: int, town: bool) -> void:
	grammar = Grammar.plan_for(landscape, world_seed)
	var lm := landscape.landmarks
	var at := func(key: String, fallback: Vector2) -> Vector2:
		if lm.has(key):
			var v: Vector3 = lm[key]
			return Vector2(v.x, v.z)
		return fallback
	if town:
		var tav: Vector2 = at.call("tavern", Vector2(-28, -24))
		_structure("tavern", "tavern", tav, 1, 11, 6.5)
		_structure("smithy", "smithy", at.call("smithy", Vector2(22, 16)), 3, 12, 6.0)
		_structure("granary", "granary", at.call("granary", Vector2(28, -26)), 3, 13, 6.0)
		_structure("market_cross", "market_cross", at.call("market_cross", Vector2(-6, -22)), 0, 14, 4.5, F.Mat.COBBLE)
		_structure("cottage_nw", "cottage", Vector2(-36, 8), 1, 21, 5.0)
		_structure("cottage_n", "cottage", Vector2(-6, -36), 0, 22, 5.0)
		_structure("cottage_ne", "cottage", Vector2(38, -10), 3, 23, 5.0)
		_structure("cottage_s", "cottage", Vector2(-20, 32), 2, 23, 5.0)
		# The cottage beside the Sunken Flagon (shot 08).
		_structure("cottage_flagon", "cottage", tav + Vector2(1.0, 12.5), 1, 22, 4.5)
		_structure("farmstead_barn", "farmstead", at.call("farmland_barn", Vector2(112, 18)), 2, 26, 6.5)
		_structure("watchtower", "watchtower", at.call("watchtower_crag", Vector2(-42, 172)), 0, 31, 5.5, F.Mat.ROCK)
		_prop("village_well", "village_well", at.call("village_well", Vector2(-8.5, 6.5)), 0, 41, 2.75, F.Mat.COBBLE)
		_prop("training_yard", "training_yard", at.call("training_yard", Vector2(34, 16)) + Vector2(2.5, 0.0), 0, 42, 7.0, F.Mat.YARD)
		_prop("stall_a", "market_stall", Vector2(5.0, -27.0), 3, 43, 2.5, F.Mat.COBBLE)
		_prop("stall_b", "market_stall", Vector2(1.5, -17.0), 0, 44, 2.5, F.Mat.COBBLE)
		_prop("stall_c", "market_stall", Vector2(-14.0, -27.5), 1, 45, 2.5, F.Mat.COBBLE)
		_prop("barrels_tavern", "barrels", tav + Vector2(5.5, -5.0), 1, 46, 1.75)
		_prop("bench_square", "bench", Vector2(-5.0, 9.5), 2, 47, 1.25)
		_prop("barrels_smithy", "barrels", Vector2(17.0, 21.5), 0, 49, 1.75)
		_prop("barrels_granary", "barrels", Vector2(22.5, -21.0), 2, 50, 1.75)
		_prop("cart_square", "hay_rick_and_wain", Vector2(9.5, 10.5), 3, 55, 3.5, F.Mat.COBBLE)
		_prop("bench_well", "bench", Vector2(-12.5, 4.0), 1, 56, 1.25)
		_prop("bench_cross", "bench", Vector2(-9.5, -19.0), 1, 48, 1.25)
		_prop("hay_a", "hay_rick_and_wain", Vector2(97.0, 29.0), 0, 51, 4.0)
		_prop("hay_b", "hay_rick_and_wain", Vector2(128.0, 12.0), 1, 52, 4.0)
		var shrine: Vector2 = at.call("wayside_shrine", Vector2(88, -6))
		var near := grammar.sample("east_caravan_highroad", 88.0)
		var sp: Vector2 = near.get("pos", shrine)
		var off := shrine - sp
		if off.length() < 5.0:
			# The landmark point is on the carriageway: the shrine stands on the verge beside it, facing the road.
			var tg: Vector2 = near.get("tangent", Vector2.RIGHT)
			var nrm := Vector2(-tg.y, tg.x)
			shrine = sp + nrm * 6.0
			off = shrine - sp
		_prop("wayside_shrine", "wayside_shrine", shrine, quarter(-off), 53, 2.0, -1, true)
		_prop("standing_stones", "standing_stones_or_fairy_ring", at.call("standing_stones", Vector2(136, 152)), 0, 54, 6.0, -1, true)
		_lamps()
	# Roadside vignettes: exactly the planner's placements (yaw snapped to the voxel grid's quarter turns).
	for pl: Dictionary in grammar.placements:
		var t := String(pl["type"])
		var pad: Array = VIGNETTE_PAD.get(t, [3.0, -1])
		var yaw := float(pl["yaw"])
		sites.append({"id": String(pl["id"]), "kind": "prop", "type": t, "pos": pl["pos"] as Vector2,
			"rot": quarter(Vector2(sin(yaw), cos(yaw))), "seed": int(pl.get("number", 1)) + 100, "radius": float(pad[0]),
			"pad_mat": int(pad[1]), "vignette": true, "placement": pl})
	_boundaries()


func pads() -> Array:
	var out: Array = []
	for s: Dictionary in sites:
		if float(s["radius"]) > 0.0:
			out.append([s["pos"], float(s["radius"]), int(s["pad_mat"])])
	return out


func _structure(id: String, type: String, pos: Vector2, rot: int, sd: int, radius: float, mat := int(F.Mat.YARD)) -> void:
	sites.append({"id": id, "kind": "structure", "type": type, "pos": pos.snapped(Vector2(0.25, 0.25)), "rot": rot, "seed": sd, "radius": radius, "pad_mat": mat, "vignette": false})


func _prop(id: String, type: String, pos: Vector2, rot: int, sd: int, radius: float, mat := -1, vignette := false) -> void:
	sites.append({"id": id, "kind": "prop", "type": type, "pos": pos.snapped(Vector2(0.25, 0.25)), "rot": rot, "seed": sd, "radius": radius, "pad_mat": mat, "vignette": vignette})


func _clear_of_sites(p: Vector2, pad: float) -> bool:
	for s: Dictionary in sites:
		if (s["pos"] as Vector2).distance_to(p) < float(s["radius"]) + pad:
			return false
	return true


## Lamp posts on the town's roads: one every ~17 m within 70 m of the crossroads, alternating sides.
func _lamps() -> void:
	var k := 0
	for rid in grammar.road_ids():
		var hw := 3.5 if grammar.road_class(rid) == "arterial" else 1.6
		var total := grammar.length(rid)
		var s := 9.0
		while s < total:
			var smp := grammar.sample(rid, s)
			var p: Vector2 = smp["pos"]
			if p.length() > 70.0:
				break
			var tg: Vector2 = smp["tangent"]
			var nrm := Vector2(-tg.y, tg.x) * (1.0 if (k % 2) == 0 else -1.0)
			var lp := p + nrm * (hw + 1.0)
			if _clear_of_sites(lp, 1.0):
				_prop("lamp_%d" % k, "lamp_post", lp, quarter(-nrm), 70 + k, 0.0)
			k += 1
			s += 17.0


## Field boundaries along the roads outside the town: drystone walls in farmland, hedges on the lanes, post-and-rail
## by the woods. Runs break for gates every 30 to 45 m and wherever a site or another road is in the way.
func _boundaries() -> void:
	for rid in grammar.road_ids():
		var cls := grammar.road_class(rid)
		var hw := 3.5 if cls == "arterial" else 1.6
		var total := grammar.length(rid)
		for side: int in [-1, 1]:
			var type := "wall" if cls == "arterial" else ("hedge" if cls == "lane" else "fence")
			if cls == "arterial" and side > 0:
				type = "hedge"
			var off := hw + (4.0 if cls == "arterial" else 2.5)
			var cur := PackedVector2Array()
			var s := 0.0
			var gate_at := 34.0 + float((rid.hash() + side * 7) & 7) * 2.0
			var since := 0.0
			while s <= total:
				var smp := grammar.sample(rid, s)
				var p: Vector2 = smp["pos"]
				var tg: Vector2 = smp["tangent"]
				var q := p + Vector2(-tg.y, tg.x) * float(side) * off
				var ok := p.length() > 78.0 and absf(q.x) < 250.0 and absf(q.y) < 250.0 and _clear_of_sites(q, 1.5)
				# Trails only get fences in stretches (every other 60 m), so the woods stay open.
				if cls == "trail" and (int(s / 60.0) + (0 if side > 0 else 1)) % 2 == 0:
					ok = false
				if ok and since > gate_at:
					ok = false
					if since > gate_at + 3.0:
						since = 0.0
				if ok:
					cur.append(q)
				elif cur.size() > 0:
					if cur.size() >= 6:
						runs.append({"type": type, "pts": cur, "road": rid})
					cur = PackedVector2Array()
				since += 1.0
				s += 1.0
			if cur.size() >= 6:
				runs.append({"type": type, "pts": cur, "road": rid})
