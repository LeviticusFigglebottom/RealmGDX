extends SceneTree
## The whole of a mod's stay in one journey: the example mod (tools/mod_lint/examples/heathland_kit) is met in a new world,
## saved, taken out, lived without, and put back. docs/MODDING.md "From a copy to a world and back" is this walk in words.
##
## Four parts, each a start of the game of its own (a child process), so that the mod is turned on and off as a player does it:
## by the list in the mods folder, read once when the game starts. No cache is dropped by hand and no country switch is set:
## the country is the one every new journey has.
##   play   the mod is on. Title, New Journey, the mod's own realm, Begin
##     PW1  he walks on the mod's land: the ground is it, the name on the screen is one of its names
##     PW2  the mod's beast is there, alive, with its own body; it comes for him, his blade meets it under its name, it falls
##     PW3  a mouth of the mod's kind of dungeon: the prompt names it, the key takes him in, the place names it again
##     PW4  three of its errands are taken from the board, one is done and paid with a thing and a spell of the mod's; the game is
##          saved on the heath, and once more down in the cutting
##   off    the mod is out. Continue
##     PW5  the journey opens and the screen says which mod is off and what went with it
##     PW6  no beast, bed, kind of dungeon, errand or spell of it is left; where its land lay the ground is in its neighbour's
##          looks; its open errands wait, with words, and what he was given is still his
##     PW7  it saves, and that save opens; the save made down in the cutting opens too, in a place of the game's own
##   fresh  a new journey with the mod out shows nothing of it and says nothing of it, nor does its save
##   on     the mod is back: the same save has it all again, and the errand can be handed in
## Each check has its planted fault beside it ("planted"): the same question where the answer must be no.
##
## What is a player's command and what is not: the title's, New Journey's and the board's buttons are pressed as a click presses
## them; E, F5, F9 and the blade are input events; walking is a step a frame along the ground (tests/townlife/town_drive.gd).
## He is SET DOWN near the heath, the mouth and the board: the way there on foot is not walked here. His health is kept up in the
## fight. The timber is bought by the market's own order, without the way to the stall. Coming up from the cutting is done by setting him down at its mouth.
##   godot --headless --path game --script res://tests/modkit/test_pack_whole_e2e.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const TD := preload("res://tests/townlife/town_drive.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const LandRows := preload("res://world/region/land_rows.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const F := preload("res://world/grammar/voxel_terrain_field.gd")
const PACK := "heathland_kit"
const MOD_NAME := "Heathland kit"
const REALM := "burnt_moors"
const SEED := 3
const LAND := "ember_heath"
const BEAST := "smoulderback"
const PEOPLE := "heathkin"
const KIND := "peat_cutting"
const LAIR := "smoulder_bed"
const WORD := "errand_word_of_the_fires"
const LOOK := "errand_stones_on_the_moor"
const PEAT := "errand_peat_for_the_hearth"
const CHARM := "heath_charm"
const TAG := "pack_whole"

var u: Object
var d: TD
var v: LivingValley
var said := {}                      # every different line the notice on the screen has shown


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _go() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			await _part(a.trim_prefix("part="))
			return
	u = U.new("pack_whole_e2e")
	var mods := OS.get_user_data_dir().path_join("whole_mods")
	FD._rm_tree(OS.get_user_data_dir().path_join("town_drive_" + TAG))
	_copy_tree(ProjectSettings.globalize_path("res://").path_join("../tools/mod_lint/examples").path_join(PACK).simplify_path(), mods.path_join(PACK))
	OS.set_environment("REALM_MODS_DIR", mods)
	OS.set_environment("REALM_NO_MODS", "")
	for step: Array in [["play", [PACK]], ["off", []], ["fresh", []], ["on", [PACK]]]:
		var f := FileAccess.open(mods.path_join("enabled.json"), FileAccess.WRITE)
		f.store_string(JSON.stringify({"format": "realm-pack-enabled/1", "enabled": step[1]}))
		f.close()
		var out: Array = []
		var t0 := Time.get_ticks_msec()
		var rc := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script",
			"res://tests/modkit/test_pack_whole_e2e.gd", "--", "part=" + String(step[0])], out, true)
		print(String(out[0]))
		u.check(rc == 0 and String(out[0]).contains("TEST pack_whole_%s PASS" % step[0]) and not String(out[0]).contains("SCRIPT ERROR"),
			"part %s, a start of its own with %s: ends with %d after %d s" % [step[0], "the mod on" if not (step[1] as Array).is_empty() else "the mod off", rc, (Time.get_ticks_msec() - t0) / 1000])
		if rc != 0 and step[0] == "play":
			break                             # nothing was saved that the others could open
	quit(u.finish())


