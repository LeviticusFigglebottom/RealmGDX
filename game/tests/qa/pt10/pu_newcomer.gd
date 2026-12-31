extends "res://tests/qa/pt10/pu_base.gd"
## QA AUDIT_9, the lead's order of 24 December 23:04 ET, point 1: three evenings and mornings from New Journey by a player who reads
## what he is told and does nothing else. The guided road by goal and compass (pq_day), then on by whatever the goal line, the board,
## the journal, the map and the people say. Every sentence is kept; those that speak of a way out of Belorgard, of another place by
## name or of the country are printed at once with the hour. seed=N preset=<id> way=<experience> days=N talks=0
const OUT_WORDS := ["hamlet", "village", "next town", "waystone", "the country", "open country", "beyond", "highroad", "by the road", "a day's", "half a day", "on foot", "miles", "league", "ride out", "saddle", "road to", "up the road", "down the road"]
var days := 3
var way := ""
var heard := {}
var places: Array = []           # the names of the other settlements of the country
var hints := {}
var asked_of := {}


## AUDIT_10: a goal further off than 90 m is reached by the roads, as anybody would.
func follow(stop := 1.4) -> bool:
	var at := goal_at()
	var h := p.v.player_actor.global_position
	if at != Vector3.INF and p.v.world.region != null and not ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(Vector2(at.x, at.z)) and Vector2(at.x - h.x, at.z - h.z).length() > 90.0:
		print("[free] sets out by the road, %d m as the crow flies, for '%s'" % [Vector2(at.x - h.x, at.z - h.z).length(), p.goal()])
		var left := await travel(at, 12.0, 600.0, func() -> void: keep("on the road"))
		say("the road brought him %.0f m from it" % left)
	return await super.follow(stop)


func say(t: String) -> void:
	super.say(t)
	keep(step())


func keep(how: String) -> int:
	var n := 0
	for x: String in on_screen() + p.toasts.map(func(z: Dictionary) -> String: return String(z.text)):
		if x.length() < 9 or not x.contains(" ") or heard.has(x):
			continue
		heard[x] = [p.clock_str(), how]
		n += 1
		var low := x.to_lower()
		var by := ""
		for nm: String in places:
			if nm != "" and x.contains(nm):
				by = nm
		if by == "":
			for w: String in OUT_WORDS:
				if low.contains(w):
					by = w
					break
		if by != "":
			hints[x] = [p.clock_str(), how, by]
			print("[hint] %s | %s | by '%s' | %s" % [p.clock_str(), how, by, x.left(420)])
	return n


func page(k: String) -> void:
	await p.key(k)
	await p.idle(1.2)
	print("[page] %s at %s: panel '%s' | %s" % [k, p.clock_str(), p.panel(), " | ".join(on_screen()).left(1500)])
	keep("page " + k)
	await p.close_all()


func talk_long(o: Dictionary) -> void:
	var id := str(o.id)
	for _t in 3:
		var at := where_now(id)
		if at == Vector3.INF:
			return
		await p.go(at, 1.5, true)
		at = where_now(id)
		if at == Vector3.INF or p.v.player_actor.global_position.distance_to(at) < 2.4:
			break
	var at2 := where_now(id)
	if at2 == Vector3.INF:
		return
	p.look_at(at2)
	await p.idle(0.8)
	var pr := p.hud_prompt()
	if not pr.containsn("talk"):
		return
	await p.key("E")
	await p.idle(1.0)
	keep(pr)
	var pressed := {}
	for _k in 6:
		var pick: Button = null
		for b: Button in root.find_children("*", "Button", true, false):
			var low := b.text.to_lower()
			if b.is_visible_in_tree() and not b.disabled and b.text.length() > 3 and not pressed.has(b.text) and ["rumour", "how are things", "anyone need", "what's this", "where", "tell me", "news", "road", "work", "around here", "town"].any(func(w: String) -> bool: return low.contains(w)) and not ["farewell", "leave", "threat", "attack", "steal", "bribe", "charm", "court", "burn", "rob", "sell", "journey", "title"].any(func(w: String) -> bool: return low.contains(w)):
				pick = b
				break
		if pick == null:
			break
		pressed[pick.text] = true
		var q := pick.text
		pick.pressed.emit()
		await p.idle(0.8)
		var n := keep("%s, asked '%s'" % [pr.replace("[@interact] ", ""), q.left(50)])
		if n == 0:
			asked_of[q] = int(asked_of.get(q, 0)) + 1
	print("[free] %s talked: '%s', asked %s" % [p.clock_str(), pr, str(pressed.keys())])
	await p.close_all()


