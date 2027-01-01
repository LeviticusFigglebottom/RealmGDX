extends SceneTree
## Lane creatures: the animals' voices (CreatureVoices, data/ai/animal_voices.json), in the real Living Valley.
##   DATA     every call has its cues on disk and in the manifest, a level, a reach and a caption that fits
##   FARM     ten minutes standing by the farm: calls are heard, seldom, from where the animals stand, never the same
##            cue twice running, never two of a species close together, and few captions
##   EVENTS   a hen scared off, a dog that greets, a cockerel's crow, a herd that bolts, the pack's howl
##   COUNTRY  the beasts of the lands: a rattle that goes on while the snake stands its ground, a herd with one voice, the young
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
	for f: String in ["res://audio/creature_sounds.json", "res://audio/mount_sounds.json", "res://audio/sounds.json"]:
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


const SILENT := ["cave_beast", "wild_lizard", "storm_eel", "floating_jellyfish", "glow_snail", "stag_beetle", "fire_salamander", "wild_vulture", "sky_ray", "bat"]
func _country() -> void:
	var none: Array[YardAnimals] = []
	var species := AiData.load_doc("animal_voices")["species"] as Dictionary
	var mute: Array[String] = []
	var kinds := (DataRoot.load_json("themes/fantasy/lands/fauna.json") as Dictionary).get("kinds", {}) as Dictionary
	for k: String in kinds:
		var who := String((kinds[k] as Dictionary).get("creature", ""))
		if who != "" and not who in SILENT and not species.has(who):
			mute.append(who)
	_ok("COUNTRY", "no beast of the lands is mute but those that are", mute.is_empty() and kinds.size() > 40, "%d kinds; %s" % [kinds.size(), mute])
	var v := CreatureVoices.new(7)
	var near := {"rows": []}            # a lambda keeps a local as it was: what changes goes into a box
	v.country = func(_ear: Vector3) -> Array: return near.rows
	var go := func(secs: float) -> void:
		for _i in int(secs * 10.0):
			v.tick(0.1, Vector3.ZERO, "walk", false, none, null, null, null)
	near.rows = [[1, "rattlesnake", Vector3(5, 0, 0), "stand", false]]
	go.call(5.0)
	var before := _count(v, "rattlesnake", "warn")
	near.rows = [[1, "rattlesnake", Vector3(5, 0, 0), "threat", false]]
	go.call(10.0)
	var during := _count(v, "rattlesnake", "warn")
	near.rows = [[1, "rattlesnake", Vector3(5, 0, 0), "stand", false]]
	go.call(10.0)
	_ok("COUNTRY", "a rattlesnake rattles for as long as it stands its ground, and no longer", before == 0 and during >= 4 and during <= 6 and _count(v, "rattlesnake", "warn") == during, "%d, %d, %d" % [before, during, _count(v, "rattlesnake", "warn")])
	near.rows = []
	for i in 6:
		near.rows.append([10 + i, "musk_ox", Vector3(12 + i, 0, 0), "threat", false])
	go.call(5.0)
	_ok("COUNTRY", "six musk oxen that close their ring roar with one voice", _count(v, "musk_ox", "warn") == 1, str(_count(v, "musk_ox", "warn")))
	var pitches := {}
	v.play = func(cue: StringName, _p: Vector3, _db: float, _r: float, pitch: float, _c: String) -> void: pitches[cue] = pitch
	near.rows = [[30, "elephant", Vector3(20, 0, 0), "stand", false]]
	go.call(0.3)
	near.rows = [[30, "elephant", Vector3(20, 0, 0), "run", true]]
	go.call(0.3)
	var old := float(pitches.get(&"elephant_trumpet_1", 0.0))
	pitches.clear()
	near.rows = [[31, "elephant_young", Vector3(20, 0, 0), "stand", false]]
	go.call(0.3)
	near.rows = [[31, "elephant_young", Vector3(20, 0, 0), "run", true]]
	go.call(0.3)
	var calf := float(pitches.get(&"elephant_trumpet_1", 0.0))
	_ok("COUNTRY", "a calf trumpets like its mother, higher", old > 0.0 and calf > old * 1.3, "%.2f and %.2f" % [old, calf])
	var deaf := CreatureVoices.new(7)
	for _i in 100:
		deaf.tick(0.1, Vector3.ZERO, "walk", false, none, null, null, null)
	_ok("COUNTRY", "planted: voices that are not told of the lands say nothing of them", deaf.said.is_empty())


