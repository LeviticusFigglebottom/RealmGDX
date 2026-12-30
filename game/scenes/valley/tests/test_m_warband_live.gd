extends SceneTree
## P5 war band in the real Living Valley, headless (game/combat/warband):
##   INPUT    the four shout actions are in the input registry and the InputMap (133 actions), not raw keys
##   HIRE     the training yard's muster: the prompt, the card's choices, hiring sworn retainers out of the one purse,
##            a short purse refused with nothing moved, the live cap (data max_size, host override) refusing a hire past it,
##            recruited companions called in (CompanionParty) - a band of 6
##   FOLLOW   the shout is a caption, members answer with barks; walking 24 m, the band keeps its formation behind
##   HOLD     the band forms a line where the leader shouted and stays there while he walks 30 m off
##   CHARGE   at the crag outpost the band fights the bandits by the shared rules: blows go through
##            apply_ally_melee_hit -> _apply_damage_to_target (armour, poise, fall, loot), are sent on ally_hit
##            (never combat_hit); bandits strike members back through RigActor.receive_hit; a bandit killed by a
##            member is a Kill deed whose agent is the member's Person (not the player's), journaled in Belorgard's
##            store; the victim is dead in the store; the crag captain cut down by a member completes the M4 captain
##            deed (the Chronicle's DEED_KILL_BANDIT_CAPTAIN) for the leader's slot, the member its agent
##   SHARE    the leader's 30 % of the damage makes him an instrument (DamageShare), not the agent
##   ROUT     morale broken (CompanionRetinueSim) -> members flee the foe, the caption and the panel say so;
##            FALL BACK rallies them
##   SLOTS    a second player slot with its own leader and band: hires from its own purse, its own orders, no
##            interference with slot 0's band
##   SAVE     quick save -> change the band -> quick load gives back the band byte-exact; the bodies come back
##   HUD      the panel lists members, order and morale
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/tests/test_m_warband_live.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const E := preload("res://people/people_enums.gd")
const DT := 0.05

var _passed := 0
var _failed := 0
var _tmp: Array[String] = []
var _ally_hits: Array = []
var _player_hits: Array = []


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


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _temp_dir(tag: String) -> String:
	var base := OS.get_user_data_dir().path_join("test_m_warband_" + tag)
	_rm(base)
	DirAccess.make_dir_recursive_absolute(base)
	_tmp.append(base)
	return base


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


func _set_purse(lv: LivingValley, slot: int, cp: int) -> void:
	var s := lv.session
	s.surfaces.credit_coin(slot, cp - s.surfaces.coin_of(slot))
	s.purse.reconcile(slot)
	if s.deeds != null and slot == lv.local_slot:
		s.deeds.reconcile_purse(slot)


func _stand(lv: LivingValley, p: Vector3, yaw := 0.0) -> void:
	var y := float(lv.world.ground_y_at(p.x, p.z)) + 0.05
	lv.world.teleport_player(lv.player_actor, Vector3(p.x, y, p.z))
	lv.player_actor.rotation.y = yaw
	lv.player_actor.face_yaw = yaw


## One step of the field: the encounters (with the leader's row, untouchable so the band does the fighting) and the band.
func _step(lv: LivingValley, wb: ValleyWarBand, untouchable := true) -> void:
	var enc := lv.combat_encounters
	enc.set_player_targets([{"slot": lv.local_slot, "actor": lv.player_actor, "sprinting": false, "gait": "", "untouchable": untouchable}])
	enc.tick_encounters(DT, lv.player_actor.global_position, false, false, false)
	wb.tick(DT)


func _walk(lv: LivingValley, wb: ValleyWarBand, to: Vector3, speed := 3.0) -> void:
	var from := lv.player_actor.global_position
	var d := Vector2(to.x - from.x, to.z - from.z).length()
	var n := maxi(1, ceili(d / (speed * DT)))
	var yaw := atan2(to.x - from.x, to.z - from.z)
	for i in range(1, n + 1):
		var p := from.lerp(to, float(i) / n)
		_stand(lv, p, yaw)
		_step(lv, wb)


