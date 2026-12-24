extends SceneTree
## QA: the first evening of a newcomer, the same steps in every world: what is on the screen on arrival, the journal and
## the map, the notice board, every open stall's prices, a word with six people (three questions each), a walk out by
## the east and the west road after dusk, the night at the Flagon, the board again. Every line he can read is printed
## as "SEEN|phase|text", so that two worlds can be laid side by side (tools: sort and comm).
##   ... --script res://tests/qa/qa_play_evening.gd -- preset=dark_age
const QP := preload("res://tests/qa/qa_play_lib.gd")
var p: QP
var phase := ""
var seen := {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func put(t: String) -> void:
	t = t.strip_edges().replace("\n", " ")
	if t.length() < 2 or seen.has(phase + t):
		return
	seen[phase + t] = true
	print("SEEN|%s|%s" % [phase, t])


## Every word drawn now (labels, texts, buttons).
func look() -> void:
	for n: Node in root.find_children("*", "Control", true, false):
		if not (n as Control).is_visible_in_tree():
			continue
		if n is Label:
			put((n as Label).text)
		elif n is RichTextLabel:
			put((n as RichTextLabel).get_parsed_text())
		elif n is Button:
			put("[" + (n as Button).text + "]")


func page(k: String, name: String) -> void:
	phase = name
	await p.key(k)
	await p.idle(1.0)
	look()
	await p.close_all()


func board() -> void:
	await p.go(Vector3(ValleyDeeds.NOTICE_BOARD_POS.x, 0, ValleyDeeds.NOTICE_BOARD_POS.z), 1.6)
	await p.key("E")
	await p.idle(1.0)
	look()
	await p.close_all()


func talk(n: int) -> void:
	var done := {}
	var t0 := Time.get_ticks_msec()
	while done.size() < n and Time.get_ticks_msec() - t0 < 150000:
		var best := ""
		var at := Vector3.INF
		var by: Dictionary = p.v.ai_director.residents.by_key
		for k: String in by:
			if done.has(k) or int(by[k].phase) != 0:
				continue
			if at == Vector3.INF or p.v.player_actor.global_position.distance_to(by[k].pos) < p.v.player_actor.global_position.distance_to(at):
				best = k
				at = by[k].pos
		if best == "":
			return
		done[best] = true
		await p.go(at, 1.4)
		p.look_at(by[best].pos)
		await p.frames(8)
		if not p.hud_prompt().containsn("talk"):
			print("  (no word with %s: HUD '%s')" % [best, p.hud_prompt()])
			continue
		await p.key("E")
		await p.idle(1.5)
		phase = "talk " + best
		look()
		for q: String in ["1", "2", "3"]:
			await p.key(q)
			await p.idle(1.5)
			look()
		await p.close_all()


func _run() -> void:
	p = QP.new(self, "evening")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	p.stop_on_prompt = false
	phase = "arrival"
	await p.idle(6.0)
	look()
	print("NUM|start|%s purse %d, foes in sight %d, sky hour %.1f" % [p.clock_str(), p.purse(), p.foes().size(), p.v.atmosphere_rig.get_hour()])
	await page("J", "journal")
	await page("M", "map")
	phase = "board, first evening"
	await board()
	phase = "stalls"
	for o: Dictionary in p.v._deeds_presenter().observers():
		if ValleyPeople.stall_keeper_near(p.v.session.deeds.ensure(), [o], o.pos, 1.0) == 0:
			continue
		await p.go(o.pos, 1.8)
		if p.hud_prompt().containsn("trade"):
			await p.key("E")
			await p.idle(0.8)
			look()
			await p.close_all()
	await talk(6)
	var hp := p.v.player_actor.hp
	for road: Array in [["east road at dusk", Vector3(150, 0, -15)], ["west road at dusk", Vector3(-150, 0, 30)]]:
		phase = road[0]
		var via := await p.go(road[1], 6.0)
		look()
		await p.idle(8.0)
		look()
		var near := p.nearest_foe(60.0)
		print("NUM|%s|%s, by %s, hp %.0f -> %.0f, nearest foe %s, foes known %d" % [phase, p.clock_str(), via, hp, p.v.player_actor.hp, str(near.get("name", "none")), p.foes().size()])
		hp = p.v.player_actor.hp
	phase = "the night"
	await p.sleep_flagon("(first night)")
	if p.v.atmosphere_rig.get_hour() > 12.0:
		await p.sleep_flagon("(second try)")
	look()
	phase = "board, first morning"
	await board()
	phase = "notices"
	for t: Dictionary in p.toasts:
		put(String(t.text))
	print("NUM|end|%s purse %d hp %.0f, notices %d, markers %s, quests %s" % [p.clock_str(), p.purse(), p.v.player_actor.hp, p.toasts.size(), str(p.markers()), str(p.quests())])
	print("errors %d %s" % [p.trap.count, str(p.trap.lines).left(600)])
	quit(0)
