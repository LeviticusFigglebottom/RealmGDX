extends "res://tests/qa/pt14/pz_things.gd"
## QA, the lead's letter of 30 December (a chase over the bridge): Belorgard's bridge on a day when the warden asks his toll, by W and Shift.
##   calm    nobody hunts him: the warden stops him and asks (the control: without it the rest says nothing)
##   outlaw  a highwayman whom he has told to fight is behind him; he runs over the bridge: does the warden's page open on him?
##   wolf    the same with a wolf at his heels
##   ahead   a wolf comes to meet him over the bridge while he walks up to the warden: which is first, and is he bitten with the page up?
##   tick    the wolf sees him in the very step before the warden would ask
##   after each chase the foe is taken away, he walks back over the bridge: is the toll asked now?
## HARNESS: the toll's law pinned, set down 32 m before the bridge, a new day for each, foe set there, health kept up, foe taken away. seed=N only=<name>
const C := ValleyLandscapeBuilder.BRIDGE_CENTER
var av: RealmArrivalsView
var ce: Node
var bad := 0
var sees_at := INF


func in_fight() -> bool:
	return bool(ce.call(&"is_player_in_combat", p.v.local_slot))


func card_up() -> bool:
	return p.panel() != "" and not av.ask.is_empty() and String(av.ask.role) == "toll_keeper"


func foe_far(id: String) -> float:
	var r: Dictionary = (ce.get(&"_targets_by_id") as Dictionary).get(id, {})
	return (r["pos"] as Vector3).distance_to(p.v.player_actor.global_position) if r.has("pos") and bool(r.get("alive", false)) else -1.0


## Runs (or walks) along the road to x = `to`; each tick: is the page up, is he hunted? Ends when the page opens.
func run_to(to: float, fast: bool, id: String) -> Dictionary:
	var a := p.v.player_actor
	var out := {"page": false, "hunted_when_it_opened": false, "hunted_ticks": 0, "ticks": 0, "nearest": 99.0, "hunted_on_bridge": 0}
	var t := 0
	var stuck := 0
	var last := a.global_position
	p.raw_key(KEY_W, true)
	if fast:
		p.raw_key(KEY_SHIFT, true)
	while absf(a.global_position.x - to) > 1.0 and t < 60 * 40:
		var d := Vector3(a.global_position.x + (4.0 if to > a.global_position.x else -4.0), 0, C.y) - a.global_position
		p.v.player_ctrl.cam_yaw = atan2(-d.x, -d.z)
		var hunted_before := in_fight()
		if sees_at != INF and a.global_position.x <= sees_at:                   # HARNESS: in this tick the foe has seen him
			sees_at = INF
			var r: Dictionary = (ce.get(&"_targets_by_id") as Dictionary).get(id, {})
			r["aggro"] = true
			r["target_slot"] = 0
			out["seen_at"] = snappedf(a.global_position.x, 0.1)
		await physics_frame
		t += 1
		a.vitals.hp = a.vitals.max_hp                                          # HARNESS
		out.hunted_ticks += int(in_fight())
		out.hunted_on_bridge += int(in_fight() and absf(a.global_position.x - C.x) < 14.5)
		var f := foe_far(id)
		if f >= 0.0:
			out.nearest = minf(out.nearest, f)
		if card_up():
			out.page = true
			out.hunted_when_it_opened = in_fight()
			out["hunted_the_tick_before"] = hunted_before
			out["foe_off"] = snappedf(foe_far(id), 0.1)
			break
		if t % 60 == 0:
			if last.distance_to(a.global_position) < 0.3:
				stuck += 1
				if stuck > 4:
					break
			last = a.global_position
	p.raw_key(KEY_SHIFT, false)
	p.raw_key(KEY_W, false)
	out.ticks = t
	out["x"] = snappedf(a.global_position.x, 0.1)
	return out


func gone(id: String, wolf: bool) -> void:
	if wolf:
		ce.call(&"remove_battle_beast", id)
	else:
		for r: Dictionary in p.foes():
			var q: Dictionary = (ce.get(&"_targets_by_id") as Dictionary).get(String(r.get("id", "")), {})
			q["alive"] = false
			q["aggro"] = false
	var t := 0
	while in_fight() and t < 600:
		await physics_frame
		t += 1


func new_day(at_x: float) -> void:
	ValleyOrientation.pass_minutes(p.v, 24 * 60)
	await p.idle(3.0)
	await p.close_all()
	await down(ground(Vector2(at_x, C.y)))
	await p.close_all()
	await p.idle(1.0)


