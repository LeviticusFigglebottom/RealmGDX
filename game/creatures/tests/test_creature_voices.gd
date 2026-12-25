extends SceneTree
## Lane creatures: the animals' voices (CreatureVoices, data/ai/animal_voices.json), in the real Living Valley.
##   DATA     every call has its cues on disk and in the manifest, a level, a reach and a caption that fits
##   FARM     ten minutes standing by the farm: calls are heard, seldom, from where the animals stand, never the same
##            cue twice running, never two of a species close together, and few captions
##   EVENTS   a hen scared off, a dog that greets, a cockerel's crow, a herd that bolts, the pack's howl
##   NIGHT    the farm sleeps quietly
##   SETTINGS calls go out on the SFX bus, and no caption is shown to a player who has switched them off
## Run: godot --headless --path game --script res://creatures/tests/test_creature_voices.gd

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail := "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s - %s" % [gate, label, detail])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s - %s" % [gate, label, detail])


func _data() -> void:
	var names := {}
	for f: String in ["res://audio/creature_sounds.json", "res://audio/mount_sounds.json"]:
		for e: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string(f)) as Dictionary)["sounds"]:
			names[String(e["name"])] = true
	var doc := AiData.load_doc("animal_voices")
	var bad: Array[String] = []
	var calls := 0
	for sp: String in doc["species"]:
		var row: Dictionary = doc["species"][sp]
		for c: String in (row.get("clips", {}) as Dictionary).values():
			if not row.has(c):
				bad.append("%s has no call %s" % [sp, c])
		for kind: String in row:
			if not (row[kind] is Dictionary) or not (row[kind] as Dictionary).has("cue"):
				continue
			var v: Dictionary = row[kind]
			calls += 1
			for i in int(v.get("n", 1)):
				var cue := "%s_%d" % [v["cue"], i + 1]
				if not names.has(cue) or not FileAccess.file_exists("res://audio/sfx/%s.mp3" % cue):
					bad.append(cue)
			if float(v.get("db", 99.0)) > 0.0 or String(v.get("caption", "")).length() > 40:
				bad.append("%s/%s level or caption" % [sp, kind])
	_ok("DATA", "every call has its cues, a level and a caption that fits", bad.is_empty() and calls > 40, "%d calls, bad: %s" % [calls, bad])
	var mute: Array[String] = []
	for f: Dictionary in (AiData.load_doc("yard_animals")["flocks"] as Array):
		if not (doc["species"] as Dictionary).has(String(f["species"])):
			mute.append(String(f["species"]))
	for s: String in WildlifeHerds.CREATURE.values():
		if not (doc["species"] as Dictionary).has(s):
			mute.append(s)
	for r: Dictionary in SettlementAnimals.data()["rules"]:
		if not (doc["species"] as Dictionary).has(String(r["species"])) and String(r["species"]) not in mute and String(r["species"]) != "wild_gull":      # (gulls are the shore's own bed of sound)
			mute.append(String(r["species"]))
	_ok("DATA", "no animal of the yard or the wilds is without a voice", mute.is_empty(), str(mute))


func _count(v: CreatureVoices, species: String, kind: String) -> int:
	var n := 0
	for e in v.said:
		n += 1 if e["species"] == species and e["kind"] == kind else 0
	return n


