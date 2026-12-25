extends RefCounted
## Region plans kept on disk (user://cache/plan_<key>.bin): a wide country takes seconds to plan and is the same every time, so a
## journey's second start reads it. The key is a hash of everything the planner is given and of the planner itself: whatever changes
## either makes another key, and a plan can never be read for other inputs. A file that is cut short or altered is not read.
## REALM_NO_FIELD_CACHE=1 turns it off, as for the other caches. Use: preload("res://world/region/region_plan_shelf.gd").plan(inputs).

const RegionPlanner := preload("res://world/region/region_planner.gd")
const RegionPlan := preload("res://world/region/region_plan.gd")
const DIR := "user://cache"
const PREFIX := "plan_"
const MAGIC := 0x524C5031                # "RLP1"
const KEEP := 12                         # so many countries, the longest unused go first
const SOURCES := ["res://world/region/region_planner.gd", "res://world/region/region_plan.gd", "res://core/rng.gd"]

static var hits := 0                     # for the tests
static var _made_by := ""
static var _door := Mutex.new()
static var _at_work := {}                # path -> the Mutex held by whoever plans it


## The plan of `inputs` (RegionPlanInputs.build), from the shelf or made now and put there.
static func plan(inputs: Dictionary) -> Dictionary:
	if not LoadTrace.pump.is_valid() or OS.get_thread_caller_id() != OS.get_main_thread_id():
		return _plan(inputs)
	# Behind a loading card (he began before the menu had it ready): on a worker, so that the card goes on moving while he waits.
	var out := [{}]
	LoadTrace.wait_task(WorkerThreadPool.add_task(func() -> void: out[0] = _plan(inputs), true, "region plan"))
	return out[0]


static func _plan(inputs: Dictionary) -> Dictionary:
	if inputs.has("error") or OS.get_environment("REALM_NO_FIELD_CACHE") == "1":
		return RegionPlanner.plan(inputs)
	var path := path_of(inputs)
	if path == "":
		return RegionPlanner.plan(inputs)
	# Asked by two at once (the menu plans a world while he makes his character, and he is quick): the second waits for what is left
	# of the first one's work, and reads it.
	_door.lock()
	var mine: Mutex = _at_work.get_or_add(path, Mutex.new())
	_door.unlock()
	mine.lock()
	var out := read(path)
	if out.is_empty():
		out = RegionPlanner.plan(inputs)
		if not out.has("error"):
			_write(path, out)
	else:
		hits += 1
	mine.unlock()
	return out


## VoxelTerrainField.script_key_bytes for a worker: a script's source, or in an exported build its compiled file. (That one compares an
## object, which two workers must not do first together; and its own source is part of the shipped fields' keys, so it stays as it is.)
static func _script_bytes(path: String) -> PackedByteArray:
	var sc := load(path) as GDScript
	if is_instance_valid(sc) and sc.source_code.length() >= 64:
		return sc.source_code.to_utf8_buffer()
	for alt: String in [path.get_basename() + ".gdc", path + "c"]:
		if FileAccess.file_exists(alt):
			var raw := FileAccess.get_file_as_bytes(alt)
			if raw.size() >= 64:
				return raw
	return PackedByteArray()


## The planner's own sum, taken once; asked by the menu's worker and by the journey.
static func _planner_key() -> String:
	_door.lock()
	if _made_by == "":
		var src := HashingContext.new()
		src.start(HashingContext.HASH_SHA256)
		var whole := true
		for p: String in SOURCES:
			var bytes := _script_bytes(p)
			whole = whole and not bytes.is_empty()
			if whole:
				src.update(bytes)
		var sum := src.finish()
		_made_by = sum.hex_encode() if whole else ""
	var out := _made_by
	_door.unlock()
	return out


static func path_of(inputs: Dictionary) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	var made_by := _planner_key()
	if made_by == "":
		return ""                              # a planner that cannot be told from another: nothing is kept
	ctx.update(("%s|%s" % [Engine.get_version_info().get("string", ""), made_by]).to_utf8_buffer())
	ctx.update(var_to_bytes(inputs))
	return DIR.path_join("%s%s.bin" % [PREFIX, ctx.finish().hex_encode().left(32)])


## {} when there is none, or none that is whole.
static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if not is_instance_valid(f):           # (== on an object is an operator two workers must not meet first together: op_lint)
		return {}
	var all := f.get_buffer(f.get_length())
	f.close()
	return unpack(all)


## A plan as bytes that carry their own sum, and back; {} from bytes that are not whole.
static func pack(made: Dictionary) -> PackedByteArray:
	var raw := var_to_bytes(made)
	var body := raw.compress(FileAccess.COMPRESSION_ZSTD)
	var out := PackedByteArray()
	out.resize(12)
	out.encode_u32(0, MAGIC)
	out.encode_s64(4, raw.size())
	out.append_array(_sum(body))
	out.append_array(body)
	return out


static func unpack(all: PackedByteArray) -> Dictionary:
	if all.size() < 48 or all.decode_u32(0) != MAGIC:
		return {}
	var size := all.decode_s64(4)
	var body := all.slice(44)
	if _sum(body) != all.slice(12, 44):
		return {}
	var got: Variant = bytes_to_var(body.decompress(size, FileAccess.COMPRESSION_ZSTD))
	if not (got is Dictionary) or String((got as Dictionary).get("format", "")) != RegionPlan.FORMAT:
		return {}
	return got


static func _write(path: String, made: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var tmp := "%s.%d.tmp" % [path, OS.get_process_id()]
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if not is_instance_valid(f):
		return
	f.store_buffer(pack(made))
	var whole := f.get_error() == OK           # a full disk
	f.close()
	if not whole or DirAccess.rename_absolute(tmp, path) != OK:
		DirAccess.remove_absolute(tmp)
		return
	var olds: Array = []
	for n: String in DirAccess.get_files_at(DIR):
		if n.begins_with(PREFIX) and n.ends_with(".bin") and DIR.path_join(n) != path:
			olds.append([FileAccess.get_modified_time(DIR.path_join(n)), n])
	olds.sort()
	for k in maxi(olds.size() - (KEEP - 1), 0):
		DirAccess.remove_absolute(DIR.path_join(String(olds[k][1])))


static func _sum(b: PackedByteArray) -> PackedByteArray:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	if not b.is_empty():
		ctx.update(b)
	return ctx.finish()
