extends "res://tests/qa/pt10/pu_base.gd"
## Grader B, 30 December: his own town and one place of the country as he meets them. New Journey by its buttons, then:
##   part=day     Belorgard: four residents followed through a day (hour by hour: what each does, where, what is in the hand)
##   part=night   Belorgard at one in the morning: who is out and with what in the hand, what the stalls and doors say to E
##   part=in      the place idx=N: at every house of it with a trade and at six ordinary homes he stands two metres before the door, walks at it with W, and
##                it is written down how deep he came, whether there is a roof over him, what E says there, who is in the room with him
##   part=city    the first place of the country with a castle (else its largest): in by a gate of its wall from forty metres outside, along the streets to the
##                castle's own gate, and into the keep, all by W; what he reads on the way; then idx is that place for part=in
##   part=own     the same at every house of Belorgard that answers a knock: E, "go in", W about the room, what is in it
## HARNESS: the hours are set by the wait's own rule; he is set down 2.5 m before each door; the door's place is asked of the game.
## Control: plant=wall aims him at the blind back of each house: nobody may come in.
##   seed=N idx=N parts=day,night,in,own n=N
const ModalCardT := preload("res://ui/kit/modal_card.gd")
var parts: Array = ["own", "day", "night", "in"]
var idx := 1
var plant := false


