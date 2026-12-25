extends RefCounted
## Which generator made a kept room (the inn's volume, scenes/dungeon/dungeon.gd): the mark of the scripts that lay it out and of
## the voxel library's own sources (gdx/src), which cut it. It is part of the shipped file's name and of its head, and of the key of the player's own kept copy, so a room of another
## generator is refused and the room is built.
##
## MARK is written down, because an exported game carries no sources to read. of_sources() reads them where they are (the
## editor, the tests): when the two differ, somebody changed the room and baked nothing, and
##   - the game run from source takes no shipped room;
##   - tests/prod_perf/test_shipped_cache.gd SC09 is red (and test_shipped_cache_fresh with it).
## `tools/ci/shipped_cache_check.sh --write` writes the mark (tools/perf/mark_room.gd) and then bakes.

##
## The grown houses (the craft prefabs, world/grammar/voxel_craft_job.gd) have a mark of their own, HOUSES, by the same rule: in the
## name of the shipped file and in the key of the player's own kept copies. It covers what places their cells and nothing else
## (HOUSES_FIRST and what those name, up to NOT_FOLLOWED), so a change elsewhere in world/ rebuilds nobody's houses. The
## peoples' and buildings' data is in those keys already. test_shipped_cache SC10, SC11.

const MARK := "none"
const HOUSES := "none"
const FIRST := "res://world/dungeon_builder.gd"

## THE list of what makes a house: these scripts and every script they name. A new builder named by one of them is in by itself.
const HOUSES_FIRST: Array[String] = ["res://world/grammar/voxel_craft.gd", "res://world/pois/setpieces/poi_setpiece_grammar.gd"]
## ... except these, which a builder names and which build no house themselves. What of them reaches a house counts by name
## ("*": the whole text), but nothing they name in turn. SC11 is red when a builder takes something from one that is not listed.
const NOT_FOLLOWED := {
	"res://world/dungeon_builder.gd": ["*"],                      # the cell pens the interiors draw with; the inn's rooms are MARK's
	"res://world/grammar/voxel_craft_job.gd": ["halved"],
	"res://world/region/region_pager.gd": ["batch_surfaces"],
	"res://scenes/valley/valley_landscape_builder.gd": ["BRIDGE_END_Y", "BRIDGE_CROWN_Y"],
	"res://core/data_packs.gd": [],                               # reads the data, which is in the key itself
	"res://core/journey_knobs.gd": ["preset_rules", "_knob_defs"],   # what a journey's rules say of the peoples; the rest is the journey's
	"res://core/data_root.gd": [],                                # where that data lies
	"res://themes/theme_data.gd": [],
	"res://world/theme_sites/theme_sites_ledger.gd": ["load_active_pack"],      # reads a theme's pack; the rest is the journey's
	"res://themes/planner_core.gd": ["*"],                        # a theme's own buildings: what plans and builds them, whole,
	"res://themes/theme_op_registry.gd": ["*"],                   # with every theme's own tools (named by a pattern, not by path)
	"res://themes/prehistoric/prehistoric_ops.gd": ["*"],
	"res://themes/steampunk/steampunk_ops.gd": ["*"],
	"res://ai/assembly.gd": [],                                   # named in words only, from here on
	"res://world/foliage/voxel_flora_bank.gd": [],
	"res://world/grammar/voxel_overworld.gd": [],
	"res://world/settlement/settlement_city.gd": [],
	"res://world/settlement/settlement_doors.gd": [],
}
## The same for the inn's rooms. (Without it the chain went by the theme's words into the map, the hud and half the game: 1272 scripts,
## three of them only patterns nobody can read, so the mark was empty and a stale room was taken, 25 December.)
const ROOM_NOT_FOLLOWED := {
	"res://themes/theme_data.gd": [],                             # reads the theme's data, which is in the room's key
}
const LIBRARY := "../gdx/src"           # from the game's folder

static var _found := {}
static var _lock := Mutex.new()
static var unread := PackedStringArray()      # what the last chain could not read


## The mark of the sources as they lie here, or "" where they cannot be read: all of them in an exported game, one of them where
## the chain comes to something nobody can follow (a fault, `may_ship`). `houses`: the houses'.
static func of_sources(houses := false) -> String:
	_lock.lock()
	if not _found.has(houses):
		_found[houses] = houses_of(read_file) if houses else mark_of(read_file)
		if String(_found[houses]) == "" and from_source():
			push_warning("RoomMark: no mark for the %s: %s. Nothing shipped is taken." % ["houses" if houses else "rooms", ", ".join(unread)])
	var out := String(_found[houses])
	_lock.unlock()
	return out


## True when a shipped room may be taken: this game's generator is the one MARK stands for, as far as can be read.
static func current() -> bool:
	return may_ship(of_sources(), MARK, from_source())


## The same of a shipped house.
static func houses_current() -> bool:
	return may_ship(of_sources(true), HOUSES, from_source())


