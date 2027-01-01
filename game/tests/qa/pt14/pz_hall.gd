extends "res://tests/qa/pt14/pz_street.gd"
## QA, the lead's letter of 30 December: the Flagon's OWN HALL in the town, where every new journey spends its evening. HARNESS: set to half
## past seven in the evening, before the door. part=
##   walk   in by the open door; to the bar, behind it, the pot, the cask, the book, the dice, the songs, the highest floor he can reach and
##          down; round the people. CAUGHT: under 0.12 m in half a second with W down. Then the sit key by two tables and four blows beside one
##   pages  each thing of the hall by E and by its card's rows (arrows, Enter)
##   kill   he goes for a guest with his sword till they lie, twice more by a press of its own, and 60 s of who does what; who=<key>
##   seat   he goes to the free places on the hall's benches, reads the words, sits by the key and gets up by it or by W
##   bar    what E means at the Flagon's bar: the bed's page, from there the house's own page, its name and keeper, its beds and wares, Esc,
##          he walks, E again; other places round the bar where the key may mean another house
##   comp   comp=N (0 to 4) companions walk with him (HARNESS: put into the party), and he asks for a bed at the bar by E, as he would
const STEP := 0.15
var caught := 0


func do_walk() -> void:
	await into()
	var hall := FlagonHall.of(p.v)
	var fam := ValleyFamily.of(p.v)
	for g: Array in [["the bar", FlagonDoor.of(p.v).rest_point(Vector3.ZERO), 0.4], ["the kettle", hall.at("kettle"), 1.2], ["the cask", hall.at("cask"), 1.2], ["the book", hall.at("book"), 1.2], ["the dice", fam.table_pos, 1.2], ["the songs", fam.stage_pos, 1.2]]:
		await leg(g[0], g[1], g[2])
	var fl := flood()
	var top := Vector3(0, -INF, 0)
	var low := Vector3(0, INF, 0)
	var bar_far := Vector3.INF
	var bar: Vector3 = hall.at("cask")
	for c: Vector2i in fl:
		var q: Vector3 = fl[c][0]
		if q.y > top.y:
			top = q
		if q.y < low.y:
			low = q
	var floor_ := float(FlagonDoor.of(p.v).entry()["floor_y"])
	o_("he can reach %d spots within the walls; the highest floor %.1f m, the lowest %.1f m from the hall's" % [fl.size(), top.y - floor_, low.y - floor_])
	if top.y - floor_ > 1.0:
		await leg("up the stair", top, 0.3)
		await leg("down again", FlagonDoor.of(p.v).rest_point(Vector3.ZERO), 0.5)
	var marta: Vector3 = who_pos("marta")
	if marta.is_finite():
		await leg("to Marta behind her bar", marta, 0.7)
	await sit_()
	await blows()
	o_("CAUGHT %d times" % caught)


