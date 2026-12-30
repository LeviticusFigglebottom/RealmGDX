extends SceneTree
## Cloud SK magic, spec G121, met in play: three bands of toll-takers on the road from New Journey, each with a hedge-caster of
## another mind, by the player's own keys (interact, the card's "Fight them", attack, quick save, quick load). The rules and
## how often each is met: test_sk_magic_temper.gd.
## Seeded and placed, said here: the band is put ahead on the road and the encounter's number moved on to the next whose own
## draws give such a man (J.meet_caster); his fellows are taken off the field, so what comes is his; the hero is kept well
## and is set back to ten metres to wait.
##   TL0  New Journey boots
##   TL1  one casts at once: a spell begun within eight seconds, and not a word
##   TL2  one warns: ten seconds and no spell, his line on the screen; and he stays off
##   TL3  quick save and quick load: the same man, the same mind, still no spell, and he does not say it again
##   TL4  the attack key hurts him: "You were told", and then he casts
##   TL5  one refuses: his line on the screen; he comes and strikes with the staff; hurt or not, never a spell
##   TL6  planted: with a draw that asks neither nature nor law the very same band's man casts at once and says nothing
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_temper_live.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var v: LivingValley
var ce: ValleyCombatEncounters
var f: Dictionary
var c: FoeCaster
var seen := {}                       # every line the screen has shown since the last clearing
var staff_blows := 0
var keep := false


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(900.0).timeout.connect(func() -> void:
		print("FAIL watchdog: past 900 s")
		quit(2))
	process_frame.connect(_look)
	_run.call_deferred()


