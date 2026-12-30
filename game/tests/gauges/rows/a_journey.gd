extends "res://tests/qa/pt10/pu_hour.gd"
## SP rows A (V25 V26 V27 V35 G001 G003 G009 G012 A05 A08 V20 V33): a new free journey with rules of the player's own set on the
## Advanced page, then on foot by keys along the country's roads as QA's hour does it (he turns off for what he sees, uses it, talks,
## fights), then from the last settlement out to the edge of the country and against it. Counted as he goes: every party, person and
## beast within 30 m of him, by hundred metres; lands; sounds of the land playing near him; from every hundredth metre what stands
## against the sky (settlement, place) with a free line of sight.
## args: preset= seed= set=world.size:tiny;world.mountainousness:2 hour= mins= see= legs=N edge=1 ride=1
## CONTROL: `empty=1` sets the meetings on the road and beasts to nothing by the first page's own choices: the counters must fall.
## HARNESS: the first waiting hours pass by code (hour=); where the body sticks it is set on (counted STUCK); with ride=1 the horse
## is given and the seat is taken by code if the key fails.
const M := preload("res://tests/gauges/rows/a_menu_lib.gd")
const Plan_ := preload("res://world/region/region_plan.gd")
var m: M
var sets: Dictionary = {}
var legs := 9
var edge := false
var riding := false
var parties := {}
var beasts := {}
var folk := {}
var lands: Array = []
var sounds := {}
var sights := {}
var last_met_m := 0.0
var bare: Array = []
var last_look := -999.0
var last_look_ms := 0
var picks := {}


func arg(k: String, d: String) -> String:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with(k + "="):
			return s.trim_prefix(k + "=")
	return d


func begin() -> bool:
	var tmp := OS.get_user_data_dir().path_join("a_journey")
	DirAccess.make_dir_recursive_absolute(tmp)
	var FDT := preload("res://tests/slice_ws2/test_flagon_door.gd")
	FDT.rooms = RoomsSwitch.NEW_JOURNEYS
	m = M.new(self)
	m.la = FDT.make_launcher(self, tmp, "journey")
	FlagonDoor.one_verb = true
	await m.frames(30)
	m.menu = m.la.menu_node
	await m.click(m.find("NewGameButton"), "New Journey")
	await m.frames(10)
	await m.click(m.find("Experience_sandbox"), "The Open World")
	await m.frames(6)
	await m.click(m.menu._preset_cards_buttons[arg("preset", "old_empire")], "the world's card")
	await m.frames(6)
	(m.find("SeedSpin") as SpinBox).value = int(arg("seed", "1"))
	await m.frames(6)
	if arg("empty", "") == "1":
		for k: Array in [["travel.encounter_rate", 0], ["monsters.pressure", 0]]:
			var ob := m.find("First_" + String(k[0]).replace(".", "_")).find_child("Choice", true, false) as OptionButton
			ob.select(k[1])
			ob.item_selected.emit(k[1])
			await m.frames(3)
			print("[a] first page: %s := %s" % [k[0], str(m.menu.schema_config.get_value(k[0]))])
	for kv: String in arg("set", "").split(";", false):
		print("[a] rule %s" % await m.rule(kv.get_slice(":", 0), kv.get_slice(":", 1)))
	if m.menu.advanced_world_rules_open:
		m.menu.set_advanced_world_rules_open(false)
		await m.frames(8)
	var cl := m.find("CustomRealmLine") as Label
	print("[a] the page says: %s" % (cl.text if cl != null and cl.visible else "no word of custom"))
	var t := Time.get_ticks_msec()
	await m.click(m.find("WizardQuickBeginButton"), "Begin Journey")
	while Time.get_ticks_msec() - t < 400000:
		await process_frame
		if m.la.active_world is LivingValley and (m.la.active_world as LivingValley)._ready_done and not m.la.is_veiled() and not m.la.loading_veil().visible:
			break
	p.v = m.la.active_world as LivingValley
	if p.v == null:
		print("[a] NO VALLEY: %s" % m.texts(root, 900))
		return false
	p.j = {"ok": true, "launcher": m.la, "v": p.v, "tmp": tmp}
	p.t0_tick = p.tick()
	print("[a] in the valley after %d ms; mouse presses %d, not answered %s" % [Time.get_ticks_msec() - t, m.clicks, str(m.missed)])
	return true


