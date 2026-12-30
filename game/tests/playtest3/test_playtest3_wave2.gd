extends SceneTree
## Playtest 3 Wave 2 automated verification & planted-fault suite:
##   D1 — OpeningArrivalDirector: absent partner (partner == 0) never shows " Knows Your Face" or deadlocks Pillar II.
##   D2 — Opening.apply: non-matching fallback partner (e.g. guard Delia) never gets Pilgrim's "The sister at the inn..." hook.
##   D3 — ValleyErrandTalk: Marta's unpaid watch slate ("the_slate") mirrors into Inn Journal & HUD, and Watchman Rusk directs player to Garren.
##   D4 — Dialogue camera: InnEvening & ResidentTalk do not jump-cut on repeated clicks or sub-0.75 m idle sway.
##   B1 — Inn killing: lethal blow or coup de grace emits Kill deed, alerts full taproom (>=4 witnesses), patrons flee / watch engages,
##        Watchman Rusk is fetched if away, and InnDeedsBridge posts murder bounty + warrant in Belorgard ValleyLaw.
##
## Run:
##   godot --headless --path game --script res://tests/playtest3/test_playtest3_wave2.gd

const INN_SCENE := "res://scenes/inn/inn_evening.tscn"
const SeedT := preload("res://people/inn_seed.gd")
const OpeningT := preload("res://people/opening.gd")
const DirectorT := preload("res://people/opening_director.gd")
const E := preload("res://people/people_enums.gd")

class MockValley extends Node:
	var session: Object = null


var passed := 0
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(tag: String, name: String, cond: bool, detail := "") -> void:
	if cond:
		passed += 1
	else:
		failed += 1
	print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", tag, name, (" — " + detail) if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _render_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	print("== Playtest 3 Wave 2 (D1 / D2 / D3 / D4 / B1) ==")

	_test_d1_d2_opening_and_director()
	await _test_d3_d4_b1_live_inn()

	print("SUMMARY: %d/%d PASS, %d FAIL" % [passed, passed + failed, failed])
	quit(failed)


# ------------------------------------------------------------------ D1 + D2: Opening & Arrival Director