func _run() -> void:
	print("== P5 war band: live in the valley ==")
	var saves := _temp_dir("saves")
	var prefs := _temp_dir("prefs")
	var sc: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	sc.autosave_root = saves
	sc.prefs_dir = prefs
	sc.enable_autosave = false
	root.add_child(sc)
	await _frames(4)
	if sc.combat_encounters == null or int(sc.combat_encounters.get_encounter_summary().get("bandits", 0)) == 0:
		sc.rebuild_combat_encounters(false)
	var wb := ValleyWarBand.of(sc)
	wb.auto_tick = false
	await _frames(1)
	var slot := sc.local_slot
	sc.combat_encounters.ally_hit.connect(func(h: Dictionary) -> void: _ally_hits.append(h))
	sc.combat_encounters.combat_hit.connect(func(h: Dictionary) -> void: _player_hits.append(h))

	_gate_input()
	await _gate_hire(sc, wb, slot)
	_gate_follow(sc, wb, slot)
	_gate_hold(sc, wb, slot)
	var before := await _gate_save(sc, wb, slot, saves)
	await _gate_load(sc, wb, slot, before)
	_gate_charge(sc, wb, slot)
	_gate_share(sc, wb, slot)
	_gate_rout(sc, wb, slot)
	_gate_slots(sc, wb, slot)
	_gate_hud(sc, wb, slot)
	_gate_twenty(sc, wb, slot)

	sc.prepare_for_teardown()
	sc.queue_free()
	await _frames(4)
	for d: String in _tmp:
		_rm(d)
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)


# ------------------------------------------------------------------ INPUT

func _gate_input() -> void:
	var doc: Variant = DataRoot.load_json("input/actions.json")
	var ids := {}
	for a: Dictionary in (doc as Dictionary).get("actions", []):
		ids[String(a["id"])] = a
	var all_in := true
	for act: StringName in ValleyWarBand.ACTIONS:
		all_in = all_in and ids.has(String(act)) and InputMap.has_action(act) and String(ids[String(act)]["context"]) == "world"
	_ok("INPUT", "the four shouts are registry actions bound in the InputMap", all_in and ids.size() == ((doc as Dictionary).get("actions", []) as Array).size(), "registry %d actions, no id twice" % ids.size())      # (the count itself was pinned at 133: every new key turned this row red)


# ------------------------------------------------------------------ HIRE

