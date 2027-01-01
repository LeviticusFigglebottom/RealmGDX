extends "res://tests/qa/pt15/qa_line.gd"
## QA AUDIT_15 part two (the lead, 1 January): the first two hours of somebody who does NOT follow the line at once. He shuts the card he arrives
## with, looks about the town for ten minutes of play, buys and sells, sleeps, asks for a horse, rides out late, is caught by the night, falls in
## a fight, loads. part=free; or part=life way=servant|ruler|trade: an existing life's first five minutes: who is he, what has he, what to do?
## By keys; a button of a page is pressed by its signal. HARNESS is written beside everything else. seed=N
var part := "free"
var saved := {}


func _run() -> void:
	(load("res://ui/kit/modal_card.gd") as GDScript).set(&"force", true)
	(load("res://scenes/valley/valley_arrival.gd") as GDScript).set(&"ask_without_window", true)
	minutes = 150
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("part="):
			part = s.trim_prefix("part=")
		elif s.begins_with("way="):
			way = s.trim_prefix("way=")
		elif s.begins_with("minutes="):
			minutes = int(s.trim_prefix("minutes="))
	process_frame.connect(func() -> void:          # HARNESS: the yard as a window has it (qa_first2h)
		if p != null and p.v != null and is_instance_valid(p.v) and p.v.combat_encounters != null and not bool(p.v.combat_encounters.visuals_built):
			p.v.combat_encounters.visuals_built = true)
	p = Feet.new(self, "free")
	(p as Walker).m = self
	if not await p.boot_clicks(way, 1):
		quit(1)
		return
	for _i in 60:
		if ValleyOrientation.is_asking(p.v) or p.panel() != "" or p.v._is_any_modal_open():
			break
		await p.idle(0.2)
	say("THE FIRST SCREEN: page '%s' | %s" % [p.panel(), " | ".join(on_screen()).left(1800)])
	if part == "life":
		await life()
	else:
		await p.close_all()
		await p.idle(2.0)
		say("he shuts it (Esc): %s" % fire())
		if Array(OS.get_cmdline_user_args()).has("from=wares"):
			ValleyOrientation.pass_minutes(p.v, int(fposmod(10.0 - hour(), 24.0) * 60.0))      # HARNESS: ten in the morning
			await p.idle(2.0)
			await p.close_all()
			await wares()
			the_end()
			return
		if Array(OS.get_cmdline_user_args()).has("from=shops"):
			ValleyOrientation.pass_minutes(p.v, int(fposmod(10.0 - hour(), 24.0) * 60.0))      # HARNESS: ten in the morning
			await p.idle(2.0)
			await p.close_all()
			await shops("ten in the morning")
			weak = true
			await fight_and_load()
			the_end()
			return
		await look_about(600.0)
		await shops("the first evening")
		await sleep_()
		await shops("the next day")
		await horse_()
		await out_late()
		await fight_and_load()
	print("[who] all: %s" % str(mismatch))
	the_end()


## Everybody he can see, by the name over their talk (the residents' ids are numbers).
func folk_all() -> Array:
	var out := super.folk_all()
	for o: Dictionary in out:
		for a: ValleyResidents.Agent in p.v.ai_director.residents.agents:
			if not str(o.id).contains(":") and Vector2(a.pos.x - o.pos.x, a.pos.z - o.pos.z).length() < 0.6:
				o["name"] = a.speaker
				o["id"] = "res:" + String(a.key)
	return out


var mismatch: Array = []
var weak := false                 # HARNESS: he goes into the fight hurt already, so that he falls


func head(t: String) -> void:
	say("######## %s | goal '%s' | purse %d, hp %d, needs %s" % [t, p.goal(), p.purse(), roundi(p.v.player_actor.hp), p.needs()])


