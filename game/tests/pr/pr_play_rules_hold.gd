extends "res://tests/pr/pr_play_worlds.gd"
## Cloud PR, the lead's order of 2026-12-22: do a world's rules hold across F5 / F9 and across Continue from the title, and
## does a dungeon's door lead to what the world promises? The player of pr_play_worlds.gd, one preset a run:
##   look -> F5 -> spend coin and walk off -> F9 -> look -> down the barrow's stair with E and up again
##        -> F5, Esc, "Return to Title", "Continue" by their buttons -> look
## A look is what people say of the rulers, the board, the sky (weather's biome) and the road (rate and weights of who is
## met there). Prints one HELD / LOST line a thing; writes <tag>.json. The runner compares presets.
##
##   godot --headless --path game --script res://tests/pr/pr_play_rules_hold.gd -- --preset=dark_age --tag=h2 --out=/dir

var looks: Array = []


func _word_of(rows: Array, name: String) -> Array:
	return rows.filter(func(t: String) -> bool: return t.contains(name))


func look(label: String) -> void:
	var s := v.session
	var ov: Dictionary = s.game_session.config_overrides
	var l := {"label": label, "at": p.clock_str(), "purse": p.purse(), "rules": ov.duplicate(true),
		"sky": String(s.weather_sim.get(&"biome_id")) if s.weather_sim != null else ""}
	var wild: Object = ValleyLife.of(v).provider("wild")
	l["road_rate"] = snappedf(WildEncounters.rate_of(s), 0.001)
	var at := Vector3(120, 0, -9)              # the same spot of the caravan highroad each time
	var read: Dictionary = wild.call(&"read_world", v, wild.call(&"place_info", v, at))
	l["road"] = WildEncounterDirector.weights(WildEncounterDirector.doc(), read["facts"], [], [])
	# The board by E.
	if await use("deeds_board", ValleyDeeds.NOTICE_BOARD_POS):
		l["board"] = screen_words().filter(func(t: String) -> bool: return t.begins_with("Take on:")).map(func(t: String) -> String: return t.get_slice("(", 0).strip_edges())
	await close()
	# Whoever is nearest, asked what he makes of the rulers.
	out.talk.clear()
	talked.clear()
	await talk_round(2, 60.0)
	var said: Array = []
	for t: Dictionary in out.talk:
		said.append({"who": t.who, "lines": (t.lines as Array).slice(0, 7)})
	l["said"] = said
	looks.append(l)
	p.log_row("LOOK " + label, JSON.stringify({"sky": l.sky, "road_rate": l.road_rate, "road": l.road, "board": l.get("board", []), "said": said, "rules": ov.size(), "purse": l.purse}))


func compare(a: Dictionary, b: Dictionary) -> void:
	for k: String in ["rules", "sky", "road_rate", "road"]:
		var same := JSON.stringify(a[k]) == JSON.stringify(b[k])
		print("  %s %s -> %s: %s%s" % ["HELD" if same else "LOST", a.label, b.label, k, "" if same else " | %s | %s" % [JSON.stringify(a[k]).left(500), JSON.stringify(b[k]).left(500)]])
	print("  board %s: %s | %s: %s" % [a.label, str(a.get("board", [])), b.label, str(b.get("board", []))])


func down() -> Dictionary:
	var gate: Vector3 = v.world.world_pos(Vector3(v.world.anchors.dungeon_portal))
	p.stop_on_prompt = false
	await p.go(gate, 2.5)
	for k in 9:
		await p.frames(3)
		if String(v.key_use().get("act", "")) == "barrow":
			break
		var a := TAU * k / 8.0
		await p.walk_keys(gate + Vector3(sin(a), 0, cos(a)) * 2.0, 0.6, 3.0)
	var pr := p.hud_prompt()
	await p.key("E")
	await p.frames(40)
	if not v._in_dungeon:
		p.log_row("the barrow's stair", "E did not take him down; HUD '%s'" % pr, "key")
		return {"entered": false, "prompt": pr}
	var b: Dictionary = v.world.dungeon_built
	var plan: DungeonGrammar.Plan = b["plan"]
	var kinds := {}
	for room: Dictionary in plan.rooms.values():
		var kd := String(room.get("role", room.get("kind", "?")))
		kinds[kd] = int(kinds.get(kd, 0)) + 1
	var who := {}
	for o: Dictionary in v.world.dungeon_bestiary.occupants:
		var sp := String(o.get("species", "?"))
		who[sp] = int(who.get(sp, 0)) + 1
	var r := {"entered": true, "prompt": pr, "place": v.dungeon_place_name(), "rooms": plan.rooms.size(), "room_kinds": kinds, "occupants": who, "words": screen_words(40)}
	p.log_row("down the barrow", str(r).left(900), "key")
	await p.dungeon_round(false)
	if v._in_dungeon:
		await p.key("E")
		await p.frames(30)
	r["came_up"] = not v._in_dungeon
	return r