func _test_d1_d2_opening_and_director() -> void:
	# D1a: Joining the Flagon with an empty partner_key ("": tie lives outside in another town).
	var s1 = SeedT.build(0x5EED)
	var p1: int = s1.player_join(0, "Wayfarer", {"location": s1.venue})
	var op1: Dictionary = OpeningT.apply(s1, p1, "preset", "pilgrim", "")
	var dir1 := DirectorT.new(s1, s1.seed)
	dir1.register_player(0, p1, op1)
	var sum1: Dictionary = dir1.slot_summary(0)
	var hp1: Dictionary = sum1.get("horizon_prompt", {})
	_ok("D1", "absent partner_key clears hardcoded Pilgrim hook and marks tie_line_delivered",
		int(op1.tie.partner) == 0 and String(op1.hook) == "" and bool(sum1.get("tie_line_delivered", false)),
		"partner=%d hook='%s' tie_done=%s" % [int(op1.tie.partner), String(op1.hook), bool(sum1.get("tie_line_delivered", false))])

	# Advance past Pillar I (2 distinct quirks) and confirm Pillar II is skipped — never " Knows Your Face"!
	dir1.observe_bark(0, int(s1.person_by_key(&"marta")), "*Wipes a tankard*", "quirk")
	dir1.observe_bark(0, int(s1.person_by_key(&"wendel")), "*Taps his pipe*", "quirk")
	var hp_after_p1: Dictionary = dir1.slot_summary(0).get("horizon_prompt", {})
	var title_after_p1 := String(hp_after_p1.get("title", ""))
	_ok("D1", "after Pillar I with absent partner, horizon prompt never shows ' Knows Your Face' and moves to Pillar III",
		not title_after_p1.begins_with(" ") and not title_after_p1.contains("Knows Your Face") and String(hp_after_p1.get("pillar_id", "")) == "boiling_situation",
		"pillar=%s title='%s'" % [String(hp_after_p1.get("pillar_id", "")), title_after_p1])

	# D1b: Even if a legacy loaded state has partner != 0 and empty partner_name, fallback title is clean.
	var legacy_st: Dictionary = dir1._slots[0].duplicate(true)
	legacy_st["tie"] = (legacy_st["tie"] as Dictionary).duplicate(true)
	(legacy_st["tie"] as Dictionary)["partner"] = 999
	(legacy_st["tie"] as Dictionary)["partner_name"] = ""
	legacy_st["tie_line_delivered"] = false
	var hp_legacy: Dictionary = dir1._build_horizon_prompt(legacy_st)
	var legacy_title := String(hp_legacy.get("title", ""))
	_ok("D1", "a partner who is not there is not asked for, by a blank or by \"Someone Here\"",
		legacy_title != "" and not legacy_title.contains("Knows Your Face"),
		"title='%s'" % legacy_title)

	# D2: Non-matching fallback partner (only a guard named Delia in town, no priest/innkeeper/farmer/drover).
	var s2 = SeedT.build(0x5EED)
	# Remove all non-guard NPCs to simulate a town where Pilgrim/Sellsword/etc. fall back to a guard.
	var delia_id := int(s2.person_by_key(&"rusk"))
	s2.names[delia_id] = {"name": "Delia Vance", "first": "Delia"}
	(s2.extra[delia_id] as Dictionary)["job"] = "guard"
	s2.persons[delia_id].flags = int(s2.persons[delia_id].flags) | E.P_NOTABLE
	for pid_k: int in s2.persons.keys().duplicate():
		if pid_k != delia_id and not s2.is_player(pid_k):
			s2.persons.erase(pid_k)
			s2.extra.erase(pid_k)
	var all_presets_clean := true
	var bad_details: Array = []
	for preset_id: String in ["pilgrim", "sellsword", "hedge_witch", "smuggler", "nobody"]:
		var pl_i: int = s2.player_join(0, "Tester", {"location": s2.venue})
		var op_i: Dictionary = OpeningT.apply(s2, pl_i, "preset", preset_id)
		var hk := String(op_i.get("hook", ""))
		var bad_sister := hk.to_lower().contains("sister at the inn")
		var bad_marta := hk.contains("Marta")
		var bad_drover := hk.to_lower().contains("drover")
		var names_delia := hk.contains("Delia the guard")
		if bad_sister or bad_marta or bad_drover or not names_delia:
			all_presets_clean = false
			bad_details.append("%s:'%s'" % [preset_id, hk])
		s2.persons.erase(pl_i)
		s2.extra.erase(pl_i)
		s2.slots.clear()
	_ok("D2", "non-matching fallback partner (Delia the guard) replaces mismatched preset hooks across all 5 presets",
		all_presets_clean, "issues=%s" % [bad_details])

	# D2 control: when normal Sunken Flagon cast IS present, Pilgrim still gets Sister Odile & canonical hook (G-32 intact).
	var s3 = SeedT.build(0x5EED)
	var p3: int = s3.player_join(0, "PilgrimTest", {"location": s3.venue})
	var op3: Dictionary = OpeningT.apply(s3, p3, "preset", "pilgrim")
	var odile_id := int(s3.person_by_key(&"odile"))
	_ok("D2", "matching Flagon cast gives the Pilgrim Odile, by name",
		int(op3.tie.partner) == odile_id and String(op3.hook).contains(s3.first_name(odile_id)),
		"partner=%d hook='%s'" % [int(op3.tie.partner), String(op3.hook)])


# ------------------------------------------------------------------ D3 + D4 + B1: Live Sunken Flagon + ValleyLaw bridge

