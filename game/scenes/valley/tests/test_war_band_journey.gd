extends SceneTree
## The war band from New Journey (part "war", item 1), headless, through the real launcher and the MainMenu wizard:
##   JOURNEY  the way to begin "A Land at War" (experience `war`), a start town whose realm is at war and has a host
##            in the field; the Living Valley boots on the wizard's own Chronicle.
##   MUSTER   the player walks to the training yard's rail; the interact key (InputMap, Input.parse_input_event) opens
##            the muster card; its choices (the card's own choice signal, as its buttons send it) hire swords out of
##            the one purse, and the card shows each wage and the band's daily bill.
##   WAGES    each dawn on the Chronicle's clock every hired sword's wage comes out of the one purse (WarBand
##            settle_days, from the valley's own frame); short of coin the wages are owed, morale falls, the card
##            offers "Pay the wages you owe"; a quick save and load keeps what is owed; paying clears it and lifts
##            morale; a sword unpaid three days deserts (caption, band smaller). Knob: player.warband_wage_mult 0 = no wages.
##   BATTLE   the card's "March with the levy" (the realm's host); the world runs on hour by hour (the valley's
##            LivingClock, as time passes in play) until the live rule finds the host meeting an enemy host and opens
##            the battle around the player (OP_P_BATTLE), else the dev entry opens the same two real hosts (reported);
##            the player shouts CHARGE (InputMap action); the band fights by the shared rules; the slice closes into the
##            Chronicle (EK_BATTLE, hosts' troops change).
##   BOUND    the band's kills count only up to the cap scaled by the player's standing (WarTip): counted enemy losses
##            = raw - max(0, band kills - cap); a slice won only above the cap is sent undecided. Unit rows of
##            WarTip.bound show the cap grows with standing and the knob (player.war_tip_mult 0) turns it off.
## Setup that is not a player act, said where it happens: coin put in the purse (a patron's purse) so the test does
## not depend on the starting purse. Exit code = failures.
##   godot --headless --path game --script res://scenes/valley/tests/test_war_band_journey.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
## New Journey worlds (a war seen in the watch world may end before the journey's start date: the valley then lives on,
## a day at a time, until its realm is at war again with a host in the field).
const SEEDS := [7]
const MAX_WAR_WAIT_D := 240
const DT := 0.05
const MAX_WAIT_H := 24 * 30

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


## New Journey: "A Land at War", `seed_v`, the first start town whose realm is at war with a host in the field.
func _journey(launcher: RealmLauncher, seed_v: int) -> Dictionary:
	var menu := launcher.menu_node
	var ex := menu.select_experience("war")
	menu.set_world_seed(seed_v)
	var booted := menu.start_watch_world(5)
	if not bool(booted.get("ok", false)) or not bool(ex.get("ok", false)):
		return {"ok": false, "error": "watch world: %s / %s" % [String(booted.get("error", "")), String(ex.get("error", ""))]}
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
		return {"ok": false, "error": "no start town at war with a host out"}
	print("  watch world: start town %d of realm %d (tick %d)" % [sid, int(owner_of.get(sid, 0)), int(ch.call(&"get_tick"))])
	var gen := menu.spawn_picker.generate_backgrounds(ch, sid, 0)
	var bgs: Array = gen.get("backgrounds", [])
	if bgs.is_empty():
		return {"ok": false, "error": "no backgrounds"}
	menu.spawn_picker.select_background(0, String((bgs[0] as Dictionary).id))
	var cfg := menu.launch_new_world()
	await _frames(4)
	var valley := launcher.active_world as LivingValley
	var at_war := false
	if valley != null and valley.session != null:
		var vs := valley.session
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
				at_war = not Array(r.get("enemies", PackedInt64Array())).is_empty() and live_armies.has(int(r.get("army", 0)))
	return {"ok": bool(cfg.get("ok", false)) and valley != null, "error": String(cfg.get("error", "")), "sid": sid, "valley": valley,
		"at_war": at_war, "seed": seed_v}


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
	lv.player_actor.rotation.y = lv.player_actor.face_yaw
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look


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


## Time passes (the valley's LivingClock, as in play): `hours` hours, the valley's frames run between.
func _wait_hours(lv: LivingValley, hours: int) -> void:
	var clock := lv.living_clock as LivingClock
	for _h in hours:
		clock.advance_minutes(60)
		clock.flush_jobs()
		await _frames(1)


