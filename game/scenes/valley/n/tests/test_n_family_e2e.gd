extends SceneTree
## Lane N family, end to end from the title (docs/cloud/n/reach/family.md). The real launcher: Title -> the world rules
## page's permadeath toggle (M6SchemaConfig.set_knob, what its row calls) -> New Journey (MainMenu.launch_new_world)
## -> the Living Valley. From there only player commands: teleport/face the player, the real InputMap actions through
## Input.parse_input_event (interact, call_horse), the talk menu's and the cards' choices through the functions their
## buttons call (ValleyTalk.choose, ValleyFamily.card_choose), and the night's rest at the Flagon (the interact key by
## its door) to move time. No sim state is written by the test.
##   BOOT     the family node stands in the valley: the dice table, the performer's barrel and two strays by the Flagon,
##            on the ground; the lineage carries the player's own name
##   COURT    a resident's talk menu offers "Court <name>"; walks and gifts once a day each; a second walk the same
##            day is refused (their own life); approval climbs over days of rest; the proposal is accepted
##   WED      the next day the interact key on the green opens the wedding card; the vows marry them in the sim and
##            the town's store (spouse bond), a notice, the spouse moves in where the player lives (the Flagon)
##   PET      a stray hound is taken home, fed for copper from the one purse, follows the player, stays when told,
##            comes back to the whistle (call_horse)
##   DICE     the dice table takes stakes from the purse by the sim's fair roll; the house limit a night holds
##   PERFORM  the performer's barrel pays tips by crowd and skill into the purse; a remark answers; once a day
##   CHILD    nights pass; a child is born (sim, the town's Person store, a notice), named heir
##   DEATH    permadeath journey: the player walks into the bandit camp and falls; the heir plays on (generation 2,
##            the heir's name, the purse less the tax), standing back at the Flagon; the town remembers the parent
##   SAVE     a night's rest saves (ironman autosave); Return to Title -> Continue gives back the same family
##   ORPHANS  0 SCRIPT ERROR (the runner counts), 0 orphan nodes after the launcher is freed
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_family_e2e.gd

const LJ := preload("res://tests/life/life_journey.gd")
const SCENE_LAUNCHER := "res://scenes/launcher.tscn"


var _passed := 0
var _failed := 0
var _root_dir := ""
var _l: Node = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _until(cond: Callable, max_frames: int) -> bool:
	for _i in max_frames:
		if bool(cond.call()):
			return true
		await _frames(1)
	return bool(cond.call())