func _test_d3_d4_b1_live_inn() -> void:
	var before_orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var packed := load(INN_SCENE) as PackedScene
	var inn := packed.instantiate()
	inn.set("local_slot", 0)
	inn.set("local_name", "Wave2Tester")
	inn.set("staged_build", false)
	root.add_child(inn)
	for _i in 300:
		await physics_frame
		if inn.get("pc") != null and inn.get("bubble") != null and inn.get("world_hud") != null:
			break
	await _frames(6)

	var bubble: Object = inn.get("bubble")
	var pc: PlayerController = inn.get("pc")
	var a: RigActor = pc.actor
	_ok("BOOT", "Sunken Flagon booted for Wave 2 checks", pc != null and bubble != null and a != null)

	# Build a real lightweight ValleySession to serve as the parked valley behind the Flagon door for D3 & B1.
	var vs := ValleySession.new()
	vs.boot({"seed": 0x5EED, "jump_in_year": 2, "player_slots": [0]})
	vs.deeds.ensure()
	vs.deeds.join_slot(0, "Wave2Tester")
	var mock_valley := MockValley.new()
	mock_valley.name = "MockParkedValley"
	mock_valley.session = vs
	root.add_child(mock_valley)
	inn.set_meta(&"_parked_valley_override", mock_valley)

	# --- D3: Marta's "the_slate" errand in Inn Journal + HUD + Watchman Rusk pointer ---
	var marta_id := int(bubble.store.person_by_key(&"marta"))
	var rusk_id := int(bubble.store.person_by_key(&"rusk"))
	var marta_greet := {"npc": marta_id, "speaker": "Marta", "closed": false, "lines": [{"who": marta_id, "text": "Evening.", "kind": "greet"}], "menu": [{"id": "farewell", "label": "Leave"}]}
	var dec_marta := ValleyErrandTalk.inn_decorate(inn, marta_greet)
	var has_ask := (dec_marta.get("menu", []) as Array).any(func(r: Dictionary) -> bool: return String(r.get("id", "")) == "errand:ask")
	var ask_resp := ValleyErrandTalk.inn_answer(inn, marta_id, "errand:ask")
	var has_take := (ask_resp.get("menu", []) as Array).any(func(r: Dictionary) -> bool: return String(r.get("id", "")) == "errand:take:the_slate")
	var take_resp := ValleyErrandTalk.inn_answer(inn, marta_id, "errand:take:the_slate")
	var inn_ql: PlayerQuestLog = inn.quest_log
	var inn_entry := inn_ql.get_entry(0, "errand_the_slate")
	var pinned := inn_ql.get_pinned_quest_id(0)
	_ok("D3", "Marta's unpaid watch slate ('the_slate') offers, accepts, mirrors to Inn Journal, and pins to HUD",
		has_ask and has_take and not take_resp.is_empty() and String(inn_entry.get("status", "")) == "active" and pinned == "errand_the_slate",
		"ask=%s take=%s status=%s pinned=%s obj='%s'" % [has_ask, has_take, String(inn_entry.get("status", "")), pinned, String(inn_entry.get("objective", ""))])

	# He comes into the inn with the slate already asked of him (another evening, a load): it stands in the inn's journal.
	var again := packed.instantiate()
	again.set("local_slot", 0)
	again.set("local_name", "Wave2Tester")
	again.set("staged_build", false)
	again.set_meta(&"_parked_valley_override", mock_valley)
	root.add_child(again)
	for _i in 300:
		await physics_frame
		if again.get("pc") != null and again.get("bubble") != null and again.get("world_hud") != null:
			break
	await _frames(6)
	var there := (again.get("quest_log") as PlayerQuestLog).get_entry(0, "errand_the_slate")
	_ok("D3", "The slate he owes to Marta is in the inn's journal as he comes in", String(there.get("status", "")) == "active", str(there.get("status", "nothing")))
	again.queue_free()
	await _frames(4)

	# Watchman Rusk contextual hint for "the_slate":
	var rusk_greet := {"npc": rusk_id, "closed": false, "lines": [{"who": rusk_id, "text": "Move along.", "kind": "greet"}], "menu": [{"id": "farewell", "label": "Leave"}]}
	var dec_rusk := ValleyErrandTalk.inn_decorate(inn, rusk_greet)
	var has_rusk_hint := (dec_rusk.get("menu", []) as Array).any(func(r: Dictionary) -> bool: return String(r.get("id", "")) == ValleyErrandTalk.SLATE_HINT_CHOICE)
	var rusk_ans := ValleyErrandTalk.inn_answer(inn, rusk_id, ValleyErrandTalk.SLATE_HINT_CHOICE)
	var rusk_text := String((rusk_ans.get("lines", [{}]) as Array)[0].get("text", ""))
	var inn_notes: Array = inn_ql.accepted_entry(0, "errand_the_slate").get("notes", [])
	_ok("D3", "Watchman Rusk offers contextual hint for Marta's slate and appends journal note",
		has_rusk_hint and rusk_text.to_lower().contains("square") and not inn_notes.is_empty(),
		"hint=%s notes=%d reply='%s'" % [has_rusk_hint, inn_notes.size(), rusk_text.substr(0, 60)])

	# --- D4: Dialogue camera stability across clicks and sub-0.75 m position jitter ---
	inn.talk_npc = marta_id
	inn.panel.show_response(marta_greet)
	inn._dialogue_camera(true)
	await _frames(3)
	var shot_at_0: Vector3 = (inn.get("_shot") as Dictionary).get("at", Vector3.ZERO)
	# Nudge player across a 0.4 m grid boundary (0.28 m < 0.75 m hysteresis) and simulate repeated dialogue clicks:
	var orig_p := a.global_position
	a.global_position = orig_p + Vector3(0.28, 0.0, 0.0)
	for _c in 4:
		inn.panel.show_response(marta_greet)
		await _frames(2)
	var shot_at_jitter: Vector3 = (inn.get("_shot") as Dictionary).get("at", Vector3.ZERO)
	_ok("D4", "Inn dialogue camera holds steady (zero jump-cut) across 0.28 m sway and repeated clicks",
		shot_at_0 != Vector3.ZERO and shot_at_0.distance_to(shot_at_jitter) < 0.001,
		"drift=%.4f m" % shot_at_0.distance_to(shot_at_jitter))
	var most := 0.0
	for step: float in [-0.28, 0.0, 0.14, -0.14, 0.28]:       # 0.56 m from end to end: over a line of the old 0.4 m grid wherever he stands
		a.global_position = orig_p + Vector3(step, 0.0, step)
		await _frames(2)
		most = maxf(most, shot_at_0.distance_to((inn.get("_shot") as Dictionary).get("at", Vector3.ZERO)))
	_ok("D4", "Swaying to and fro over the old grid does not cut the picture either", most < 0.001, "%.3f m" % most)
	# Switching speaker to a different NPC cleanly updates the shot:
	var wendel_id := int(bubble.store.person_by_key(&"wendel"))
	inn.talk_npc = wendel_id
	inn.panel.show_response({"npc": wendel_id, "speaker": "Wendel", "closed": false, "lines": [{"who": wendel_id, "text": "Hmph.", "kind": "greet"}], "menu": [{"id": "farewell", "label": "Leave"}]})
	await _frames(3)
	_ok("D4", "Inn dialogue camera cleanly updates when switching to a new speaker",
		int(inn.get("_shot_actor_id")) == wendel_id,
		"actor_id=%d expected=%d" % [int(inn.get("_shot_actor_id")), wendel_id])
	inn.panel.close()
	inn.talk_npc = 0
	inn._dialogue_camera(false)
	a.global_position = orig_p

	# --- B1: Inn killing -> Kill deed, room-wide taproom witnesses, immediate flee/watch, Rusk summon, ValleyLaw warrant ---
	var tobble_id := int(bubble.store.person_by_key(&"tobble"))
	var victim: RigActor = bubble.npcs.get(tobble_id)
	var rusk: RigActor = bubble.npcs.get(rusk_id)
	# Ensure Rusk starts away so that somebody has to run for him.
	if rusk != null:
		rusk.go_away()
	# Place player beside Tobble and strike him down with a sword/axe until killed (testing coup de grace too!).
	var deeds_before: int = (bubble.deed_log as Array).size()
	a.global_position = victim.global_position + Vector3(0.8, 0.0, 0.0)
	var hit_info := {
		"attacker": a, "attacker_id": a.actor_id, "target": victim, "target_id": victim.actor_id,
		"zone": &"torso", "bone": &"torso", "point": victim.global_position + Vector3(0, 1.0, 0),
		"from": a.global_position, "dir": Vector3.FORWARD, "push": (victim.global_position - a.global_position),
		"swing": &"right", "heavy": false, "family": &"blade", "kind": &"swing",
		"style": &"simple", "stance": &"press", "from_back": false,
		"damage": victim.vitals.hp + 5.0, "dtype": "cut", "knock": 2.0,
		"guard_break": false, "poise": 20.0, "riposte": false, "clip_t": 0.5,
	}
	var r1 := victim.receive_hit(hit_info)
	# If first hit downed Tobble (overkill 5 < 30), follow up with a coup de grace strike!
	var r2 := victim.receive_hit(hit_info) if r1 == &"downed" else r1
	await _frames(4)

	var kill_rec: Dictionary = {}
	for i in range(deeds_before, (bubble.deed_log as Array).size()):
		var dl_r: Dictionary = bubble.deed_log[i]
		if String(dl_r.get("kind_name", "")) == "Kill":
			kill_rec = dl_r
			break
	var kill_wits: Array = kill_rec.get("witnesses", [])
	var calm_seated := 0
	var reacting := 0
	for nid: int in bubble.npcs:
		var n = bubble.npcs[nid]
		if nid == tobble_id or not n.is_present() or n.is_down():
			continue
		if n.mode in [&"fight", &"flee"]:
			reacting += 1
		elif n.mode == &"seat":
			calm_seated += 1
	var victim_store_dead := (int(bubble.store.persons[tobble_id].flags) & E.P_ALIVE) == 0
	var player_outlaw := (int(bubble.store.persons[a.actor_id].flags) & E.P_OUTLAW) != 0
	var rusk_at_once: bool = rusk != null and bool(rusk.call(&"is_present"))      # somebody runs for him first (InnBubble.FETCH_S)

	_ok("B1", "downed NPC finished by edged follow-up strike (coup de grace) dies and emits Kill deed",
		r1 == &"downed" and r2 == &"killed" and victim.dead and not kill_rec.is_empty() and victim_store_dead,
		"r1=%s r2=%s dead=%s store_dead=%s" % [r1, r2, victim.dead, victim_store_dead])
	_ok("B1", "taproom killing alerts the room (>=4 witnesses, patrons flee/engage, 0 calm seated bystanders)",
		kill_wits.size() >= 4 and reacting >= 4 and calm_seated == 0 and player_outlaw,
		"witnesses=%d reacting=%d calm_seated=%d outlaw=%s" % [kill_wits.size(), reacting, calm_seated, player_outlaw])
	for _w in int((float(bubble.FETCH_S) + 3.0) * Engine.physics_ticks_per_second):
		if rusk == null or (bool(rusk.call(&"is_present")) and rusk.get(&"mode") == &"fight"):
			break
		await physics_frame
	var rusk_summoned: bool = rusk != null and bool(rusk.call(&"is_present")) and rusk.get(&"mode") == &"fight"
	_ok("B1", "after a killing somebody who saw it runs for Watchman Rusk, away on patrol, and he comes to fight",
		rusk_summoned and not rusk_at_once,
		"at_once=%s rusk_present=%s rusk_mode=%s" % [rusk_at_once, bool(rusk.call(&"is_present")) if rusk != null else false, String(rusk.get(&"mode")) if rusk != null else ""])

	# Bridge inn deeds through InnDeedsBridge into Belorgard ValleySession & check ValleyLaw bounty + warrant!
	var exported := InnDeedsBridge.export_from_inn(bubble, 0, a.actor_id, deeds_before)
	var applied := InnDeedsBridge.apply_to_valley(vs, 0, exported)
	var law := ValleyLaw.of(vs)
	var valley_bounty := law.bounty(0) if law != null else 0
	var valley_goal: Dictionary = vs.deeds.arrest_goal(0)
	_ok("B1", "InnDeedsBridge carries inn murder into Belorgard ValleyLaw with grave murder bounty and watch warrant",
		bool(applied.get("ok", false)) and valley_bounty >= ValleyLaw.MURDER_CP and not valley_goal.is_empty(),
		"exported=%d bounty=%dcp warrant=%s" % [exported.size(), valley_bounty, not valley_goal.is_empty()])

	# Teardown cleanly and check orphan nodes!
	inn.remove_meta(&"_parked_valley_override")
	mock_valley.queue_free()
	if inn.has_method(&"prepare_for_teardown"):
		inn.prepare_for_teardown()
	inn.queue_free()
	await _render_frames(5)
	await _frames(3)
	var after_orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	_ok("CLEAN", "zero orphan nodes after Wave 2 teardown", after_orphans <= before_orphans,
		"orphans=%d" % int(after_orphans - before_orphans))