func _run() -> void:
	n_max = 60
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("idx="):
			idx = int(s.trim_prefix("idx="))
		elif s.begins_with("n="):
			n_max = int(s.trim_prefix("n="))
		elif s.begins_with("parts="):
			parts = Array(s.trim_prefix("parts=").split(","))
		elif s == "plant=wall":
			plant = true
	ModalCardT.force = true
	p = PT.new(self, "btown%d" % idx)
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	await p.idle(3.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	for w: String in parts:
		await p.close_all()
		await call("do_" + w)
	print("[bt] errors %d %s" % [p.trap.count, str(p.trap.lines).left(1200)])
	quit(0)


func at_hour(h: float) -> void:
	ValleyOrientation.pass_minutes(p.v, int(fposmod(h - float(p.v.atmosphere_rig.get_hour()), 24.0) * 60.0))
	await p.idle(1.2)
	await p.close_all()


func down(to: Vector3) -> void:
	var w := p.v.world
	w.teleport_player(p.v.player_actor, Vector3(to.x, w.ground_y_at(to.x, to.z) + 0.1, to.z))
	p.v.player_actor.velocity = Vector3.ZERO
	var t := Time.get_ticks_msec()
	await p.frames(5)
	while w.is_held(p.v.player_actor) and Time.get_ticks_msec() - t < 60000:
		await process_frame


func roofed() -> bool:
	var a := p.v.player_actor
	var q := PhysicsRayQueryParameters3D.create(a.global_position + Vector3(0, 1.9, 0), a.global_position + Vector3(0, 9.0, 0))
	q.exclude = [a.get_rid()]
	return not a.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## The words of the HUD all round where he stands.
func words_round() -> Array:
	var out: Array = []
	for q in 8:
		p.look_at(p.v.player_actor.global_position + Vector3(sin(q * TAU / 8.0), 0, cos(q * TAU / 8.0)) * 3.0)
		await p.frames(10)
		var pr := p.hud_prompt().replace("\n", " / ")
		if pr != "" and not out.has(pr):
			out.append(pr)
	return out


func near_folk(m: float) -> Array:
	return folk_all().filter(func(o: Dictionary) -> bool: return (o.pos as Vector3).distance_to(p.v.player_actor.global_position) < m).map(func(o: Dictionary) -> String: return str(o.get("name", o.get("id", "?"))))


func do_in() -> void:
	var lv := p.v
	var tl := ValleyLife.of(lv).provider("townlife") as TownLife
	var hv := ValleyLife.of(lv).provider("home_visits") as HomeVisits
	var pl := RegionPlaces.by_idx(lv.world.hamlet_places, idx)
	var c := Vector3((pl["pos"] as Vector2).x, 0, (pl["pos"] as Vector2).y)
	await at_hour(10.5)
	await down(c)
	await p.idle(5.0)
	var rad := float(pl["radius_m"]) + 40.0
	print("[bt] ==== %s at %s, on the screen: %s" % [p.place(), p.clock_str(), " | ".join(on_screen()).left(500)])
	var rows: Array = []
	for b: Dictionary in tl.businesses(lv):
		if (b["pos"] as Vector3).distance_to(c) < rad:
			rows.append([String(b["kind"]), String(b["name"]), String(b.get("building_id", "")), b])
	var per_kind := {}                                     # one of each kind first
	for r0: Array in rows:
		r0.append(int(per_kind.get(r0[0], 0)))
		per_kind[r0[0]] = int(per_kind.get(r0[0], 0)) + 1
	rows.sort_custom(func(x: Array, y: Array) -> bool: return x[4] < y[4])
	print("[bt] kinds of house with a trade here: %d %s" % [per_kind.size(), str(per_kind)])
	var homes := 0
	for rec: Dictionary in lv.world.region.design.settlement_recs:
		if (rec["pos"] as Vector2).distance_to(Vector2(c.x, c.z)) < 60.0:
			for b2: Dictionary in rec["buildings"]:
				if String(b2.get("role", "")) == "home" and homes < 6 and not rows.any(func(r: Array) -> bool: return r[2] == String(b2["id"])):
					homes += 1
					rows.append(["HOME " + String(b2["type"]), "a home", String(b2["id"]), {}])
	var came_in := 0
	var tried := 0
	for r: Array in rows:
		if tried >= n_max:
			break
		tried += 1
		var h := hv.town_house(lv, r[2])
		if h.is_empty():
			print("[bt] IN %s '%s': no building" % [r[0], r[1]])
			continue
		var dr: Dictionary = h["door"]
		var o: Vector3 = dr["out_dir"]
		var door: Vector3 = dr["door"]
		if plant:
			o = -o
			door = door + o * 7.0
		await down(door + o * 2.4)
		p.look_at(door)
		await p.frames(25)
		var words := p.hud_prompt().replace("\n", " / ")
		var deep := -INF
		Input.action_press(&"move_forward")
		for k in 150:
			p.look_at(door - o * 4.0)
			await p.frames(1)
			deep = maxf(deep, -(p.v.player_actor.global_position - door).dot(o))
			if deep > 2.6:
				break
		Input.action_release(&"move_forward")
		var how := "W"
		var card := ""
		if deep < 0.5 and words != "":                      # the door is shut: E, and in by its row if it has one
			await down(door + o * 0.9)
			p.look_at(door)
			await p.frames(20)
			await p.key("E")
			await p.idle(0.7)
			card = "%s %s" % [p.card_text().left(220), str(p.card_ids())]
			if p.card_ids().has("go_in"):
				await p.press_card("go_in")
				await p.idle(1.0)
				how = "E, go in"
				deep = -(p.v.player_actor.global_position - door).dot(o)
			await p.close_all()
		var under := roofed()
		var inside := deep > 0.4 and under
		came_in += int(inside)
		var said: Array = []
		var who: Array = []
		if inside:
			said = await words_round()
			who = near_folk(6.0)
		print("[bt] IN %s '%s' %s | door '%s' walk_in %s | by %s %.1f m deep, roof %s: %s | words inside %s | with him %s | %s" % [r[0], r[1], "" if (r[3] as Dictionary).is_empty() else ("open" if tl.is_open_now(lv, r[3]) else "SHUT"), words, str(dr["walk_in"]), how, deep, str(under),
			"IS INSIDE" if inside else "stays outside", str(said), str(who).left(300), card])
	print("[bt] IN TOTAL %d houses tried, he stood inside %d" % [tried, came_in])


func do_own() -> void:
	var lv := p.v
	var hv := ValleyLife.of(lv).provider("home_visits") as HomeVisits
	var hs := hv.homes(lv)
	for h0: float in [10.5, 18.5]:
		await at_hour(h0)
		for site: String in hs.keys():
			var h: Dictionary = hs[site]
			var st := hv.home_state(lv, site)
			if (h0 > 12.0) == (HomeVisits.trade_of(site) != ""):
				continue
			await down((h["door"] as Vector3) + (h["out"] as Vector3) * 1.3)
			p.look_at(h["door"])
			await p.idle(0.4)
			var words := p.hud_prompt().replace("\n", " / ")
			await p.key("E")
			await p.idle(0.8)
			var card := "%s %s" % [p.card_text().left(260), str(p.card_ids())]
			var said := {}
			if p.card_ids().has("go_in"):
				await p.press_card("go_in")
				await p.idle(1.2)
				for k in 5:
					for w: String in await words_round():
						said[w] = true
					var to: Vector3 = p.v.player_actor.global_position + Vector3(sin(k * 1.9), 0, cos(k * 1.9)) * 2.0
					await p.walk_keys(to, 0.4, 2.0)
				var n := p.toasts.size()
				for lk: Dictionary in (h["looks"] as Array).slice(0, 3):       # what stands there, by E
					await p.walk_keys(lk["pos"], 0.9, 3.0)
					p.look_at(lk["pos"])
					await p.frames(12)
					if p.hud_prompt() != "":
						await p.key("E")
						await p.idle(0.5)
						await p.close_all()
				if HomeVisits.trade_of(site) != "":
					await job(hv, site, h)
				print("[bt] OWN %s at %s state %s | '%s' | %s | INSIDE roof %s: words %s | with him %s | told %s" % [site, p.clock_str(), st, words, card, str(roofed()), str(said.keys()), str(near_folk(6.0)), str(p.toasts.slice(n).map(func(x: Dictionary) -> String: return String(x.text).left(140)))])
			else:
				print("[bt] OWN %s at %s state %s | '%s' | %s | no way in" % [site, p.clock_str(), st, words, card])
			await p.close_all()


func do_day() -> void:
	var res: ValleyResidents = p.v._deeds_presenter()._residents()
	var tb := res.table
	var b := ValleyDeeds.NOTICE_BOARD_POS
	await down(Vector3(b.x, 0, b.z + 2.0))
	var keys: Array = []
	var roles := {}
	for person: Dictionary in tb.people:
		if not roles.has(person.role) and keys.size() < 7:
			roles[person.role] = true
			keys.append(person)
	for h in [5, 7, 9, 11, 13, 15, 17, 19, 21, 23]:
		await at_hour(float(h))
		await p.idle(2.0)
		var acts := {}
		var held := {}
		for q: Dictionary in tb.people:
			var ag: Variant = res.agent(String(q.key))
			if ag == null:
				continue
			acts[String(ag.activity)] = int(acts.get(String(ag.activity), 0)) + 1
			if String(ag.held_l) != "" or ("held_r" in ag and String(ag.held_r) != ""):
				var hh := "%s/%s" % [ag.held_l, ag.held_r if "held_r" in ag else ""]
				held[hh] = int(held.get(hh, 0)) + 1
		print("[bt] DAY %s | weather %s | all do %s | in hands %s" % [p.clock_str(), str(p.v.atmosphere_rig.get("weather") if "weather" in p.v.atmosphere_rig else "?"), str(acts), str(held)])
		for q: Dictionary in keys:
			var a: Variant = res.agent(String(q.key))
			if a != null:
				print("[bt]    %s (%s): %s in %s, phase %s, at %s, holds %s" % [q.name, q.role, a.activity, a.zone, str(a.phase), str(a.pos.snappedf(1.0)), a.held_l])


func do_night() -> void:
	await at_hour(1.0)
	var res: ValleyResidents = p.v._deeds_presenter()._residents()
	var b := ValleyDeeds.NOTICE_BOARD_POS
	await down(Vector3(b.x, 0, b.z + 2.0))
	await p.idle(6.0)
	var out_: Array = []
	for o: Dictionary in folk_all():
		if (o.pos as Vector3).distance_to(p.v.player_actor.global_position) < 90.0:
			out_.append("%s %d m" % [o.get("name", o.get("id", "?")), roundi((o.pos as Vector3).distance_to(p.v.player_actor.global_position))])
	print("[bt] NIGHT %s: out near the square %d %s; counts %s" % [p.clock_str(), out_.size(), str(out_).left(900), str(res.counts)])
	for q: Dictionary in res.table.people:
		var a: Variant = res.agent(String(q.key))
		if a != null and String(a.phase) != "" and not String(a.activity).contains("sleep"):
			print("[bt]    up: %s (%s) %s in %s holds %s" % [q.name, q.role, a.activity, a.zone, a.held_l])
	var found := {}
	for x in range(-24, 25, 6):
		for z in range(-24, 25, 6):
			await down(Vector3(b.x + x, 0, b.z + z))
			for k in 2:
				p.look_at(p.v.player_actor.global_position + Vector3(0, 0, 3.0 if k == 0 else -3.0))
				await p.frames(9)
				var pr := p.hud_prompt().replace("\n", " / ")
				if pr != "" and not found.has(pr):
					found[pr] = p.v.player_actor.global_position
	print("[bt] NIGHT words round the square: %s" % str(found.keys()))
	var n := 0
	for pr2: String in found:
		if n < 5 and ["trade", "stall", "wares", "shop", "door", "smith", "chapel"].any(func(w: String) -> bool: return pr2.containsn(w)):
			n += 1
			await down(found[pr2])
			await words_round()
			await p.key("E")
			await p.idle(0.8)
			print("[bt] NIGHT E on '%s': %s %s | told %s" % [pr2, p.card_text().left(260), str(p.card_ids()), str(p.toasts.slice(-1).map(func(x: Dictionary) -> String: return String(x.text)))])
			await p.close_all()


func do_city() -> void:
	var lv := p.v
	var pick := {}
	for rec: Dictionary in lv.world.region.design.settlement_recs:
		var cps: Array = (rec.get("compounds", []) as Array).map(func(x: Dictionary) -> String: return String(x["id"]))
		var gates0 := (rec.get("walls", []) as Array).filter(func(w: Dictionary) -> bool: return bool(w["gate"]) and String(w["side"]) == "gate")
		print("[bt] COUNTRY %s: %s, %s, %d houses, wall pieces %d, gates %d, grounds %s, quarters %s" % [rec["name"], rec.get("tier", "?"), rec["culture"], (rec["buildings"] as Array).size(), (rec.get("walls", []) as Array).size(), gates0.size(), str(cps), str((rec.get("districts", []) as Array).map(func(x: Variant) -> String: return String((x as Dictionary).get("id", "")) if x is Dictionary else str(x)))])
		if pick.is_empty() or cps.has("castle") or (not (pick["compounds"] as Array).any(func(x: Dictionary) -> bool: return x["id"] == "castle") and (rec["buildings"] as Array).size() > (pick["buildings"] as Array).size()):
			pick = rec
	for k in range(1, 12):
		var pl := RegionPlaces.by_idx(lv.world.hamlet_places, k)
		if not pl.is_empty() and (pl["pos"] as Vector2).distance_to(pick["pos"]) < 40.0:
			idx = k
			break
	await at_hour(10.0)
	var gates: Array = (pick.get("walls", []) as Array).filter(func(w: Dictionary) -> bool: return bool(w["gate"]) and String(w["side"]) == "gate")
	if gates.is_empty():
		print("[bt] CITY %s has no gate" % pick["name"])
		return
	var c: Vector2 = pick["pos"]
	var gt: Dictionary = gates[0]
	var gp: Vector2 = gt["pos"]
	var out_: Vector2 = (gp - c).normalized()
	var from := gp + out_ * 40.0
	await down(Vector3(from.x, 0, from.y))
	await p.idle(4.0)
	print("[bt] CITY %s, before its gate at %s, %s: on the screen %s" % [pick["name"], p.clock_str(), p.place(), " | ".join(on_screen()).left(400)])
	var left := await travel(Vector3((gp - out_ * 9.0).x, 0, (gp - out_ * 9.0).y), 3.0, 200.0)
	print("[bt] CITY through the gate: %.1f m short of the street behind it; %s; on the screen %s" % [left, p.place(), " | ".join(on_screen()).left(300)])
	for d1: Variant in pick.get("districts", []):
		print("[bt] CITY quarter as laid: %s" % str(d1).left(260))
		if d1 is Dictionary and (d1 as Dictionary).get("pos") is Vector2:
			var d0: Dictionary = d1
			var dl := await travel(Vector3((d0["pos"] as Vector2).x, 0, (d0["pos"] as Vector2).y), 5.0, 90.0)
			print("[bt] CITY quarter %s: %.1f m short; screen %s; words %s; folk %s" % [d0.get("id", ""), dl, " | ".join(on_screen()).left(260), str(await words_round()), str(near_folk(18.0)).left(400)])
	for cp: Dictionary in pick["compounds"]:
		if not String(cp["id"]) in ["castle", "palace_court", "temple_close"]:
			continue
		var mid: Vector2 = (cp["rect"] as Rect2).get_center()
		var inner: Array = (pick["buildings"] as Array).filter(func(b: Dictionary) -> bool: return String(b.get("compound", "")) == String(cp["id"]))
		var l2 := await travel(Vector3(mid.x, 0, mid.y), 4.0, 200.0)
		print("[bt] CITY ground '%s': %.1f m short of its middle; houses in it %s; words %s; folk %s; screen %s" % [cp["id"], l2, str(inner.map(func(b: Dictionary) -> String: return "%s/%s" % [b["type"], b["role"]])), str(await words_round()), str(near_folk(25.0)).left(400), " | ".join(on_screen()).left(260)])
		var hv := ValleyLife.of(lv).provider("home_visits") as HomeVisits
		for b: Dictionary in inner:
			var dr: Dictionary = hv.town_house(lv, String(b["id"]))["door"]
			var o: Vector3 = dr["out_dir"]
			var door: Vector3 = dr["door"]
			var l3 := await p.walk_keys(door + o * 1.6, 0.7, 25.0)
			var w3 := await words_round()
			p.look_at(door - o * 4.0)
			var deep := -INF
			Input.action_press(&"move_forward")
			for k in 200:
				p.look_at(door - o * 5.0)
				await p.frames(1)
				deep = maxf(deep, -(p.v.player_actor.global_position - door).dot(o))
				if deep > 3.0:
					break
			Input.action_release(&"move_forward")
			print("[bt] CITY   %s (%s) by keys: %.1f m short of its door; words there %s; W: %.1f m deep, roof %s; words inside %s; folk %s; height above the ground %.1f" % [b["type"], b["role"], l3, str(w3), deep, str(roofed()), str(await words_round()), str(near_folk(7.0)), float(p.v.player_actor.global_position.y) - float(b["y"])])
	print("[bt] CITY stops on the way %s" % JSON.stringify(way_stops).left(1200))


## At the keeper by W and E: every row of the page with its hint; one job of an hour is done: what the clock and the purse say.
func job(hv: HomeVisits, site: String, h: Dictionary) -> void:
	var kp: Vector3 = HomeVisits._keeper_spot(h)["pos"]
	await p.walk_keys(kp, 1.3, 6.0)
	p.look_at(kp)
	await p.idle(0.4)
	var words := p.hud_prompt().replace("\n", " / ")
	await p.key("E")
	await p.idle(0.8)
	var rows: Array = []
	var pick := ""
	for id: String in p.card_ids():
		var lab := label_of(id)
		rows.append("%s: %s" % [id, lab])
		if pick == "" and not lab.contains(" OFF") and (lab.containsn("an hour") or lab.containsn("1 hour") or lab.containsn("60 min")) and not lab.containsn("steal"):
			pick = id
	var t0_ := p.tick()
	var pu := p.purse()
	var n := p.toasts.size()
	if pick != "":
		await p.press_card(pick)
		await p.idle(2.0)
	print("[bt] JOB at %s '%s': %s | %s | pressed '%s': %d minutes, purse %+d, page %s, told %s" % [site, words, p.card_text().left(200), str(rows).left(1500), pick, p.tick() - t0_, p.purse() - pu, p.card_text().left(200), str(p.toasts.slice(n).map(func(x: Dictionary) -> String: return String(x.text).left(120)))])
	await p.close_all()


func label_of(id: String) -> String:
	var card: Control = p.v.hud_orchestrator.interaction_card
	for ch: Variant in ((card.get(&"_spec") as Dictionary).get("choices", []) as Array):
		if ch is Dictionary and String((ch as Dictionary).get("id", "")) == id:
			return "%s; %s%s" % [(ch as Dictionary).get("text", ""), (ch as Dictionary).get("hint", ""), "" if bool((ch as Dictionary).get("enabled", true)) else " OFF"]
	return "?"


## The control of part=in, in the same journey: eight houses walked at from behind. He must come into none.
func do_wall() -> void:
	plant = true
	var was := n_max
	n_max = 8
	print("[bt] CONTROL: the same houses, aimed at from their back")
	await do_in()
	plant = false
	n_max = was
