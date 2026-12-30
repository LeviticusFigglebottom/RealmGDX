extends SceneTree
## The lead, 24 December: New Journey, the codex and the map know the whole country.
##   LA1  country on: the lands to choose from are every surface land, the country's own three among them, by name; off: none
##        of the three
##   LA2  the row for "which lands" is a button and boxes, no line of JSON; a box taken off leaves that land out, all on
##        again is "all"; fewer than three is refused with words and the box stays on
##   LA3  "how much of each": a list a land; as ever is not written down
##   LA4  the rules keep what the player chose, and the Chronicle begins with a choice of the country's lands: too few of its
##        own are left then, so it is told "all"; a choice of its own lands reaches it as it is
##   LA5  the country laid from that choice holds those lands
##   LA6  the codex has a page for each land, with what lives there, and each of the 88 places says a traveller's words: no
##        unit, no design note, no bare "in the" before a hill
##   LA7  every rule on the page, and every subject, has a name somebody wrote: none is its key read aloud ("Salt wg")
##   planted: a land list without the country's; the Chronicle told the bare rest; a design note put back
##   godot --headless --path game --script res://tests/country/test_lands_asked.gd

const U := preload("res://people/tests/t_util.gd")
const LandRows := preload("res://scenes/menu/land_rows.gd")
const Words := preload("res://ui/codex/codex_words.gd")
const THREE := ["cactus_scrub", "laurel_forest", "olive_terraces"]
const NOTE := "\\b(km|kg|cm|sanctity|Chronicle events?|mission-graph|trade good|traits|quest givers?|produces|laws and policies|\\d+-\\d+ m|\\d+ m)\\b|[_=]"


func _initialize() -> void:
	_go.call_deferred()


static func _menu(on: bool) -> M6SchemaConfig:
	OS.set_environment("REALM_REGION", "1" if on else "0")
	var cfg := M6SchemaConfig.new()
	cfg.load_all()
	return cfg


