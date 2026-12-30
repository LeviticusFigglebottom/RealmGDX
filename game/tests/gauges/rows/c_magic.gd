extends "res://tests/gauges/rows/c_base.gd"
## Rows V71 O11 V70 V77 V78 G102 G008 G110 G118 V73 A121: shots, things thrown and spells at the crag's outlaws and at wolves, by keys.
## HARNESS: arms given, set down near, Will filled where said, the weather set for G008, health kept while a number is measured
## (not in V71's fights, which are his own). CONTROLS: Storm in fine weather beside rain; Storm at dry wolves beside wet ones; an arrow
## that flies 25 m wide of an outlaw must not wake him where one at his ear is asked about. part=near,thrown,storm,group,over,bow,town
const J := preload("res://tests/sk/sk_magic_journey.gd")
var parts: PackedStringArray
var pinned: Callable


func on(s: String) -> bool:
	return parts.is_empty() or s in parts


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("part="):
			parts = s.trim_prefix("part=").split(",")
	if not await begin("c_magic"):
		quit(1)
		return
	if on("near"):
		await near_miss()
	if on("thrown"):
		await thrown()
	if on("storm"):
		await storm()
	if on("over"):
		await over()
	if on("town"):
		await town()
	if on("group"):
		await group()
	if on("bow"):
		await bow()
	if on("bow2"):
		await bow2()
	fin()


## A full draw let go at `at`; waits until it has landed.
func shoot_at(at: Vector3, hold := 75) -> void:
	await rested()
	await aim(at)
	p.mouse(MOUSE_BUTTON_LEFT, true)
	for i in hold:
		await physics_frame
		if i % 8 == 0:
			await aim(at)
	p.mouse(MOUSE_BUTTON_LEFT, false)
	await ticks(70)


func calm(f: Dictionary) -> void:
	f["aggro"] = false
	f["state"] = "idle"
	f["state_t"] = 0.0
	whole(f)


func near_miss() -> void:
	await arm("wpn.ranged.longbow")
	await view(&"fp")
	fed = true
	var f := f_("bandit_cleaver")
	var pos: Vector3 = f["pos"]
	# a place 30 m off with a clear line, outside his notice
	var from := Vector3.INF
	for k in 32:
		var q := pos + Vector3(30, 0, 0).rotated(Vector3.UP, TAU * k / 32.0)
		q.y = w.ground_y_at(q.x, q.z) + 0.1
		var r := PhysicsRayQueryParameters3D.create(q + Vector3(0, 1.6, 0), pos + Vector3(0, 1.3, 0), 1)
		if absf(q.y - pos.y) < 6.0 and p.v.get_world_3d().direct_space_state.intersect_ray(r).is_empty():
			from = q
			break
	if from == Vector3.INF:
		say("O11", "no clear line at 30 m: not measured")
		return
	await down(from)
	for c: Array in [["25 m wide (control)", 25.0], ["1 m past his ear", 1.0], ["1 m past his ear, again", -1.0], ["at him", 0.0]]:
		for id: String in ["bandit_cleaver", "bandit_skirmisher", "bandit_marksman"]:
			calm(f_(id))
		await ticks(20)
		var was: bool = f["aggro"]
		pos = f["pos"]
		var side := (pos - me().global_position).normalized().cross(Vector3.UP)
		hits.clear()
		await shoot_at(pos + Vector3(0, 1.4, 0) + side * float(c[1]))
		say("O11", "arrow %s from %.0f m: hit %s; awake before %s, after: %s" % [c[0], me().global_position.distance_to(pos), str(hits.map(func(h: Dictionary) -> String: return "%s %.0f" % [h["target_id"], h["damage"]])), was,
			str(["bandit_cleaver", "bandit_skirmisher", "bandit_marksman"].map(func(i: String) -> String: return "%s %s %s" % [i.trim_prefix("bandit_"), f_(i)["aggro"], f_(i)["state"]]))])
		if bool(f["aggro"]):
			await p.idle(0.5)
			await down(from)
	fed = false