func into() -> void:
	var hour := 19.5                                                             # hour=12: another hour of the day
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("hour="):
			hour = float(s.trim_prefix("hour="))
	ValleyOrientation.pass_minutes(p.v, int(fposmod(hour - float(p.v.atmosphere_rig.get_hour()), 24.0) * 60.0))      # HARNESS
	await p.idle(3.0)
	await p.close_all()
	var e := FlagonDoor.of(p.v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	await p.teleport(door + od * 3.0)
	await p.idle(1.0)
	await p.walk_keys(door - od * 1.6, 0.4, 8.0)
	await p.idle(1.0)
	o_("in by the door: in the hall %s, own hall %s, in '%s'; %d people about: %s" % [in_hall(), FlagonDoor.of(p.v).own_hall(), (p.j.launcher as RealmLauncher).active_scene_id, guests().size(), str(guests().map(func(g: ValleyResidents.Agent) -> String: return g.key))])


func in_hall() -> bool:
	return bool(p.v.world.landscape.call(&"in_tavern", p.v.player_actor.global_position))


func guests() -> Array:
	return p.v.ai_director.residents.agents.filter(func(g: ValleyResidents.Agent) -> bool: return bool(p.v.world.landscape.call(&"in_tavern", g.pos)))


func who_pos(k: String) -> Vector3:
	for g: ValleyResidents.Agent in guests():
		if String(g.key).contains(k):
			return g.pos
	return Vector3.INF


## Everywhere he can come from here on his feet, over steps, round the people: cell -> [place, from].
func flood(cap_n := 9000) -> Dictionary:
	var a := p.v.player_actor
	var sp := a.get_world_3d().direct_space_state
	var gs: Array = guests().map(func(g: ValleyResidents.Agent) -> Vector3: return g.pos)
	var cap := CapsuleShape3D.new()
	cap.radius = RigActor.RADIUS + 0.02
	cap.height = 1.3
	var o := a.global_position
	var out := {Vector2i.ZERO: [o, Vector2i.ZERO]}
	var line: Array[Vector2i] = [Vector2i.ZERO]
	var i := 0
	while i < line.size() and i < cap_n:
		var c := line[i]
		i += 1
		var from: Vector3 = out[c][0]
		for n: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var k := c + n
			if out.has(k):
				continue
			var q := Vector3(o.x + k.x * STEP, from.y, o.z + k.y * STEP)
			var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, 0.45, 0), q - Vector3(0, 0.45, 0), 1, [a.get_rid()]))
			if hit.is_empty():
				continue
			q.y = (hit.position as Vector3).y
			if not bool(p.v.world.landscape.call(&"in_tavern", Vector3(q.x, o.y, q.z))):
				continue
			if gs.any(func(g: Vector3) -> bool: return absf(g.y - q.y) < 1.2 and Vector2(g.x - q.x, g.z - q.z).length() < 0.5):
				continue
			var qp := PhysicsShapeQueryParameters3D.new()
			qp.shape = cap
			qp.collision_mask = 1
			qp.exclude = [a.get_rid()]
			qp.transform = Transform3D(Basis.IDENTITY, q + Vector3(0, 0.3 + 0.65, 0))
			if sp.intersect_shape(qp, 1).is_empty():
				out[k] = [q, c]
				line.append(k)
	return out


func leg(name_: String, to: Vector3, stop: float) -> void:
	var a := p.v.player_actor
	var left := INF
	for _t in 2:
		var fl := flood()
		var end := Vector2i.ZERO
		var near := INF
		for c: Vector2i in fl:
			var q: Vector3 = fl[c][0]
			var d := Vector2(q.x - to.x, q.z - to.z).length() + (absf(q.y - to.y) if absf(q.y - to.y) > 0.8 else 0.0)
			if d < near:
				near = d
				end = c
		var pts: Array[Vector3] = []
		while end != Vector2i.ZERO:
			pts.push_front(fl[end][0])
			end = fl[end][1]
		var cut := pts.size()
		for i in pts.size():
			if Vector2(pts[i].x - to.x, pts[i].z - to.z).length() < stop and absf(pts[i].y - to.y) < 0.8:
				cut = i + 1
				break
		pts = pts.slice(0, cut)
		var k := 0
		var t := 0
		var last := a.global_position
		var here := 0
		p.raw_key(KEY_W, true)
		while k < pts.size() and t < 60 * 20 and here < 3 and not p.v._is_any_modal_open():
			for j in range(mini(k + 6, pts.size() - 1), k - 1, -1):
				if Vector2(pts[j].x - a.global_position.x, pts[j].z - a.global_position.z).length() < 0.28:
					k = j + 1
					break
			if k >= pts.size():
				break
			var d2 := pts[mini(k + 1, pts.size() - 1)] - a.global_position
			p.v.player_ctrl.cam_yaw = atan2(-d2.x, -d2.z)
			await physics_frame
			t += 1
			if t % 30 == 0:
				if last.distance_to(a.global_position) < 0.12:
					here += 1
					caught += 1
					o_("   CAUGHT on the way to %s at %s: %s; people near %s   <<<<<" % [name_, str(a.global_position.snappedf(0.01)), holds(d2), str(guests().filter(func(g: ValleyResidents.Agent) -> bool: return g.pos.distance_to(a.global_position) < 1.2).map(func(g: ValleyResidents.Agent) -> String: return g.key))])
					k += 2
				last = a.global_position
		p.raw_key(KEY_W, false)
		await p.idle(0.2)
		if p.v._is_any_modal_open():
			o_("   a page opens on the way: %s" % p.panel())
			await p.close_all()
		left = Vector2(a.global_position.x - to.x, a.global_position.z - to.z).length()
		if left < stop + 0.4:
			break
	p.look_at(to)
	await p.idle(0.5)
	o_("%s: %s, %.1f m from it, %.1f m high; the words: '%s'" % [name_, "there" if left < stop + 0.6 else "NOT THERE   <<<<<", left, a.global_position.y - float(FlagonDoor.of(p.v).entry()["floor_y"]), p.hud_prompt()])


