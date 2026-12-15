extends RefCounted
## Grows every unique voxel prefab of a site plan on worker threads (each task owns its volume and reads only the
## shared palette). ValleyLandscapeBuilder.prepare() starts it before the terrain is built, so the two share the
## cores; VoxelOverworld waits for it and merges the prefabs into chunks.

const Craft := preload("res://world/grammar/voxel_craft.gd")

var craft: Craft
var keys: Array = []            # "kind|type|seed"
var built: Array = []           # prefab per key (with grow_ms)
var _specs: Array = []
var _grp := -1


static func key_of(site: Dictionary) -> String:
	return "%s|%s|%d" % [site["kind"], site["type"], int(site["seed"])]


func start(sites: Array) -> void:
	craft = Craft.new()
	var uniq := {}
	for st: Dictionary in sites:
		uniq[key_of(st)] = st
	keys = uniq.keys()
	_specs = uniq.values()
	built.resize(keys.size())
	_grp = WorkerThreadPool.add_group_task(_grow, keys.size(), -1, true, "voxel craft")


func _grow(i: int) -> void:
	var st: Dictionary = _specs[i]
	var t0 := Time.get_ticks_msec()
	var pf: Dictionary
	if String(st["kind"]) == "structure":
		pf = craft.build_structure(String(st["type"]), int(st["seed"]))
	else:
		pf = craft.build_prop(String(st["type"]), int(st["seed"]))
	pf["grow_ms"] = Time.get_ticks_msec() - t0
	built[i] = pf


func wait() -> void:
	if _grp >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_grp)
		_grp = -1