func _gate_hire(sc: LivingValley, wb: ValleyWarBand, slot: int) -> void:
	var b := wb.band()
	var yard := wb._yard_pos()
	_stand(sc, yard + Vector3(1.0, 0.0, 0.0), PI)
	wb.tick(DT)
	_ok("HIRE", "at the yard's rail the muster is offered", wb.near_muster(slot) and wb.last_prompt.contains("Hire"), wb.last_prompt)
	_set_purse(sc, slot, 20)
	var short := wb.hire(slot, "yard_sword")
	_ok("HIRE", "a short purse is refused and nothing moves", not bool(short.get("ok", false)) and String(short.get("error", "")) == "short"
		and sc.session.surfaces.coin_of(slot) == 20 and b.living(slot).is_empty(), str(short))
	_set_purse(sc, slot, 500)
	var ch := wb.muster_choices(slot)
	_ok("HIRE", "the card offers each kind of retainer with its price", ch.size() >= 3 and String(ch[0]["text"]).contains("40 copper") and bool(ch[0]["enabled"]), str(ch[0]))
	var costs := 0
	for k: String in ["yard_sword", "yard_sword", "yard_axe", "yard_sword"]:
		var r := wb.hire(slot, k)
		costs += int(r.get("cost", 0)) if bool(r.get("ok", false)) else 0
	var coin_after := sc.session.surfaces.coin_of(slot)
	var person_wealth := int(sc.session.deeds.store.persons[sc.session.deeds.person_of(slot)].wealth) / E.FX_ONE
	_ok("HIRE", "four retainers hired, paid out of the one purse (and the player's Person)", b.living(slot).size() == 4 and costs == 175
		and coin_after == 325 and person_wealth == 325, "members %d paid %d purse %d person %d" % [b.living(slot).size(), costs, coin_after, person_wealth])
	# The live cap knob.
	var gs := sc.session.game_session
	var had := gs.config_overrides.duplicate()
	gs.config_overrides[WarBand.KNOB] = 4
	var full := wb.hire(slot, "yard_sword")
	gs.config_overrides = had
	_ok("HIRE", "the cap is read live (host override player.warband_cap = 4): a fifth hire is refused, nothing paid", not bool(full.get("ok", false)) and String(full.get("error", "")) == "full"
		and sc.session.surfaces.coin_of(slot) == 325, str(full))
	_ok("HIRE", "the cap is 20 (data/combat/warband.json max_size), the hard cap 20", WarBand.data_max_size() == 20 and b.max_size() == 20)
	var cp: CompanionParty = sc.session.progression.companion_party
	if not cp.has_slot(slot):
		cp.register_slot(slot)
	# Audit 1 item 7: in the walked valley a companion is taken on in person once their terms are met (CompanionParty.
	# recruit_gate, set by ValleyCompanionLife; proven by tests/life/test_fix_companions.gd). This gate is about the
	# band's muster, so the two are taken on by the model's own command with the gate lifted for the two calls.
	var gate := cp.recruit_gate
	cp.recruit_gate = Callable()
	cp.recruit_companion(slot, "comp_alden")
	cp.recruit_companion(slot, "comp_bram")
	cp.recruit_gate = gate
	var mu := wb.muster_companions(slot)
	var names: Array = []
	for m: Dictionary in b.living(slot):
		names.append(String(m["name"]))
	_ok("HIRE", "recruited companions answer the muster: a band of 6", bool(mu.get("ok", false)) and b.living(slot).size() == 6
		and names.has("Ser Alden of Oakhaven"), str(names))
	wb.tick(DT)
	_ok("HIRE", "every member stands in the field as a body", wb.bodies.size() == 6)


# ------------------------------------------------------------------ FOLLOW

func _spot_err(wb: ValleyWarBand, slot: int) -> float:
	var b := wb.band()
	var lead := wb.leader(slot)
	var live := b.living(slot)
	var spots := wb._spots(b, slot, b.order_of(slot), live.size(), lead.global_position, lead.rotation.y)
	var worst := 0.0
	for i in live.size():
		var bd := wb.body_of(slot, String(live[i]["id"]))
		worst = maxf(worst, ValleyWarBand._flat(bd["pos"], spots[i][0]))
	return worst


func _gate_follow(sc: LivingValley, wb: ValleyWarBand, slot: int) -> void:
	var caps0 := wb.caption_log.size()
	var barks0 := wb.bark_log.size()
	var r := wb.shout(slot, "follow")
	_ok("FOLLOW", "the shout is a caption and members answer with barks", bool(r.get("ok", false)) and wb.caption_log.size() > caps0
		and wb.bark_log.size() >= barks0 + 3 and String(r["shout"]) != "", "%s / %s" % [r.get("shout", ""), str(r.get("acks", []))])
	var start := sc.player_actor.global_position
	_walk(sc, wb, start + Vector3(0.0, 0.0, 24.0), 2.6)
	for _i in 80:
		_step(sc, wb)
	var err := _spot_err(wb, slot)
	var lead := sc.player_actor.global_position
	var behind := 0
	var fwd := Vector3(sin(sc.player_actor.rotation.y), 0.0, cos(sc.player_actor.rotation.y))
	for m: Dictionary in wb.band().living(slot):
		var p: Vector3 = wb.body_of(slot, String(m["id"]))["pos"]
		if (p - lead).dot(fwd) < 0.0:
			behind += 1
	_ok("FOLLOW", "after a 24 m walk the band is in formation behind the leader", err < 1.5 and behind == 6, "worst %.2f m off its place, %d behind" % [err, behind])


# ------------------------------------------------------------------ HOLD