func holds(d: Vector3) -> String:
	var a := p.v.player_actor
	var out: Array = []
	for i in a.get_slide_collision_count():
		var c := a.get_slide_collision(i)
		if c.get_normal().y < 0.7:
			out.append("%s %.2f m up" % [(c.get_collider() as Node).name if c.get_collider() is Node else "?", c.get_position().y - a.global_position.y])
	return "touches %s" % str(out)


func sit_() -> void:
	var a := p.v.player_actor
	var used: Array = []
	for g: ValleyResidents.Agent in guests():
		if used.size() >= 2 or g.phase != ValleyResidents.PH_AT or String(g.key).contains("marta") or used.any(func(u: Vector3) -> bool: return u.distance_to(g.pos) < 2.0):
			continue
		used.append(g.pos)
		await leg("the table of " + g.key, g.pos, 0.9)
		await p.key("X", 4)
		await p.idle(2.2)
		o_("   the sit key beside %s: sitting '%s', on a bench %s, %.2f m from them; the words '%s'" % [g.key, a.sitting, a.bench != null, a.global_position.distance_to(g.pos), p.hud_prompt()])
		var f := a.global_position
		for deg: float in [180.0, 90.0, 180.0]:
			p.v.player_ctrl.cam_yaw += deg_to_rad(deg)
			p.raw_key(KEY_W, true)
			await p.idle(1.3)
			p.raw_key(KEY_W, false)
			if f.distance_to(a.global_position) > 0.4:
				break
		var held := f.distance_to(a.global_position) < 0.3
		caught += int(held)
		o_("   up by W: sitting '%s', %.2f m gone%s" % [a.sitting, f.distance_to(a.global_position), "   <<<<< HELD" if held else ""])


func blows() -> void:
	var a := p.v.player_actor
	var tb := ValleyFamily.of(p.v).table_pos
	var law := ValleyLaw.of(p.v.session)
	await leg("beside the dice table", tb, 1.1)
	for turn in 4:
		p.v.player_ctrl.cam_yaw = turn * PI / 2.0
		await p.idle(0.3)
		a.vitals.stamina = 100.0
		var near := guests().filter(func(g: ValleyResidents.Agent) -> bool: return g.pos.distance_to(a.global_position) < 2.8 and Vector3(g.pos.x - a.global_position.x, 0, g.pos.z - a.global_position.z).normalized().dot(Vector3(-sin(p.v.player_ctrl.cam_yaw), 0, -cos(p.v.player_ctrl.cam_yaw))) > 0.4)
		if not near.is_empty():
			o_("   blow %d left out: %s sits there" % [turn + 1, near[0].key])
			continue
		var s0 := a.fsm.swing_id
		var n0 := p.toasts.size()
		p.mouse(MOUSE_BUTTON_LEFT, true)
		for _i in 7:
			await physics_frame
		p.mouse(MOUSE_BUTTON_LEFT, false)
		var st := {}
		for _i in 55:
			await physics_frame
			st[a.fsm.state] = int(st.get(a.fsm.state, 0)) + 1
		o_("   blow %d: swings +%d, ticks by state %s, told %s, bounty %d" % [turn + 1, a.fsm.swing_id - s0, str(st), str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text).left(90))), law.bounty(0)])