func thrown() -> void:
	fed = true
	await view(&"tp")
	var f := f_("bandit_cleaver")
	var g := p.v.valley_gear.gear
	for base: String in ["wpn.thrown.knife", "wpn.thrown.axe", "wpn.thrown.javelin", "wpn.thrown.rock", "wpn.thrown.net", "wpn.thrown.flask", "wpn.ranged.sling", "wpn.ranged.crossbow"]:
		calm(f)
		p.v.combat_encounters.set_truce("c", f["pos"], 90.0)
		await down(clear_spot(f["pos"], 7.0))
		var it := await arm(base)
		var n0 := p.toasts.size()
		hits.clear()
		p.v.last_projectile_fired = {}
		await aim((f["pos"] as Vector3) + Vector3(0, 1.1, 0))
		p.mouse(MOUSE_BUTTON_LEFT, true)
		for i in 60:
			await physics_frame
			if i % 8 == 0:
				await aim((f["pos"] as Vector3) + Vector3(0, 1.2, 0))
		p.mouse(MOUSE_BUTTON_LEFT, false)
		await ticks(110)
		say("V70 V77 V78", "%s thrown from 7 m: flew %s; hits %s; his state %s, held %s; now in hand '%s'; told %s; '%s' away from him %s" % [base, str(p.v.last_projectile_fired.get("projectile", p.v.last_projectile_fired)).left(60), str(hits.map(func(h: Dictionary) -> float: return h["damage"])), f["state"],
			f.get("netted", f.get("held_t", "-")), str(g.in_hand().display_name) if g.in_hand() != null else "NOTHING", str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text))), it.display_name, g.ledger.is_away(0, it.item_id)])
		if base in ["wpn.thrown.knife", "wpn.thrown.javelin"]:
			var heaps: Array = g.heaps()
			say("V70", "lying about: %s" % str(heaps.map(func(h: Dictionary) -> String: return "%s at %s" % [str((h["items"] as Array).map(func(x: ItemModel) -> String: return x.display_name)), str(h.get("place", {}))])).left(300))
			for h: Dictionary in heaps:
				var hp: Variant = place_of(h)
				if hp is Vector3:
					await p.walk_keys(hp, 0.9, 12.0)
					p.look_at(hp)
					await p.idle(0.7)
					var pr := p.hud_prompt()
					await p.key("E")
					await p.idle(1.0)
					say("V70", "walked up to it: '%s', E: away now %s, in hand '%s'" % [pr, g.ledger.is_away(0, it.item_id), str(g.in_hand().display_name) if g.in_hand() != null else "NOTHING"])
					await p.close_all()
	p.v.combat_encounters.clear_truce("c")
	fed = false


## `n` bolts of `el` at `f`; the damage of each.
func bolts(el: String, f: Dictionary, n: int, before := "") -> Array:
	var out: Array = []
	for i in n:
		calm(f)
		f.erase("sf")
		for what: String in ([before, el] if before != "" else [el]):
			await rested()
			J.fill(p.v)
			await J.ready(self, p.v, what)
			hits.clear()
			await J.look(self, p.v, (f["pos"] as Vector3) + Vector3(0, float(f.get("height", 1.6)) * 0.55, 0))
			await J.cast(self, p.v, 4000)
			await ticks(70)
		out.append(hits.map(func(h: Dictionary) -> String: return "%s %.1f" % [String(h["target_id"]).trim_prefix("bandit_"), h["damage"]]))
	return out


func wand() -> void:
	p.v.valley_gear.lend_practice_arms("Ser Aldric", "staff")      # HARNESS
	await p.idle(1.0)
	for _i in 10:
		if p.v._active_archetype() == "spell_staff":
			break
		await p.key("Q")
		await p.idle(0.8)
	say("staff", "in hand %s; spells %s" % [p.v._active_archetype(), str(p.v._valley_spells().spells_of(0).map(func(x: Dictionary) -> String: return String(x.name)))])


func storm() -> void:
	fed = true
	await wand()
	await view(&"tp")
	p.v.session.set_weather_mode("clear")
	await p.idle(2.0)
	for id: String in ["bandit_cleaver", "bandit_skirmisher"]:
		var f := f_(id)
		if not bool(f["alive"]):
			continue
		p.v.combat_encounters.set_truce("c", f["pos"], 90.0)
		await down(clear_spot(f["pos"], 8.0))
		say("G102", "%s in %s (turns %.2f): Flame %s | Storm %s | Tide then Storm %s" % [id, f["armor_type"], f["armor_dr"], str(await bolts("Flame", f, 3)), str(await bolts("Storm", f, 3)), str(await bolts("Storm", f, 3, "Tide"))])
	var f2 := f_("bandit_skirmisher")
	p.v.session.set_weather_mode("rain")                                # HARNESS
	await p.idle(12.0)
	say("G008", "HARNESS rain: sky %s; the same man: Storm %s | Flame %s" % [p.v.session.weather_sim.weather_state, str(await bolts("Storm", f2, 3)), str(await bolts("Flame", f2, 2))])
	p.v.session.set_weather_mode("clear")
	await p.idle(4.0)
	p.v.combat_encounters.clear_truce("c")
	fed = false


