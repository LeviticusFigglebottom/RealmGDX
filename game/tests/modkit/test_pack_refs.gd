extends SceneTree
## What a pack names must exist, and what a maker and a player are told about a pack (docs/MODDING.md; cloud T).
##   R1  the game refuses an errand, a loot row and a piece of the second setting's work that name a good, an item, a hoard or a
##       spell that is not there, in plain words, and serves the rest of the pack; what the pack brings itself is there
##   R2  the base prices mod_lint reckons by are the game's own (ValleySurfaces.BASE_PRICES)
##   R3  the title says a line when a pack that is turned on could not be used, or not whole; and none when all is well
##   R4  the Mods page, reached and worked by keys from the title: where the folder lies on this disk, a button that opens it
##       (without a screen it opens nothing and names the folder), and which of a pack's rows a journey without the country would lack
##   Planted: with the rule off the unicorn errand is on offer; the line is not there once the broken pack is off
##   godot --headless --path game --script res://tests/modkit/test_pack_refs.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const Drive := preload("res://themes/tests/camp_drive.gd")
const Refs := preload("res://core/packs/data_pack_refs.gd")
const UNICORN := {"errands": [
	{"id": "horn", "title": "A Horn", "objective": "Bring a horn.", "goal": {"good": "unicorn", "count": 1}, "reward": {"pay": 9}},
	{"id": "wood", "title": "Wood", "objective": "Bring wood.", "goal": {"good": "timber", "count": 1}, "reward": {"pay": 40, "hoard": "mane_hoard"}},
	{"id": "light", "title": "Light", "objective": "Bring wood.", "goal": {"good": "timber", "count": 1}, "reward": {"pay": 40, "spell": "horn_light"}}]}
const LOOT := {"items": {"mane": {"tags": ["luxury"], "value": 3.0, "uses": ["trophy"], "doc": "d", "stack": 1, "unique": true}}, "hoards": {
	"mane_hoard": {"rolls": [1, 1], "table": [{"item": "mane", "weight": 1, "count": [1, 1]}], "doc": "d"},
	"horn_hoard": {"rolls": [1, 1], "table": [{"item": "unicorn", "weight": 1, "count": [1, 1]}], "doc": "d"}}}

var u: Object
var d: Drive
var _mods := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _write(rel: String, doc: Variant) -> void:
	var p := _mods.path_join(rel)
	DirAccess.make_dir_recursive_absolute(p.get_base_dir())
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(doc if doc is String else JSON.stringify(doc))
	f.close()


func _pack(id: String, files: Dictionary, more := {}) -> void:
	_write(id + "/pack.json", {"format": "realm-pack/1", "id": id, "name": id.capitalize(), "version": "1.0.0"}.merged(more))
	for rel: String in files:
		_write(id + "/data/" + rel, files[rel])


func _on(ids: Array) -> void:
	_write("enabled.json", {"format": "realm-pack-enabled/1", "enabled": ids})
	DataPacks.reset()


## The mod's own errands among those on offer (the game has some of its own beside them).
func _theirs() -> Array:
	return ValleyErrands.new().rows().map(func(r: Dictionary) -> String: return String(r.id)).filter(func(id: String) -> bool: return id in ["wood", "horn", "light"])


func _reasons() -> Array:
	return (DataPacks.report()["events"] as Array).filter(func(e: Dictionary) -> bool: return String(e.severity) == "error").map(func(e: Dictionary) -> String: return "%s: %s" % [e.id, e.reason])


func _title() -> String:
	if d.launcher != null:
		d.launcher.queue_free()
		await d.frames(4)
	d.launcher = Drive.FD.make_launcher(self, OS.get_user_data_dir().path_join("camp_drive"), "packrefs")
	await d.frames(6)
	var l := d.launcher.menu_node.find_child("ModsRefusedLabel", true, false) as Label
	return l.text if l != null and l.is_visible_in_tree() else ""


