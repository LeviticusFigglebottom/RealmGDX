extends SceneTree
## Cloud SK, 31 December (the lead's word: "a load dropped the magic record"). A session reads a saved journey into the stores it has
## registered when it is made. One that registers later, when somebody first asks for it, was passed over, and the next save wrote it
## out empty: whoever ended the program and continued lost what he had learnt of magic. Now such a store is registered at the making,
## and what a file holds for a store nobody has asked for yet is kept, written again and handed over (GameSession.Unclaimed).
## Seeded, said here: the school, shapes, licence and pouch are given, the levels and the coin too; the spells are written by him.
##   SB0  every store the game's code can register with a journey is there in a session just made. PLANTED: one taken out is named
##   SB1  New Journey, staff in hand; once he plays no store has come late
##   SB2  saved by the key, F9: school, shapes, licence, pouch, seal and the written spells are as they were
##   SB3  back to the title and Continue (a new session, as after the program's end): all there, no store of the file unasked for
##   SB4  saved again and continued again: still all there, and he casts the written spell by the key
##   SB5  every part of the first file that held something holds something in the second
##   SB6  a session without the store: what the file holds is kept, handed over when the store comes late, and written again when it
##        never comes. PLANTED (planted_drop): as it was, the late store is empty and the file written after it has nothing
##   SB7  a save that has already lost it (as builds up to 31 December wrote it): the schools and shapes of his written spells are back
##   SB8  ... and he is told once, on a card: what is back, what is not; its button closes it, and a continue after the next save is silent.
##        After SB3's and SB4's loads, which lost nothing, there was no such card
## Run: godot --headless --path game --script res://tests/saves/test_every_store_read_back.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")
## Stores of other sessions than the walked journey's: these never stand in a ValleySession.
const ELSEWHERE := {
	"inn_state": "the inn's own scene", "crime": "CcSession, a study of its own", "craft_sessions": "CcSession",
	"sg_voxd": "SgSession, a study of its own", "sg_stlh": "SgSession", "sg_gath": "SgSession",
	"m8_travel": "M8Session, a study of its own", "m8_econ": "M8Session", "m8_warb": "M8Session", "m8_rsch": "M8Session",
}

var checks := 0
var fails := 0
var v: LivingValley
var la: RealmLauncher
var slot := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(900)])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


# ------------------------------------------------------------------ the stores the code knows

## {name: file} of every store some file of the game registers (tests and tools left out).
func _in_code() -> Dictionary:
	var out := {}
	var dirs: Array[String] = ["res://"]
	var call_re := RegEx.create_from_string("register_subsystem\"?,?\\(?\\s*(\"[a-z0-9_]+\"|[A-Z][A-Z0-9_]*)\\s*,")
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub: String in DirAccess.get_directories_at(d):
			if not sub in ["tests", "tools", ".godot", "bin", "addons"]:
				dirs.append(d.path_join(sub))
		for f: String in DirAccess.get_files_at(d):
			if not f.ends_with(".gd") or f == "world_hud_orchestrator.gd":      # (the HUD registers with the developers' console, no save)
				continue
			var p := d.path_join(f)
			var src := "\n".join(Array(FileAccess.get_file_as_string(p).split("\n")).filter(func(l: String) -> bool: return not l.strip_edges().begins_with("#")))
			for m: RegExMatch in call_re.search_all(src):
				var n := m.get_string(1)
				if n.begins_with("\""):
					out[n.trim_prefix("\"").trim_suffix("\"")] = p
					continue
				var c := RegEx.create_from_string("const %s\\b[^=\\n]*=\\s*&?\"([a-z0-9_]+)\"" % n).search(src)
				out[c.get_string(1) if c != null else "%s of %s" % [n, f]] = p
	return out