## The card's choice, as its button sends it.
func _card_choose(wb: ValleyWarBand, id: String) -> void:
	wb._card.choice_selected.emit(id)


func _choice(wb: ValleyWarBand, slot: int, prefix: String) -> Dictionary:
	for c: Dictionary in wb.muster_choices(slot):
		if String(c.get("id", "")).begins_with(prefix):
			return c
	return {}


func _step_field(lv: LivingValley, wb: ValleyWarBand, vb: ValleyBattle) -> void:
	var enc := lv.combat_encounters
	enc.set_player_targets([{"slot": lv.local_slot, "actor": lv.player_actor, "sprinting": false, "gait": "", "untouchable": true}])
	enc.tick_encounters(DT, lv.player_actor.global_position, false, false, false)
	wb.tick(DT)
	vb.tick(DT)


func _run() -> void:
	print("== war band from New Journey: muster, wages, battle, bound ==")
	_tmp_root = OS.get_user_data_dir().path_join("test_war_band_journey_tmp")
	_rm_tree(_tmp_root)
	DirAccess.make_dir_recursive_absolute(_tmp_root)
	_gate_tip_rows()
	var launcher: RealmLauncher = null
	var j: Dictionary = {}
	for sd: int in SEEDS:
		launcher = _make_launcher()
		await _frames(3)
		j = await _journey(launcher, sd)
		print("  seed %d: ok %s, at war at the journey's start %s" % [sd, str(j.get("ok", false)), str(j.get("at_war", false))])
		if bool(j.get("at_war", false)) or sd == SEEDS.back():
			break
		await _free_launcher(launcher)
	var lv: LivingValley = j.get("valley")
	_ok("JOURNEY", "New Journey (A Land at War, seed %d) boots the Living Valley" % int(j.get("seed", 0)), bool(j.get("ok", false)), String(j.get("error", "")))
	if lv == null:
		_finish(launcher)
		return
	lv.enable_autosave = false
	var s := lv.session
	var slot := lv.local_slot
	if lv.combat_encounters == null or int(lv.combat_encounters.get_encounter_summary().get("bandits", 0)) == 0:
		lv.rebuild_combat_encounters(false)
	var wb := ValleyWarBand.of(lv)
	var vb := ValleyBattle.of(lv)
	vb.auto_trigger = false            # opened below by the live rule once the host is marched with
	await _frames(2)
	var rb := vb.realm_battle()
	var war_days := 0
	while war_days < MAX_WAR_WAIT_D and not _realm_at_war(lv):
		await _wait_hours(lv, 24)
		war_days += 1
	print("  the realm is at war with a host out after %d days in the valley" % war_days)
	var own_sid := rb.slot_settlement(slot)
	print("  chosen sid %d, slot settlement %d, active %d, tick %d" % [int(j.sid), own_sid, int(s.active_settlement_id), int(s.chronicle.call(&"get_tick"))])
	var realm := {}
	var owner := 0
	for st_v: Variant in s.chronicle.call(&"get_settlements"):
		if int((st_v as Dictionary).id) == own_sid:
			owner = int((st_v as Dictionary).get("owner", 0))
	for r_v: Variant in s.chronicle.call(&"get_realms"):
		if int((r_v as Dictionary).id) == owner:
			realm = r_v
	print("  valley: owner %d, tick %d" % [owner, int(s.chronicle.call(&"get_tick"))])
	_ok("JOURNEY", "the valley's realm is at war (%s)" % String(realm.get("name", "?")), not Array(realm.get("enemies", PackedInt64Array())).is_empty(),
		"enemies %s, host %d" % [str(Array(realm.get("enemies", PackedInt64Array()))), int(realm.get("army", 0))])

	# ---- MUSTER: walk to the rail, press interact, hire through the card.
	_set_purse(lv, slot, 400)         # setup: a patron's purse
	var yard := wb._yard_pos()
	_stand(lv, yard + Vector3(1.0, 0.0, 0.0), PI)
	for _i in 240:                     # the prompt is refreshed every 0.2 s of the band's own time
		await _frames(1)
		if wb.last_prompt != "":
			break
	_ok("MUSTER", "at the yard's rail the muster prompt shows", wb.near_muster(slot) and wb.last_prompt.contains("Hire"),
		"near %s prompt '%s' modal %s" % [str(wb.near_muster(slot)), wb.last_prompt, str(lv._is_any_modal_open())])
	_press(&"interact")
	await _frames(2)
	_ok("MUSTER", "the interact key opens the muster card", wb._card_open())
	var hire_c := _choice(wb, slot, "hire:yard_sword")
	_ok("MUSTER", "the card offers a sword for hire with its price", String(hire_c.get("text", "")).contains("40 copper") and bool(hire_c.get("enabled", false)), str(hire_c))
	var coin0 := s.surfaces.coin_of(slot)
	for _k in 3:
		_card_choose(wb, "hire:yard_sword")
		await _frames(1)
	var b := wb.band()
	_ok("MUSTER", "three swords hired through the card, 120 copper out of the one purse", b.living(slot).size() == 3 and coin0 - s.surfaces.coin_of(slot) == 120,
		"band %d, purse %d -> %d" % [b.living(slot).size(), coin0, s.surfaces.coin_of(slot)])
	_ok("MUSTER", "each sword carries a daily wage (6 copper; 18 for the band)", b.wages_per_day(slot) == 18, "%d" % b.wages_per_day(slot))
	_card_choose(wb, "leave")
	await _frames(2)
	_ok("MUSTER", "the card closes on Leave", not wb._card_open())

	# ---- WAGES: a dawn comes; the wages leave the purse.
	var paid0 := int(b.state(slot).get("wages_paid", 0))
	var c1 := s.surfaces.coin_of(slot)
	var day0 := wb.today()
	await _wait_hours(lv, 26)
	await _frames(2)
	var paid1 := int(b.state(slot).get("wages_paid", 0))
	_ok("WAGES", "at the next dawn the band's wages (18 a day) come out of the one purse", wb.today() > day0 and paid1 - paid0 == 18 * (wb.today() - day0)
		and c1 - s.surfaces.coin_of(slot) >= paid1 - paid0, "days %d paid %d purse %d -> %d" % [wb.today() - day0, paid1 - paid0, c1, s.surfaces.coin_of(slot)])
	_ok("WAGES", "the band's panel shows the daily bill", wb.hud_text(slot).split("\n")[0].contains("Wages 18"), wb.hud_text(slot).split("\n")[0])

	# ---- BATTLE: march with the levy, the world runs on until the host meets the enemy.
	_stand(lv, yard + Vector3(1.0, 0.0, 0.0), PI)
	await _frames(1)
	_press(&"interact")
	await _frames(2)
	var mc := _choice(wb, slot, "march:")
	_ok("BATTLE", "the muster card offers to march with the realm's host", mc.has("id") and String(mc.id) != "march:0", String(mc.get("text", "")))
	if mc.has("id"):
		_card_choose(wb, String(mc.id))
		await _frames(1)
	_card_choose(wb, "leave")
	await _frames(1)
	_ok("BATTLE", "the slot marches with the host", int(vb.marching.get(slot, 0)) != 0, str(vb.marching))
	var hours := 0
	var met := {}
	var stand_at := lv.player_actor.global_position + Vector3(30.0, 0.0, 20.0)
	_stand(lv, stand_at, 0.0)
	while hours < MAX_WAIT_H and met.is_empty():
		if b.living(slot).size() < 3 or s.surfaces.coin_of(slot) < 60:
			_set_purse(lv, slot, 400)          # setup: the patron keeps the band paid while the host marches
		await _wait_hours(lv, 1)
		hours += 1
		met = rb.find_meeting(slot, int(vb.marching.get(slot, 0)))
	var natural := not met.is_empty()
	if natural:
		vb.auto_trigger = true
		vb._last_tick = -1
		vb.tick(DT)                            # the valley's frame would do this the same frame
		vb.auto_trigger = false
	print("  after %d hours: meeting %s" % [hours, str(met)])
	if not vb.is_active():
		var fr := vb.force(slot)
		print("  [FALLBACK] the live rule found no meeting in %d hours; the dev entry opens the valley realm's host and the nearest enemy host: %s" % [hours, str(fr)])
	_ok("BATTLE", "a battle of the realm's real hosts is on the field around the player (%s)" % ("the live rule" if natural else "dev entry fallback"),
		vb.is_active(), vb.status_text())
	if not vb.is_active():
		_finish(launcher)
		return
	var ours := int(vb.battle.ours)
	var theirs := int(vb.battle.theirs)
	var troops0 := [int(vb.battle.troops[0]), int(vb.battle.troops[1])]
	wb.auto_tick = false
	vb.auto_tick = false
	var center: Vector3 = vb.battle.center
	var dir: Vector3 = vb.battle.dir
	_stand(lv, center - dir * 4.0, atan2(dir.x, dir.z))
	for _i in 20:
		_step_field(lv, wb, vb)
	_press(&"warband_charge")
	await _frames(1)
	_ok("BATTLE", "CHARGE is shouted by the InputMap action", b.order_of(slot) == "charge", b.order_of(slot))
	var steps := 0
	while vb.is_active() and steps < 7000:
		_step_field(lv, wb, vb)
		steps += 1
		if steps % 200 == 0:
			await _frames(1)
	if vb.is_active():
		vb.close_battle(RealmBattle.OUT_UNDECIDED)
	var last: Dictionary = vb.history.back() if not vb.history.is_empty() else {}
	var tip: Dictionary = last.get("tip", {})
	print("  closed: %s" % str(last))
	_ok("BATTLE", "the slice closed into the Chronicle (OP_P_BATTLE accepted)", bool(last.get("ok", false)), String(last.get("text", "")))
	var after := rb.armies()
	var t_ours := int((after.get(ours, {}) as Dictionary).get("troops", 0))
	var t_theirs := int((after.get(theirs, {}) as Dictionary).get("troops", 0))
	_ok("BATTLE", "the hosts' troops changed by the Chronicle's rule", t_ours != troops0[0] or t_theirs != troops0[1] or not after.has(theirs) or not after.has(ours),
		"ours %d -> %d, theirs %d -> %d" % [troops0[0], t_ours, troops0[1], t_theirs])
	var band_kills := int(last.get("band_kills", 0)) + int(last.get("player_kills", 0))
	_ok("BOUND", "the band's kills count only up to the standing cap (counted = raw - max(0, band - cap))",
		not tip.is_empty() and int(tip.lost_theirs) == int(tip.raw_lost_theirs) - maxi(0, int(tip.by_player) - int(tip.cap)) and int(tip.by_player) == band_kills,
		"standing %.2f cap %d band %d raw %d counted %d outcome %s -> %s" % [float(tip.get("standing", 0)), int(tip.get("cap", 0)), int(tip.get("by_player", 0)),
			int(tip.get("raw_lost_theirs", 0)), int(tip.get("lost_theirs", 0)), str(tip.get("raw_outcome", "")), str(tip.get("outcome", ""))])
	_ok("BOUND", "a fresh player's cap is small (standing < 2: at most 20%% of the enemy slice)", float(tip.get("standing", 9.0)) < 2.0 and int(tip.get("cap", 99)) <= ceili(0.2 * float(last.n[1])),
		"cap %d of %d" % [int(tip.get("cap", 0)), int(last.n[1])])
	var capped_ok := true
	if int(tip.get("raw_outcome", -1)) == RealmBattle.OUT_OURS and float(int(tip.lost_theirs)) < 0.5 * float(last.n[1]):
		capped_ok = int(tip.outcome) == RealmBattle.OUT_UNDECIDED
	_ok("BOUND", "a slice won only by kills above the cap goes back undecided", capped_ok)
	wb.auto_tick = true
	vb.auto_tick = true
	vb.clear_field()

	# ---- WAGES short: the patron is gone. The wages are owed, morale falls, the card offers to pay.
	var gs := s.game_session
	_set_purse(lv, slot, 5)            # setup: the purse is nearly empty
	var m0 := b.morale_milli(slot)
	var cap0 := wb.caption_log.size()
	var live0 := b.living(slot).size()
	await _wait_hours(lv, 24)
	await _frames(2)
	var owed1 := b.owed(slot)
	_ok("WAGES", "short of coin the day's wages are owed and morale falls", owed1 >= 6 * live0 - 5 and b.morale_milli(slot) < m0,
		"owed %d, morale %d -> %d" % [owed1, m0, b.morale_milli(slot)])
	# The wages line, wherever it falls among the day's captions (a band whose morale was low after the battle may rout
	# on the same dawn, and the rout's caption comes after it).
	var said := wb.caption_log.slice(cap0).filter(func(c: Variant) -> bool: return String(c).contains("owe"))
	_ok("WAGES", "the caption strip says so", not said.is_empty(), str(wb.caption_log.slice(cap0)))
	# Save and load keep what is owed.
	lv.quick_save_base = _tmp_root.path_join("qs").path_join("war.rlmsav")
	DirAccess.make_dir_recursive_absolute(_tmp_root.path_join("qs"))
	var qs := lv.action_quick_save(true)
	await _frames(1)
	var ql := lv.action_quick_load(true)
	await _frames(3)
	s = lv.session
	wb = ValleyWarBand.of(lv)
	b = wb.band()
	_ok("WAGES", "a quick save and load keep the band and what it is owed", bool(qs.get("ok", false)) and bool(ql.get("ok", false)) and b.owed(slot) == owed1
		and b.living(slot).size() == live0, "owed %d (was %d), band %d" % [b.owed(slot), owed1, b.living(slot).size()])
	# Pay what is owed at the yard.
	_set_purse(lv, slot, 200)          # setup: coin earned elsewhere
	_stand(lv, wb._yard_pos() + Vector3(1.0, 0.0, 0.0), PI)
	await _frames(2)
	_press(&"interact")
	await _frames(2)
	var pc := _choice(wb, slot, "pay")
	_ok("WAGES", "the card offers to pay the wages owed", String(pc.get("text", "")).contains("%d copper" % owed1) and bool(pc.get("enabled", false)), str(pc))
	var m1 := b.morale_milli(slot)
	var c2 := s.surfaces.coin_of(slot)
	_card_choose(wb, "pay")
	await _frames(1)
	_card_choose(wb, "leave")
	await _frames(1)
	_ok("WAGES", "paying clears the debt out of the one purse and lifts morale", b.owed(slot) == 0 and c2 - s.surfaces.coin_of(slot) == owed1 and b.morale_milli(slot) > m1,
		"purse %d -> %d, morale %d -> %d" % [c2, s.surfaces.coin_of(slot), m1, b.morale_milli(slot)])
	# Unpaid three days: they desert.
	_set_purse(lv, slot, 0)            # setup: an empty purse
	var live1 := b.living(slot).size()
	await _wait_hours(lv, 24 * 3 + 2)
	await _frames(2)
	var deserted := 0
	for w: Dictionary in wb.wage_log:
		deserted += (w.get("deserted", []) as Array).size()
	_ok("WAGES", "swords unpaid three days desert (the band shrinks, the caption names them)", b.living(slot).size() < live1 and deserted > 0
		and int(b.state(slot).get("deserted", 0)) == deserted, "band %d -> %d, deserted %d" % [live1, b.living(slot).size(), deserted])
	# The knob: no wages at 0.
	gs = s.game_session
	gs.config_overrides["player.warband_wage_mult"] = 0
	_set_purse(lv, slot, 200)
	_stand(lv, wb._yard_pos() + Vector3(1.0, 0.0, 0.0), PI)
	var h := wb.hire(slot, "yard_sword")
	_ok("WAGES", "player.warband_wage_mult 0: a sword hired now takes no wage", bool(h.get("ok", false)) and int((h.get("member", {}) as Dictionary).get("wage_cp", -1)) == 0)
	gs.config_overrides.erase("player.warband_wage_mult")
	_finish(launcher)


