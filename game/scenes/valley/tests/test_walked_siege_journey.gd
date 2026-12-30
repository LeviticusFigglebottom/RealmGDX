extends SceneTree
## A Chronicle siege in the walked town (part "war", item 2), headless, from New Journey:
##   REACH    New Journey ("A Land at War"); the world lives on; the player travels (the session's travel_settlement
##            command on the CommandBus, with the player's slot) to a town the Chronicle has under siege. ValleySiege reads the
##            Chronicle (get_settlements `besieged`, the host whose goal it is).
##   LOOKS    the besiegers' camp stands on the side their host came from: tents, a palisade, a trebuchet, a ram, a
##            banner at the siege lines (ValleySiegeProps; llvmpipe / NOT GPU-verified, the PC photographs it).
##   SHORTAGE days on, food costs more than the Chronicle's own price and stock is thinner; from day 3 the stall is
##            shut (a buy on the CommandBus is refused with the reason).
##   ANSWERS  at the siege lines the interact key opens the siege card with four answers; DEFEND is a real fight on
##            the field (the instanced battle's soldiers, the band's CHARGE); SNEAK spends coin and either brings
##            grain through the Chronicle's own deliver_grain deed or is caught; BARGAIN pays the ransom and the stall
##            opens under the truce; ATTACK is offered (once a day; the next day's answer).
##   SAVE     a quick save and load keep the siege's record and the slot's answers; the camp stands again.
## Exit code = failures. godot --headless --path game --script res://scenes/valley/tests/test_walked_siege_journey.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const SEED := 3
const DT := 0.05
const MAX_SEEK_D := 120

const WW := preload("res://tests/war/war_worlds.gd")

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
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look


## Setup only (not a player act): the purse holds `cp`.
func _set_purse(lv: LivingValley, slot: int, cp: int) -> void:
	var s := lv.session
	s.surfaces.credit_coin(slot, cp - s.surfaces.coin_of(slot))
	s.purse.reconcile(slot)
	if s.deeds != null and slot == lv.local_slot:
		s.deeds.reconcile_purse(slot)


func _wait_hours(lv: LivingValley, hours: int) -> void:
	var clock := lv.living_clock as LivingClock
	for _h in hours:
		clock.advance_minutes(60)
		clock.flush_jobs()
		await _frames(1)


const MarketT := preload("res://ui/models/market_trade_model.gd")


## The market the stalls of a town of the open country trade at (its prices looked at anew); "" where the town has the valley's own.
func _mid(lv: LivingValley, sid: int) -> StringName:
	var rec: Dictionary = lv.session.place_lands.get(sid, {})
	return SettlementServices.open_market(lv.session.surfaces, rec, lv.session.chronicle, lv.session) if not rec.is_empty() else &""


func _besieged_towns(lv: LivingValley) -> Array:
	var out: Array = []
	for st_v: Variant in lv.session.chronicle.call(&"get_settlements"):
		if bool((st_v as Dictionary).get("besieged", false)):
			out.append(int((st_v as Dictionary).id))
	return out