func _missing(gs: GameSession, code: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for n: String in code:
		if not ELSEWHERE.has(n) and gs.get_subsystem(n) == null:
			out.append("%s (%s)" % [n, code[n]])
	return out


# ------------------------------------------------------------------ what he has of magic

func _craft() -> SpellCraft:
	return SpellCraft.of(v.session)


func _has(ses: ValleySession = null) -> Dictionary:
	var s := v.session if ses == null else ses
	var d := SpellCraft.of(s).to_dict(slot)
	d.erase("now")                     # what lies on his body this moment
	var names: Array = []
	for r: Dictionary in s.m9_spell_bridge.spellbook_of(slot):
		names.append("%s %s" % [r["substance"], r["form"]])
	return {"craft": d, "book": names}


func _teach() -> void:
	J.grant(v, 40, 900, ["cold", "earth"], ["cone", "ward"])
	var c := _craft()
	c.grant_licence(slot, 30)
	for school: String in c.pouch_rules().get("from", {}):
		if c.knows(slot, "schools", school):
			c.gift_pouch(slot, school)
	c.new_seal(slot, "heat")
	for w: Array in [["heat", "cone"], ["earth", "ward"]]:
		print("INFO written %s: %s" % [w, c.write(slot, w[0], w[1]).get("ok")])


func _save() -> String:
	await J.press(self, &"quick_save")
	await _frames(20)
	AutosaveManager.settle_all()
	return v.quick_save_path()


func _continue(path: String) -> Dictionary:
	la.return_to_menu()
	await _frames(4)
	var r: Dictionary = la.load_world_from_save(path)
	v = null
	for _i in 1800:
		await process_frame
		if la.active_world is LivingValley and (la.active_world as LivingValley).player_actor != null:
			v = la.active_world as LivingValley
			break
	await _ground()
	return r


## The country holds him under the loading card until his ground is live.
func _ground() -> void:
	await _frames(30)
	if v == null:
		return
	var t := Time.get_ticks_msec() + 60000
	while v.world.region != null and v.card_hold() and Time.get_ticks_msec() < t:
		await process_frame
	for _i in 120:
		await physics_frame


## Parts of a file that hold something: "TAG/slot/store", and each of their fields that does: "TAG/slot/store.field".
static func _full(path: String) -> Dictionary:
	var out := {}
	var env: Dictionary = SaveGame.load_file_with_recovery(path, "").get("envelope", {})
	for tag: String in env.get("chunks_by_tag", {}):
		if bool(SaveGame.spec_of(tag).get("contract", true)):
			continue
		var ch: Dictionary = env["chunks_by_tag"][tag]
		var secs: Dictionary = ch.get("decoded_sections", {})
		for s: String in secs:
			if secs[s] is Dictionary:
				_note(out, "%s/%s" % [tag, s], secs[s])
		if ch.get("json") is Dictionary:
			_note(out, tag + "/-", ch["json"])
	return out


static func _note(out: Dictionary, at: String, stores: Dictionary) -> void:
	for n: String in stores:
		if not stores[n] is Dictionary or (stores[n] as Dictionary).is_empty():
			continue
		out["%s/%s" % [at, n]] = true
		for k: String in stores[n]:
			var x: Variant = stores[n][k]
			if (x is Dictionary or x is Array) and not x.is_empty():
				out["%s/%s.%s" % [at, n, k]] = true


static func _drop(on: bool) -> void:
	(load("res://core/game_session.gd") as Script).set(&"planted_drop", on)


## The file read by a bare session, SpellCraft coming late or never. [what the late store has, what the file written after it holds]
func _late(path: String, tag: String) -> Array:
	var out: Array = []
	for comes: bool in [true, false]:
		var gs := GameSession.new(1)
		var r := gs.load_from_file(path)
		if not bool(r.get("ok", false)):
			return [r.get("error"), {}]
		if comes:
			var c := SpellCraft.new()
			gs.register_subsystem(SpellCraft.SUB_NAME, c)
			out.append(c.to_dict(slot))
			continue
		var again := OS.get_user_data_dir().path_join("late_%s.rlmsav" % tag)
		var w := gs.save_to_file(again)
		var env: Dictionary = SaveGame.load_file_with_recovery(again, "").get("envelope", {})
		var plyr: Dictionary = ((env.get("chunks_by_tag", {}) as Dictionary).get("PLYR", {}) as Dictionary).get("decoded_sections", {})
		out.append((plyr.get(str(slot), {}) as Dictionary).get(SpellCraft.SUB_NAME, {}) if bool(w.get("ok", false)) else w.get("error"))
		DirAccess.remove_absolute(again)
	return out


func _run() -> void:
	var code := _in_code()
	var fresh := ValleySession.new()
	var miss := _missing(fresh.game_session, code)
	fresh.game_session.unregister_subsystem(SpellCraft.SUB_NAME)
	var planted := _missing(fresh.game_session, code)
	_gate("SB0", code.size() >= 60 and miss.is_empty() and planted.size() == miss.size() + 1,
		"every store the code can register is there in a session just made; PLANTED: one taken out is named", [code.size(), "missing", miss, "planted", planted.size()])
	fresh = null

	var j: Dictionary = await J.begin(self, "store_back")
	v = j.get("v")
	la = j.get("launcher")
	if not bool(j.get("ok", false)):
		_gate("SB1", false, "the journey opens", j.get("error"))
		quit(1)
		return
	slot = v.local_slot
	var made := ValleySession.new().game_session
	await _ground()
	_teach()
	var staff := await J.staff(self, v)
	var late: Array[String] = []
	for n: String in v.session.game_session._subsystem_order:
		if made.get_subsystem(n) == null:
			late.append(n)
	_gate("SB1", staff and late.is_empty(), "New Journey, the staff in his hand; no store has come late", late)

	var had := _has()
	var file := await _save()
	v.action_quick_load(true)
	await _ground()
	var f9 := _has()
	_gate("SB2", (had["book"] as Array).size() == 2 and (had["craft"] as Dictionary).has("pouch") and f9 == had, "saved by the key and F9: as it was", [had, f9 == had])

	var one := OS.get_user_data_dir().path_join("one.rlmsav")
	DirAccess.copy_absolute(file, one)
	var r := await _continue(file)
	if v == null:
		_gate("SB3", false, "Continue opens the valley", r)
		quit(1)
		return
	var back := _has()
	var asked: Variant = v.session.game_session.call(&"unclaimed") if v.session.game_session.has_method(&"unclaimed") else "?"
	_gate("SB3", back == had and str(asked) == "[]", "to the title and Continue: school, shapes, licence, pouch, seal and spells are there", [back, "unasked for", asked])

	var file2 := await _save()
	var two := OS.get_user_data_dir().path_join("two.rlmsav")
	DirAccess.copy_absolute(file2, two)
	await _continue(file2)
	var twice := _has()
	var silent := ValleyMagicLife.of(v).step() != "mended"
	await J.staff(self, v)
	J.fill(v)
	var own := ""
	for s: Variant in v._valley_spells().spells_of(slot):
		if String(s.name) == ValleyMagicLife.spell_name(v.session.m9_spell_bridge.spellbook_of(slot)[0]):
			own = String(s.name)
	var up := own != "" and await J.ready(self, v, own)
	J.fill(v)
	var cast := await J.cast(self, v)
	_gate("SB4", twice == had and up and bool(cast.get("ok", false)), "saved and continued once more: still there, and he casts it", [twice == had, own, up, cast.get("ok"), cast.get("spell"), cast.get("why")])

	var a := _full(one)
	var b := _full(two)
	var gone := a.keys().filter(func(k: String) -> bool: return not b.has(k))
	_gate("SB5", a.size() > 60 and gone.is_empty(), "no part of the first file is empty in the second", [a.size(), b.size(), gone])

	var kept := _late(one, "kept")
	_drop(true)
	var dropped := _late(one, "dropped")
	_drop(false)
	var want: Variant = (had["craft"] as Dictionary).get("schools", [])
	var ok_kept := kept.all(func(d: Variant) -> bool: return d is Dictionary and str((d as Dictionary).get("schools", [])) == str(want))
	_gate("SB6", ok_kept and dropped.all(func(d: Variant) -> bool: return d is Dictionary and (d as Dictionary).is_empty()),
		"a store that comes late, or never: its part of the file is kept; PLANTED: dropped as it was", [kept, dropped])

	_craft()._slots.clear()                      # as such a save was written
	var lost := await _save()
	await _continue(lost)
	var c := _craft()
	_gate("SB7", c != null and c.has_method(&"mend_from_book") and c.knows(slot, "schools", "earth") and c.knows(slot, "forms", "ward") and c.knows(slot, "forms", "cone") and not c.knows(slot, "schools", "cold"),
		"a save that had lost it: what his written spells need is back (a school he never wrote with is not)", c.to_dict(slot) if c != null else {})
	var ml := ValleyMagicLife.of(v)
	for _i in 600:
		if ml.step() == "mended" and ml.card() != null:
			break
		await process_frame
	var told := ml.step() == "mended" and ml.card() != null
	var words := str(v.hud_orchestrator.interaction_card.get(&"_spec")) if told else ""
	var shut := await J.click(self, v, "mended")
	await _frames(60)
	var gone_card := ml.card() == null
	await _continue(await _save())
	var again := ValleyMagicLife.of(v).step() == "mended"
	_gate("SB8", silent and told and words.contains(ValleyMagicLife.school_name("earth")) and words.contains(c.word("mended", "licence")) and shut and gone_card and not again,
		"he is told once what is back and what is not", [silent, told, shut, gone_card, again, words])
	await LJ.finish(self, j)
	print("every_store_read_back: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 9 else 0)
