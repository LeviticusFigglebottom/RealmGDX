extends SceneTree
## Cloud DB: a lord's fight is heard (boss_sounds.json, DbBossLive._hear). Until 30 December his 82 cues had names and nobody played them.
##   SO1 every sound a lord's words name has a row, every row is a sound the game has, played once and not in a loop; planted: a name nobody
##       made, a row to a sound that is not there and one that loops are told, and a deed that is not there
##   SO2 in a fight the phase, the stroke's sign, a deed in the hall and the fall each ask for theirs, and nothing else does
##   SO3 the king of the barrow, called by his name when he is brought low, is heard going to rest, once; refused, nothing is heard
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_lord_sounds.gd

const Duels := preload("res://world/dungeons/db/tests/test_db_boss_duels.gd")
const LISTS := ["sounds", "moment_sounds", "creature_sounds", "mount_sounds", "deed_sounds", "people_sounds", "place_sounds"]

var _passed := 0
var _failed := 0


func _ok(cond: bool, label: String) -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] %s" % ["PASS" if cond else "FAIL", label])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(300.0).timeout.connect(func() -> void:
		print("FAIL watchdog")
		quit(2))
	_run.call_deferred()


static func wrong(T: Dictionary, D: Dictionary, kinds: Dictionary) -> Array:
	var out: Array = []
	for id: String in T.bosses:
		var tx: Dictionary = T.bosses[id]
		for c: Dictionary in (tx.get("cues", []) as Array) + ((tx.get("hall", {}) as Dictionary).get("cues", []) as Array):
			if not (D.sounds as Dictionary).has(String(c.get("sound", ""))):
				out.append("%s: %s has no row" % [id, c.get("sound", "")])
	var told: Dictionary = DataRoot.load_json("audio/deeds.json")
	for part: String in ["sounds", "deeds"]:
		for k: String in D[part]:
			if D[part][k] is String:                       # told by a row of deeds.json: [sound, dB, metres], a sound of the game played once
				var deed: Array = told.get(D[part][k], [])
				if deed.size() < 3 or String(kinds.get(String(deed[0]), "")) != "sfx" or absf(float(deed[1])) > 9.0:
					out.append("%s: no deed %s" % [k, D[part][k]])
				continue
			var row: Array = D[part][k]
			var kind := String(kinds.get(String(row[0]), ""))
			if kind != "sfx":
				out.append("%s: %s is %s" % [k, row[0], "no sound of the game" if kind == "" else "a " + kind])
			if float(row[1]) < 0.4 or float(row[1]) > 2.0 or absf(float(row[2])) > 9.0:
				out.append("%s: out of bounds" % k)
	return out


func _run() -> void:
	var kinds := {}
	var tail := RegEx.create_from_string("_\\d+$")
	for l: String in LISTS:
		for e: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://audio/%s.json" % l)).sounds:
			kinds[String(e.name)] = String(e.kind)
			kinds[tail.sub(String(e.name), "")] = String(e.kind)
	var D: Dictionary = ThemeData.load_json(DbBossLive.SOUNDS_REL)
	var T := DbBossBook.text()
	var bad := wrong(T, D, kinds)
	_ok(bad.is_empty() and (D.sounds as Dictionary).size() > 60, "SO1 the %d names of the lords' words and %d deeds are sounds of the game %s" % [(D.sounds as Dictionary).size(), (D.deeds as Dictionary).size(), bad])
	var d2 := D.duplicate(true)
	(d2.sounds as Dictionary).erase("roof_tremble")
	d2.sounds["forge_roar"] = ["no_such_sound", 1.0, 0.0]
	d2.deeds["breath"] = ["fire_torch", 1.0, 0.0]
	d2.deeds["lands"] = "no.such.deed"
	d2.deeds["wings"] = "roof.grit"
	var b2 := wrong(T, d2, kinds)
	_ok(b2.any(func(e: String) -> bool: return e.contains("roof_tremble has no row")) and b2.any(func(e: String) -> bool: return e.contains("no_such_sound")) and b2.any(func(e: String) -> bool: return e.contains("a loop"))
		and b2.has("lands: no deed no.such.deed") and b2.has("wings: no deed roof.grit"), "SO1 planted: all five told %s" % str(b2))
	_fight()
	print("test_db_lord_sounds: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _fight() -> void:
	var def := DbBossBook.def_of("bandit_captain")
	var plan: Dictionary = Duels.plan_for(def, 2, DungeonRoster.resolve_knobs({}))
	var vs := DelveBotRun.boot("")
	var w := DelveBotWorld.new()
	root.add_child(w)
	w.setup(vs)
	w.set_sites([{site_id = plan.site_id, plan = plan, slot = 1}])
	w.mount(1, int(DbBossBook.boss_pack(plan).level))
	var bl := w.site_dungeons.state(1).get("boss", null) as DbBossLive
	bl._cue(0, "phase")
	bl._cue(1, "tell_heavy")
	bl._cue(0, "roof_down")
	bl._cue(0, "goes_back")                                  # (a step back has no sound of its own)
	bl._finish(bl.boss_rec())
	var S: Dictionary = ThemeData.load_json(DbBossLive.SOUNDS_REL)
	var names: Array = (bl.card.tx.cues as Array).map(func(c: Dictionary) -> String: return String(S.sounds[String(c.sound)][0]))
	_ok(bl.heard == [["phase", names[0]], ["tell_heavy", names[1]], ["roof_down", "gallery_fall"], ["slain", "pl_quake"]], "SO2 phase, sign, deed and fall each ask for their sound, and nothing else does %s" % str(bl.heard))
	w.site_dungeons.unmount(1)
	_rests(w)
	w.release()
	w.queue_free()


func _rests(w: DelveBotWorld) -> void:
	var plan: Dictionary = Duels.plan_for(DbBossBook.def_of("barrow_king"), 2, DungeonRoster.resolve_knobs({}))
	w.set_sites([{site_id = plan.site_id, plan = plan, slot = 1}])
	w.mount(1, int(DbBossBook.boss_pack(plan).level))
	var bl := w.site_dungeons.state(1).get("boss", null) as DbBossLive
	bl.points["end:rest"] = {kind = "end", ending = "rest", follow = true}
	var early := bl.use("end:rest", 0)
	var none := bl.heard.is_empty()
	bl._save().learn_boss(0, String(bl.site_id), "record")
	bl.fight.phase = (bl.card.def.phases as Array).size() - 1
	var out := bl.use("end:rest", 0)
	_ok(not bool(early.ok) and none and bool(out.ok) and bl.heard.count(["ends_rest", "king_rests"]) == 1, "SO3 his name lays him to rest and that is heard once; to one who does not know it nothing is %s" % str([early.why, out.why, bl.heard]))
