extends SceneTree
## The published builds of 21 and 23 December wrote these journeys (tests/saves/fixtures/released): loaded today, the map opens on them.
##   MO1  the save loads and the map opens by its own key
##   MO2  the hero is on the chart where he stands, and the words name the place
##   MO3  those builds kept no map knowledge: what he sees about him is drawn, and a new pin holds
##   MO4  the owner's open country of 24 December (0e1889845) kept his map in a smaller grid: every cell he had seen, road, mark, note
##        and pin of the save's own words is there, and the chart shows them; planted: a grid laid one cell aside is caught
##   godot --headless --path game --script res://tests/ui/test_map_old_save.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const Source := preload("res://ui/map/chart_source.gd")
const Goal := preload("res://quests/quest_goal.gd")
const FIX := "res://tests/saves/fixtures/released/%s.rlmsav.gz"
const COUNTRY := "devbuild-2026-12-24_country_seed1_f3"
const FIRST_M := -1024.0               # that build's grid: 128 x 128 cells of 16 m from here
const SAVES := {"playtest-2026-12-21_valley_f3": 523380, "playtest-2026-12-23_slopes_f3": 1, COUNTRY: 1039140}      # and the hour each was written, or a later one


func _initialize() -> void:
	_go.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _go() -> void:
	var u: Object = U.new("map_old_save")
	for save: String in SAVES:
		await _open(u, save)
	quit(u.finish())


func _open(u: Object, save: String) -> void:
	var d := OS.get_user_data_dir().path_join("map_old_save").path_join(save)
	DirAccess.make_dir_recursive_absolute(d)
	var p := d.path_join("old.rlmsav")
	var bytes := FileAccess.get_file_as_bytes(FIX % save).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()
	var v := (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	v.quick_save_base = d.path_join("quick.rlmsav")
	v.apply_session_config({"mode": "load_game", "save_path": p, "seed": 4242, "enable_autosave": false, "saves_root": d, "prefs_dir": d})
	root.add_child(v)
	await _frames(30)
	u.check(v.session != null and int(v.session.chronicle.call(&"get_tick")) >= int(SAVES[save]), "MO1: the old journey is loaded, at its own hour (" + save + ")", v.session.chronicle.call(&"get_tick") if v.session != null else -1)
	for ev: InputEvent in InputMap.action_get_events(&"open_map"):
		if ev is InputEventKey:
			for down: bool in [true, false]:
				var k := (ev as InputEventKey).duplicate() as InputEventKey
				k.pressed = down
				root.push_input(k)
				await _frames(2)
			break
	await _frames(20)
	var page := v.hud_orchestrator.screens_host.map_screen
	u.check(v.hud_orchestrator.is_screens_open() and page.is_visible_in_tree(), "MO1: the map opens by its key (" + save + ")")
	var at := Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z)
	var chart: Dictionary = page.get(&"_chart")
	u.check(not (chart.get("hero", {}) as Dictionary).is_empty() and (chart["hero"]["at"] as Vector2).distance_to(at) < 1.0, "MO2: he is on the chart where he stands (" + save + ")", [chart.get("hero", {}), at])
	u.check(page.where_words() != "", "MO2: and it says where (" + save + ")", page.where_words())
	u.check(MapKnowledge.of(v.session).is_revealed(0, at.x, at.y), "MO3: the ground about him is drawn (" + save + ")")
	if save == COUNTRY:
		_knows(u, v, chart, _words_from(bytes, "\"map_knowledge\":"))
	Source.set_pin(v, 0, Vector2(40, 60), "")
	u.check(not Goal.pin(v, 0).is_empty(), "MO3: a new pin holds (" + save + ")", Goal.pin(v, 0))
	v.prepare_for_teardown()
	v.queue_free()
	await _frames(4)


## The save's own words from `key` on (the file holds other bytes before it).
static func _words_from(bytes: PackedByteArray, key: String) -> String:
	var i := bytes.find(key.unicode_at(0))
	while i >= 0:
		if bytes.slice(i, i + key.length()) == key.to_ascii_buffer():
			return bytes.slice(i, i + 60000).get_string_from_utf8()
		i = bytes.find(key.unicode_at(0), i + 1)
	return ""


## What the save itself says he knew, read without the game's own reader, against what he knows now.
func _knows(u: Object, v: LivingValley, chart: Dictionary, raw: String) -> void:
	var from := raw.find("\"map_knowledge\":") + 16
	var was: Variant = JSON.parse_string(raw.substr(from, raw.find(",\"needs\":", from) - from))
	u.check(was is Dictionary and not (was as Dictionary).has("fog_window") and int(was["revealed"]) > 300, "MO4: the old save holds a map of the first grid", raw.substr(from, 80))
	if not was is Dictionary:
		return
	var mk := MapKnowledge.of(v.session)
	var fog := Marshalls.base64_to_raw(String(was["fog"]))
	var seen := 0
	var lost := {0: 0, 1: 0}
	for i in 128 * 128:
		if (fog[i >> 3] >> (i & 7)) & 1:
			seen += 1
			for aside: int in lost:
				lost[aside] += int(not mk.is_revealed(0, FIRST_M + (i % 128 + aside + 0.5) * 16.0, FIRST_M + (i / 128 + 0.5) * 16.0))
	u.check(seen == int(was["revealed"]) and lost[0] == 0, "MO4: all %d cells he had seen are seen, where they were" % seen, lost)
	u.check(lost[1] > 0, "MO4 planted: a map laid one cell aside is caught", lost)
	var st := mk.slot(0)
	var gone: Array = []
	for id: String in was["roads"]:
		if not (st["roads"] as Dictionary).has(id):
			gone.append(id)
	for id: String in was["marks"]:
		var m: Dictionary = (st["marks"] as Dictionary).get(id, {})
		if m.is_empty() or m["words"] != was["marks"][id]["words"] or Vector2(m["pos"][0], m["pos"][1]) != Vector2(was["marks"][id]["pos"][0], was["marks"][id]["pos"][1]):
			gone.append(id)
	u.check(gone.is_empty() and (was["roads"] as Dictionary).size() + (was["marks"] as Dictionary).size() > 1 and (st["notes"] as Array).size() >= (was["notes"] as Array).size() and (st["pins"] as Array).size() >= (was["pins"] as Array).size(),
		"MO4: his roads, marks, notes and pins are there", gone)
	var img: Image = (chart["fog"] as Texture2D).get_image()
	var dark := 0
	for i in 128 * 128:
		if (fog[i >> 3] >> (i & 7)) & 1:
			var c := MapKnowledge.cell_of(FIRST_M + (i % 128 + 0.5) * 16.0, FIRST_M + (i / 128 + 0.5) * 16.0)
			dark += int(img.get_pixelv(c).r < 0.5)
	u.check(dark == 0 and v.world.region != null, "MO4: and the page draws all of it, in the open country", dark)