func hour() -> float:
	return float(p.v.atmosphere_rig.get_hour())


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s == "talks=0":
			talks = false
		elif s.begins_with("days="):
			days = int(s.trim_prefix("days="))
		elif s.begins_with("way="):
			way = s.trim_prefix("way=")
	p = PT.new(self, "newcomer")
	if not await p.boot_clicks(way, 1):
		quit(1)
		return
	var hub := String((p.v.session.valley_map.hamlets[0] as Dictionary).get("name", ""))
	for h: Dictionary in p.v.session.valley_map.hamlets:
		if String(h.get("name", "")) != hub:
			places.append(String(h.get("name", "")))
	print("[free] home %s; the country's places: %s; country on: %s" % [hub, str(places), str(p.v.world.region != null)])
	var ta := Time.get_ticks_msec()
	while not ValleyOrientation.is_asking(p.v) and Time.get_ticks_msec() - ta < 60000:
		await p.idle(0.2)
	say("the question after %d ms: %s" % [Time.get_ticks_msec() - ta, fire()])
	await p.key("ENTER")
	await p.idle(1.5)
	say("after Enter: %s" % fire())
	await guided()
	say("THE GUIDED ROAD IS OVER; goal '%s', compass %s" % [p.goal(), str(goal_at())])
	await free_days()
	print("[free] saved at the end: %s; folder %s; at %s" % [await p.save_key(), p.j.tmp, str(p.v.player_actor.global_position)])
	await p.idle(2.0)
	print("[free] way stops %s" % JSON.stringify(way_stops).left(3000))
	print("[free] ==== HINTS of anything beyond the town: %d" % hints.size())
	for x: String in hints:
		print("[free]   %s | %s | %s | %s" % [hints[x][0], hints[x][1], hints[x][2], x.left(300)])
	for x2: String in heard:
		print("[said] %s | %s | %s" % [heard[x2][0], heard[x2][1], x2.left(500)])
	var pls := ValleyLife.of(p.v).provider("places") as ValleyPlaces
	var b0 := ValleyDeeds.NOTICE_BOARD_POS
	for pin: Dictionary in p.v._map_world_pins():
		var q: Vector2 = pin["pos"]
		print("[pin] %s: %.0f m from the market cross" % [pin.get("label", ""), Vector2(q.x * 2000.0 - 1000.0 - b0.x, q.y * 2000.0 - 1000.0 - b0.z).length()])
	print("[free] goals %s" % JSON.stringify(p.goal_log).left(5000))
	print("[free] prompts %s" % str(p.prompts_seen.keys()))
	p.print_bins()
	print("[free] stuck %s" % JSON.stringify(p.stuck_spots).left(3000))
	print("[free] sentences %d, errors %d %s" % [heard.size(), p.trap.count, str(p.trap.lines).left(1500)])
	quit(0)


func guided() -> void:
	var tries := {}
	var began := {}
	for _n in 44:
		var s := step()
		if s == "" or s == "done":
			break
		if not began.has(s):
			began[s] = p.tick()
			say("=== NEW STEP. goal '%s', compass %s, card: %s" % [p.goal(), str(goal_at()), card()])
		tries[s] = int(tries.get(s, 0)) + 1
		if int(tries[s]) > (12 if s in ["yard", "errand"] else 6):
			say("GIVES UP on '%s'" % s)
			break
		var there := await follow()
		say("at the banner %s; prompt '%s', goal '%s'" % [there, p.hud_prompt(), p.goal()])
		match s:
			"arrival":
				await p.idle(1.0)
			"welcome":
				await flagon(false)
			"rest":
				if hour() < 18.0 and hour() > 7.0:
					await wait_key(18.2)
				await flagon(true)
			"errand":
				if p.goal().contains("opens") and not p.goal().contains("Read"):
					await wait_key(hour() + 0.5)
				elif p.goal().contains("Nobody keeps"):
					await p.idle(15.0)
				else:
					await use()
			"yard":
				await lesson()
			"road":
				await p.duel("guard", 120.0, "the crag (start)", 45.0)
			_:
				await use()
				await p.idle(1.0)
				if p.v._in_dungeon:
					say("DOWN in the barrow; he looks round and comes up again")
					await p.dungeon_round(true)
	say("steps %s" % str(tries))


