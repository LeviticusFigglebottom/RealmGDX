extends SceneTree
## The valley's four of the five repairs the playtest needs (docs/cloud/qa/AUDIT_PLAYTEST_2.md on claude/cloud-hub),
## from Title -> New Journey -> Begin Journey by clicks, then by keys and mouse buttons. Fails on trial-s4b b0ed02156.
##   PT0  the control: before any load, Esc leaves a talk and the pause menu stays away
##   PT1  after F5 and F9 the same: Esc leaves the talk, the pause menu never comes up over it, and he can walk
##   PT4  the interact key does nothing where the HUD says nothing: 4 m before the Flagon's door neither the clock nor
##        the purse moves, and the road's first step is still to do
##   PT3  the bout with Ser Aldric is over when the hero is down: he gets up and is let be for 20 s
##   PT5  an outlaw's weapon that falls is his: the notice does not say "You let ... fall"
## godot --headless --path game --script res://tests/qa/pt2/test_playtest2_valley.gd      (about 4 min)

const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT
var _p := 0
var _f := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _open_talk() -> bool:
	for _t in 8:
		var best := Vector3.INF
		var me := p.v.player_actor.global_position
		for k: String in p.v.ai_director.residents.by_key:
			var ag: Variant = p.v.ai_director.residents.by_key[k]
			if int(ag.phase) == 0 and (best == Vector3.INF or me.distance_to(ag.pos) < me.distance_to(best)):
				best = ag.pos
		if best == Vector3.INF:
			return false
		await p.go(best, 1.3)
		p.look_at(best)
		await p.idle(0.4)
		if p.hud_prompt().contains("Talk to"):
			await p.key("E")
			await p.idle(1.2)
			if ValleyTalk.of(p.v).is_open():
				return true
	return false


## Esc up to three times (the first may only finish the line she is saying). {shut, presses, pause}
func _esc_out() -> Dictionary:
	var pause := false
	for i in 3:
		await p.key("ESC")
		await p.idle(0.9)
		pause = pause or p.v.pause_menu.visible
		if not ValleyTalk.of(p.v).is_open() and not p.v._is_any_modal_open():
			return {"shut": true, "presses": i + 1, "pause": pause}
	return {"shut": false, "presses": 3, "pause": pause}


func _talk_row(id: String, when: String) -> void:
	var opened := await _open_talk()
	var r := await _esc_out()
	var from := p.v.player_actor.global_position
	var walked := 0.0
	for d: Vector3 in [Vector3(4, 0, 0), Vector3(-4, 0, 0), Vector3(0, 0, 4)]:
		await p.walk_keys(from + d, 0.8, 2.5)
		walked = maxf(walked, from.distance_to(p.v.player_actor.global_position))
	_ok(id, opened and bool(r.shut) and not bool(r.pause) and walked > 0.5, "%s: a talk opened %s, Esc left it %s after %d, the pause menu came up %s, he walks %.1f m" % [when, str(opened), str(r.shut), r.presses, str(r.pause), walked])
	if not bool(r.shut):                      # so that the rows after this one can be judged
		if p.v.pause_menu.visible:
			await p.key("ESC")
			await p.idle(0.6)
		for b: Button in root.find_children("*", "Button", true, false):
			if b.is_visible_in_tree() and b.text.containsn("farewell"):
				b.pressed.emit()
				break
		await p.idle(1.5)