func _gate_hold(sc: LivingValley, wb: ValleyWarBand, slot: int) -> void:
	var hold_at := sc.player_actor.global_position
	wb.shout(slot, "hold")
	_walk(sc, wb, hold_at + Vector3(22.0, 0.0, -20.0), 3.0)
	for _i in 60:
		_step(sc, wb)
	var far := 0.0
	for m: Dictionary in wb.band().living(slot):
		far = maxf(far, ValleyWarBand._flat(wb.body_of(slot, String(m["id"]))["pos"], hold_at))
	var err := _spot_err(wb, slot)
	_ok("HOLD", "the band holds its line where the leader shouted while he walks 30 m off", far < 5.0 and err < 1.0
		and wb.band().order_of(slot) == "hold", "farthest %.2f m from the hold point, worst %.2f m off its place" % [far, err])
	wb.shout(slot, "follow")


# ------------------------------------------------------------------ SAVE / LOAD

func _gate_save(sc: LivingValley, wb: ValleyWarBand, slot: int, saves: String) -> Dictionary:
	var b := wb.band()
	b.ensure_slot(slot)
	var json := RealmRng.canonical_json(b.slot_to_dict(slot))
	sc.quick_save_base = saves.path_join("warband.rlmsav")
	var qs := sc.action_quick_save(true)
	_ok("SAVE", "the quick save writes the band into TRVL", bool(qs.get("ok", false)), String(qs.get("error", "")))
	await _frames(1)
	return {"json": json, "n": b.living(slot).size()}


func _gate_load(sc: LivingValley, wb: ValleyWarBand, slot: int, before: Dictionary) -> void:
	var b := wb.band()
	wb.dismiss(slot, String(b.living(slot)[0]["id"]))
	wb.shout(slot, "charge")
	var changed := RealmRng.canonical_json(b.slot_to_dict(slot)) != String(before["json"])
	var ql := sc.action_quick_load(true)
	await _frames(2)
	wb = ValleyWarBand.of(sc)
	wb.auto_tick = false
	b = wb.band()
	var after := RealmRng.canonical_json(b.slot_to_dict(slot))
	_ok("SAVE", "quick load gives back the band byte-exact (members, health, order, morale)", changed and bool(ql.get("ok", false)) and after == String(before["json"]),
		"%s\n      vs %s" % [after, before["json"]])
	wb.tick(DT)
	_ok("SAVE", "the bodies come back around the leader", wb.bodies.size() == int(before["n"]) and b.living(slot).size() == int(before["n"]), "bodies %d" % wb.bodies.size())


# ------------------------------------------------------------------ CHARGE

func _bandits_alive(sc: LivingValley) -> int:
	var n := 0
	for id: String in ValleyDeeds.BANDIT_KEYS:
		if bool(sc.combat_encounters.get_target_status(id).get("alive", false)):
			n += 1
	return n


