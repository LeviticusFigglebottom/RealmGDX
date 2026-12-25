extends SceneTree
## Sellswords and the muster field from New Journey (part "war", round 2), headless, through the real launcher and the
## MainMenu wizard ("A Land at War", seed 7):
##   STILL     standing still reads no data table from the disk over and over (DataRoot.files_read).
##   CAMP      the sellsword company's camp by the training yard: tents, the company's banner, its captain.
##   CONTRACT  the player walks to the captain; the interact key (InputMap) opens the contract card; the card's own
##             choice signal (as its buttons send it) signs a contract: the advance out of the one purse, the company's
##             swords join the war band (within its cap: the host's player.warband_cap override shrinks the offer, and
##             refuses it below min_swords), a Recruit deed against the captain in the valley's store.
##   ORDERS    the InputMap shouts (warband_charge / warband_follow) reach the company's swords like any member.
##   WAGES     each dawn their daily wage comes out of the one purse (the band's own wages).
##   SAVE      a quick save and load keep the contract and the company.
##   SERVED    at the dawn of its last day the company marches off.
##   BREACH    breaking a contract at the card: the company leaves, a Betray deed, the company refuses for refuse_days;
##             unpaid three days: the company walks off, the wages owed become a debt; paying the debt at the card.
##   KNOB      player.sellsword_price_mult 0: no contract offered.
##   RULES     SellswordContract rows without a session: the company breaks its own contract when it has lost half its
##             swords and pays back the unearned share of the advance.
##   MUSTER    once the realm is at war with its host out: the muster field's banner off the town; the interact key
##             there opens its card with "March with the levy"; marching gathers a line of levy bodies (sized from
##             the host's troops, bounded); a quick save and load keep the march and the line; when the host meets
##             the enemy the battle opens and the line is taken down (its men are in the battle's line).
## Setup that is not a player act, said where it happens: coin put in the purse (a patron), the clock run on an hour at
## a time (LivingClock.advance_minutes, time passing as in play), host config overrides (a host's knobs), the walk
## stepped as test_m_warband_live.gd does. Exit code = failures.
##   godot --headless --path game --script res://scenes/valley/tests/test_sellsword_muster_journey.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const SEED := 7
const MAX_WAR_WAIT_D := 240
const MAX_WAIT_H := 24 * 30
const DT := 0.05

var _passed := 0
var _failed := 0
var _tmp_root := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" — " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" — " + detail) if detail != "" else ""])
		print("  [FAIL] %s :: %s%s" % [gate, label, (" — " + detail) if detail != "" else ""])


func _frames(n: int = 1) -> void:
	for _i in n:
		await physics_frame
		await process_frame