## Casts until his Will is long gone: refused, or a backlash?
func over() -> void:
	fed = false
	await wand()
	J.fill(p.v)
	var said: Array = []
	var cb := func(_s: int, s2: String, why: String) -> void: said.append("%s refused: %s" % [s2, why])
	p.v._valley_spells().cast_refused.connect(cb)
	for spot: Array in [["in open country", Vector3(-1, 0, 32)], ["at a cottage's wall", Vector3(29, 0, -7)]]:
		await p.teleport(spot[1])
		J.fill(p.v)
		await J.ready(self, p.v, "Storm")
		var rows: Array = []
		var n0 := p.toasts.size()
		for i in 12:
			await rested()
			var wl := p.v._valley_spells().will_of(me().actor_id)
			var w0 := float(wl["cur"])
			var hp0 := me().vitals.hp
			await J.look(self, p.v, Vector3(29, 1.5, -12) if spot[0] != "in open country" else me().global_position + Vector3(0, 1, 12))
			said.clear()
			var r := await J.cast(self, p.v, 1500)
			await ticks(20)
			rows.append("will %.0f->%.0f hp %.0f->%.0f %s" % [w0, wl["cur"], hp0, me().vitals.hp, "ok over %.0f" % float(r.get("will_over", 0.0)) if bool(r.get("ok", false)) else str(said)])
		say("G118", "%s, of %s Will: %s; told %s" % [spot[0], p.v._valley_spells().will_of(me().actor_id)["max"], " | ".join(rows), str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text)))])
	p.v._valley_spells().cast_refused.disconnect(cb)


## In the square by day: a spell of his own writing, then Flame at a roof. Warned, charged? Does a fire take, does a crew come?
func town() -> void:
	J.grant(p.v, 12, 400, ["heat"], ["cone", "aura"])                     # HARNESS: skill, coin, the shapes known
	await wand()
	await J.write(self, p.v, [["heat", "cone"]])
	await p.close_all()
	var names: Array = p.v._valley_spells().spells_of(0).map(func(x: Dictionary) -> String: return String(x.name))
	var own := ""
	for n: String in names:
		if not n in ["Flame", "Tide", "Storm"]:
			own = n
	say("V73", "written at the table by its cards: %s; his own is '%s'" % [str(names), own])
	var law := ValleyLaw.of(p.v.session)
	var ml := ValleyMagicLife.of(p.v)
	var g: Vector3 = p.v.world.anchors.get("green_centre", Vector3.ZERO)
	await p.teleport(g + Vector3(2, 0, 2))
	await p.idle(2.0)
	for i in 6:
		await wand()
		await J.ready(self, p.v, own)
		J.fill(p.v)
		ml.last_law = {}
		var n0 := p.toasts.size()
		await J.look(self, p.v, me().global_position + Vector3(0, 8, 9))
		var r := await J.cast(self, p.v, 4000)
		await p.idle(2.0)
		say("V73", "'%s' cast in the square, %d: ok %s; the law: %s; bounty %d; told %s; panel '%s'" % [own, i + 1, r.get("ok", false), str(ml.last_law).left(200), law.bounty(0), str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text))), p.panel()])
		await p.close_all()
		if law.bounty(0) > 0:
			break
	# a roof
	for spot: Array in [["Eastgate Cottage", Vector3(29, 0, -12)], ["Orchard End", Vector3(37, 0, 28)]]:
		var at: Vector3 = spot[1]
		await p.teleport(at + Vector3(7.0, 0, 2.0))
		await p.idle(8.0)                          # the house wakes
		var n1 := p.toasts.size()
		var sp := p.v._valley_spells()
		var res: Array = []
		for i in 8:
			await wand()
			await J.ready(self, p.v, "Flame")
			J.fill(p.v)
			await J.look(self, p.v, at + Vector3(0, [3.2, 1.2, 4.0, 2.2][i % 4], 0))
			var r2 := await J.cast(self, p.v, 4000)
			await p.idle(1.5)
			res.append("%s/%s" % [r2.get("matter", "?"), str(r2.get("why", "")).left(40)])
		var most := 0
		var crew := {}
		for k in 60:
			await p.idle(1.0)
			var n := 0
			for s: ValleyMatterSite in sp.sites:
				n += s.watch.fires.size()
				for id: Variant in s.fire.intents:
					crew[str(s.fire.intents[id].kind)] = int(crew.get(str(s.fire.intents[id].kind), 0)) + 1
			most = maxi(most, n)
		say("A121", "%s, eight Flames at roof and wall: %s; fires at most %d; what the residents did %s; bounty %d; told %s" % [spot[0], str(res), most, str(crew), law.bounty(0), str(p.toasts.slice(n1).map(func(x: Dictionary) -> String: return String(x.text))).left(900)])
		await p.close_all()