static func _fall_of(v: CreatureVoices, kind: String) -> String:
	return v._falls_as(float(MonsterLook.stature(kind).get("height", 0.0)), CreatureVoices.bulk_of(kind))


## When each thing was heard: what -> [s ...].
static func _times(l: LordVoices) -> Dictionary:
	var out := {}
	for h: Array in l.heard:
		if not out.has(h[0]):
			out[h[0]] = []
		(out[h[0]] as Array).append(float(h[2]))
	return out


## "" or what is wrong with the wight's false stroke that lands at `land`, spends him till `shut`.
static func _arm_wrong(t: Dictionary, land: float, shut: float) -> String:
	for what: String in ["breaks", "open", "open.ends", "mends"]:
		if (t.get(what, []) as Array).size() != 1:
			return "%s %d times" % [what, (t.get(what, []) as Array).size()]
	if absf(land - float(t.breaks[0]) - 0.66) > 0.05:
		return "the crack %.2f s before the stroke lands" % (land - float(t.breaks[0]))
	if absf(float(t.open[0]) - land) > 0.05 or absf(float(t["open.ends"][0]) - shut) > 0.05 or absf(float(t.mends[0]) - shut) > 0.05:
		return "lands %.2f, open %.2f to %.2f, mends %.2f, shut %.2f" % [land, t.open[0], t["open.ends"][0], t.mends[0], shut]
	return ""


## A lord's body: the wight's arm and the queen's hive, by records as the bestiary keeps them.
func _lords() -> void:
	const DT := 1.0 / 60.0
	var l := LordVoices.new()
	root.add_child(l)
	var spec := CreatureLibrary.spec_of("boss_rime_wight")
	var wight := {"uid": 1, "figure": "boss_rime_wight", "alive": true, "awake": true, "drawn": Vector3.ZERO, "clip": "rear", "hold_t": 1.8, "turns_s": 0.7, "attack_t": -1.0, "reel_t": 0.0}
	var land := -1.0
	var shut := -1.0
	for i in 420:                                      # his false stroke, 2.5 s spent, and a true stroke after it
		if float(wight.hold_t) > 0.0:
			wight.hold_t = maxf(0.0, float(wight.hold_t) - DT)
			if float(wight.hold_t) == 0.0:
				wight.attack_t = 0.0
				if land < 0.0:
					land = l._now + DT
					wight.reel_t = 2.5
		elif float(wight.attack_t) >= 0.0:
			wight.attack_t = float(wight.attack_t) + DT if float(wight.attack_t) < 0.35 else -1.0
			if float(wight.attack_t) < 0.0:
				wight.turns_s = 0.0
		LordShow.maim(spec, wight, DT)
		if float(wight.reel_t) > 0.0 and float(wight.hold_t) == 0.0:
			wight.reel_t = maxf(0.0, float(wight.reel_t) - DT)
			if float(wight.reel_t) == 0.0 and shut < 0.0:
				shut = l._now + DT
		if i == 330:
			wight.hold_t = 1.0
		l.step(DT, [wight])
	var t := _times(l)
	_ok("LORD", "the wight's arm cracks so that the report falls as the stroke lands, grates while he is open and grows as he closes; a true stroke breaks nothing", _arm_wrong(t, land, shut) == "", "%s %s" % [_arm_wrong(t, land, shut), t])
	_ok("LORD", "planted: a crack that begins with the landing is found", _arm_wrong({"breaks": [land], "open": t.get("open", []), "open.ends": t.get("open.ends", []), "mends": t.get("mends", [])}, land, shut) != "")
	l.heard.clear()
	wight.clip = "walk"
	for i in 60 * 30:
		l.step(DT, [wight])
	var goes: Array = _times(l).get("goes", [])
	_ok("LORD", "as he walks he creaks now and then: %d times in 30 s" % goes.size(), goes.size() >= 3 and goes.size() <= 9)

	l.heard.clear()
	var queen := {"uid": 2, "figure": "boss_hive_queen", "alive": true, "awake": true, "drawn": Vector3.ZERO, "clip": "stand", "hold_t": 0.0, "turns_s": 0.0, "attack_t": -1.0, "reel_t": 0.0}
	for i in 60:
		l.step(DT, [queen])
	var before := (_times(l).get("hum", []) as Array).size() == 1 and not _times(l).has("hum.ends")
	queen.hold_t = 1.2                                    # a true stroke: she hums on
	l.step(DT, [queen])
	before = before and not _times(l).has("hum.ends")
	queen.turns_s = 0.6                                   # a false one: it stops with its beginning, till it is over
	l.step(DT, [queen])
	var stopped: bool = (_times(l).get("hum.ends", []) as Array).size() == 1
	queen.hold_t = 0.0
	queen.attack_t = 0.1
	l.step(DT, [queen])
	stopped = stopped and (_times(l)["hum"] as Array).size() == 1
	queen.attack_t = -1.0
	queen.turns_s = 0.0
	l.step(DT, [queen])
	var again: bool = (_times(l)["hum"] as Array).size() == 2
	queen.alive = false
	l.step(DT, [queen])
	l.step(DT, [queen])
	var ends: Array = l.heard.slice(-2).map(func(h: Array) -> String: return String(h[0]))
	_ok("LORD", "the hive hums, through a true stroke too, is still through a false one, hums again; dead she is still, and single wings are left", before and stopped and again and ends == ["hum.ends", "last"], str(l.heard))
	l.free()


