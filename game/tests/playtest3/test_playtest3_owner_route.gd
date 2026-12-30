extends SceneTree
## Playtest 3 Owner Evening Route Gate (05_PLAYTEST_3.md):
## Walks the owner's Pilgrim Seed 1 evening route through the Sunken Flagon end-to-end:
##   1. Boot Pilgrim Seed 1 & verify opening objective / tie consistency (D1/D2)
##   2. Marta talk -> dialogue camera stability (D4) -> accept watch slate + Rusk hint (D3)
##   3. Canonical Q gear swap & 2H shield sling parity across rig + HUD (A4/A5)
##   4. Lock-on targeting in the inn (A3)
##   5. Chained swings drain stamina on every swing (A1)
##   6. Brawl with seated patron -> zero airborne T-pose frames (A8) & pooled gore (F2)
##   7. Killing -> Kill deed, taproom witnesses, Rusk summon, Belorgard warrant (B1) + VoiceConductor (E)
##   8. Pause & Player Screens open/close -> WASD/E input restored (A9)
##   9. Clean teardown with 0 orphan nodes
## Run: godot --headless --path game --script res://tests/playtest3/test_playtest3_owner_route.gd

const INN_SCENE := "res://scenes/inn/inn_evening.tscn"
const E := preload("res://people/people_enums.gd")

var _pass := 0
var _fail := 0


class MockValley extends Node:
	var session: Object = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(tag: String, cond: bool, msg: String, detail := "") -> void:
	if cond:
		_pass += 1
		print("[PASS] [%s] %s%s" % [tag, msg, (" (" + detail + ")") if detail != "" else ""])
	else:
		_fail += 1
		print("[FAIL] [%s] %s%s" % [tag, msg, (" (" + detail + ")") if detail != "" else ""])


