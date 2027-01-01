extends SceneTree
## QA: the ways to begin beside "A Guided Beginning", on the playtest's line: each picked by its card in New Journey, seed 1, then
## the first evening and the next morning by keys. way=sandbox|ruler|servant|trade|war. What is he told, what has he, what can he do,
## who speaks to his place in life? Eyes: every text that is on the screen, once each.
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT
var seen := {}
var way := "sandbox"


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func look(what: String, cap := 1100) -> void:
	var out: Array = []
	for c: Node in root.find_children("*", "Control", true, false):
		if not (c as Control).is_visible_in_tree():
			continue
		var t := ""
		if c is Label or c is Button:
			t = String(c.get("text"))
		elif c is RichTextLabel:
			t = (c as RichTextLabel).get_parsed_text()
		t = t.strip_edges().replace("\n", " ")
		if t.length() > 2 and not seen.has(t):
			seen[t] = true
			out.append(t)
	print("[start] %s | %s | %s" % [p.clock_str() if p.v != null else "title", what, " | ".join(out).left(cap)])


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("way="):
			way = s.trim_prefix("way=")
	p = PT.new(self, "start_" + way)
	if not await p.boot_clicks(way, 1):
		quit(1)
		return
	print("[start] === %s: %s" % [way, str(p.boot_info)])
	await p.idle(3.0)
	look("on arrival")
	print("[start] body %s | items %s | needs %s" % [JSON.stringify(p.body_state()), JSON.stringify(p.items()), p.needs()])
	for k: String in ["J", "K", "O", "U", "P", "I", "BACKSLASH", "SEMICOLON"]:
		await p.key(k)
		await p.idle(0.7)
		look("page %s" % k, 900)
		await p.close_all()
		await p.idle(0.2)
	await folk(4)
	for at: Array in [["board", ValleyDeeds.NOTICE_BOARD_POS], ["map table", Vector3(-31.5, 0, -23.7)]]:
		await p.go(at[1], 1.4)
		await p.key("E")
		await p.idle(0.8)
		look("E at the %s (HUD was '%s')" % [at[0], p.hud_prompt()], 900)
		await p.close_all()
	var c0 := p.purse()
	ValleyOrientation.sleep_until_morning(p.v)            # HARNESS: the night
	await p.idle(3.0)
	look("the morning after (purse %d -> %d)" % [c0, p.purse()])
	while p.v.atmosphere_rig.get_hour() < 8.6:
		await p.idle(1.5)
	await folk(5)
	for o: Dictionary in p.v._deeds_presenter().observers():
		if ValleyPeople.stall_keeper_near(p.v.session.deeds.ensure(), [o], o.pos, 1.0) == 0:
			continue
		await p.go(o.pos, 1.8)
		if p.hud_prompt().containsn("trade"):
			await p.key("E")
			await p.idle(0.6)
			await p.press_card("wares")
			await p.idle(1.0)
			look("the stall's wares", 900)
			await p.close_all()
			break
	print("[start] F5 %s" % await p.save_key())
	print("[start] F9 %s" % await p.load_key())
	await p.idle(2.0)
	print("[start] after F9: %s" % JSON.stringify(p.body_state()))
	await p.key("K")
	await p.idle(0.7)
	look("page K after F9 (only what is new)", 400)
	await p.close_all()
	print("[start] notices %s" % str(p.toasts.map(func(x: Dictionary) -> String: return String(x.text))).left(1500))
	print("[start] errors %d %s" % [p.trap.count, str(p.trap.lines)])
	quit(0)


## The nearest people, talked to by E; the first three things he can say to each.
func folk(n: int) -> void:
	var done := {}
	for _k in n:
		var best := {}
		var bd := 90.0
		for o: Dictionary in p.v._deeds_presenter().observers():
			var d := p.v.player_actor.global_position.distance_to(o.pos)
			if not done.has(int(o.id)) and d < bd:
				bd = d
				best = o
		if best.is_empty():
			return
		done[int(best.id)] = true
		await p.go(best.pos, 1.6)
		p.look_at(best.pos)
		await p.idle(0.3)
		var hud := p.hud_prompt()
		if not hud.containsn("talk"):
			continue
		await p.key("E")
		await p.idle(1.2)
		look("'%s'" % hud, 500)
		for _s in 3:
			var said := false
			for b: Button in root.find_children("*", "Button", true, false):
				var t := b.text.strip_edges()
				if b.is_visible_in_tree() and not b.disabled and t != "" and not seen.has("said:" + t) and not ["farewell", "leave", "close", "threat", "attack"].any(func(w: String) -> bool: return t.containsn(w)):
					seen["said:" + t] = true
					b.pressed.emit()
					said = true
					await p.idle(0.9)
					look("   he says '%s'" % t.left(70), 420)
					break
			if not said:
				break
		await p.close_all()