func _look() -> void:
	if not keep or not is_instance_valid(v) or not is_instance_valid(v.player_actor):
		return
	v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
	if v.hud != null and float(v.hud._status_toast_timer) > 0.0:
		for l: String in v.hud._status_toast_lbl.text.split("\n"):
			seen[l] = true


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _end(j: Dictionary) -> void:
	keep = false
	for a: StringName in [&"move_forward", &"sprint", &"attack"]:
		Input.parse_input_event(LJ.action_event(a, false))
	await LJ.finish(self, j)
	print("sk_magic_temper_live: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 7 else 0)


func _shown(line: String) -> bool:
	return line != "" and seen.has(line)


func _watch() -> void:
	var at: Vector3 = f["pos"]
	var d := at - v.player_actor.global_position
	v.player_ctrl.cam_yaw = atan2(d.x, d.z) + PI
	LJ.face(v, at)


## Waits (the hero watching him) until `cond`, at most `secs` of play. True when it came.
func _until(cond: Callable, secs: float) -> bool:
	var t0 := ce.sim_time
	var wall := Time.get_ticks_msec()
	while ce.sim_time - t0 < secs and Time.get_ticks_msec() - wall < 120000:
		_watch()
		if cond.call():
			return true
		await process_frame
	return false


func _off(metres: float) -> void:
	var d := v.player_actor.global_position - (f["pos"] as Vector3)
	d.y = 0.0
	LJ.stand(v, (f["pos"] as Vector3) + (d.normalized() if d.length() > 0.1 else Vector3.BACK) * metres, f["pos"])
	await J.frames(self, 2)


func _take() -> bool:
	var m := J.caster_of(v)
	f = m.f
	c = m.caster
	for i: Variant in m.ids:
		if not f.is_empty() and String(i) != String(f["id"]) and ce._targets_by_id.has(String(i)):
			ce.remove_battle_fighter(String(i))
	return c != null


func _meet(want: String, id := -1) -> int:
	seen.clear()
	staff_blows = 0
	var m := await J.meet_caster(self, v, want, 3, id)
	if not _take():
		return -1
	await _off(10.0)
	return int(m.id)


## The attack key at arm's length until a blow has hurt him. How many swings.
func _strike_him() -> int:
	var hp := float(f["hp"])
	for n in 12:
		await _off(1.4)
		_watch()
		await J.press(self, &"attack")
		if await _until(func() -> bool: return float(f["hp"]) < hp - 1.0 or not bool(f["alive"]), 1.5):
			return n + 1
	return -1


func _listen() -> void:
	ce = v.combat_encounters
	if not ce.enemy_attack_resolved.is_connected(_blow):
		ce.enemy_attack_resolved.connect(_blow)


func _blow(e: Dictionary) -> void:
	if String(e.get("source", "")) != "enemy_spell":
		staff_blows += 1


func _set_down() -> void:
	var t0 := Time.get_ticks_msec()
	while v.world.is_held(v.player_actor) and Time.get_ticks_msec() - t0 < 90000:
		await J.frames(self, 1)


func _run() -> void:
	var j: Dictionary = await J.begin(self, "sk_magic_temper")
	v = j.get("v")
	_gate("TL0", bool(j.get("ok", false)), "New Journey boots the valley", String(j.get("error", "")))
	if not bool(j.get("ok", false)):
		await _end(j)
		return
	v.enable_autosave = false
	_listen()
	keep = true

	var id := await _meet("first")
	if id < 0:
		_gate("TL1", false, "a caster among the toll-takers", "none stood there")
		await _end(j)
		return
	var t0 := ce.sim_time
	var cast := await _until(func() -> bool: return int(c.stats.begun) > 0, 8.0)
	_gate("TL1", cast and c.said.is_empty(), "one casts at once and wastes no words", "encounter %d, %s after %.1f s; temper %s" % [id, c.casting.get("id", "-"), ce.sim_time - t0, c.temper])

	id = await _meet("holds")
	var nearest := [99.0]
	var ten := await _until(func() -> bool:
		nearest[0] = minf(nearest[0], Vector2((f["pos"] as Vector3).x - v.player_actor.global_position.x, (f["pos"] as Vector3).z - v.player_actor.global_position.z).length())
		return int(c.stats.begun) > 0, 10.0)
	var line: String = c.said[0] if not c.said.is_empty() else ""
	_gate("TL2", id >= 0 and not ten and c.said.size() == 1 and _shown(line) and float(nearest[0]) > 5.0 and staff_blows == 0, "one warns, keeps off and casts nothing",
		"encounter %d: %s; on the screen %s; never nearer than %.1f m; temper %s" % [id, line, _shown(line), nearest[0], c.temper])

	var seat := int(J.caster_of(v).seat)
	var was := [str(c.temper), str(c.stances), str(c.spells)]
	await J.press(self, &"quick_save")
	await J.frames(self, 30)
	await J.press(self, &"quick_load")
	await J.frames(self, 6)
	await _set_down()
	_listen()                                         # (a load may raise the field anew)
	var back := _take()
	var after := [str(c.temper), str(c.stances), str(c.spells)] if back else []
	await _off(10.0)
	var again := await _until(func() -> bool: return int(c.stats.begun) > 0, 4.0) if back else true
	_gate("TL3", back and int(J.caster_of(v).seat) == seat and after == was and not again and c.said.is_empty(), "a save keeps the man and his mind", "seat %d -> %d, the same %s, cast %s, said %s" % [seat, J.caster_of(v).seat, after == was, again, c.said])

	seen.clear()
	var swings := await _strike_him()
	await _off(10.0)
	c.will = c.will_max
	var now := await _until(func() -> bool: return int(c.stats.loosed) > 0, 14.0)
	await J.frames(self, 30)
	line = c.said[-1] if not c.said.is_empty() else ""
	_gate("TL4", swings > 0 and now and line == FoeCaster.word("roused", "", {"name": String(f["display_name"])}) and _shown(line), "hurt, he throws what he held back",
		"%d swings, %.0f of %.0f health, %s; on the screen %s" % [swings, f["hp"], f["max_hp"], line, _shown(line)])

	id = await _refuses()
	FoeCaster.planted_blind = true
	await _meet("refuses", id)
	var blind := await _until(func() -> bool: return int(c.stats.begun) > 0, 8.0)
	FoeCaster.planted_blind = false
	_gate("TL6", blind and c.said.is_empty(), "planted: who is asked neither nature nor law casts, in the same band", "cast %s, said %s" % [blind, c.said])
	await _end(j)


## The third man: how he comes. The encounter's number.
func _refuses() -> int:
	var id := await _meet("refuses")
	await _until(func() -> bool: return staff_blows > 0, 25.0)
	var blows := staff_blows
	var line: String = c.said[0] if not c.said.is_empty() else ""
	var hit := await _strike_him()
	await _off(10.0)
	var ever := await _until(func() -> bool: return int(c.stats.begun) > 0, 8.0)
	_gate("TL5", id >= 0 and blows > 0 and hit > 0 and not ever and int(c.stats.begun) == 0 and c.said.size() == 1 and _shown(line), "one refuses, says so, and comes with the staff",
		"encounter %d: %s; on the screen %s; %d blows of the staff; hurt by the key, then a spell: %s; temper %s" % [id, line, _shown(line), blows, ever, c.temper])
	return id
