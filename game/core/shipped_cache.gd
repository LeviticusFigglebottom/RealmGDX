extends RefCounted
## P1 perf: caches shipped inside the game package, so a new player's first New Journey does not grow the default
## world from nothing (about 49 s cold against about 21 s warm).
##
## Three loaders keep their own caches in user:// under keys that hash their scripts (any script edit misses):
## the voxel terrain field, the craft prefabs and the inn's dungeon volume. Each, on a miss there, asks here for a
## file baked at export time for the default seed and settings. These files are keyed by WHAT they hold (seed,
## biome, pads, prefab kind, dungeon config) and by CONTENT_VERSION, never by script hashes, so an edit that does
## not change the world leaves them valid. An edit that does change the world makes them stale: the CI check
## (tools/ci/shipped_cache_check.sh) rebakes into a scratch folder and fails when any byte differs, and the fix is
## to rebake (and bump CONTENT_VERSION when the change is wanted). Any other seed misses here and takes the cold path.
##
## The data the generators read (DATA_DIRS under DataRoot.dir(), and any data pack or non-default theme) is part
## of every name: a mod or pack that changes terrain or prefab data misses the shipped files and builds cold.
##
## Bake: tools/ci/shipped_cache_check.sh --write (fresh user dir, REALM_BAKE_SHIPPED=<dir>, every loader copies what
## it wrote). REALM_NO_SHIPPED_CACHE=1 turns the lookup off.

const CONTENT_VERSION := 1
const DIR := "res://shipped_cache"
const MANIFEST := "manifest.json"
## The data folders the field, craft and dungeon generators read (their JSON is hashed into every name).
const DATA_DIRS := ["biomes", "cultures", "structures", "world", "themes", "magic"]
## Folders under those that no generator of a shipped cache reads (region-page data only: the region is off in the
## default New Journey the caches are baked for), so adding or tuning them does not rename every cache. If the region
## is ever on in the baked journey, take its folder out of this list and rebake.
const DATA_SKIP := ["themes/fantasy/lands"]

static var _data_key := ""
static var _data_key_dir := ""
static var _data_mutex := Mutex.new()


## The file name for one item: its kind and a hash of its identity and the content version.
static func file_name(kind: String, identity: String) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(("%s|v%d|%s|data %s" % [kind, CONTENT_VERSION, identity, data_key()]).to_utf8_buffer())
	return "%s_%s.bin" % [kind, ctx.finish().hex_encode().substr(0, 24)]


## The shipped file for this item, or "" (none shipped, lookup off, or baking).
static func find(kind: String, identity: String) -> String:
	if OS.get_environment("REALM_NO_SHIPPED_CACHE") != "" or bake_dir() != "":
		return ""
	var p := DIR.path_join(file_name(kind, identity))
	return p if FileAccess.file_exists(p) else ""


## SHA-256 over every JSON file the generators read (relative path and bytes, sorted), plus the data-pack content
## key when a pack layer or another theme is active. Worked out once per data folder (about 2 MB of JSON).
static func data_key() -> String:
	_data_mutex.lock()
	var root := DataRoot.dir()
	if _data_key == "" or _data_key_dir != root:
		var files: Array[String] = []
		for sub: String in DATA_DIRS:
			_collect(root.path_join(sub), sub, files)
		files.sort()
		var ctx := HashingContext.new()
		ctx.start(HashingContext.HASH_SHA256)
		for rel: String in files:
			ctx.update(("%s\n" % rel).to_utf8_buffer())
			ctx.update(FileAccess.get_file_as_bytes(root.path_join(rel)))
		var packs := _pack_key()
		if packs != "":
			ctx.update(("packs %s\n" % packs).to_utf8_buffer())
		_data_key = ctx.finish().hex_encode().substr(0, 32)
		_data_key_dir = root
	var out := _data_key
	_data_mutex.unlock()
	return out


## Forget the data key (tests that change the data folder).
static func reset_data_key() -> void:
	_data_mutex.lock()
	_data_key = ""
	_data_key_dir = ""
	_data_mutex.unlock()


static func _collect(abs_dir: String, rel: String, out: Array[String]) -> void:
	var d := DirAccess.open(abs_dir)
	if d == null:
		return
	if DATA_SKIP.has(rel):
		return
	for f: String in d.get_files():
		if f.ends_with(".json"):
			out.append(rel.path_join(f))
	for sub: String in d.get_directories():
		if not DATA_SKIP.has(rel.path_join(sub)):     # a whole folder of region-only data (cloud L pois)
			_collect(abs_dir.path_join(sub), rel.path_join(sub), out)


## The data-pack content key (cloud C's DataPacks, when the game has it): "" for the game as shipped.
static func _pack_key() -> String:
	for c: Dictionary in ProjectSettings.get_global_class_list():
		if String(c.get("class", "")) == "DataPacks":
			var s: Variant = load(String(c.get("path", "")))
			if s is Script:
				for m: Dictionary in (s as Script).get_script_method_list():
					if String(m.get("name", "")) == "content_key":
						return String((s as Script).call(&"content_key"))
	return ""


## True while baking: the loaders skip their user:// caches (they must build), then copy what they wrote.
static func baking() -> bool:
	return bake_dir() != ""


## The folder a bake writes into (REALM_BAKE_SHIPPED), or "".
static func bake_dir() -> String:
	return OS.get_environment("REALM_BAKE_SHIPPED").strip_edges()


## While baking, copy a loader's freshly written cache file in under its shipped name.
static func bake_copy(kind: String, identity: String, src: String) -> void:
	var dir := bake_dir()
	if dir == "" or not FileAccess.file_exists(src):
		return
	DirAccess.make_dir_recursive_absolute(dir)
	var bytes := FileAccess.get_file_as_bytes(src)
	var f := FileAccess.open(dir.path_join(file_name(kind, identity)), FileAccess.WRITE)
	if f != null:
		f.store_buffer(bytes)
		f.close()


## {name: sha256 hex} for every .bin in a folder.
static func hashes_in(dir: String) -> Dictionary:
	var out := {}
	var names := Array(DirAccess.get_files_at(dir))
	names.sort()
	for n: String in names:
		if n.ends_with(".bin"):
			var ctx := HashingContext.new()
			ctx.start(HashingContext.HASH_SHA256)
			ctx.update(FileAccess.get_file_as_bytes(dir.path_join(n)))
			out[n] = ctx.finish().hex_encode()
	return out