## Three wolves set side by side: Storm at the middle one dry, then after Tide on each.
func group() -> void:
	fed = true
	await wand()
	var ce := p.v.combat_encounters
	var ws: Array = ce._wolves.filter(func(x: Dictionary) -> bool: return bool(x["alive"])).slice(0, 3)
	if ws.size() < 3:
		say("G110", "only %d wolves" % ws.size())
		return
	var at: Vector3 = ws[0]["pos"]
	at = flat_near(at)
	pinned = func() -> void:                                     # HARNESS: three wolves held side by side
		for i in 3:
			var q := at + Vector3(0, 0, (i - 1) * 1.8)
			q.y = w.ground_y_at(q.x, q.z)
			ws[i]["pos"] = q
			ws[i]["aggro"] = false
			ws[i]["state"] = "patrol"
	physics_frame.connect(pinned)
	for wet: bool in [false, true, false, true]:
		var put := func() -> void:
			for i in 3:
				ws[i]["hp"] = ws[i]["max_hp"]
		ce.set_truce("c", at, 90.0)
		put.call()
		await down(clear_spot(at, 9.0))
		put.call()
		if wet:
			await J.ready(self, p.v, "Tide")
			for i in 3:
				await rested()
				J.fill(p.v)
				await J.look(self, p.v, (ws[i]["pos"] as Vector3) + Vector3(0, 0.5, 0))
				await J.cast(self, p.v, 3000)
				await ticks(40)
		put.call()
		await J.ready(self, p.v, "Storm")
		await rested()
		J.fill(p.v)
		hits.clear()
		await J.look(self, p.v, (ws[1]["pos"] as Vector3) + Vector3(0, 0.5, 0))
		await J.cast(self, p.v, 3000)
		await ticks(90)
		say("G110", "Storm at the middle of three wolves %s: struck %s; health lost %s" % ["soaked by Tide" if wet else "dry", str(hits.map(func(h: Dictionary) -> String: return "%s %.1f" % [h["target_id"], h["damage"]])), str(ws.map(func(x: Dictionary) -> float: return snappedf(float(x["max_hp"]) - float(x["hp"]), 0.1)))])
	physics_frame.disconnect(pinned)
	ce.clear_truce("c")
	fed = false


