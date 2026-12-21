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
	await process_frame
	quit(u.finish())