## Each thing by E; then every row of its card by Down and Enter (a row that sleeps or leaves is left out); the purse; and he walks after.
func do_pages() -> void:
	await into()
	var hall := FlagonHall.of(p.v)
	var fam := ValleyFamily.of(p.v)
	for g: Array in [["the kettle", hall.at("kettle")], ["the cask", hall.at("cask")], ["the book", hall.at("book")], ["the dice", fam.table_pos], ["the songs", fam.stage_pos], ["the bar", FlagonDoor.of(p.v).rest_point(Vector3.ZERO)]]:
		await leg(g[0], g[1], 1.1 if g[0] != "the bar" else 0.4)
		if g[0] == "the bar":
			p.look_at(hall.at("bed"))
			await p.idle(0.5)
		await p.key("E")
		await p.idle(1.0)
		var ids := p.card_ids()
		o_("%s by E: page '%s', rows %s: %s" % [g[0], p.panel(), str(ids), " | ".join(on_screen()).left(420)])
		for i in mini(ids.size(), 5):
			var id := String(ids[i])
			if ["sleep", "night", "room", "leave", "close", "wait"].any(func(w0: String) -> bool: return id.contains(w0)):
				continue
			if not p.card_ids().has(id):
				break
			var card: Control = p.v.hud_orchestrator.interaction_card
			var bt := card.call(&"choice_button", id) as Button
			if bt == null or bt.disabled:
				o_("   '%s' is off" % id)
				continue
			var tx := bt.text
			for _d in 10:
				if root.gui_get_focus_owner() == bt:
					break
				p.raw_key(KEY_DOWN, true)
				await p.frames(3)
				p.raw_key(KEY_DOWN, false)
				await p.frames(4)
			var on_it: bool = root.gui_get_focus_owner() == bt
			var pu := p.purse()
			var n0 := p.toasts.size()
			await p.key("ENTER")
			await p.idle(1.0)
			o_("   '%s' (by the arrows %s): purse %d -> %d; told %s; now '%s'" % [tx, on_it, pu, p.purse(), str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text).left(160))), p.card_text().left(200)])
		await p.close_all()
		var f := p.v.player_actor.global_position
		var best := 0.0
		for q in 4:
			p.v.player_ctrl.cam_yaw = q * PI / 2.0
			p.raw_key(KEY_W, true)
			await p.idle(0.6)
			p.raw_key(KEY_W, false)
			best = maxf(best, f.distance_to(p.v.player_actor.global_position))
		o_("   then he walks %.1f m%s" % [best, "" if best > 0.3 else "   <<<<< DEAD"])


func body_of(tf: TownFighters, k: String) -> RigActor:
	for r: Dictionary in tf.rows.values():
		var b: Variant = (r.get("f", {}) as Dictionary).get("actor")
		if String((r.a as ValleyResidents.Agent).key) == k and b is RigActor and is_instance_valid(b):
			return b as RigActor
	return null


