extends SceneTree
## Cloud T config gate: the journey's combat.max_attackers (and combat.difficulty, its fallback) reach the valley's foes.
##
## Before, ValleyCombatEncounters built every target's attack-token pool at "normal" (3 melee holders), whatever the
## journey said; CombatRules.max_attackers_for was read only by a unit test. Now _pool_for takes the journey's rows
## (JourneyKnobs.of_node: the Living Valley's session). The encounters are built the way the valley builds them
## (build_encounters, no visuals) under a world carrying the journey's overrides, and eight foes ask for a melee token
## on the player in turn, each finishing its swing before the next asks (the rhythm the brain keeps):
##   CV01  an untouched journey: 3 of 8 foes may hold a token on the player at once (the shipped pool)
##   CV02  combat.max_attackers 1: only one foe at a time closes on the player
##   CV03  combat.max_attackers 6: six at once
##   CV04  combat.max_attackers 0 with combat.difficulty story: the difficulty's cap (1); brutal: 5
##   CV05  planted fault: the same journey rows on a world the encounters cannot see (no session) give the shipped 3
## combat.friendly_fire: one soldier of the hero's own side (ValleyBattle's spec: side "a", friendly) stands in the
## arc of the hero's swing (ValleyCombatEncounters.apply_player_melee_hit, the line every player blow runs):
##   FF01  off: the blow passes him by (no hit), as before this knob reached the valley
##   FF02  reduced (untouched journeys) hurts him a little, full hurts him as much as a foe
##   FF03  with a foe in the same arc the blow takes the foe, never the ally
##
##   godot --headless --path game --script res://tests/config_live/test_config_live_combat_valley.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")


class FakeGameSession extends RefCounted:
	var config_overrides: Dictionary = {}


class FakeSession extends RefCounted:
	var game_session: FakeGameSession = FakeGameSession.new()


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


## How many of eight foes hold a melee token on slot 0 at once, in a valley whose journey has `ov`.
## `with_session` false plants the fault: the overrides sit on a node the encounters never look at.
func _holders(ov: Dictionary, with_session := true) -> int:
	var scr := GDScript.new()
	scr.source_code = "extends Node3D\nvar session: Object = null\nvar stray: Object = null\n"
	scr.reload()
	var w := Node3D.new()
	w.set_script(scr)
	var fs := FakeSession.new()
	fs.game_session.config_overrides = ov.duplicate(true)
	w.set(&"session" if with_session else &"stray", fs)
	root.add_child(w)
	var ce := ValleyCombatEncounters.new()
	w.add_child(ce)
	ce.build_encounters(null, 7, false)
	var pool := ce._pool_for(0)
	var t := 0.0
	for i in 8:
		var id := "foe_%d" % i
		if pool.request(id, "melee", t):
			pool.swing_ended(id, t + 0.5)   # its blow lands and ends; it keeps the token while it recovers
		t += 5.0
	var held := 0
	for k: String in pool.holders.keys():
		if String(pool.holders[k]) == "melee":
			held += 1
	ce.prepare_for_teardown()
	root.remove_child(w)
	w.free()
	return held


func _soldier(id: String, pos: Vector3, friendly: bool) -> Dictionary:
	return {"id": id, "display_name": id, "kind": "soldier", "faction": "realm_1", "role": &"guard", "gear_kit": &"watch",
		"archetype": "falchion", "material_tier": "iron", "shield_kind": "", "armor_type": "leather", "armor_dr": 0.0,
		"impact_material": "flesh", "hp": 75.0, "poise": 300.0, "attack_damage": 15.0, "attack_poise": 14.0,
		"windup_sec": 0.44, "active_sec": 0.15, "recover_sec": 0.48, "guard_break": false, "move_speed": 3.0,
		"hostile": not friendly, "pos": pos, "patrol_points": [pos], "person_seed": 7, "loot_index": 0, "with_trail": false,
		"side": "a" if friendly else "b", "friendly": friendly, "brain_id": "bandit_skirmisher", "realm": 1}