func country() -> void:
	var dz: RegionDesign = p.v.world.region.design
	var half := float(dz.plan["bounds"]["half_m"])
	var ls := {}
	var lo := INF
	var hi := -INF
	for i in 41:
		for j in 41:
			var x := lerpf(-half, half, i / 40.0) * 0.98
			var z := lerpf(-half, half, j / 40.0) * 0.98
			var b := Plan_.dominant_biome_at(dz.plan, x, z)
			ls[b] = int(ls.get(b, 0)) + 1
			var y: float = p.v.world.ground_y_at(x, z)
			lo = minf(lo, y)
			hi = maxf(hi, y)
	for k: String in ls:
		ls[k] = roundi(ls[k] * 100.0 / 1681.0)
	var pls := ValleyLife.of(p.v).provider("places") as ValleyPlaces
	pls.ensure_plan(p.v)
	var kinds := {}
	for r: Dictionary in pls.country_list:
		kinds[String(r.poi)] = int(kinds.get(String(r.poi), 0)) + 1
	print("[a] COUNTRY %.0f m from edge to edge; ground %.0f to %.0f m; lands in %% %s" % [half * 2.0, lo, hi, JSON.stringify(ls)])
	print("[a] settlements %s" % str(p.v.session.valley_map.hamlets.map(func(h: Dictionary) -> String: return "%s (%s)" % [h.get("name"), str(h.get("population", h.get("tier", "?")))])))
	print("[a] mouths to dungeons %d; places %d of %d kinds; places a km2 %.1f: %s" % [dz.cave_mouths().size(), pls.country_list.size(), kinds.size(), pls.country_list.size() / (half * half * 4.0 / 1.0e6), JSON.stringify(kinds)])
	print("[a] dungeon sites in the plan %d" % (dz.plan["nodes"] as Array).filter(func(n: Dictionary) -> bool: return String(n["kind"]) == "site").size())


func step_count() -> void:
	super.step_count()
	watch_round()


func look_round() -> void:
	if not riding:
		await super.look_round()
	elif p.v._is_any_modal_open():
		ev("A PAGE OPENS in the saddle", fire())
		await p.close_all()


## Who and what is by him, once every fifteen metres or three seconds.
func watch_round() -> void:
	if Time.get_ticks_msec() - last_look_ms < 700:
		return
	last_look_ms = Time.get_ticks_msec()
	var a := p.v.player_actor
	var at := a.global_position
	var before := parties.size() + beasts.size() + folk.size()
	var in_town := p.v.world.hamlet_containing(at) >= 0 or Vector2(at.x, at.z).length() < 110.0
	for o: Dictionary in folk_all():
		if at.distance_to(o.pos) < 30.0:
			var id := str(o.id)
			if id.begins_with("road:") or id.begins_with("wild:"):
				if not parties.has(id):
					parties[id] = [roundi(walked), p.clock_str(), str(o.name)]
			elif not in_town and not folk.has(id):
				folk[id] = [roundi(walked), str(o.name)]
	for f: Dictionary in p.foes():
		var fk := str(f.get("id", f.get("name", "?")))
		if not beasts.has(fk) and at.distance_to(f["pos"]) < 60.0:
			beasts[fk] = [roundi(walked), p.clock_str(), str(f.get("name", f.get("kind", "?")))]
	for n: Node in root.find_children("*", "AudioStreamPlayer3D", true, false) if roundi(walked) % 60 < 12 else []:
		var au := n as AudioStreamPlayer3D
		if au.playing and au.stream != null and au.global_position.distance_to(at) < 60.0:
			var sn := au.stream.resource_path.get_file() if au.stream.resource_path != "" else String(au.name)
			if not sounds.has(sn):
				sounds[sn] = roundi(walked)
	var pr := p.hud_prompt()
	if pr != "" and not picks.has(pr):
		picks[pr] = roundi(walked)
	if parties.size() + beasts.size() + folk.size() > before or in_town:
		if walked - last_met_m > 250.0:
			bare.append([roundi(last_met_m), roundi(walked), p.clock_str()])
		last_met_m = walked
	if walked - last_look >= 100.0:
		last_look = walked
		var ld := Plan_.dominant_biome_at(p.v.world.region.design.plan, at.x, at.z)
		if lands.is_empty() or lands[-1][1] != ld:
			lands.append([roundi(walked), ld])
		_sight(at)
		_rock(at)


## O04: the lead's own rule is bare rock only above about 45 degrees over more than 2 m. Every 2 m in a square of 100 m round him, on
## ground that is open (a field of its own): the rock cells and how steep the land is there over 4 m.
var rock := {"cells": 0, "rock": 0, "under45": 0, "under25": 0}
func _rock(at: Vector3) -> void:
	var w := p.v.world
	for i in range(-25, 26):
		for j in range(-25, 26):
			var x := at.x + i * 2.0
			var z := at.z + j * 2.0
			if w.terrain_field_at(x, z) == null:
				continue
			rock.cells += 1
			if w.ground_mat_at(x, z) != VoxelTerrainField.Mat.ROCK:
				continue
			rock.rock += 1
			var g := Vector2(w.ground_y_at(x + 2.0, z) - w.ground_y_at(x - 2.0, z), w.ground_y_at(x, z + 2.0) - w.ground_y_at(x, z - 2.0)).length() / 4.0
			if g < 1.0:
				rock.under45 += 1
			if g < 0.47:
				rock.under25 += 1