func do_kill() -> void:
	await into()
	var a := p.v.player_actor
	var tf := p.v.town_fighters()
	var law := ValleyLaw.of(p.v.session)
	var who := ""
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("who="):
			who = s.trim_prefix("who=")
	var vic: ValleyResidents.Agent = null
	for g: ValleyResidents.Agent in guests():
		if (who != "" and String(g.key).contains(who)) or (who == "" and vic == null and g.age == "adult" and not String(g.key).contains("marta")):
			vic = g
	if vic == null:
		o_("no such guest")
		return
	var held: Variant = p.v.ai_director.residents.external_hold.get(vic.eid, "nobody")
	o_("he goes for %s (%s, held by %s) with %s; purse %d" % [vic.key, vic.age, str(held), inhand(), p.purse()])
	await leg(vic.key, vic.pos, 1.2)
	p.look_at(vic.pos)
	await p.idle(0.3)
	p.mouse(MOUSE_BUTTON_MIDDLE, true)
	await p.frames(3)
	p.mouse(MOUSE_BUTTON_MIDDLE, false)
	await p.idle(0.3)
	o_("locked on '%s'" % p.v.player_ctrl.lock.target_id)
	var n0 := p.toasts.size()
	var over := 0
	for k in 34:
		var b := body_of(tf, vic.key)
		var at := b.global_position if b != null else vic.pos
		if b != null and b.dead or over >= 6:
			break
		if a.global_position.distance_to(at) > 1.6:
			await p.walk_keys(at, 1.25, 2.0)
		p.look_at(at)
		var down := b != null and b.is_down()
		if down:
			over += 1
			if p.v.player_ctrl.lock.target_id != "":
				p.v.player_ctrl.lock.clear()                                  # (the middle button)
			var mid := RigActor._middle_of(b)                                 # a step off their trunk, his eyes on it
			for _i in 40:
				var off := Vector3(a.global_position.x - mid.x, 0, a.global_position.z - mid.z)
				if absf(off.length() - 1.1) < 0.12:
					break
				p.v.player_ctrl.cam_yaw = atan2(off.x, off.z)
				var kc := KEY_S if off.length() < 1.1 else KEY_W
				p.raw_key(kc, true)
				await physics_frame
				p.raw_key(kc, false)
			p.look_at(mid)
			p.v.player_ctrl.cam_pitch = -0.6
			await p.idle(0.5)
		a.vitals.stamina = 100.0                                              # HARNESS: breath and health
		a.vitals.hp = maxf(a.vitals.hp, 60.0)
		p.mouse(MOUSE_BUTTON_LEFT, true)
		for _i in 7:
			await physics_frame
		p.mouse(MOUSE_BUTTON_LEFT, false)
		await p.idle(0.7)
		o_("%s %d: %.1f m; bodies %s; bounty %d; told %s; panel '%s'" % ["cut over the fallen" if down else "blow", k + 1, a.global_position.distance_to(at), bodies(tf), law.bounty(0), str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text).left(140))), p.panel()])
		if down and b != null and is_instance_valid(b):
			o_("      cuts on them %s, off the middle of his view %.2f, may die %s, needed for '%s'; the swing met %s; what he reads: %s" % [str(b.get(&"finish_cuts")), p.v.player_ctrl._fallen_off(b), b.may_die(), (load("res://scenes/valley/town_dead.gd") as GDScript).call(&"needs", p.v.session, vic.key) if ResourceLoader.exists("res://scenes/valley/town_dead.gd") else "?", str(p.v.last_melee_swing).left(170), " | ".join(on_screen().filter(func(x: String) -> bool: return x.length() > 30)).left(260)])
		n0 = p.toasts.size()
		if p.panel() != "":
			break
	var b2 := body_of(tf, vic.key)
	o_("THE VICTIM: %s" % ("dead" if b2 != null and b2.dead else "not dead"))
	for s2 in 12:
		await p.idle(5.0)
		o_("+%d s: bodies %s; runs %s; in the hall %s; bounty %d; hp %d; told %s; panel '%s'" % [(s2 + 1) * 5, bodies(tf), str(tf.runs.values().map(func(x: Dictionary) -> String: return "%s %s" % [(x.get("a") as ValleyResidents.Agent).key, x.get("what", "?")])), str(guests().map(func(g: ValleyResidents.Agent) -> String: return "%s %.0fm" % [g.key, g.pos.distance_to(a.global_position)])), law.bounty(0), roundi(a.hp), str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text).left(120))), p.panel()])
		n0 = p.toasts.size()
		if p.panel() != "":
			o_("the page: %s" % " | ".join(on_screen()).left(700))
			break
	o_("purse %d; deeds %s" % [p.purse(), str((p.v.session.deeds.log as Array).slice(-6).map(func(x: Dictionary) -> String: return String(x.get("kind", ""))))])