## WarTip.bound rows without a session (standing 1): the cap grows with standing; the knob turns it off.
func _gate_tip_rows() -> void:
	var r1 := WarTip.bound(null, 0, 12, 12, 10, RealmBattle.OUT_OURS, 0.5)
	_ok("BOUND", "standing 1: cap 2 of 12; a rout won by 10 band kills counts 4 losses and goes back undecided",
		int(r1.cap) == 2 and int(r1.lost_theirs) == 4 and int(r1.outcome) == RealmBattle.OUT_UNDECIDED, str(r1))
	var r2 := WarTip.bound(null, 0, 12, 12, 2, RealmBattle.OUT_OURS, 0.5)
	_ok("BOUND", "within the cap the band's kills count in full and the win stands", int(r2.lost_theirs) == 12 and int(r2.outcome) == RealmBattle.OUT_OURS, str(r2))
	var c1 := WarTip.cap_frac(null, 1.0)
	var c4 := WarTip.cap_frac(null, 4.0)
	_ok("BOUND", "the cap grows with standing and is bounded (0.1 at 1, 0.4 at 4)", is_equal_approx(c1, 0.1) and is_equal_approx(c4, 0.4), "%.2f %.2f" % [c1, c4])


func _free_launcher(launcher: RealmLauncher) -> void:
	launcher.return_to_menu()
	await _frames(3)
	root.remove_child(launcher)
	launcher.free()
	await _frames(2)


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