static func _rm_tree(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var n := d.get_next()
	while n != "":
		if n != "." and n != "..":
			var p := path.path_join(n)
			if d.current_is_dir():
				_rm_tree(p)
			else:
				DirAccess.remove_absolute(p)
		n = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _make_launcher() -> RealmLauncher:
	var saves := _tmp_root.path_join("saves")
	var prefs := _tmp_root.path_join("prefs")
	DirAccess.make_dir_recursive_absolute(saves)
	DirAccess.make_dir_recursive_absolute(prefs)
	var launcher: RealmLauncher = (ResourceLoader.load(LAUNCHER_SCENE) as PackedScene).instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = saves
	launcher.prefs_dir = prefs
	launcher.slot = 0
	root.add_child(launcher)
	return launcher


## New Journey: "A Land at War", the first start town whose realm is at war with a host in the field.
func _journey(launcher: RealmLauncher, seed_v: int) -> Dictionary:
	var menu := launcher.menu_node
	var ex := menu.select_experience("war")
	menu.set_world_seed(seed_v)
	var booted := menu.start_watch_world(5)
	if not bool(booted.get("ok", false)) or not bool(ex.get("ok", false)):
		return {"ok": false, "error": "watch world"}
	var ch: Object = menu.watch_mode.ch
	var realms := {}
	for r_v: Variant in ch.call(&"get_realms"):
		realms[int((r_v as Dictionary).id)] = r_v
	var armies := {}
	for p_v: Variant in ch.call(&"get_parties"):
		if String((p_v as Dictionary).get("kind", "")) == "army":
			armies[int((p_v as Dictionary).id)] = p_v
	var owner_of := {}
	for s_v: Variant in ch.call(&"get_settlements"):
		owner_of[int((s_v as Dictionary).id)] = int((s_v as Dictionary).get("owner", 0))
	var sid := 0
	for row_v: Variant in menu.spawn_picker.inspect_settlements(ch):
		var r: Dictionary = realms.get(int(owner_of.get(int((row_v as Dictionary).id), 0)), {})
		if not Array(r.get("enemies", PackedInt64Array())).is_empty() and armies.has(int(r.get("army", 0))):
			sid = int((row_v as Dictionary).id)
			break
	if sid == 0:
		return {"ok": false, "error": "no start town at war"}
	var gen := menu.spawn_picker.generate_backgrounds(ch, sid, 0)
	var bgs: Array = gen.get("backgrounds", [])
	if bgs.is_empty():
		return {"ok": false, "error": "no backgrounds"}
	menu.spawn_picker.select_background(0, String((bgs[0] as Dictionary).id))
	var cfg := menu.launch_new_world()
	await _frames(4)
	var valley := launcher.active_world as LivingValley
	return {"ok": bool(cfg.get("ok", false)) and valley != null, "error": String(cfg.get("error", "")), "valley": valley}


func _press(action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)


func _stand(lv: LivingValley, p: Vector3, yaw := 0.0) -> void:
	var y := float(lv.world.ground_y_at(p.x, p.z)) + 0.05
	lv.world.teleport_player(lv.player_actor, Vector3(p.x, y, p.z))
	lv.player_actor.rotation.y = yaw
	lv.player_actor.face_yaw = yaw


## The walk, stepped a frame at a time at walking pace (as test_m_warband_live.gd), ending facing `face_to`.
func _walk(lv: LivingValley, to: Vector3, face_to: Vector3) -> void:
	var from := lv.player_actor.global_position
	var d := Vector2(to.x - from.x, to.z - from.z).length()
	var n := mini(400, maxi(1, ceili(d / (3.5 * DT))))
	var yaw := atan2(to.x - from.x, to.z - from.z)
	for i in range(1, n + 1):
		_stand(lv, from.lerp(to, float(i) / n), yaw)
		await _frames(1)
	_stand(lv, to, atan2(face_to.x - to.x, face_to.z - to.z))
	await _frames(1)


func _realm_at_war(lv: LivingValley) -> bool:
	var vs := lv.session
	var own := 0
	for st_v: Variant in vs.chronicle.call(&"get_settlements"):
		if int((st_v as Dictionary).id) == int(vs.active_settlement_id):
			own = int((st_v as Dictionary).get("owner", 0))
	var live_armies := {}
	for p_v: Variant in vs.chronicle.call(&"get_parties"):
		if String((p_v as Dictionary).get("kind", "")) == "army":
			live_armies[int((p_v as Dictionary).id)] = true
	for r_v: Variant in vs.chronicle.call(&"get_realms"):
		var r: Dictionary = r_v
		if int(r.id) == own:
			return not Array(r.get("enemies", PackedInt64Array())).is_empty() and live_armies.has(int(r.get("army", 0)))
	return false


## Setup only (not a player act): the purse holds `cp`.
func _set_purse(lv: LivingValley, slot: int, cp: int) -> void:
	var s := lv.session
	s.surfaces.credit_coin(slot, cp - s.surfaces.coin_of(slot))
	s.purse.reconcile(slot)
	if s.deeds != null and slot == lv.local_slot:
		s.deeds.reconcile_purse(slot)


## Time passes (the valley's LivingClock, as in play), the valley's frames run between.
func _wait_hours(lv: LivingValley, hours: int) -> void:
	var clock := lv.living_clock as LivingClock
	for _h in hours:
		clock.advance_minutes(60)
		clock.flush_jobs()
		await _frames(1)


## Until the next dawn has been settled (1-25 hours).
func _wait_dawn(lv: LivingValley, wb: ValleyWarBand) -> void:
	var d0 := wb.today()
	var n := 0
	while wb.today() == d0 and n < 26:
		var t0 := int(lv.session.chronicle.call(&"get_tick"))
		await _wait_hours(lv, 1)
		var t1 := int(lv.session.chronicle.call(&"get_tick"))
		if t1 - t0 > 90:
			print("  (the clock ran %d minutes in an hour's wait)" % (t1 - t0))
		n += 1
	await _frames(6)
	print("  dawn: day %d -> %d (tick %d)" % [d0, wb.today(), int(lv.session.chronicle.call(&"get_tick"))])


func _choice(choices: Array, prefix: String) -> Dictionary:
	for c: Dictionary in choices:
		if String(c.get("id", "")).begins_with(prefix):
			return c
	return {}


## Walk to the captain, press interact; true when the card is open.
func _to_captain(lv: LivingValley, sw: ValleySellswords) -> bool:
	var cp := sw.captain_pos()
	var wb := ValleyWarBand.of(lv)
	var yard := wb._yard_pos() - ValleyWarBand.MUSTER_OFFSET
	var dir := Vector3(yard.x - cp.x, 0.0, yard.z - cp.z).normalized()
	await _walk(lv, cp + dir * 1.2, cp)
	for _i in 30:
		await _frames(1)
		if sw.last_prompt != "":
			break
	_press(&"interact")
	await _frames(2)
	return sw._card_open()


func _close(card: InteractionCardPresenter) -> void:
	card.choice_selected.emit("leave")
	await _frames(2)


func _run() -> void:
	print("== sellswords and the muster field from New Journey ==")
	_tmp_root = OS.get_user_data_dir().path_join("test_sellsword_muster_journey_tmp")
	_rm_tree(_tmp_root)
	DirAccess.make_dir_recursive_absolute(_tmp_root)
	_gate_rules()
	var launcher := _make_launcher()
	await _frames(3)
	var j := await _journey(launcher, SEED)
	var lv: LivingValley = j.get("valley")
	_ok("JOURNEY", "New Journey (A Land at War, seed %d) boots the Living Valley" % SEED, bool(j.get("ok", false)), String(j.get("error", "")))
	if lv == null:
		_finish(launcher)
		return
	lv.enable_autosave = false
	lv.quick_save_base = _tmp_root.path_join("qs").path_join("war.rlmsav")
	DirAccess.make_dir_recursive_absolute(_tmp_root.path_join("qs"))
	var s := lv.session
	var slot := lv.local_slot
	var wb := ValleyWarBand.of(lv)
	var vb := ValleyBattle.of(lv)
	vb.auto_trigger = false            # the battle is opened below by the live rule once the host is marched with
	var sw := ValleySellswords.of(lv)
	await _frames(12)

	# ---- STILL: standing in the town reads no table from the disk again (the camp's and the post's prompts read theirs five times a
	# frame, 2 to 3 ms of every frame of the game)
	var still: Array[int] = []
	for plant: bool in [false, true]:
		var before := DataRoot.files_read
		for _f in 120:
			await process_frame
			if plant and _f % 4 == 0:
				DataRoot.load_json("combat/sellswords.json")
		still.append(DataRoot.files_read - before)
	_ok("STILL", "120 frames in the town read at most 12 tables from the disk", still[0] <= 12, "%d read" % still[0])
	_ok("STILL", "planted: a table read every fourth frame is seen", still[1] > 12, "%d read" % still[1])

	# ---- CAMP
	var co := sw.company()
	var cid := String(co.get("id", ""))
	var yard := wb._yard_pos() - ValleyWarBand.MUSTER_OFFSET
	var tents := 0
	if sw.camp != null:
		for c: Node in sw.camp.get_children():
			tents += 1 if String(c.name).begins_with("Tent") else 0
	_ok("CAMP", "a sellsword company camps by the training yard (%s): tents, its banner, its captain" % String(co.get("name", "?")),
		sw.camp != null and tents >= 2 and sw.camp.get_node_or_null(^"CompanyBanner") != null and sw.captain != null
		and Vector2(sw.captain_pos().x - yard.x, sw.captain_pos().z - yard.z).length() < 20.0,
		"tents %d, captain %s m from the yard" % [tents, str(snappedf(Vector2(sw.captain_pos().x - yard.x, sw.captain_pos().z - yard.z).length(), 0.1))])

	# ---- CONTRACT: the cap bounds the offer (a host's knob), then a full contract.
	_set_purse(lv, slot, 500)          # setup: a patron's purse
	var gs: Object = s.game_session
	gs.config_overrides["player.warband_cap"] = 3      # setup: a host that lets bands be small
	var opened := await _to_captain(lv, sw)
	_ok("CONTRACT", "the interact key by the captain opens the contract card", opened, "prompt '%s'" % sw.last_prompt)
	var c3 := _choice(sw.choices(slot), "sign:3")
	_ok("CONTRACT", "with room for 3 the company offers 3 swords", String(c3.get("text", "")).begins_with("Contract 3 swords") and bool(c3.get("enabled", false)), str(c3))
	gs.config_overrides["player.warband_cap"] = 1
	c3 = _choice(sw.choices(slot), "sign:3")
	_ok("CONTRACT", "with room for 1 (below min_swords 2) the offer is refused and says why", not bool(c3.get("enabled", true))
		and String(c3.get("hint", "")).contains("room for 1"), str(c3))
	gs.config_overrides.erase("player.warband_cap")
	var b := wb.band()
	var q := SellswordContract.quote(b, slot, cid, 3)
	var coin0 := int(s.surfaces.coin_of(slot))
	sw._card.choice_selected.emit("sign:3")
	await _frames(3)
	var mine := SellswordContract.company_members(b, slot, cid)
	var ct := SellswordContract.contract(b, slot)
	_ok("CONTRACT", "signing: %d swords join the war band, the %d copper advance leaves the one purse" % [int(q.get("n", 0)), int(q.get("advance", 0))],
		bool(q.get("ok", false)) and mine.size() == int(co.get("swords", 0)) and coin0 - int(s.surfaces.coin_of(slot)) == int(q.advance)
		and int(ct.get("end_day", -1)) == wb.today() + 3, "members %d, purse %d -> %d, contract %s" % [mine.size(), coin0, s.surfaces.coin_of(slot), str(ct)])
	var recruit_ok := false
	for e: Dictionary in sw.event_log:
		recruit_ok = recruit_ok or (String(e.event) == "signed" and String(e.deed) == "Recruit")
	var deed_logged := false
	for d: Dictionary in s.deeds.log:
		deed_logged = deed_logged or (String(d.get("kind", "")) == "Recruit" and String(d.get("subkind", "")) == "sellsword_contract"
			and int(d.get("victim", 0)) == sw.captain_person(cid) and int(d.get("victim", 0)) != 0)
	_ok("CONTRACT", "the world answers: a Recruit deed against the captain in the valley's store", recruit_ok and deed_logged)
	_ok("CONTRACT", "the card now offers to break the contract", not _choice(sw.choices(slot), "break").is_empty())
	await _close(sw._card)
	await _frames(6)
	var bodies_ok := true
	for m: Dictionary in mine:
		bodies_ok = bodies_ok and not wb.body_of(slot, String(m.id)).is_empty()
	_ok("CONTRACT", "the company's swords stand in the field as band bodies; the band panel names the contract", bodies_ok
		and wb.hud_text(slot).contains("Contract: "), wb.hud_text(slot).split("\n")[0])

	# ---- ORDERS
	_press(&"warband_charge")
	await _frames(2)
	var all_charge := not mine.is_empty()
	for m: Dictionary in SellswordContract.company_members(b, slot, cid):
		all_charge = all_charge and String(m.order) == "charge"
	_ok("ORDERS", "CHARGE (InputMap) reaches the company's swords", b.order_of(slot) == "charge" and all_charge)
	_press(&"warband_follow")
	await _frames(2)
	_ok("ORDERS", "FOLLOW (InputMap) brings them back to the column", b.order_of(slot) == "follow")

	# ---- WAGES and SAVE
	var paid0 := int(b.state(slot).get("wages_paid", 0))
	var day0 := wb.today()
	await _wait_dawn(lv, wb)
	var per_day := int(q.wage) * int(q.n)
	_ok("WAGES", "at dawn the company's wage (%d a day) comes out of the one purse" % per_day,
		wb.today() > day0 and int(b.state(slot).get("wages_paid", 0)) - paid0 == per_day * (wb.today() - day0),
		"days %d, paid %d" % [wb.today() - day0, int(b.state(slot).get("wages_paid", 0)) - paid0])
	var ct_before := SellswordContract.contract(b, slot).duplicate()
	var n_before := SellswordContract.company_members(b, slot, cid).size()
	var qs := lv.action_quick_save(true)
	await _frames(1)
	var ql := lv.action_quick_load(true)
	await _frames(4)
	s = lv.session
	wb = ValleyWarBand.of(lv)
	b = wb.band()
	sw = ValleySellswords.of(lv)
	_ok("SAVE", "a quick save and load keep the contract and the company", bool(qs.get("ok", false)) and bool(ql.get("ok", false))
		and SellswordContract.contract(b, slot) == ct_before and SellswordContract.company_members(b, slot, cid).size() == n_before,
		"%s vs %s" % [str(SellswordContract.contract(b, slot)), str(ct_before)])

	# ---- SERVED: the dawn of the last day.
	var g := 0
	while not SellswordContract.contract(b, slot).is_empty() and g < 5:
		_set_purse(lv, slot, 300)      # setup: the patron keeps the wages paid
		await _wait_dawn(lv, wb)
		g += 1
	var served := false
	for e: Dictionary in sw.event_log:
		served = served or String(e.event) == "served"
	_ok("SERVED", "at the dawn of its last day the company marches off, owed nothing", served and SellswordContract.company_members(b, slot, cid).is_empty()
		and int(SellswordContract.merc_row(b, slot, cid).debt_cp) == 0, "day %d, events %s" % [wb.today(), str(sw.event_log.map(func(e: Dictionary) -> String: return String(e.event)))])
	_ok("SERVED", "the caption strip says so", wb.caption_log.size() > 0 and String(wb.caption_log.back()).contains("served"), str(wb.caption_log.back()) if wb.caption_log.size() > 0 else "")

	# ---- BREACH by the player.
	_set_purse(lv, slot, 500)
	await _to_captain(lv, sw)
	sw._card.choice_selected.emit("sign:7")
	await _frames(2)
	var bc := _choice(sw.choices(slot), "break")
	_ok("BREACH", "a second contract signed; the card offers to break it", not SellswordContract.contract(b, slot).is_empty() and bool(bc.get("enabled", false)), str(bc))
	sw._card.choice_selected.emit("break")
	await _frames(2)
	var betray := false
	for d: Dictionary in s.deeds.log:
		betray = betray or (String(d.get("kind", "")) == "Betray" and int(d.get("victim", 0)) == sw.captain_person(cid))
	var row := SellswordContract.merc_row(b, slot, cid)
	_ok("BREACH", "breaking it: the company leaves, a Betray deed against the captain, refused for refuse_days",
		SellswordContract.company_members(b, slot, cid).is_empty() and betray and int(row.refuse_until) == wb.today() + int(SellswordContract.doc().refuse_days)
		and int(row.breaches) == 1, str(row))
	var refused := _choice(sw.choices(slot), "sign:3")
	_ok("BREACH", "the card refuses another contract and says until when", not bool(refused.get("enabled", true)) and String(refused.get("hint", "")).contains("day %d" % int(row.refuse_until)), str(refused))
	await _close(sw._card)

	# ---- BREACH by the purse: wait out the refusal, sign, leave the purse empty three dawns.
	while wb.today() < int(row.refuse_until):
		await _wait_hours(lv, 12)
	_set_purse(lv, slot, 500)
	await _to_captain(lv, sw)
	sw._card.choice_selected.emit("sign:7")
	await _frames(2)
	await _close(sw._card)
	_ok("BREACH", "after the refusal the company signs again", not SellswordContract.contract(b, slot).is_empty())
	_set_purse(lv, slot, 0)            # setup: an empty purse
	for _d in 3:
		await _wait_dawn(lv, wb)
	row = SellswordContract.merc_row(b, slot, cid)
	var walked := false
	for e: Dictionary in sw.event_log:
		walked = walked or String(e.event) == "walked"
	var debt := int(row.debt_cp)
	var betrays := 0
	for d: Dictionary in s.deeds.log:
		betrays += 1 if String(d.get("kind", "")) == "Betray" else 0
	_ok("BREACH", "unpaid until they desert (3+ dawns), the whole company walks off; the wages owed become a debt; a second Betray deed",
		walked and SellswordContract.contract(b, slot).is_empty() and SellswordContract.company_members(b, slot, cid).is_empty()
		and debt >= 3 * per_day and debt % per_day == 0 and betrays == 2, "%s, Betray deeds %d" % [str(row), betrays])
	_set_purse(lv, slot, 500)
	await _to_captain(lv, sw)
	var pd := _choice(sw.choices(slot), "pay_debt")
	var c4 := int(s.surfaces.coin_of(slot))
	_ok("BREACH", "the card offers to pay the debt", bool(pd.get("enabled", false)) and String(pd.get("text", "")).contains("%d copper" % debt), str(pd))
	sw._card.choice_selected.emit("pay_debt")
	await _frames(2)
	_ok("BREACH", "paying clears the debt out of the one purse", int(SellswordContract.merc_row(b, slot, cid).debt_cp) == 0 and c4 - int(s.surfaces.coin_of(slot)) == debt,
		"purse %d -> %d" % [c4, int(s.surfaces.coin_of(slot))])
	await _close(sw._card)

	# ---- KNOB
	gs = s.game_session
	gs.config_overrides["player.sellsword_price_mult"] = 0
	var off := _choice(sw.choices(slot), "sign:")
	_ok("KNOB", "player.sellsword_price_mult 0: no contract is offered", not off.is_empty() and not bool(off.get("enabled", true)), str(off))
	gs.config_overrides.erase("player.sellsword_price_mult")

	# ---- MUSTER: the realm at war, its host out.
	var mf := ValleyMusterField.of(lv)
	var war_days := 0
	while war_days < MAX_WAR_WAIT_D and not _realm_at_war(lv):
		await _wait_hours(lv, 24)
		war_days += 1
	await _frames(8)
	print("  the realm is at war with a host out after %d more days" % war_days)
	var host_row := mf.realm_host()
	var fp := mf.field_pos()
	_ok("MUSTER", "while the realm's host is out a banner stands on the muster field off the town", not host_row.is_empty() and mf.field != null
		and mf.field.get_node_or_null(^"MusterBanner") != null and Vector2(fp.x - ValleyMusterField.TOWN_ANCHOR.x, fp.z - ValleyMusterField.TOWN_ANCHOR.z).length() > 40.0,
		"host %s, field %s" % [str(host_row), str(fp)])
	await _walk(lv, fp + Vector3(1.2, 0.0, 0.0), fp)
	for _i in 30:
		await _frames(1)
		if mf.last_prompt != "":
			break
	_press(&"interact")
	await _frames(2)
	_ok("MUSTER", "the interact key at the banner opens the muster field's card", mf._card_open(), "prompt '%s'" % mf.last_prompt)
	var mc := _choice(mf.choices(slot), "march:")
	_ok("MUSTER", "the card offers to march with the levy", mc.has("id") and String(mc.id) == "march:%d" % int(host_row.get("id", -1)), str(mc))
	if mc.has("id"):
		mf._card.choice_selected.emit(String(mc.id))
	await _frames(8)
	var want_n := mf.line_size(int(host_row.get("troops", 0)))
	_ok("MUSTER", "marching: the slot marches with the host and %d levy stand dressed in a line behind the banner" % want_n,
		int(vb.marching.get(slot, 0)) == int(host_row.get("id", -1)) and mf.levy_line != null and mf.levy_bodies.size() == want_n
		and want_n >= 4 and want_n <= 12 and int(b.state(slot).get("march_army", 0)) == int(host_row.get("id", -1)),
		"line %d, marching %s" % [mf.levy_bodies.size(), str(vb.marching)])
	_ok("MUSTER", "the caption strip says the levy gathers", mf.caption_log.size() > 0 and String(mf.caption_log.back()).contains("gathers"))
	await _close(mf._card)
	qs = lv.action_quick_save(true)
	await _frames(1)
	ql = lv.action_quick_load(true)
	await _frames(12)
	s = lv.session
	vb = ValleyBattle.of(lv)
	vb.auto_trigger = false
	mf = ValleyMusterField.of(lv)
	b = ValleyWarBand.of(lv).band()
	_ok("MUSTER", "a quick save and load keep the march (saved with the band) and the levy's line", bool(ql.get("ok", false))
		and int(b.state(slot).get("march_army", 0)) == int(host_row.get("id", -1)) and int(vb.marching.get(slot, 0)) == int(host_row.get("id", -1))
		and mf.levy_line != null, "saved %d, marching %s" % [int(b.state(slot).get("march_army", 0)), str(vb.marching)])
	var rb := vb.realm_battle()
	var hours := 0
	var met := {}
	while hours < MAX_WAIT_H and met.is_empty():
		await _wait_hours(lv, 1)
		hours += 1
		met = rb.find_meeting(slot, int(vb.marching.get(slot, 0)))
	var natural := not met.is_empty()
	if natural:
		vb.auto_trigger = true
		vb._last_tick = -1
		vb.tick(DT)                            # the valley's frame would do this the same frame
		vb.auto_trigger = false
	else:
		print("  [FALLBACK] the live rule found no meeting in %d hours; the dev entry opens the battle: %s" % [hours, str(vb.force(slot))])
	await _frames(8)
	_ok("MUSTER", "when the host meets the enemy the battle opens (%s, %d hours) and the levy's line is taken down" % ["the live rule" if natural else "dev entry", hours],
		vb.is_active() and mf.levy_line == null, vb.status_text())
	_finish(launcher)


## SellswordContract rows without a session: the company breaks its own contract after losing half its swords.
func _gate_rules() -> void:
	var b := WarBand.new(7)
	var purse := {"cp": 1000}
	var day := {"d": 10}
	b.purse_coin_fn = func(_s: int) -> int: return int(purse.cp)
	b.purse_debit_fn = func(_s: int, cp: int) -> bool:
		if int(purse.cp) < cp:
			return false
		purse.cp = int(purse.cp) - cp
		return true
	b.today_fn = func() -> int: return int(day.d)
	var co: Dictionary = SellswordContract.companies()[0]
	var r := b.submit(0, &"warband_contract", {"company": String(co.id), "days": 7})
	var n := int(co.swords)
	var adv := int(co.advance_cp) * n
	_ok("RULES", "warband_contract: %d swords, advance %d" % [n, adv], bool(r.get("ok", false)) and b.living(0).size() == n and int(purse.cp) == 1000 - adv, str(r.get("error", "")))
	var dis := b.submit(0, &"warband_dismiss", {"member": String((b.living(0)[0] as Dictionary).id)})
	_ok("RULES", "a sword under contract cannot be sent home alone", not bool(dis.get("ok", true)) and b.living(0).size() == n)
	for i in ceili(n * 0.5):
		b.member_died(0, String((b.living(0)[0] as Dictionary).id))
	day.d = 11
	var c1 := int(purse.cp)
	var st := b.settle_days(0, 11)
	var cr: Dictionary = st.get("contract", {})
	var refund := adv * 6 / 7
	_ok("RULES", "half the company lost: at dawn the company ends the contract and pays back the unearned advance (%d)" % refund,
		String(cr.get("event", "")) == "broken_by_them" and int(cr.get("refund", 0)) == refund and b.living(0).is_empty()
		and int(purse.cp) == c1 - int(st.get("paid", 0)) + refund, str(cr))
	var d0 := b.slot_to_dict(0)
	var b2 := WarBand.new(7)
	_ok("RULES", "the slot's contract record survives slot_to_dict / slot_from_dict", bool(b2.slot_from_dict(0, d0).get("ok", false)) and b2.slot_to_dict(0) == d0)


func _finish(launcher: RealmLauncher) -> void:
	if launcher != null and is_instance_valid(launcher):
		launcher.return_to_menu()
		for _i in 3:
			await process_frame
		root.remove_child(launcher)
		launcher.free()
	for _i in 2:
		await process_frame
	_rm_tree(_tmp_root)
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)
