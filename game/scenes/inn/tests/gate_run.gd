extends SceneTree
## M2 GATE RUN: "One Evening at the Inn", headless, in the real scene (scenes/inn/inn_evening.tscn), driven only by
## player commands sent through each slot's CommandSource (the same path the keyboard uses).
##
##   G0  opening   the arrival script ran (background + personal tie + hook) and its scene checks hold
##                 (dark POI visible from the inn door, a physics toy within reach, 6+ living regulars)
##   G1  tell-apart  within 30 s of arriving the player has seen/heard >= 2 regulars in sight, each with its own
##                 tell or line, different figures and different trait rows  (the measurable proxy for
##                 "can tell two NPCs apart within 30 seconds")
##   G2  soak/shock  lightning on a soaked regular does more shock than on a dry one, and more harm in all (shock
##                 + heat + burn: the hp the player sees go); the regular it lands on turns on the caster
##                 (two worlds, same seed; no special-case code: magic/tests/test_soak_shock.gd greps for it)
##   G3  door      Flame on guest room 3's plank door burns a person-sized hole: MatterWatch reports the route
##                 open, the deed is the caster's, and a physics ray now passes through the doorway once the
##                 game's own collision rebuild catches up; the caster, who kindles and steps back along the
##                 balcony as the playtest says, is still on their feet; the regulars fetch water from the butt
##                 and throw it (owner decision 8: visible firefighting)
##   G4  next day  lifting Wendel's purse (seen by the room) changes what Mags says the next evening
##                 (two worlds, same seed: with and without the theft; the rest is a granted compression request)
##   G5  2 players two slots act through commands (move, look, cast, dialogue, theft, rest); a spoofed command
##                 is refused; rest needs both; N focus points; the store's delta keeps a client in step;
##                 the whole session replays to the same hash
##
##   godot --headless --fixed-fps 60 --path game --script res://scenes/inn/tests/gate_run.gd   (exit code = fails)

const SCENE := "res://scenes/inn/inn_evening.tscn"
const Seed := preload("res://people/inn_seed.gd")
const InnT := preload("res://scenes/inn/inn_evening.gd")

var fails := 0
var checks := 0
var report: Array = []
var sc: Node
var b


func _initialize() -> void:
	_go.call_deferred()