func _copy_tree(src: String, dst: String) -> void:
	DirAccess.make_dir_recursive_absolute(dst)
	for f: String in DirAccess.get_files_at(src):
		DirAccess.copy_absolute(src.path_join(f), dst.path_join(f))
	for s: String in DirAccess.get_directories_at(src):
		_copy_tree(src.path_join(s), dst.path_join(s))


func _part(which: String) -> void:
	u = U.new("pack_whole_" + which)
	d = TD.new(self, TAG if which != "fresh" else TAG + "_fresh")
	process_frame.connect(_listen)
	match which:
		"play":
			await _play()
		"off":
			await _off()
		"fresh":
			await _fresh()
		"on":
			await _on()
	print("    %.0f MB held" % (OS.get_static_memory_usage() / 1048576.0))
	if d.launcher != null and is_instance_valid(d.launcher):
		d.launcher.return_to_menu()
		await d.frames(4)
	await d.finish()
	quit(u.finish())


## The notice line of the screen, read every frame.
func _listen() -> void:
	if v == null or not is_instance_valid(v) or v.hud == null or not is_instance_valid(v.hud):
		return
	for line: String in v.hud._status_toast_lbl.text.split("\n"):
		if line.strip_edges() != "":
			said[line.strip_edges()] = true


func _heard(what: String) -> String:
	for line: String in said:
		if line.contains(what):
			return line
	return ""


## Waits for `cond`, `cap_s` seconds at most.
func _until(cond: Callable, cap_s: float) -> bool:
	var end := Time.get_ticks_msec() + int(cap_s * 1000.0)
	while not bool(cond.call()):
		if Time.get_ticks_msec() > end:
			return false
		await physics_frame
	return true


# ------------------------------------------------------------------ what there is of the mod, asked of the running game

func _design() -> RegionDesign:
	return v.world.region.design


## The lairs of the mod's beast in this country, nearest to the town first: [Vector2].
func _beds() -> Array:
	var out: Array = []
	var wm: WildMonsters = v.world.wild_monsters
	var cell := float((DataRoot.load_json("monsters/wilds.json") as Dictionary)["cell_m"])
	var r := ceili(_design().half / cell)
	for cx in range(-r, r):
		for cz in range(-r, r):
			var p := wm.plan(cx, cz)
			if String(p.get("species", "")) == BEAST:
				out.append(p["at"])
	out.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length() < b.length())
	return out


## The mouths whose dungeon is of kind `kind`: [entrance].
func _mouths(kind: String) -> Array:
	var reader: ValleySiteDungeons = v.world.site_dungeons if v.world.site_dungeons != null else ValleySiteDungeons.new(v.world)
	return (_design().entrances as Array).filter(func(e: Dictionary) -> bool:
		var site := reader.site_for_slot(int(e["slot"]))
		return not site.is_empty() and String((site["plan"] as Dictionary)["kind"]) == kind)


func _heath_share() -> float:
	var ds := _design()
	var n := 0
	for i in range(-20, 21):
		for j in range(-20, 21):
			n += 1 if ds.biome_at(i * ds.half / 21.0, j * ds.half / 21.0) == LAND else 0
	return n / 1681.0


func _land_names() -> Array:
	return ((DataRoot.load_json("world/region_names.json") as Dictionary)["biomes"] as Dictionary).get(LAND, [])


## The colour of the turf at `p` as the country draws it.
func _turf(p: Vector3) -> Color:
	return (v.world.region.look as RegionBiomeLook).ground_colour(p.x, p.y, p.z, F.Mat.MEADOW * 4, false, false)


## The place's name as the screen has it.
func _place_shown() -> String:
	return String(v.hud.get(&"_last_district_name"))


func _set_down(at: Vector3, face_to: Vector3) -> void:
	LJ.stand(v, at, face_to)
	await d.wait_ground()
	await d.frames(20)


