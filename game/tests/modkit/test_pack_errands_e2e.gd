extends SceneTree
## L-248: the example mod's errands of all four kinds, in play from New Journey: taken at the notice board, done, handed in.
##   PE1  the board offers the four; each is taken by its button and written in the journal
##   PE2  none can be handed in before it is done (planted: a goal of no known kind would be done at once, so it is refused)
##   PE3  word: E in front of the smith gives him the word, he answers in the errand's own words, once
##   PE4  look: finding the standing stones on foot is enough
##   PE5  clear: the boar wallow emptied by its own card
##   PE6  quick save and quick load keep what was done; the board hands all three in and pays
##   godot --headless --path game --script res://tests/modkit/test_pack_errands_e2e.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const Refs := preload("res://core/packs/data_pack_refs.gd")
const PACK := "heathland_kit"
const WORD := "errand_word_of_the_fires"
const LOOK := "errand_stones_on_the_moor"
const CLEAR := "errand_boars_in_the_alders"

var u: Object
var v: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _copy_tree(src: String, dst: String) -> void:
	DirAccess.make_dir_recursive_absolute(dst)
	for f: String in DirAccess.get_files_at(src):
		DirAccess.copy_absolute(src.path_join(f), dst.path_join(f))
	for s: String in DirAccess.get_directories_at(src):
		_copy_tree(src.path_join(s), dst.path_join(s))


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _board() -> PackedStringArray:
	var at := ValleyDeeds.NOTICE_BOARD_POS
	LJ.stand(v, Vector3(at.x, 0.0, at.z + 2.0), at)
	await _frames(3)
	await LJ.press(self, v, &"interact")
	await _frames(3)
	return LJ.card_ids(v)


func _shut() -> void:
	v.deeds_presenter.close_card()
	await _frames(3)


