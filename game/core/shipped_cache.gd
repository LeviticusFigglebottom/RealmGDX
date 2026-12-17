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
## Bake: tools/ci/shipped_cache_check.sh --write (fresh user dir, REALM_BAKE_SHIPPED=<dir>, every loader copies what
## it wrote). REALM_NO_SHIPPED_CACHE=1 turns the lookup off.

const CONTENT_VERSION := 1
const DIR := "res://shipped_cache"
const MANIFEST := "manifest.json"


## The file name for one item: its kind and a hash of its identity and the content version.
static func file_name(kind: String, identity: String) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(("%s|v%d|%s" % [kind, CONTENT_VERSION, identity]).to_utf8_buffer())
	var layered := data_key()
	if layered != "":
		ctx.update(("|data %s" % layered).to_utf8_buffer())   # a pack or another theme: never a shipped file
	return "%s_%s.bin" % [kind, ctx.finish().hex_encode().substr(0, 24)]


## The shipped file for this item, or "" (none shipped, lookup off, or baking).
static func find(kind: String, identity: String) -> String:
	if OS.get_environment("REALM_NO_SHIPPED_CACHE") != "" or bake_dir() != "":
		return ""
	var p := DIR.path_join(file_name(kind, identity))
	return p if FileAccess.file_exists(p) else ""


## THE one key function for world caches and design data (agreed between the perf lane and lane c-packs; see
## docs/prod/packs/README.md "Caches"). `file_name` folds it into every shipped name, and the loaders' own user://
## keys (VoxelTerrainField._cache_path, VoxelCraftJob._sources_hash) add the same value, so a data pack or another
## theme that changes terrain or prefab data misses every cache made without it. The pack part is
## DataPacks.content_key(): "" for the game as shipped (default theme, no theme overrides, no enabled pack), else a
## SHA-256 of the active theme, its documents and the ordered packs' bytes.
## MERGE NOTE: the perf lane's branch defines data_key() at this same place (it also hashes the generators' core
## data folders and asks DataPacks.content_key() by name). When the two meet, keep the perf lane's function and
## its `file_name` line, drop this one, and work the pack key out on every call instead of inside the memo.
static func data_key() -> String:
	return DataPacks.content_key()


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