func do_chase() -> void:
	av = p.v.find_child("RealmArrivals", true, false) as RealmArrivalsView
	ce = p.v.combat_encounters
	var only := ""
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("only="):
			only = s.trim_prefix("only=")
	var rc := av.collectors()
	RealmLawBook.of(p.v.session).pins = {0: ["tolls"]}                            # HARNESS: this realm has the toll in its laws (seed 1 has not)
	await new_day(C.x + 60.0)
	var q := rc.toll_quote(0)
	o_("the toll here: stands %s, %s coppers, due today %s; warden walking: %s; his post %s" % [q.get("stands"), q.get("amount"), rc.toll_asks(0), av.walkers.has("toll_keeper"), str(av._keeper_stand())])
	for how: String in ["calm", "outlaw", "wolf", "ahead", "tick"]:
		if only != "" and how != only:
			continue
		await new_day(C.x + 32.0)
		var a := p.v.player_actor
		var wolf := how in ["wolf", "ahead", "tick"]
		var id := "qa_" + how
		if how == "outlaw":
			var we := ValleyLife.of(p.v).provider("wild") as WildEncounters
			we.stand_at(p.v, "highwaymen", {}, ground(Vector2(a.global_position.x + 4.0, C.y)), 1)
			await p.idle(0.8)
			await p.go(ground(Vector2(a.global_position.x + 4.0, C.y)), 1.8)
			await p.key("E")
			await p.idle(0.8)
			var ids := p.card_ids()
			if ids.has("fight"):
				await p.press_card("fight")
			await p.idle(0.3)
			await p.close_all()
			var f := p.nearest_foe(20.0)
			id = String(f.get("id", ""))
			o_("%s: rows %s, foe '%s'" % [how, str(ids), id])
		elif wolf:
			var like := String(((ce.get(&"_wolves") as Array)[0] as Dictionary)["id"])
			var at := ground(Vector2(a.global_position.x + 9.0, C.y)) if how == "wolf" else ground(Vector2(C.x + 6.0, C.y))
			var rec: Dictionary = ce.call(&"spawn_battle_beast", id, like, "qa", at, at, "Wolf")
			if rec.is_empty():
				o_("%s: NO WOLF could be set" % how)
				continue
			if how == "wolf":
				rec["aggro"] = true                                                # HARNESS: it has seen him
				rec["target_slot"] = 0
		sees_at = -43.0 if how == "tick" else INF                                  # (the warden asks from x = -43.2 on)
		var due := rc.toll_asks(0)
		var asked0 := av.asks.size()
		if how in ["outlaw", "wolf"]:
			var t := 0
			while not in_fight() and t < 300:
				await physics_frame
				t += 1
		var hunted0 := in_fight()
		var got := await run_to(C.x - 34.0, how in ["outlaw", "wolf"], id)
		var wrong: bool = got.page and got.hunted_when_it_opened or how == "calm" and not got.page
		if how in ["outlaw", "wolf"] and (not hunted0 or int(got.hunted_on_bridge) == 0):
			o_("%s: PROVES NOTHING, he was not hunted on the bridge" % how)
		bad += int(wrong)
		o_("%s: toll due %s, warden there %s, hunted at the start %s -> %s%s" % [how, due, av.walkers.has("toll_keeper"), hunted0, str(got), "   <<<<< RED" if wrong else ""])
		if got.page:
			var hp0 := a.vitals.hp
			var bit := 0.0
			for _i in 60 * 6:
				await physics_frame
				bit += maxf(0.0, hp0 - a.vitals.hp)
				a.vitals.hp = a.vitals.max_hp
				hp0 = a.vitals.hp
				if not card_up():
					break
			o_("   the page: '%s' %s; six seconds of it: bitten for %.0f, page still up %s, hunted %s, the foe %.1f m off" % [p.card_text().left(160), str(p.card_ids()), bit, card_up(), in_fight(), foe_far(id)])
		await p.close_all()
		if how != "calm":
			if how == "ahead" and not got.page:
				o_("   he is over; the foe %.1f m off, hunted %s" % [foe_far(id), in_fight()])
			await gone(id, wolf)
			await p.idle(2.0)
			var quiet := card_up()
			var due2 := rc.toll_asks(0)
			var back := await run_to(C.x + 30.0, false, "")
			o_("   the foe is gone (hunted %s); the page at once %s; the toll still due %s; he walks back: %s; asked in all %d time(s)" % [in_fight(), quiet, due2, str(back), av.asks.size() - asked0])
			await p.close_all()
	o_("RED %d" % bad)