## The crag's three with the bow alone, his own health, three times over by F5 and F9.
func bow() -> void:
	await arm("wpn.ranged.longbow")
	await view(&"tp")
	var from: Vector3 = f_("bandit_cleaver")["pos"]
	await down(clear_spot(from, 24.0))
	me().vitals.hp = me().vitals.max_hp
	for n in 3:
		say("V71", "fight %d, in hand %s, F5: %s" % [n + 1, p.v._active_archetype(), await p.save_key() if n == 0 else "-"])
		hits.clear()
		var shots := 0
		var ran := 0
		var t := Engine.get_physics_frames()
		var a := me()
		while Engine.get_physics_frames() - t < 60 * 170 and not a.is_down():
			var alive := ["bandit_cleaver", "bandit_skirmisher", "bandit_marksman"].filter(func(i: String) -> bool: return bool(f_(i).get("alive", false)))
			if alive.is_empty():
				break
			alive.sort_custom(func(x: String, y: String) -> bool: return a.global_position.distance_to(f_(x)["pos"]) < a.global_position.distance_to(f_(y)["pos"]))
			var f := f_(alive[0])
			var d := a.global_position.distance_to(f["pos"])
			if d < 5.0 and String(f["state"]) != "staggered":
				# he turns and runs a dozen metres, as a bowman does
				var away := a.global_position + (a.global_position - (f["pos"] as Vector3)).normalized().rotated(Vector3.UP, 0.4) * 13.0
				await p.walk_keys(away, 1.0, 2.6, true)
				ran += 1
			var dd := a.global_position.distance_to(f["pos"])
			var hold := 14 if dd < 4.0 else 62
			await aim((f["pos"] as Vector3) + Vector3(0, 1.15, 0))
			p.mouse(MOUSE_BUTTON_LEFT, true)
			for i in hold:
				await physics_frame
				if i % 6 == 0:
					p.look_at(f["pos"])
			await aim((f["pos"] as Vector3) + Vector3(0, 1.15, 0))
			p.mouse(MOUSE_BUTTON_LEFT, false)
			shots += 1
			await ticks(18)
			if shots % 6 == 0 and hits.is_empty():                  # nothing told so far: nearer, for a clear line
				await p.walk_keys(f["pos"], 8.0, 3.0)
		say("V71", "fight %d: %s after %.0f s; %d shots, %d hits %s; ran %d times; health %.0f; left alive %s" % [n + 1, "HE IS DOWN" if a.is_down() else ("WON" if ["bandit_cleaver", "bandit_skirmisher", "bandit_marksman"].all(func(i: String) -> bool: return not bool(f_(i).get("alive", false))) else "time up"),
			(Engine.get_physics_frames() - t) / 60.0, shots, hits.size(), str(hits.map(func(h: Dictionary) -> int: return int(h["damage"]))), ran, a.vitals.hp, str(["bandit_cleaver", "bandit_skirmisher", "bandit_marksman"].filter(func(i: String) -> bool: return bool(f_(i).get("alive", false))))])
		if n < 2:
			for _w in 40:
				if not me().is_down():
					break
				await p.idle(0.5)
			await p.close_all()
			await load_key_()
			p.v = (p.j.launcher as RealmLauncher).active_world as LivingValley
			w = p.v.world
			if not p.v.combat_encounters.combat_hit.is_connected(_hit):
				p.v.combat_encounters.combat_hit.connect(_hit)
			await p.idle(1.0)


func _hit(h: Dictionary) -> void:
	hits.append(h)


## Where a heap lies: the vector in its place, however it is written there.
func place_of(h: Dictionary) -> Variant:
	var pl: Variant = h.get("place", {})
	if pl is Dictionary:
		for k: Variant in pl:
			if pl[k] is Vector3:
				return pl[k]
			if pl[k] is Array and (pl[k] as Array).size() == 3:
				return Vector3(pl[k][0], pl[k][1], pl[k][2])
		if pl.has("x") and pl.has("z"):
			return Vector3(float(pl["x"]), float(pl.get("y", 0.0)), float(pl["z"]))
	return null


## HARNESS: a place `m` metres from `at` on the ground, about level with it, from which a chest there is seen.
func clear_spot(at: Vector3, m: float) -> Vector3:
	var best := Vector3(at.x + m, w.ground_y_at(at.x + m, at.z) + 0.1, at.z)
	var bd := INF
	for k in 48:
		var q := at + Vector3(m, 0, 0).rotated(Vector3.UP, TAU * k / 48.0)
		q.y = w.ground_y_at(q.x, q.z) + 0.1
		if absf(q.y - at.y) >= bd or is_finite(w.water_level_at(q.x, q.z)) and w.water_level_at(q.x, q.z) > q.y:
			continue
		var ok := true
		for hh: Array in [[1.6, 1.2], [1.2, 0.5], [2.0, 1.4]]:
			ok = ok and p.v.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, hh[0], 0), at + Vector3(0, hh[1], 0), 1)).is_empty()
		if ok:
			best = q
			bd = absf(q.y - at.y)
	if bd == INF:
		say("harness", "NO clear place %.0f m from %s" % [m, str(at.snappedf(0.1))])
	return best