## What he can press here, and what it says; the page is read whole and left.
func press_here(why_: String) -> void:
	var pr := p.hud_prompt()
	for _i in 12:                                 # the words have stood there for half a second before he presses
		var stood := true
		for _j in 5:
			await p.idle(0.1)
			if p.hud_prompt() != pr:
				stood = false
		if stood:
			break
		pr = p.hud_prompt()
	if pr == "" or pressed_.has(pr):
		return
	pressed_[pr] = true
	await p.key("E")
	await p.idle(1.4)
	if pr.contains("Talk to ") and p.panel().contains("dialogue"):
		var nm := pr.get_slice("Talk to ", 1).strip_edges()
		var right := on_screen().any(func(x: String) -> bool: return x.length() < 60 and x.contains(nm.get_slice(" ", nm.get_slice_count(" ") - 1)))
		mismatch.append([nm, right])
		print("[who] the words named '%s', stood half a second; the page is theirs: %s%s" % [nm, right, "" if right else "   <<<<<"])
	say("%s: E on '%s' -> page '%s': %s" % [why_, pr, p.panel(), (" | ".join(on_screen()) if p.v._is_any_modal_open() or p.panel() != "" else fire()).left(1500)])
	if p.v._is_any_modal_open() or p.panel() != "":
		await p.close_all()


var pressed_ := {}


func look_about(sec: float) -> void:
	head("HE LOOKS ABOUT THE TOWN")
	var t0_ := wall()
	var w := p.v.world
	var spots: Array = []
	for k: Variant in w.anchors:
		var q: Variant = w.anchors[k]
		if q is Vector3:
			spots.append([str(k), q])
	spots.append(["the notice board", ValleyDeeds.NOTICE_BOARD_POS])
	spots.append(["the granary", ValleyDeeds.GRANARY_POS])
	spots.append(["the stable", ValleyMounts.of(p.v).stable_anchor()])
	var h0 := p.v.player_actor.global_position
	spots.sort_custom(func(x: Array, y: Array) -> bool: return (x[1] as Vector3).distance_to(h0) < (y[1] as Vector3).distance_to(h0))
	print("[free] the places he walks by: %s" % str(spots.map(func(x: Array) -> String: return str(x[0]))))
	var met := {}
	while wall() - t0_ < sec:
		await law_()
		if p.v._is_any_modal_open():
			say("A PAGE OPENED BY ITSELF '%s': %s" % [p.panel(), " | ".join(on_screen()).left(900)])
			await p.close_all()
		var best := {}
		var bd := 14.0
		for o: Dictionary in folk_all():
			var d := p.v.player_actor.global_position.distance_to(o.pos)
			if d < bd and not met.has(str(o.id)) and met.size() < 9:
				bd = d
				best = o
		if not best.is_empty():
			met[str(best.id)] = true
			await p.go(best.pos, 1.5, false)
			var at := where_now(str(best.id))
			p.look_at(at if at != Vector3.INF else best.pos)
			await p.idle(0.7)
			await press_here("to %s" % str(best.get("name", best.id)))
			continue
		if spots.is_empty():
			break
		var s: Array = spots.pop_front()
		await p.go(s[1], 1.8, false)
		p.look_at(s[1])
		await p.idle(0.7)
		say("at %s: the words '%s'" % [s[0], p.hud_prompt()])
		await press_here(str(s[0]))
	say("TEN MINUTES ABOUT THE TOWN ARE OVER (%d s). %s" % [roundi(wall() - t0_), fire()])
	await page("J")
	await page("M")