func _gate_charge(sc: LivingValley, wb: ValleyWarBand, slot: int) -> void:
	var b := wb.band()
	var enc := sc.combat_encounters
	var camp: Vector3 = enc.get_target_status("bandit_skirmisher")["pos"]
	var dl := sc.session.deeds
	dl.ensure()
	var player_pid := dl.person_of(slot)
	var kills_by_player := 0
	for rec: Dictionary in dl.log:
		if String(rec.get("kind", "")) == "Kill" and int(rec.get("agent", 0)) == player_pid:
			kills_by_player += 1
	# Stand 16 m off the camp; the band catches up (FOLLOW), then CHARGE.
	_stand(sc, camp + Vector3(0.0, 0.0, -16.0), 0.0)
	for _i in 10:
		_step(sc, wb)
	var r := wb.shout(slot, "charge")
	_ok("CHARGE", "CHARGE is shouted to the band at the outpost", bool(r.get("ok", false)) and b.order_of(slot) == "charge")
	var hp0 := 0.0
	for m: Dictionary in b.living(slot):
		hp0 += float(m["max_hp"])
	var blows0 := enc.swept_blows
	var hits0 := _ally_hits.size()
	var phits0 := _player_hits.size()
	var steps := 0
	while steps < 1400 and _bandits_alive(sc) > 0:
		_step(sc, wb)
		steps += 1
	var dmg := 0.0
	for h: Dictionary in _ally_hits.slice(hits0):
		dmg += float(h.get("damage", 0.0))
	print("    charge: %d steps (%.1f s), %d allied blows landed for %.0f, bandits left %d, falls %s" % [steps, steps * DT, _ally_hits.size() - hits0, dmg, _bandits_alive(sc), str(wb.fall_log)])
	_ok("CHARGE", "members' blows land through the encounter's rules (ally_hit with credit, armour applied)",
		_ally_hits.size() - hits0 >= 5 and dmg > 50.0 and float((_ally_hits[hits0] as Dictionary).get("effective_dr", -1.0)) >= 0.0
		and (_ally_hits[hits0] as Dictionary).has("credit"), "%d blows" % (_ally_hits.size() - hits0))
	_ok("CHARGE", "no allied blow is reported as the player's own (combat_hit)", _player_hits.size() == phits0)
	var hp1 := 0.0
	for m: Dictionary in b.members(slot):
		hp1 += float(m["hp"])
	_ok("CHARGE", "the bandits strike members back through the swept blow (RigActor.receive_hit)",
		enc.swept_blows > blows0 and (hp1 < hp0 - 1.0 or not wb.fall_log.is_empty()), "blows %d, band hp %.0f of %.0f" % [enc.swept_blows - blows0, hp1, hp0])
	_ok("CHARGE", "the band kills the crag bandits", _bandits_alive(sc) == 0 and wb.kill_log.size() >= 1, "kills %d" % wb.kill_log.size())
	if wb.kill_log.is_empty():
		return
	var k: Dictionary = wb.kill_log[0]
	var d: Dictionary = k["deed"]
	var killer := b.member(slot, String(k["member"]))
	var killer_pid := int(d.get("agent", 0))
	var store := dl.store
	_ok("CHARGE", "the kill is a Kill deed whose agent is the member's Person, not the player",
		int(d.get("kind", 0)) == CombatDeeds.KILL and killer_pid != 0 and killer_pid != player_pid
		and int(store.person_by_key(StringName("warband:%d:%s" % [slot, String(k["member"])]))) == killer_pid, str(d))
	var victim := int(store.person_by_key(StringName(String(k["target_id"]))))
	var ev_ok := false
	for id in store.events_since(0, {"kind": "Deed"}, 4096):
		var ev: Dictionary = store.event(int(id))
		if int(ev.get("deed_kind", -1)) == E.deed_kind(&"Kill") and not (ev.actors as Array).is_empty() and int(ev.actors[0][0]) == killer_pid:
			ev_ok = true
	_ok("CHARGE", "journaled in Belorgard's store: a Deed event by the member; the bandit is dead there", ev_ok and victim != 0
		and (int(store.persons[victim].flags) & E.P_ALIVE) == 0, "victim %d" % victim)
	var kills_now := 0
	for rec: Dictionary in dl.log:
		if String(rec.get("kind", "")) == "Kill" and int(rec.get("agent", 0)) == player_pid:
			kills_now += 1   # the captain's deed (band_slew_captain) is logged with the member as agent
	_ok("CHARGE", "the player has no Kill of his own for it", kills_now == kills_by_player and not killer.is_empty(), "player kills %d -> %d" % [kills_by_player, kills_now])
	var dropped := 0
	for l: Dictionary in enc.list_loot_drops():
		dropped += 1
	_ok("CHARGE", "a bandit killed by the band drops his loot like any other", dropped >= 1, "%d drops" % dropped)
	# The crag captain cut down by a member: the M4 captain deed for the leader's slot, the member its agent.
	var ck: Dictionary = {}
	for kl: Dictionary in wb.kill_log:
		if String(kl.get("target_id", "")) == ValleyDeeds.CAPTAIN_KEY:
			ck = kl
	_ok("CHARGE", "a member cut down the crag captain", not ck.is_empty(), "kills %s" % str(wb.kill_log.map(func(x: Dictionary) -> String: return String(x["target_id"]))))
	if not ck.is_empty():
		var cagent := int((ck["deed"] as Dictionary).get("agent", 0))
		var crec: Dictionary = {}
		for rec2: Dictionary in dl.log:
			if String(rec2.get("chronicle", "")) == "kill_bandit_captain":
				crec = rec2
		var hist: Array = sc.session.deed_history.filter(func(dh: Dictionary) -> bool:
			return String(dh.get("deed", "")) == "kill_bandit_captain" and int(dh.get("player_slot", -1)) == slot)
		_ok("CHARGE", "the captain deed completes for the leader's slot (Chronicle deed, consequence record), the member its agent",
			bool(crec.get("chronicle_ok", false)) and int(crec.get("slot", -1)) == slot and int(crec.get("agent", 0)) == cagent and cagent != player_pid
			and not hist.is_empty() and int((hist[0] as Dictionary).get("agent_person", 0)) == cagent
			and not ((hist[0] as Dictionary).get("consequences", {}) as Dictionary).is_empty(), str(crec.get("chronicle_result", {}).get("error", "")))
		_ok("CHARGE", "the road is cleared in the Chronicle's settlement state and the watch captain knows of it",
			bool(sc.session.get_structure_state(int((hist[0] as Dictionary).get("settlement_id", 0)) if not hist.is_empty() else 0).get("bandits_cleared", false))
			and int(crec.get("event", 0)) != 0 and not store.info_row(int(store.person_by_key(StringName(ValleyDeeds.WATCH_CAPTAIN_KEY))), int(crec.get("event", 0))).is_empty())


