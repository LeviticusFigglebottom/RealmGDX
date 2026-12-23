extends SceneTree
## Cloud PR gate (QA's fifth round, point 1): while the wide country is closed, no work is offered that the player cannot
## do, and a hungry town elsewhere is fed from the granary at home by its own carter. From New Journey, by keys.
##   ED01 every notice on the first evening's board, and the work a giver asks for, can be done; what cannot is told as
##        news and is no choice (planted: the Chronicle does hold such a matter in this world)
##   ED02 the notice is taken with the keys; the journal says how the hunger is met from here
##   ED03 grain given for the home town does not count for the other town (planted fault: the old way)
##   ED04 F5, grain gone, F9: the errand and the carter are still there
##   ED05 the carter's row at the granary: takes no more than ends it, that town's stock grows and not the home town's,
##        the shortage and the errand end, and the row is gone
##   ED06 a world with nothing to do on its board asks for the captain on the crag; paid once, when he is dead
##   ED07 a beat quest taken in an older save stays on the board and still ends
##
##   godot --headless --path game --script res://tests/pr/test_errand_can_be_done.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")

var v: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _begin(preset: String, world_seed: int) -> RealmLauncher:
	var tmp := OS.get_user_data_dir().path_join("pr_errand_%s_%d" % [preset, world_seed])
	DirAccess.make_dir_recursive_absolute(tmp)
	var la: RealmLauncher = FD.make_launcher(self, tmp, "sandbox")
	for _i in 3:
		await process_frame
	la.menu_node.select_preset(preset)
	la.menu_node.set_world_seed(world_seed)
	la.menu_node.start_watch_world(5)
	la.menu_node.select_experience("sandbox")
	var cfg: Dictionary = la.menu_node.launch_new_world()
	if not bool(cfg.get("ok", false)):
		push_error("journey: " + String(cfg.get("error", "")))
	for _i in 30:
		await process_frame
	v = la.active_world as LivingValley
	ValleyOrientation.of(v).set_process(false)
	await _close()
	return la


func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e)
	await _settle(2)


func _close() -> void:
	for _i in 4:
		if v.hud_orchestrator == null or not v.hud_orchestrator.is_interaction_card_open():
			return
		await _key(KEY_ESCAPE)


## Stands him at `p` and presses E: the card's choice ids.
func _open(p: Vector3, thing: Vector3) -> Array:
	await _close()
	for off: Vector3 in [Vector3.ZERO, Vector3(-1.5, 0, 0), Vector3(0, 0, 2), Vector3(0, 0, -2), Vector3(1.5, 0, 2), Vector3(1.5, 0, -2)]:
		var at := p + off                 # somebody may stand here just now: a step aside, as a player would
		var y := float(v.world.landscape.ground_y_at(at.x, at.z)) + 0.1
		v.world.teleport_player(v.player_actor, Vector3(at.x, y, at.z))
		v.player_actor.velocity = Vector3.ZERO
		v.player_actor.face_yaw = atan2(thing.x - at.x, thing.z - at.z)
		await _settle(12)
		if v.hud.is_prompt_visible() and not v.hud.prompt_text().contains("Talk to"):
			break
	await _key(KEY_E)
	await _settle(3)
	if not v.hud_orchestrator.is_interaction_card_open():
		print("no card at %s, the player stands at %s, the words are '%s'" % [p, v.player_actor.global_position, v.hud.prompt_text()])
		return []
	return _ids()


func _buttons() -> Array:
	var out: Array = []
	var card: Control = v.hud_orchestrator.interaction_card
	for i in 10:
		var b: Button = card.call(&"choice_button_at", i) as Button if card != null else null
		if b != null:
			out.append(b)
	return out


func _ids() -> Array:
	return _buttons().map(func(b: Button) -> String: return String(b.get_meta(&"choice_id", "")))


## Down to the choice `id` and Enter.
func _pick(id: String) -> bool:
	for _i in 12:
		var f := root.gui_get_focus_owner()
		if f != null and String(f.get_meta(&"choice_id", "")) == id:
			await _key(KEY_ENTER)
			return true
		await _key(KEY_DOWN)
	return false


func _stock(sid: int) -> float:
	for g: Dictionary in v.session.price_board(sid).get("goods", []):
		if String(g.theme_id) == "grain":
			return float(g.stock)
	return -1.0


