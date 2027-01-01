extends SceneTree
## Every picture of the menu is one taken in the game (menu_pictures.gd, pictures/pictures.json), and none is missing.
##   MP1  the six worlds each have a picture of their own, taken in that world, large enough for the loading card too
##   MP2  each of the stages of a hero's life has its own, and no two share one
##   MP3  a mod's world without a picture gets the nearest to its land's words; an event of the watched history one of its mood
##   MP4  the title has views of several worlds; after a journey it begins in that world; the next start begins with another
##   MP5  no row without its file, no file without its row, every row's place words and world are known
##   MP6  the picture beside a save: read back when it is the save's, refused when it is of another moment
##   MP7  PLANTED: a world whose row is taken away is caught by MP1's rule
##   godot --headless --path game --script res://scenes/menu/tests/test_menu_pictures.gd

const Pictures := preload("res://scenes/menu/menu_pictures.gd")
const Backdrop := preload("res://scenes/menu/title_backdrop.gd")
const SavePicture := preload("res://core/save_picture.gd")
const WORLDS: Array[String] = ["old_empire", "shattered_provinces", "free_cities", "frontier_colonies", "daggerfall_classic", "dark_age"]

var _f := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_f += int(not ok)


func _without_own(rows: Array) -> Array:
	return WORLDS.filter(func(w: String) -> bool:
		return not rows.any(func(r: Dictionary) -> bool: return String(r["world"]) == w and "world:" + w in (r.get("shows", []) as Array)))


func _run() -> void:
	var rows := Pictures.rows()
	_ok("MP1", _without_own(rows).is_empty(), "each of the worlds has its own picture; without: %s" % str(_without_own(rows)))
	_ok("MP1", WORLDS.all(func(w: String) -> bool: return Pictures.wide(w) != null and Pictures.wide(w).get_width() >= 2560), "and a wide one for the loading card")
	_ok("MP7", _without_own(rows.filter(func(r: Dictionary) -> bool: return not "world:dark_age" in (r.get("shows", []) as Array))) == ["dark_age"], "PLANTED: one taken away is missed")

	var seen := {}
	var lacking: Array[String] = []
	for sid: String in CreatorRules.stage_ids():
		for o: Dictionary in CreatorRules.stage(sid).get("options", []):
			var id := Pictures.id_for("life:" + String(o["id"]))
			if id == "":
				lacking.append(String(o["id"]))
			seen[id] = int(seen.get(id, 0)) + 1
	_ok("MP2", lacking.is_empty() and seen.values().max() == 1, "%d stages of a life, each with its own; without: %s" % [seen.size(), str(lacking)])

	var snow := Pictures.nearest("pine_upland taiga", "", 2, false, "a mod")
	var war := Pictures.nearest("temperate_meadow", "BATTLE", 2, false, "12:x")
	_ok("MP3", snow != "" and _row(snow).get("family", "") == "cold", "a mod's cold world: %s" % snow)
	_ok("MP3", war != "" and _row(war).get("mood", "") == "war", "a battle in the watched history: %s" % war)
	_ok("MP3", Pictures.nearest("", "", 0, false, "") != "", "and never nothing")

	var views := Pictures.title_views()
	var of_worlds := {}
	for v: String in views:
		of_worlds[_row(v)["world"]] = true
	_ok("MP4", views.size() >= 5 and of_worlds.size() >= 4, "%d views of %d worlds" % [views.size(), of_worlds.size()])
	var dir := "user://menu_pictures_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(dir)
	var first := await _start(dir, "")
	var second := await _start(dir, "")
	_ok("MP4", first != "" and second != "" and first != second, "one start after another: %s, %s" % [first, second])
	var back := await _start(dir, "dark_age")
	_ok("MP4", String(_row(back).get("world", "")) == "dark_age", "after a journey in the Dark Age it begins there: %s" % back)

	var bad: Array[String] = []
	var named := {}
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Pictures.LIST))
	for r: Dictionary in doc["pictures"]:
		var id := String(r["id"])
		named[id] = true
		if not ResourceLoader.exists(Pictures.path_of(id)):
			bad.append("no file: " + id)
		if bool(r.get("title", false)) and not (ResourceLoader.exists(Pictures.path_of(id, true)) and ResourceLoader.exists(Pictures.DIR + id + "_near.jpg")):
			bad.append("no large one or no nearness: " + id)
		if not String(r["world"]) in WORLDS or not Pictures.LANDS.has(r.get("family", "")) and String(r.get("family", "")) != "plain":
			bad.append("world or land: " + id)
	for f: String in DirAccess.get_files_at(Pictures.DIR):
		var base := f.trim_suffix(".import").trim_suffix(".jpg").trim_suffix("_large").trim_suffix("_near")
		if f != "pictures.json" and not named.has(base):
			bad.append("no row: " + f)
	_ok("MP5", bad.is_empty(), "rows and files agree %s" % str(bad))

	_beside_a_save(dir)
	for f2: String in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f2))
	DirAccess.remove_absolute(dir)
	print("MENU PICTURES: %s" % ("all passed" if _f == 0 else "%d failed" % _f))
	quit(_f)


func _row(id: String) -> Dictionary:
	for r: Dictionary in Pictures.rows():
		if String(r["id"]) == id:
			return r
	return {}


## One start of the game: the view the title begins with.
func _start(dir: String, last: String) -> String:
	var b := Backdrop.new()
	b.want_live = false
	b.prefs_dir = dir
	b.last_world = last
	root.add_child(b)
	b.build_live()
	for i in 600:
		if b.showing != "":
			break
		await process_frame
	var id := b.showing
	b.teardown()
	b.free()
	return id


func _beside_a_save(dir: String) -> void:
	var save := dir.path_join("quick.rlmsav")
	var f := FileAccess.open(save, FileAccess.WRITE)
	f.store_string("x")
	f.close()
	_ok("MP6", SavePicture.read(save) == null, "a save without a picture has none")
	var img := Image.create_empty(SavePicture.SIZE.x, SavePicture.SIZE.y, false, Image.FORMAT_RGB8)
	img.fill(Color.DARK_GREEN)
	SavePicture._write(SavePicture.file_of(save), img.save_jpg_to_buffer())
	_ok("MP6", SavePicture.read(save) != null and SavePicture.read(save).get_width() == SavePicture.SIZE.x, "the one beside it is read")
	_ok("MP6", SavePicture.belongs(1000, 1000 + SavePicture.SAME_S) and not SavePicture.belongs(1000, 1001 + SavePicture.SAME_S), "one of another moment is not")
