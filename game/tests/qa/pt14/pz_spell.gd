extends "res://tests/qa/pt14/pz_hall.gd"
## QA, the lead's letter of 30 December: a spell in the town's own hall is seen, by keys (the Flagon's old room: pz_spell_old.gd). And a fall in
## a dungeon of the country. part=
##   spell  the staff in hand (HARNESS), 5, his eyes on a guest four metres off, G; what is new in the picture while it flies and bursts, whom it
##          reaches, who answers; then the same at the boards
##   fire   eight flames at the boards, and a minute of looking
##   fall   down the nearest mouth with dwellers (HARNESS: set down before it), E, he lets himself be felled (HARNESS: his health low):
##          where he wakes, with how much health, what it cost, what he is told; he walks, and E takes him down again
var new_ := {}
var ends_: Array = []


func seen_(n: Node) -> void:
	if n.has_signal(&"impacted"):
		n.connect(&"impacted", func(h: Dictionary) -> void:
			var at: Vector3 = h.get("position", h.get("pos", Vector3.INF))
			ends_.append("%.1f m from him, on %s (%s)" % [at.distance_to(p.v.player_actor.global_position), str(h.get("collider", "?")).left(60), h.get("target_id", "")]))
	if n is GeometryInstance3D or n is Light3D or n is CPUParticles3D or n is GPUParticles3D:
		var k := "%s:%s" % [n.get_class(), String(n.name).rstrip("0123456789@_").left(24)]
		new_[k] = int(new_.get(k, 0)) + 1


func do_spell() -> void:
	var bow := Array(OS.get_cmdline_user_args()).has("with=bow")                   # with=bow: the same with an arrow, drawn a full second
	p.v.valley_gear.lend_practice_arms("Ser Aldric", "throw" if bow else "staff")   # HARNESS
	var street := Array(OS.get_cmdline_user_args()).has("street")
	if not street:
		await into()
	var a := p.v.player_actor
	for _q in 8:
		if inhand().contains("bow" if bow else "staff"):
			break
		await p.key("Q")
		await p.idle(1.0)
	var sp: ValleySpellCaster = p.v._valley_spells()
	var said: Array = []
	sp.cast_submitted.connect(func(_s: int, r: Dictionary) -> void: said.append(str(r).left(160)))
	sp.cast_refused.connect(func(_s: int, s2: String, why: String) -> void: said.append("%s refused: %s" % [s2, why]))
	var tf: TownFighters = p.v.town_fighters()
	var gs := (guests() if not street else p.v.ai_director.residents.agents.filter(func(x: ValleyResidents.Agent) -> bool: return x.phase == ValleyResidents.PH_AT and not bool(p.v.world.landscape.call(&"in_tavern", x.pos)) and absf(x.pos.y - w.ground_y_at(x.pos.x, x.pos.z)) < 0.6)).filter(func(g: ValleyResidents.Agent) -> bool: return g.age == "adult" and not String(g.key).contains("marta"))
	o_("in hand %s; ready '%s'" % [inhand(), sp.element_of(0)])
	var law := ValleyLaw.of(p.v.session)
	var who := ""
	for s2: String in OS.get_cmdline_user_args():
		if s2.begins_with("who="):
			who = s2.trim_prefix("who=")
	for what_: String in (["the boards", "a guest", "a guest again"] if who == "" else ["a guest", "a guest once more", "a guest a third time"]):
		var at := a.global_position + Vector3(sin(a.face_yaw), 0, cos(a.face_yaw)) * 3.0
		var g: ValleyResidents.Agent = null
		if what_ != "the boards":
			gs.sort_custom(func(x: ValleyResidents.Agent, y: ValleyResidents.Agent) -> bool: return x.pos.distance_to(a.global_position) < y.pos.distance_to(a.global_position))
			g = gs[0]
			for g2: ValleyResidents.Agent in gs:
				if who != "" and String(g2.key).contains(who):
					g = g2
			if street:
				await p.go(g.pos, 3.0)
			else:
				await leg(g.key, g.pos, 3.0)
			at = g.pos + Vector3(0, 1.0, 0)
		await aim(at)                                                           # (not 5: the lent staff itself lies in that cell)
		said.clear()
		new_.clear()
		var n0 := p.toasts.size()
		ends_.clear()
		node_added.connect(seen_)
		if bow:
			p.mouse(MOUSE_BUTTON_LEFT, true)
			await p.idle(1.1)
			await aim(at)
			p.mouse(MOUSE_BUTTON_LEFT, false)
		else:
			p.raw_key(KEY_G, true)
			await p.idle(0.2)
			p.raw_key(KEY_G, false)
		await p.idle(2.5)
		node_added.disconnect(seen_)
		o_("   what flew came down: %s" % str(ends_))
		if g != null:
			o_("   %s now: %s; the aim %s" % [g.key, str(p.v.combat_encounters.get_target_status("resident:%d" % g.eid)).left(200), str(p.v._player_aim_ray()).left(260)])
		o_("at %s (%s, %.1f m): cast %s; NEW IN THE PICTURE %s; bodies %s; bounty %d; told %s; deeds %s; panel '%s'" % [what_, g.key if g != null else "", at.distance_to(a.global_position), str(said), str(new_), bodies(tf), law.bounty(0), str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text).left(140))), str((p.v.session.deeds.log as Array).slice(-4).map(func(x: Dictionary) -> String: return String(x.get("kind", "")))), p.panel()])
		await p.idle(3.0)
		await p.close_all()


