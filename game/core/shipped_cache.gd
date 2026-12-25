extends RefCounted
## P1 perf: caches shipped inside the game package, so a new player's first New Journey does not grow the default
## world from nothing (about 49 s cold against about 21 s warm).
##
## Three loaders keep their own caches in user:// under keys that hash their scripts (any script edit misses):
## the voxel terrain field, the craft prefabs and the inn's dungeon volume. Each, on a miss there, asks here for a
## file baked at export time for the default seed and settings. These files are keyed by WHAT they hold (seed,
## biome, pads, prefab kind, dungeon config) and by CONTENT_VERSION, the inn and the houses also by the mark of the scripts
## that build them (world/room_mark.gd), so an edit elsewhere leaves them valid. An edit of the ground that does change the world makes them stale: the CI check
## (tools/ci/shipped_cache_check.sh) rebakes into a scratch folder and fails when any byte differs, and the fix is
## to rebake (and bump CONTENT_VERSION when the change is wanted). Any other seed misses here and takes the cold path.
##
## The data the generators read (DATA_DIRS under DataRoot.dir(), and any data pack or non-default theme) is part
## of every name: a mod or pack that changes terrain or prefab data misses the shipped files and builds cold.
##
## Bake: tools/ci/shipped_cache_check.sh --write (fresh user dir, REALM_BAKE_SHIPPED=<dir>, every loader copies what
## it wrote). REALM_NO_SHIPPED_CACHE=1 turns the lookup off.

const CONTENT_VERSION := 3
const DIR := "res://shipped_cache"
const MANIFEST := "manifest.json"
## The data folders the field, craft and dungeon generators read (their JSON is hashed into every name).
const DATA_DIRS := ["biomes", "cultures", "structures", "world", "themes", "magic"]
## Folders and files under DATA_DIRS that no shipped generator reads (the site dungeons are built on demand, never
## shipped; the outlying settlements' rules plan the country, and Belorgard's field and prefabs never see them; the
## town's talk is presentation lines only, cloud P; a realm's laws are words on cards, cloud U; the region pages' data (cloud L lands/pois) is region-only, and the
## region is off in the default New Journey the caches are baked for: if it is ever on there, take its folder out and rebake;
## the named houses' dwellers are in those houses' own identity, HomeDwellers.tag).
const THEMES_DIR := "themes"
const DATA_SKIP := ["themes/fantasy/dungeons", "themes/fantasy/lands", "world/settlement_rules.json", "themes/fantasy/dialogue/town.json", "themes/fantasy/dialogue/world.json", "themes/fantasy/realm/law_words.json", "themes/fantasy/realm/plot_words.json", "themes/fantasy/towns/homes.json"]   # theme-lint: ok (folders and files left out of the cache key, not theme content read)

static var _data_key := ""
static var _data_key_dir := ""
static var _data_mutex := Mutex.new()
static var baked := {}                    # file name -> what it holds, of this process's bake (the manifest says it)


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


## THE one key function for world caches and design data (the perf lane's, with the pack part from lane c-packs;
## docs/prod/packs/README.md "Caches"). `file_name` folds it into every shipped name, and the loaders' own user://
## keys (VoxelTerrainField._cache_path, VoxelCraftJob._sources_hash) add the same value.
## SHA-256 over every JSON file the generators read (relative path and bytes, sorted): worked out once per data
## folder (about 2 MB of JSON). When a pack layer or another theme is active, DataPacks.content_key() is folded in
## on every call (it is "" for the game as shipped and memoised there), never inside the memo: a theme or pack set
## after the first lookup must still move the key.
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
		_data_key = ctx.finish().hex_encode().substr(0, 32)
		_data_key_dir = root
	var out := _data_key
	_data_mutex.unlock()
	var packs := DataPacks.content_key()
	return out if packs == "" else (out + packs).sha256_text().substr(0, 32)


## Forget the data key (tests that change the data folder).
static func reset_data_key() -> void:
	_data_mutex.lock()
	_data_key = ""
	_data_key_dir = ""
	_data_mutex.unlock()


static func _collect(abs_dir: String, rel: String, out: Array[String]) -> void:
	var d := DirAccess.open(abs_dir)
	if not is_instance_valid(d):
		return
	if DATA_SKIP.has(rel):
		return
	for f: String in d.get_files():
		if f.ends_with(".json") and not DATA_SKIP.has(rel.path_join(f)):
			out.append(rel.path_join(f))
	for sub: String in d.get_directories():
		if DATA_SKIP.has(rel.path_join(sub)):
			continue
		# Only the default theme's folder is part of the key: the shipped generators read the default theme, and
		# another theme's documents reach the key through DataPacks.content_key() when that theme is active. So a
		# second theme added to data/themes/ leaves the default journey's shipped caches valid (B5).
		if rel == THEMES_DIR and sub != ThemeData.DEFAULT_ID:
			continue
		_collect(abs_dir.path_join(sub), rel.path_join(sub), out)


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
	if is_instance_valid(f):
		f.store_buffer(bytes)
		f.close()
		_data_mutex.lock()
		baked[file_name(kind, identity)] = identity
		_data_mutex.unlock()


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