## way=guided: the first evening and the night of somebody new, in the hall: the goal at each step, Marta by E and her rows by number (a long
## talk, W in it), F5 and F9, the bed at the bar, the morning, F5 and F9, out by the door.
func do_night() -> void:
	o_("the street: goal '%s'; %s" % [p.goal(), " | ".join(on_screen()).left(300)])
	await into()
	var a := p.v.player_actor
	o_("inside: goal '%s'" % p.goal())
	for _t in 5:
		await leg("Marta", who_pos("marta"), 1.6)
		p.look_at(who_pos("marta"))
		await p.idle(0.5)
		if p.hud_prompt().contains("Marta"):
			break
	var pr := p.hud_prompt()
	await p.key("E")
	await p.idle(1.5)
	o_("'%s' -> page '%s': %s" % [pr, p.panel(), " | ".join(on_screen()).left(420)])
	var at0 := a.global_position
	for k: String in ["1", "2", "3"]:
		await p.idle(3.0)
		p.raw_key(KEY_W, true)
		await p.idle(0.6)
		p.raw_key(KEY_W, false)
		await p.key(k)
		await p.idle(1.0)
		o_("   row %s: page '%s', he moved %.2f m: %s" % [k, p.panel(), at0.distance_to(a.global_position), " | ".join(on_screen()).left(260)])
	var esc := await p.close_all()
	await fit_("the talk (%d Esc)" % esc)
	await there_and_back("in the hall")
	a = p.v.player_actor
	var bar := FlagonDoor.of(p.v).rest_point(Vector3.ZERO)
	var slept := false
	await leg("the bar", bar, 0.35)
	var odd := p.hud_prompt()
	if not odd.contains("bed for the night"):                                   # what else the key means at this bar
		await p.key("E")
		await p.idle(1.2)
		o_("   at the bar '%s' by E: page '%s', rows %s: %s" % [odd, p.panel(), str(p.card_ids()), " | ".join(on_screen()).left(420)])
		await p.close_all()
	for _t in 4:
		await leg("the bar", bar, 0.35)
		p.look_at(FlagonHall.of(p.v).at("bed"))
		await p.idle(0.5)
		var w0 := p.hud_prompt()
		await p.key("E")
		await p.idle(1.2)
		var rq := ValleyRest.of(p.v)
		if not rq.card_open():
			o_("   at the bar '%s' opened '%s'" % [w0, p.panel()])
			await p.close_all()
			continue
		var ids: PackedStringArray = rq.choice_ids()
		var want_ := "sleep" if ids.has("sleep") else ("night" if ids.has("night") else ("room" if ids.has("room") else ("wait_dusk" if ids.has("wait_dusk") else "")))
		o_("   at the bar '%s': rows %s, he takes '%s'; %s" % [w0, str(ids), want_, p.card_text().left(200)])
		if want_ == "":
			await p.close_all()
			continue
		var t0: int = p.tick()
		var bt := (rq._card as Object).call(&"choice_button", want_) as Button if (rq._card as Object).has_method(&"choice_button") else null
		if bt != null:
			bt.pressed.emit()
		else:
			rq._card.choice_selected.emit(want_)
		await p.idle(5.0)
		await p.close_all()
		if p.tick() - t0 > 240 and want_ != "wait_dusk":
			slept = true
			break
	o_("the morning: slept %s, %s; purse %d hp %d; goal '%s'; %s" % [slept, p.place(), p.purse(), roundi(p.v.player_actor.hp), p.goal(), " | ".join(on_screen()).left(500)])
	await fit_("the night")
	await there_and_back("in the morning")
	var e := FlagonDoor.of(p.v).entry()
	if in_hall():
		await leg("the door", (e["door"] as Vector3) - (e["out_dir"] as Vector3) * 0.9, 0.4)
		await p.walk_keys((e["door"] as Vector3) + (e["out_dir"] as Vector3) * 3.0, 0.5, 8.0)
	await p.key("J")
	await p.idle(1.0)
	o_("out by the door: in the hall %s, in '%s'; journal %s" % [in_hall(), (p.j.launcher as RealmLauncher).active_scene_id, " | ".join(on_screen()).right(700).left(500)])
	await p.close_all()


