extends "res://tests/qa/pt10/pu_base.gd"
## QA AUDIT_10, point 2: what sends him out, followed blind. The free hour (no guided road): he reads the goal line, walks where the
## compass points by the roads, asks what the goal line tells him to ask, takes what is offered, and goes on until the matter is
## closed or he has had N real minutes; then home. Knows nothing of the matter: only the goal line, the compass and the buttons.
## seed=N mins=N preset=<id> hour=N want=<word> (the button he would rather press where he may choose)
var mins := 35.0
var hour0 := -1.0
var want := ""                       # several words by |
var take := ""
var t0 := 0
var asked := {}
var used := {}
var last_g := ""


func out(t: String) -> void:
	print("[vill] %4d s | %s | %s | hp %d purse %d | goal '%s' | %s" % [(Time.get_ticks_msec() - t0) / 1000, p.clock_str(), p.place(), roundi(p.v.player_actor.hp), p.purse(), p.goal(), t])


func over() -> bool:
	return Time.get_ticks_msec() - t0 > int(mins * 60000.0)


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("mins="):
			mins = float(s.trim_prefix("mins="))
		elif s.begins_with("hour="):
			hour0 = float(s.trim_prefix("hour="))
		elif s.begins_with("take="):
			take = s.trim_prefix("take=").to_lower()
		elif s.begins_with("want="):
			want = s.trim_prefix("want=")
	p = PT.new(self, "village")
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	await p.idle(3.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	if hour0 >= 0.0:
		ValleyOrientation.pass_minutes(p.v, int(fposmod(hour0 - float(p.v.atmosphere_rig.get_hour()), 24.0) * 60.0))      # HARNESS
		await p.idle(2.0)
	t0 = Time.get_ticks_msec()
	var start := p.v.player_actor.global_position
	var b := ValleyDeeds.NOTICE_BOARD_POS
	await p.go(Vector3(b.x, 0, b.z), 1.6)
	await p.key("E")
	await p.idle(1.2)
	out("THE BOARD: %s" % " | ".join(on_screen()).left(2500))
	for bt: Button in root.find_children("*", "Button", true, false) if take != "" else []:      # take=<word>: the notice he takes up
		if bt.is_visible_in_tree() and not bt.disabled and bt.text.to_lower().contains(take):
			out("takes '%s'" % bt.text)
			bt.pressed.emit()
			await p.idle(1.2)
			break
	await p.close_all()
	var idle_n := 0
	var g_was := ""
	var same := 0
	while not over() and idle_n < 14:
		if p.v.player_actor.is_down():
			out("DOWN: %s" % " | ".join(on_screen()).left(400))
			await p.idle(12.0)
			await p.close_all()
		if p.v._in_dungeon:
			out("he is BELOW; comes up again")
			await p.dungeon_round(true)
		var h := float(p.v.atmosphere_rig.get_hour())
		if h > 21.0 or h < 6.5:                        # he waits for the day
			await p.key("N")
			await p.idle(0.8)
			await p.press_card(PT.choose(p.card_ids(), ["wait_dawn", "wait_hour"], ["leave", "close"]))
			await p.idle(2.0)
			await p.close_all()
			continue
		var g := p.goal()
		same = same + 1 if g == g_was else 0
		if g != g_was and g != "":
			out("NEW GOAL, compass %s" % str(goal_at()))
		g_was = g if g != "" else g_was
		last_g = g_was
		var at := goal_at()
		var d := INF if at == Vector3.INF else Vector2(at.x - p.v.player_actor.global_position.x, at.z - p.v.player_actor.global_position.z).length()
		if at != Vector3.INF and d > 4.0 and int(used.get(g, 0)) < 3:
			used[g] = int(used.get(g, 0)) + 1
			var left := await travel(at, 1.8, 500.0)
			out("follows the compass: %.1f m short" % left)
			await act()
			continue
		if at != Vector3.INF and same < 3:
			await act()
			continue
		# "Ask anybody": the nearest not yet asked
		var best := {}
		var bd := 60.0
		for o: Dictionary in folk_all():
			var dd := p.v.player_actor.global_position.distance_to(o.pos)
			if not asked.has(str(o.id)) and dd < bd:
				bd = dd
				best = o
		if best.is_empty():
			idle_n += 1
			await p.key("N")
			await p.idle(0.8)
			await p.press_card(PT.choose(p.card_ids(), ["wait_hour"], ["leave", "close"]))
			await p.idle(2.0)
			await p.close_all()
			out("nobody left to ask and nowhere to go: waits an hour (%d)" % idle_n)
			continue
		asked[str(best.id)] = true
		for _t in 3:
			var q := where_now(str(best.id))
			if q == Vector3.INF:
				break
			await p.go(q, 1.5, true)
			q = where_now(str(best.id))
			if q != Vector3.INF and p.v.player_actor.global_position.distance_to(q) < 2.4:
				p.look_at(q)
				break
		await p.idle(0.4)
		await act()
	var hf := p.v.player_actor.global_position
	out("GOES HOME, %d m" % roundi(hf.distance_to(start)))
	var left2 := await travel(start, 8.0, 700.0)
	out("home, %.0f m short: %s" % [left2, " | ".join(on_screen()).left(500)])
	await p.key("J")
	await p.idle(1.0)
	out("journal: %s" % " | ".join(on_screen()).left(1500))
	await p.close_all()
	print("[vill] saves: %s" % (await p.save_key()))
	print("[vill] stops %s" % JSON.stringify(way_stops).left(3000))
	print("[vill] goals %s" % JSON.stringify(p.goal_log).left(4000))
	print("[vill] notices %s" % JSON.stringify(p.toasts).left(8000))
	print("[vill] errors %d %s" % [p.trap.count, str(p.trap.lines).left(1500)])
	quit(0)


const NO := ["farewell", "leave", "close", "threat", "attack", "steal", "bribe", "charm", "court", "rob", "small talk", "weather", "yourself", "tell me about someone", "back", "never mind", "not now", "later", "something else", "rumour", "handcart (", "sell", "cut", "lift", "journey", "title"]


## E on what is before him; reads all; presses what the goal is about, up to six times.
func act() -> void:
	var g_now := p.goal() if p.goal() != "" else last_g      # (the goal line hides behind an open card)
	var pr := p.hud_prompt()
	if pr == "":
		for q in 8:
			p.look_at(p.v.player_actor.global_position + Vector3(sin(q * TAU / 8.0), 0, cos(q * TAU / 8.0)) * 3.0)
			await p.idle(0.2)
			pr = p.hud_prompt()
			if pr != "":
				break
	if pr == "":
		out("nothing to press here")
		return
	await p.key("E")
	await p.idle(1.2)
	out("E on '%s': %s" % [pr, " | ".join(on_screen()).left(1300)])
	var key_words := []
	for w: String in g_now.to_lower().replace(":", "").replace(",", "").replace(".", "").split(" "):
		if w.length() > 4 and not w in ["there", "ask", "anybody", "everybody's", "south", "north", "nearest", "place"]:
			key_words.append(w)
	var done := {}
	var matter := false                     # he has asked what he came to ask, and may now answer
	for _k in 7:
		var pick: Button = null
		var score := 0
		for bt: Button in root.find_children("*", "Button", true, false):
			var low := bt.text.to_lower()
			if low == "" and bt.has_meta(&"choice_id"):
				low = String(bt.get_meta(&"choice_id"))
			if not bt.is_visible_in_tree() or bt.disabled or low.length() < 4 or done.has(low) or (not wanted(low) and NO.any(func(x: String) -> bool: return low.contains(x))):
				continue
			var sc := 0
			if wanted(low):
				sc += 9
			for kw: String in key_words:
				if low.contains(kw):
					sc += 3
			var bare := low.trim_prefix(low.get_slice(" ", 0)).strip_edges() if low.left(1).is_valid_int() else low
			if bare.begins_with("ask about") and sc == 0:
				continue                                  # one matter at a time: he asks only what the goal line speaks of
			if matter and not bare.begins_with("ask") and not bare.ends_with("?") and (bare.ends_with(".") or bare.ends_with("coppers)")):
				sc += 6                                   # a sentence of his own: he has come to say it
			for kw2: String in ["i'll", "i will", "yes", "take", "help", "tell them", "give", "offer", "say"]:
				if low.contains(kw2):
					sc += 2
			if sc > score:
				score = sc
				pick = bt
		if pick == null:
			break
		var tx := pick.text
		done[tx.to_lower()] = true
		matter = matter or tx.to_lower().contains("ask about")
		var n := p.toasts.size()
		pick.pressed.emit()
		await p.idle(1.2)
		out("  presses '%s': %s || told %s" % [tx, " | ".join(on_screen()).left(1100), str(p.toasts.slice(n).map(func(x: Dictionary) -> String: return String(x.text)))])
	await p.close_all()
	await p.idle(0.5)


func wanted(low: String) -> bool:
	return want != "" and Array(want.split("|")).any(func(w: String) -> bool: return low.contains(w))