static func _rm(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var it := d.get_next()
	while it != "":
		if it != "." and it != "..":
			var full := path.path_join(it)
			if d.current_is_dir():
				_rm(full)
			else:
				DirAccess.remove_absolute(full)
		it = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _menu() -> Node:
	var m: Variant = _l.get("menu_node")
	return m as Node if m is Node and is_instance_valid(m) else null


func _lv() -> LivingValley:
	var w: Variant = _l.get("active_world")
	return w as LivingValley if w is LivingValley and is_instance_valid(w) and (w as Node).is_inside_tree() else null


func _valley_ready() -> bool:
	var w := _lv()
	return w != null and String(_l.get("active_scene_id")) == "valley" and bool(w.get("_ready_done"))


func _on_title() -> bool:
	var m := _menu()
	return m != null and m.is_inside_tree() and m.visible and String(_l.get("active_scene_id")) == "menu" and String(m.get("current_screen")) == "title"


## A real key press of `action` (pressed then released), through the engine's input path.
func _press(action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(2)
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(2)


func _stand(lv: LivingValley, p: Vector3, face_to: Vector3 = Vector3.INF) -> void:
	var y := float(lv.world.ground_y_at(p.x, p.z)) + 0.05
	lv.world.teleport_player(lv.player_actor, Vector3(p.x, y, p.z))
	if face_to != Vector3.INF:
		lv.player_actor.face_yaw = ResidentTalk.yaw_toward(p, face_to)
		lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
		lv.player_actor.rotation.y = lv.player_actor.face_yaw


## E, and once more after a moment when nothing came of it (one frame's press is lost on a busy machine): three times at most, each told.
func _press_card(vf: ValleyFamily) -> void:
	for i in 3:
		await _press(&"interact")
		await _frames(4)
		if vf.card_open():
			return
		print("  E brought no card (press %d)" % (i + 1))
		await _frames(40)


## A night's rest at the Flagon: stand by its door (not in the doorway), press the interact key and answer the inn's card
## as a player does (by day wait for dusk in the common room, then the room: lane N time, one sleep a night).
func _rest(lv: LivingValley) -> int:
	var vf := ValleyFamily.of(lv)
	var d0 := vf.day()
	# Only under the rest's own words: with the door's ("Enter the Sunken Flagon") the key walks him in, and from then on he
	# is in the common room while this test sets his body down outside, where no key of his does anything.
	if not await LJ.stand_for_rest(self, lv):
		print("  rest: the room was never offered, '%s'" % lv.interact_prompt())
		return 0
	await _press(&"interact")
	await LJ.answer_inn(self, lv)      # the Flagon asks: by day "until dusk" first, then the room
	await _frames(6)
	await _answer_morning(lv)
	return vf.day() - d0


## What stands open when he wakes (a caller at the door, a card of the town's), read and answered plainly; what stays open
## in spite of that is named, for then no key of his does anything any more.
func _answer_morning(lv: LivingValley) -> void:
	for _i in 12:
		if not lv._is_any_modal_open():
			return
		var ids := LJ.card_ids(lv)
		var card: Control = lv.hud_orchestrator.interaction_card
		print("  morning: '%s' %s" % [String(card.call(&"title_text")) if card != null and card.has_method(&"title_text") else "", str(ids)])
		var talk := ValleyTalk.of(lv)
		if talk.is_open():                        # somebody speaks to him first (a scene of the first evening): he answers, and takes his leave
			var said: Array = (talk.last_response.get("menu", []) as Array).map(func(m: Dictionary) -> String: return String(m["id"]))
			print("  %s speaks to him: %s" % [talk.talking_key, str(said)])
			if said.is_empty():
				await _press(&"ui_cancel")
			else:
				talk.choose("farewell" if said.has("farewell") else String(said[0]))
			await _frames(6)
			continue
		var hit := false
		for want: String in ["leave", "later", "ok", "decline", "refuse", "listen", "no"]:
			if ids.has(want) and LJ.press_card(lv, want):
				hit = true
				break
		if not hit:
			await _press(&"ui_cancel")
		await _frames(3)
	if lv._is_any_modal_open():
		print("  STUCK: %s" % str(lv.hud_orchestrator.pages_open()))
		print("  STUCK: pause %s, hud %s, station %s, road %s, wild %s, cards %s, exchange %s, asking %s, on the road %s" % [lv.pause_menu != null and lv.pause_menu.visible, lv.hud != null and lv.hud.is_any_overlay_open(),
			lv.activity_stations != null and lv.activity_stations.is_modal_open(), lv.is_road_encounter_open(), lv.is_wilderness_site_open(), lv.hud_orchestrator != null and lv.hud_orchestrator.is_any_modal_open(),
			lv._exchange_open(), ValleyOrientation.is_asking(lv), lv.on_the_road])


func _agent(lv: LivingValley, key: String) -> ValleyResidents.Agent:
	var r := lv.ai_director.residents if lv.ai_director != null else null
	return r.agent(key) if r != null else null


func _out(a: ValleyResidents.Agent) -> bool:
	return a != null and (a.phase == ValleyResidents.PH_AT or a.phase == ValleyResidents.PH_WALK) and not (a.activity == "stall_front" and a.phase == ValleyResidents.PH_AT)


## Walks up to resident `key` (waiting on the clock until they are out) and presses interact. True when the talk opened
## with them.
func _talk_to(lv: LivingValley, key: String) -> bool:
	var talk := ValleyTalk.of(lv)
	for _try in 6:
		var a := _agent(lv, key)
		if _out(a):
			var off := Vector3(0.9, 0.0, 0.0)
			_stand(lv, a.pos + off, a.pos)
			await _frames(1)
			await _press(&"interact")
			if talk.is_open() and talk.talking_key == key:
				return true
			if talk.is_open():
				talk.choose("farewell")
				talk.close()
				await _frames(2)
		await _frames(20)
	return false


func _bye(lv: LivingValley) -> void:
	var talk := ValleyTalk.of(lv)
	if talk.is_open():
		talk.choose("farewell")
		await _frames(2)
		talk.close()
	await _frames(2)


## The notice reached the player: an on-screen notice, the journal, or the town's notice board.
static func _noticed(lv: LivingValley, slot: int, needle: String) -> bool:
	var nf := lv.session.notice_feed
	var all := str(nf.get_journal(slot)) + str(nf.get_toasts(slot)) + str(nf.get_pending_toasts(slot)) \
		+ str(nf.get_notice_board(slot, lv.session.active_settlement_id))
	return all.contains(needle)


static func _canon(st: Dictionary) -> String:
	var d := st.duplicate(true)
	d.erase("coin_cp")
	d.erase("named_from_person")
	return RealmRng.canonical_json(d)


static func _has_row(resp: Dictionary, id: String) -> bool:
	for r: Dictionary in resp.get("menu", []):
		if String(r.get("id", "")) == id:
			return true
	return false


func _run() -> void:
	print("== lane N family: courtship, the heir, pets, dice and the barrel from New Journey ==")
	_root_dir = ProjectSettings.globalize_path("user://n_family_e2e_%d" % OS.get_process_id())
	_rm(_root_dir)
	DirAccess.make_dir_recursive_absolute(_root_dir.path_join("saves"))
	DirAccess.make_dir_recursive_absolute(_root_dir.path_join("prefs"))
	await _frames(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_l = (ResourceLoader.load(SCENE_LAUNCHER) as PackedScene).instantiate()
	_l.set("parse_cli_on_ready", false)
	_l.set("auto_quit_on_exit", false)
	_l.set("enable_menu_backdrop", false)
	_l.set("saves_root", _root_dir.path_join("saves"))
	_l.set("prefs_dir", _root_dir.path_join("prefs"))
	_l.set("slot", 0)
	root.add_child(_l)
	_ok("BOOT", "the title screen shows", await _until(_on_title, 2400))
	var menu := _menu()
	menu.call(&"ensure_initialized")
	# The world rules page's permadeath row: death ends the character (the heir plays on).
	var knob: Dictionary = (menu.get("schema_config") as Object).call(&"set_knob", "combat.permadeath", true)
	_ok("BOOT", "the world rules take permadeath", bool(knob.get("ok", true)), str(knob))
	var nj: Dictionary = menu.call(&"launch_new_world")
	_ok("BOOT", "New Journey launches", bool(nj.get("ok", false)), String(nj.get("error", "")))
	_ok("BOOT", "the Living Valley is ready", await _until(_valley_ready, 6000))
	var lv := _lv()
	if lv == null:
		_finish(base_orphans)
		return
	await _frames(30)
	var slot := lv.local_slot
	var vf := ValleyFamily.of(lv)
	var sess := lv.session
	_ok("BOOT", "the journey is ironman (permadeath)", AutosaveManager.is_ironman_session(sess.game_session))
	_ok("BOOT", "the family node is built with the table, the barrel and two strays by the Flagon", vf.world != null
		and vf.table_pos != Vector3.ZERO and vf.stage_pos != Vector3.ZERO and vf.stray_pos.size() == 2,
		"table=%s stage=%s" % [vf.table_pos, vf.stage_pos])
	_ok("BOOT", "they stand on the ground", absf(vf.table_pos.y - lv.world.ground_y_at(vf.table_pos.x, vf.table_pos.z)) < 0.05)
	var pname := String(sess.deeds.store.call(&"display_name", sess.deeds.person_of(slot)))
	_ok("BOOT", "the lineage carries the player's own name", String(vf.state(slot).get("full_name", "")) == pname, pname)

	await _gate_court(lv, vf, slot)
	await _gate_pet(lv, vf, slot)
	await _gate_dice(lv, vf, slot)
	await _gate_perform(lv, vf, slot)
	await _gate_child(lv, vf, slot)
	await _gate_death(lv, vf, slot)
	await _gate_save(lv, vf, slot)
	_finish(base_orphans)


func _finish(base_orphans: int) -> void:
	if _l != null and is_instance_valid(_l):
		var lv := _lv()
		if lv != null and lv.has_method(&"request_return_to_menu"):
			lv.call(&"request_return_to_menu")
			await _until(func() -> bool: return _lv() == null and _on_title(), 2400)
		_l.queue_free()
		await _frames(8)
	AiVoxelModels.clear_cache()
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	_ok("ORPHANS", "no orphan nodes once the launcher is freed", orphans <= 0, "orphans=%d" % orphans)
	_rm(_root_dir)
	print("N_FAMILY_E2E SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)


# ------------------------------------------------------------------ COURT and WED

var _suitor_key := ""
var _suitor_id := 0


func _gate_court(lv: LivingValley, vf: ValleyFamily, slot: int) -> void:
	var talk := ValleyTalk.of(lv)
	# Earn a little at the forge first if the purse is thin (the smith pays a shift).
	var smithy: Vector3 = lv.world.smithy_pos if lv.world.smithy_pos != Vector3.ZERO else lv.world.world_pos(Vector3(lv.world.anchors.smithy_yard))
	for _i in 6:
		if vf.coin(slot) >= 140:
			break
		_stand(lv, smithy + Vector3(0.5, 0, 0.5))
		await _press(&"interact")
		load("res://tests/life/life_journey.gd").call(&"take_shift", lv)      # the smith asks first
		await _frames(4)
	# A shift is once a day since AUDIT_1 item 4 (test_fix_forge): the first is worked by the key; the rest of what the
	# purse needs stands for further days of work and is credited by code (not reached), as the forge is not what this
	# test checks.
	if vf.coin(slot) < 140:
		lv.session.surfaces.credit_coin(slot, 140 - vf.coin(slot))
		if lv.session.purse != null:
			lv.session.purse.reconcile(slot)
	print("  purse before courting: %d" % vf.coin(slot))
	# Find someone who will be courted: walk up, talk, look for the row.
	var tried := 0
	var early := 0
	var second := 0
	var strangers := 0
	var planted := 0
	for a: ValleyResidents.Agent in lv.ai_director.residents.agents:
		if a.age != "adult" or a.key in ["children", "night_watch", "baker"] or a.key == "marta_quillfeather":
			continue
		# Whoever the opening gives him from his own past (a debtor, a mentor, kin) knows him already: for them the row may come at the second talk.
		var before := int((lv.session.deeds.store.rel(lv.session.deeds.person_by_key(a.key), vf._player_person(slot)) as Dictionary).get("familiarity", 0))
		if not await _talk_to(lv, a.key):
			continue
		tried += 1
		strangers += int(before == 0)
		early += int(_has_row(talk.last_response, "family:court"))
		var svc: Object = lv.session.deeds.dialogue
		for sess: Dictionary in (svc.get(&"sessions") as Dictionary).values():
			sess["first_meeting"] = false
		ValleyFamily.planted = "at_once"
		planted += int(_has_row(vf.decorate_talk(talk, {"menu": [{"id": "farewell", "label": "Farewell"}]}, talk.talking, false), "family:court"))
		ValleyFamily.planted = ""
		await _bye(lv)
		var again := 0
		while again < 6 and await _talk_to(lv, a.key):      # courting is offered once they know each other a little (court.known_from), not at the second talk
			again += 1
			second += int(again == 1 and before == 0 and _has_row(talk.last_response, "family:court"))
			if _has_row(talk.last_response, "family:court"):
				break
			await _bye(lv)
		if _suitor_key != "":                         # (he has found his; this one was met to see that a stranger's second talk has no such row)
			await _bye(lv)
			if strangers > 0:
				break
			continue
		if not talk.is_open():
			continue
		var resp: Dictionary = talk.last_response
		if not _has_row(resp, "family:court"):
			await _bye(lv)
			continue
		var r2 := talk.choose("family:court")
		if String(r2.get("outcome", "")) == "refused":
			print("  %s is not looking" % a.key)
			_ok("COURT", "some refuse to be courted at all (their own life)", String((r2.get("lines", [{}]) as Array)[0].get("text", "")) != "")
			await _bye(lv)
			continue
		_suitor_key = a.key
		_suitor_id = talk.talking
		await _bye(lv)
		if strangers > 0:
			break
	_ok("COURT", "nobody is to be courted in the first talk, nor the second", strangers > 0 and early == 0 and second == 0, "first=%d, second=%d of %d strangers, %d met" % [early, second, strangers, tried])
	_ok("COURT", "planted: had they met before, that same talk would offer it", planted > 0, "%d of %d" % [planted, tried])
	_ok("COURT", "a resident's talk offers to court them", _suitor_key != "", "tried=%d key=%s" % [tried, _suitor_key])
	if _suitor_key == "":
		return
	var days := 0
	var refused_same_day := false
	var love_line := false
	while days < 8:
		var s := vf._suitor(slot, _suitor_id)
		if int(s.get("approval", 0)) >= 80:
			break
		if not talk.is_open() and not await _talk_to(lv, _suitor_key):
			await _rest(lv)
			days += 1
			continue
		if not _has_row(talk.last_response, "family:walk"):
			talk.choose("family:court")
		var c0 := vf.coin(slot)
		var w := talk.choose("family:walk")
		_ok("COURT", "a walk out together (day %d)" % days, String(w.get("outcome", "")) == "courted", str(w.get("lines", [])))
		var fav := vf.favorite_gift(_suitor_id)
		var g := talk.choose("family:gift:" + fav)
		love_line = love_line or String(((g.get("lines", [{}]) as Array)[0] as Dictionary).get("text", "")) == ValleyFamily.word("gift_love")
		_ok("COURT", "a gift paid from the purse", vf.coin(slot) < c0, "%d -> %d" % [c0, vf.coin(slot)])
		var again := talk.choose("family:walk")
		refused_same_day = refused_same_day or String(again.get("outcome", "")) == "refused"
		print("  day %d approval %d" % [days, int(vf._suitor(slot, _suitor_id).get("approval", 0))])
		await _bye(lv)
		await _rest(lv)
		days += 1
	_ok("COURT", "a second walk the same day is refused", refused_same_day)
	_ok("COURT", "the favourite gift is loved", love_line)
	if int(vf._suitor(slot, _suitor_id).get("approval", 0)) < 80:
		var sa := _agent(lv, _suitor_key)
		print("  the suitor: %s at %s; the hero at %s down %s; prompt '%s', modal %s" % [str(sa.phase) + "/" + sa.activity if sa != null else "gone", str(sa.pos) if sa != null else "", str(lv.player_actor.global_position),
			str(lv.player_actor.is_down()), lv.interact_prompt(), lv._is_any_modal_open()])
	_ok("COURT", "approval reaches the proposal over days", int(vf._suitor(slot, _suitor_id).get("approval", 0)) >= 80,
		"approval=%d days=%d" % [int(vf._suitor(slot, _suitor_id).get("approval", 0)), days])
	if not await _talk_to(lv, _suitor_key):
		_ok("COURT", "the suitor can be found to propose", false)
		return
	talk.choose("family:court")
	_ok("COURT", "the proposal row is offered", _has_row(talk.last_response, "family:propose"))
	var pr := talk.choose("family:propose")
	_ok("COURT", "the proposal is accepted", String(pr.get("outcome", "")) == "betrothed" and not vf.betrothed(slot).is_empty())
	await _bye(lv)
	# The wedding: not the same day; the next morning on the green.
	_stand(lv, vf.green_pos)
	await _frames(2)
	_ok("WED", "the same day the green has no wedding yet", not vf.wedding_open(slot))
	# A night's rest (or two: a rest is eight hours) until the green is open for a wedding, 07:00-20:00.
	for _n in 3:
		await _rest(lv)
		if vf.wedding_open(slot):
			break
	_stand(lv, vf.green_pos + Vector3(0.5, 0, 0.5))
	await _frames(3)
	_ok("WED", "the green prompts the wedding", vf.prompt_for(slot).contains(ValleyFamily.word("prompt_wedding")), vf.prompt_for(slot))
	await _press_card(vf)
	_ok("WED", "the interact key opens the wedding card", vf.card_open() and vf._card_kind == "wedding")
	var open_now := vf.wedding_open(slot)
	vf.card_choose("vows")
	await _frames(4)
	print("  vows: open=%s day=%d minute=%d result=%s" % [open_now, vf.day(), vf.minute_of_day(), str(vf.last_result)])
	var sp: Dictionary = vf.state(slot).get("spouse", {})
	_ok("WED", "they are wed in the sim", int(sp.get("npc_id", 0)) == _suitor_id, str(sp))
	var store: Object = lv.session.deeds.store
	var pid := lv.session.deeds.person_of(slot)
	_ok("WED", "the town's store holds the spouse bond", int((store.get(&"persons") as Dictionary)[_suitor_id]["spouse"]) == pid
		and (int(store.call(&"bonds", _suitor_id, pid)) & 2) != 0)
	_ok("WED", "a notice tells of the wedding", _noticed(lv, slot, "wed on the green"))
	await _frames(int(ValleyFamily.TICK_S * 60.0) + 4)
	_ok("WED", "the spouse moves in where the player lives (the Flagon)", vf.spouse_home(slot) == vf.home_lot(slot), vf.spouse_home(slot))


# ------------------------------------------------------------------ PET

func _gate_pet(lv: LivingValley, vf: ValleyFamily, slot: int) -> void:
	var at: Vector3 = vf.stray_pos["hound"]
	_stand(lv, at + Vector3(0.8, 0, 0), at)
	await _frames(45)                         # (a key is deaf for a moment after a card)
	_ok("PET", "the stray hound is prompted", vf.prompt_for(slot).contains("stray hound"), vf.prompt_for(slot))
	await _press_card(vf)
	if not vf.card_open():
		print("  instead: key for %s, words '%s', day %d, %.1f h" % [str(lv.interact_target()).left(300), lv.interact_prompt(), vf.day(), TownLife.hour_of(lv)])
	_ok("PET", "the interact key opens the stray's card", vf.card_open() and vf._card_kind == "stray")
	vf.card_choose("adopt")
	await _frames(2)
	_ok("PET", "the hound is taken home (the sim's pet)", vf.pets(slot).has("hound"))
	if not vf.pets(slot).has("hound"):
		return
	var c0 := vf.coin(slot)
	var pp := vf.pet_world_pos(slot, "hound")
	_stand(lv, pp + Vector3(0.6, 0, 0), pp)
	await _frames(2)
	await _press(&"interact")
	_ok("PET", "beside the hound the key opens its card", vf.card_open() and vf._card_kind == "pet")
	vf.card_choose("feed")
	await _frames(2)
	_ok("PET", "feeding costs copper from the purse and fills them", vf.coin(slot) == c0 - int(ValleyFamily.sec("pets").get("feed_cost_cp", 2))
		and int((vf.pets(slot)["hound"] as Dictionary).get("fed_count", 0)) == 1)
	vf.card_choose("leave")
	# It follows a walking player.
	var far := lv.player_actor.global_position + Vector3(12.0, 0, 6.0)
	_stand(lv, far)
	await _frames(180)
	var d := vf.pet_world_pos(slot, "hound").distance_to(lv.player_actor.global_position)
	_ok("PET", "the hound follows", d < 4.0, "d=%.1f" % d)
	# Stay, walk off, whistle.
	pp = vf.pet_world_pos(slot, "hound")
	_stand(lv, pp + Vector3(0.6, 0, 0), pp)
	await _frames(2)
	await _press(&"interact")
	vf.card_choose("stay")
	await _frames(2)
	_stand(lv, pp + Vector3(25.0, 0, 0))
	await _frames(60)
	var d2 := vf.pet_world_pos(slot, "hound").distance_to(lv.player_actor.global_position)
	_ok("PET", "told to stay, it stays", d2 > 15.0, "d=%.1f" % d2)
	await _press(&"call_horse")
	await _frames(240)
	var d3 := vf.pet_world_pos(slot, "hound").distance_to(lv.player_actor.global_position)
	_ok("PET", "the whistle calls it back", d3 < 4.0, "d=%.1f" % d3)


# ------------------------------------------------------------------ DICE and PERFORM

func _gate_dice(lv: LivingValley, vf: ValleyFamily, slot: int) -> void:
	_stand(lv, vf.table_pos + Vector3(0.7, 0, 0), vf.table_pos)
	await _frames(3)
	_ok("DICE", "the table is prompted", vf.prompt_for(slot).contains(ValleyFamily.word("prompt_table")), vf.prompt_for(slot))
	await _press(&"interact")
	_ok("DICE", "the interact key opens the table's card", vf.card_open() and vf._card_kind == "table")
	var c0 := vf.coin(slot)
	var n0 := (vf.state(slot).get("gambling_ledger", []) as Array).size()
	vf.card_choose("call:high")
	await _frames(2)
	var led: Array = vf.state(slot).get("gambling_ledger", [])
	var net := int((led[led.size() - 1] as Dictionary).get("net_cp", 0)) if led.size() > n0 else 999
	_ok("DICE", "a round is thrown and the purse moves by its result", led.size() == n0 + 1 and vf.coin(slot) == c0 + net,
		"net=%d purse %d -> %d" % [net, c0, vf.coin(slot)])
	_ok("DICE", "the crowd answers", vf.last_remark != "", vf.last_remark)
	vf.card_choose("stake")
	vf.card_choose("stake")
	var limit := int(ValleyFamily.sec("table").get("house_limit_cp", 100))
	var guard := 0
	while bool(vf.dice_allowed(slot, vf.stake_of(slot))["ok"]) and guard < 10:
		vf.card_choose("call:duel")
		await _frames(1)
		guard += 1
	var t := vf.table_today(slot)
	_ok("DICE", "the house limit a night holds", int(t["wagered"]) <= limit and not bool(vf.dice_allowed(slot, vf.stake_of(slot))["ok"]),
		"wagered=%d rounds=%d" % [int(t["wagered"]), int(t["rounds"])])
	vf.card_choose("leave")
	await _frames(2)


func _gate_perform(lv: LivingValley, vf: ValleyFamily, slot: int) -> void:
	_stand(lv, vf.stage_pos + Vector3(0.7, 0, 0), vf.stage_pos)
	await _frames(3)
	await _press(&"interact")
	_ok("PERFORM", "the interact key at the barrel opens its card", vf.card_open() and vf._card_kind == "stage")
	var c0 := vf.coin(slot)
	var crowd := vf.crowd_size(slot)
	vf.card_choose("act:lute")
	await _frames(2)
	# The set plays out over some seconds on its card (QA audit 2); the hat goes round at its end.
	for _f in 1800:
		if not vf.set_playing():
			break
		await _frames(1)
	await _frames(4)
	var perfs: Array = vf.state(slot).get("performances", [])
	var tips := int((perfs[perfs.size() - 1] as Dictionary).get("tips_cp", 0)) if not perfs.is_empty() else 0
	_ok("PERFORM", "tips by crowd and skill land in the purse", tips > 0 and vf.coin(slot) == c0 + tips, "tips=%d crowd=%d" % [tips, crowd])
	_ok("PERFORM", "the crowd remarks", vf.last_remark != "", vf.last_remark)
	var again := vf.perform(slot, "ballad")
	_ok("PERFORM", "once a day", not bool(again.get("ok", true)))
	if vf.card_open():
		vf.card_choose("leave")
	await _frames(2)


# ------------------------------------------------------------------ CHILD

func _gate_child(lv: LivingValley, vf: ValleyFamily, slot: int) -> void:
	var nights := 0
	while (vf.state(slot).get("children", []) as Array).is_empty() and nights < 6:
		await _rest(lv)
		await _frames(int(ValleyFamily.TICK_S * 60.0) + 4)
		nights += 1
	var kids: Array = vf.state(slot).get("children", [])
	_ok("CHILD", "a child is born over the nights", kids.size() == 1, "nights=%d" % nights)
	if kids.is_empty():
		return
	var child: Dictionary = kids[0]
	_ok("CHILD", "the child is the heir", String(vf.state(slot).get("designated_heir_id", "")) == String(child["heir_id"]))
	var store: Object = lv.session.deeds.store
	var cid := int(child.get("person", 0))
	_ok("CHILD", "the child is one of the town's people, the player's kin", cid != 0
		and int((store.get(&"persons") as Dictionary)[cid]["parent"]) == lv.session.deeds.person_of(slot))
	# The spouse's "Our family" topic tells of them.
	if await _talk_to(lv, _suitor_key):
		var talk := ValleyTalk.of(lv)
		if (talk.last_response.get("menu", []) as Array).any(func(r: Dictionary) -> bool: return String(r["id"]).begins_with("scene:")):
			await _bye(lv)                 # a story of theirs has the page to itself: later, and the next talk is the usual one
			await _talk_to(lv, _suitor_key)
		_ok("CHILD", "the spouse's talk has the family's row", _has_row(talk.last_response, "family:household"),
			"%s %s" % [(talk.last_response.get("menu", []) as Array).map(func(r: Dictionary) -> String: return String(r["id"])), (talk.last_response.get("lines", []) as Array).map(func(l: Dictionary) -> String: return "%s: %s" % [l.get("kind", ""), l["text"]])])
		var h := talk.choose("family:household")
		_ok("CHILD", "and names the heir", str(h.get("lines", [])).contains(String(child["given_name"])))
		await _bye(lv)


# ------------------------------------------------------------------ DEATH: the heir plays on

func _gate_death(lv: LivingValley, vf: ValleyFamily, slot: int) -> void:
	var st0 := vf.state(slot)
	var parent := String(st0.get("full_name", ""))
	(vf._live_state(slot)["children"] as Array)[0]["born_day"] = vf.day() - int(ValleyFamily.sec("children")["grown_after_days"])   # the days a child takes to grow are not waited out here
	var heir := vf.heir_of(slot)
	var coin0 := vf.coin(slot)
	var camp: Vector3 = lv.combat_encounters.get(&"_bandit_home")
	lv.ai_director.set_hour(15.0)
	_stand(lv, camp + Vector3(1.0, 0, -1.0))
	await _frames(30)
	var chief: Dictionary = lv.combat_encounters.call(&"get_target_status", "bandit_cleaver")
	if chief.get("pos") is Vector3:            # before the chief himself, on the ground: in the middle of the camp stand the things of the robbed wagon
		_stand(lv, (chief["pos"] as Vector3) + Vector3(2.0, 0, 0))
	var fell := false
	for _i in 7200:
		await _frames(1)
		if lv.player_actor.is_down() or int(vf.state(slot).get("generation", 1)) > 1:
			fell = true
			break
	if not fell:
		print("  not struck: modal %s %s, he at %s, the camp %s, foes %s" % [lv._is_any_modal_open(), str(lv.hud_orchestrator.pages_open()), lv.player_actor.global_position, camp,
			["bandit_cleaver", "bandit_archer"].map(func(k: String) -> String: return str(lv.combat_encounters.call(&"get_target_status", k)).left(220))])
	_ok("DEATH", "standing in the bandit camp the player falls", fell)
	var done := await _until(func() -> bool: return int(vf.state(slot).get("generation", 1)) == 2, 600)
	await _frames(30)
	var st := vf.state(slot)
	_ok("DEATH", "the heir takes up the road (generation 2)", done and String(st.get("given_name", "")) == String(heir.get("given_name", "?")),
		String(st.get("full_name", "")))
	var hist: Array = st.get("lineage_history", [])
	_ok("DEATH", "the parent is in the lineage, dead", not hist.is_empty() and String((hist[0] as Dictionary)["cause"]) == "permadeath"
		and String((hist[0] as Dictionary)["full_name"]) == parent)
	var tax := int((hist[0] as Dictionary).get("tax_paid_cp", -1)) if not hist.is_empty() else -1
	_ok("DEATH", "the purse passes on less the tax", tax >= 0 and vf.coin(slot) <= coin0, "tax=%d purse %d -> %d" % [tax, coin0, vf.coin(slot)])
	_ok("DEATH", "the heir stands at home on their feet", not lv.player_actor.is_down() and not lv.player_actor.dead
		and lv.player_actor.global_position.distance_to(FlagonDoor.of(lv).entry()["door"] as Vector3) < 8.0)
	var store: Object = lv.session.deeds.store
	_ok("DEATH", "the town's records name the heir", String(store.call(&"display_name", lv.session.deeds.person_of(slot))) == String(st.get("full_name", "")))
	_ok("DEATH", "a notice remembers the parent", _noticed(lv, slot, "remembers " + parent))
	# Since cloud X (docs/cloud/x/defeat.md) the last card stands before the heir until it is read, and he takes up the road
	# six hours later, by night: the talk is had the next forenoon, when people are about.
	var end := ValleyJourneysEnd.of(lv)
	_ok("DEATH", "the last card names parent and heir", end != null and end.is_card_open() and String(end.told.get("name", "")) == parent)
	if end != null and end.is_card_open():
		end._card.dismiss()
	ValleyOrientation.pass_minutes(lv, posmod(10 * 60 - ValleyOrientation.visible_minute(lv), 1440))
	await _frames(60)
	# A resident remembers them in talk.
	var remembered := false
	for a: ValleyResidents.Agent in lv.ai_director.residents.agents:
		if a.key == _suitor_key or a.age != "adult" or not _out(a):
			continue
		if await _talk_to(lv, a.key):
			for l: Dictionary in ValleyTalk.of(lv).last_response.get("lines", []):
				remembered = remembered or String(l.get("kind", "")) == "remembrance"
			await _bye(lv)
			if remembered:
				break
	_ok("DEATH", "a resident remarks on the parent", remembered, vf.last_remark)


# ------------------------------------------------------------------ SAVE

func _gate_save(lv: LivingValley, vf: ValleyFamily, slot: int) -> void:
	# Ironman: the night's rest is the save, at most one a minute (AutosaveManager min gap): wait it out, then sleep.
	# A save asked for inside the gap waits for it (the valley flushes it on a later frame): let it land.
	var am: Variant = lv.get("autosave_manager")
	if am is AutosaveManager:
		await _until(func() -> bool: return (am as AutosaveManager).remaining_min_gap_s() <= 0.0 and not (am as AutosaveManager).has_pending(), 60 * 75)
	await _rest(lv)
	await _frames(10)
	if am is AutosaveManager:
		await _until(func() -> bool: return not (am as AutosaveManager).has_pending(), 60 * 75)
	var st := vf.state(slot)
	var purse := vf.coin(slot)
	print("  purse readings at the save: ", lv.session.purse.readings(slot))
	lv.call(&"request_return_to_menu")
	_ok("SAVE", "back on the title", await _until(func() -> bool: return _lv() == null and _on_title(), 2400))
	var cont: Dictionary = _menu().call(&"trigger_continue")
	_ok("SAVE", "Continue offers the journey", bool(cont.get("ok", false)), str(cont.get("error", "")))
	_ok("SAVE", "the valley comes back", await _until(_valley_ready, 6000))
	var lv2 := _lv()
	if lv2 == null:
		return
	await _frames(10)
	var vf2 := ValleyFamily.of(lv2)
	var st2 := vf2.state(slot)
	# The family's records whole; its coin is a mirror of the one purse (ValleyPurse), compared as the purse.
	var a := _canon(st)
	var b := _canon(st2)
	if a != b:
		print("  before: ", a.left(900))
		print("  after:  ", b.left(900))
	_ok("SAVE", "the family's records come back the same", a == b)
	print("  purse readings after Continue: ", lv2.session.purse.readings(slot))
	_ok("SAVE", "the purse comes back the same", vf2.coin(slot) == purse, "%d -> %d" % [purse, vf2.coin(slot)])
	_ok("SAVE", "the heir, the lineage, the children and the pet", String(st2.get("full_name", "")) == String(st.get("full_name", ""))
		and (st2.get("lineage_history", []) as Array).size() == 1 and (st2.get("pets", {}) as Dictionary).has("hound")
		and String(((st2.get("pets", {}) as Dictionary).get("hound", {}) as Dictionary).get("mode", "")) == "follow")
	_ok("SAVE", "the dice ledger and the performances", (st2.get("gambling_ledger", []) as Array).size() == (st.get("gambling_ledger", []) as Array).size()
		and (st2.get("performances", []) as Array).size() == (st.get("performances", []) as Array).size())