func _to_mouth(e: Dictionary) -> String:
	var m: Vector2 = e["mouth"]
	var into := ((e["pos"] as Vector2) - m).normalized()
	var at := Vector3(m.x - into.x * 0.5, 0.0, m.y - into.y * 0.5)
	await _set_down(at, at + Vector3(into.x, 0.0, into.y) * 4.0)
	LJ.stand(v, at, at + Vector3(into.x, 0.0, into.y) * 4.0)
	await d.frames(10)
	return v.interact_prompt()


func _board() -> PackedStringArray:
	var at := ValleyDeeds.NOTICE_BOARD_POS
	await _set_down(Vector3(at.x, 0.0, at.z + 2.0), at)
	await LJ.press(self, v, &"interact")
	await d.frames(6)
	return LJ.card_ids(v)


func _shut() -> void:
	v.deeds_presenter.close_card()
	await d.frames(4)


static func _mods_errand(ids: PackedStringArray) -> bool:
	return Array(ids).any(func(i: String) -> bool: return [WORD, LOOK, PEAT].any(func(q: String) -> bool: return i.ends_with(q)))


## The mod's thing in his pack, by the name the pack's page shows; "" when it is not there.
func _charm() -> String:
	for it: ItemModel in v.session.m9_world.item_ledger.list_items(v.local_slot):
		if it.base_id == CHARM:
			return it.display_name
	return ""


func _objective(q: String) -> String:
	return String(v.session.quest_log.get_entry(v.local_slot, q).get("objective", ""))


func _save() -> bool:
	var p := v.quick_save_path()
	var was := FileAccess.get_sha256(p) if FileAccess.file_exists(p) else ""
	await LJ.press(self, v, &"quick_save")
	var ok := await _until(func() -> bool: return FileAccess.file_exists(p) and FileAccess.get_sha256(p) != was, 60.0)
	await d.frames(30)
	return ok


func _deep_copy() -> String:
	return d.tmp.path_join("down_in_the_cutting.kept")


# ------------------------------------------------------------------ play: the mod is on

func _play() -> void:
	var b := await d.boot("", SEED, {"preset": REALM})
	u.check(bool(b.get("ok", false)) and bool(b.get("preset_button", false)), "PW0 New Journey offers the mod's own realm, and the journey begins in it", b)
	if not bool(b.get("ok", false)):
		return
	v = d.v
	u.check(OS.get_environment("REALM_REGION") == "" and v.session.preset_name == REALM and v.world.region != null, "PW0 with no switch set there is a country round the town")
	await d.frames(30)
	u.check(_design().settlement_recs.all(func(r: Dictionary) -> bool: return String(r["culture"]) == PEOPLE), "PW0 its towns are the mod's people's")
	var whole: Dictionary = PackPresets.whole_doc(REALM)["overrides"]
	PackPresets.planted_folk = true
	u.check(not whole.has("culture.enabled") and (PackPresets.whole_doc(REALM)["overrides"] as Dictionary).has("culture.enabled"), "PW0 planted: told a list with the mod's people struck out, the history settles the game's own")
	PackPresets.planted_folk = false
	print("     towns: %s" % str(_design().settlement_recs.map(func(r: Dictionary) -> String: return "%s, %s, %s" % [r["name"], r["culture"], r["biome"]])))

	# PW4, first half: the board
	for q: String in [WORD, LOOK, PEAT]:
		var ids := await _board()
		u.check(ids.has("accept:" + q) and LJ.press_card(v, "accept:" + q), "PW4 the board offers %s and it is taken" % q, ids)
		await d.frames(4)
		await _shut()
	u.check(_objective(WORD) != "" and _objective(LOOK) != "", "PW4 they are in the journal: %s" % _objective(WORD))
	v.session.surfaces.submit(v.local_slot, &"buy", {"source": &"market", "good": &"timber", "qty": 2})
	v.session.surfaces.flush()
	var done := await _board()
	u.check(done.has("turn_in:" + PEAT) and LJ.press_card(v, "turn_in:" + PEAT), "PW4 one is done and handed in", done)
	await d.frames(6)
	await _shut()
	u.check(_charm() == "Heath Charm" and v.session.quest_board.errand_book().learned_spells(v.local_slot).size() == 1, "PW4 it paid with a thing and a spell of the mod's: %s" % _charm())

	await _down()

	# PW1 and PW2: at the bed nearest to the town
	var beds := _beds().filter(func(b: Vector2) -> bool: return _design().biome_at(b.x, b.y) == LAND)      # one may lie over the border
	print("     heath %.2f of the country; smoulder beds at %s" % [_heath_share(), beds.slice(0, 6)])
	u.check(not beds.is_empty(), "PW2 the country has beds of the mod's beast: %d" % beds.size())
	if beds.is_empty():
		return
	var bed := Vector3((beds[0] as Vector2).x, 0.0, (beds[0] as Vector2).y)
	var at_town := v.player_actor.global_position
	var from := bed + Vector3(-bed.x, 0.0, -bed.z).normalized() * 32.0
	await _set_down(from, bed)
	await _until(func() -> bool: return _bed_lair() != null, 40.0)
	await d.run_to(from.lerp(bed, 0.25), bed)
	await d.frames(60)
	var p := v.player_actor.global_position
	u.check(_design().biome_at(p.x, p.z) == LAND, "PW1 he stands on the mod's land at %s" % p.snapped(Vector3.ONE), _design().biome_at(p.x, p.z))
	u.check(_land_names().has(_place_shown()) and v.world.get_district_at(p) == _place_shown() and _turf(p).r > _turf(p).g * 1.4, "PW1 the turf is heather, and the screen names the place: %s" % _place_shown())
	u.check(not _land_names().has(v.world.get_district_at(Vector3.ZERO)) and _design().biome_at(at_town.x, at_town.z) != "", "PW1 planted: in the town it is another name (%s)" % v.world.get_district_at(Vector3.ZERO))
	await _fight()
	u.check(await _save(), "PW4 the game is saved, on the heath")
	var kept: Dictionary = v.session.packs_played
	u.check(String((kept.get(PACK, {}) as Dictionary).get("name", "")) == MOD_NAME, "PW4 the save says which mod was on", kept)
	u.check(_heard("is off") == "" , "PW4 planted: with the mod on nothing is said to be missing")


