class_name HorseTerrain
extends RefCounted
## What a horse needs to know about the ground (lane prod-mount): its height, the water over it and whether it is a
## road bed. The valley's version reads ValleyWorld (bridge decks included); tests subclass it with made-up ground.

var world: Object = null


func _init(p_world: Object = null) -> void:
	world = p_world


## Walkable ground height at (x, z) in metres.
func ground_y(x: float, z: float) -> float:
	if world != null and world.has_method(&"stand_y_at"):
		return float(world.call(&"stand_y_at", x, z))          # (ice bears her too: cloud SK magic)
	if world != null and world.has_method(&"ground_y_at"):
		return float(world.call(&"ground_y_at", x, z))
	return 0.0


## The water surface over `p`, or -INF where there is none.
func water_y(p: Vector3) -> float:
	if world != null and world.has_method(&"query_water_y"):
		return float(world.call(&"query_water_y", p))
	return -INF


## lane DG: true where hands have dug the ground away: she gets out over a ledge there, as out of water.
func dug(x: float, z: float) -> bool:
	var e: Variant = world.get(&"earth") if world != null else null
	return e is ValleyEarth and is_instance_valid(e) and (e as ValleyEarth).dug_depth(x, z) > 0.2


## True on a road bed (VoxelTerrainField.road_edge_at <= 0: inside the road's edge).
func on_road(x: float, z: float) -> bool:
	if world == null:
		return false
	if world.has_method(&"road_edge_at"):            # ValleyWorld: the field of the page under (x, z)
		return float(world.call(&"road_edge_at", x, z)) <= 0.0
	var ls: Variant = world.get(&"landscape")
	if ls == null:
		return false
	var f: Variant = (ls as Object).get(&"voxel_field")
	if f == null:
		return false
	return float((f as Object).call(&"road_edge_at", x, z)) <= 0.0


## Inside the playable ground (a horse never leaves the valley's basin).
func inside(x: float, z: float) -> bool:
	if world == null:
		return true
	var b: Variant = world.get(&"world_bounds")
	return not (b is Rect2) or (b as Rect2).grow(-2.0).has_point(Vector2(x, z))