func _go() -> void:
	var u = U.new("lands_asked")
	var off := _menu(false)
	var cfg := _menu(true)
	var ids := LandRows.lands(cfg.biomes_by_id).map(func(l: Dictionary) -> String: return String(l["id"]))
	var had := LandRows.lands(off.biomes_by_id).map(func(l: Dictionary) -> String: return String(l["id"]))
	u.check(THREE.all(func(b: String) -> bool: return ids.has(b)) and ids.size() == had.size() + 3 and not ids.has("underdeep"), "LA1: the country's three are offered with the country on", [had.size(), ids.size()])
	u.check(not THREE.any(func(b: String) -> bool: return had.has(b)), "LA1: planted: without the country the list lacks them, and the check above would see it")

	var host := Control.new()
	root.add_child(host)
	var reg: Dictionary = cfg.build_ui(host, {"default_tier": "all"})["widget_registry"]
	var row: Dictionary = (reg["biomes.enabled"]["controls"] as Dictionary)
	u.check(not row.has("line_edit") and row.has("lands") and not (reg["biomes.weights"]["controls"] as Dictionary).has("line_edit"), "LA2: no line of JSON to type")
	var pick: Dictionary = row["lands"]
	(pick["button"] as Button).button_pressed = true
	var boxes: Dictionary = pick["choices"]
	u.check(boxes.size() == ids.size() and (pick["box"] as Control).visible and (boxes["laurel_forest"] as CheckBox).text == "Laurel Cloudwood", "LA2: pressed, it shows a box for each land, by its name", boxes.size())
	(boxes["glacier"] as CheckBox).button_pressed = false
	var now: Variant = cfg.get_value("biomes.enabled")
	u.check(now is Array and not (now as Array).has("glacier") and (now as Array).has("cactus_scrub"), "LA2: a box taken off leaves that land out")
	(boxes["glacier"] as CheckBox).button_pressed = true
	u.check(str(cfg.get_value("biomes.enabled")) == "all", "LA2: all on again is \"all\"", cfg.get_value("biomes.enabled"))
	var want: Array = THREE + ["temperate_meadow"]
	for id: String in boxes:
		if not id in want:
			(boxes[id] as CheckBox).button_pressed = false
	(boxes["temperate_meadow"] as CheckBox).button_pressed = false
	(boxes["cactus_scrub"] as CheckBox).button_pressed = false
	u.check((boxes["cactus_scrub"] as CheckBox).button_pressed and (pick["line"] as Label).text.contains("Cactus Scrub stays"), "LA2: the third-last land stays, and the page says why", (pick["line"] as Label).text)
	(boxes["temperate_meadow"] as CheckBox).button_pressed = true
	now = cfg.get_value("biomes.enabled")
	u.check(now is Array and LandRows.count(now, cfg.biomes_by_id) == 4 and want.all(func(b: String) -> bool: return (now as Array).has(b)), "LA4: the rule holds the four (what the page does not list, the Underdeep, is kept)", now)

	var much: Dictionary = (reg["biomes.weights"]["controls"] as Dictionary)["lands"]
	(much["button"] as Button).button_pressed = true
	var ob: OptionButton = much["choices"]["olive_terraces"]
	ob.select(4)
	ob.item_selected.emit(4)
	u.check(is_equal_approx(float((cfg.get_value("biomes.weights") as Dictionary).get("olive_terraces", 0.0)), 6.0), "LA3: most of all olive terraces", cfg.get_value("biomes.weights"))
	ob.select(2)
	ob.item_selected.emit(2)
	u.check(not (cfg.get_value("biomes.weights") as Dictionary).has("olive_terraces"), "LA3: as ever is not written down", cfg.get_value("biomes.weights"))

	var fc := cfg.run_forecast(7, 0)
	u.check(bool(fc["ok"]), "LA4: the Chronicle begins with the country's lands chosen", String(fc.get("error", "")).left(300))
	u.check(int(float((fc["derived"] as Dictionary).get("$biomes.enabled_surface_count", 0))) == 4, "LA4: the page counts four kinds of country", (fc["derived"] as Dictionary).get("$biomes.enabled_surface_count"))
	var sets := cfg.build_chronicle_sets()
	u.check(String(CultureRegistry.told(cfg.active_preset_id, sets)["sets"].get("biomes.enabled", "")) == "all", "LA4: it is told \"all\"")
	var bare := {"biomes.enabled": "[\"temperate_meadow\"]"}
	var ch: Object = ClassDB.instantiate("Chronicle")
	u.check(not bool(ch.create_with(cfg.get_preset_path(cfg.active_preset_id), 7, DataRoot.schema_path(), bare)), "LA4: planted: told the bare rest it would not begin")
	var own := {"biomes.enabled": "[\"temperate_meadow\",\"fen\",\"taiga\"]"}
	u.check(str(CultureRegistry.told(cfg.active_preset_id, own)["sets"]["biomes.enabled"]) == own["biomes.enabled"], "LA4: its own lands reach it as they were chosen")

	var plan := RegionDesign.make_plan(7, [], 0, {"biomes.enabled": now, "biomes.target_count": 4, "world.size": "large"})
	var laid: Array = Array(plan["biomes"]["ids"])
	u.check(THREE.all(func(b: String) -> bool: return laid.has(b)), "LA5: the country laid from it holds the three", laid)
	var by_key := func(k: String, name: String) -> bool:
		return name == "" or name.to_lower() == k.get_slice(".", 1).replace("_", " ") or name.contains("_")
	var keys := cfg.offered_keys()
	# Two are their key's own words because those are the right ones.
	var nameless := keys.filter(func(k: String) -> bool: return bool(by_key.call(k, cfg.rule_label(k))) and not k in ["world.climate", "content.dark_places"])
	u.check(nameless.is_empty() and keys.size() > 200, "LA7: every rule has a written name", [keys.size(), nameless])
	var twice := {}
	for k: String in keys:
		twice[cfg.rule_label(k)] = (twice.get(cfg.rule_label(k), []) as Array) + [k]
	var same := twice.values().filter(func(v: Array) -> bool: return v.size() > 1)
	u.check(same.is_empty(), "LA7: no two rules share one", same)
	var groups := {}
	for k: String in keys:
		groups[String(cfg.get_knob_def(k).get("group", ""))] = true
	u.check(groups.keys().all(func(g: String) -> bool: return not JourneyWords.subject(g).is_empty()), "LA7: every subject has its heading", groups.keys())
	u.check(bool(by_key.call("rng.salt", "Salt")) and bool(by_key.call("world.poi_density", "Poi density")), "LA7: planted: a key read aloud is caught")
	u.check(cfg.walk_minutes() == 30 and off.walk_minutes() == 30, "LA7: the default country is half an hour's walk across", cfg.walk_minutes())
	root.remove_child(host)
	host.free()
	_codex(u, ids)
	quit(u.finish())


func _codex(u: Object, ids: Array) -> void:
	var m := WorldCodexModel.new(1, null, true)
	var note := RegEx.create_from_string(NOTE)
	var empty: Array = []
	for id: String in ids:
		var p := Words.page(m.get_entry("biome:" + id), true)
		var lives: Array = (p["facts"] as Array).filter(func(f: Array) -> bool: return String(f[0]) == "What lives there")
		if String(p["line"]) == "" or lives.is_empty() or String(lives[0][1]).strip_edges() == "":
			empty.append(id)
	u.check(empty.is_empty(), "LA6: every land has its page and says what lives there", empty)
	var bad: Array = []
	var n := 0
	for id: String in m.get_chapter_entry_ids(WorldCodexModel.CHAPTER_LANDMARKS):
		n += 1
		var p := Words.page(m.get_entry(id), true)
		var said := "%s|%s" % [p["line"], p["under"]]
		if note.search(said) != null or String(p["under"]).begins_with("In the high ") or String(p["under"]).contains("In the hilltop"):
			bad.append([id, said])
	u.check(n == 88 and bad.is_empty(), "LA6: 88 places in a traveller's words", [n, bad])
	u.check(note.search("Ring of 7-13 weathered menhirs; sanctity +0.2 inside at dawn.") != null and note.search("Timber post-mill on a rise; 3 km off") != null, "LA6: planted: a design note is caught")