func _bed_lair() -> WildBestiary:
	for id: Variant in v.world.wild_monsters.lairs:
		var l: WildBestiary = v.world.wild_monsters.lairs[id]
		if l.species == BEAST:
			return l
	return null


func _fight() -> void:
	var lair := _bed_lair()
	u.check(lair != null and lair.alive_count() > 0 and lair.lair == LAIR, "PW2 the beasts are there, alive: %d" % (lair.alive_count() if lair != null else 0))
	if lair == null or lair.alive_count() == 0:
		return
	var one: Dictionary = lair.occupants[0]
	var own := MonsterLook.stature(String(one["figure"]))
	var parent := String((DataRoot.load_json("creatures/%s.json" % BEAST) as Dictionary)["extends"])
	u.check(String(one["figure"]) == BEAST and MonsterLook.has(BEAST) and float(own["height"]) < float(MonsterLook.stature(parent)["height"]), "PW2 with a body of its own, %.2f m high" % float(own["height"]))
	u.check(String(one["display_name"]) == "Smoulderback" and is_equal_approx((one["ai"] as MonsterAI).max_hp, 130.0) and float(one["recover_s"]) == 1.3,
		"PW2 under its own name and with its own strength: %s, %d" % [one["display_name"], int((one["ai"] as MonsterAI).max_hp)])
	var parent_row: Dictionary = lair.monster_data.resolve_species(parent)
	u.check(String(parent_row["archetype_id"]) != String((one["ai"] as MonsterAI).species_data["archetype_id"]), "PW2 planted: the beast its body comes from lives another way (%s)" % parent_row["archetype_id"])
	var vit: Object = v.player_actor.vitals
	var alive0 := lair.alive_count()
	var hurt := 0.0
	var woke := false
	var fled := false
	var named := ""
	var end := Time.get_ticks_msec() + 90000
	while lair.alive_count() == alive0 and Time.get_ticks_msec() < end:
		var foe: Dictionary = {}
		var best := INF
		for r: Dictionary in lair.occupants:
			if bool(r["alive"]):
				woke = woke or bool(r["awake"])
				fled = fled or (r["ai"] as MonsterAI).state == &"flee"
				var m := lair.cell_to_world(r["cell"]).distance_to(v.player_actor.global_position)
				if m < best:
					best = m
					foe = r
		hurt += maxf(0.0, float(vit.get(&"max_hp")) - float(vit.get(&"hp")))
		vit.set(&"hp", vit.get(&"max_hp"))
		var at := lair.cell_to_world(foe["cell"])
		if best > 1.7:
			var dir := at - v.player_actor.global_position
			dir.y = 0.0
			LJ.stand(v, v.player_actor.global_position + dir.normalized() * minf(best - 1.4, 7.0 / 60.0), at)
			await physics_frame
			continue
		LJ.face(v, at)
		Input.action_press(&"attack")
		await d.frames(3)
		Input.action_release(&"attack")
		await d.frames(18)
		if v.hud._target_name_lbl != null and v.hud._target_name_lbl.text != "":
			named = v.hud._target_name_lbl.text
	Input.action_release(&"attack")
	u.check(woke and (hurt > 0.0 or fled), "PW2 it wakes and comes for him: %d health lost to it%s" % [int(hurt), ", and it ran when it was badly hurt" if fled else ""])
	u.check(named.contains("Smoulderback"), "PW2 the screen names what his blade meets: %s" % named)
	u.check(lair.alive_count() == alive0 - 1, "PW2 one of %d falls to the blade" % alive0)
	await d.frames(30)