func _go() -> void:
	u = U.new("pack_errands_e2e")
	var mods := OS.get_user_data_dir().path_join("errand_mods")
	_copy_tree(ProjectSettings.globalize_path("res://").path_join("../tools/mod_lint/examples").path_join(PACK).simplify_path(), mods.path_join(PACK))
	var f := FileAccess.open(mods.path_join("enabled.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"format": "realm-pack-enabled/1", "enabled": [PACK]}))
	f.close()
	OS.set_environment("REALM_MODS_DIR", mods)
	OS.set_environment("REALM_NO_MODS", "")
	DataPacks.reset()
	DataRoot.clear_cache()
	var j := await LJ.begin(self, "errands")
	u.check(bool(j.ok), "a new journey begins", j.get("error", ""))
	if not bool(j.ok):
		quit(u.finish())
		return
	v = j.v
	await _frames(10)
	var s := v.session
	var slot := v.local_slot

	# PE1
	for q: String in [WORD, LOOK, CLEAR]:
		var ids := await _board()
		u.check(ids.has("accept:" + q) and LJ.press_card(v, "accept:" + q), "PE1 the board offers %s and it is taken" % q, ids)
		await _frames(3)
		u.check(String(s.quest_log.get_entry(slot, q).get("status", "")) == "active", "PE1 it is in the journal: %s" % s.quest_log.get_entry(slot, q).get("title", ""))
		await _shut()

	# PE2
	var open := await _board()
	u.check(not Array(open).any(func(x: String) -> bool: return x.begins_with("turn_in:")), "PE2 none can be handed in yet", open)
	await _shut()
	var col: Dictionary = (DataPacks._spec.registry_for("quests/errands.json") as Dictionary)["collections"][0]
	var odd := {"id": "x", "title": "X", "objective": "o", "goal": {"kind": "sing"}, "reward": {}}
	var why := Refs.problem(odd, col, "quests/errands.json", {}, DataPacks._spec, DataPacks._quiet, {})
	var book: ValleyErrands = s.quest_board.errand_book()
	book.rows().append(odd)
	u.check(book.goal_met(slot, "x"), "PE2 planted: let through, a goal of no known kind is done at once")
	book.rows().pop_back()
	u.check(why == "there is no kind of errand 'sing' (goal.kind); there are: bring, word, look, clear", "PE2 so it is refused: %s" % why)
	why = Refs.problem({"goal": {"kind": "word", "to": "orin_forge"}}, col, "quests/errands.json", {}, DataPacks._spec, DataPacks._quiet, {})
	u.check(why.contains("needs \"say\""), "PE2 and one that leaves out what its kind needs: %s" % why)
	why = Refs.problem({"goal": {"kind": "look", "place": "moon"}}, col, "quests/errands.json", {}, DataPacks._spec, DataPacks._quiet, {})
	u.check(why.contains("no place 'moon'") and why.contains("standing_stones"), "PE2 and a place that is not there: %s" % why)
	why = Refs.problem({"goal": {}, "ways": [{"id": "quiet"}]}, col, "quests/errands.json", {}, DataPacks._spec, DataPacks._quiet, {})
	u.check(why == "" and Refs.problem({"goal": {}, "ways": []}, col, "quests/errands.json", {}, DataPacks._spec, DataPacks._quiet, {}).contains("needs \"good\""),
		"PE2 one a resident asks in talk ends by its ways; with neither it is refused: %s" % why)

	# PE3
	var talk := ValleyTalk.of(v)
	var a: ValleyResidents.Agent = v.ai_director.residents.agent("orin_forge")
	for _try in 6:
		await LJ.walk_to(self, v, a.pos, 1.1)
		if Vector2(a.pos.x - v.player_actor.global_position.x, a.pos.z - v.player_actor.global_position.z).length() < 1.8:
			break
	LJ.face(v, a.pos)
	await physics_frame
	await LJ.press(self, v, &"interact")
	await _frames(3)
	var said: Array = (talk.last_response.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l.get("text", "")))
	u.check(talk.talking_key == "orin_forge" and said.any(func(t: String) -> bool: return t.contains("barrel of sand")), "PE3 the smith answers the word he is given", [talk.talking_key, said])
	u.check(book.give_word(slot, "orin_forge").is_empty() and book.goal_met(slot, "word_of_the_fires"), "PE3 it is given once, and the errand is done")
	talk.close()
	await _frames(4)

	# PE4
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	u.check(not book.goal_met(slot, "stones_on_the_moor"), "PE4 the stones are not found yet")
	await LJ.walk_to(self, v, pl.pos_of(v, "standing_stones"), 1.5)
	await _frames(30)
	u.check(pl.is_discovered(v, "wp:standing_stones") and book.goal_met(slot, "stones_on_the_moor"), "PE4 found on foot, the errand is done")

	# PE5
	var den := pl.pos_of(v, "alder_boar_wallow")
	var fights := 0
	# The boars are alive there now (BeastLairs): they come at him as he walks up, or his card's "fight" rouses them. The blows are code here,
	# struck by the lair's own hand (as test_beast_lairs does); what is asked is that each one's fall counts and the last one ends the errand.
	for _i in 16:
		if book.goal_met(slot, "boars_in_the_alders"):
			break
		v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
		await LJ.walk_to(self, v, den, 1.4)
		await _frames(6)
		var up: Dictionary = pl.dens._up.get("alder_boar_wallow", {})
		var lair: WildBestiary = up["lair"] as WildBestiary if is_instance_valid(up.get("lair")) else null
		var alive: Array = lair.occupants.filter(func(r: Dictionary) -> bool: return bool(r.alive)) if lair != null else []
		if alive.is_empty():
			await LJ.press(self, v, &"interact")
			await _frames(3)
			if LJ.press_card(v, "fight"):
				fights += 1
			await _frames(4)
			LJ.press_card(v, "leave")
			await _frames(30)
			if not book.goal_met(slot, "boars_in_the_alders"):
				ValleyOrientation.pass_minutes(v, 180)          # the rest are out rooting: they come home
				await _frames(60)
			continue
		fights += 1
		for one: Dictionary in alive:
			for _b in 60:
				if bool(one.alive):
					lair._damage_occupant(one, 60.0, "slash", slot, Vector3.FORWARD, 0, "errand")
		await _frames(90)
	print("    the wallow after %d fights: %s left" % [fights, str(pl.nest_state(v, "alder_boar_wallow").get("n", "?"))])
	u.check(fights > 0 and book.goal_met(slot, "boars_in_the_alders"), "PE5 the wallow is empty after %d fights" % fights, [LJ.card_ids(v), pl.last_outcome.get("text", "")])

	# PE6
	await LJ.press(self, v, &"quick_save")
	await _frames(30)
	await LJ.press(self, v, &"quick_load")
	await _frames(60)
	var pay0 := int(v.session.surfaces.coin_of(slot))   # theme-lint: ok (ValleySurfaces API name)
	for q: String in [WORD, LOOK, CLEAR]:
		var ids := await _board()
		u.check(ids.has("turn_in:" + q) and LJ.press_card(v, "turn_in:" + q), "PE6 after a save and a load %s is handed in" % q, ids)
		await _frames(4)
		u.check(String(v.session.quest_log.get_entry(slot, q).get("status", "")) == "completed", "PE6 the journal closes it")
		await _shut()
	u.check(int(v.session.surfaces.coin_of(slot)) == pay0 + 340, "PE6 and all three pay", int(v.session.surfaces.coin_of(slot)) - pay0)   # theme-lint: ok (ValleySurfaces API name)
	await LJ.finish(self, j)
	quit(u.finish())