func do_seat() -> void:
	if not ResourceLoader.exists("res://scenes/valley/valley_seats.gd"):
		o_("no seats on this build")
		return
	var vs := load("res://scenes/valley/valley_seats.gd") as GDScript
	await into()
	var a := p.v.player_actor
	var done := 0
	var floor_y := a.global_position.y
	var all_ := {}
	for x in range(-32, -14):                                                    # every place on a bench within the walls
		for z in range(-32, -14):
			for r: Dictionary in vs.call(&"about", p.v, Vector3(x, floor_y, z)):
				if bool(p.v.world.landscape.call(&"in_tavern", Vector3(float(r.x), floor_y, float(r.z)))):
					all_[r.id] = r
	var free_: Array = all_.values().filter(func(r: Dictionary) -> bool: return not r.held)
	o_("places in the hall %d, free %d" % [all_.size(), free_.size()])
	free_.sort_custom(func(q: Dictionary, r: Dictionary) -> bool: return str(q.id) < str(r.id))
	var step := maxi(1, free_.size() / 6)
	for i in range(0, free_.size(), step):
		var r: Dictionary = free_[i]
		var at := Vector3(float(r.x), a.global_position.y, float(r.z))
		await leg("place %s" % r.id, at, 0.7)
		p.look_at(at)
		await p.idle(0.6)
		var near_: Dictionary = vs.call(&"near", p.v)
		var w := p.hud_prompt()
		var scr := " | ".join(on_screen()).left(160)
		await p.key("X", 4)
		await p.idle(2.2)
		var on_ := a.bench != null
		done += int(on_)
		var mid := a.global_position
		o_("   place %s: offered %s, words '%s' (%s); by the key: sitting '%s', on a bench %s, %.2f m from it, words '%s'" % [r.id, not near_.is_empty(), w, scr, a.sitting, on_, Vector2(mid.x - at.x, mid.z - at.z).length(), p.hud_prompt()])
		if i % 2 == 0:
			await p.key("X", 4)
			await p.idle(1.5)
			o_("   up by the key: on a bench %s, sitting '%s'" % [a.bench != null, a.sitting])
		await fit_("sitting")
	o_("sat on %d of those tried" % done)