## Every keeper of a stall: what is at the key, then the buying page: the first ware he can pay, and a thing of his own sold.
func shops(when: String) -> void:
	head("HE WANTS TO BUY AND SELL, %s, %s" % [when, p.clock_str()])
	var n := 0
	for who: String in ["vela", "dain", "maelis", "harl", "forgemaster", "edyth"]:
		for o: Dictionary in folk_all():
			if not str(o.id).to_lower().contains(who) and not str(o.get("name", "")).to_lower().contains(who):
				continue
			await p.go(o.pos, 1.6, true)
			var at := where_now(str(o.id))
			p.look_at(at if at != Vector3.INF else o.pos)
			await p.idle(0.7)
			var pr := p.hud_prompt()
			say("at %s: '%s'" % [who, pr])
			if not pr.containsn("trade") and not pr.containsn("buy"):
				break
			await p.key("E")
			await p.idle(1.2)
			say("%s's page: %s" % [who, " | ".join(on_screen()).left(1500)])
			n += 1
			for want: String in ["buy", "sell"]:
				var was := p.purse()
				var it := p.items().duplicate()
				var b := row_(["ware", "buy and sell", "look over", "trade"]) if want == "buy" and row_(["buy "]) == null else row_([want])
				if b == null:
					say("   nothing says '%s'; rows %s" % [want, str(rows_())])
					continue
				var t := b.text.replace("\n", " ")
				b.pressed.emit()
				await p.idle(1.2)
				say("   he presses '%s': purse %d -> %d, page '%s': %s" % [t, was, p.purse(), p.panel(), " | ".join(on_screen()).left(1300)])
				if p.purse() == was:
					var b2 := row_(["buy", "take it"] if want == "buy" else ["sell"])
					if b2 != null:
						var t2 := b2.text.replace("\n", " ")
						b2.pressed.emit()
						await p.idle(1.2)
						say("   then '%s': purse %d -> %d, his things %s: %s" % [t2, was, p.purse(), "changed" if str(p.items()) != str(it) else "as before", " | ".join(on_screen()).left(900)])
			say("   Esc: %d" % await p.close_all())
			break
	say("keepers who traded with him: %d" % n)
	await page("I")


## The one window to buy and sell: every button that speaks of a thing is pressed once; what it costs, what he then has, what the window says.
func wares() -> void:
	for who: String in ["vela", "dain", "maelis"]:
		for o: Dictionary in folk_all():
			if not str(o.get("name", "")).to_lower().contains(who):
				continue
			await p.go(o.pos, 1.6, true)
			p.look_at(o.pos)
			await p.idle(0.7)
			await p.key("E")
			await p.idle(1.2)
			var b := row_(["look over"])
			if b == null:
				say("%s: no 'Look over the wares': %s" % [who, str(rows_())])
				await p.close_all()
				break
			b.pressed.emit()
			await p.idle(1.5)
			say("%s, LOOK OVER THE WARES, page '%s': %s" % [who, p.panel(), " | ".join(on_screen()).left(2600)])
			print("[wares] the buttons: %s" % str(rows_()))
			var did := {}
			for _k in 9:
				var c: Button = null
				for x: Button in root.find_children("*", "Button", true, false):
					if x.is_visible_in_tree() and not x.disabled and x.text.strip_edges().length() > 1 and not did.has(x.text + str(x.get_path())) and not ["close", "leave", "back", "pages"].any(func(w: String) -> bool: return x.text.to_lower().contains(w)):
						c = x
						break
				if c == null:
					break
				did[c.text + str(c.get_path())] = true
				var t := c.text.replace("\n", " ")
				var pu := p.purse()
				var it := p.items().duplicate()
				var was := on_screen()
				c.pressed.emit()
				await p.idle(1.0)
				var now_ := p.items()
				var ch: Array = []
				for k: Variant in now_:
					if int(now_[k]) != int(it.get(k, 0)):
						ch.append("%s %d" % [k, int(now_[k]) - int(it.get(k, 0))])
				for k2: Variant in it:
					if not now_.has(k2):
						ch.append("%s gone" % k2)
				print("[wares]   '%s': purse %d -> %d, things %s, new on the screen: %s" % [t, pu, p.purse(), str(ch), " | ".join(on_screen().filter(func(z: Variant) -> bool: return not was.has(z))).left(500)])
			say("   Esc %d, page '%s'" % [await p.close_all(), p.panel()])
			break