func _run() -> void:
	print("== a Chronicle siege in the walked town, from New Journey (seed %d) ==" % SEED)
	_tmp_root = OS.get_user_data_dir().path_join("test_walked_siege_tmp")
	_rm_tree(_tmp_root)
	DirAccess.make_dir_recursive_absolute(_tmp_root.path_join("saves"))
	DirAccess.make_dir_recursive_absolute(_tmp_root.path_join("prefs"))
	var launcher: RealmLauncher = (ResourceLoader.load(LAUNCHER_SCENE) as PackedScene).instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = _tmp_root.path_join("saves")
	launcher.prefs_dir = _tmp_root.path_join("prefs")
	root.add_child(launcher)
	await _frames(3)
	var menu := launcher.menu_node
	menu.select_experience("war")
	menu.set_world_seed(SEED)
	menu.start_watch_world(5)
	var ch0: Object = menu.watch_mode.ch
	var roster: Array = menu.spawn_picker.inspect_settlements(ch0)
	var gen := menu.spawn_picker.generate_backgrounds(ch0, int((roster[0] as Dictionary).id), 0)
	menu.spawn_picker.select_background(0, String(((gen.get("backgrounds", []) as Array)[0] as Dictionary).id))
	var cfg := menu.launch_new_world()
	await _frames(4)
	var lv := launcher.active_world as LivingValley
	_ok("REACH", "New Journey (A Land at War) boots the Living Valley", bool(cfg.get("ok", false)) and lv != null, String(cfg.get("error", "")))
	if lv == null:
		_finish(launcher)
		return
	lv.enable_autosave = false
	var slot := lv.local_slot
	var vs := ValleySiege.of(lv)
	var home := int(lv.session.active_settlement_id)

	# ---- REACH: the world lives on until a town is under siege; the player travels there.
	var days := 0
	var arrived := false
	var trip := {}
	while days < MAX_SEEK_D and not arrived:
		var towns := _besieged_towns(lv)
		for t: int in towns:
			if t == int(lv.session.active_settlement_id):
				arrived = true
				break
			var plan: Dictionary = lv.session.plan_settlement_travel(slot, t, "trot")
			var wc := ValleyWarCampaign.of(lv)
			if not wc.in_reach(t):
				continue                              # beyond the last road post of the open country: nobody goes there
			if lv.world.region != null:                # there he goes as the travel page sends him: the body is set down on that town's road
				lv.call(&"_travel_to_hamlet", ValleyWarCampaign.hamlet_index(lv.session, t), false)
				for _k in 900:
					await _frames(1)
					if not lv.world.is_held(lv.player_actor):
						break
				arrived = t in _besieged_towns(lv) and int(lv.session.active_settlement_id) == t
				break
			if bool(plan.get("ok", false)) and int(plan.get("travel_days", 99)) <= 2:
				# The session's own travel command, not a player's way: with the country off no page offers a trip (QA audit
				# 2 #2, test_z_audit2). What is proved here is the siege once he is in the town.
				trip = lv.session.submit_sim_command(slot, &"travel_settlement", {"to_settlement_id": t, "gait": "trot", "advance_chronicle": true})
				await _frames(3)
				arrived = t in _besieged_towns(lv) and int(lv.session.active_settlement_id) == t
				break
		if not arrived and lv.world.region != null:
			# SETUP: of the realm's many towns only a few are places of the open country, and no seed promises a siege of one: war is declared
			# and the hosts made strong until one lies before a town of this country (WarWorlds.besiege, as test_country_war). From the first
			# day on: it waited ten days for a siege of the world's own, and which town that was turned from run to run (GT7, 29 December).
			for sid: int in WW.towns_near(lv.session.chronicle, home, 8):
				if sid != home and ValleyWarCampaign.of(lv).in_reach(sid) and WW.besiege(lv.session.chronicle, sid, 900, 30) >= 0:
					print("  SETUP: %s is besieged by hand" % lv.session.settlement_name(sid))
					break
			lv.session.sync_all()
			days = maxi(days + 1, MAX_SEEK_D - 3)
		elif not arrived:
			await _wait_hours(lv, 24)
			days += 1
	for _i in 10:
		vs.tick(0.25)
		await _frames(1)
	var town := int(lv.session.active_settlement_id)
	print("  after %d days: at %s (%d), home %d; trip %s" % [days, lv.session.settlement_name(town), town, home, str(trip.get("message", ""))])
	_ok("REACH", "the player arrives in a town the Chronicle holds under siege (the session's travel command)", arrived, "%d days" % days)
	_ok("REACH", "ValleySiege takes the Chronicle's siege into the walked town (its host found)", vs.is_besieged() and int(vs.state().siege.get("besieger", 0)) != 0,
		str(vs.state().siege))
	if not vs.is_besieged():
		_finish(launcher)
		return

	# ---- LOOKS
	var camp := vs.props
	var tents := 0
	var engines := 0
	if camp != null:
		for c: Node in camp.get_children():
			if String(c.name).begins_with("Tent"):
				tents += 1
			if String(c.name) in ["Trebuchet", "Ram"]:
				engines += 1
	_ok("LOOKS", "the besiegers' camp stands: tents, a palisade, two engines, the banner at the lines", camp != null and tents >= 5 and engines == 2
		and camp.get_node_or_null(^"LinesBanner") != null and camp.get_node_or_null(^"Stake0") != null, "tents %d engines %d" % [tents, engines])
	var to_town := Vector2(vs.middle().x - vs.camp_pos().x, vs.middle().z - vs.camp_pos().z).length()
	_ok("LOOKS", "the camp is outside the town (%.0f m from its middle) on the side the host came from" % to_town, to_town >= 50.0)

	# ---- SHORTAGE: three days on.
	var surf: ValleySurfaces = lv.session.surfaces
	var g0 := surf.buy_price(&"grain", _mid(lv, town))
	await _wait_hours(lv, 24 * 3 + 1)
	lv.session.sync_all()
	await _frames(1)
	var still := vs.is_besieged()
	_ok("SHORTAGE", "three days on the siege still holds the town", still, "severity %.2f" % ValleySiege.severity(lv.session))
	if not still:
		_finish(launcher)
		return
	var board: Dictionary = lv.session.price_board(town)
	var chron_grain := 0
	for r: Dictionary in board.get("goods", []):
		if String(r.get("theme_id", "")) == "grain":
			chron_grain = int(r.get("shop_buy_cp", 0))
	var g1 := surf.buy_price(&"grain", _mid(lv, town))
	var page := surf.buy_price(&"grain")
	# The most a stall may ask is four times the usual (GAME_PLAN 4.4): a town whose bread stands there already cannot make it dearer.
	var most := int(ValleySurfaces.BASE_PRICES[&"grain"]) * ValleySurfaces.MAX_PRICE_MULT_BP / ValleySurfaces.BP
	var dear := func(p: int) -> bool: return p > chron_grain or p == most
	# The stalls' own plain price has the season in it, which the Chronicle's board has not: they are held against themselves without a siege.
	var blind := g1
	if _mid(lv, town) != &"":
		ValleySiege.planted_blind_stalls = true
		ValleySiege.apply_market(lv.session)
		blind = surf.buy_price(&"grain", _mid(lv, town))
		ValleySiege.planted_blind_stalls = false
		ValleySiege.apply_market(lv.session)
	_ok("SHORTAGE", "food costs more than the Chronicle's own price under the siege, at the town's stalls and on the Market page",
		dear.call(g1) and (_mid(lv, town) == &"" or g1 > blind or g1 == most) and dear.call(page) and ValleySiege.severity(lv.session) > 0.2,
		"stall %d (plain %d), page %d (Chronicle %d, before %d), severity %.2f, %s" % [g1, blind, page, chron_grain, g0, ValleySiege.severity(lv.session), str(vs.state().siege)])
	if _mid(lv, town) != &"":
		var why := surf.submit(slot, &"buy", {source = &"market", good = &"grain", qty = 1, market = _mid(lv, town)})
		surf.flush()
		_ok("SHORTAGE", "the town's own stalls sell nothing either", surf.closed_reason(_mid(lv, town)) != "" and surf.goods_of(slot, &"grain") == 0, "%s %s" % [surf.closed_reason(_mid(lv, town)), why])
	_set_purse(lv, slot, 500)          # setup: a patron's purse
	var market := MarketT.new(lv.session, slot)
	var buy := market.buy("grain", 1)                                      # the Market page's Buy
	_ok("SHORTAGE", "from day 3 the stall is shut: the Market page's buy is refused with the reason", surf.market_closed_reason != "" and not bool(buy.get("ok", true)),
		"reason '%s'; %s" % [surf.market_closed_reason, str(buy.get("message", ""))])

	# ---- ANSWERS at the siege lines.
	var wb := ValleyWarBand.of(lv)
	_stand(lv, vs.lines_pos() + Vector3(0.5, 0.0, 0.0), 0.0)
	for _i in 60:
		await _frames(1)
		if vs.last_prompt != "":
			break
	_ok("ANSWERS", "at the siege lines the prompt shows", vs.last_prompt.contains("Siege"), vs.last_prompt)
	_press(&"interact")
	await _frames(2)
	var ch := vs.choices(slot)
	var ids: Array = []
	for c: Dictionary in ch:
		ids.append(String(c.id))
	_ok("ANSWERS", "the interact key opens the siege card with its four answers", vs._card_open() and ids.has("defend") and ids.has("attack") and ids.has("sneak") and ids.has("bargain"), str(ids))
	# DEFEND: a real fight.
	vs._card.choice_selected.emit("defend")
	await _frames(2)
	var vb := ValleyBattle.of(lv)
	print("  battle: %s %s" % [str(vb.battle.get("why", "")), str(vb.battle.get("troops", []))])
	_ok("ANSWERS", "DEFEND opens a fight on the field (the militia and the player against an assault party)", vb.is_active() and bool(vb.battle.get("local", false)),
		vb.status_text())
	_ok("ANSWERS", "the assault is once a day: ATTACK is not offered again today", not bool((vs.choices(slot).filter(func(c: Dictionary) -> bool: return String(c.id) == "attack")[0] as Dictionary).enabled))
	if vb.is_active():
		wb.auto_tick = false
		vb.auto_tick = false
		var enc := lv.combat_encounters
		var center: Vector3 = vb.battle.center
		_stand(lv, center - (vb.battle.dir as Vector3) * 4.0, 0.0)
		var steps := 0
		while vb.is_active() and steps < 7000:
			enc.set_player_targets([{"slot": slot, "actor": lv.player_actor, "sprinting": false, "gait": "", "untouchable": true}])
			enc.tick_encounters(DT, lv.player_actor.global_position, false, false, false)
			wb.tick(DT)
			vb.tick(DT)
			steps += 1
			if steps % 300 == 0:
				await _frames(1)
		if vb.is_active():
			vb.close_battle(RealmBattle.OUT_UNDECIDED)
		wb.auto_tick = true
		vb.auto_tick = true
	var last: Dictionary = vb.history.back() if not vb.history.is_empty() else {}
	var sg: Dictionary = vs.state().siege
	_ok("ANSWERS", "the fight's end is the siege's: held (a day's relief) or a breach", bool(last.get("local", false)) and (int(sg.get("relief_days", 0)) > 0 or int(sg.get("breaches", 0)) > 0),
		"%s; relief %d breaches %d: %s" % [String(last.get("outcome", "")), int(sg.get("relief_days", 0)), int(sg.get("breaches", 0)), String(last.get("text", ""))])
	vb.clear_field()
	# SNEAK
	var c0 := surf.coin_of(slot)
	var ev0 := int(lv.session.chronicle.call(&"get_tick"))
	var sn := vs.choose(slot, "sneak")
	_ok("ANSWERS", "SNEAK costs its coin and either brings grain in through the Chronicle (deliver_grain) or is caught; time passes",
		bool(sn.get("ok", false)) and c0 - surf.coin_of(slot) == 30 and int(lv.session.chronicle.call(&"get_tick")) > ev0
		and (not bool(sn.get("through", false)) or bool(sn.get("chronicle_ok", false))), str(sn))
	var sday := int(vs.state().slot_state(slot).get("sneak_day", -1))
	var sneak_open := bool((vs.choices(slot).filter(func(c: Dictionary) -> bool: return String(c.id) == "sneak")[0] as Dictionary).enabled)
	var today := int(lv.session.chronicle.call(&"get_tick")) / 1440
	_ok("SNEAK", "SNEAK is once a day (offered again only on a later day)", sday == ev0 / 1440 and (sneak_open == (today > sday)),
		"tried day %d, today %d, offered %s" % [sday, today, str(sneak_open)])
	# BARGAIN: the ransom, the truce, the stall opens.
	var r := vs.ransom_cp()
	var c1 := surf.coin_of(slot)
	var bg := vs.choose(slot, "bargain")
	lv.session.sync_all()
	_ok("ANSWERS", "BARGAIN pays the ransom (bounded by the host's troops) and the stall opens under the truce",
		bool(bg.get("ok", false)) and c1 - surf.coin_of(slot) == r and r >= 40 and r <= 400 and surf.market_closed_reason == "", "ransom %d" % r)
	var buy2 := market.buy("grain", 1)
	_ok("ANSWERS", "under the truce the Market page's buy goes through", bool(buy2.get("ok", false)), str(buy2.get("message", "")))
	# SAVE
	var before := vs.state().save_shared_dict()
	var before_slot := vs.state().to_dict(slot)
	lv.quick_save_base = _tmp_root.path_join("qs").path_join("siege.rlmsav")
	DirAccess.make_dir_recursive_absolute(_tmp_root.path_join("qs"))
	var qs := lv.action_quick_save(true)
	await _frames(1)
	var ql := lv.action_quick_load(true)
	await _frames(3)
	vs = ValleySiege.of(lv)
	for _i in 5:
		vs.tick(0.25)
		await _frames(1)
	var after := vs.state().save_shared_dict()
	_ok("SAVE", "a quick save and load keep the siege's record and the slot's answers; the camp stands again",
		bool(qs.get("ok", false)) and bool(ql.get("ok", false)) and JSON.stringify(after.siege) == JSON.stringify(before.siege)
		and JSON.stringify(vs.state().to_dict(slot)) == JSON.stringify(before_slot) and vs.props != null,
		"%s vs %s" % [JSON.stringify(after.siege), JSON.stringify(before.siege)])
	_finish(launcher)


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