func do_bar() -> void:
	(load("res://ui/kit/modal_card.gd") as GDScript).set(&"force", true)                                                     # HARNESS: the card a player with a window sees
	await into()
	var bar := FlagonDoor.of(p.v).rest_point(Vector3.ZERO)
	var words := {}
	for at: Vector3 in [Vector3.ZERO, Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		await leg("the bar %s" % str(at), bar + at, 0.35)
		for q in 8:
			p.v.player_ctrl.cam_yaw = q * PI / 4.0
			await p.idle(0.25)
			words[p.hud_prompt()] = int(words.get(p.hud_prompt(), 0)) + 1
	o_("round the bar, eight ways from each of five places, the words: %s" % str(words))
	for round_ in 2:
		await leg("the bar", bar, 0.35)
		p.look_at(FlagonHall.of(p.v).at("bed"))
		await p.idle(0.6)
		var w0 := p.hud_prompt()
		await p.key("E")
		await p.idle(1.2)
		var rq := ValleyRest.of(p.v)
		o_("E on '%s': page '%s', bed card %s, rows %s; %s" % [w0, p.panel(), rq.card_open(), str(rq.choice_ids()) if rq.card_open() else str(p.card_ids()), p.card_text().left(260)])
		if rq.card_open() and rq.choice_ids().has("house"):
			await onto("house")
			await p.idle(1.5)
			o_("   the house: page '%s', rows %s: %s" % [p.panel(), str(p.card_ids()), " | ".join(on_screen()).left(700)])
			if p.card_ids().has("beds"):
				await onto("beds")
				await p.idle(1.2)
				o_("   its beds: page '%s', rows %s: %s" % [p.panel(), str(p.card_ids()), " | ".join(on_screen()).left(500)])
			if round_ == 0 and p.card_ids().has("buy"):
				await onto("buy")
				await p.idle(1.2)
				o_("   its wares: page '%s': %s" % [p.panel(), " | ".join(on_screen()).left(500)])
		var n := await p.close_all()
		await fit_("the page (%d Esc)" % n)


## The row `id` of the card that is up, by Down and Enter as a player goes to it; its button pressed when the arrows do not come there.
func onto(id: String) -> void:
	var way: Array = []
	for _i in 14:
		var f := root.gui_get_focus_owner()
		if f is Button and (String(f.name).contains(id) or String(f.get_meta(&"choice_id", "")) == id):
			await p.key("ENTER")
			o_("   row '%s' by the arrows" % id)
			return
		way.append("%s '%s'" % [f.name, (f as Button).text.left(24) if f is Button else ""] if f != null else "nobody")
		p.raw_key(KEY_DOWN, true)
		await p.frames(3)
		p.raw_key(KEY_DOWN, false)
		await p.frames(4)
	for b: Node in root.find_children("*", "Button", true, false):
		if (b as Button).is_visible_in_tree() and String(b.name).contains(id):
			o_("   row '%s' by its button (the arrows did not come there: %s)" % [id, str(way.slice(0, 8))])
			(b as Button).pressed.emit()
			return
	o_("   row '%s' NOT FOUND   <<<<<" % id)


func do_comp() -> void:
	var cp := (p.v.session.progression as Object).get(&"companion_party") as CompanionParty
	var n := 4
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("comp="):
			n = int(s.trim_prefix("comp="))
	var gate := cp.recruit_gate
	cp.recruit_gate = Callable()                                                # HARNESS
	for cid: String in ["comp_maren", "comp_bram", "comp_vespera", "comp_hilda"].slice(0, n):
		o_("   joins: %s %s" % [cid, str(cp.recruit_companion(p.v.local_slot, cid, p.tick()).get("ok", false))])
	cp.recruit_gate = gate
	await p.idle(4.0)
	await into()
	var bar := FlagonDoor.of(p.v).rest_point(Vector3.ZERO)
	for t in 6:
		await leg("the bar", bar, 0.35)
		p.look_at(FlagonHall.of(p.v).at("bed"))
		var seen := {}
		for _i in 30:
			await p.idle(0.1)
			seen[p.hud_prompt()] = int(seen.get(p.hud_prompt(), 0)) + 1
		var w0 := p.hud_prompt()
		await p.key("E")
		await p.idle(1.2)
		var rq := ValleyRest.of(p.v)
		o_("   try %d: %.2f m from the bar's place, words in 3 s %s; E on '%s' -> bed card %s, page '%s'" % [t + 1, bar.distance_to(p.v.player_actor.global_position), str(seen), w0, rq.card_open(), p.panel()])
		if not rq.card_open():
			await p.close_all()
			continue
		var ids: PackedStringArray = rq.choice_ids()
		o_("   rows %s: %s" % [str(ids), p.card_text().left(300)])
		var t0: int = p.tick()
		for want_: String in ["sleep", "night", "room"]:
			if ids.has(want_):
				rq._card.choice_selected.emit(want_)
				break
		await p.idle(6.0)
		await p.close_all()
		o_("   slept %d min; party %d; %s" % [p.tick() - t0, cp.get_party(p.v.local_slot).size(), " | ".join(on_screen()).left(300)])
		break
	await fit_("the night with %d companions" % n)


func fit_(after: String) -> void:
	var a := p.v.player_actor
	var best := 0.0
	var f := a.global_position
	for q in 4:
		p.v.player_ctrl.cam_yaw = q * PI / 2.0
		p.raw_key(KEY_W, true)
		await p.idle(0.6)
		p.raw_key(KEY_W, false)
		best = maxf(best, f.distance_to(a.global_position))
	o_("   after %s he walks %.1f m%s" % [after, best, "" if best > 0.3 else "   <<<<< DEAD, page '%s'" % p.panel()])


func there_and_back(where: String) -> void:
	var a := p.v.player_actor
	var at0 := a.global_position
	var was := "%d coppers, hp %d, goal '%s', hall %s, quests %s" % [p.purse(), roundi(a.hp), String(p.v.hud.goal_text()), in_hall(), str(p.quests())]
	await p.save_key()
	await p.idle(2.0)
	await load_key_()
	await p.idle(4.0)
	a = p.v.player_actor
	at0 = at0 if a != null else at0
	var is_ := "%d coppers, hp %d, goal '%s', hall %s, quests %s" % [p.purse(), roundi(a.hp), String(p.v.hud.goal_text()), in_hall(), str(p.quests())]
	o_("F5 and F9 %s: %.1f m from there; %s" % [where, at0.distance_to(a.global_position), "the same: " + is_ if is_ == was else "WAS %s   IS %s   <<<<<" % [was, is_]])
	await fit_("F9 " + where)
