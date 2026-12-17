extends RefCounted
## Grows every unique voxel prefab of a site plan on worker threads (each task owns its volume and reads only the
## shared palette). ValleyLandscapeBuilder.prepare() starts it before the terrain is built, so the two share the
## cores; VoxelOverworld waits for it and merges the prefabs into chunks.
## Buildings (the cottage grammar and the M4 builders, 4 to 10 s each) are kept on disk after their grammar has run:
## `user://cache/craft_<key>.bin` holds the volume and a little JSON, the key being a hash of every script under
## res://world, the biome, culture and structure data, and the prefab's kind and seed. A hit skips the grammar;
## mesh and collision are still built from the volume. REALM_NO_FIELD_CACHE=1 turns it off.

const Craft := preload("res://world/grammar/voxel_craft.gd")
const _Shipped := preload("res://core/shipped_cache.gd")
const CACHE_DIR := "user://cache"
const CACHE_PREFIX := "craft_"
const CACHE_MAGIC := 0x43524631          # "CRF1"
const CACHE_KEEP := 160                  # files kept (other worktrees and seeds share the folder)

var craft: Craft
var keys: Array = []            # "kind|type|seed"
var built: Array = []           # prefab per key (with grow_ms)
var cache_hits := 0
var _specs: Array = []
var _grp := -1
var _src_hash := ""
var _hits_mutex := Mutex.new()


static func key_of(site: Dictionary) -> String:
	return "%s|%s|%d%s" % [site["kind"], site["type"], int(site["seed"]), style_tag(site)]


## A part may carry `style` {culture, biome, wealth} (region settlements, SETTLEMENTS.md): it goes into the grammar's
## ctx and into the keys. A part without one (all of Belorgard's) keys and grows exactly as before.
static func style_tag(site: Dictionary) -> String:
	var st: Variant = site.get("style")
	if not (st is Dictionary) or (st as Dictionary).is_empty():
		return ""
	var d: Dictionary = st
	return "|%s|%s|%d" % [String(d.get("culture", "")), String(d.get("biome", "")), int(d.get("wealth", 1))]


func start(sites: Array) -> void:
	craft = Craft.new()
	_src_hash = _sources_hash()
	if _src_hash != "":
		DirAccess.make_dir_recursive_absolute(CACHE_DIR)
	var uniq := {}
	for st: Dictionary in sites:
		uniq[key_of(st)] = st
	keys = uniq.keys()
	# Copy on dispatch: the tasks read their own copy of each site, never the site plan's Dictionaries, which the
	# main thread keeps using (and may write) while the prefabs grow.
	_specs = []
	for st: Dictionary in uniq.values():
		_specs.append(st.duplicate(true))
	built.resize(keys.size())
	_grp = WorkerThreadPool.add_group_task(_grow, keys.size(), -1, true, "voxel craft")


func _grow(i: int) -> void:
	var st: Dictionary = _specs[i]
	var t0 := Time.get_ticks_msec()
	var pf: Dictionary
	if String(st["kind"]) == "structure" and String(st["type"]) not in Craft.PEN_STRUCTURES:
		var kind := String(st["type"])
		var sd := int(st["seed"])
		var tag := style_tag(st)
		var ctx: Dictionary = st.get("style", {}) if tag != "" else {}
		var path := _cache_path(kind, sd, tag)
		var g := _cache_read(path, kind, ctx) if path != "" else {}
		var ship_id := "%s|%d" % [kind, sd]
		if g.is_empty() and path != "" and tag == "":
			# P1 perf: the copy shipped in the package for the default world (keyed by content, not scripts).
			var shipped := _Shipped.find("craft", ship_id)
			if shipped != "":
				g = _cache_read(shipped, kind)
		if g.is_empty():
			g = craft.grow_structure(kind, sd, ctx)
			if path != "":
				_cache_write(path, g)
				if tag == "":
					_Shipped.bake_copy("craft", ship_id, path)
		else:
			_hits_mutex.lock()
			cache_hits += 1
			_hits_mutex.unlock()
		pf = craft.finish_structure(g)
	else:
		pf = craft.build_prop(String(st["type"]), int(st["seed"]))
	pf["grow_ms"] = Time.get_ticks_msec() - t0
	built[i] = pf


func wait() -> void:
	if _grp >= 0:
		LoadTrace.wait_group(_grp)
		_grp = -1
		_prune()


## wait() for an owner being freed (maybe at shutdown, when LoadTrace's static vars may already be gone).
func wait_quiet() -> void:
	if _grp >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_grp)
		_grp = -1


## Last resort for a job dropped before wait(): its owner must wait (ValleyLandscapeBuilder does, in its own
## PREDELETE). Here the tasks not yet started find no instance and do nothing, but those already inside _grow are
## running on this object: wait for them before its memory goes, and reclaim the pool's group.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _grp >= 0:
		push_warning("VoxelCraftJob freed before wait(): waiting for its worker tasks")
		# Not LoadTrace.wait_group: this may run at shutdown, after LoadTrace's static vars are gone.
		WorkerThreadPool.wait_for_group_task_completion(_grp)
		_grp = -1