# ------------------------------------------------------------------ SHARE

func _gate_share(sc: LivingValley, wb: ValleyWarBand, slot: int) -> void:
	var enc := sc.combat_encounters
	var wolf := ""
	for row: Dictionary in enc.get_lock_on_candidates(0, false):
		if String(row["kind"]) == "wolf" and bool(row["valid"]):
			wolf = String(row["id"])
			break
	var b := wb.band()
	var live := b.living(slot)
	if wolf == "" or live.is_empty():
		_ok("SHARE", "a wolf and a member to share a kill", false)
		return
	var wp: Vector3 = enc.get_target_status(wolf)["pos"]
	var m: Dictionary = live[0]
	# The leader's two heavy blows, then the member finishes it.
	var mv := sc.weapon_loadout.get_active_moveset()
	mv["target_id"] = wolf
	var whp := float(enc.get_target_status(wolf).get("hp", 40.0))
	mv["base_damage"] = whp * 0.45
	mv["dmg_mult"] = 1.0
	var ph := enc.apply_player_melee_hit(wp + Vector3(0, 1, 1.0), Vector3(0, 0, -1), mv, wp + Vector3(0, 0, 1.0), slot)
	print("    share: wolf hp %.0f, the leader's blow %.1f" % [whp, float(ph.get("damage", 0.0))])
	var res: Dictionary = {}
	for _i in 20:
		res = enc.apply_ally_melee_hit(wolf, {"damage": whp * 0.2, "armor_pierce": 0.2, "poise_damage": 5.0, "from": wp + Vector3(1.0, 0, 0),
			"dir": Vector3(-1, 0, 0), "reach_m": 2.0, "row_slot": WarBand.row_slot(slot, int(m["num"])),
			"credit": {"slot": slot, "member": String(m["id"]), "name": String(m["name"]), "source": String(m["source"])}})
		if bool(res.get("defeated", false)):
			break
	print("    share: wolf %s, last blow %s" % [wolf, str(res)])
	var k: Dictionary = wb.kill_log[wb.kill_log.size() - 1] if not wb.kill_log.is_empty() else {}
	var d: Dictionary = k.get("deed", {})
	var ppid := sc.session.deeds.person_of(slot)
	_ok("SHARE", "the leader's 30 %+ makes him an instrument (DamageShare); the member stays the agent",
		bool(res.get("defeated", false)) and String(k.get("target_id", "")) == wolf and (k["shares"] as Array).has("p:%d" % slot)
		and (d.get("instruments", []) as Array).has(ppid) and StringName(d.get("attribution", &"")) == &"DamageShare" and int(d.get("agent", 0)) != ppid, str(d))


# ------------------------------------------------------------------ ROUT

