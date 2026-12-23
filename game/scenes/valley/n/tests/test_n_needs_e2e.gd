extends SceneTree
## Lane N needs, end to end (docs/cloud/n/reach/needs.md): New Journey with the world rule "Needs" set to full, into
## the Living Valley, then player commands only (walk/teleport the hero, face, the interact key, the card's choices,
## the sprint key, quick save/load) and the clock moved the way the game moves it (LivingClock.advance_minutes):
##   NE01  New Journey's rule reaches the valley: player.needs = full, ValleyNeeds active, the places found
##   NE02  the game clock drains: hunger and thirst rise with the hours, sprinting counts as exertion
##   NE03  the HUD's condition line names the need only when it matters ("Thirsty", "Hungry")
##   NE04  felt but bounded: the hero's stamina regenerates slower, never below half
##   NE05  the village well: its prompt, the interact key drinks (clean water)
##   NE06  the Flagon's hatch: the key opens the card, "a hot meal" costs money and fills you
##   NE07  sleep: the hatch's "room" runs the night and rests you (fatigue down, the clock at morning)
##   NE08  bad water: drinking from the river at the cove can give the ague; its symptoms show
##   NE09  the healer: Matron Edyth's door offers the remedy; buying it cures the ague
##   NE10  Belorgard's fever: begins a day or two in (notice), sick residents, the draught dearer, then it ends
##   NE11  save -> load keeps the needs, the diseases and the fever
##   NE12  never cruel: a long fast does not down or kill (hunger alone), penalties stay bounded
##   NE13  needs = off (a second New Journey): no drain, no readout, no prompts, stamina untouched, no fever
##   NE14  0 orphans at teardown
##
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_needs_e2e.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"

var _passed := 0
var _failed := 0
var _tmp_root := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(gid: String, cond: bool, title: String, detail: String = "") -> void:
	var line := "[%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)]
	if cond:
		_passed += 1
		print("  [PASS] " + line)
	else:
		_failed += 1
		printerr("  [FAIL] " + line)


func _frames(n: int = 3) -> void:
	for _i in n:
		await process_frame


func _physics(n: int) -> void:
	for _i in n:
		await physics_frame