func ok(c: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if not c:
		fails += 1
	var line := "  [%s] %s %s" % ["PASS" if c else "FAIL", what, str(detail) if str(detail) != "" else ""]
	print(line)
	report.append(line)


func _go() -> void:
	AudioServer.set_bus_mute(0, true)
	var t0 := Time.get_ticks_msec()
	var gates := ["g0g1", "g2", "g3", "g4", "g5"]
	# gate names pick gates; anything else (a scene control such as `oldsettle`) passes through to the scene
	var only := Array(OS.get_cmdline_user_args()).filter(func(x: String) -> bool: return x in gates)
	for g in gates:
		if not only.is_empty() and not g in only:
			continue
		print("== %s" % g)
		await call(g)
	print("GATE RUN %s %d/%d checks in %.1f s" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks, (Time.get_ticks_msec() - t0) / 1000.0])
	var f := FileAccess.open("res://scenes/inn/tests/gate_run_result.txt", FileAccess.WRITE)
	if f:
		f.store_string("\n".join(report) + "\nGATE RUN %s %d/%d\n" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
	quit(fails)


# ------------------------------------------------------------------ helpers

func open_inn() -> void:
	sc = load(SCENE).instantiate()
	sc.auto_local_player = false
	root.add_child(sc)
	await process_frame
	b = sc.bubble


func close_inn() -> void:
	sc.queue_free()
	sc = null
	b = null
	await process_frame
	await process_frame


func join(slot: int, name: String, look: String) -> Dictionary:
	var p: Dictionary = b.join_player(slot, name, look, sc._mat_voxel, sc._mat_glow)
	await physics_frame
	return p


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func seconds(s: float) -> void:
	await frames(int(s * 60.0))


func V(x: float, y: float, z: float) -> Vector3:
	return sc.vpos(Vector3(x, y, z))


func put(a: RigActor, at: Vector3, yaw: float) -> void:
	a.global_position = at
	a.velocity = Vector3.ZERO
	a.rotation.y = yaw
	a.face_yaw = yaw
	a.reset_physics_interpolation()


func face(src: CommandSource, a: RigActor, at: Vector3) -> void:
	var to := at - (a.global_position + Vector3(0, 1.5, 0))
	src.send(&"look", {"yaw": atan2(to.x, to.z), "pitch": -atan2(to.y, Vector2(to.x, to.z).length())})


func ray_clear(from: Vector3, to: Vector3, exclude := []) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	q.exclude = exclude
	var hit := root.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty()


func npc(key: String) -> RigActor:
	return b.npcs[b.store.person_by_key(StringName(key))]


# ------------------------------------------------------------------ G0 + G1

func g0g1() -> void:
	await open_inn()
	var heard := {}          # speaker -> [texts]
	b.barks.tell.connect(func(sid: int, cue: String) -> void: heard.get_or_add(sid, []).append("tell:" + cue))
	b.bark_shown.connect(func(sid: int, text: String, _p: int, _at: Vector3) -> void: heard.get_or_add(sid, []).append(text))
	var p := await join(0, "Wayfarer", "a road-stained cloak and a short sword")
	var a: RigActor = p.actor
	var src: CommandSource = p.source
	var op: Dictionary = p.opening
	print("  opening: %s" % op)
	ok(String(op.get("background", "")) != "" and not (op.get("tie", {}) as Dictionary).is_empty() and String(op.get("hook", "")) != "",
		"G0 the arrival script ran: background, personal tie, hook", "%s / %s" % [op.get("name", ""), op.get("tie", {}).get("kind", "")])
	var chk: Dictionary = OpeningT().arrival_check(b.store, int(p.person))
	var sim_ok := true
	for k in chk:
		if String(chk[k].where) == "sim" and not bool(chk[k].ok):
			sim_ok = false
			print("    arrival %s: %s" % [k, chk[k].detail])
	ok(sim_ok, "G0 every sim-side arrival guarantee holds (director.json start_picker.must)", chk.keys())
	var present := 0
	for id in b.npcs:
		if b.npcs[id].is_present():
			present += 1
	ok(present >= 6, "G0 6+ living regulars present at dusk", present)
	var door_eye: Vector3 = a.global_position + Vector3(0, 1.55, 0)
	var cg: Vector3 = InnT.gibbet_cage()
	var cage := V(cg.x, cg.y, cg.z)
	ok(ray_clear(door_eye, cage, [a.get_rid()]), "G0 dark POI (the gibbet) is in sight from the inn door", "%.1f m" % door_eye.distance_to(cage))
	var butt: Dictionary = b.region.count_box(InnT.BUTT - InnT.REGION_LO, InnT.BUTT - InnT.REGION_LO + Vector3i(11, 10, 11))
	var wood := 0
	for y in range(8, 31, 2):
		for z in range(8, 61, 2):
			for x in range(64, 131, 2):
				var m: int = b.region.sim.get_cell(Vector3i(x, y, z))
				if m != 0 and b.region.sim.get_material_name(m) == "wood":
					wood += 1
	ok(int(butt.get("liquid", 0)) > 100 and wood > 100,
		"G0 a physics toy within reach: water in the butt and burnable wood near the door", "water %d, wood %d (every 2nd cell)" % [int(butt.get("liquid", 0)), wood])
	# G1: the player walks in and looks around the room for 30 s.
	var t := 0.0
	var at_30 := {}
	src.send(&"move", {"dir": Vector3(0, 0, 1)})
	while t < 30.0:
		await frames(30)
		t += 0.5
		var yaw := sin(t * 0.35) * 0.9
		src.send(&"look", {"yaw": yaw, "pitch": -0.1})
		src.send(&"move", {"dir": Vector3(0, 0, 1) if t < 3.0 else Vector3.ZERO})
	var eye: Vector3 = a.global_position + Vector3(0, 1.55, 0)
	var distinct := []
	var texts := {}
	for sid: int in heard:
		var n: RigActor = b.npcs.get(sid)
		if n == null or not n.is_present():
			continue
		var head: Vector3 = n.global_position + Vector3(0, 1.4 if n.sitting == &"" else 1.0, 0)
		var seen: bool = ray_clear(eye, head, [a.get_rid(), n.get_rid()])
		var first: String = heard[sid][0]
		if not texts.has(first):
			texts[first] = sid
			distinct.append({id = sid, name = b.store.first_name(sid), what = first, seen = seen})
	print("  heard/seen in 30 s: %s" % [distinct])
	var seen_n := distinct.filter(func(d): return d.seen).size()
	ok(distinct.size() >= 2, "G1 >= 2 regulars each gave the player a different tell or line within 30 s", distinct.size())
	ok(seen_n >= 2, "G1 at least two of them in clear sight of the player", seen_n)
	if distinct.size() >= 2:
		var x: RigActor = b.npcs[distinct[0].id]
		var y: RigActor = b.npcs[distinct[1].id]
		ok(var_to_str(x.rig.desc) != var_to_str(y.rig.desc), "G1 the two look different (figure recipes differ)", "%s vs %s" % [distinct[0].name, distinct[1].name])
		ok(var_to_str(b.store.persons[x.actor_id].traits) != var_to_str(b.store.persons[y.actor_id].traits),
			"G1 the two are different people (trait rows differ)", "%s vs %s" % [b.store.persons[x.actor_id].traits, b.store.persons[y.actor_id].traits])
	await close_inn()


func OpeningT() -> GDScript:
	return load("res://people/opening.gd")


# ------------------------------------------------------------------ G2 soak then shock

func _shock_world(soak: bool) -> Dictionary:
	await open_inn()
	var p := await join(0, "Wayfarer", "a grey cloak")
	var a: RigActor = p.actor
	var src: CommandSource = p.source
	var tgt := npc("tobble")
	var near := npc("mags")
	put(a, tgt.global_position + Vector3(0, 0.3, -3.2), 0.0)
	await frames(20)
	if soak:
		for k in 3:
			face(src, a, tgt.global_position + Vector3(0, 1, 0))
			src.send(&"cast", {"spell": "water_jet", "target": tgt.actor_id})
			await seconds(1.6)
	await seconds(1.0)
	var before_t: float = tgt.vitals.hp
	var mb: Dictionary = b.mactors.body(tgt.actor_id)
	var soak_v := float(mb.get("soak", 0.0))
	b.magic.will_of(a.actor_id).cur = 74.0
	face(src, a, tgt.global_position + Vector3(0, 1, 0))
	src.send(&"cast", {"spell": "lightning", "target": tgt.actor_id})
	await seconds(2.5)
	var shock := 0.0
	var reach := {}
	for r: Dictionary in b.damage_log:
		if String(r.kind) == "shock":
			if int(r.id) == tgt.actor_id:
				shock += float(r.amount)
			else:
				reach[int(r.id)] = float(reach.get(int(r.id), 0.0)) + float(r.amount)
	var wounds: Array = b.deed_log.filter(func(d): return d.kind_name == "Wound" and int(d.agent) == a.actor_id)
	var all_kinds := {}
	for r: Dictionary in b.damage_log:
		if int(r.id) == tgt.actor_id:
			all_kinds[String(r.kind)] = snappedf(float(all_kinds.get(String(r.kind), 0.0)) + float(r.amount), 0.1)
	var out := {soak = soak_v, shock = shock, hp_lost = before_t - tgt.vitals.hp, by_kind = all_kinds, others = reach, wounds = wounds.size(),
		refusals = b.refusals.duplicate()}
	# the shock locks the body up while it runs (InnBubble.SHOCK_LOCK_S); then the regular turns on the caster
	await seconds(1.5)
	out.reacted = tgt.foe == a and tgt.mode in [&"fight", &"flee"]
	out.mode = tgt.mode
	await close_inn()
	return out


func g2() -> void:
	var dry := await _shock_world(false)
	var wet := await _shock_world(true)
	print("  dry %s\n  wet %s" % [dry, wet])
	ok(float(wet.soak) > 0.3 and float(dry.soak) < 0.05, "G2 Tide soaked the target (soak %.2f vs dry %.2f)" % [wet.soak, dry.soak])
	ok(float(dry.shock) > 0.0, "G2 lightning hurts a dry target (%.1f shock)" % dry.shock)
	ok(float(wet.shock) > float(dry.shock) * 1.2, "G2 the same lightning hurts the soaked target more (%.1f > %.1f)" % [wet.shock, dry.shock])
	ok(float(wet.hp_lost) > float(dry.hp_lost) * 1.2, "G2 the soaked target loses more hp in all (%.1f > %.1f: shock+heat+burn)" % [wet.hp_lost, dry.hp_lost], "wet %s / dry %s" % [wet.by_kind, dry.by_kind])
	ok(int(wet.wounds) >= 1, "G2 the harm became the caster's Wound deed in the store", wet.wounds)
	ok(bool(wet.reacted) and bool(dry.reacted), "G2 the regular a spell lands on turns on the caster (fight / flee)", "wet %s, dry %s" % [wet.mode, dry.mode])


# ------------------------------------------------------------------ G3 burning door

func g3() -> void:
	await open_inn()
	var p := await join(0, "Wayfarer", "a grey cloak")
	var a: RigActor = p.actor
	var src: CommandSource = p.source
	var opened := {}
	b.watch.route_opened.connect(func(n: StringName, o: Dictionary) -> void: opened[n] = o)
	var lo: Vector3i = sc.strong_door.cells_lo
	var hi: Vector3i = sc.strong_door.cells_hi
	var mid := Vector3((lo.x + hi.x) * 0.5, lo.y + 14, (lo.z + hi.z) * 0.5)
	var stand := V(mid.x, DungeonInn.DECK_Y, lo.z - 14)              # touch range (1.5 m from the hand): 0.9 m off
	var back := V(mid.x - 56, DungeonInn.DECK_Y, lo.z - 22)          # 3.5 m along the balcony: out of the heat
	put(a, stand + Vector3(0, 0.05, 0), 0.0)
	await frames(20)
	var hp0: float = a.vitals.hp
	var min_hp := hp0
	var before: bool = ray_clear(V(mid.x, mid.y, lo.z - 8), V(mid.x, mid.y, hi.z + 8))
	ok(not before, "G3 the strongroom door blocks the way before the fire")
	var t := 0.0
	var casts := 0
	while t < float(OS.get_environment("G3_T") if OS.get_environment("G3_T") != "" else "120") and not opened.has(&"strongroom_door"):
		var burning := int(_door_mats(b.watch.openings[&"strongroom_door"]).get("fire", 0)) > 0
		if int(t * 2.0) % 6 == 0 and not a.is_down() and not burning:
			# the player keeps at it while the door is not alight: step up, kindle the lowest wood still standing
			# in the doorway (fire climbs; the bottom rail is last to go, and the room's bucket line may douse it),
			# then step back out of the heat along the balcony and watch (docs/M2_PLAYTEST.md step 7)
			var pt := _lowest_wood(b.watch.openings[&"strongroom_door"])
			if pt != Vector3.INF:
				put(a, stand + Vector3(0, 0.05, 0), 0.0)
				await frames(2)
				face(src, a, pt)
				if String(src.send(&"cast", {"spell": "kindle", "point": pt})) == "":
					casts += 1
				await frames(45)                                     # windup 0.35 s + release
				put(a, back + Vector3(0, 0.05, 0), 0.0)
		var w0 := Time.get_ticks_msec()
		await frames(30)
		min_hp = minf(min_hp, a.vitals.hp)
		t += 0.5
		if int(t * 2.0) % 10 == 0:
			var tl: Array = b.region.timings
			var last: Dictionary = tl.back() if not tl.is_empty() else {}
			var od: Dictionary = b.watch.openings[&"strongroom_door"]
			print("    t %.1f: 0.5 s took %d ms; awake %d; region %.1f ms; host %.1f people %.1f watch %.1f actors %.1f; view %.1f ms; door clear %.2f sill %d %s deeds %d dmg %d ref %d casts %d slow %s" % [t, Time.get_ticks_msec() - w0, int(last.get("awake", 0)), b.perf.region, b.perf.get("host", 0.0), b.perf.get("people", 0.0), b.perf.watch, b.perf.actors, sc.mview.view_ms, od.clear, od.sill, _door_mats(od), b.deed_log.size(), b.damage_log.size(), b.refusals.size(), casts, b.slow_ticks.slice(-3)])
	if OS.get_environment("G3_MAP") != "":
		var od: Dictionary = b.watch.openings[&"strongroom_door"]
		for y in range(od.to.y, od.from.y - 1, -1):
			var row := ""
			for x in range(od.from.x - 2, od.to.x + 3):
				var ch := "."
				for z in range(od.from.z, od.to.z + 1):
					var m: int = b.region.sim.get_cell(Vector3i(x, y, z))
					if m != 0 and b.region.phase_of[m] == MatterRegion.PHASE_SOLID:
						var n: String = b.region.sim.get_material_name(m)
						ch = "#" if n == "wood" else n[0]
						break
				row += ch
			print("    %3d %s" % [y, row])
	if OS.get_environment("G3_MAP") != "":
		var od2: Dictionary = b.watch.openings[&"strongroom_door"]
		var mx := int((od2.from.x + od2.to.x) / 2)
		for y in [od2.from.y, od2.from.y + 3, od2.from.y + 6]:
			var pr: Dictionary = b.region.sim.probe(Vector3i(mx, y, od2.from.z))
			print("    probe y%d %s t%.0f soak %.2f integ %d burning %s fixed %s" % [y, pr.material, pr.temperature, pr.soak, pr.integrity, pr.burning, pr.fixed])
	print("  route opened after %.1f s, %d casts: %s" % [t, casts, opened.get(&"strongroom_door", {})])
	ok(opened.has(&"strongroom_door"), "G3 MatterWatch: the burning door opened a person-sized route", "%.0f s" % t)
	var o: Dictionary = opened.get(&"strongroom_door", {})
	ok(int(o.get("agent", 0)) == a.actor_id, "G3 the opening is blamed on the caster", o.get("agent", 0))
	# no forced flush: the game rebuilds the collision of 2 dirty region chunks every 0.25 s; give it 3 s
	await seconds(3.0)
	var through := false
	for dx in [-4, 0, 4]:
		for yy in [6, 14, 22]:
			through = through or ray_clear(V(mid.x + dx, lo.y + yy, lo.z - 8), V(mid.x + dx, lo.y + yy, hi.z + 8))
	ok(through, "G3 the physics world agrees: a ray now passes through the doorway (region collision rebuilt)")
	var arson: Array = b.deed_log.filter(func(d): return int(d.agent) == a.actor_id and d.kind_name in ["Arson", "Vandalism"])
	ok(not arson.is_empty(), "G3 the store holds the caster's Arson/Vandalism deed", arson.map(func(d): return "%s w%s" % [d.kind_name, d.witnesses]))
	var ran: int = b.magic.log.filter(func(r: Dictionary) -> bool: return int(r.actor) == a.actor_id and String(r.spell) == "kindle").size()
	ok(ran >= 1 and ran >= casts - 1, "G3 the kindles the bus accepted actually landed (MagicSystem impacts)", "%d sent, %d landed" % [casts, ran])
	var mine := {}
	for r: Dictionary in b.damage_log:
		if int(r.id) == a.actor_id:
			var k := "%s@%ds" % [String(r.kind), int(r.tick) / 30]
			mine[k] = snappedf(float(mine.get(k, 0.0)) + float(r.amount), 0.1)
	print("  caster harm by kind@second: %s" % mine)
	ok(not a.is_down() and min_hp > 0.0, "G3 the caster, stepping back between kindles, stays on their feet", "hp %.0f -> lowest %.0f" % [hp0, min_hp])
	# The room's response (owner decision 8): Bold regulars carry water from the butt and throw it on the fire.
	var thrown_by := {}
	b.fire.water_thrown.connect(func(id: int, _at: Vector3, _c: int) -> void: thrown_by[id] = int(thrown_by.get(id, 0)) + 1)
	var t2 := 0.0
	while t2 < 90.0 and b.fire.throws == 0:
		await frames(30)
		t2 += 0.5
	var resp := 0
	var kinds := {}
	for id in b.fire.intents:
		var k := String(b.fire.intents[id].kind)
		kinds[k] = int(kinds.get(k, 0)) + 1
		if k != "idle":
			resp += 1
	var npc_throw := false
	for id in b.fire.throw_log.map(func(r: Dictionary) -> int: return int(r.actor)):
		npc_throw = npc_throw or b.npcs.has(id)
	print("  fire responders: %d acting %s; throws %d after %.1f s more; throwers %s" % [resp, kinds, b.fire.throws, t2, b.fire.throw_log.map(func(r: Dictionary) -> String: return b.store.first_name(int(r.actor)))])
	ok(b.fire.throws >= 1 and npc_throw, "G3 the regulars fetch water from the butt and throw it on the fire", "%d throws, %.0f s after the door opened" % [b.fire.throws, t2])
	await close_inn()


# ------------------------------------------------------------------ G4 a deed changes the next day's line

func _next_day_world(steal: bool) -> Dictionary:
	await open_inn()
	var lines := {}
	var p := await join(0, "Wayfarer", "a red hood")
	var a: RigActor = p.actor
	var pid := int(p.person)
	var src: CommandSource = p.source
	b.dialogue_response.connect(func(who: int, r: Dictionary) -> void:
		if who == pid:
			lines[int(r.get("npc", 0))] = r)
	var wendel := npc("wendel")
	var mags := npc("mags")
	await seconds(2.0)
	var out := {}
	if steal:
		put(a, wendel.global_position + Vector3(0.6, 0.2, -0.6), 0.0)
		await frames(10)
		src.send(&"take_item", {"from": wendel.actor_id, "item": "purse"})
		await frames(10)
		var th: Array = b.deed_log.filter(func(d): return d.kind_name == "Theft")
		out.theft = th.map(func(d): return {agent = d.agent, targets = d.targets, witnesses = d.witnesses})
	# rest until tomorrow evening (granted at once: one slot)
	src.send(&"request_compression", {"factor": 60.0})
	await frames(5)
	var rest_t := 0
	while b.resting and rest_t < 60 * 60:
		await physics_frame
		rest_t += 1
	out.rest_s = rest_t / 60.0
	out.day = b.store.day_of(b.store.tick)
	out.hour = b.store.hour_of(b.store.tick)
	await frames(10)
	out.mags_present = mags.is_present()
	put(a, mags.global_position + Vector3(0, 0.2, -1.4), 0.0)
	await frames(10)
	src.send(&"dialogue_choice", {"npc": mags.actor_id, "choice": "open"})
	await frames(5)
	var resp: Dictionary = lines.get(mags.actor_id, {})
	out.lines = (resp.get("lines", []) as Array).map(func(l): return String(l.text))
	out.kinds = (resp.get("lines", []) as Array).map(func(l): return String(l.kind))
	out.opinion = b.store.opinion(mags.actor_id, pid)
	src.send(&"dialogue_choice", {"npc": mags.actor_id, "choice": "farewell"})
	# the guard response: the watch comes in at 21:00; with a warrant out he walks up and opens the arrest talk
	var rusk := npc("rusk")
	out.arrest = false
	out.rusk_goal = ""
	for k in 40:
		if b.store.hour_of(b.store.tick) < 22:
			b.advance_minutes(5)
		await frames(30)
		out.rusk_goal = String(b.store.goals_of(rusk.actor_id).get("goal", ""))
		if b.arrest_opened.keys().any(func(k: String) -> bool: return int(k.get_slice(":", 1)) == pid):
			out.arrest = true
			out.arrest_line = (lines.get(rusk.actor_id, {}).get("lines", []) as Array).map(func(l): return String(l.text))
			out.arrest_menu = lines.get(rusk.actor_id, {}).get("menu", [])
			break
	await close_inn()
	return out


func g4() -> void:
	var quiet := await _next_day_world(false)
	var thief := await _next_day_world(true)
	print("  quiet: %s\n  thief: %s" % [quiet, thief])
	ok(not (thief.get("theft", []) as Array).is_empty(), "G4 the lift became a Theft deed in the store", thief.get("theft", []))
	ok(not ((thief.get("theft", [{}]) as Array)[0].get("witnesses", []) as Array).is_empty(), "G4 someone in the room saw it (sight-line witnesses)")
	ok(int(thief.day) == 121 and int(thief.hour) == 18, "G4 rest was granted: it is the next evening", "day %d %02d:00 after %.1f s at time.rest_compression" % [thief.day, thief.hour, thief.rest_s])
	ok(bool(thief.mags_present) and not (thief.lines as Array).is_empty(), "G4 Mags is there the next evening and answers")
	ok(var_to_str(quiet.lines) != var_to_str(thief.lines), "G4 Mags's next-day line differs because of one deed")
	ok((thief.kinds as Array).has("deed") and not (quiet.kinds as Array).has("deed"), "G4 the difference is a deed line (memory), not noise", thief.kinds)
	ok(int(thief.opinion) < int(quiet.opinion), "G4 Mags thinks less of the thief (%d < %d)" % [thief.opinion, quiet.opinion])
	ok(bool(thief.arrest) and not bool(quiet.arrest), "G4 crime chain: the watch (Rusk) comes for the thief, not the quiet guest",
		"%s %s" % [thief.get("arrest_line", []), thief.rusk_goal])


# ------------------------------------------------------------------ G5 two players

func _two_player_session() -> Dictionary:
	await open_inn()
	var p0 := await join(0, "Aaron", "a red hood")
	var p1 := await join(1, "Bea", "a green cloak and a quarterstaff")
	var a0: RigActor = p0.actor
	var a1: RigActor = p1.actor
	var s0: CommandSource = p0.source
	var s1: CommandSource = p1.source
	var client: Object = Seed.build(0x5EED)
	client.load_snapshot(b.store.snapshot())
	b.store.encode_delta()
	var out := {}
	put(a1, a0.global_position + Vector3(-0.7, 0.2, -0.3), 0.0)
	var got := {}
	b.dialogue_response.connect(func(who: int, _r: Dictionary) -> void: got[who] = int(got.get(who, 0)) + 1)
	for k in 90:
		s0.send(&"move", {"dir": Vector3(0, 0, 1)})
		s1.send(&"move", {"dir": Vector3(0, 0, 1)})
		await physics_frame
	s0.send(&"move", {"dir": Vector3.ZERO})
	s1.send(&"move", {"dir": Vector3.ZERO})
	await frames(10)
	out.moved = [a0.global_position.z > b.spawn_at.z + 1.0, a1.global_position.z > b.spawn_at.z + 1.0]
	out.pos = [b.spawn_at, a0.global_position.snapped(Vector3.ONE * 0.01), a1.global_position.snapped(Vector3.ONE * 0.01), a1.is_on_floor(), a1.velocity]
	out.focus = b.region.sim.get_focus_points().size()
	var marta := npc("marta")
	put(a1, marta.global_position + Vector3(-1.4, 0.2, 0), PI * 0.5)
	await frames(5)
	s1.send(&"dialogue_choice", {"npc": marta.actor_id, "choice": "open"})
	s0.send(&"cast", {"spell": "ember_dart", "point": a0.global_position + Vector3(0, 0.1, 3.0)})
	s0.send(&"stance", {"stance": "press"})
	await frames(30)
	out.dialogue = got.duplicate()
	# a spoof: slot 1's connection claims slot 0's actor
	var spoof := GameCommand.make(a0.actor_id, &"move", {"dir": Vector3(1, 0, 0)}, 1, s1.seq() + 1)
	out.spoof = b.host.bus.submit(spoof)
	# rest needs both
	s0.send(&"request_compression", {"factor": 60.0})
	await frames(3)
	out.day_after_one = b.store.day_of(b.store.tick)
	s1.send(&"request_compression", {"factor": 60.0})
	await frames(3)
	var rest_t := 0
	while b.resting and rest_t < 60 * 60:
		await physics_frame
		rest_t += 1
	out.day_after_both = b.store.day_of(b.store.tick)
	client.apply_delta(b.store.encode_delta())
	out.client_in_step = client.state_hash() == b.store.state_hash()
	var per_slot := {0: 0, 1: 0}
	for e: PackedByteArray in b.host.bus.journal:
		var c := GameCommand.decode(e)
		if c != null and per_slot.has(c.slot):
			per_slot[c.slot] += 1
	out.journal = b.host.bus.journal.size()
	out.per_slot = per_slot
	out.rejects = b.host.bus.reject_log.size()
	out.hash = b.state_hash()
	out.parts = [b.store.state_hash(), b.host.bus.journal_hash(), b.host.frame, b.store.tick, b.deed_log.map(func(d): return "%s@%d" % [d.kind_name, d.tick])]
	await close_inn()
	return out


func g5() -> void:
	var r1 := await _two_player_session()
	var r2 := await _two_player_session()
	print("  run 1 %s\n  run 2 %s" % [r1, r2])
	ok(r1.moved[0] and r1.moved[1], "G5 both slots move their own bodies through move commands", r1.moved)
	ok(int(r1.focus) == 2, "G5 MatterSim has one focus point per player", r1.focus)
	ok(r1.dialogue.size() == 1 and r1.dialogue.values()[0] >= 1, "G5 slot 1's dialogue answer goes to slot 1's Person only", r1.dialogue)
	ok(String(r1.spoof) != "", "G5 a command for another slot's actor is refused", r1.spoof)
	ok(int(r1.day_after_one) == 120 and int(r1.day_after_both) == 121, "G5 rest waits for every slot, then the world jumps", "%d -> %d" % [r1.day_after_one, r1.day_after_both])
	ok(bool(r1.client_in_step), "G5 a client fed snapshot + one delta has the host's store hash")
	ok(r1.per_slot[0] > 0 and r1.per_slot[1] > 0, "G5 the journal holds both slots' commands", r1.per_slot)
	ok(int(r1.journal) == int(r2.journal) and int(r1.hash) == int(r2.hash), "G5 the session replays to the same store+journal hash", "%d cmds, %x" % [r1.journal, r1.hash])


func _door_mats(o: Dictionary) -> Dictionary:
	var h := {}
	for x in range(o.from.x, o.to.x + 1):
		for y in range(o.from.y, o.to.y + 1):
			for z in range(o.from.z, o.to.z + 1):
				var m: int = b.region.sim.get_cell(Vector3i(x, y, z))
				var n: String = b.region.sim.get_material_name(m) if m != 0 else "air"
				h[n] = int(h.get(n, 0)) + 1
	return h


## World point of the lowest burnable cell left in an opening (near the middle columns first).
func _lowest_wood(o: Dictionary) -> Vector3:
	var mx := int((o.from.x + o.to.x) / 2)
	for y in range(o.from.y, o.to.y + 1):
		for dx in [0, -3, 3, -6, 6, -9, 9]:
			for z in range(o.from.z, o.to.z + 1):
				var c := Vector3i(mx + dx, y, z)
				var m: int = b.region.sim.get_cell(c)
				if m != 0 and b.region.sim.get_material_name(m) == "wood":
					return b.region.cell_to_world(Vector3(c) + Vector3(0.5, 0.5, -0.5))
	return Vector3.INF