func _down() -> void:
	var mine := _mouths(KIND)
	mine.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["mouth"] as Vector2).length() < (b["mouth"] as Vector2).length())
	var words: Dictionary = ((ThemeData.load_json("dungeons/site_text.json") as Dictionary)["kinds"] as Dictionary).get(KIND, {})
	print("     mouths of the mod's kind: %s" % str(mine.map(func(e: Dictionary) -> Array: return [int(e["slot"]), e["poi"], e["mouth"]])))
	u.check(not mine.is_empty() and not words.is_empty(), "PW3 the country has a mouth of the mod's kind of dungeon")
	if mine.is_empty():
		return
	var e: Dictionary = mine[0]
	var kind_name := SiteSize.kind_name({"kind": KIND})
	var prompt := await _to_mouth(e)
	u.check(prompt.contains("[@interact]") and prompt.contains(kind_name), "PW3 the prompt names the place and its kind: %s" % prompt.replace("\n", " / "))
	u.check(not SiteSize.kind_name({"kind": "no_such_kind"}).contains(kind_name) and kind_name != "", "PW3 planted: a kind without words has no such line")
	await LJ.press(self, v, &"interact")
	await _until(func() -> bool: return v._in_dungeon and not SiteDescent.is_waiting(v), 180.0)
	await d.frames(40)
	var sd: ValleySiteDungeons = v.world.site_dungeons
	var slot := int(e["slot"])
	u.check(v._in_dungeon and ValleyWorld.dungeon_slot_at(v.player_actor.global_position) == slot, "PW3 the key takes him in")
	if not v._in_dungeon:
		return
	var room := String((sd.state(slot).get("built", {}) as Dictionary).get("entry", ""))
	var ban := sd.banner(slot, room, v.local_slot)
	u.check(String(ban.get("kind_label", "")).to_lower().contains(kind_name.to_lower()), "PW3 and inside it is named again: %s, %s" % [ban.get("title", ""), ban.get("kind_label", "")])
	u.check(await _save(), "PW4 a save is made down there")
	DirAccess.copy_absolute(v.quick_save_path(), _deep_copy())
	await LJ.press(self, v, &"interact")          # at the mouth inside: the way out
	await _until(func() -> bool: return not v._in_dungeon, 20.0)
	if v._in_dungeon:
		await _to_mouth(e)
	await d.frames(20)
	u.check(not v._in_dungeon, "PW3 and he comes out again")


# ------------------------------------------------------------------ the mod is off

func _continue() -> bool:
	d.tmp = OS.get_user_data_dir().path_join("town_drive_" + d.tag)
	d.launcher = FD.make_launcher(self, d.tmp, d.tag)
	await d.frames(6)
	var btn := d.launcher.menu_node.find_child("ContinueButton", true, false) as Button
	if btn == null or btn.disabled:
		return false
	btn.pressed.emit()
	var up := await _until(func() -> bool: return d.launcher.active_world is LivingValley and bool((d.launcher.active_world as LivingValley).get(&"_ready_done")), 300.0)
	if up:
		v = d.launcher.active_world as LivingValley
		d.v = v
		await d.wait_ground()
		await d.frames(30)
	return up


