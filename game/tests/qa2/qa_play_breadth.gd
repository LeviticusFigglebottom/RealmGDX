extends SceneTree
## QA, AUDIT_3's grades: every use point in town, by day, and what each choice does. New Journey ("The Open World") by
## button clicks, a night at the Flagon, then from 08:00: walk to each point the survey found (nearest first; QA_FROM /
## QA_N take a slice of the sorted list so that slices run side by side), E, read the card, click every enabled choice
## once (not the violent and the leaving ones; they have their own drivers), and write what changed in the player's
## record, the clock, the words. A choice after which nothing changed and the card says nothing new is a dead one.
##   QA_FROM=0 QA_N=20 godot --headless --path game --script res://tests/qa2/qa_play_breadth.gd
const QP := preload("res://tests/qa2/qa_play_common.gd")
const SKIP := ["leave", "close", "back", "steal", "burn", "rob", "attack", "fight", "threaten", "arrest", "march:", "decree_", "sleep", "wait_dusk", "trip_", "break", "poison", "saddle", "mount", "ride"]

var p: QP
var dead: Array = []
var acts: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func skip(id: String) -> bool:
	return SKIP.any(func(s: String) -> bool: return id.begins_with(s) or id.ends_with(s))


func said() -> String:
	var c := p.read_card()
	return "%s|%s|%s" % [String(c.get("title", "")), String(c.get("body", "")), String(c.get("notice", ""))]


func open_at(pt: Dictionary) -> bool:
	if not await p.go_to_point(pt):
		return false
	await p.press(&"interact")
	await p.frames(5)
	return p.card_open()


func _run() -> void:
	p = QP.new(self, "breadth")
	var b: Dictionary = await p.boot("sandbox")
	if not bool(b.get("ok", false)):
		quit(1)
		return
	await p.frames(30)
	p.v.session.surfaces.credit_coin(p.v.local_slot, 3000)     # not a player act: a full purse, so that prices shut nothing
	var wall := Time.get_ticks_msec()
	await p.sleep_flagon()
	await p.press(&"rest_wait")
	await p.frames(6)
	await p.click_choice(["wait_hour"])
	await p.close_all()
	await p.survey("morning")
	print("[breadth] start %s purse %d" % [p.clock(), p.purse()])
	var ids: Array = p.points.keys().filter(func(i: String) -> bool: return not i.begins_with("talk:") and String(p.points[i].kind) in ["life", "w_travel", "rehost", "side", "land", "w_lord", "needs", "caravan", "deeds_board", "home_chest", "realm_arrival"])
	ids.sort()
	var from := int(OS.get_environment("QA_FROM"))
	var n := int(OS.get_environment("QA_N")) if OS.has_environment("QA_N") else 200
	for id: String in ids.slice(from, from + n):
		if Time.get_ticks_msec() - wall > 1500000:
			print("[breadth] time is up at %s" % id)
			break
		var pt: Dictionary = p.points[id]
		var s0 := p.state()
		var t0 := p.tick()
		if not await open_at(pt):
			var d0 := p.delta(s0, p.state())
			print("[breadth] POINT %s '%s': no card (HUD '%s', modal '%s') clock %+d %s toasts %s" % [id, String(pt.prompt), p.hud_prompt(), p.modal_state(), p.tick() - t0, d0, str(p.new_toasts())])
			await p.close_all()
			continue
		var c := p.read_card()
		print("[breadth] POINT %s '%s' %s: %s -- %s" % [id, String(pt.prompt), p.clock(), String(c.title), String(c.body).replace("\n", " / ").left(260)])
		for ch: Dictionary in c.choices:
			print("      %s%s | %s | %s" % ["" if bool(ch.on) else "(off) ", String(ch.id), String(ch.text).left(90), String(ch.hint).replace("\n", " / ").left(140)])
		var clicked := 0
		for ch: Dictionary in c.choices:
			if not bool(ch.on) or skip(String(ch.id)) or clicked >= 7:
				continue
			if not p.card_open() or not (p.read_card().get("choices", []) as Array).any(func(x: Dictionary) -> bool: return String(x.id) == String(ch.id)):
				await p.close_all()
				if not await open_at(pt):
					break
			var s1 := p.state()
			var t1 := p.tick()
			var w1 := said()
			p.new_toasts()
			var got := await p.click_choice([String(ch.id)])
			if got == "":
				continue
			clicked += 1
			await p.frames(8)
			var d := p.delta(s1, p.state())
			var ts := p.new_toasts()
			var w2 := said()
			var row := "%s > %s: clock %+d; %s; toasts %s; %s" % [id, String(ch.id), p.tick() - t1, d if d != "" else "-", str(ts), ("card now: " + String(p.read_card().get("notice", "")).left(200)) if w2 != w1 and w2 != "||" else ("closed" if w2 == "||" else "same card")]
			acts.append(row)
			print("[breadth]   ACT " + row)
			if d == "" and ts.is_empty() and p.tick() - t1 == 0 and w2 == w1:
				dead.append("%s > %s '%s'" % [id, String(ch.id), String(ch.text).left(60)])
			if p.modal_state() != "card" and p.modal_state() != "":
				var vis: Array = []
				p.visible_text(p.v.hud_orchestrator, vis)
				print("      opened %s: %s" % [p.modal_state(), " / ".join(vis.slice(0, 14)).left(400)])
		await p.close_all()
	print("[breadth] DEAD CHOICES %d:" % dead.size())
	for l: String in dead:
		print("      " + l)
	print("[breadth] end %s, acts %d, notes %s" % [p.clock(), acts.size(), str(p.notes)])
	quit(0)