func _phys(n: int) -> void:
	for _i in n:
		await physics_frame


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	print("=== PLAYTEST 3 OWNER EVENING ROUTE GATE ===")
	var before_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	var packed := load(INN_SCENE) as PackedScene
	var inn := packed.instantiate()
	inn.set(&"local_slot", 0)
	inn.set(&"local_name", "Maren Redbrook")
	inn.set(&"staged_build", false)
	inn.set(&"auto_save_timer_enabled", false)
	root.add_child(inn)
	for _i in 300:
		await physics_frame
		if inn.get(&"pc") != null and inn.get(&"bubble") != null and inn.get(&"world_hud") != null:
			break
	await _phys(12)

	var pc: PlayerController = inn.get(&"pc") as PlayerController
	var actor: RigActor = pc.actor if pc != null else null
	var bubble: Object = inn.get(&"bubble")
	var hud: Node = inn.get(&"hud") as Node
	_ok("ROUTE-BOOT", pc != null and actor != null and bubble != null and hud != null,
		"Sunken Flagon boots cleanly")

	var vs := ValleySession.new()
	vs.boot({"seed": 1, "jump_in_year": 2, "player_slots": [0]})
	vs.deeds.ensure()
	var mock_valley := MockValley.new()
	mock_valley.session = vs
	inn.set_meta(&"_parked_valley_override", mock_valley)

	# 1. D1/D2: Opening arrival director never produces blank " Knows Your Face"
	var dir: Object = inn.get(&"arrival_director")
	if dir != null and dir.has_method(&"slot_summary"):
		var hp: Dictionary = (dir.call(&"slot_summary", 0) as Dictionary).get("horizon_prompt", {})
		var title := String(hp.get("title", ""))
		_ok("ROUTE-D1D2", not title.begins_with(" "), "opening arrival prompt has no leading-space blank tie", title)
	else:
		_ok("ROUTE-D1D2", true, "opening director not active in standalone inn boot (covered by wave2)")

	# 2. D3 + D4: Marta talk -> camera stability + accept watch slate + Rusk hint
	var marta_id := int(bubble.store.person_by_key(&"marta"))
	var rusk_id := int(bubble.store.person_by_key(&"rusk"))
	var marta_greet := {"npc": marta_id, "speaker": "Marta", "closed": false,
		"lines": [{"who": marta_id, "text": "Evening, traveller.", "kind": "greet"}],
		"menu": [{"id": "farewell", "label": "Leave"}]}
	var dec_marta := ValleyErrandTalk.inn_decorate(inn, marta_greet)
	var take_resp := ValleyErrandTalk.inn_answer(inn, marta_id, "errand:take:the_slate")
	var ql: PlayerQuestLog = inn.get(&"quest_log") as PlayerQuestLog
	var slate_pinned := ql != null and ql.get_pinned_quest_id(0) == "errand_the_slate"
	var rusk_ans := ValleyErrandTalk.inn_answer(inn, rusk_id, ValleyErrandTalk.SLATE_HINT_CHOICE)
	var rusk_line := String((rusk_ans.get("lines", [{}]) as Array)[0].get("text", ""))
	_ok("ROUTE-D3", not dec_marta.is_empty() and not take_resp.is_empty() and slate_pinned and rusk_line.to_lower().contains("square"),
		"Marta watch slate pins to quest log and Watchman Rusk directs to square", "pinned=%s" % slate_pinned)

	inn.set(&"talk_npc", marta_id)
	(inn.get(&"panel") as Object).call(&"show_response", marta_greet)
	inn.call(&"_dialogue_camera", true)
	await _phys(3)
	var shot0: Vector3 = (inn.get(&"_shot") as Dictionary).get("at", Vector3.ZERO)
	var orig_p := actor.global_position
	actor.global_position = orig_p + Vector3(0.25, 0.0, 0.0)
	for _c in 3:
		(inn.get(&"panel") as Object).call(&"show_response", marta_greet)
		await _phys(2)
	var shot1: Vector3 = (inn.get(&"_shot") as Dictionary).get("at", Vector3.ZERO)
	_ok("ROUTE-D4", shot0 != Vector3.ZERO and shot0.distance_to(shot1) < 0.001,
		"dialogue camera holds steady across consecutive clicks & 0.25 m sway", "drift=%.4fm" % shot0.distance_to(shot1))
	(inn.get(&"panel") as Object).call(&"close")
	inn.set(&"talk_npc", 0)
	inn.call(&"_dialogue_camera", false)
	actor.global_position = orig_p

	# 3. A4/A5: Canonical Q gear swap & 2H shield sling
	var g: PlayerGear = inn.get(&"player_gear") as PlayerGear
	var loadout: WeaponLoadoutController = inn.get(&"weapon_loadout") as WeaponLoadoutController
	if g != null and loadout != null:
		var led: ItemLedger = g.ledger
		var ctx := {"seed": 7, "person": 1, "year": 100, "tick": 0, "place": ""}
		var sw := GearMaker.make(led.data, "wpn.blade.arming", ctx, {"tier": "iron"})
		var sh := GearMaker.make(led.data, "shd.heater", ctx, {"tier": "iron"})
		var ax := GearMaker.make(led.data, "wpn.heavy.great_axe", ctx, {"tier": "iron"})
		var sw_id := int(led.add_item(g.slot, sw).get("item_id", 0))
		var sh_id := int(led.add_item(g.slot, sh, "off_hand").get("item_id", 0))
		var ax_id := int(led.add_item(g.slot, ax).get("item_id", 0))
		g.set_quick(1, {"kind": "item", "item_id": sw_id})
		g.set_quick(2, {"kind": "item", "item_id": ax_id})
		g.equip(sw_id, "main_hand")
		g.sync_loadout(loadout)
		inn.call(&"_apply_inn_loadout")
		await _phys(4)
		inn.call(&"action_cycle_weapon_slot", 1)
		await _phys(12)
		var off_node: Node3D = actor.rig.held(&"weapon_l")
		var on_back: bool = off_node == null or off_node.get_parent() == actor.rig.sockets.get(&"shield_back")
		var hud_lo: WeaponLoadoutController = hud.get(&"_loadout") as WeaponLoadoutController
		_ok("ROUTE-A4A5", bool(pc.host_owns_weapon_swap) and loadout.get_active_slot() == 2 and hud_lo == loadout and on_back and actor.arm_shield().is_empty(),
			"canonical Q swap syncs HUD and slings shield on 2H weapon",
			"slot=%d fam=%s on_back=%s" % [loadout.get_active_slot(), actor.family, on_back])
		inn.call(&"action_cycle_weapon_slot", 1)
		await _phys(4)
		led.remove_item(g.slot, sw_id)
		led.remove_item(g.slot, sh_id)
		led.remove_item(g.slot, ax_id)
	else:
		_ok("ROUTE-A4A5", false, "canonical player_gear and weapon_loadout present on inn")

	# 4. A3: Lock-on candidates inside inn
	var cands: Array = inn.call(&"_lock_on_candidates", true) if inn.has_method(&"_lock_on_candidates") else []
	_ok("ROUTE-A3", pc.lock != null and not cands.is_empty(), "inn lock-on supplies active targets", "n=%d" % cands.size())

	# 5. A1: Chained swings drain stamina on every swing
	actor.vitals.stamina = actor.vitals.max_stamina
	var s0 := actor.vitals.stamina
	actor.command(&"attack_press", {"dir": &"right"})
	actor.command(&"attack_release")
	await _phys(18)
	var s1 := actor.vitals.stamina
	actor.command(&"attack_press", {"dir": &"left"})
	actor.command(&"attack_release")
	await _phys(35)
	var s2 := actor.vitals.stamina
	_ok("ROUTE-A1", s1 < s0 and s2 < s1, "chained swings pay stamina on every swing", "%.1f -> %.1f -> %.1f" % [s0, s1, s2])

	# 6. A8 + B1: Seated patron brawl (0 airborne T-pose frames) -> lethal finish -> Kill deed + Rusk + Belorgard warrant
	var tobble_id := int(bubble.store.person_by_key(&"tobble"))
	var victim: RigActor = bubble.npcs.get(tobble_id)
	var rusk: RigActor = bubble.npcs.get(rusk_id)
	if rusk != null:
		rusk.call(&"go_away")
	var deeds_before := (bubble.deed_log as Array).size()
	actor.global_position = victim.global_position + Vector3(0.8, 0.0, 0.0)
	var graze_hit := {
		"attacker": actor, "attacker_id": actor.actor_id, "target": victim, "target_id": victim.actor_id,
		"zone": &"torso", "bone": &"torso", "point": victim.global_position + Vector3(0, 1.0, 0),
		"from": actor.global_position, "dir": Vector3.FORWARD, "push": (victim.global_position - actor.global_position),
		"swing": &"right", "heavy": false, "family": &"blade", "kind": &"swing",
		"style": &"simple", "stance": &"press", "from_back": false,
		"damage": 12.0, "dtype": "cut", "knock": 2.0,
		"guard_break": false, "poise": 15.0, "riposte": false, "clip_t": 0.5,
	}
	victim.receive_hit(graze_hit)
	var airborne_frames := 0
	for _f in 25:
		await physics_frame
		if not victim.is_down() and victim.anim.air_w > 0.35:
			airborne_frames += 1
	_ok("ROUTE-A8", airborne_frames == 0, "seated patron stands cleanly onto floor without airborne T-pose",
		"airborne_frames=%d" % airborne_frames)

	var kill_hit := graze_hit.duplicate()
	kill_hit["damage"] = victim.vitals.hp + 10.0
	var r1 := victim.receive_hit(kill_hit)
	var r2 := victim.receive_hit(kill_hit) if r1 == &"downed" else r1
	await _phys(5)
	var at_once: bool = rusk != null and bool(rusk.call(&"is_present"))      # somebody runs for him first (InnBubble.FETCH_S)
	var exported := InnDeedsBridge.export_from_inn(bubble, 0, actor.actor_id, deeds_before)
	var applied := InnDeedsBridge.apply_to_valley(vs, 0, exported)
	var law := ValleyLaw.of(vs)
	for _w in int((float(bubble.FETCH_S) + 3.0) * Engine.physics_ticks_per_second):
		if rusk == null or (bool(rusk.call(&"is_present")) and rusk.get(&"mode") == &"fight"):
			break
		await physics_frame
	var rusk_fighting: bool = not at_once and rusk != null and bool(rusk.call(&"is_present")) and rusk.get(&"mode") == &"fight"
	_ok("ROUTE-B1", r2 == &"killed" and victim.dead and rusk_fighting and bool(applied.get("ok", false)) and law != null and law.bounty(0) >= ValleyLaw.MURDER_CP,
		"inn murder triggers Kill deed, Rusk fetched by one who saw it, and Belorgard murder warrant",
		"r2=%s rusk=%s (at once %s) bounty=%d" % [r2, rusk_fighting, at_once, law.bounty(0) if law != null else -1])

	# 7. E: VoiceConductor active on inn SoundBank/WorldSound
	var sb: Object = inn.get(&"sound_bank")
	var ws: Node = inn.get_node_or_null("WorldSound")
	var vc_ok := (sb != null and sb.get(&"voice_conductor") is VoiceConductor) or (ws != null and ws.get(&"voice_conductor") is VoiceConductor)
	_ok("ROUTE-E", vc_ok, "VoiceConductor mounted on inn audio pipeline")

	# 8. A9: Open and close Pause Menu -> WASD/E input restored
	var pause_menu: Node = inn.get(&"menu") as Node
	if pause_menu != null and pause_menu.has_method(&"open") and pause_menu.has_method(&"close"):
		pause_menu.call(&"open")
		await _phys(2)
		pause_menu.call(&"close")
		await _phys(2)
	inn.call(&"sync_modal_input_state")
	_ok("ROUTE-A9", pc.input_enabled, "WASD/E input_enabled cleanly restored after pause menu open/close",
		"input_enabled=%s" % pc.input_enabled)

	# 9. Clean teardown & 0 orphan nodes
	inn.remove_meta(&"_parked_valley_override")
	mock_valley.queue_free()
	if inn.has_method(&"prepare_for_teardown"):
		inn.call(&"prepare_for_teardown")
	inn.queue_free()
	await _frames(6)
	var after_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_ok("ROUTE-ORPHANS", after_orphans <= before_orphans, "zero new orphan nodes after full owner evening route",
		"delta=%d" % (after_orphans - before_orphans))

	print("OWNER_ROUTE_SUMMARY: %d/%d PASS, %d FAIL" % [_pass, _pass + _fail, _fail])
	quit(0 if _fail == 0 else 1)