## Every way the mod could still show in the running game; [] when none does.
func _left_of_it() -> Array:
	var out: Array = []
	if not _land_names().is_empty() or LandRows.name_of(LAND) != "" or not RegionBiomeLook.load_looks()["biomes"].get(LAND, {}).is_empty():
		out.append("its land has a name or looks of its own")
	if not _beds().is_empty() or _bed_lair() != null:
		out.append("its beasts have beds")
	if bool(v.world.wild_monsters._data().resolve_species(BEAST).get("ok", false)) or MonsterLook.has(BEAST):
		out.append("the beast is known")
	if not _mouths(KIND).is_empty() or ((SiteDungeonPlanner.theme_kinds()["kinds"]) as Dictionary).has(KIND):
		out.append("its kind of dungeon has a mouth")
	var book: ValleyErrands = v.session.quest_board.errand_book()
	if not book.row(WORD.trim_prefix("errand_")).is_empty() or not book.learned_spells(v.local_slot).is_empty():
		out.append("its errands or its spell are there")
	if ((DataRoot.load_json("monsters/loot.json") as Dictionary)["items"] as Dictionary).has("cinder_tusk"):
		out.append("its things are known")
	return out


func _missing_said() -> void:
	await _until(func() -> bool: return _heard("The mod \"%s\" is off" % MOD_NAME) != "", 15.0)
	var line := _heard("The mod \"%s\" is off" % MOD_NAME)
	u.check(line.contains("beasts") and line.contains("deep places") and line.contains("errands") and line.contains("goes on"), "PW5 the screen says which mod is off and what went with it: %s" % line)
	for l: String in said:
		if l.contains("is off"):
			print("     said: %s" % l)


func _off() -> void:
	var ok := await _continue()
	u.check(ok, "PW5 the mod is off: Continue opens the journey")
	if not ok:
		return
	u.check(v.session.preset_name == REALM, "PW5 it is that journey")
	await _missing_said()
	var p := v.player_actor.global_position
	u.check(absf(p.y - v.world.ground_y_at(p.x, p.z)) < 1.5 and not v._in_dungeon, "PW5 he stands on the ground, where the heath was: %s" % p.snapped(Vector3.ONE))
	var left := _left_of_it()
	u.check(left.is_empty(), "PW6 nothing of the mod is left in the country", left)
	var likes := String(((CultureRegistry.kept_land(LAND)["placement"] as Dictionary)["adjacency"] as Dictionary)["prefers"][0])
	var looks: Dictionary = (v.world.region.look as RegionBiomeLook).looks["biomes"]
	u.check(not (_turf(p).r > _turf(p).g * 1.4) and looks.get(LAND, {}) == looks[likes], "PW6 the ground is there, in the looks of the land it liked beside it (%s), and the place is called %s" % [likes, _place_shown()], _turf(p))
	for q: String in [WORD, LOOK]:
		u.check(_objective(q).contains("a mod that is off"), "PW6 the journal says of %s: %s" % [q, _objective(q)])
	u.check(String(v.session.quest_log.get_entry(v.local_slot, PEAT).get("status", "")) == "completed" and _charm() == "Heath Charm", "PW6 what he did is done, and what he was given is in his pack under its name: %s" % _charm())
	var ids := await _board()
	u.check(not _mods_errand(ids), "PW6 the board has none of its errands", ids)
	await _shut()
	u.check(await _save(), "PW7 it saves without the mod")
	said.clear()
	await LJ.press(self, v, &"quick_load")
	await _until(func() -> bool: return _heard(LJ.ScreenWordsT.w("valley.living.journey_restored")) != "", 120.0)
	await d.wait_ground()
	await d.frames(20)
	u.check(_heard(LJ.ScreenWordsT.w("valley.living.journey_restored")) != "" and _left_of_it().is_empty() and v.session.packs_played.has(PACK), "PW7 and that save opens, and still knows which mod it was", [said.keys(), _left_of_it()])
	# the save made down in the cutting
	var good := v.quick_save_path() + ".good"
	DirAccess.copy_absolute(v.quick_save_path(), good)
	DirAccess.copy_absolute(_deep_copy(), v.quick_save_path())
	said.clear()
	await LJ.press(self, v, &"quick_load")
	await _until(func() -> bool: return _heard(LJ.ScreenWordsT.w("valley.living.journey_restored")) != "", 180.0)
	await d.wait_ground()
	await d.frames(60)
	var a := v.player_actor.global_position
	print("     opened down there: in a dungeon %s, at %s, called %s" % [v._in_dungeon, a.snapped(Vector3.ONE), _place_shown()])
	u.check(_heard(LJ.ScreenWordsT.w("valley.living.journey_restored")) != "" and _left_of_it().is_empty(), "PW7 the save made down in the cutting opens, with nothing of the mod", [said.keys(), _left_of_it()])
	await d.frames(60)
	u.check(a.distance_to(v.player_actor.global_position) < 1.0 and v.player_actor.downed_t < 0.0, "PW7 he stands firm there")
	if v._in_dungeon:
		var slot := ValleyWorld.dungeon_slot_at(a)
		var sd: ValleySiteDungeons = v.world.site_dungeons
		var room := String((sd.state(slot).get("built", {}) as Dictionary).get("entry", ""))
		u.check(String(sd.banner(slot, room, v.local_slot).get("title", "")) != "" and a.distance_to(v.world.dungeon_entry(slot).origin) < 4.0, "PW7 at the way out of a place of the game's own: %s, %s" % [_place_shown(), sd.banner(slot, room, v.local_slot).get("kind_label", "")])
		await LJ.press(self, v, &"interact")
		u.check(await _until(func() -> bool: return not v._in_dungeon, 30.0), "PW7 and the key takes him up into the daylight", v.interact_prompt())
	SiteKept.planted_strange = true
	v.session.site_dungeon_roster = {}
	u.check(_mouths(KIND).size() == 1, "PW7 planted: a plan of the mod's kind laid all the same is a mouth of a kind nobody knows")
	SiteKept.planted_strange = false
	v.session.site_dungeon_roster = {}
	DirAccess.copy_absolute(good, v.quick_save_path())
	DirAccess.remove_absolute(good)