func _run() -> void:
	_data()
	var tmp := OS.get_user_data_dir().path_join("test_creature_voices")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv := (ResourceLoader.load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	for _i in 4:
		await physics_frame
		await process_frame
	lv.set_process(false)
	lv.set_physics_process(false)
	var d := lv.ai_director
	var y := d.yard
	var ys: Array[YardAnimals] = [y]
	var wild := d.wildlife
	d.set_hour(11.0, 0)
	var cow: YardAnimals.Beast = null
	var hen: YardAnimals.Beast = null
	var cock: YardAnimals.Beast = null
	var dog: YardAnimals.Beast = null
	for b in y.beasts:
		match b.species:
			"cow": cow = b
			"hen": hen = b
			"cockerel": cock = b
			"dog": dog = b

	# ---- ten minutes by the farm
	var v := d.voices
	var bus := {}
	var heard := [0]
	lv.audio_bridge.bridge_event.connect(func(r: Dictionary) -> void:
		if r.get("category", &"") == &"animal":
			heard[0] += 1
			bus[r["bus"]] = true)
	var barn: Vector3 = lv.world.get_landmarks()["farmland_barn"]
	var ear := barn + Vector3(10.0, 0.0, -4.0)
	var none: Array = []
	var repeats := 0
	var crowded := 0
	var afar := 0
	var last_cue := {}
	var last_idle := {}
	var all := 0
	var feet := 0
	for _i in 6000:
		y.tick(0.1, none)
		lv.caption_strip._process(0.1)          # captions grow old by the same clock as the animals
		var before := v.said.size()
		var t0 := v.now
		v.tick(0.1, ear, "walk", false, ys, wild, null, null)
		for k in range(before if v.said.size() >= before else 0, v.said.size()):
			var e := v.said[k]
			if float(e["t"]) <= t0:
				continue
			if e["kind"] == "foot":
				feet += 1
				continue
			all += 1
			var fam := String(e["cue"]).rstrip("0123456789")
			var many := int(((AiData.load_doc("animal_voices")["species"][e["species"]] as Dictionary)[e["kind"]] as Dictionary).get("n", 1)) > 1
			repeats += 1 if many and last_cue.get(fam, &"") == e["cue"] else 0
			last_cue[fam] = e["cue"]
			afar += 1 if float(e["dist"]) > 120.0 else 0
			if e["kind"] == "idle":
				crowded += 1 if float(e["t"]) - float(last_idle.get(e["species"], -100.0)) < 4.9 else 0
				last_idle[e["species"]] = e["t"]
	var per_min := float(all) / 10.0
	_ok("FARM", "the farm is alive and not a din", per_min > 3.0 and per_min < 16.0, "%.1f calls a minute, %.1f footfalls; %s" % [per_min, feet / 10.0, v.counts])
	_ok("FARM", "no cue twice running, no two of a species on top of each other, none from beyond its reach", repeats == 0 and crowded == 0 and afar == 0, "%d, %d, %d" % [repeats, crowded, afar])
	_ok("FARM", "few captions", int(v.counts["captions"]) >= 2 and int(v.counts["captions"]) <= 14, "%d in ten minutes" % int(v.counts["captions"]))
	_ok("SETTINGS", "every call went through the sound bank on the SFX bus", heard[0] >= all and bus.keys() == [&"SFX"], "%d played on %s" % [heard[0], bus.keys()])

	# ---- events
	v.said.clear()
	hen.mode = YardAnimals.Mode.DO
	v.tick(0.1, Vector3(hen.pos.x + 3.0, hen.y, hen.pos.y), "walk", false, ys, wild, null, null)
	for _i in 6:
		y.tick(0.1, [{"pos": Vector3(hen.pos.x + 0.8, hen.y, hen.pos.y), "gait": "run"}])
		v.tick(0.1, Vector3(hen.pos.x + 3.0, hen.y, hen.pos.y), "run", false, ys, wild, null, null)
	_ok("EVENTS", "a hen that is run at squawks and beats her wings", _count(v, "hen", "alarm") + _count(v, "cockerel", "alarm") >= 1 and _count(v, "hen", "wings") + _count(v, "cockerel", "wings") >= 1)
	v.said.clear()
	var by_dog := Vector3(dog.pos.x + 4.0, dog.y, dog.pos.y)
	dog.mode = YardAnimals.Mode.GO
	v.tick(0.1, by_dog, "walk", false, ys, wild, null, null)
	dog.mode = YardAnimals.Mode.GREET
	v.tick(0.1, by_dog, "walk", false, ys, wild, null, null)
	v.tick(0.1, by_dog, "walk", false, ys, wild, null, null)
	_ok("EVENTS", "a dog that runs up whines, once", _count(v, "dog", "greet") == 1, "%d" % _count(v, "dog", "greet"))
	dog.mode = YardAnimals.Mode.DO
	v.said.clear()
	cock.mode = YardAnimals.Mode.DO
	cock.clip = "peck"
	var by_cock := Vector3(cock.pos.x + 6.0, cock.y, cock.pos.y)
	v.tick(0.1, by_cock, "walk", false, ys, wild, null, null)
	cock.clip = "crow"
	v.tick(0.1, by_cock, "walk", false, ys, wild, null, null)
	_ok("EVENTS", "the cockerel is heard as his crow begins", _count(v, "cockerel", "crow") == 1)
	v.said.clear()
	for _i in 200:                                    # in the country the herds are there where somebody walks
		wild.tick(0.1, [{"pos": Vector3.ZERO, "gait": "walk"}])
	var hind := wild.nearest("deer", Vector3.ZERO)
	var by_herd := Vector3(hind.pos.x + 12.0, hind.y, hind.pos.y)
	v.tick(0.1, by_herd, "run", false, ys, wild, null, null)
	var herd := 0
	for a in wild.animals:
		herd += 1 if a.herd == hind.herd else 0
	wild.notify_arrow_impact(Vector3(hind.pos.x, hind.y, hind.pos.y))
	for _i in 12:
		wild.tick(0.1, [{"pos": by_herd, "gait": "sneak"}])
		v.tick(0.1, by_herd, "run", false, ys, wild, null, null)
	_ok("EVENTS", "a herd that bolts gives one warning, not one each, and its hooves are heard", _count(v, "deer", "alarm") == 1 and _count(v, "deer", "foot") >= 1 and herd > 1, "%d deer, %d hoofbeats" % [herd, _count(v, "deer", "foot")])
	v.said.clear()
	var pack: Array = lv.combat_encounters.get(&"_wolves")
	var lead: Dictionary = pack[0]
	var by_pack := (lead["pos"] as Vector3) + Vector3(8.0, 0.0, 0.0)
	v.tick(0.1, by_pack, "walk", false, [] as Array[YardAnimals], null, null, lv.combat_encounters)
	lead["state"] = "howl"
	v.tick(0.1, by_pack, "walk", false, [] as Array[YardAnimals], null, null, lv.combat_encounters)
	lead["state"] = "active"
	v.tick(0.1, by_pack, "walk", false, [] as Array[YardAnimals], null, null, lv.combat_encounters)
	var howl := {}
	for e in v.said:
		howl = e if e["kind"] == "alarm" else howl
	_ok("EVENTS", "the pack's leader howls, with its caption, and snarls as it springs", _count(v, "wolf", "alarm") == 1 and _count(v, "wolf", "strike") == 1 and String(howl.get("caption", "")) != "", str(howl.get("caption", "")))
	# ---- the fight's own calls: a growl as the wind-up begins (once), a yelp when hurt, a whimper as it dies
	v.said.clear()
	var far_off := Vector3(9000.0, 0.0, 9000.0)
	var hind_ := func(run: bool, at: float) -> Array: return [[901, "deer", far_off + Vector3(at, 0.0, 0.0), run], [902, "", far_off, run]]
	v.tick(5.0, far_off, "walk", false, [] as Array[YardAnimals], null, null, null)      # the herd above has just barked: a kind does so once in 4 s
	v.tick(0.1, far_off, "walk", false, [] as Array[YardAnimals], null, null, null, hind_.call(false, 10.0))
	var before := _count(v, "deer", "alarm")
	for i in 6:
		v.tick(0.1, far_off, "walk", false, [] as Array[YardAnimals], null, null, null, hind_.call(true, 10.0 + 0.8 * float(i)))
	_ok("EVENTS", "the country's herds are heard: a hind barks once as she bolts, and her hooves (planted: at rest none, and one without a voice says nothing)",
		before == 0 and _count(v, "deer", "alarm") == 1 and _count(v, "deer", "foot") >= 1 and v.said.all(func(e: Dictionary) -> bool: return e["species"] != ""), "%d calls" % v.said.size())
	v.said.clear()
	var hp0 := float(lead["hp"])
	var no_yards: Array[YardAnimals] = []
	lead["state"] = "windup"
	for _i in 3:
		v.tick(0.1, by_pack, "walk", false, no_yards, null, null, lv.combat_encounters)
	lead["state"] = "staggered"
	lead["hp"] = hp0 - 10.0
	v.tick(0.1, by_pack, "walk", false, no_yards, null, null, lv.combat_encounters)
	lead["alive"] = false
	lead["hp"] = 0.0
	v.tick(0.1, by_pack, "walk", false, no_yards, null, null, lv.combat_encounters)
	v.tick(0.1, by_pack, "walk", false, no_yards, null, null, lv.combat_encounters)
	var cues := []
	for e in v.said:
		cues.append(String(e["cue"]))
	# The wind-up is the combat tell's (impact_feel.json telegraph_tell.by_kind wolf -> wolf_growl_1, Lead ruling
	# 2026-12-18), so CreatureVoices leaves the growl to it: the hurt yelp and the dying whimper are ours.
	_ok("FIGHT", "a wolf yelps when hurt and whimpers once as it dies; its growl at the wind-up is the combat tell's",
		v.told.has("wolf") and _count(v, "wolf", "windup") == 0 and _count(v, "wolf", "hurt") == 1 and _count(v, "wolf", "kill") == 1 and "wolf_yelp_1" in cues and "wolf_whimper_1" in cues, str(cues))
	lead["alive"] = true
	lead["hp"] = hp0
	# a dungeon's beasts, as a bestiary's rows give them: the spider hisses as it rears, shrieks when hurt and dying
	v.said.clear()
	var at := by_pack + Vector3(3.0, 0.0, 0.0)
	var spider := {"id": "barrow_spider_t", "kind": "giant_spider", "pos": at, "state": "chase", "hp": 60.0, "fallen": false}
	var rat := {"id": "barrow_rat_t", "kind": "no_such_beast", "pos": at, "state": "windup", "hp": 5.0, "fallen": false}
	v.fighters = func() -> Array: return [spider, rat]
	v.tick(0.1, by_pack, "walk", false, no_yards, null, null, null)
	spider["state"] = "windup"
	v.tick(0.1, by_pack, "walk", false, no_yards, null, null, null)
	spider["hp"] = 40.0
	v.tick(0.1, by_pack, "walk", false, no_yards, null, null, null)
	spider["hp"] = 30.0                        # a second cut within the gap is not a second shriek
	v.tick(0.1, by_pack, "walk", false, no_yards, null, null, null)
	spider["fallen"] = true
	spider["hp"] = 0.0
	v.tick(0.1, by_pack, "walk", false, no_yards, null, null, null)
	v.fighters = Callable()
	cues.clear()
	for e in v.said:
		cues.append(String(e["cue"]))
	_ok("FIGHT", "a barrow spider shrieks once when hurt and as it dies (its hiss at the wind-up is the combat tell's); a kind with no row is silent",
		v.told.has("giant_spider") and cues == ["spider_shriek_1", "spider_shriek_1"], str(cues))
	# combat-feel's sound tell naming the species' own wind-up cue takes the wind-up over: it is not said twice
	var cv := CreatureVoices.new(1)
	var handed := cv.told.has("giant_spider") and cv.told.has("wolf")
	var sp_u := {"id": "barrow_spider_u", "kind": "giant_spider", "pos": at, "state": "chase", "hp": 60.0, "fallen": false}
	cv.fighters = func() -> Array: return [sp_u]
	cv.tick(0.1, by_pack, "walk", false, no_yards, null, null, null)
	sp_u["state"] = "windup"
	cv.tick(0.1, by_pack, "walk", false, no_yards, null, null, null)
	cv.fighters = Callable()
	_ok("FIGHT", "a wind-up the combat tell already voices is not voiced again (the tells name the growl and the hiss)", handed and cv.said.is_empty(), str(cv.said))
	lead["state"] = "patrol"

	# ---- night
	d.set_hour(23.0, 0)
	for _i in 600:
		y.tick(0.1, none)
		v.tick(0.1, ear, "sneak", true, ys, null, null, null)
	v.said.clear()
	for _i in 3000:
		y.tick(0.1, none)
		v.tick(0.1, ear, "sneak", true, ys, null, null, null)
	var woke := 0
	for e in v.said:
		woke += 1 if e["species"] in ["cow", "sheep", "goat", "pig", "hen", "cockerel"] and e["kind"] in ["idle", "crow", "alarm"] else 0
	_ok("NIGHT", "five minutes of the night: nothing on the farm calls but a dog or a cat", woke == 0, "%d calls in all" % v.said.size())

	# ---- settings
	var bank := lv.sound_bank
	lv.prefs_store.set_pref(lv.local_slot, "accessibility.bark_captions", false)
	var shown := bank.captions_for_slot(lv.local_slot).size()
	d._animal_sound(&"cow_moo_1", ear, -10.0, 60.0, 1.0, "A cow lows")
	var off := bank.captions_for_slot(lv.local_slot).size() - shown
	lv.prefs_store.set_pref(lv.local_slot, "accessibility.bark_captions", true)
	d._animal_sound(&"cow_moo_1", ear, -10.0, 60.0, 1.0, "A cow lows")
	var on := bank.captions_for_slot(lv.local_slot).size() - shown
	_ok("SETTINGS", "captions follow the player's setting", off == 0 and on == 1, "off %d, on %d" % [off, on])

	v = null
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	for _i in 4:
		await process_frame
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_ok("ORPHANS", "none after the valley is freed", orphans == 0, str(orphans))
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)
