extends SceneTree
## Lane c-config gate: the journey's combat knobs reach the bodies that fight in the valley, and New Journey's
## player choices become that player's preferences.
##   RigActor.setup now merges the journey's combat knobs (JourneyKnobs.merge_combat: the nearest world above the actor
##   with a `session`, as the Living Valley has); before, every actor ran on the schema defaults. Two worlds, one with
##   the knob and one without, each with a player and a bandit spawned the way the valley spawns them (RigWorld):
##     combat.difficulty           the wound the same bandit blow leaves on the player (CombatRules.damage, scaled by the
##                                 attacker's own difficulty, the line RigActor._try_hit runs)
##     combat.hit_stop             the freeze a landed blow holds (RigActor._hitstop_for)
##     combat.directional_assist   of 24 directional swings blocked the wrong way, how many the game still parries
##                                 (RigActor.receive_hit)
##     combat.defeat_outcomes      what a downed player may wake to (DefeatRules.preview with the actor's outcomes)
##   LivingValley._ready now writes New Journey's combat.style and content.gore into the slot's prefs
##   (JourneyKnobs.apply_player_prefs):
##     combat.style                the PlayerController's input style (CombatInput) for that slot
##     content.gore                the slot's gore pref (the combat feel and the valley's talk read it)
##   godot --headless --path game --script res://tests/config_live/test_config_live_combat.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const JK := preload("res://core/journey_knobs.gd")

const CASES := {
	"combat.difficulty": ["brutal", "wound"],
	"combat.hit_stop": [0.0, "hitstop"],
	"combat.directional_assist": [1.0, "assisted"],
	"combat.defeat_outcomes": [["rescued"], "defeat"],
}


class FakeGameSession extends RefCounted:
	var config_overrides: Dictionary = {}


class FakeSession extends RefCounted:
	var game_session: FakeGameSession = FakeGameSession.new()


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var u = U.new("config_live_combat")
	var schema: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DataRoot.schema_path()))
	var defs := {}
	for kd: Dictionary in schema.get("knobs", []):
		defs[String(kd["key"])] = kd
	var base := await _fight({})
	print("default: ", base)
	for k: String in CASES:
		var kd: Dictionary = defs.get(k, {})
		var got := await _fight({k: CASES[k][0]})
		var part := String(CASES[k][1])
		u.check(String(kd.get("reach", "")) == "live" and str(got[part]) != str(base[part]),
			"%s: %s against %s changes the %s" % [k, str(CASES[k][0]), str(kd.get("default")), part], [base[part], got[part]])
	# An actor set up before it enters the world takes the knobs when it enters (the encounter path).
	var w := _world({"combat.difficulty": "story"})
	var late := RigActor.new()
	late.setup(RigParts.villager(), RigWorld.style(&"default"), RigBake.material(), null, &"blade", 990777)
	u.check(String(late.config.get("combat.difficulty", "")) == "normal", "an actor outside any world keeps the defaults", late.config.get("combat.difficulty"))
	w.add_child(late)
	u.check(String(late.config.get("combat.difficulty", "")) == "story", "and takes the journey's when it enters the valley", late.config.get("combat.difficulty"))
	root.remove_child(w)
	w.free()

	# Player prefs from New Journey.
	for k: String in ["combat.style", "content.gore"]:
		u.check(String((defs[k] as Dictionary).get("reach", "")) == "live", "%s is offered as live" % k)
	var p0 := _player_prefs({})
	var p1 := _player_prefs({"combat.style": "directional", "content.gore": "off"})
	u.check(String(p0.style) == "simple" and String(p1.style) == "directional",
		"combat.style: New Journey's directional becomes the player's input style", [p0.style, p1.style])
	u.check(String(p0.gore) != String(p1.gore) and String(p1.gore) == "off", "content.gore: New Journey's off becomes the player's gore pref", [p0.gore, p1.gore])
	u.check(p0.wrote.is_empty(), "a journey that leaves them alone leaves the player's own settings alone", p0.wrote)
	quit(u.finish())


func _world(ov: Dictionary) -> Node3D:
	var scr := GDScript.new()
	scr.source_code = "extends Node3D\nvar session: Object = null\n"
	scr.reload()
	var w := Node3D.new()
	w.set_script(scr)
	var fs := FakeSession.new()
	fs.game_session.config_overrides = ov.duplicate(true)
	w.set(&"session", fs)
	root.add_child(w)
	return w


func _fight(ov: Dictionary) -> Dictionary:
	var w := _world(ov)
	var mat := RigBake.material()
	var pl := RigWorld.spawn_actor(w, Vector3(0, 0, 0), 0.0, mat, null, RigParts.villager(), &"blade", 4101)
	var npc := RigWorld.spawn_actor(w, Vector3(0, 0, 2), PI, mat, null, RigParts.villager(), &"blade", 4102)
	pl.slot = 0
	pl.input_style = &"directional"
	await process_frame
	var out := {}
	var a := {family = &"blade", dir = &"right", heavy = false, stance = npc.stance, style = &"simple", is_player = false, shove = false, riposte = false}
	var v := float(CombatData.knob_value("combat.difficulty", npc.config.get("combat.difficulty", "normal")))
	out["wound"] = snappedf(float(CombatRules.damage(a, &"torso", true, false, v, null).amount), 0.001)
	out["hitstop"] = snappedf(npc._hitstop_for(&"hit", false), 0.0001)
	var parried := 0
	for i in 24:
		pl.vitals.hp = 1000.0
		pl.vitals.stamina = 1000.0
		pl._set_block(false, &"")
		pl._set_block(true, &"right")        # (a cut from the attacker's right comes at the player's left)
		pl._block_t = 0.0
		var push := -pl.global_transform.basis.z
		var res := pl.receive_hit({attacker = npc, attacker_id = npc.actor_id, target = pl, target_id = pl.actor_id, zone = &"torso",
			push = push, dir = push, kind = &"swing", swing = &"right", style = &"directional", family = &"blade", heavy = false,
			damage = 1.0, knock = 0.0, poise = 0.0, point = pl.global_position + Vector3(0, 1, 0), dtype = "cut"})
		if res == &"parried":
			parried += 1
		pl._riposte = 0.0
	out["assisted"] = parried
	out["defeat"] = str(DefeatRules.preview(&"bandit", {}, pl.config.get("combat.defeat_outcomes", []), 77))
	root.remove_child(w)
	w.free()
	return out


func _player_prefs(ov: Dictionary) -> Dictionary:
	var store := ClientPrefsStore.new(true)
	var wrote := JK.apply_player_prefs(store, 0, ov)
	var holder := Node3D.new()
	root.add_child(holder)
	var a := RigWorld.spawn_actor(holder, Vector3.ZERO, 0.0, RigBake.material(), null, RigParts.villager(), &"blade", 4201)
	var pc := PlayerController.new()
	a.add_child(pc)
	pc.attach(a, null, 0, {"prefs_store": store})
	var out := {"style": String(pc.combat.style), "gore": String(store.get_pref(0, "gameplay.gore")), "wrote": wrote}
	root.remove_child(holder)
	holder.free()
	return out