## Eight flames at the nearest table or stall, and a minute of looking: does anything burn, is it said, does somebody come with a bucket?
func do_fire() -> void:
	p.v.valley_gear.lend_practice_arms("Ser Aldric", "staff")                      # HARNESS
	var street := Array(OS.get_cmdline_user_args()).has("street")
	if not street:
		await into()
	var a := p.v.player_actor
	for _q in 8:
		if inhand().contains("staff"):
			break
		await p.key("Q")
		await p.idle(1.0)
	var sp: ValleySpellCaster = p.v._valley_spells()
	var sites: Array = []
	sp.site_added.connect(func(x: Variant) -> void: sites.append(str((x as Object).get(&"id")) if x is Object else str(x)))
	var law := ValleyLaw.of(p.v.session)
	var at := a.global_position + Vector3(sin(a.face_yaw), -0.25, cos(a.face_yaw)) * 2.5
	node_added.connect(seen_)
	new_.clear()
	for k in 8:
		sp.will_of(int(a.actor_id))["cur"] = sp.will_of(int(a.actor_id))["max"]       # HARNESS
		await aim(at)
		p.raw_key(KEY_G, true)
		await p.idle(0.2)
		p.raw_key(KEY_G, false)
		await p.idle(1.6)
		await p.close_all()
	o_("eight flames: came down %s; matter sites %s; new in the picture %s" % [str(ends_), str(sites), str(new_)])
	new_.clear()
	for m in 6:
		await p.idle(10.0)
		o_("   +%d s: new in the picture %s; sites %s; bounty %d; hp %d; told %s; panel '%s'" % [(m + 1) * 10, str(new_), str(sites), law.bounty(0), roundi(a.vitals.hp), str(p.toasts.slice(-3).map(func(x: Dictionary) -> String: return String(x.text).left(110))), p.panel()])
		new_.clear()
		await p.close_all()


func do_fall() -> void:
	var rd := ValleySiteDungeons.new(w)
	var best := {}
	var bd := INF
	for e: Dictionary in w.region.design.entrances:
		var s := int(e.get("slot", 0))
		var site := rd.site_for_slot(s) if s > 0 else {}
		if site.is_empty():
			continue
		var on0 := 0
		for pk: Dictionary in (site.plan.occupants as Dictionary).get("packs", []):
			on0 += int(int(pk.get("level", 0)) == 0)
		var d := (e.mouth as Vector2).length()
		if on0 >= 2 and d < bd:
			bd = d
			best = e
	if best.is_empty():
		o_("no mouth with dwellers")
		return
	var m: Vector2 = best.mouth
	var od: Vector2 = best.get("out", (m - (best.pos as Vector2)).normalized())
	for round_ in 2:
		if round_ == 0:
			await down(ground(m + od * 7.0))
		var a := p.v.player_actor
		var gone := false
		for _t in 6:
			await p.walk_keys(Vector3(m.x, 0, m.y), 1.0, 6.0)
			p.look_at(Vector3(m.x, a.global_position.y, m.y))
			await p.idle(0.5)
			var pr := p.hud_prompt()
			await p.key("E")
			for _w in 40:
				await p.idle(0.5)
				if p.v._in_dungeon or p.v._is_any_modal_open():
					break
			o_("before the mouth '%s': '%s' -> below %s; %s" % [best.get("id", ""), pr, p.v._in_dungeon, p.card_text().left(120)])
			if p.v._in_dungeon:
				gone = true
				break
			await p.close_all()
		if not gone or round_ == 1:
			return
		await p.idle(3.0)
		await p.close_all()
		a = p.v.player_actor
		var t0: int = p.tick()
		var pu := p.purse()
		var n0 := p.toasts.size()
		var seq := int(p.v.get(&"_defeat_seq"))
		a.vitals.hp = 12.0                                                          # HARNESS
		var t := 0
		while int(p.v.get(&"_defeat_seq")) == seq and t < 120:
			var f := p.nearest_foe(60.0)
			if not f.is_empty() and a.global_position.distance_to(f["pos"]) > 1.6:
				await p.walk_keys(f["pos"], 1.2, 3.0)
			else:
				await p.idle(1.0)
			t += 1
		o_("felled: %s (hp %.0f, foe near %s)" % [int(p.v.get(&"_defeat_seq")) != seq, a.vitals.hp, not p.nearest_foe(20.0).is_empty()])
		var tt := Time.get_ticks_msec()
		while Time.get_ticks_msec() - tt < 60000 and (p.v._in_dungeon or p.v.player_actor.is_down()):
			await p.idle(0.5)
		await p.idle(3.0)
		a = p.v.player_actor
		o_("he wakes: below %s, down %s, health %.0f of %.0f (%.0f%%), %.1f m from the mouth, %.1f hours later, purse %d -> %d; told %s; panel '%s' %s" % [p.v._in_dungeon, a.is_down(), a.vitals.hp, a.vitals.max_hp, 100.0 * a.vitals.hp / a.vitals.max_hp, Vector2(a.global_position.x, a.global_position.z).distance_to(m), (p.tick() - t0) / 60.0, pu, p.purse(), str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text).left(200))), p.panel(), p.card_text().left(300)])
		await p.close_all()
		for k in 5:
			await fit_("the fall, try %d (held by the ground %s, a loading card %s, a page %s, state %s, on the floor %s, at %s, tree paused %s)" % [k + 1, w.is_held(a), (p.j.launcher as RealmLauncher).is_veiled(), p.v._is_any_modal_open(), a.fsm.state, a.is_on_floor(), str(a.global_position.snappedf(0.1)), paused])
			o_("   on the screen: %s" % " | ".join(on_screen()).left(260))
			await p.idle(6.0)