func to_title_and_back() -> bool:
	var launcher: RealmLauncher = p.j.launcher
	await p.key("F5")
	await p.frames(20)
	await p.key("ESC")
	await p.frames(6)
	var leave := v.pause_menu.find_child("MainMenuButton", true, false) as Button
	leave.pressed.emit()
	await _raw(6)
	if v != null and is_instance_valid(v) and v.pause_menu != null and is_instance_valid(v.pause_menu):
		var q := v.pause_menu.find_child("SaveAndLeaveButton", true, false) as Button
		if q != null and q.is_visible_in_tree():
			q.pressed.emit()
	await _raw(60)
	var plaque := launcher.menu_node.find_child("ContinueButton", true, false) as Button if launcher.menu_node != null else null
	if plaque == null or plaque.disabled or not plaque.is_visible_in_tree():
		print("  LOST: Continue is not offered at the title")
		return false
	plaque.pressed.emit()
	for _i in 6000:
		await process_frame
		v = launcher.active_world as LivingValley
		if v != null and v.is_node_ready() and v.session != null and v.player_actor != null and v.hud != null:
			break
	if v == null or v.session == null:
		print("  LOST: Continue led nowhere")
		return false
	p.v = v
	p.j["v"] = v
	p._last_dseq = -1
	p._bar_seen = 0
	await p.frames(90)
	if v._is_any_modal_open():
		await close()
	return true


func _run() -> void:
	p = QP.new(self, String(opt.tag))
	if not await _boot():
		quit(1)
		return
	if v._is_any_modal_open():
		await close()
	var rest: Array = []
	_texts(p.j.launcher, rest, 600)
	for t: String in rest:
		_rest[t] = true
	print("== RULES HOLD: " + String(opt.preset))
	await look("arrival")
	await p.key("F5")
	await p.frames(20)
	var saved := {"purse": p.purse(), "pos": v.player_actor.global_position}
	# Something changed: coin spent at a stall, and he has gone elsewhere.
	var dp := v._deeds_presenter()
	for i in 4:
		if await use("deeds_stall", dp.stall_front_at(i, v.player_actor.global_position.y), 1.2):
			await p.press_card("buy_grain")
			await p.frames(6)
			break
	await close()
	await p.go(Vector3(45, 0, 20), 3.0)
	var spent := int(saved.purse) - p.purse()
	await p.key("F9")
	await p.frames(120)
	await close()
	print("  %s: F9 gives the coin (%d spent, %d again) and the place back (%.1f m off)" % ["HELD" if p.purse() == int(saved.purse) else "LOST", spent, p.purse(), v.player_actor.global_position.distance_to(saved.pos)])
	await look("after F9")
	compare(looks[0], looks[1])
	out["dungeon"] = await down()
	if await to_title_and_back():
		await look("after Continue")
		compare(looks[0], looks[2])
	out["looks"] = looks
	out["errors"] = {"count": p.trap.count, "lines": p.trap.lines}
	out["rows"] = p.rows
	DirAccess.make_dir_recursive_absolute(String(opt.out))
	var f := FileAccess.open(String(opt.out).path_join(String(opt.tag) + ".json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(out, " ", false))
	f.close()
	print("== DONE %s: looks %d, errors %d %s" % [opt.tag, looks.size(), p.trap.count, str(p.trap.lines.slice(0, 4))])
	await p.finish()
	quit(0)