func _go() -> void:
	await process_frame
	var u = U.new("errand_can_be_done")
	var board_at := ValleyDeeds.NOTICE_BOARD_POS + Vector3(0.0, 0.0, 1.2)
	var barn_at := ValleyDeeds.GRANARY_POS + Vector3(-5.0, 0.0, 1.0)

	var la := await _begin("dark_age", 1)
	var s := v.session
	var bd: ValleyQuestBoard = s.quest_board
	s.deeds.ensure()
	var rows := bd.notices(0)
	print("dark_age 1: ", rows.map(func(n: Dictionary) -> String: return "%s | %s | %s" % [n.title, n.clock, n.how]))
	var call_row: Dictionary = {}
	for n: Dictionary in rows:
		if String(n.how) != "":
			call_row = n
			break
	u.check(not call_row.is_empty() and rows.all(func(n: Dictionary) -> bool: return String(n.source) == "errand" or bd.doable(s.quest_director.get_quest(String(n.quest_id)), "chronicle")),
		"ED01 what the board asks for can be done", rows.size())
	var qid := String(call_row.get("quest_id", ""))
	var town := int(call_row.get("settlement_id", 0))
	var ids := await _open(board_at, ValleyDeeds.NOTICE_BOARD_POS)
	u.check(ids.has("accept:" + qid) and await _pick("accept:" + qid), "ED02 taken from the board with the keys", ids)
	var told: Array = (s.surfaces.player_state(0).journal as Array).filter(func(j: Dictionary) -> bool: return String(j.get("body", "")).contains("carter"))
	u.check(String(s.quest_log.get_entry(0, qid).get("status", "")) == "active" and told.size() == 1, "ED02 the journal says how", told)
	await _close()
	# The grain, at the market's price.
	var need := int(bd.grain_calls(0)[0].measures) if bd.grain_calls(0).size() == 1 else 0
	var purse0 := int(s.surfaces.coin_of(0))
	for _i in need + 2:
		if need > 0 and int(s.deeds.pack_grain(0)) < need + 1 and not v.deeds_presenter.buy_grain().begins_with("You buy"):
			break
	var paid := purse0 - int(s.surfaces.coin_of(0))
	print("need %d, bought %d for %d of %d" % [need, s.deeds.pack_grain(0), paid, purse0])
	u.check(need > 0 and s.deeds.pack_grain(0) == need + 1, "ED03 the newcomer's purse buys it", [need, s.deeds.pack_grain(0), paid])
	s.deeds.deliver_grain(0, barn_at, [], 1)
	u.check(String(s.quest_log.get_entry(0, qid).get("status", "")) == "active" and bd.grain_calls(0).size() == 1, "ED03 grain for the home town is not grain for the other", s.quest_log.get_entry(0, qid).get("status"))
	s.deeds._pack_adjust(0, 0, 1, "", "")
	await _key(KEY_F5)
	s.deeds._pack_adjust(0, 0, -int(s.deeds.pack_grain(0)), "", "")
	var gone := int(s.deeds.pack_grain(0))
	await _key(KEY_F9)
	await _settle(20)
	s = v.session
	bd = s.quest_board
	ValleyOrientation.of(v).set_process(false)
	u.check(gone == 0 and s.deeds.pack_grain(0) == need + 1 and String(s.quest_log.get_entry(0, qid).get("status", "")) == "active" and bd.grain_calls(0).size() == 1,
		"ED04 the errand and the carter are there after F5 and F9", [gone, s.deeds.pack_grain(0), bd.grain_calls(0)])
	var home := int(s.active_settlement_id)
	var st0 := [_stock(town), _stock(home)]
	ids = await _open(barn_at, ValleyDeeds.GRANARY_POS)
	var hints := _buttons().map(func(b: Button) -> String: return b.text)
	print("granary: ", ids, " ", hints)
	u.check(ids.size() == 3 and String(ids[0]) == "send:%d" % town and await _pick("send:%d" % town), "ED05 the carter's row, taken with the keys", ids)
	await _settle(3)
	var st1 := [_stock(town), _stock(home)]
	print("stock %s -> %s; %s" % [st0, st1, s.quest_log.get_entry(0, qid)])
	u.check(s.deeds.pack_grain(0) == 1 and st1[0] - st0[0] > 300.0 * need and absf(st1[1] - st0[1]) < 1.0, "ED05 that town has the grain, he keeps the rest", [st0, st1, s.deeds.pack_grain(0)])
	u.check(String(s.quest_log.get_entry(0, qid).get("status", "")) == "completed" and bd.grain_calls(0).is_empty(), "ED05 the shortage and the errand end", s.quest_log.get_entry(0, qid).get("status"))
	ids = await _open(barn_at, ValleyDeeds.GRANARY_POS)
	u.check(ids == ["deliver", "burn"], "ED05 the carter is gone", ids)
	await _close()
	# ED07: a beat quest that is no longer offered, taken in an older save.
	s.deeds.advance_days(1)
	var old := {}
	for q: Dictionary in bd.density.beat_engine.get_quests_by_state("active"):
		if not bd.doable(q, "m5"):
			old = q
			break
	u.check(not old.is_empty() and not bd.notices(0).any(func(n: Dictionary) -> bool: return String(n.quest_id) == String(old.quest_id)), "ED07 a matter out of reach is no notice", old.get("quest_id"))
	var title := String((old.get("surfaces", {}) as Dictionary).get("title", ""))
	u.check(title != "" and bd.tidings(0, 99).any(func(t: Dictionary) -> bool: return String(t.id) == String(old.quest_id) and String(t.title) == title), "ED01 what cannot be done is news", title)
	bd.accept(0, String(old.get("quest_id", "")))
	u.check(bd.notices(0).any(func(n: Dictionary) -> bool: return String(n.quest_id) == String(old.get("quest_id", "")) and bool(n.accepted)), "ED07 taken long ago, it stays", old.get("quest_kind"))
	bd.density.director_bypass = true
	var near := int(bd.density._sorted_settlement_ids()[0])
	var sp: Dictionary = bd.density.try_spawn_situation("shortage", near)
	var sq := String((sp.get("quest", sp) as Dictionary).get("quest_id", ""))
	bd.accept(0, sq)
	s.deeds.send_grain(0, barn_at, [], near, 1)
	u.check(sq != "" and String(s.quest_log.get_entry(0, sq).get("status", "")) == "completed" and String(bd.density.beat_engine.get_quest(sq).get("state", "")) == "resolved",
		"ED07 and it still ends by its deed", [sp.get("blocked_by", ""), sq, s.quest_log.get_entry(0, sq).get("status")])
	la.queue_free()
	await _settle(5)

	la = await _begin("old_empire", 1)
	s = v.session
	bd = s.quest_board
	var raw: Array = s.quest_director.get_quests_by_state("active").filter(func(q: Dictionary) -> bool: return not bd.doable(q, "chronicle"))
	var hook := bd.hook_quest(0, 0)
	ids = await _open(board_at, ValleyDeeds.NOTICE_BOARD_POS)
	print("old_empire 1: raw %s | board %s | asked %s | news %s" % [raw.map(func(q: Dictionary) -> String: return String(q.quest_kind)), ids, hook.get("title"), bd.tidings(0)])
	u.check(raw.all(func(q: Dictionary) -> bool: return not ids.has("accept:" + String(q.quest_id))) and (raw.is_empty() or not bd.tidings(0).is_empty()), "ED01 what cannot be done is not work", ids)
	u.check(ids == ["accept:errand_crag_captain"] and String(hook.get("quest_id", "")) == "errand_crag_captain", "ED06 nothing else to do: the captain on the crag", [ids, hook.get("quest_id")])
	u.check(String(hook.get("clock", "x")) == "" and await _pick("accept:errand_crag_captain"), "ED06 no made-up days, and taken with the keys", hook.get("clock"))
	ids = await _open(board_at, ValleyDeeds.NOTICE_BOARD_POS)
	u.check(not ids.has("turn_in:errand_crag_captain"), "ED06 no pay while he lives", ids)
	await _close()
	s.deeds.bandit_slain(0, ValleyDeeds.CAPTAIN_KEY, Vector3.ZERO, [])
	var p0 := int(s.surfaces.coin_of(0))
	ids = await _open(board_at, ValleyDeeds.NOTICE_BOARD_POS)
	u.check(ids.has("turn_in:errand_crag_captain") and await _pick("turn_in:errand_crag_captain"), "ED06 dead, he is paid for", ids)
	await _close()
	ids = await _open(board_at, ValleyDeeds.NOTICE_BOARD_POS)
	u.check(int(s.surfaces.coin_of(0)) - p0 == 40 and not ids.any(func(i: String) -> bool: return i.contains("crag_captain")), "ED06 once", [p0, s.surfaces.coin_of(0), ids])
	la.queue_free()
	await _settle(5)
	quit(u.finish())
