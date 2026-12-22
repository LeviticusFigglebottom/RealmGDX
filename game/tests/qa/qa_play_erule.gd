extends SceneTree
## QA play 2, round 3 (AUDIT_2), item 3: E does what the HUD's words say (Z fix-e-rule, N fix-barrel-dog merged).
## New Journey -> "The Open World" by button clicks. Then:
##   A. the two round-1 cases, retested by keys: (1) the performer's barrel by the Flagon: wherever the HUD names the
##      barrel, E (round 1: a room and 13 h of sleep); (2) adopt the stray hound, then arrive at Nell Barrow from
##      several sides and press E the moment the HUD says "Talk to Nell Barrow" (round 1: the dog's card opened).
##   B. a grid over the town (5 m, the survey's way of standing the body: a map, NOT a player act) at two hours of
##      the day: at every spot, the HUD's words are read and E is pressed as a real key event. Counted: spots where E
##      acted with no words (silent acts) and, where words were shown, what opened (logged for the word/act check).
##   godot --headless --path game --script res://tests/qa/qa_play_erule.gd
const QP := preload("res://tests/qa/qa_play_common.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var p: QP
var results := {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


## A crude word/act check: does what opened carry a word of the HUD's words? (logged; read by hand in the report)
static func agrees(said: String, r: Dictionary) -> String:
	var s := said.to_lower()
	var opened := (String(r.card) + " " + String(r.screen) + " " + String(r.modal)).to_lower()
	if s.contains("rest at the tavern") or s.contains("bed") or s.contains("room"):
		return "yes" if int(r.clock) >= 60 or opened.contains("room") or opened.contains("bed") else "CHECK"
	if s.contains("talk to"):
		var who := s.get_slice("talk to ", 1).strip_edges()
		return "yes" if String(r.modal).contains("talk") or opened.contains(who.get_slice(" ", 0)) else "CHECK"
	for w: String in s.replace("[e]", "").replace("[@interact]", "").split(" ", false):
		if w.length() >= 5 and opened.contains(w.trim_suffix("'s").trim_suffix(".")):
			return "yes"
	return "CHECK" if bool(r.acted) else "nothing happened"


func _barrel() -> void:
	var spots: Array = [Vector3(-20, 0, -15), Vector3(-18, 0, -14), Vector3(-19, 0, -16), Vector3(-21, 0, -14), Vector3(-17, 0, -15), Vector3(-20, 0, -13), Vector3(-19.7, 0, -13.2), Vector3(-18.4, 0, -14.1)]
	var tried := 0
	var bad := 0
	for s: Vector3 in spots:
		await p.run_to(s, 0.3)
		await p.frames(4)
		var said := p.hud_prompt()
		if not said.containsn("barrel"):
			p.log_row("barrel spot (%.1f,%.1f)" % [s.x, s.z], said, "look", "no barrel words here")
			continue
		tried += 1
		var r := await p.e_probe("barrel (%.1f,%.1f)" % [s.x, s.z])
		if int(r.clock) >= 60 and not String(r.card).containsn("barrel"):
			bad += 1
		await p.close_all()
	results["barrel"] = {"tried": tried, "slept_or_other": bad}
	p.log_row("barrel", "", "summary", "E under the barrel's words %d times; slept or other act %d" % [tried, bad])


func _hound_and_nell() -> void:
	# The stray hound by keys: step round its spot until the HUD names it.
	var said := await p.find_prompt(Vector3(-13, 0, -16), 2.0, "hound", 2)
	if said == "":
		said = await p.find_prompt(Vector3(-13, 0, -16), 4.0, "hound", 1)
	if said == "":
		p.log_row("stray hound", p.hud_prompt(), "look", "NOT FOUND near (-13,-16)")
	else:
		var r := await p.e_probe("stray hound")
		await p.click_choice(["adopt", "take", "home"])
		p.log_row("stray hound", "", "click adopt", "toasts %s" % str(p.new_toasts()))
		await p.close_all()
	var nell := p.find(["talk:children_0"])
	if nell.is_empty():
		nell = p.find(["nell barrow"])
	if nell.is_empty():
		p.log_row("Nell Barrow", "", "look", "NOT FOUND in the survey")
		results["nell"] = {"tried": 0}
		return
	var at: Vector3 = (nell[0] as Dictionary).at
	var tried := 0
	var dog := 0
	var talk := 0
	for k in 8:
		var a := TAU * float(k) / 8.0
		var from := at + Vector3(sin(a), 0.0, cos(a)) * 7.0
		await p.run_to(from)
		# walk in by keys; press E the first frame the HUD names Nell
		Input.action_press(&"move_forward")
		var hit := ""
		for f in 240:
			var here := p.v.player_actor.global_position
			var nat: Vector3 = at
			var tn := p.v.interact_target()
			if String(tn.get("id", "")) == "talk:children_0":
				nat = tn.get("pos", at)
			var dv := Vector2(nat.x - here.x, nat.z - here.z)
			if p.v.player_ctrl != null:
				p.v.player_ctrl.cam_yaw = atan2(-dv.x, -dv.y)
			LJ.face(p.v, nat)
			await physics_frame
			if p.hud_prompt().containsn("Nell"):
				hit = p.hud_prompt()
				break
		Input.action_release(&"move_forward")
		if hit == "":
			p.log_row("Nell from side %d" % k, p.hud_prompt(), "walk in", "the HUD never named Nell")
			continue
		tried += 1
		var r := await p.e_probe("Nell from side %d" % k)
		if String(r.card).containsn("Patch") or String(r.screen).containsn("Patch") or String(r.card).containsn("hound"):
			dog += 1
		elif String(r.modal).contains("talk"):
			talk += 1
		await p.close_all()
	results["nell"] = {"tried": tried, "dog_card": dog, "talk": talk}
	p.log_row("Nell", "", "summary", "E under 'Talk to Nell' %d times: talk %d, the dog's card %d" % [tried, talk, dog])


func _grid(label: String) -> void:
	var b := Rect2(-90.0, -90.0, 180.0, 175.0)
	var silent := {}
	var silent_eg := {}
	var worded := 0
	var checks: Array = []
	var nothing_under_words := 0
	var n := 0
	var x := b.position.x
	while x <= b.end.x:
		var z := b.position.y
		while z <= b.end.y:
			LJ.stand(p.v, Vector3(x, 0.0, z))
			p.v.player_actor.face_yaw = 0.0
			await p.frames(3)
			n += 1
			var said := p.hud_prompt()
			if said.containsn("Descend into") or said.containsn("Rest at the Tavern") or said.containsn("Work at the Smithy"):
				worded += 1       # not pressed: the barrow would take the body out of town, the rest and the shift
				z += 5.0          # move the clock hours (each was pressed in its own test: sleep_flagon, the trader's shift)
				continue
			var t0 := p.tick()
			var pu := p.purse()
			var ts := int(p.v.hud.toasts_shown)
			Input.parse_input_event(LJ.action_event(&"interact", true))
			await p.frames(2)
			Input.parse_input_event(LJ.action_event(&"interact", false))
			await p.frames(4)
			var c := p.read_card()
			var ms := p.modal_state()
			var r := {"said": said, "clock": p.tick() - t0, "modal": ms, "card": String(c.get("title", "")), "toasts": int(p.v.hud.toasts_shown) - ts,
				"delta": ("purse %+d" % (p.purse() - pu)) if p.purse() != pu else "", "screen": ""}
			r["acted"] = int(r.clock) >= 20 or ms != "" or int(r.toasts) > 0 or String(r.delta) != ""
			if ms != "" and c.is_empty():
				var vis: Array = []
				p.visible_text(p.v.hud_orchestrator, vis)
				r["screen"] = " / ".join(vis.slice(0, 4)).left(120)
			if said == "" and bool(r.acted):
				var what := "%s%s%s" % [String(r.card) if String(r.card) != "" else ms, (" clock+%d" % int(r.clock)) if int(r.clock) >= 20 else "", (" toast") if int(r.toasts) > 0 else ""]
				var key := what.left(60) if (ms != "" or int(r.clock) >= 20 or String(r.delta) != "") else "toast only (may be an ambient notice)"

				silent[key] = int(silent.get(key, 0)) + 1
				if not silent_eg.has(key):
					silent_eg[key] = "(%.1f,%.1f)" % [x, z]
					print("[erule]   SILENT ACT at (%.1f,%.1f): %s %s %s" % [x, z, str(r), String(c.get("body", "")).left(100), ("last toast: " + p.new_toasts().back()) if int(r.toasts) > 0 and not p.new_toasts().is_empty() else ""])
			elif said != "":
				worded += 1
				var ag := agrees(said, r)
				if ag == "nothing happened":
					nothing_under_words += 1
				if ag != "yes" and checks.size() < 40:
					checks.append("(%.1f,%.1f) '%s' -> %s" % [x, z, said, str(r)])
			await p.close_all()
			p.new_toasts()
			z += 5.0
		x += 5.0
	var res := {"spots": n, "silent": silent, "silent_eg": silent_eg, "worded": worded, "nothing_under_words": nothing_under_words, "to_check": checks}
	results[label] = res
	print("[erule] GRID %s %s" % [label, JSON.stringify(res)])


func _run() -> void:
	p = QP.new(self, "erule")
	var b: Dictionary = await p.boot("sandbox")
	if not bool(b.get("ok", false)):
		print("BOOT FAILED " + str(b))
		quit(1)
		return
	await p.frames(30)
	await p.survey("arrival")
	await _barrel()
	await _hound_and_nell()
	await _grid("evening")
	await p.sleep_flagon()
	await p.wait_until_hour(9.0, 200.0)
	p.points.clear()
	await p.survey("morning")
	await _barrel()
	await _grid("morning")
	await p.finish({"results": results})
	quit(0)