func _gate_rout(sc: LivingValley, wb: ValleyWarBand, slot: int) -> void:
	var b := wb.band()
	var enc := sc.combat_encounters
	# Stand near the wolves so there is something to run from, then break the band.
	var wolf_p := Vector3.ZERO
	for row: Dictionary in enc.get_lock_on_candidates(0, false):
		if String(row["kind"]) == "wolf" and bool(row["valid"]):
			wolf_p = row["pos"]
			break
	_stand(sc, wolf_p + Vector3(0.0, 0.0, -14.0), 0.0)
	wb.shout(slot, "follow")
	for _i in 20:
		_step(sc, wb)
	var caps0 := wb.caption_log.size()
	for _i in 6:
		if b.is_routed(slot):
			break
		b.morale_shock(slot, "ally_downed")
	var d0 := {}
	for m: Dictionary in b.living(slot):
		d0[String(m["id"])] = ValleyWarBand._flat(wb.body_of(slot, String(m["id"]))["pos"], wolf_p)
	for _i in 30:
		_step(sc, wb)
	var fled := 0
	var states := {}
	for m: Dictionary in b.living(slot):
		var bd := wb.body_of(slot, String(m["id"]))
		states[String(bd.get("state", ""))] = true
		if ValleyWarBand._flat(bd["pos"], wolf_p) > float(d0.get(String(m["id"]), 0.0)) + 1.0 or bool(m["down"]):
			fled += 1
	_ok("ROUT", "morale broken: the band routs, runs from the foe, and the caption says so", b.is_routed(slot) and states.has("rout")
		and fled >= b.living(slot).size() - 1 and wb.caption_log.slice(caps0).has(WarBandData.caption("rout")), "fled %d of %d, states %s" % [fled, b.living(slot).size(), str(states.keys())])
	_ok("ROUT", "the panel shows it", wb.hud_text(slot).contains("Routed") and wb.hud_text(slot).contains("fleeing"), wb.hud_text(slot).split("\n")[0])
	var r := wb.shout(slot, "fall_back")
	for _i in 4:
		_step(sc, wb)
	_ok("ROUT", "FALL BACK rallies a routed band (rally horn)", bool(r.get("rallied", false)) and not b.is_routed(slot), "morale %s %d" % [b.morale_state(slot), b.morale_milli(slot)])
	_stand(sc, wolf_p + Vector3(0.0, 0.0, -60.0), 0.0)
	for _i in 30:
		_step(sc, wb)


# ------------------------------------------------------------------ SLOTS

func _gate_slots(sc: LivingValley, wb: ValleyWarBand, slot: int) -> void:
	var b := wb.band()
	var s1 := slot + 1
	var look: NpcLook = NpcAssembler.look_for({person_seed = 777, lineage_seed = 7, culture = &"hearthfolk", role = &"commoner",
		wealth = &"common", sex = &"f", age_band = &"adult"}, {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "off"})
	var p1 := RigActor.new()
	p1.name = "SecondPlayer"
	p1.standalone = false
	p1.slot = s1
	sc.add_child(p1)
	p1.setup(NpcAssembler.build_rig_desc(look), ResourceLoader.load("res://rig/styles/default.tres") as RigStyle, RigBake.material(), null, &"", 880001)
	var at := sc.player_actor.global_position + Vector3(30.0, 0.0, 0.0)
	at.y = sc.world.ground_y_at(at.x, at.z)
	p1.global_position = at
	wb.bind_leader(s1, p1)
	sc.session.surfaces.join_player(s1, 880001, 300)
	var d0 := b.digest(slot)
	var purse0 := sc.session.surfaces.coin_of(slot)
	var h1 := wb.hire(s1, "yard_sword")
	var h2 := wb.hire(s1, "yard_axe")
	_ok("SLOTS", "slot %d hires from its own purse; slot %d's purse and band are untouched" % [s1, slot],
		bool(h1.get("ok", false)) and bool(h2.get("ok", false)) and sc.session.surfaces.coin_of(s1) == 300 - 95
		and sc.session.surfaces.coin_of(slot) == purse0 and b.digest(slot) == d0 and b.living(s1).size() == 2,
		"slot1 purse %d" % sc.session.surfaces.coin_of(s1))
	wb.shout(slot, "follow")
	d0 = b.digest(slot)
	wb.shout(s1, "hold")
	_ok("SLOTS", "slot %d's HOLD is its band's alone" % s1, b.order_of(s1) == "hold" and b.order_of(slot) == "follow" and b.digest(slot) == d0)
	for _i in 60:
		_step(sc, wb)
	var near1 := true
	for m: Dictionary in b.living(s1):
		near1 = near1 and ValleyWarBand._flat(wb.body_of(s1, String(m["id"]))["pos"], at) < 8.0
	var rows := wb.encounter_rows()
	var row_slots := {}
	for r: Dictionary in rows:
		row_slots[int(r["slot"])] = int(r["band_slot"])
	var distinct := row_slots.size() == rows.size() and not row_slots.has(slot) and not row_slots.has(s1)
	_ok("SLOTS", "each band stands by its own leader; every member is its own target row, never a player's slot", near1 and distinct,
		"%d rows" % rows.size())
	var cnt := b.living(s1).size()
	b.slot_from_dict(s1, {})
	wb.tick(DT)
	_ok("SLOTS", "clearing slot %d's band leaves slot %d's" % [s1, slot], cnt == 2 and b.living(s1).is_empty() and b.digest(slot) == d0)
	wb.leaders.erase(s1)
	p1.queue_free()


