extends "res://tests/qa/pt14/pz_things.gd"
## QA AUDIT_13, the lead's letter with the batch: in Belorgard's street by day and at midnight, by keys. part=
##   strike    he strikes a grown neighbour with his own sword until they go down: the warning first, the wound, who helps, who runs for the
##             watch, who comes, what the page asks; he pays by its button; the page goes, he walks; the one struck gets up again
##   look      between two people, two stalls, a person and a board: he turns his eyes from one to the other; do the words follow them?
##   shop      a stall by day: E, buys one thing, sells one thing, Esc, walks
##   midnight  three nights: F5 a little before twelve, F9 a few seconds after; every quest of his journal and of the world the same?


func quests_now() -> Dictionary:
	var out := {}
	var ql: Variant = p.v.session.quest_log
	for st: String in ["active", "settled", "done", "failed"]:
		for e: Dictionary in ql.get_entries(0, st):
			out[str(e.get("quest_id", e.get("title", "?")))] = "%s/%s %s" % [st, e.get("state_token", e.get("state", "?")), e.get("title", "")]
	return out


func differs(x: Dictionary, y: Dictionary) -> Array:
	var out: Array = []
	for k: Variant in x:
		if str(y.get(k, "(none)")) != str(x[k]):
			out.append("%s: %s -> %s" % [k, x[k], y.get(k, "(none)")])
	for k: Variant in y:
		if not x.has(k):
			out.append("%s: (none) -> %s" % [k, y[k]])
	return out


func do_midnight() -> void:
	var b := ValleyDeeds.NOTICE_BOARD_POS
	await p.go(Vector3(b.x, 0, b.z), 1.6)
	await p.key("E")
	await p.idle(1.0)
	for bt: Button in root.find_children("*", "Button", true, false):
		if bt.is_visible_in_tree() and not bt.disabled and bt.text.containsn("take on"):
			o_("takes '%s'" % bt.text)
			bt.pressed.emit()
			await p.idle(1.0)
			break
	await p.close_all()
	for night in 3:
		ValleyOrientation.pass_minutes(p.v, int(fposmod(23.75 - float(p.v.atmosphere_rig.get_hour()), 24.0) * 60.0))       # HARNESS: a quarter to twelve
		await p.idle(3.0)
		await p.close_all()
		var t := Time.get_ticks_msec()
		while float(p.v.atmosphere_rig.get_hour()) > 12.0 and float(p.v.atmosphere_rig.get_hour()) < 23.93 and Time.get_ticks_msec() - t < 60000:
			await p.idle(0.2)
		var at0 := p.clock_str()
		var q0 := quests_now()
		var pu := p.purse()
		var said: String = await p.save_key()
		var d0 := p.clock_str()
		while float(p.v.atmosphere_rig.get_hour()) > 12.0 and Time.get_ticks_msec() - t < 120000:
			await p.idle(0.1)
		var after: float = [0.0, 2.0, 5.0][night]
		await p.idle(after)
		var q1 := quests_now()
		var at1 := p.clock_str()
		var back: String = await load_key_()
		await p.idle(6.0)
		var q2 := quests_now()
		o_("night %d: saved %s (%s; done %s), loaded %s, %.0f s after twelve (%s): is %s. In that night %d quests changed. AFTER THE LOAD %d differ from the save %s; purse %d -> %d" % [night + 1, at0, said, d0, at1, after, back, p.clock_str(), differs(q0, q1).size(), differs(q0, q2).size(), str(differs(q0, q2)).left(500), pu, p.purse()])
		await p.idle(20.0)
		var q3 := quests_now()
		o_("   20 s later: %s" % str(differs(q2, q3)).left(400))


func nearest_grown() -> Dictionary:
	var best := {}
	var h := p.v.player_actor.global_position
	for o: Dictionary in p.v._deeds_presenter().observers():
		if String(o.get("age", "adult")) == "child":
			continue
		if best.is_empty() or h.distance_to(o.pos) < h.distance_to(best.pos):
			best = o
	return best