## No card leads him now. He does what the goal line says, reads the board, the journal and the map, and talks to people.
func free_days() -> void:
	var day0 := int(p.t0_tick / 1440)
	await page("J")
	await page("M")
	var last_goal := ""
	var used := {}
	while int(p.tick() / 1440) - day0 < days or hour() < 9.0:
		if p.v.player_actor.is_down():
			await p.idle(12.0)
			await p.close_all()
		var h := hour()
		if h >= 20.0 or h < 5.0:
			say("EVENING %d. goal '%s' | on the screen: %s" % [int(p.tick() / 1440) - day0 + 1, p.goal(), fire()])
			var e := FlagonDoor.of(p.v).entry()
			await p.go((e["door"] as Vector3) + (e["out_dir"] as Vector3) * 1.2, 0.5)
			await flagon(true)
			if hour() > 9.0 or hour() < 5.0:
				for _k in 3:
					ValleyOrientation.sleep_until_morning(p.v)      # HARNESS: a bed all the same
					await p.idle(4.0)
					if hour() > 5.5 and hour() < 12.0:
						break
			say("MORNING. goal '%s' | on the screen: %s" % [p.goal(), fire()])
			await p.close_all()
			await page("J")
			continue
		if p.goal() != last_goal:
			last_goal = p.goal()
			say("GOAL '%s', compass %s" % [last_goal, str(goal_at())])
		if goal_at() != Vector3.INF and int(used.get(last_goal, 0)) < 2:
			used[last_goal] = int(used.get(last_goal, 0)) + 1
			var there := await follow()
			say("at the goal's place %s, prompt '%s'" % [there, p.hud_prompt()])
			if p.hud_prompt() != "":
				await p.key("E")
				await p.idle(1.0)
				say("E: %s || %s" % [p.card_text(), str(p.card_ids())])
				var c := PT.choose(p.card_ids(), ["hamlet:", "accept", "take", "help", "yes", "ask"], ["steal", "burn", "attack", "leave", "close"])
				if c != "":
					await p.press_card(c)
					await p.idle(1.0)
					say("pressed '%s': %s || whole %s" % [c, p.card_text(), " | ".join(on_screen()).left(900)])
					for bt: Button in root.find_children("*", "Button", true, false):      # what the matter itself lets him say comes first in a talk
						if c.begins_with("hamlet:") and bt.is_visible_in_tree() and not bt.disabled and bt.text.begins_with("1."):
							var tx1 := bt.text
							bt.pressed.emit()
							await p.idle(1.0)
							say("says '%s': %s" % [tx1, " | ".join(on_screen()).left(900)])
							break
				await p.close_all()
			continue
		var b := ValleyDeeds.NOTICE_BOARD_POS
		if not used.has("board%d" % int(p.tick() / 1440)):
			used["board%d" % int(p.tick() / 1440)] = 1
			await p.go(Vector3(b.x, 0, b.z), 1.6)
			await p.key("E")
			await p.idle(1.2)
			say("THE BOARD: %s" % " | ".join(on_screen()).left(1800))
			for bt: Button in root.find_children("*", "Button", true, false):          # the first notice he can take
				if bt.is_visible_in_tree() and not bt.disabled and (bt.text.containsn("take") or bt.text.containsn("accept")):
					var tx := bt.text
					bt.pressed.emit()
					await p.idle(1.0)
					say("on the board he presses '%s': goal '%s', compass %s" % [tx, p.goal(), str(goal_at())])
					break
			await p.close_all()
			continue
		var best := {}
		var bd := 120.0
		for o: Dictionary in folk_all():
			var dd := p.v.player_actor.global_position.distance_to(o.pos)
			if not talked.has("%s/%d" % [o.id, int(p.tick() / 1440)]) and dd < bd:
				bd = dd
				best = o
		if best.is_empty() or talked.size() > 60:
			await wait_key(minf(hour() + 1.0, 20.0))
			await p.idle(5.0)
			continue
		talked["%s/%d" % [best.id, int(p.tick() / 1440)]] = true
		await talk_long(best)


## The stable as the card words it: ask Maud how he might earn her, and do that; the rest as pq_day does it.
func use() -> void:
	if step() != "stable":
		await super.use()
		return
	await p.key("E")
	await p.idle(1.2)
	say("Harrow's: %s %s" % [p.card_text(), str(p.card_ids())])
	for want: String in ["buy", "earn"]:
		if p.card_ids().has(want):
			var ok := await p.press_card(want)
			await p.idle(1.2)
			say("pressed '%s' %s: %s %s" % [want, ok, p.card_text(), str(p.card_ids())])
			if step() != "stable":
				break
	await p.close_all()