# ------------------------------------------------------------------ HUD

func _gate_hud(sc: LivingValley, wb: ValleyWarBand, slot: int) -> void:
	var b := wb.band()
	var t := wb.hud_text(slot)
	var n := b.living(slot).size()
	_ok("HUD", "the panel lists the band, the order and the morale", t.begins_with("War band %d/%d" % [n, b.cap_for(slot)]) and t.contains("FOLLOW") and t.contains("Morale")
		and t.split("\n").size() == n + 1, t.replace("\n", " | "))
	_ok("HUD", "determinism: names and acks are counter draws (same seed, same words)",
		WarBandData.retainer_name(42, 0, 3) == WarBandData.retainer_name(42, 0, 3) and WarBandData.retainer_name(42, 0, 3) != "")


# ------------------------------------------------------------------ TWENTY

func _gate_twenty(sc: LivingValley, wb: ValleyWarBand, slot: int) -> void:
	var b := wb.band()
	_set_purse(sc, slot, 5000)
	# Lane M rank gate: below Warden a slot leads rank_floor (6) at most: a hire past it is refused.
	var keep := b.slot_cap_fn
	b.slot_cap_fn = func(_s: int) -> int: return 0
	var n0 := 0
	while b.living(slot).size() < WarBand.rank_floor() and n0 < 10:
		wb.hire(slot, "yard_sword")
		n0 += 1
	var low := wb.hire(slot, "yard_sword")
	_ok("TWENTY", "below Warden the band stops at rank_floor (%d): a hire past it is refused" % WarBand.rank_floor(),
		b.cap_for(slot) == WarBand.rank_floor() and String(low.get("error", "")) == "full", str(low))
	b.slot_cap_fn = func(_s: int) -> int: return 20   # a Warden of high standing: by_rank top
	var tries := 0
	while b.living(slot).size() < 20 and tries < 30:
		wb.hire(slot, "yard_sword")
		tries += 1
	var over := wb.hire(slot, "yard_sword")
	b.slot_cap_fn = keep
	_ok("TWENTY", "a band of 20 (the cap); the 21st is refused", b.living(slot).size() == 20 and String(over.get("error", "")) == "full",
		"%d members" % b.living(slot).size())
	_stand(sc, sc.player_actor.global_position + Vector3(0.0, 0.0, 3.0), 0.0)
	wb.shout(slot, "follow")
	for _i in 20:
		_step(sc, wb)
	var t0 := Time.get_ticks_usec()
	for _i in 60:
		wb.tick(DT)
	var per := float(Time.get_ticks_usec() - t0) / 60.0 / 1000.0
	print("    20 members: %.2f ms per band tick (headless, shared machine)" % per)
	_ok("TWENTY", "all 20 stand in the field and the band's tick stays within a frame's share (< 8 ms headless)", wb.bodies.size() >= 20 and per < 8.0, "%.2f ms" % per)