func do_strike() -> void:
	var a := p.v.player_actor
	var law := ValleyLaw.of(p.v.session)
	var o := {}
	for q: Dictionary in p.v._deeds_presenter().observers():                 # skip=N: the N nearest left out
		pass
	var skip := 0
	for s2: String in OS.get_cmdline_user_args():
		if s2.begins_with("skip="):
			skip = int(s2.trim_prefix("skip="))
	var li: Array = p.v._deeds_presenter().observers().filter(func(q: Dictionary) -> bool: return String(q.get("age", "adult")) != "child")
	li.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return a.global_position.distance_to(x.pos) < a.global_position.distance_to(y.pos))
	o = li[mini(skip, li.size() - 1)]
	var id := str(o.id)
	await p.go(o.pos, 1.7, true)
	o_("before %s, in hand %s" % [p.v.session.deeds.store.first_name(int(id)) if id.is_valid_int() else id, inhand()])
	var n0 := p.toasts.size()
	var tf: TownFighters = p.v.town_fighters()
	var down_at := -1
	for k in 12:
		o = {}
		for q: Dictionary in p.v._deeds_presenter().observers():
			if str(q.id) == id:
				o = q
		var row := {}
		if tf != null and not tf.rows.is_empty():
			row = tf.rows.values()[0]
		var at: Vector3 = o.get("pos", a.global_position)
		var body: Variant = (row.get("f", {}) as Dictionary).get("actor") if not row.is_empty() else null
		if body is Node3D and is_instance_valid(body):
			at = (body as Node3D).global_position
		if a.global_position.distance_to(at) > 1.9:
			await p.walk_keys(at, 1.3, 3.0, true)
		for q: Dictionary in p.v._deeds_presenter().observers():           # (he has walked on meanwhile)
			if str(q.id) == id and not (body is Node3D and is_instance_valid(body)):
				at = q.pos
		p.look_at(at)
		a.vitals.stamina = 100.0                                          # HARNESS
		for _i in 8:
			await physics_frame
		var sw := a.fsm.swing_id
		var who_ := tf._before(a, "")
		var res := tf._res()
		var held := "?"
		var nd := INF
		for ag0: ValleyResidents.Agent in res.agents:
			var dd := Vector2(ag0.pos.x - at.x, ag0.pos.z - at.z).length()
			if dd < nd:
				nd = dd
				held = "nearest agent %s %.1f m from him, phase %s, held by %s" % [ag0.key, dd, ag0.phase, str(res.external_hold.get(ag0.eid, "nobody"))]
		for ag: ValleyResidents.Agent in res.agents:
			if Vector2(ag.pos.x - at.x, ag.pos.z - at.z).length() < 0.6:
				held = "%s phase %s, held by %s, summoned %s, age %s" % [ag.key, ag.phase, str(res.external_hold.get(ag.eid, "nobody")), ag.summoned, ag.age]
		p.mouse(MOUSE_BUTTON_LEFT, true)
		for _i in 8:
			await physics_frame
		p.mouse(MOUSE_BUTTON_LEFT, false)
		await p.idle(0.8)
		o_("   (%.1f m off; %s; the town's rule sees before him %s; swings +%d; a foe near: %s)" % [a.global_position.distance_to(at), held, who_.key if who_ != null else "nobody", a.fsm.swing_id - sw, tf._foe_at(a.global_position)])
		o_("blow %d: bodies %s; bounty %d; hp %d; told %s; panel '%s'" % [k + 1, bodies(tf), law.bounty(0), roundi(a.hp), str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text).left(110))), p.panel()])
		n0 = p.toasts.size()
		if bodies(tf).contains("DOWN") or p.panel() != "":
			down_at = k
			break
	for s in 16:
		await p.idle(5.0)
		o_("+%d s: bodies %s; runs %s; bounty %d; hp %d; panel '%s'; screen %s" % [(s + 1) * 5, bodies(tf), str(tf.runs.values().map(func(x: Dictionary) -> String: return String(x.get("what", "?")))) if tf != null else "?", law.bounty(0), roundi(a.hp), p.panel(), " | ".join(on_screen().filter(func(x: String) -> bool: return x.length() > 24)).left(300)])
		if p.panel() != "":
			break
	if p.panel() != "":
		var pu := p.purse()
		var hit := ""
		for x: Button in root.find_children("*", "Button", true, false):
			if x.is_visible_in_tree() and not x.disabled and x.text.containsn("pay the fine"):
				hit = x.text
				x.pressed.emit()
				break
		await p.idle(2.0)
		o_("he presses '%s': purse %d -> %d, bounty %d, panel '%s'" % [hit, pu, p.purse(), law.bounty(0), p.panel()])
		await p.idle(6.0)
		o_("6 s later: panel '%s'" % p.panel())
	var f0 := a.global_position
	await p.walk_keys(f0 + Vector3(5, 0, 3), 1.0, 5.0)
	o_("he walks %.1f m; panel '%s'" % [f0.distance_to(a.global_position), p.panel()])
	await p.idle(30.0)
	o_("half a minute later: bodies %s, the one struck is about: %s" % [bodies(tf), p.v._deeds_presenter().observers().any(func(q: Dictionary) -> bool: return str(q.id) == id)])