# ------------------------------------------------------------------ cache

## "" when the cache cannot be trusted: sources not readable (an export without them) or REALM_NO_FIELD_CACHE set.
static func _sources_hash() -> String:
	if OS.get_environment("REALM_NO_FIELD_CACHE") != "":
		return ""
	var files: Array[String] = []
	_collect("res://world", ".gd", files)
	if files.size() < 20:
		# b-load: an exported build keeps its scripts as compiled tokens (.gdc), whose bytes change exactly when the
		# scripts do; without this the export never used the cache and every load grew every building.
		_collect("res://world", ".gdc", files)
	if files.size() < 20:
		return ""
	var data := DataRoot.dir()
	for sub: String in ["biomes", "cultures", "structures"]:
		_collect(data.path_join(sub), ".json", files)
	files.sort()
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(("engine %s\n" % Engine.get_version_info().get("string", "")).to_utf8_buffer())
	for f: String in files:
		if f.ends_with(".gdc"):
			var raw := FileAccess.get_file_as_bytes(f)
			if raw.size() < 16:
				return ""
			ctx.update(("%s\n" % f.get_file()).to_utf8_buffer())
			ctx.update(raw)
			continue
		var txt := FileAccess.get_file_as_string(f)
		if f.ends_with(".gd") and txt.length() < 16:
			return ""
		ctx.update(("%s\n" % f.get_file()).to_utf8_buffer())
		ctx.update(txt.to_utf8_buffer())
	return ctx.finish().hex_encode()


static func _collect(dir_path: String, ext: String, out: Array[String]) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	for f: String in d.get_files():
		if f.ends_with(ext):
			out.append(dir_path.path_join(f))
	for sub: String in d.get_directories():
		if not sub.begins_with("."):
			_collect(dir_path.path_join(sub), ext, out)


func _cache_path(kind: String, sd: int, tag := "") -> String:
	if _src_hash == "":
		return ""
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(("%s|%s|%d%s" % [_src_hash, kind, sd, tag]).to_utf8_buffer())
	return "%s/%s%s.bin" % [CACHE_DIR, CACHE_PREFIX, ctx.finish().hex_encode().substr(0, 24)]


## {} on a miss or a file that does not read back whole. The palette is not stored: it is put back from the same
## source the grammar used (the cottage kit, or the M4 biome profile bound to a fresh volume).
func _cache_read(path: String, kind: String, style := {}) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null or f.get_32() != CACHE_MAGIC:
		return {}
	var size := Vector3i(int(f.get_32()), int(f.get_32()), int(f.get_32()))
	var meta_v: Variant = JSON.parse_string(f.get_pascal_string())
	var n := int(f.get_32())
	var data := f.get_buffer(n)
	if not (meta_v is Dictionary) or data.size() != n or n != size.x * size.y * size.z or f.get_32() != CACHE_MAGIC:
		return {}
	var meta: Dictionary = meta_v
	var vol := VoxelVolume.new()
	vol.create(size)
	if int(meta.get("m", 0)) == 1:
		var prof := M4BiomeData.profile(StringName(String(style.get("biome", "temperate_meadow"))),
				StringName(String(style.get("culture", "hearthfolk"))), "")
		M4BiomeData.bind_palette_to_volume(vol, prof)
	else:
		VoxelPalette.new(&"cottage").apply_to(vol)
	vol.set_data(data)
	return {"vol": vol, "meta": meta}


## Written beside the final name and renamed, so two processes growing the same prefab cannot tear the file.
func _cache_write(path: String, g: Dictionary) -> void:
	var meta: Dictionary = g["meta"]
	if bool(meta.get("m5", false)):
		return                        # M5 builders bind their own palettes; they are not cached
	var vol: VoxelVolume = g["vol"]
	var tmp := "%s.%d.%d.tmp" % [path, OS.get_process_id(), OS.get_thread_caller_id()]
	var f := FileAccess.open_compressed(tmp, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return
	var size := vol.get_size()
	var data := vol.get_data()
	f.store_32(CACHE_MAGIC)
	f.store_32(size.x)
	f.store_32(size.y)
	f.store_32(size.z)
	f.store_pascal_string(JSON.stringify(meta))
	f.store_32(data.size())
	f.store_buffer(data)
	f.store_32(CACHE_MAGIC)
	f.close()
	var dir := DirAccess.open(CACHE_DIR)
	if dir == null:
		return
	if dir.rename(tmp.get_file(), path.get_file()) != OK:
		dir.remove(tmp.get_file())


func _prune() -> void:
	var dir := DirAccess.open(CACHE_DIR)
	if dir == null:
		return
	var olds: Array = []
	for fname in dir.get_files():
		if fname.begins_with(CACHE_PREFIX) and fname.ends_with(".bin"):
			olds.append([FileAccess.get_modified_time(CACHE_DIR + "/" + fname), fname])
	olds.sort()
	for k in maxi(olds.size() - CACHE_KEEP, 0):
		dir.remove(String(olds[k][1]))
