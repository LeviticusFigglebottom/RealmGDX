extends "res://tests/life/test_life_inheritance.gd"
## Cloud X: a companion can fall for good (QA, 23 December: 44 blows, five times down, never dead). Every fall since the
## morning makes the next blade's blow likelier to be the last; the player is warned, reads it on the card, and a night mends it.
##   CF0 New Journey; Alden earned and asked by the player's commands
##   CF1 a light cut takes his last health: he is down, gets up by himself, and the card says so
##   CF2 the second: down again, and the player is warned once
##   CF3 quick save and quick load keep the count
##   CF4 planted fault: without the wear the third light cut only downs him, as before
##   CF5 the third light cut is the last: he is dead and it is told
##   CF6 with a night's sleep between, the same third cut only downs him
## The blows are aimed by this test (RigActor.receive_hit, as in test_life_inheritance): light cuts to the body, five
## health past nothing, which never killed anybody before. From there on it is the game's own way.
##
## Run: godot --headless --path game --script res://tests/life/test_life_companion_falls.gd


func _member() -> Dictionary:
	return ValleyWarBand.of(v).band().member(v.local_slot, CID)


func _dead() -> bool:
	return String((_cp().get_departed(v.local_slot).get(CID, {}) as Dictionary).get("status", "")) == "dead"


## One light cut that ends five past his health. True when he went down or died by it.
func _light_cut() -> bool:
	var foe := (v.combat_encounters._targets_by_id[FOE] as Dictionary).get("actor") as RigActor
	for _try in 40:
		var a := _body()
		if a == null or a.dead or a.is_down():
			break
		a.receive_hit({attacker = foe, attacker_id = foe.actor_id if foe != null else 0, target = a, target_id = a.actor_id, zone = &"torso",
			push = Vector3.FORWARD, dir = Vector3.FORWARD, kind = &"swing", swing = &"right", style = &"simple", family = &"blade", heavy = false,
			damage = a.vitals.hp + 5.0, knock = 0.2, poise = 5.0, point = a.global_position + Vector3.UP, dtype = "cut"})
		await _frames(4)
	await _frames(20)
	return _dead() or bool(_member().get("down", false))


func _up() -> bool:
	for _n in 3000:
		if not bool(_member().get("down", true)):
			return true
		await physics_frame
	return false


func _run() -> void:
	var base := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "life_companion_falls")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("CF0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j, base)
		return
	life = ValleyLife.of(v).provider("companions") as ValleyCompanionLife
	await _frames(40)
	var got := await _town("give") and await _town("join")
	_gate("CF0", got and not _member().is_empty(), "New Journey; Alden walks with the player")
	if not got:
		await _end(j, base)
		return
	var wb := ValleyWarBand.of(v)
	var hurt := func() -> int: return wb.caption_log.filter(func(l: String) -> bool: return l.contains("badly hurt")).size()

	var d1 := await _light_cut()
	var up1 := await _up()
	life.open_companion_card(v, CID)
	await _frames(2)
	var facts := "|".join(PackedStringArray(root.find_children("*", "Label", true, false).filter(func(l: Label) -> bool:
		return l.is_visible_in_tree() and l.text.contains("Went down once")).map(func(l: Label) -> String: return l.text)))
	await _card("leave")
	_gate("CF1", d1 and up1 and not _dead() and int(hurt.call()) == 0 and int(_member()["falls"]) == 1 and facts != "", "the first light cut downs him; he gets up; his card says so", facts)
	var d2 := await _light_cut()
	var up2 := await _up()
	_gate("CF2", d2 and up2 and not _dead() and int(hurt.call()) == 1, "the second downs him and the player is warned once", str(wb.caption_log.slice(-2)))

	await _save()
	await _load()
	wb = ValleyWarBand.of(v)
	_gate("CF3", int(_member().get("falls", 0)) == 2, "quick load keeps the count", str(_member().get("falls", 0)))

	var fight: Dictionary = WarBandData.fight()
	var wear: float = fight["fall_wear_overkill"]
	fight["fall_wear_overkill"] = 0.0
	await _frames(4)
	var d3 := await _light_cut()
	_gate("CF4", float(WarBandData.fight_f("fall_wear_overkill", 9.0)) == 0.0 and d3 and not _dead(), "planted fault caught: without the wear he never dies of it")
	fight["fall_wear_overkill"] = wear
	await _load()

	var slept := await _town("sleep")
	await _light_cut()
	_gate("CF6", slept and not _dead() and int(_member()["falls"]) == 1, "after a night the same cut only downs him", str(_member().get("falls", 0)))
	await _load()

	await _light_cut()
	_gate("CF5", _dead(), "the third light cut of one day is the last", str(_cp().get_departed(v.local_slot).get(CID, {})))
	await _end(j, base)