func rows_() -> Array:
	return root.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not b.disabled and b.text.strip_edges().length() > 1).map(func(b: Button) -> String: return b.text.replace("\n", " ").left(70))


func row_(words_: Array) -> Button:
	for w: String in words_:
		for b: Button in root.find_children("*", "Button", true, false):
			if b.is_visible_in_tree() and not b.disabled and b.text.containsn(w) and not b.text.containsn("steal") and not b.text.containsn("haggle"):
				return b
	return null


func sleep_() -> void:
	head("NIGHT: he looks for a bed by himself")
	if hour() > 6.0 and hour() < 18.0:
		await wait_key(18.5)
	var e := FlagonDoor.of(p.v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	await p.go(door + od * 2.0, 0.6, true)
	say("before the Flagon: '%s'" % p.hud_prompt())
	await p.walk_keys(door - od * 1.8, 0.4, 8.0)
	await p.idle(1.0)
	say("inside: %s" % fire())
	await walk_in(FlagonDoor.of(p.v).rest_point(Vector3.ZERO), 0.4)
	p.look_at(FlagonHall.of(p.v).at("bed"))
	await p.idle(0.7)
	for k in 4:
		say("at the bar (%d): '%s'" % [k, p.hud_prompt()])
		await p.key("E")
		await p.idle(1.5)
		say("   page '%s': %s" % [p.panel(), " | ".join(on_screen()).left(1300)])
		var b := row_(["sleep", "take the room", "a bed", "room for the night"])
		if b != null:
			var t := b.text.replace("\n", " ")
			b.pressed.emit()
			await p.idle(6.0)
			say("   he takes '%s': %s, purse %d, %s" % [t, p.clock_str(), p.purse(), fire()])
			var b2 := row_(["sleep", "take the room", "until morning"])
			if b2 != null and (hour() > 17.0 or hour() < 5.0):
				b2.pressed.emit()
				await p.idle(6.0)
		await p.close_all()
		if hour() > 5.0 and hour() < 12.0:
			break
	if not (hour() > 5.0 and hour() < 12.0):
		say("NO BED FOUND BY HIMSELF; HARNESS: a night passes")
		for _k in 3:
			ValleyOrientation.sleep_until_morning(p.v)
			await p.idle(4.0)
			if hour() > 5.0 and hour() < 12.0:
				break
	say("MORNING %s: %s" % [p.clock_str(), fire()])
	await p.close_all()
	if in_hall():
		await walk_in(door - od * 0.9, 0.4)
		await p.walk_keys(door + od * 2.5, 0.5, 8.0)
	if hour() < 9.5:
		await wait_key(9.5)


func horse_() -> void:
	head("HE WANTS A HORSE")
	var m := ValleyMounts.of(p.v)
	await p.go(m.stable_anchor(), 1.6, true)
	p.look_at(m.stable_anchor())
	await p.idle(0.8)
	say("at the stable: '%s'" % p.hud_prompt())
	await p.key("E")
	await p.idle(1.4)
	say("the stable's page '%s': %s" % [p.panel(), " | ".join(on_screen()).left(1700)])
	var b := row_(["lend", "loan", "borrow", "hire", "earn"])
	if b != null:
		var t := b.text.replace("\n", " ")
		b.pressed.emit()
		await p.idle(1.4)
		say("he presses '%s': %s" % [t, " | ".join(on_screen()).left(1300)])
	await p.close_all()
	if m.own_horse_of(0) == "":
		say("HE HAS NO HORSE of his own or on loan; HARNESS: Bramble is given him, so that he can ride out")
		m.grant_horse(0, "bramble", "earned")
	for _k in 3:
		var hb := m.body(0, m.active_horse(0) if m.active_horse(0) != "" else "bramble")
		if hb == null:
			break
		await p.go(hb.global_position, 1.9, true)
		p.look_at(hb.global_position + Vector3(0, 1.1, 0))
		await p.idle(0.8)
		say("by the horse: '%s'" % p.hud_prompt())
		await p.key("E")
		await p.idle(3.0)
		if m.is_mounted(0):
			break
		say("   not in the saddle: page '%s' %s" % [p.panel(), " | ".join(on_screen()).left(900)])
		var b2 := row_(["saddle", "mount", "ride"])
		if b2 != null:
			b2.pressed.emit()
			await p.idle(3.0)
		await p.close_all()
	say("in the saddle %s: %s" % [m.is_mounted(0), fire()])


## Away at four in the afternoon to the nearest other place; on the road when the night comes; what tells him what to do?
func out_late() -> void:
	if hour() < 15.5 and not ValleyMounts.of(p.v).is_mounted(0):
		await wait_key(15.5)
	head("HE RIDES OUT, %s" % p.clock_str())
	var far := {}
	var fd := INF
	var h := p.v.player_actor.global_position
	for r: Dictionary in p.v.world.region.design.settlement_recs:
		var c: Vector2 = r.get("pos", r.get("center", Vector2.ZERO))
		var d := c.distance_to(Vector2(h.x, h.z))
		if d > 300.0 and d < fd:
			fd = d
			far = r
	if far.is_empty():
		say("no other place found in the plan: keys of a record %s" % str((p.v.world.region.design.settlement_recs[0] as Dictionary).keys()))
		return
	var to: Vector2 = far.get("pos", far.get("center", Vector2.ZERO))
	say("for %s, %d m off" % [str(far.get("name", "?")), roundi(fd)])
	var left := await travel(Vector3(to.x, 0, to.y), 14.0, 900.0, func() -> void: keep("riding"))
	say("the road brought him to %.0f m, %s, %s: %s" % [left, p.clock_str(), p.place(), fire()])
	ValleyMounts.of(p.v).is_mounted(0)
	for k in 5:
		var o := nearest_()
		if o.is_empty():
			break
		if ValleyMounts.of(p.v).is_mounted(0):
			await p.key("E")
			await p.idle(2.0)
			say("E in the saddle: mounted %s, '%s'" % [ValleyMounts.of(p.v).is_mounted(0), p.hud_prompt()])
		seen_[str(o.id)] = true
		await p.go(o.pos, 1.5, false)
		var at := where_now(str(o.id))
		p.look_at(at if at != Vector3.INF else o.pos)
		await p.idle(0.7)
		await press_here("in the strange place, to %s" % str(o.get("name", o.id)))
	# the night out of doors
	var out := Vector3(lerpf(h.x, to.x, 0.6), 0, lerpf(h.z, to.y, 0.6))
	await travel(out, 12.0, 400.0, func() -> void: keep("out again"))
	head("CAUGHT BY THE NIGHT at %s, %s" % [p.place(), p.clock_str()])
	for _k in 14:
		if hour() >= 22.0 or hour() < 5.0:
			break
		await wait_key(minf(hour() + 1.0, 23.0))
		say("out of doors %s: %s | needs %s" % [p.clock_str(), fire(), p.needs()])
	await p.key("N")
	await p.idle(1.0)
	say("N in the dark: %s %s" % [p.card_text().left(700), str(p.card_ids())])
	var c2 := PT.choose(p.card_ids(), ["camp", "sleep", "wait_dawn", "wait"], ["leave", "close"])
	if c2 != "":
		await p.press_card(c2)
		await p.idle(5.0)
		say("he takes '%s': %s, hp %d, %s" % [c2, p.clock_str(), roundi(p.v.player_actor.hp), fire()])
	await p.close_all()


var seen_ := {}


func nearest_() -> Dictionary:
	var best := {}
	var bd := 40.0
	for o: Dictionary in folk_all():
		var d := p.v.player_actor.global_position.distance_to(o.pos)
		if d < bd and not seen_.has(str(o.id)):
			bd = d
			best = o
	return best


func fight_and_load() -> void:
	head("HE SAVES, LOOKS FOR TROUBLE, FALLS, LOADS")
	if ValleyMounts.of(p.v).is_mounted(0):
		await p.key("E")
		await p.idle(2.0)
	await p.go(Vector3(-32, 0, 150), 3.0, true)
	say("F5: %s" % await p.save_key())
	saved = p.body_state()
	print("[save] before: %s" % str(saved))
	if weak:
		p.v.player_actor.vitals.hp = 22.0
		say("HARNESS: his health is set to 22")
	await p.go(Vector3(-46, 0, 168), 3.0, true)
	for k in 14:
		if p.v.player_actor.is_down():
			break
		var f := p.nearest_foe(40.0)
		if f.is_empty():
			say("nobody to fight here; %s" % fire())
			break
		await p.walk_keys(f.pos, 1.0, 3.0)
		if p.v._is_any_modal_open():
			say("A PAGE: %s" % " | ".join(on_screen()).left(900))
			await p.close_all()
		var r: Dictionary = await p.duel("rush", 14.0, "trouble", 30.0)
		say("round %d: health %d, %s" % [k, roundi(p.v.player_actor.hp), str(r.get("foe_hp_left", {})).left(200)])
	say("DOWN %s: %s" % [p.v.player_actor.is_down(), " | ".join(on_screen()).left(1200)])
	for _i in 6:
		await p.idle(4.0)
		say("   then: page '%s' %s at %s, purse %d, hp %d" % [p.panel(), " | ".join(on_screen()).left(700), p.place(), p.purse(), roundi(p.v.player_actor.hp)])
		if not p.v.player_actor.is_down() and not p.v._is_any_modal_open():
			break
	await p.close_all()
	await page("J")
	say("F9: %s" % await p.load_key())
	for _i in 200:
		await p.idle(0.3)
		if p.v != null and is_instance_valid(p.v) and p.v.player_actor != null and not p.v._is_any_modal_open():
			break
	print("[save] after: %s" % str(p.body_state()))
	say("after the load: %s" % fire())


## An existing life: five minutes, and the three questions.
func life() -> void:
	head("AN EXISTING LIFE: %s" % way)
	for k in 6:
		if not p.v._is_any_modal_open() and p.panel() == "":
			break
		await p.key("ENTER")
		await p.idle(1.5)
		say("Enter (%d): page '%s' | %s" % [k, p.panel(), " | ".join(on_screen()).left(1500)])
	await p.close_all()
	await p.idle(1.5)
	say("the world: %s" % " | ".join(on_screen()).left(900))
	print("[life] seed %s: %s" % [way, str(p.state()).left(900)])
	for k: String in ["J", "I", "M", "C", "K", "P", "H"]:
		await page(k)
	var t0_ := wall()
	var met := {}
	while wall() - t0_ < 300.0 and met.size() < 8:
		await law_()
		if p.v._is_any_modal_open():
			say("A PAGE OPENED BY ITSELF '%s': %s" % [p.panel(), " | ".join(on_screen()).left(1200)])
			await p.close_all()
		if met.size() == 0 and goal_at() != Vector3.INF:
			var there := await follow(1.6)
			say("at the goal's place %s: '%s'" % [there, p.hud_prompt()])
			await press_here("the goal")
		var o := nearest_()
		if o.is_empty():
			await p.idle(3.0)
			met["-%d" % met.size()] = true
			continue
		seen_[str(o.id)] = true
		met[str(o.id)] = true
		if in_hall():
			await walk_in(o.pos, 1.5)
		else:
			await p.go(o.pos, 1.5, false)
		var at := where_now(str(o.id))
		p.look_at(at if at != Vector3.INF else o.pos)
		await p.idle(0.7)
		await press_here("to %s" % str(o.get("name", o.id)))
	say("FIVE MINUTES ARE OVER: %s" % fire())
