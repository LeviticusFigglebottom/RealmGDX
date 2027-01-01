extends SceneTree
## What is made ahead on a worker is what was made in the frame it was needed (AiVoxelModels.warm, ValleySiegeProps.figure_desc).
##   MA1  every model of voxel_props.json: the worker's mesh is the one made by hand, corner for corner
##   MA2  whoever asks before a model's turn has it at once, and everybody has the same one afterwards
##   MA3  a cache put away while the worker is at it stays empty, and the worker is done with
##   MA4  a serjeant worked out on a worker is the one worked out here
##   MA5  a lair's beasts: not there at the first asking, made on a worker, then in the library and asked for no more
##   MA6  within sixty metres nobody is waited for: a lair's beasts and the serjeant stand there at the first look
##   MAp  PLANTED: a model with one colour a shade off is told from the real one
##   godot --headless --path game --script res://ai/tests/test_made_ahead.gd

const LONGEST_MS := 120000


class Host extends Node3D:
	var player_actor: Node3D = null
	var session: Object = null
	var world: Object = null

var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(good: bool, id: String, what: String) -> void:
	print("%s %s %s" % ["PASS" if good else "FAIL", id, what])
	fails += int(not good)


func _sum(m: ArrayMesh) -> int:
	if m == null:
		return 0
	var parts: Array = [m.get_surface_count(), m.get_aabb()]
	for s in m.get_surface_count():
		parts.append_array([m.surface_get_name(s), m.surface_get_format(s), hash(m.surface_get_arrays(s))])
	return hash(parts)


func _until_warm() -> bool:
	var t := Time.get_ticks_msec()
	while not AiVoxelModels.is_warm() and Time.get_ticks_msec() - t < LONGEST_MS:
		await process_frame
	return AiVoxelModels.is_warm()


func _run() -> void:
	var names := AiVoxelModels.names()
	AiVoxelModels.clear_cache()
	var by_hand := {}
	for n: String in names:
		by_hand[n] = _sum(AiVoxelModels.mesh(n))
	AiVoxelModels.clear_cache()
	AiVoxelModels.warm()
	var last := String(names[-1])
	var early := AiVoxelModels.is_made(last)
	var mine := AiVoxelModels.mesh(last)
	var done: bool = await _until_warm()
	var others: Array = names.filter(func(n: String) -> bool: return not AiVoxelModels.is_made(n) or _sum(AiVoxelModels.mesh(n)) != by_hand[n])
	_ok(done and others.is_empty() and names.size() > 100, "MA1", "%d models made on a worker, %d other than by hand %s" % [names.size(), others.size(), others.slice(0, 4)])
	_ok(not early and mine != null and is_same(mine, AiVoxelModels.mesh(last)), "MA2", "%s asked before its turn (made by then: %s) is everybody's" % [last, early])
	AiVoxelModels.clear_cache()
	AiVoxelModels.warm()
	await process_frame
	AiVoxelModels.clear_cache()
	for i in 20:
		await process_frame
	var stay: Array = names.filter(func(n: String) -> bool: return AiVoxelModels.is_made(n))
	_ok(stay.is_empty() and not AiVoxelModels.is_warm(), "MA3", "%d models left after the cache was put away in the middle" % stay.size())

	CrowdRigFactory.new(false).close()
	var wrong: Array = []
	for who in [7, 38, 1717, 65535 * 31 + 7, 4000]:
		for gear in ["sergeant", "guard"]:
			var out: Array = [{}]
			var task := WorkerThreadPool.add_task(func() -> void: out[0] = ValleySiegeProps.figure_desc(who, gear))
			while not WorkerThreadPool.is_task_completed(task):
				await process_frame
			WorkerThreadPool.wait_for_task_completion(task)
			if _told(out[0]) != _told(ValleySiegeProps.figure_desc(who, gear)):
				wrong.append([who, gear])
	var twins := _told(ValleySiegeProps.figure_desc(7, "sergeant")) == _told(ValleySiegeProps.figure_desc(38, "sergeant"))
	_ok(wrong.is_empty() and not twins, "MA4", "ten serjeants, other on the worker: %s; two of them alike: %s" % [wrong, twins])

	CreatureLibrary.clear_cache()
	var wm := WildMonsters.new()
	wm.visuals = true
	var at_once := wm.models_of("wolf")
	var t := Time.get_ticks_msec()
	while not wm.models_of("wolf") and Time.get_ticks_msec() - t < LONGEST_MS:
		await process_frame
	var built := CreatureLibrary.built
	var there := CreatureLibrary._models.size()
	DungeonBestiary.warm([{"species": "wolf"}])
	_ok(not at_once and wm.models_of("wolf") and there > 0 and CreatureLibrary._models.size() == there and CreatureLibrary.built == built, "MA5",
		"%d models of a wolf's lair; ready at once: %s" % [there, at_once])
	wm.free()
	# ... and whoever is within sixty metres of a lair, or of the serjeant's post, waits for nobody
	CreatureLibrary.clear_cache()
	var by := WildMonsters.new()
	by.visuals = true
	var near := by.models_of("wolf", true)
	by.free()
	var host := Host.new()
	host.player_actor = Node3D.new()
	host.add_child(host.player_actor)
	root.add_child(host)
	var stood: Array = []
	for m_off: float in [WildMonsters.AT_ONCE_M + 40.0, WildMonsters.AT_ONCE_M - 5.0]:
		var sv := ValleyService.new()
		sv.host = host
		sv.auto_tick = false
		host.add_child(sv)
		host.player_actor.global_position = sv.post_pos() + Vector3(m_off, 0.0, 0.0)
		sv._sync_post()
		stood.append(sv.serjeant != null)
		t = Time.get_ticks_msec()
		while sv.serjeant == null and Time.get_ticks_msec() - t < LONGEST_MS:
			await process_frame
			sv._sync_post()
		stood.append(sv.serjeant != null)
		sv.free()
	host.free()
	_ok(near and stood == [false, true, true, true], "MA6", "within 60 m at once: a lair %s; the serjeant from afar (at once, later) and from near: %s" % [near, stood])

	var m := AiVoxelModels.model(last)
	var mats: Array = m["materials"]
	var was: Dictionary = mats[0]
	mats[0] = was.merged({"color": "#010203"}, true)
	var off := _sum(AiVoxelModels.mesh(last))
	mats[0] = was
	_ok(off != by_hand[last], "MAp", "PLANTED: %s in another colour is told from the real one" % last)
	AiVoxelModels.clear_cache()
	print("MADE AHEAD: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(fails)


## A description in words: its parts are volumes and looks (objects), told by what is in them.
func _told(d: Variant) -> int:
	return hash(_flat(d, 0))


func _flat(v: Variant, deep: int) -> Variant:
	if deep > 8:
		return "deep"
	if v is Dictionary:
		var out: Array = []
		for k: Variant in v:
			out.append([str(k), _flat(v[k], deep + 1)])
		return out
	if v is Array:
		return (v as Array).map(func(x: Variant) -> Variant: return _flat(x, deep + 1))
	if v is Object:
		if v.has_method(&"get_data"):
			return [v.get_class(), hash(v.call(&"get_data"))]
		var out2: Array = [v.get_class()]
		for p: Dictionary in v.get_property_list():
			if int(p["usage"]) & (PROPERTY_USAGE_SCRIPT_VARIABLE | PROPERTY_USAGE_STORAGE) and not String(p["name"]) in ["script", "resource_path"]:
				out2.append([p["name"], _flat(v.get(p["name"]), deep + 1)])
		return out2
	return v