## A settlement or place more than 250 m off whose top (12 m, a settlement; 6 m, a place) is free of the ground between.
func _sight(at: Vector3) -> void:
	var w := p.v.world
	var eye := at + Vector3(0, 1.6, 0)
	var goals: Array = []
	for h: Dictionary in w.hamlet_places:
		goals.append(["settlement %s" % str(h["idx"]), h["pos"], 12.0])
	var pls := ValleyLife.of(p.v).provider("places") as ValleyPlaces
	for r: Dictionary in pls.country_list:
		goals.append([String(r.poi), Vector2(r.pos.x, r.pos.z), 6.0])
	for g: Array in goals:
		var to := Vector3((g[1] as Vector2).x, w.ground_y_at(g[1].x, g[1].y) + float(g[2]), g[1].y)
		var d := Vector2(to.x - at.x, to.z - at.z).length()
		if d < 250.0 or sights.has(g[0]) and float(sights[g[0]][0]) > d:
			continue
		var free := true
		for k in range(1, 24):
			var q := eye.lerp(to, k / 24.0)
			if w.ground_y_at(q.x, q.z) > q.y:
				free = false
				break
		if free:
			sights[g[0]] = [roundi(d), roundi(walked)]


func to_edge() -> void:
	var a := p.v.player_actor
	var half := float(p.v.world.region.design.plan["bounds"]["half_m"])
	var at := a.global_position
	var dir := Vector2(signf(at.x), 0) if absf(at.x) > absf(at.z) else Vector2(0, signf(at.z))
	ev("to the edge", "from (%d,%d), the edge at %d m" % [at.x, at.z, half])
	var stuck_n := 0
	for _k in 120:
		at = a.global_position
		var out := maxf(absf(at.x), absf(at.z))
		if out > half - 4.0 or over() or stuck_n > 6:
			break
		var to := at + Vector3(dir.x, 0, dir.y) * 30.0
		var left := await p.walk_keys(to, 4.0, 12.0, true)
		step_count()
		if p.v._is_any_modal_open():
			ev("a page on the way to the edge", fire())
			await p.close_all()
		elif left > 8.0:
			stuck_n += 1
			ev("HELD towards the edge", "at (%d,%d), %d m short of the edge: %s | on the screen %s" % [a.global_position.x, a.global_position.z, half - maxf(absf(a.global_position.x), absf(a.global_position.z)), p._what_blocks(to), fire().left(400)])
			await p.seek(to + Vector3(dir.y, 0, dir.x) * 12.0 * (1 if stuck_n % 2 else -1), 3.0, 12.0)
	ev("at the edge", "(%d,%d) of %d m; %s" % [a.global_position.x, a.global_position.z, half, fire().left(600)])