func _run() -> void:
	p = PT.new(self, "playtest2")
	if not await p.boot_clicks("", 11):
		_ok("BOOT", false, "New Journey brings the valley")
		quit(1)
		return
	# PT4, while it is evening and the road's first step is open.
	var e := FlagonDoor.of(p.v).entry()
	var at := (e["door"] as Vector3) + (e["out_dir"] as Vector3) * 5.0
	var words := "?"
	for i in 16:                              # a passer-by's "Talk to" is not the door's: wait or step aside for a silent spot
		var side := Vector3((e["out_dir"] as Vector3).z, 0, -(e["out_dir"] as Vector3).x) * float([0, 1, -1, 2][i % 4])
		await p.go((e["door"] as Vector3) + (e["out_dir"] as Vector3) * (3.8 + 0.3 * float(i % 5)) + side, 0.3)
		await p.idle(1.0)
		words = p.hud_prompt()
		if words == "" or words.containsn("rest") or words.containsn("flagon"):
			break
	var t0 := p.tick()
	var c0 := p.purse()
	if words == "":
		await p.key("E")
		await p.idle(2.0)
	# Silent: the key must be silent too. Or the door's own words stand there now: then the key may do what they say.
	var tried := words == "" or words.containsn("rest") or words.containsn("flagon")
	_ok("PT4", tried and p.tick() - t0 < 30 and p.purse() == c0, "%.1f m from the Flagon's door the HUD says '%s'; E moved the clock %d min and the purse %+d" % [p.v.player_actor.global_position.distance_to(e["door"]), words, p.tick() - t0, p.purse() - c0])
	await p.close_all()
	await _talk_row("PT0", "before any load")
	var said: String = await p.save_key()
	var back: String = await p.load_key()
	await p.idle(2.0)
	_ok("LOAD", said.contains("saved") and back.contains("restored"), "F5 %s, F9 %s" % [said, back])
	await _talk_row("PT1", "after F9")
	# PT5: an outlaw brought to his last breath (the test's doing), struck down by the hero's own sword.
	var ce: ValleyCombatEncounters = p.v.combat_encounters
	var id := "bandit_skirmisher"
	var t: Dictionary = ce._targets_by_id[id]
	await p.teleport((t["pos"] as Vector3) + Vector3(1.4, 0, 0))
	var n0 := p.toasts.size()
	var t1 := Time.get_ticks_msec()
	while bool(t.get("alive", false)) and Time.get_ticks_msec() - t1 < 40000:
		p.v.player_actor.vitals.hp = p.v.player_actor.vitals.max_hp
		t["hp"] = minf(float(t["hp"]), 1.0)
		t["blocking"] = false
		var to: Vector3 = t["pos"]
		if p.v.player_actor.global_position.distance_to(to) > 1.8:
			await p.walk_keys(to, 1.4, 1.5)
		p.look_at(to)
		await p.click_left(3)
		await p.idle(0.5)
	await p.idle(1.5)
	var fell := p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text))
	_ok("PT5", not bool(t.get("alive", true)) and not fell.any(func(s: String) -> bool: return s.begins_with("You let ")), "the outlaw is dead %s; the notices: %s" % [str(not bool(t.get("alive", true))), str(fell)])
	# PT3: by day, in the yard, with the hero at his last breath (the test's doing) and Ser Aldric's own blow.
	await p.teleport(Vector3(20, 0, 12))
	var asked := ""
	for day in 3:                            # he keeps daylight hours: when he is not in the yard, the next morning
		var t2 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t2 < 45000:
			var al: Dictionary = ce.get_target_status("duelist_ser_aldric")
			var hour := float(p.v.atmosphere_rig.get_hour())
			if hour > 7.2 and hour < 16.0 and bool((ce._targets_by_id["duelist_ser_aldric"] as Dictionary).get("present", true)):
				await p.teleport((al["pos"] as Vector3) + Vector3(1.6, 0, 0))
				p.look_at(ce.get_target_status("duelist_ser_aldric")["pos"])
				await p.idle(0.8)
				asked = p.hud_prompt()
				if asked.contains("Spar with"):
					break
			await p.idle(1.0)
		if asked.contains("Spar with"):
			break
		ValleyOrientation.sleep_until_morning(p.v)
	await p.key("E")
	await p.idle(0.3)
	var began := bool((ce._targets_by_id["duelist_ser_aldric"] as Dictionary).get("spar_active", false))
	p.v.player_actor.vitals.hp = 5.0
	var t3 := Time.get_ticks_msec()
	while not p.v.player_actor.is_down() and Time.get_ticks_msec() - t3 < 30000:
		await p.idle(0.05)
	var downed := p.v.player_actor.is_down()
	t3 = Time.get_ticks_msec()
	while p.v.player_actor.is_down() and Time.get_ticks_msec() - t3 < 8000:
		await p.idle(0.1)
	var up := p.v.player_actor.hp
	var least := up
	var again := 0
	t3 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t3 < 20000:
		await p.idle(0.1)
		again += int(p.v.player_actor.is_down())
		least = minf(least, p.v.player_actor.hp)
	_ok("PT3", asked.contains("Spar with") and began and downed and again == 0 and least >= up - 0.5, "the bout began %s ('%s'), he went down %s, got up with %.0f; in 20 s of standing still his health fell to %.0f, down again %s" % [str(began), asked, str(downed), up, least, str(again > 0)])
	_ok("ERR", p.trap.count == 0, "script errors %d %s" % [p.trap.count, str(p.trap.lines.slice(0, 3))])
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	await p.finish()
	quit(1 if _f > 0 else 0)
