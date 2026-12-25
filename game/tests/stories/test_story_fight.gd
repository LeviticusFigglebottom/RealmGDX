extends SceneTree
## Cloud MQ: a fight in a great story can be fought. Since a duelist takes no cut outside a bout (22 December) the stories' foes, spawned
## as duelists, could not be struck and struck nobody.
##   SF1  the hero's own blows bring the story's foe down, and the fight counts as won
##   SF2  the foe comes at him: he is on guard and engaged
##   SF4  after a lost fight the victor is gone, and a second try meets one of him
##   SF5  won or lost, it is told
##   SF3  planted: the same foe as a duelist takes no cut
##   godot --headless --path game --script res://tests/stories/test_story_fight.gd

const LJ := preload("res://tests/life/life_journey.gd")

var _failed := 0
var _checks := 0


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(500)])


func _initialize() -> void:
	_go.call_deferred()


func _blows(v: LivingValley, fid: String, most: int) -> Array:
	var n := 0
	var last := {}
	while n < most and bool(v.combat_encounters.get_target_status(fid).get("alive", false)):
		var at: Vector3 = v.combat_encounters.get_target_status(fid)["pos"]
		LJ.stand(v, at + Vector3(1.2, 0.0, 0.0), at)
		last = v.combat_encounters._apply_damage_to_target(v.combat_encounters._targets_by_id[fid], {"raw_damage": 26.0, "armor_pierce": 0.1, "poise_damage": 14.0, "guard_break": true, "hit_stop_ms": 0,
			"hit_pos": at, "heavy": true, "hit_dir": Vector3.LEFT, "is_headshot": false, "source": "player_melee", "attacker_slot": v.local_slot, "attacker_pos": at + Vector3(1.2, 0.0, 0.0)})
		n += 1
		for _i in 12:
			await process_frame
	return [n, last.get("reason", ""), v.combat_encounters.get_target_status(fid)]


func _go() -> void:
	var j := await LJ.begin(self, "story_fight")
	if not bool(j.ok):
		_ok("SF1", false, "New Journey", j.error)
		quit(1)
		return
	var v: LivingValley = j.v
	for _i in 20:
		await process_frame
	var vs := ValleyLife.of(v).provider(ValleyStories.NAME) as ValleyStories
	LJ.stand(v, Vector3(2.0, 0.0, -4.0), Vector3(2.0, 0.0, 8.0))
	var f := vs.start_fight(v, "crown", {"cast": {"name": "Hob the Fist", "ref": 7}, "hp": 80.0, "damage": 1.0})
	var fid := String(f.get("fid", ""))
	var engaged := false
	for _i in 90:
		await process_frame
		var st := v.combat_encounters.get_target_status(fid)
		engaged = engaged or String((v.combat_encounters._targets_by_id.get(fid, {}) as Dictionary).get("state", "")) in ["windup", "active", "recover", "strafe", "chase"] and bool(st.get("alive", false))
	var r := await _blows(v, fid, 20)
	_ok("SF1", fid != "" and int(r[0]) in range(2, 20) and not bool((r[2] as Dictionary).get("alive", true)), "the story's foe can be beaten", r)
	_ok("SF2", engaged, "and he comes at the hero", engaged)
	var spec := {"id": "planted_duelist", "display_name": "Nob", "kind": "duelist", "faction": "x", "role": &"bandit", "gear_kit": &"outlaw", "archetype": "falchion", "material_tier": "iron", "shield_kind": "",
		"armor_type": "leather", "armor_dr": 0.1, "impact_material": "flesh", "hp": 80.0, "poise": 30.0, "attack_damage": 1.0, "attack_poise": 12.0, "windup_sec": 0.55, "active_sec": 0.15, "recover_sec": 0.55,
		"guard_break": false, "move_speed": 3.0, "hostile": true, "pos": v.player_actor.global_position + Vector3(0, 0, 3), "patrol_points": [v.player_actor.global_position], "person_seed": 3, "loot_index": 0, "with_trail": false, "side": "b", "brain_id": "bandit_cleaver"}
	v.combat_encounters.spawn_battle_fighter(spec)
	for _i in 10:
		await process_frame
	var p := await _blows(v, "planted_duelist", 8)
	_ok("SF3", bool((p[2] as Dictionary).get("alive", false)) and String(p[1]) == "no_bout", "planted: as a duelist he takes no cut", p)
	# a lost fight: the victor goes, and a second try meets one of him, not two
	var g := vs.start_fight(v, "crown", {"cast": {"name": "Hob the Fist", "ref": 7}, "hp": 80.0, "damage": 1.0})
	var lost_id := String(g.get("fid", ""))
	var stood := bool(v.combat_encounters.get_target_status(lost_id).get("alive", false))
	LJ.stand(v, (g["pos"] as Vector3) + Vector3(ValleyStories.FIGHT_GIVE_UP_M + 6.0, 0.0, 0.0))
	for _i in 30:
		await process_frame
	var left := v.combat_encounters._fighters.filter(func(x: Dictionary) -> bool: return String(x["id"]) == lost_id).size()
	vs.start_fight(v, "crown", {"cast": {"name": "Hob the Fist", "ref": 7}, "hp": 80.0, "damage": 1.0})
	var hobs := v.combat_encounters._fighters.filter(func(x: Dictionary) -> bool: return String(x.get("faction", "")) == "story_crown" and bool(v.combat_encounters.get_target_status(String(x["id"])).get("alive", false))).size()
	_ok("SF4", stood and left == 0 and hobs == 1, "after a lost fight the victor is gone; a second try meets one", [stood, left, hobs])
	var told := (ValleyFirstHour.of(v).queue.map(func(q: Dictionary) -> String: return String(q["text"])) as Array) + [String(v.hud._status_toast_lbl.text)]
	_ok("SF5", told.any(func(t: String) -> bool: return t.contains(StoryEngine.word("fight.won")) or t.contains(StoryEngine.word("fight.lost"))), "how a fight went is told", told)
	await LJ.finish(self, j)
	print("STORY FIGHT: %d/%d passed" % [_checks - _failed, _checks])
	quit(1 if _failed > 0 else 0)