static func _rm_tree(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var nm := d.get_next()
	while nm != "":
		if nm != "." and nm != "..":
			var full := path.path_join(nm)
			if d.current_is_dir():
				_rm_tree(full)
			else:
				DirAccess.remove_absolute(full)
		nm = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _launcher(tag: String) -> RealmLauncher:
	var saves := _tmp_root.path_join(tag + "_saves")
	var prefs := _tmp_root.path_join(tag + "_prefs")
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


## The New Journey wizard with the world rule "Needs" picked as the option button picks it (schema_config.set_knob).
func _journey(launcher: RealmLauncher, needs: String) -> Dictionary:
	var menu := launcher.menu_node
	menu.select_preset("old_empire")
	menu.set_world_seed(11)
	var offered := menu.schema_config.is_offered("player.needs")
	var opts: Array = (menu.schema_config.get_knob_def("player.needs") as Dictionary).get("options", [])
	var setk: Dictionary = menu.schema_config.set_knob("player.needs", needs)
	var booted := menu.start_watch_world(5)
	if not bool(booted.get("ok", false)):
		return {"ok": false, "error": "watch world: " + String(booted.get("error", ""))}
	var roster := menu.spawn_picker.inspect_settlements(menu.watch_mode.ch)
	var sid := int((roster[0] as Dictionary)["id"])
	var gen := menu.spawn_picker.generate_backgrounds(menu.watch_mode.ch, sid, 0)
	var bgs: Array = gen.get("backgrounds", []) as Array
	menu.spawn_picker.select_background(0, String((bgs[0] as Dictionary)["id"]))
	var cfg := menu.launch_new_world()
	return {"ok": bool(cfg.get("ok", false)), "offered": offered, "options": opts, "set": bool(setk.get("ok", false)),
		"overrides": cfg.get("overrides", {}), "error": String(cfg.get("error", ""))}


func _put(v: LivingValley, at: Vector3, look_at: Vector3) -> void:
	var a := v.player_actor
	a.global_position = Vector3(at.x, at.y + 0.05, at.z)
	a.velocity = Vector3.ZERO
	a.face_yaw = atan2(look_at.x - at.x, look_at.z - at.z)
	a.rotation.y = a.face_yaw
	v.player_ctrl.cam_yaw = a.face_yaw + PI       # and his eyes with him: the key goes by the look


## Stands the hero `back_m` from `target` (on the side of `from`), facing it.
func _stand_before(v: LivingValley, target: Vector3, back_m: float = 1.2) -> void:
	var a := v.player_actor
	var from := a.global_position
	var dir := Vector2(from.x - target.x, from.z - target.z)
	dir = dir.normalized() if dir.length() > 0.01 else Vector2(0.0, 1.0)
	var at := Vector3(target.x + dir.x * back_m, target.y, target.z + dir.y * back_m)
	_put(v, at, target)


func _press_interact() -> void:
	var ev := InputEventAction.new()
	ev.action = &"interact"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(2)
	var up := InputEventAction.new()
	up.action = &"interact"
	up.pressed = false
	Input.parse_input_event(up)
	await _frames(1)


## Moves the game clock `minutes` as sleep, waiting or the living clock's own steps do, and lets frames run.
func _pass(v: LivingValley, minutes: int) -> void:
	(v.living_clock as LivingClock).advance_minutes(minutes)
	(v.living_clock as LivingClock).flush_jobs()
	await _frames(3)


func _state(v: LivingValley) -> Dictionary:
	return v.session.livelihoods.needs_disease.state_of(v.local_slot)


## What a save must keep of the player's needs: the needs (whole tenths), the diseases and their stages, immunities.
static func _needs_key(st: Dictionary) -> String:
	var dis := {}
	for k: Variant in (st["diseases"] as Dictionary).keys():
		dis[String(k)] = String(((st["diseases"] as Dictionary)[k] as Dictionary).get("stage", ""))
	var imm: Array = (st["immunities"] as Dictionary).keys()
	imm.sort()
	return "h%d t%d f%d c%d %s %s buffs%d" % [roundi(float(st["hunger"]) * 10.0), roundi(float(st["thirst"]) * 10.0), roundi(float(st["fatigue"]) * 10.0),
		roundi(float(st["cleanliness"]) * 10.0), str(dis), str(imm), (st["cooked_buffs"] as Array).size()]


func _run() -> void:
	print("==========================================================================")
	print("REALMGDX -- LANE N NEEDS END TO END (New Journey -> valley -> eat, drink, sleep, fever, cure)")
	print("==========================================================================")
	_tmp_root = OS.get_user_data_dir().path_join("n_needs_e2e_tmp_%d" % OS.get_process_id())
	_rm_tree(_tmp_root)
	DirAccess.make_dir_recursive_absolute(_tmp_root)
	await _frames(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	await _full_journey()
	await _off_journey()

	_rm_tree(_tmp_root)
	await _frames(4)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	_gate("NE14", orphans <= 0, "0 orphan nodes at teardown", "orphans=%d" % orphans)
	print("==========================================================================")
	print("N_NEEDS_E2E_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	print("==========================================================================")
	quit(0 if _failed == 0 else 1)


func _close(launcher: RealmLauncher) -> void:
	if launcher != null and is_instance_valid(launcher):
		launcher.return_to_menu()
		await _frames(3)
		root.remove_child(launcher)
		launcher.free()
		await _frames(2)


func _full_journey() -> void:
	var launcher := _launcher("full")
	await _frames(3)
	var j := _journey(launcher, "full")
	await _frames(4)
	var v := launcher.active_world as LivingValley
	if not bool(j.get("ok", false)) or v == null or v.session == null:
		_gate("NE01", false, "New Journey boots the valley", String(j.get("error", "")))
		await _close(launcher)
		return
	if v.atmosphere_rig != null:
		v.atmosphere_rig.set_hour(v.atmosphere_rig.get_hour(), true)   # the clock moves only when we move it
	var s := v.session
	var slot := v.local_slot
	var n := ValleyNeeds.of(v)
	await _frames(3)
	_gate("NE01", bool(j["offered"]) and (j["options"] as Array).has("full") and bool(j["set"])
		and String((j["overrides"] as Dictionary).get("player.needs", "")) == "full"
		and s.player_needs_mode == FullNeedsDiseaseSim.MODE_FULL and n.active()
		and n.point("well").is_finite() and n.point("river").is_finite() and n.point("hatch").is_finite() and n.point("healer_door").is_finite(),
		"New Journey's 'Needs: Full' reaches the valley; ValleyNeeds is active with its places",
		"offered=%s options=%s mode=%s well=%s hatch=%s healer=%s" % [str(j["offered"]), str(j["options"]), String(s.player_needs_mode),
			str(n.point("well")), str(n.point("hatch")), str(n.point("healer_door"))])

	# ---- NE02: hours pass on the clock; the hero sprints for a while first (the sprint key, forward).
	var a := v.player_actor
	var st0 := _state(v)
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	await _physics(90)
	var ex_sprint := n.exertion_now(slot, a)
	var mid := ValleyGround.on_ground(v.world, v.world.world_pos(Vector3(v.world.anchors["green_centre"])))
	await _pass(v, 60)
	var ex_drained := n.last_exertion
	Input.action_release(&"sprint")
	Input.action_release(&"move_forward")
	await _physics(4)
	_put(v, mid, mid + Vector3(0, 0, 1))
	await _pass(v, 9 * 60)
	var st1 := _state(v)
	_gate("NE02", float(st1["hunger"]) > float(st0["hunger"]) + 15.0 and float(st1["thirst"]) > float(st0["thirst"]) + 20.0
		and float(st1["hunger"]) < 60.0 and ex_sprint >= 2.0 and ex_drained > 1.2 and n.drained_minutes == 600,
		"ten game hours drain hunger and thirst; the sprint counted as exertion",
		"hunger %.1f->%.1f thirst %.1f->%.1f fatigue %.1f exertion(sprint)=%.2f drained-hour exertion=%.2f minutes=%d" % [
			float(st0["hunger"]), float(st1["hunger"]), float(st0["thirst"]), float(st1["thirst"]), float(st1["fatigue"]), ex_sprint, ex_drained, n.drained_minutes])

	# ---- NE03/NE04: readout and the felt effect.
	await _pass(v, 8 * 60)
	await _frames(20)
	var st2 := _state(v)
	var ro := n.readout(slot)
	v._hud_last_sig = ""
	v._refresh_hud_if_dirty()
	var hud_txt := String(v.hud._condition_lbl.text) if v.hud != null and v.hud._condition_lbl != null else ""
	_gate("NE03", ro.contains("Thirsty") or ro.contains("Parched"),
		"the condition line names thirst once it matters", "readout=\"%s\" hud=\"%s\" thirst=%.1f hunger=%.1f" % [ro, hud_txt, float(st2["thirst"]), float(st2["hunger"])])
	_gate("NE03", v.hud == null or hud_txt.contains(ro.split(" · ")[0]), "the HUD's own condition label carries it", "hud=\"%s\"" % hud_txt)
	var base_regen := float(n._base_regen.get(slot, a.vitals.regen_per_s))
	_gate("NE04", a.vitals.regen_per_s < base_regen - 0.01 and a.vitals.regen_per_s >= base_regen * ValleyNeeds.EFFECT_FLOOR - 0.001,
		"stamina regenerates slower, bounded", "regen %.2f of %.2f (floor %.2f)" % [a.vitals.regen_per_s, base_regen, base_regen * ValleyNeeds.EFFECT_FLOOR])

	# ---- NE05: the well.
	_put(v, n.point("well") + Vector3(1.6, 0.0, 0.0), n.point("well"))
	await _physics(3)
	n._sync_prompt()
	var p_well := n.prompt_for(slot)
	var th0 := float(_state(v)["thirst"])
	await _press_interact()
	var th1 := float(_state(v)["thirst"])
	_gate("NE05", p_well.contains("well") and th1 < th0 - 30.0, "the well's prompt; the interact key drinks",
		"prompt=\"%s\" thirst %.1f->%.1f toast=\"%s\"" % [p_well, th0, th1, n.last_toast])

	# ---- NE06: the Flagon's hatch, a hot meal.
	_put(v, n.point("hatch") + Vector3(0.0, 0.0, 0.0), n.point("hatch"))
	var hp := n.point("hatch")
	var fd := FlagonDoor.of(v).entry()
	var od: Vector3 = fd.get("out_dir", Vector3(0, 0, 1))
	_put(v, hp + od * 1.2, hp)
	await _physics(3)
	var p_hatch := n.prompt_for(slot)
	s.purse.reconcile(slot)
	var coin0 := s.purse.coin(slot)
	var hu0 := float(_state(v)["hunger"])
	await _press_interact()
	var card_kind := n.card_open_kind()
	n._on_card_choice("meal")
	s.purse.reconcile(slot)
	var coin1 := s.purse.coin(slot)
	var hu1 := float(_state(v)["hunger"])
	_gate("NE06", p_hatch.contains("hatch") and card_kind == "hatch" and coin1 == coin0 - ValleyNeeds.MEAL_PRICE and hu1 < hu0 - 40.0
		and (_state(v)["cooked_buffs"] as Array).size() >= 1,
		"the hatch's card: a hot meal costs %d and fills you" % ValleyNeeds.MEAL_PRICE,
		"prompt=\"%s\" card=%s money %d->%d hunger %.1f->%.1f" % [p_hatch, card_kind, coin0, coin1, hu0, hu1])

	# ---- NE07: the room: sleep till morning.
	if not ValleyOrientation.may_sleep(v):      # rooms are let from dusk (QA audit 1 item 8): he sits in the common room till then
		ValleyOrientation.pass_minutes(v, ValleyRest.minutes_until(ValleyOrientation.visible_minute(v), ValleyOrientation.SLEEP_FROM_HOUR))
		await _frames(4)
	var fa0 := float(_state(v)["fatigue"])
	var t0 := int(s.chronicle.call(&"get_tick"))
	n._on_card_choice("room")
	await _frames(4)
	var fa1 := float(_state(v)["fatigue"])
	var t1 := int(s.chronicle.call(&"get_tick"))
	_gate("NE07", fa0 > 10.0 and fa1 < 5.0 and t1 > t0 + 60 and n.card_open_kind() == "",
		"a room at the Flagon: the night passes and you wake rested", "fatigue %.1f->%.1f tick %d->%d (minute %d)" % [fa0, fa1, t0, t1, posmod(t1, 1440)])

	# ---- NE08: the river at the cove (bad water), until the ague is caught (deterministic draws per tick).
	var rv := n.point("river")
	var caught := false
	var tries := 0
	var p_river := ""
	while not caught and tries < 10:
		_put(v, rv + Vector3(0.0, 0.0, -1.0), rv)
		await _physics(2)
		if p_river == "":
			p_river = n.prompt_for(slot)
		await _press_interact()
		tries += 1
		caught = (_state(v)["diseases"] as Dictionary).has("swamp_ague")
		if not caught:
			await _pass(v, 30)
	await _pass(v, 14 * 60)
	await _frames(10)
	var dis: Dictionary = _state(v)["diseases"]
	var stage := String((dis.get("swamp_ague", {}) as Dictionary).get("stage", ""))
	var ro2 := n.readout(slot)
	_gate("NE08", p_river.contains("river") and caught and stage in ["symptomatic", "acute"] and ro2.contains("Swamp Ague"),
		"river water can give the ague, and its symptoms show", "prompt=\"%s\" drinks=%d stage=%s readout=\"%s\"" % [p_river, tries, stage, ro2])

	# ---- NE09: Matron Edyth's door.
	var hd := n.point("healer_door")
	_put(v, hd + Vector3(1.0, 0.0, 0.0), hd)
	await _physics(3)
	var p_heal := n.prompt_for(slot)
	await _press_interact()
	var hk := n.card_open_kind()
	var ids: Array = []
	for c: Dictionary in n.card_choices(slot):
		ids.append(String(c["id"]))
	s.purse.reconcile(slot)
	var m0 := s.purse.coin(slot)
	n._on_card_choice("rem:willow_bark_tonic")
	s.purse.reconcile(slot)
	var m1 := s.purse.coin(slot)
	var cured := not (_state(v)["diseases"] as Dictionary).has("swamp_ague")
	n._on_card_choice("leave")
	_gate("NE09", p_heal.contains("healer") and hk == "healer" and ids.has("rem:willow_bark_tonic") and cured and m1 == m0 - n.remedy_price("willow_bark_tonic"),
		"the healer's card sells the remedy; it cures the ague", "prompt=\"%s\" choices=%s money %d->%d" % [p_heal, str(ids), m0, m1])

	# ---- NE10: Belorgard's fever.
	var waited := 0
	while not n.outbreak.is_active() and n.outbreak.phase != "over" and waited < 4:
		await _pass(v, 24 * 60)
		waited += 1
	var active_seen := n.outbreak.is_active()
	var sick := n.outbreak.sick_keys()
	var dear := n.remedy_price("silverleaf_draught") > int(ValleyNeeds.REMEDY_PRICES["silverleaf_draught"])
	var start_note := n.notices_sent.has(ValleyNeeds.L["outbreak_start"])
	var mid_snapshot := n.outbreak.to_dict()
	# A sick resident out of doors coughs at the player who stands near (and may pass the fever on).
	var cough := ""
	var res: ValleyResidents = v.ai_director.residents if v.ai_director != null else null
	for _h in 8:
		if res == null or not n.outbreak.is_active():
			break
		for k: String in n.outbreak.sick_keys():
			var ag: ValleyResidents.Agent = res.by_key.get(k)
			if ag != null and (ag.phase == ValleyResidents.PH_AT or ag.phase == ValleyResidents.PH_WALK):
				_put(v, ag.pos + Vector3(1.2, 0.0, 0.0), ag.pos)
				await _physics(40)
				if n.last_remark != "":
					cough = n.last_remark
					break
		if cough != "":
			break
		await _pass(v, 60)
	var still_active := n.outbreak.is_active()

	# ---- NE11: save -> load keeps the needs and the fever (while it is going round, when it still is).
	var nd_before := _needs_key(_state(v))
	var st_before := _state(v)
	var ob_before := n.outbreak.to_dict()
	var sv: Dictionary = v.action_quick_save(true)
	await _frames(2)
	# Change things after the save, so the load has something to put back.
	n.drink(slot, true)
	var ld: Dictionary = v.action_quick_load(true)
	await _frames(6)
	var n2 := ValleyNeeds.of(v)
	var st_after := _state(v)
	_gate("NE11", bool(sv.get("ok", false)) and bool(ld.get("ok", false)) and _needs_key(st_after) == nd_before
		and is_equal_approx(float(st_after["thirst"]), float(st_before["thirst"])) and n2.outbreak.to_dict() == ob_before
		and v.session.player_needs_mode == FullNeedsDiseaseSim.MODE_FULL,
		"save -> load keeps hunger, thirst, diseases and Belorgard's fever", "save=%s load=%s needs %s / %s outbreak=%s" % [
			str(sv.get("ok")), str(ld.get("ok")), nd_before, _needs_key(st_after), str(n2.outbreak.to_dict())])

	# The fever runs its course (bounded).
	var days := 0
	while n2.outbreak.phase != "over" and days < 6:
		await _pass(v, 24 * 60)
		days += 1
	_gate("NE10", cough != "" and still_active, "a sick resident out of doors coughs at the player who comes near", "remark=\"%s\"" % cough)
	_gate("NE10", active_seen and sick.size() >= 1 and sick.size() <= NeedsOutbreak.MAX_SICK and dear and start_note
		and n2.outbreak.phase == "over" and n2.outbreak.end_day - n2.outbreak.start_day <= NeedsOutbreak.MAX_DAYS
		and n2.notices_sent.has(ValleyNeeds.L["outbreak_end"]),
		"a fever goes round Belorgard: sick residents, the draught dearer, notices, and it passes",
		"waited=%d sick=%s dear=%s mid=%s end=%s days=%d" % [waited, str(sick), str(dear), str(mid_snapshot), str(n2.outbreak.to_dict()), days])

	# ---- NE12: a long fast and no sleep: never downed by hunger alone; bounded.
	for _i in 3:
		await _pass(v, 24 * 60)
	await _frames(8)
	var stx := _state(v)
	var ax := v.player_actor
	var basex := float(n2._base_regen.get(slot, ax.vitals.regen_per_s))
	_gate("NE12", float(stx["hunger"]) >= 99.0 and ax.vitals.hp > 0.0 and not ax.is_down()
		and ax.vitals.regen_per_s >= basex * ValleyNeeds.EFFECT_FLOOR - 0.001,
		"three days without food: famished, alive and standing, stamina regen at no less than half",
		"hunger=%.1f thirst=%.1f hp=%.1f regen %.2f/%.2f readout=\"%s\"" % [float(stx["hunger"]), float(stx["thirst"]), ax.vitals.hp, ax.vitals.regen_per_s, basex, n2.readout(slot)])
	await _close(launcher)


func _off_journey() -> void:
	var launcher := _launcher("off")
	await _frames(3)
	var j := _journey(launcher, "off")
	await _frames(4)
	var v := launcher.active_world as LivingValley
	if not bool(j.get("ok", false)) or v == null or v.session == null:
		_gate("NE13", false, "New Journey (needs off) boots the valley", String(j.get("error", "")))
		await _close(launcher)
		return
	if v.atmosphere_rig != null:
		v.atmosphere_rig.set_hour(v.atmosphere_rig.get_hour(), true)
	var slot := v.local_slot
	var n := ValleyNeeds.of(v)
	await _frames(3)
	var nd0 := v.session.livelihoods.needs_disease.slot_digest(slot)
	var regen0 := v.player_actor.vitals.regen_per_s
	await _pass(v, 30 * 60)
	await _frames(10)
	_put(v, n.point("well") + Vector3(1.6, 0.0, 0.0), n.point("well"))
	await _physics(3)
	var p := n.prompt_for(slot)
	var t := n.interact_target(slot)
	_gate("NE13", v.session.player_needs_mode == FullNeedsDiseaseSim.MODE_OFF and not n.active()
		and v.session.livelihoods.needs_disease.slot_digest(slot) == nd0 and n.drained_minutes == 0 and n.drain_steps == 0
		and is_equal_approx(v.player_actor.vitals.regen_per_s, regen0) and n._base_regen.is_empty()
		and p == "" and t.is_empty() and n.readout(slot) == "" and ValleyNeeds.hud_parts(v, slot).is_empty()
		and n.outbreak.phase == "none" and n.capture_shared().is_empty(),
		"needs off: thirty hours change nothing (no drain, readout, prompt, stamina change or fever)",
		"mode=%s digest same=%s regen %.2f->%.2f prompt=\"%s\" outbreak=%s" % [String(v.session.player_needs_mode),
			str(v.session.livelihoods.needs_disease.slot_digest(slot) == nd0), regen0, v.player_actor.vitals.regen_per_s, p, n.outbreak.phase])
	await _close(launcher)