func _run() -> void:
	mins = float(arg("mins", "12"))
	see = float(arg("see", "45"))
	start_h = float(arg("hour", "9"))
	legs = int(arg("legs", "9"))
	edge = arg("edge", "0") == "1"
	riding = arg("ride", "0") == "1"
	p = PT.new(self, "a_journey")
	if not await begin():
		quit(1)
		return
	await p.idle(3.0)
	print("[a] he arrives: %s" % " | ".join(on_screen()).left(1800))
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	country()
	if arg("only", "") == "country":
		quit(0)
		return
	ValleyOrientation.pass_minutes(p.v, int(fposmod(start_h - float(p.v.atmosphere_rig.get_hour()), 24.0) * 60.0))      # HARNESS
	await p.idle(3.0)
	await p.close_all()
	var dz: RegionDesign = p.v.world.region.design
	var h := p.v.player_actor.global_position
	var at_node := {}
	for rd: Dictionary in (dz.plan["roads"] as Array):
		if dz.road_splines.has(String(rd["id"])):
			var sp: PackedVector2Array = dz.road_splines[String(rd["id"])]
			at_node[String(rd["from"])] = sp[0]
			at_node[String(rd["to"])] = sp[sp.size() - 1]
	var start := ""
	for n: String in at_node:
		if start == "" or (at_node[n] as Vector2).distance_to(Vector2(h.x, h.z)) < (at_node[start] as Vector2).distance_to(Vector2(h.x, h.z)):
			start = n
	var rr: Object = RR.new()
	rr.set(&"v", p.v)
	var left_: Array = []
	var ws: Dictionary = rr.call(&"_ways", dz, start)
	for nd: Dictionary in (dz.plan["nodes"] as Array):
		if String(nd["id"]) != start and ws.has(String(nd["id"])) and String(nd["kind"]) in ["hamlet", "settlement", "town", "village"]:
			left_.append(String(nd["id"]))
	if riding:
		await saddle()
	h = p.v.player_actor.global_position
	t0 = Time.get_ticks_msec()
	last_pos = h
	ev("sets out", "goal '%s'" % p.goal())
	var here := start
	var done := 0
	while not left_.is_empty() and not over() and done < legs:
		ws = rr.call(&"_ways", dz, here)
		var nx: String = left_[0]
		for id: String in left_:
			if float(ws[id]["d"]) < float(ws[nx]["d"]):
				nx = id
		left_.erase(nx)
		done += 1
		var pts: PackedVector2Array = RR._points(dz, ws[nx]["legs"])
		ev("the road to %s, %d m" % [nx, pts.size() * 2], "")
		await along(pts)
		ev("ARRIVES at %s" % nx, fire().left(500))
		if not riding:
			await why_here()
			if arg("town", "1") == "1":
				await about_town()
		here = nx
	if edge:
		await to_edge()
	var tail := (Time.get_ticks_msec() - t0) / 1000
	var km := maxf(walked / 1000.0, 0.01)
	print("[a] ==== %d real s, %d m, %d events, at %s %s hp %.0f purse %d, mounted %s" % [tail, roundi(walked), events.size(), p.place(), p.clock_str(), p.v.player_actor.hp, p.purse(), str(ValleyMounts.of(p.v).is_mounted(0))])
	print("[a] MET parties and walk-ins %d (%.1f a km): %s" % [parties.size(), parties.size() / km, JSON.stringify(parties.values())])
	print("[a] MET people outside a village %d: %s" % [folk.size(), JSON.stringify(folk.values()).left(1500)])
	print("[a] MET beasts and foes %d (%.1f a km): %s" % [beasts.size(), beasts.size() / km, JSON.stringify(beasts.values())])
	print("[a] BARE over 250 m with nobody within 30 m: %s" % JSON.stringify(bare))
	gaps.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	print("[a] longest times with nothing: %s" % JSON.stringify(gaps.slice(0, 8)))
	print("[a] lands walked %s" % JSON.stringify(lands))
	print("[a] sounds near him %d: %s" % [sounds.size(), JSON.stringify(sounds)])
	print("[a] SEEN from afar (farthest m, at metre) %s" % JSON.stringify(sights))
	print("[a] words on the HUD %s" % JSON.stringify(picks))
	print("[a] notices %s" % JSON.stringify(p.toasts.map(func(x: Dictionary) -> String: return "%s %s" % [x.at, x.text])).left(6000))
	print("[a] O04 bare rock %s" % JSON.stringify(rock))
	print("[a] stuck %s" % JSON.stringify(p.stuck_spots).left(2000))
	print("[a] errors %d %s" % [p.trap.count, str(p.trap.lines).left(1500)])
	quit(0)


## G002: does anybody here say why the place stands? The nearest resident is asked everything he can be asked, once.
func why_here() -> void:
	var a := p.v.player_actor
	for o: Dictionary in folk_all():
		if str(o.id).begins_with("crowd:") and a.global_position.distance_to(o.pos) < 60.0:
			await p.walk_keys(where_now(str(o.id)), 1.8, 12.0, true)
			await p.idle(0.4)
			var pr := p.hud_prompt()
			if not pr.containsn("talk"):
				continue
			await p.key("E")
			await p.idle(1.2)
			ev("asks %s" % str(o.name), " | ".join(on_screen()).left(1200))
			var said := {}
			for _k in 6:
				var hit := false
				for b: Node in root.find_children("*", "Button", true, false):
					var tx := (b as Button).text.strip_edges()
					if (b as Button).is_visible_in_tree() and not (b as Button).disabled and tx.length() > 3 and not said.has(tx) and not ["farewell", "leave", "close", "threat", "attack", "rob", "steal"].any(func(w: String) -> bool: return tx.containsn(w)):
						said[tx] = true
						(b as Button).pressed.emit()
						await p.idle(0.8)
						print("[a]    he asks '%s': %s" % [tx.left(80), " | ".join(on_screen()).left(500)])
						hit = true
						break
				if not hit:
					break
			await p.close_all()
			return


func saddle() -> void:
	var mo := ValleyMounts.of(p.v)
	mo.grant_horse(0, "bramble", "earned")                       # HARNESS: the horse is his
	await p.go(mo.stable_anchor(), 1.5)
	await p.key("E")
	await p.idle(0.6)
	if p.card_ids().has("saddle"):
		await p.press_card("saddle")
	await p.close_all()
	await p.idle(3.0)
	for _k in 3:
		if mo.is_mounted(0):
			break
		await p.go(mo.body(0).global_position, 1.8)
		await p.key("E")
		await p.idle(2.0)
		await p.close_all()
	print("[a] in the saddle by keys %s" % str(mo.is_mounted(0)))
	if not mo.is_mounted(0):
		print("[a] by the harness %s" % str(mo.mount(0)))
