class_name HorseTerrain
extends RefCounted
## What a horse needs to know about the ground (lane prod-mount): its height, the water over it and whether it is a
## road bed. The valley's version reads ValleyWorld (bridge decks included); tests subclass it with made-up ground.

var world: Object = null:
	set(v):
		world = v
		_valley = v as ValleyWorld
var _valley: ValleyWorld = null      # `world`, when it is the valley: asked by its own type, without looking for each question
var _vw: ValleyWorld = null           # `world`, when it is the valley: asked directly


func _init(p_world: Object = null) -> void:
	world = p_world
	_vw = p_world as ValleyWorld


## Walkable ground height at (x, z) in metres.
func ground_y(x: float, z: float) -> float:
	if is_instance_valid(_valley):
		return _valley.stand_y_at(x, z)          # (ice bears her too: cloud SK magic)
	if _vw != null:
		return _vw.stand_y_at(x, z)
	if world != null and world.has_method(&"stand_y_at"):
		return float(world.call(&"stand_y_at", x, z))          # (ice bears her too: cloud SK magic)
	if world != null and world.has_method(&"ground_y_at"):
		return float(world.call(&"ground_y_at", x, z))
	return 0.0


## The water surface over `p`, or -INF where there is none.
func water_y(p: Vector3) -> float:
	if is_instance_valid(_valley):
		return _valley.query_water_y(p)
	if _vw != null:
		return _vw.query_water_y(p)
	if world != null and world.has_method(&"query_water_y"):
		return float(world.call(&"query_water_y", p))
	return -INF


## How the water runs at `p` (m/s, flat); ZERO where it stands.
func current(p: Vector3) -> Vector3:
	return world.call(&"river_current", p) as Vector3 if world != null and world.has_method(&"river_current") else Vector3.ZERO


## Why a ridden horse will not swim the water at `p`: &"deep" (nothing said for it: she keeps to where she can stand), &"wide"
## or &"flood"; &"" she will.
func swims(p: Vector3) -> StringName:
	return world.call(&"horse_swims", p) as StringName if world != null and world.has_method(&"horse_swims") else &"deep"


## lane DG: true where hands have dug the ground away: she gets out over a ledge there, as out of water.
func dug(x: float, z: float) -> bool:
	if is_instance_valid(_valley):
		return is_instance_valid(_valley.earth) and _valley.earth.dug_depth(x, z) > 0.2
	var e: Variant = world.get(&"earth") if world != null else null
	return e is ValleyEarth and is_instance_valid(e) and (e as ValleyEarth).dug_depth(x, z) > 0.2


## True on a road bed (VoxelTerrainField.road_edge_at <= 0: inside the road's edge).
func on_road(x: float, z: float) -> bool:
	if is_instance_valid(_valley):
		return _valley.road_edge_at(x, z) <= 0.0
	if world == null:
		return false
	if _vw != null:
		return _vw.road_edge_at(x, z) <= 0.0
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
	if is_instance_valid(_valley):
		return _valley.world_bounds.grow(-2.0).has_point(Vector2(x, z))
	if world == null:
		return true
	var b: Variant = world.get(&"world_bounds")
	return not (b is Rect2) or (b as Rect2).grow(-2.0).has_point(Vector2(x, z))