## `now`: the mark as the sources give it, `written`: as it was written down at the bake. Only a game without sources goes by the
## written mark; where they lie and give none, the mark is broken and nothing shipped is taken. (An empty mark passed for a good
## one until 25 December, and a stale room was taken without a word.)
static func may_ship(now: String, written: String, sources: bool) -> bool:
	return now == written if sources else true


## Does this game run from its source folder? (An exported one carries project.binary.)
static func from_source() -> bool:
	return FileAccess.file_exists("res://project.godot")


## What made the houses this game grows, for the key of the player's own copies: as the sources lie, or as written down. "" when the
## sources lie here and give no mark: then no copy is kept, for nobody could tell when it is old.
static func houses() -> String:
	var now := of_sources(true)
	return now if now != "" or from_source() else HOUSES


static func read_file(p: String) -> String:
	return FileAccess.get_file_as_string(p) if FileAccess.file_exists(p) else ""


## Every source of the voxel library, by its whole path, sorted.
static func library_files(dir := "") -> PackedStringArray:
	if dir == "":
		dir = ProjectSettings.globalize_path("res://").path_join(LIBRARY).simplify_path()
	var out := PackedStringArray()
	for f: String in DirAccess.get_files_at(dir) if DirAccess.dir_exists_absolute(dir) else PackedStringArray():
		if f.get_extension() in ["cpp", "h"]:
			out.append(dir.path_join(f))
	for d: String in DirAccess.get_directories_at(dir) if DirAccess.dir_exists_absolute(dir) else PackedStringArray():
		out.append_array(library_files(dir.path_join(d)))
	out.sort()
	return out


## `read`: path -> text. The builder's script and every script it names, and those they name; comment lines and the kind of
## line ending do not count. With them the library's sources, comments and all.
static func mark_of(read: Callable) -> String:
	return _mark(texts_of(read, [FIRST], ROOM_NOT_FOLLOWED), read)


static func houses_of(read: Callable) -> String:
	return _mark(texts_of(read, HOUSES_FIRST, NOT_FOLLOWED), read)


## path -> text without comment lines, of `first` and of all they name; {} when one of them cannot be read. `stops`: see
## NOT_FOLLOWED.
static func texts_of(read: Callable, first: Array[String], stops: Dictionary) -> Dictionary:
	var path_of := {}
	for c: Dictionary in ProjectSettings.get_global_class_list():
		path_of[String(c["class"])] = String(c["path"])
	var word := RegEx.create_from_string("\\b[A-Z]\\w+|\"res://[^\"]+\\.gd\"")
	var texts := {}
	unread = PackedStringArray()
	for p: String in stops:
		if not (stops[p] as Array).is_empty():
			texts[p] = parts_of(String(read.call(p)), stops[p] as Array)
			if texts[p] == "":
				unread.append(p)
				return {}
	var left: Array[String] = first.duplicate()
	while not left.is_empty():
		var p: String = left.pop_back()
		if texts.has(p) or stops.has(p):
			continue
		var lines := PackedStringArray()
		for l: String in String(read.call(p)).replace("\r", "").split("\n"):
			if l.strip_edges() != "" and not l.strip_edges().begins_with("#"):
				lines.append(l)
		if lines.is_empty():
			unread.append(p)
			return {}
		texts[p] = "\n".join(lines)
		var words := {}
		for m: RegExMatch in word.search_all(texts[p]):
			words[m.get_string()] = true
		for w: String in words:
			if w.begins_with("\""):
				left.append(w.substr(1, w.length() - 2))
			elif path_of.has(w):
				left.append(String(path_of[w]))
	return texts


## The functions and constants of these names out of a script's text, "" when one is not there; ["*"]: the whole of it.
static func parts_of(text: String, names: Array) -> String:
	var out := PackedStringArray()
	var found := {}
	var on := names.has("*")
	var head := RegEx.create_from_string("^(?:static )?(?:func|const|var) (\\w+)")
	for l: String in text.replace("\r", "").split("\n"):
		if l.strip_edges() == "" or l.strip_edges().begins_with("#"):
			continue
		if not names.has("*") and not l.begins_with("\t") and not l.begins_with(")") and not l.begins_with("}") and not l.begins_with("]"):
			var m := head.search(l)
			on = is_instance_valid(m) and names.has(m.get_string(1))
			if on:
				found[m.get_string(1)] = true
		if on:
			out.append(l)
	return "\n".join(out) if names.has("*") or found.size() == names.size() else ""


static func _mark(texts: Dictionary, read: Callable) -> String:
	if texts.is_empty():
		return ""
	var names := texts.keys()
	names.sort()
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	for p: String in names:
		ctx.update(("%s\n%s\n" % [p, texts[p]]).to_utf8_buffer())
	var library := library_files()
	if library.is_empty():
		return ""
	var root := ProjectSettings.globalize_path("res://").path_join(LIBRARY).simplify_path()
	for p: String in library:
		ctx.update(("%s\n%s\n" % [p.trim_prefix(root), String(read.call(p)).replace("\r", "")]).to_utf8_buffer())
	return ctx.finish().hex_encode().substr(0, 16)