func _go() -> void:
	u = U.new("pack_refs")
	d = Drive.new(self)
	_mods = OS.get_user_data_dir().path_join("pack_refs_mods")
	DirAccess.make_dir_recursive_absolute(_mods)
	OS.set_environment("REALM_MODS_DIR", _mods)
	OS.set_environment("REALM_NO_MODS", "")

	# R1
	_pack("unicorns", {"quests/errands.json": UNICORN, "monsters/loot.json": LOOT})
	_on(["unicorns"])
	var ids := _theirs()
	var why := _reasons()
	u.check(ids == ["wood"], "R1: of three errands the one that names only what is there is on offer", ids)
	u.check(why.any(func(t: String) -> bool: return t.begins_with("horn: there is no good 'unicorn'") and t.contains("timber")) and why.any(func(t: String) -> bool: return t.contains("no spell 'horn_light'")),
		"R1: and the others are refused in plain words", why)
	var hoards: Dictionary = (DataRoot.load_json("monsters/loot.json") as Dictionary)["hoards"]
	u.check(hoards.has("mane_hoard") and not hoards.has("horn_hoard") and hoards.size() > 5 and why.any(func(t: String) -> bool: return t.contains("no item 'unicorn'")), "R1: so is a hoard with a thing in it that nobody made")
	Refs.planted_off = true
	DataPacks.reset()
	u.check(_theirs().size() == 3 and _reasons().is_empty(), "planted: with the rule off the unicorn is asked for")
	Refs.planted_off = false
	_pack("horn_work", {"themes/prehistoric/quests/work.json": {"works": [{"id": "horn", "giver": "bone_lodge", "title": "A Horn", "need": {"good": "unicorn", "count": 1}, "objective": "o",
		"ends": [{"id": "horn_in", "at": "bone_lodge", "text": "t", "take": {"unicorn": 1}, "line": "l"}]}]}}, {"themes": ["prehistoric"]})
	_on(["horn_work"])
	DataPacks.set_active_theme("prehistoric")
	var works: Array = (DataRoot.load_json("themes/prehistoric/quests/work.json") as Dictionary)["works"]
	why = _reasons()
	u.check(works.size() > 5 and not works.any(func(w: Dictionary) -> bool: return String(w.id) == "horn") and why.any(func(t: String) -> bool: return t.contains("no good 'unicorn' (need.good)")), "R1: a piece of work for a good its setting has not is refused too", why)
	DataPacks.set_active_theme("")

	# R2
	var rules: Dictionary = DataRoot.load_core_json("packs/registries.json")
	var prices: Dictionary = rules["market"]["base_price"]
	var same := prices.size() == ValleySurfaces.BASE_PRICES.size()
	for g: Variant in ValleySurfaces.BASE_PRICES:
		same = same and int(prices.get(String(g), -1)) == int(ValleySurfaces.BASE_PRICES[g])
	u.check(same, "R2: mod_lint reckons by the game's own base prices", prices)

	# R3
	_write("broken/pack.json", "{ not json")
	_on(["broken", "unicorns"])
	var line := await _title()
	u.check(line.begins_with("2 mods ("), "R3: the title says it: %s" % line)
	_on(["unicorns"])
	line = await _title()
	u.check(line.contains("Unicorns") and line.contains("Mods page"), "R3: with one it is named: %s" % line)
	_on([])
	line = await _title()
	u.check(line == "", "planted: with the broken ones off there is no such line", line)

	# R4
	_pack("new_land", {"biomes/_index.json": {"biomes": []}, "quests/errands.json": {"errands": []}})
	var menu := d.launcher.menu_node
	u.check(await d.press_named(menu, "ModsLinkButton"), "R4: the Mods page, by keys")
	await d.until(func() -> bool: return menu.mod_manager != null and menu.mod_manager.is_visible_in_tree(), 10.0)
	await d.frames(6)
	d.seen.clear()
	d.look()
	var all := "\n".join(PackedStringArray(d.seen.keys())).replace("\u200b", "")
	u.check(all.contains(_mods), "R4: it says where the folder lies: %s" % _mods, all if not all.contains(_mods) else "")
	var where := "met in the country round the town"
	u.check(all.contains(where) != RegionSwitch.on(), "R4: and which rows the next journey would not have, for want of a country (none, when it has one)")
	OS.set_environment("REALM_REGION", "0")
	var none := DataPacks.wide_country({"biomes/x.json": "", "monsters/species.json": ""})
	OS.set_environment("REALM_REGION", "")
	u.check(none.begins_with("land, beasts: " + where) and DataPacks.wide_country({"biomes/x.json": ""}) == "", "R4 planted: a next journey without a country would be told: %s" % none)
	var b: Button = null
	for x: Node in menu.mod_manager.find_children("*", "Button", true, false):
		if (x as Button).is_visible_in_tree() and (x as Button).text == UiPanelModel.shared_strings().tr_key("ledger.verb.open_mods_folder"):
			b = x
	var got := b != null and await d.arrow_to(b)
	d.seen.clear()
	await d.tap(KEY_ENTER)
	await d.frames(8)
	d.look()
	all = "\n".join(PackedStringArray(d.seen.keys())).replace("\u200b", "")
	u.check(got and all.contains("The mods folder is " + _mods), "R4: the button answers Enter; without a screen it only names the folder", [got, all.left(600)])
	var m := SettingsModsSaveModel.new(null, 0, null, true, "user://pack_refs_new")
	var r := m.open_mods_folder()
	u.check(bool(r.ok) and not bool(r.result.opened) and DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("user://pack_refs_new")) and not m.mods_folder().begins_with("user://"), "R4: a folder that was not there is made: %s" % m.mods_folder(), r)
	quit(u.finish())