func _fresh() -> void:
	var b := await d.boot("", SEED, {"preset": REALM})
	u.check(bool(b.get("ok", false)) and not bool(b.get("preset_button", true)), "PW8 the mod is out: its realm is not on New Journey's page, and a journey begins in one of the game's", b)
	if not bool(b.get("ok", false)):
		return
	v = d.v
	await d.frames(120)
	u.check(_left_of_it().is_empty(), "PW8 it has nothing of the mod", _left_of_it())
	var ids := await _board()
	u.check(not ids.is_empty() and not _mods_errand(ids), "PW8 nor has the board", ids)
	await _shut()
	u.check(await _save() and v.session.packs_played.is_empty() and _heard("is off") == "", "PW8 nor its save, and nobody speaks of a mod", said.keys())


func _on() -> void:
	var ok := await _continue()
	u.check(ok, "PW9 the mod is back: Continue opens the same save")
	if not ok:
		return
	await d.frames(120)
	u.check(_heard("is off") == "", "PW9 nothing is said to be missing", said.keys())
	u.check(v.session.quest_board.errand_book().learned_spells(v.local_slot).size() == 1, "PW9 he has the mod's spell again")
	var bed: Vector2 = _beds()[0] if not _beds().is_empty() else Vector2.ZERO
	u.check(_land_names().has(v.world.get_district_at(Vector3(bed.x, 0.0, bed.y))) and not _beds().is_empty() and _mouths(KIND).size() > 0 and MonsterLook.has(BEAST), "PW9 land, beasts and mouth are there again")
	u.check(_left_of_it().size() == 6, "PW9 planted: asked with the mod on, the question of PW6 finds it all", _left_of_it())
	u.check(not _objective(WORD).contains("a mod that is off") and _objective(WORD).contains("Orin"), "PW9 the errand has its own words back: %s" % _objective(WORD))
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	var stones := pl.pos_of(v, "standing_stones")
	await _set_down(stones + Vector3(14.0, 0.0, 0.0), stones)
	await LJ.walk_to(self, v, stones, 1.5)
	await d.frames(60)
	var ids := await _board()
	u.check(ids.has("turn_in:" + LOOK) and LJ.press_card(v, "turn_in:" + LOOK), "PW9 he finds the stones he was sent to, and the board takes the errand", ids)
	await d.frames(6)
	u.check(String(v.session.quest_log.get_entry(v.local_slot, LOOK).get("status", "")) == "completed", "PW9 it is done")
	u.check(not ids.has("turn_in:" + WORD), "PW9 planted: the one he has not done is not taken")
