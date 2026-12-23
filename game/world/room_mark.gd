extends RefCounted
## Which generator made a kept room (the inn's volume, scenes/dungeon/dungeon.gd): the mark of the scripts that lay it out and of
## the voxel library's own sources (gdx/src), which cut it. It is part of the shipped file's name and of its head, and of the key of the player's own kept copy, so a room of another
## generator is refused and the room is built.
##
## MARK is written down, because an exported game carries no sources to read. of_sources() reads them where they are (the
## editor, the tests): when the two differ, somebody changed the room and baked nothing, and
##   - the game run from source takes no shipped room;
##   - tests/prod_perf/test_shipped_cache.gd SC07 is red (and test_shipped_cache_fresh with it).
## `tools/ci/shipped_cache_check.sh --write` writes the mark (tools/perf/mark_room.gd) and then bakes.

const MARK := "none"
const FIRST := "res://world/dungeon_builder.gd"
const LIBRARY := "../gdx/src"           # from the game's folder

static var _found := ""
static var _asked := false
static var _lock := Mutex.new()


## The mark of the sources as they lie here, or "" where they cannot be read (an exported game).
static func of_sources() -> String:
	_lock.lock()
	if not _asked:
		_asked = true
		_found = mark_of(read_file)
	var out := _found
	_lock.unlock()
	return out


## True when a shipped room may be taken: this game's generator is the one MARK stands for, as far as can be read.
static func current() -> bool:
	var now := of_sources()
	return now == "" or now == MARK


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
	var path_of := {}
	for c: Dictionary in ProjectSettings.get_global_class_list():
		path_of[String(c["class"])] = String(c["path"])
	var word := RegEx.create_from_string("\\b[A-Z]\\w+|\"res://[^\"]+\\.gd\"")
	var texts := {}
	var left: Array[String] = [FIRST]
	while not left.is_empty():
		var p: String = left.pop_back()
		if texts.has(p):
			continue
		var lines := PackedStringArray()
		for l: String in String(read.call(p)).replace("\r", "").split("\n"):
			if l.strip_edges() != "" and not l.strip_edges().begins_with("#"):
				lines.append(l)
		if lines.is_empty():
			return ""
		texts[p] = "\n".join(lines)
		for m: RegExMatch in word.search_all(texts[p]):
			var w := m.get_string()
			if w.begins_with("\""):
				left.append(w.substr(1, w.length() - 2))
			elif path_of.has(w):
				left.append(String(path_of[w]))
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