func _count(v: CreatureVoices, species: String, kind: String) -> int:
	var n := 0
	for e in v.said:
		n += 1 if e["species"] == species and e["kind"] == kind else 0
	return n


func _run() -> void:
	_data()
	_country()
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
	var hind_ := func(run: bool, at: float) -> Array: return [[901, "deer", far_off + Vector3(at, 0.0, 0.0), "", run], [902, "", far_off, "", run]]
	var out_there := {"rows": []}
	v.country = func(_ear: Vector3) -> Array: return out_there.rows
	v.tick(5.0, far_off, "walk", false, [] as Array[YardAnimals], null, null, null)      # the herd above has just barked: a kind does so once in 4 s
	out_there.rows = hind_.call(false, 10.0)
	v.tick(0.1, far_off, "walk", false, [] as Array[YardAnimals], null, null, null)
	var before := _count(v, "deer", "alarm")
	for i in 6:
		out_there.rows = hind_.call(true, 10.0 + 0.8 * float(i))
		v.tick(0.1, far_off, "walk", false, [] as Array[YardAnimals], null, null, null)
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
	# a great body coming down is heard on its beats, deep; a man's softer; each beat once
	v.said.clear()
	var giant := {"id": "giant_t", "kind": "stone_giant", "pos": at, "state": "chase", "hp": 60.0, "fallen": false}
	var man := {"id": "bandit_t", "kind": "bandit", "pos": at, "state": "chase", "hp": 60.0, "fallen": false}
	v.fighters = func() -> Array: return [giant, man]
	v.tick(0.1, by_pack, "walk", false, no_yards, null, null, null)
	giant["fallen"] = true
	man["fallen"] = true
	for _i in 50:
		v.tick(0.1, by_pack, "walk", false, no_yards, null, null, null)
	v.fighters = Callable()
	var low := 0
	for e in v.said:
		low += 1 if String(e["cue"]).begins_with("beast_falls_") and String(e["species"]) == "stone_giant" else 0
	_ok("FIGHT", "a giant and a man are heard coming down, on each beat of their falls once",
		low == MonsterPresence.falls_of("stone_giant").size() and low > 0 and _count(v, "bandit", "fall") == MonsterPresence.falls_of("bandit").size(), str(v.said.size()))
	_ok("FIGHT", "a giant falls great, a boar and a troll heavy, a man as cloth; a basilisk of a hall is great though it lies low",
		v._falls_as(6.1, 9.0) == "great" and _fall_of(v, "dire_boar") == "heavy" and _fall_of(v, "hill_troll") == "heavy" and _fall_of(v, "bandit") == "man" and _fall_of(v, "boss_basilisk") == "great")
	_lords()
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