## The hero swings at what stands 1.2 m ahead in a valley whose journey has `ov`; `with_foe` adds a foe beside the
## ally. Returns {hit, target_id, ally_hp_lost, source}.
func _swing(ov: Dictionary, with_foe := false) -> Dictionary:
	var scr := GDScript.new()
	scr.source_code = "extends Node3D\nvar session: Object = null\n"
	scr.reload()
	var w := Node3D.new()
	w.set_script(scr)
	var fs := FakeSession.new()
	fs.game_session.config_overrides = ov.duplicate(true)
	w.set(&"session", fs)
	root.add_child(w)
	var ce := ValleyCombatEncounters.new()
	w.add_child(ce)
	ce.build_encounters(null, 7, false)
	var origin := Vector3(500.0, 0.0, 500.0)
	var ally := ce.spawn_battle_fighter(_soldier("ally_1", origin + Vector3(0, 0, -1.2), true))
	if with_foe:
		ce.spawn_battle_fighter(_soldier("foe_1", origin + Vector3(0.3, 0, -1.3), false))
	var hp0 := float(ally.get("hp", 0.0))
	var res := ce.apply_player_melee_hit(origin + Vector3(0, 1.2, 0), Vector3(0, 0, -1), {"base_damage": 20.0, "reach_total_m": 2.0, "arc_deg": 90.0}, origin, 0)
	var out := {"hit": bool(res.get("hit", false)), "target_id": String(res.get("target_id", "")),
		"ally_hp_lost": snappedf(hp0 - float(ally.get("hp", 0.0)), 0.01), "source": String(res.get("source", ""))}
	ce.prepare_for_teardown()
	root.remove_child(w)
	w.free()
	return out


func _go() -> void:
	await process_frame
	var u = U.new("config_live_combat_valley")
	var base := _holders({})
	var one := _holders({"combat.max_attackers": 1})
	var six := _holders({"combat.max_attackers": 6})
	var story := _holders({"combat.max_attackers": 0, "combat.difficulty": "story"})
	var brutal := _holders({"combat.difficulty": "brutal"})
	var fault := _holders({"combat.max_attackers": 1}, false)
	print("holders: base=%d max1=%d max6=%d story=%d brutal=%d fault=%d" % [base, one, six, story, brutal, fault])
	u.check(base == 3, "CV01 an untouched journey: 3 of 8 foes may hold a token on the player at once", base)
	u.check(one == 1 and one != base, "CV02 combat.max_attackers 1: one foe at a time closes on the player", [base, one])
	u.check(six == 6, "CV03 combat.max_attackers 6: six foes at once", six)
	u.check(story == 1 and brutal == 5, "CV04 combat.max_attackers 0 falls back to combat.difficulty (story 1, brutal 5)", [story, brutal])
	u.check(fault == 3, "CV05 planted fault: rows the encounters cannot see leave the shipped pool (the checks above discriminate)", fault)

	var ff_off := _swing({"combat.friendly_fire": "off"})
	var ff_red := _swing({})
	var ff_full := _swing({"combat.friendly_fire": "full"})
	var ff_foe := _swing({"combat.friendly_fire": "full"}, true)
	print("friendly fire: off=%s reduced=%s full=%s with_foe=%s" % [ff_off, ff_red, ff_full, ff_foe])
	u.check(not bool(ff_off.hit) and is_equal_approx(float(ff_off.ally_hp_lost), 0.0), "FF01 friendly_fire off: the ally is never struck", ff_off)
	u.check(bool(ff_red.hit) and float(ff_red.ally_hp_lost) > 0.0 and float(ff_full.ally_hp_lost) > float(ff_red.ally_hp_lost) * 2.0,
		"FF02 reduced (untouched) hurts the ally a little, full far more", [ff_red.ally_hp_lost, ff_full.ally_hp_lost])
	u.check(String(ff_foe.target_id) == "foe_1" and is_equal_approx(float(ff_foe.ally_hp_lost), 0.0),
		"FF03 with a foe in the same arc the blow takes the foe, never the ally", ff_foe)
	await process_frame
	quit(u.finish())