func bodies(tf: TownFighters) -> String:
	if tf == null:
		return "(not found)"
	var out: Array = []
	for r: Dictionary in tf.rows.values():
		var f: Dictionary = r.get("f", {})
		var b: Variant = f.get("actor")
		out.append("%s%s%s hp %.0f %s" % [(r.a as Object).get("key"), " GUARD" if bool(r.get("guard", false)) else "", " DOWN" if b is RigActor and is_instance_valid(b) and (b as RigActor).is_down() else "", float((b as RigActor).hp) if b is RigActor and is_instance_valid(b) else -1.0, String(f.get("state", ""))])
	return str(out)


func do_look() -> void:
	var a := p.v.player_actor
	var ok := 0
	var n := 0
	var bad: Array = []
	for _t in 14:
		var obs: Array = p.v._deeds_presenter().observers()
		var pair: Array = []
		for i in obs.size():
			for j in range(i + 1, obs.size()):
				var d := (obs[i].pos as Vector3).distance_to(obs[j].pos)
				if d > 1.2 and d < 3.2:
					pair.append([obs[i], obs[j]])
		if pair.is_empty():
			await p.idle(5.0)
			continue
		var pr: Array = pair[(_t * 7) % pair.size()]
		var x: Vector3 = pr[0].pos
		var y: Vector3 = pr[1].pos
		var mid := (x + y) * 0.5
		var across := Vector3(-(y - x).z, 0, (y - x).x).normalized()
		await p.teleport(mid + across * 1.6)                                # HARNESS: set down before the two
		for who: Dictionary in [pr[0], pr[1], pr[0]]:
			var now: Vector3 = who.pos
			for q: Dictionary in p.v._deeds_presenter().observers():
				if str(q.id) == str(who.id):
					now = q.pos
			p.look_at(now)
			await p.idle(0.7)
			var words := p.hud_prompt()
			var t: Dictionary = p.v.interact_target()
			n += 1
			var nm_: String = p.v.session.deeds.store.first_name(int(str(who.id))) if str(who.id).is_valid_int() else str(who.id)
			var right: bool = words.contains(nm_)
			var other: String = p.v.session.deeds.store.first_name(int(str((pr[1] if who == pr[0] else pr[0]).id)))
			ok += int(right)
			if not right:
				bad.append("looks at %s, beside %s (%.1f m): '%s' %s" % [nm_, other, a.global_position.distance_to(now), words, str(t.get("kind", ""))])
		if n >= 24:
			break
	o_("the words follow his eyes %d of %d; else: %s" % [ok, n, str(bad).left(2500)])


func do_shop() -> void:
	var a := p.v.player_actor
	var found := 0
	for k in 24:
		var ang := k * TAU / 4.0
		var st: Vector3 = p.v._deeds_presenter().stall_front_at(k / 4, 0.0)
		await p.teleport(st + Vector3(sin(ang), 0, cos(ang)) * 0.9)
		p.look_at(st + Vector3(-sin(ang), 0, -cos(ang)))
		await p.idle(0.7)
		if p.hud_prompt().containsn("trade") or p.hud_prompt().containsn("stall"):
			found += 1
			break
	o_("at the stall: '%s'" % p.hud_prompt())
	await p.key("E")
	await p.idle(1.2)
	o_("page '%s': %s" % [p.panel(), (p.card_text() + " | " + " | ".join(on_screen())).left(1200)])
	for want_: Array in [["Buy"], ["Sell"]]:
		var it0 := p.items()
		var pu := p.purse()
		var hit := ""
		for _t in 2:                                                       # (a row; or a tab, and the row under it)
			var now: Button = null
			for x: Variant in root.find_children("*", "Button", true, false):
				if now == null and is_instance_valid(x) and (x as Button).is_visible_in_tree() and not (x as Button).disabled and (x as Button).text.begins_with(want_[0]) and not hit.contains((x as Button).text):
					now = x
			if now == null or p.purse() != pu:
				break
			hit += now.text + " > "
			now.pressed.emit()
			await p.idle(1.0)
		o_("%s: pressed '%s': purse %d -> %d, %s" % [want_[0], hit.left(300), pu, p.purse(), p._dict_diff(it0, p.items()).left(300)])
	await p.close_all()
	var f0 := a.global_position
	await p.walk_keys(f0 + Vector3(-4, 0, 4), 1.0, 5.0)
	o_("after it he walks %.1f m, panel '%s'" % [f0.distance_to(a.global_position), p.panel()])


func on_screen() -> Array:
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
		if t.length() > 1 and not out.has(t):
			out.append(t)
	return out