func flat_near(at: Vector3) -> Vector3:
	for r in range(0, 40, 3):
		for k in 12:
			var q := at + Vector3(r, 0, 0).rotated(Vector3.UP, TAU * k / 12.0)
			var lo := INF
			var hi := -INF
			for dz in range(-4, 5, 2):
				for dx in range(-8, 9, 4):
					var y := w.ground_y_at(q.x + dx, q.z + dz)
					lo = minf(lo, y)
					hi = maxf(hi, y)
			if hi - lo < 0.7:
				return Vector3(q.x, w.ground_y_at(q.x, q.z), q.z)
	return at


## What c_magic's first bow fights left open: 48 arrows home and nobody dead. Who is healed whole, how often, at what distance he stands?
## Two stands: he keeps between 9 and 17 m of the nearest (as near as a bowman likes), and he stays where he shot first (control).
func bow2() -> void:
	await arm("wpn.ranged.longbow")
	await view(&"tp")
	var ids := ["bandit_cleaver", "bandit_skirmisher", "bandit_marksman"]
	for stand: String in ["keeps 9 to 17 m", "keeps 9 to 17 m, again", "stays at 26 m"]:
		for i: String in ids:                                         # HARNESS: the three on their feet and whole (one who fell stays down)
			if bool(f_(i)["alive"]):
				whole(f_(i))
		me().vitals.hp = me().vitals.max_hp
		var alive0 := ids.filter(func(i: String) -> bool: return bool(f_(i)["alive"]))
		if alive0.is_empty():
			say("V71", "nobody left for '%s'" % stand)
			return
		await down(clear_spot(f_(alive0[0])["pos"], 26.0 if stand.begins_with("stays") else 15.0))
		hits.clear()
		var healed := 0
		var hp := {}
		var far: Array = []
		var shots := 0
		var ran := 0
		var a := me()
		var t := Engine.get_physics_frames()
		while Engine.get_physics_frames() - t < 60 * 120 and not a.is_down():
			var alive := ids.filter(func(i: String) -> bool: return bool(f_(i)["alive"]))
			if alive.is_empty():
				break
			alive.sort_custom(func(x: String, y: String) -> bool: return a.global_position.distance_to(f_(x)["pos"]) < a.global_position.distance_to(f_(y)["pos"]))
			var f := f_(alive[0])
			var d := a.global_position.distance_to(f["pos"])
			if not stand.begins_with("stays"):
				if d > 17.0:
					await p.walk_keys(f["pos"], 14.0, 3.0, true)
				elif d < 4.5 and String(f["state"]) != "staggered":
					await p.walk_keys(a.global_position + (a.global_position - (f["pos"] as Vector3)).normalized().rotated(Vector3.UP, 0.5) * 12.0, 1.0, 2.4, true)
					ran += 1
			await aim((f["pos"] as Vector3) + Vector3(0, 1.15, 0))
			p.mouse(MOUSE_BUTTON_LEFT, true)
			for i in (16 if a.global_position.distance_to(f["pos"]) < 4.0 else 62):
				await physics_frame
				if i % 6 == 0:
					p.look_at(f["pos"])
				for id: String in ids:
					var h: float = f_(id)["hp"]
					if bool(f_(id)["alive"]) and hp.has(id) and h > float(hp[id]) + 5.0:
						healed += 1
						if far.size() < 8:
							far.append("%s %.0f to %.0f at %.0f m (%s)" % [id.trim_prefix("bandit_"), hp[id], h, a.global_position.distance_to(f_(id)["pos"]), f_(id)["state"]])
					hp[id] = h
			await aim((f["pos"] as Vector3) + Vector3(0, 1.15, 0))
			p.mouse(MOUSE_BUTTON_LEFT, false)
			shots += 1
			await ticks(16)
		say("V71", "%s: %s after %.0f s; %d shots, %d hits, harm %.0f; ran %d times; health %.0f; fell %d of %d; healed whole %d times: %s" % [stand, "HE IS DOWN" if a.is_down() else ("WON" if ids.all(func(i: String) -> bool: return not bool(f_(i)["alive"])) else "time up"), (Engine.get_physics_frames() - t) / 60.0, shots, hits.size(),
			hits.reduce(func(acc: float, h: Dictionary) -> float: return acc + float(h["damage"]), 0.0), ran, a.vitals.hp, alive0.size() - ids.filter(func(i: String) -> bool: return bool(f_(i)["alive"])).size(), alive0.size(), healed, str(far)])
		for _w in 60:
			if not me().is_down():
				break
			await p.idle(0.5)
		await p.close_all()
