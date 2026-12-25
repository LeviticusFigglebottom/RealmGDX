extends SceneTree
## Lane M instanced battle in the real Living Valley, headless, seed 24 (the valley's realm at war; its host meets the enemy's within a month):
##   TRIGGER  the meeting rule on the real Chronicle hosts (reported), the "March with the levy" choice, and the
##            dev/test entry ValleyBattle.force: the valley realm's host and the nearest enemy host
##   SLICE    soldiers on the field = RealmBattle.slice_sizes(troops) ("Slice of A vs B: n vs m here"); every one an
##            encounter fighter (the bandits' spawn + CombatBrain row); the Chronicle holds both hosts (in_bubble: no
##            march, no auto-battle while the slice is fought)
##   FIGHT    the sides fight each other (soldier blows by rule), the enemy strikes the war band (swept blows), the
##            band charges the enemy on its shout and kills by the shared rules (Kill deeds, agent = the member), the
##            player's own kill is a Kill deed; a side breaks and runs
##   FEEDBACK the close goes to the Chronicle (OP_P_BATTLE): troops and morale of both hosts change by the Chronicle's
##            rule; EK_BATTLE at the valley (F11 book annal); the notice, the board, the levy's names
##   SLOTS    a second player slot: its own Chronicle person; its open of a held pair is refused (in_battle); its
##            notices; slot 0's battle untouched
##   SAVE     a save made mid-battle, loaded: the slice is not restored (documented), the hosts are released
##            (OUT_ABANDONED) and the Chronicle path is free to settle them
##   PERF     the battle's own tick and the whole field step (encounters + band + battle), reported
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/tests/test_m_battle_live.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
## Seed 24 (old_empire, jump-in year 2): the valley's realm is at war and its host meets the enemy's within a month.
const SEED := 24
const MAX_WAIT_H := 24 * 40
const PER_SOLDIER := 10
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
		print("  [FAIL] %s :: %s%s" % [gate, label, (" — " + detail) if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _temp_dir(tag: String) -> String:
	var base := OS.get_user_data_dir().path_join("test_m_battle_" + tag)
	DirAccess.make_dir_recursive_absolute(base)
	_tmp.append(base)
	return base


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


var _step_usec: Array = []
var _enc_usec: Array = []
var _base_enc_ms := 0.0
var _tgt_hist := {}
var _wb_usec: Array = []


## One step of the field: encounters (the leader's row untouchable: the band and the line do the fighting), band, battle.
func _step(lv: LivingValley, wb: ValleyWarBand, vb: ValleyBattle) -> void:
	var t0 := Time.get_ticks_usec()
	var enc := lv.combat_encounters
	enc.set_player_targets([{"slot": lv.local_slot, "actor": lv.player_actor, "sprinting": false, "gait": "", "untouchable": true}])
	enc.tick_encounters(DT, lv.player_actor.global_position, false, false, false)
	var t1 := Time.get_ticks_usec()
	wb.tick(DT)
	var t2 := Time.get_ticks_usec()
	vb.tick(DT)
	if vb.is_active():
		_step_usec.append(Time.get_ticks_usec() - t0)
		_enc_usec.append(t1 - t0)
		_wb_usec.append(t2 - t1)


func _armies(lv: LivingValley) -> Dictionary:
	var out := {}
	for p_v: Variant in lv.session.chronicle.call(&"get_parties"):
		var p: Dictionary = p_v
		if String(p.get("kind", "")) == "army":
			out[int(p.id)] = p
	return out


func _run() -> void:
	print("== Lane M: the instanced battle, live in the valley (seed %d) ==" % SEED)
	var sc: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	# live_cadence false: the scenario (seed 24's hosts marching to meet) is the monthly-politics world, whatever
	# LiveCadence.ENABLED_BY_DEFAULT says (REALM_LIVE_CADENCE=1 still turns it on for a measurement run).
	sc.call(&"apply_session_config", {"seed": SEED, "jump_in_year": 2, "enable_autosave": false,
		"saves_root": _temp_dir("saves"), "prefs_dir": _temp_dir("prefs"), "live_cadence": false})
	root.add_child(sc)
	await _frames(4)
	if sc.combat_encounters == null or int(sc.combat_encounters.get_encounter_summary().get("bandits", 0)) == 0:
		sc.rebuild_combat_encounters(false)
	var wb := ValleyWarBand.of(sc)
	wb.auto_tick = false
	var vb := ValleyBattle.of(sc)
	vb.auto_tick = false
	vb.auto_trigger = false
	await _frames(1)
	var slot := sc.local_slot
	var s := sc.session
	var rb := vb.realm_battle()
	var t_start := int(s.chronicle.call(&"get_tick"))
	print("  seed %d, valley %s (settlement %d), %s (tick %d)" % [SEED, s.settlement_name(s.active_settlement_id), s.active_settlement_id,
		String(s.chronicle.call(&"get_date")), t_start])
	# A band of 4 hired at the yard (the shouts are the band's).
	_set_purse(sc, slot, 1000)
	for k in ["yard_sword", "yard_sword", "yard_axe", "yard_sword"]:
		wb.hire(slot, k)
	var b := wb.band()
	_ok("TRIGGER", "a war band of 4 is hired", b.living(slot).size() == 4, "%d" % b.living(slot).size())

	# ---- TRIGGER: the Chronicle runs on by its own path, an hour at a time; while the realm's host is out the muster
	# card offers "March with the levy"; the live rule (find_meeting) fires when that host meets an enemy host.
	var m := {}
	var marched := false
	var hours := 0
	var mc := {}
	while m.is_empty() and hours < MAX_WAIT_H:
		if not marched:
			mc = wb.march_choice(slot)
			if String(mc.get("id", "")).begins_with("march:") and String(mc.id) != "march:0":
				wb.choose(slot, String(mc.id))
				marched = true
				print("  hour %d: the muster card offers \"%s\"" % [hours, String(mc.text)])
		m = rb.find_meeting(slot, int(vb.marching.get(slot, 0)))
		if not m.is_empty():
			break
		s.chronicle.call(&"run_to_tick", int(s.chronicle.call(&"get_tick")) + 60)
		hours += 1
		if hours % 24 == 0:
			s.realm_watch.update(false)            # the day's watch: the levy is called up by name
	s.sync_all()
	s.realm_watch.update(false)
	_ok("TRIGGER", "the muster card offered \"March with the levy\" and the slot marches with its realm's host",
		marched and int(vb.marching.get(slot, 0)) != 0, String(mc.get("text", "")))
	_ok("TRIGGER", "after %d Chronicle hours the live rule finds the realm's host about to meet an enemy host (%s)" % [hours, String(m.get("why", ""))],
		not m.is_empty() and String(m.get("why", "")) == "march" and float(m.get("dist_m", 99999.0)) <= RealmKnobs.f(s, RealmKnobs.BATTLE_MEET_KM) * 1000.0, str(m))
	if m.is_empty():
		await _finish(sc)
		return
	print("  %s: %s" % [String(s.chronicle.call(&"get_date")), str(m)])
	# Stand on open ground east of the yard; the band falls in. Then the live trigger, as LivingValley's frame runs it.
	_stand(sc, Vector3(70.0, 0.0, 40.0), 0.0)
	for _i in 30:
		_step(sc, wb, vb)
	vb.auto_trigger = true
	vb._last_tick = -1
	vb.tick(DT)
	vb.auto_trigger = false
	_ok("TRIGGER", "ValleyBattle's frame opens the battle around the player (OP_P_BATTLE open)", vb.is_active() and int(vb.battle.ours) == int(m.ours)
		and int(vb.battle.theirs) == int(m.theirs), vb.status_text())
	if not vb.is_active():
		await _finish(sc)
		return

	# ---- SAVE mid-battle: written, loaded; the slice is not restored and the hosts are released.
	var pair := {"ours": int(m.ours), "theirs": int(m.theirs)}
	sc.quick_save_base = _temp_dir("qs").path_join("battle.rlmsav")
	var qs := sc.action_quick_save(true)
	_ok("SAVE", "the quick save mid-battle is written (the Chronicle's hold with it)", bool(qs.get("ok", false)), String(qs.get("error", "")))
	await _frames(1)
	var ql := sc.action_quick_load(true)
	await _frames(2)
	s = sc.session
	if sc.combat_encounters == null or int(sc.combat_encounters.get_encounter_summary().get("bandits", 0)) == 0:
		sc.rebuild_combat_encounters(false)
	wb = ValleyWarBand.of(sc)
	wb.auto_tick = false
	vb = ValleyBattle.of(sc)
	vb.auto_tick = false
	var held_loaded := bool((_armies(sc).get(int(pair.ours), {}) as Dictionary).get("in_bubble", false))
	vb.tick(DT)
	vb.tick(DT)
	var al := _armies(sc)
	print("  load: ok %s, the loaded save holds the hosts %s; then %s" % [str(ql.get("ok", false)), str(held_loaded), str(vb.history.back() if not vb.history.is_empty() else {})])
	_ok("SAVE", "after the load the slice is not restored (documented) and the hosts are released untouched (OUT_ABANDONED)",
		bool(ql.get("ok", false)) and held_loaded and not vb.is_active() and vb.soldiers.is_empty()
		and not bool((al.get(int(pair.ours), {}) as Dictionary).get("in_bubble", true)) and not bool((al.get(int(pair.theirs), {}) as Dictionary).get("in_bubble", true))
		and int(sc.combat_encounters.get_encounter_summary().get("soldiers", 0)) == 0)
	b = wb.band()
	_ok("SAVE", "the war band came back with the load", b.living(slot).size() == 4)
	sc.combat_encounters.ally_hit.connect(func(h: Dictionary) -> void: _ally_hits.append(h))
	sc.combat_encounters.combat_hit.connect(func(h: Dictionary) -> void: _player_hits.append(h))
	rb = vb.realm_battle()

	# ---- the dev/test entry re-opens the same two real hosts (a denser slice: politics.battle_troops_per_soldier).
	s.game_session.config_overrides[RealmKnobs.BATTLE_TROOPS_PER_SOLDIER] = PER_SOLDIER
	var before := _armies(sc)
	var a0: Dictionary = before[int(pair.ours)]
	var b0: Dictionary = before[int(pair.theirs)]
	s.game_session.config_overrides.erase(RealmKnobs.BATTLE_TROOPS_PER_SOLDIER)
	var dflt := rb.slice_sizes(int(a0.troops), int(b0.troops))
	s.game_session.config_overrides[RealmKnobs.BATTLE_TROOPS_PER_SOLDIER] = PER_SOLDIER
	_stand(sc, Vector3(70.0, 0.0, 40.0), 0.0)
	for _i in 30:
		_step(sc, wb, vb)
	_enc_usec.clear()
	for _i in 40:
		var tb := Time.get_ticks_usec()
		sc.combat_encounters.tick_encounters(DT, sc.player_actor.global_position, false, false, false)
		_enc_usec.append(Time.get_ticks_usec() - tb)
	var base_enc := 0
	for u: int in _enc_usec:
		base_enc += u
	_base_enc_ms = float(base_enc) / 40.0 / 1000.0
	_enc_usec.clear()
	var fr := vb.force(slot, int(pair.ours), int(pair.theirs))
	var sizes := rb.slice_sizes(int(a0.troops), int(b0.troops))
	print("  force: %s (the default knob gives %d vs %d)" % [str(fr), int(dflt[0]), int(dflt[1])])
	_ok("TRIGGER", "the dev/test entry opens the battle of the two real hosts", bool(fr.get("ok", false)), String(fr.get("reason", "")))
	if not bool(fr.get("ok", false)):
		await _finish(sc)
		return

	# ---- SLICE
	var enc := sc.combat_encounters
	var na := 0
	var nb := 0
	for sid: String in vb.soldiers:
		var f: Dictionary = enc._targets_by_id.get(sid, {})
		if not f.is_empty() and f.get("actor") is EncounterActor:
			if String(f.side) == "a":
				na += 1
			else:
				nb += 1
	_ok("SLICE", "Slice of %d vs %d: %d vs %d here (troops / %d per soldier, clamped %d-%d)" % [int(a0.troops), int(b0.troops), na, nb,
		RealmKnobs.i(s, RealmKnobs.BATTLE_TROOPS_PER_SOLDIER), RealmKnobs.i(s, RealmKnobs.BATTLE_SLICE_MIN), RealmKnobs.i(s, RealmKnobs.BATTLE_SLICE_MAX)],
		na == int(sizes[0]) and nb == int(sizes[1]) and na + nb >= RealmKnobs.i(s, RealmKnobs.BATTLE_SLICE_MIN) and na + nb <= RealmKnobs.i(s, RealmKnobs.BATTLE_SLICE_MAX),
		vb.status_text())
	_ok("SLICE", "the soldiers are encounter fighters with CombatBrain rows (soldiers %d in the summary)" % int(enc.get_encounter_summary().get("soldiers", 0)),
		int(enc.get_encounter_summary().get("soldiers", 0)) == na + nb and enc._brain.has_attack("%s%d_b_00" % [ValleyBattle.ID_PREFIX, int(vb.battle.seq)], "light_slash"))
	var held := _armies(sc)
	_ok("SLICE", "the Chronicle holds both hosts for the Bubble (in_bubble)", bool(held[int(pair.ours)].get("in_bubble", false)) and bool(held[int(pair.theirs)].get("in_bubble", false)))
	var t_hold := int(s.chronicle.call(&"get_tick"))
	s.chronicle.call(&"run_to_tick", t_hold + 120)
	var held2 := _armies(sc)
	_ok("SLICE", "two Chronicle hours later the held hosts have not marched, besieged or fought",
		int(held2[int(pair.ours)].x) == int(held[int(pair.ours)].x) and int(held2[int(pair.theirs)].z) == int(held[int(pair.theirs)].z)
		and int(held2[int(pair.ours)].troops) == int(held[int(pair.ours)].troops) and int(held2[int(pair.theirs)].troops) == int(held[int(pair.theirs)].troops),
		"ours %d at (%d,%d), theirs %d" % [int(held2[int(pair.ours)].troops), int(held2[int(pair.ours)].x), int(held2[int(pair.ours)].z), int(held2[int(pair.theirs)].troops)])
	var side_b_friendly := false
	var side_a_lockable := false
	for c: Dictionary in enc.get_lock_on_candidates(slot):
		if String(c.get("kind", "")) == "soldier":
			if String(c.get("side", "")) == "a":
				side_a_lockable = true
			elif bool(c.get("friendly", false)):
				side_b_friendly = true
	_ok("SLICE", "the player's own line is never a lock-on target; the enemy line is", not side_a_lockable and not side_b_friendly)

	# ---- SLOTS (while the battle is on)
	var s1 := slot + 1
	s.join_slot(s1, s.active_settlement_id)
	var tj := int(s.chronicle.call(&"get_tick"))
	for k in [1, 2, 5, 15, 30, 60]:                # P0 applies the join at its arrival tick
		if rb.person_of(s1) != 0:
			break
		s.chronicle.call(&"run_to_tick", tj + k)
	var p1 := rb.person_of(s1)
	var r1 := rb.open(s1, int(pair.ours), int(pair.theirs))
	_ok("SLOTS", "slot %d has its own Chronicle person; its open of the held pair is refused (%s)" % [s1, String(r1.get("reason", ""))],
		p1 != 0 and p1 != rb.person_of(slot) and not bool(r1.get("ok", true)) and String(r1.get("reason", "")) == "in_battle")
	_ok("SLOTS", "slot %d's refused command leaves slot %d's battle on the field" % [s1, slot], vb.is_active() and bool(_armies(sc)[int(pair.ours)].get("in_bubble", false)))

	# ---- FIGHT
	var center: Vector3 = vb.battle.center
	var dir: Vector3 = vb.battle.dir
	# While the lines dress (ValleyBattle.DRESS_S) the player takes the band round the enemy's flank and shouts CHARGE.
	var right := Vector3(dir.z, 0.0, -dir.x)
	_stand(sc, center + dir * 7.0 + right * 9.0, atan2(-right.x, -right.z))
	for _i in 16:
		_step(sc, wb, vb)
	wb.shout(slot, "charge")
	var player_swings := 0
	var steps := 0
	var band_hit_by_soldier := false
	var max_steps := 6000
	while vb.is_active() and steps < max_steps:
		_step(sc, wb, vb)
		steps += 1
		# The hero strikes the nearest enemy soldier now and then (his blade, the encounters' rules).
		if steps >= 160 and steps % 25 == 0 and int(vb.battle.get("player_kills", 0)) < 1:
			var best := ""
			var bd := INF
			for sid: String in vb.soldiers:
				var f: Dictionary = enc._targets_by_id.get(sid, {})
				if f.is_empty() or not bool(f.get("alive", false)) or String(f.side) != "b" or String(f.state) == "flee":
					continue
				var d := ValleyBattle._flat(f.pos, sc.player_actor.global_position)
				if d < bd:
					bd = d
					best = sid
			if best != "" and steps < 3000:
				var fp: Vector3 = enc._targets_by_id[best].pos
				var from := fp - dir * 1.2
				_stand(sc, from, atan2(dir.x, dir.z))
				enc.apply_player_melee_hit(from + Vector3(0, 1.2, 0), dir, {"archetype": "arming_sword", "base_damage": 40.0, "target_id": best}, from, slot)
				player_swings += 1
		for sid2: String in vb.soldiers:
			var g2: Dictionary = enc._targets_by_id.get(sid2, {})
			if not g2.is_empty() and String(g2.get("side", "")) == "b":
				_tgt_hist[int(g2.get("target_slot", -1))] = int(_tgt_hist.get(int(g2.get("target_slot", -1)), 0)) + 1
		for m_v: Variant in b.living(slot):
			var bd2 := wb.body_of(slot, String((m_v as Dictionary)["id"]))
			var a := bd2.get("actor") as EncounterActor
			if a != null and is_instance_valid(a) and a.hp < float((m_v as Dictionary)["max_hp"]):
				band_hit_by_soldier = true
	var bt := vb.battle
	print("  enemy targets by row slot (0 = the player, 1000xx = band, 7xxx = soldiers): %s" % str(_tgt_hist))
	print("  close result: %s" % str(bt.get("result", {})))
	print("  field: %d steps (%.1f s), %s; player swings %d" % [steps, steps * DT, vb.status_text(), player_swings])
	var sv_s := 0
	var band_soldier_kills := 0
	for h: Dictionary in _ally_hits:
		var cr: Dictionary = h.get("credit", {})
		if cr.has("soldier"):
			sv_s += 1
		elif String(h.get("target_kind", "")) == "soldier" and bool(h.get("defeated", false)):
			band_soldier_kills += 1
	_ok("FIGHT", "the two lines fight each other (%d soldier-on-soldier blows; %d soldier kills)" % [sv_s, int(bt.get("soldier_kills", 0))], sv_s > 0 and int(bt.get("soldier_kills", 0)) > 0)
	print("  struck in the battle: %s" % band_hit_by_soldier)
	var kill_deeds := wb.kill_log.filter(func(k: Dictionary) -> bool: return String(k.get("target_kind", "")) == "soldier")
	var store_ok := false
	for k: Dictionary in kill_deeds:
		var d: Dictionary = k.get("deed", {})
		if int(d.get("store_agent", 0)) != 0 and not (d.get("store_targets", []) as Array).is_empty():
			store_ok = true
	_ok("FIGHT", "the band charged and killed on its shout: %d soldiers, Kill deeds in Belorgard's store (agent = the member)" % kill_deeds.size(),
		kill_deeds.size() > 0 and store_ok and int(bt.get("band_kills", 0)) == kill_deeds.size())
	var pdeeds: Array = bt.get("deeds", [])
	_ok("FIGHT", "the player's kills are Kill deeds (%d)" % pdeeds.size(), int(bt.get("player_kills", 0)) > 0 and pdeeds.size() == int(bt.get("player_kills", 0))
		and int((pdeeds[0] as Dictionary).get("deed", 0)) != 0 if not pdeeds.is_empty() else false)
	_ok("FIGHT", "a side broke and ran (%s)" % String(bt.get("routed", "")), String(bt.get("routed", "")) != "")

	# ---- FEEDBACK
	_ok("FEEDBACK", "the slice resolved and closed (outcome %s)" % RealmBattle.OUTCOME_NAMES[int(bt.get("outcome", 2))], bool(bt.get("closed", false)))
	var res: Dictionary = bt.get("result", {})
	var after := _armies(sc)
	var a1: Dictionary = after.get(int(pair.ours), {})
	var b1: Dictionary = after.get(int(pair.theirs), {})
	var lost: Array = bt.get("lost", [0, 0])
	var exp_a := int(a0.troops) - int(int(a0.troops) * int(lost[0]) * 45 / (int(bt.n[0]) * 100))
	# Cloud W war: the enemy losses sent are the ones that count under the player's standing cap (WarTip): his and his
	# band's kills above the cap are left out of the slice the Chronicle applies.
	var counted_b := int((bt.get("tip", {}) as Dictionary).get("lost_theirs", lost[1]))
	var exp_b := int(b0.troops) - int(int(b0.troops) * counted_b * 45 / (int(bt.n[1]) * 100))
	print("  Chronicle: ours %d -> %d (morale %.2f -> %.2f), theirs %d -> %d (morale %.2f -> %.2f); slice lost %d/%d and %d/%d" % [
		int(a0.troops), int(a1.get("troops", 0)), float(a0.get("morale", 0)), float(a1.get("morale", 0)),
		int(b0.troops), int(b1.get("troops", 0)), float(b0.get("morale", 0)), float(b1.get("morale", 0)),
		int(lost[0]), int(bt.n[0]), int(lost[1]), int(bt.n[1])])
	_ok("FEEDBACK", "OP_P_BATTLE applied by the Chronicle: both hosts' troops follow the slice (share lost x 45 %)",
		bool(res.get("ok", false)) and (a1.is_empty() or int(a1.troops) == exp_a) and (b1.is_empty() or int(b1.troops) == exp_b)
		and (int(lost[0]) + int(lost[1])) > 0, "expected %d / %d" % [exp_a, exp_b])
	var oc := int(bt.get("outcome", 2))
	var morale_ok := true
	if oc == RealmBattle.OUT_OURS and not a1.is_empty() and not b1.is_empty():
		morale_ok = float(a1.morale) > float(a0.morale) - 0.001 and float(b1.morale) < float(b0.morale)
	elif oc == RealmBattle.OUT_THEIRS and not a1.is_empty() and not b1.is_empty():
		morale_ok = float(b1.morale) > float(b0.morale) - 0.001 and float(a1.morale) < float(a0.morale)
	_ok("FEEDBACK", "morale moves as OP_BATTLE's (winner up, loser down) and the hold is released",
		morale_ok and not bool(a1.get("in_bubble", false)) and not bool(b1.get("in_bubble", false)))
	var ev: Dictionary = res.get("event", {})
	_ok("FEEDBACK", "EK_BATTLE at the valley, player-linked: \"%s\"" % String(ev.get("text", "")),
		int(ev.get("place", 0)) == int(s.active_settlement_id) and String(ev.get("text", "")).contains("near"))
	var book := ChronicleBook.build_book_data(s.chronicle, int(s.active_settlement_id), slot)
	var ev_body := String(ev.get("text", "")).substr(10).strip_edges()
	_ok("FEEDBACK", "the F11 book's valley annals carry the battle", ev_body != "" and str((book.get("chapters", {}) as Dictionary).get("annals", [])).to_lower().contains(ev_body.substr(0, 40).to_lower()), ev_body.substr(0, 40))
	var rw: RealmWatch = s.realm_watch
	var kinds := {}
	for rec: Dictionary in rw.log:
		kinds[String(rec.kind)] = rec
	var end_kind: String = ["battle_won", "battle_lost", "battle_undecided", "battle_undecided"][oc]
	_ok("FEEDBACK", "the herald: battle_open and %s on the board and in the log" % end_kind, kinds.has("battle_open") and kinds.has(end_kind)
		and s.quest_board.proclamations.any(func(p: Dictionary) -> bool: return String(p.get("kind", "")) == "battle"))
	print("     %s\n     %s" % [String(bt.get("open_text", "")), String(bt.get("close_text", ""))])
	var toasts := s.notice_feed.get_toasts(slot).filter(func(t: Dictionary) -> bool: return String(t.entry_key) == "event.Battle")
	_ok("FEEDBACK", "on-screen notices for slot %d (%d)" % [slot, toasts.size()], toasts.size() >= 1)
	var levy: Array = bt.get("levy", [])
	var fell: Array = bt.get("levy_fell", [])
	var fell_ok := true
	for pr: Array in levy:
		if String(pr[1]) in fell:
			fell_ok = fell_ok and String(rw.absent_keys.get(String(pr[0]), "")) == "fell"
	_ok("FEEDBACK", "the levy marched in the line by name (%s); the fallen are gone for good (%s), the rest march on" % [str(levy.map(func(p: Array) -> String: return String(p[1]))), str(fell)],
		(levy.is_empty() or fell_ok) and (rw.levies.is_empty() or not levy.is_empty()))

	# ---- PERF
	var bp: Dictionary = vb.perf
	var sum := 0
	var mx := 0
	for u: int in _step_usec:
		sum += u
		mx = maxi(mx, u)
	var avg := float(sum) / maxf(1.0, float(_step_usec.size())) / 1000.0
	var e_sum := 0
	for u: int in _enc_usec:
		e_sum += u
	var w_sum := 0
	for u: int in _wb_usec:
		w_sum += u
	var srt := _step_usec.duplicate()
	srt.sort()
	print("  [PERF] split: encounters avg %.2f ms (%.2f ms with no battle), war band avg %.2f ms; field step median %.2f ms, p95 %.2f ms" % [
		float(e_sum) / maxf(1.0, float(_enc_usec.size())) / 1000.0, _base_enc_ms, float(w_sum) / maxf(1.0, float(_wb_usec.size())) / 1000.0,
		int(srt[srt.size() / 2]) / 1000.0 if not srt.is_empty() else 0.0, int(srt[int(srt.size() * 0.95)]) / 1000.0 if not srt.is_empty() else 0.0])
	print("  [PERF] battle tick avg %.3f ms max %.2f ms over %d ticks; whole field step (encounters + band + battle, %d soldiers + %d band) avg %.2f ms max %.2f ms" % [
		float(bp.usec_total) / maxf(1.0, float(bp.ticks)) / 1000.0, int(bp.usec_max) / 1000.0, int(bp.ticks), int(bt.n[0]) + int(bt.n[1]), 4, avg, mx / 1000.0])
	_ok("PERF", "the battle's own tick averages under 1 ms", float(bp.usec_total) / maxf(1.0, float(bp.ticks)) < 1000.0)

	vb.clear_field()
	# In the battle itself that is chance (of seven enemies one gets a single blow in at the band, or none, before they are
	# down or fled), so it is measured apart: six of the enemy's soldiers on the standing band for twenty seconds.
	var blows := _blows_on_the_band(sc, wb, vb, slot, 0)
	_ok("FIGHT", "the enemy line strikes the war band (swept blows on the members' bodies): at least %d in twenty seconds from six" % BLOWS_FLOOR, blows >= BLOWS_FLOOR, "%d blows" % blows)
	await _finish(sc)


func rw_update(s: ValleySession) -> void:
	if s.realm_watch != null:
		s.realm_watch.update(false)


func _finish(sc: Node) -> void:
	sc.queue_free()
	await _frames(2)
	print("== test_m_battle_live: %d passed, %d failed ==" % [_passed, _failed])
	quit(_failed)


## Half the least of ten rounds with the soldiers set differently: 17, 32, 23, 20, 31, 15, 18, 20, 23, 22 (12-22).
const BLOWS_FLOOR := 7


## Six enemy soldiers of the battle's kind on the band, which holds: how many of their blows land on the members' bodies in
## twenty seconds. `turn` sets them differently each time.
func _blows_on_the_band(sc: LivingValley, wb: ValleyWarBand, vb: ValleyBattle, slot: int, turn: int) -> int:
	var enc := sc.combat_encounters
	wb.shout(slot, "hold")                    # where he stands now; then he goes well away, or they go for him
	for _i in 80:
		_step(sc, wb, vb)
	var mid := Vector3.ZERO
	for bd: Dictionary in wb.bodies.values():
		mid += (bd["pos"] as Vector3) / float(wb.bodies.size())
	_stand(sc, mid + Vector3(0.0, 0.0, -48.0), 0.0)
	var ids: Array = []
	for k in 6:
		var at := mid + Vector3.FORWARD.rotated(Vector3.UP, TAU * (float(k) / 6.0 + turn * 0.037)) * (6.0 + 0.4 * float((turn + k) % 4))
		at.y = float(sc.world.ground_y_at(at.x, at.z))
		var id := "blows_%d_%d" % [turn, k]
		var f := enc.spawn_battle_fighter({"id": id, "display_name": "Footman", "kind": "soldier", "faction": "realm_9", "role": &"guard", "gear_kit": &"sergeant",
			"archetype": "falchion", "material_tier": "iron", "shield_kind": "heater", "armor_type": "leather", "armor_dr": 0.14, "impact_material": "flesh", "hp": 4000.0, "poise": 4000.0,
			"attack_damage": 2.0, "attack_poise": 2.0, "windup_sec": 0.44, "active_sec": 0.15, "recover_sec": 0.48, "guard_break": false, "move_speed": 3.1, "hostile": true,
			"pos": at, "patrol_points": [at], "person_seed": 5 + k + turn * 7, "loot_index": 0, "with_trail": false, "brain_id": "bandit_skirmisher", "realm": 9})
		f["aggro"] = true
		f["state"] = "chase"
		ids.append(id)
	var hp := {}
	for k: String in wb.bodies:
		hp[k] = (wb.bodies[k]["actor"] as EncounterActor).hp
	var blows := 0
	for i in int(20.0 / DT):
		_step(sc, wb, vb)
		for k: String in wb.bodies:
			var now: float = (wb.bodies[k]["actor"] as EncounterActor).hp
			if now < float(hp.get(k, now)) - 0.01:
				blows += 1
			hp[k] = now
	print("  round %d: %d blows; %s" % [turn, blows, ", ".join(ids.map(func(id: String) -> String:
		var f: Dictionary = enc._targets_by_id[id]
		return "%s at %d, %.1f m off" % [f["state"], int(f.get("target_slot", -1)), ValleyBattle._flat(f["pos"], mid)]))])
	for id: String in ids:
		(enc._targets_by_id[id] as Dictionary)["side"] = "b"
		enc.remove_battle_fighter(id)
	_stand(sc, mid, 0.0)
	return blows
