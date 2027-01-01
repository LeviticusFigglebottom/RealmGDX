extends SceneTree
## Cloud Y: the wide country's own dens and hunting grounds, proved as a player meets one. REALM_REGION=1 is set by the
## test; New Journey through the wizard by clicks (old_empire seed 11), then keys only (W held with the camera turned,
## E, a card's button clicked, Esc) along the roads out of Belorgard to the nearest den or ground by road, and off it.
##   WN0  New Journey boots with the country on: 3 to 5 dens and grounds beyond Belorgard's page, the basin's five still
##        there, every one living in the store from the first day
##   WN1  they keep their rules on the real country: apart, off the road, clear of towns, places and live lairs
##   WN2  none is known at the start; walked to by keys, it is found when it comes in sight (toast, map pin), before
##        its card is opened, and not from further than it can be seen
##   WN3  its prompt is up, E opens its card, a button changes the pack, the purse or the health (planted fault: a look
##        that changes nothing reads as nothing changed)
##   WN4  a den presses on the road near it as its numbers say, and one driven off or cleared does not; a ground sends
##        no beasts
##   WN5  quick save, one more act, quick load: the den is as it was saved
##   WN7  a trunk before the eye does not hide a place, a wall does (planted fault: with nothing thin, the trunk hides it)
##   WN6  no SCRIPT ERROR; walked by keys (no teleport); never fell through the world
##
## Run: godot --headless --path game --script res://tests/wild/test_wild_country_nests.gd
## (about 5-10 min on a shared box: run it in the background).

const SEED := 11
const QP := preload("res://tests/qa/qa_play_lib.gd")
const CP := preload("res://tests/wild/test_wild_country_places.gd")     # the roads out, read as its walker reads them
const LJ := preload("res://tests/life/life_journey.gd")
const STEP_M := 22.0

var checks := 0
var fails := 0


func _initialize() -> void:
	OS.set_environment("REALM_REGION", "1")
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## By road from Belorgard to the road point nearest `at`: {length_m, points, roads}.
static func road_to(d: RegionDesign, g: Dictionary, from_hub: Dictionary, at: Vector2) -> Dictionary:
	var best := {"length_m": INF, "points": PackedVector2Array(), "roads": []}
	var near := INF
	for n: Variant in g.keys():
		if not (from_hub["dist"] as Dictionary).has(n):
			continue
		for e: Dictionary in g[n]:
			var poly := CP.leg_points(d, e)
			var along := 0.0
			for i in range(poly.size()):
				if i > 0:
					along += poly[i].distance_to(poly[i - 1])
				var off := poly[i].distance_to(at)
				var total := float(from_hub["dist"][n]) + along
				if off < near - 4.0 or (off < near + 4.0 and total < float(best["length_m"])):
					near = minf(near, off)
					var pts := PackedVector2Array()
					var names: Array = []
					for leg: Dictionary in CP.legs_to(from_hub, "hub", String(n)):
						pts.append_array(CP.leg_points(d, leg))
						names.append(String(leg["id"]))
					pts.append_array(poly.slice(0, i + 1))
					names.append(String(e["id"]))
					best = {"length_m": total, "points": pts, "roads": names}
	var out := PackedVector2Array()
	var pts2: PackedVector2Array = best["points"]
	var acc := STEP_M
	for i in range(pts2.size()):
		if i > 0:
			acc += pts2[i].distance_to(pts2[i - 1])
		if acc >= STEP_M or i == pts2.size() - 1:
			out.append(pts2[i])
			acc = 0.0
	best["points"] = out
	return best


## What the player has that a den or a ground can change.
static func has_now(p: Variant) -> Dictionary:
	var led: ItemLedger = p.v.session.m9_world.item_ledger
	var goods := {}                                        # the pack's own goods (meat, hides), where a hunt's take goes
	for c_v: Variant in (led.slot_state(p.v.local_slot).get("commodities", {}) as Dictionary).values():
		if c_v is Dictionary:
			goods[String((c_v as Dictionary).get("id", ""))] = int(goods.get(String((c_v as Dictionary).get("id", "")), 0)) + int((c_v as Dictionary).get("count", 0))
	return {"pack": str(goods), "purse": p.purse(), "hp": roundi(p.v.player_actor.hp)}


## Does something `wide` m across (0: nothing), set 1.2 m before an eye, hide a post 10 m off? Tried 60 m up, where
## nothing of the country's own stands in the line.
func _hidden_by(v: LivingValley, pl: ValleyPlaces, wide: float) -> bool:
	var eye := v.player_actor.global_position + Vector3(0.0, 60.0, 0.0)
	var body := StaticBody3D.new()
	if wide > 0.0:
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(wide, 8.0, 0.3)
		cs.shape = box
		body.add_child(cs)
	v.world.add_child(body)
	body.global_position = eye + Vector3(0.0, 0.0, 1.2)
	for _i in 4:
		await physics_frame
	var hidden := pl._wall_ray(eye, eye + Vector3(0.0, 0.0, 10.0), v.player_actor)
	body.queue_free()
	await physics_frame
	return hidden


## What stands between, for the log: the ground's own answer, and what the line of sight runs into.
static func _between(pl: ValleyPlaces, v: LivingValley, at: Vector3, sight: float) -> String:
	var rules: Dictionary = (pl.wp.valley["sight"] as Dictionary).duplicate()
	rules["sight_m"] = sight
	var eye := v.player_actor.global_position + Vector3(0, float(rules["eye_h"]), 0)
	var post := Vector3(at.x, v.world.ground_y_at(at.x, at.z), at.z)
	var out := " ground alone: %s;" % String(WildSight.sees(eye, Vector3.ZERO, post, Callable(v.world, &"ground_y_at"), rules)["why"])
	for h: float in rules["post_h"]:
		var q := PhysicsRayQueryParameters3D.create(eye, post + Vector3(0, h, 0))
		q.exclude = [v.player_actor.get_rid()]
		var hit := v.player_actor.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			var c := hit["collider"] as Node
			var what := "?"
			if c is CollisionObject3D:
				var sh := PhysicsServer3D.body_get_shape((c as CollisionObject3D).get_rid(), int(hit["shape"]))
				what = "%s layer %d under %s, shape %d of type %d %s, hit at %s from %s" % [c.name, (c as CollisionObject3D).collision_layer, c.get_parent().name, int(hit["shape"]),
					PhysicsServer3D.shape_get_type(sh), str(PhysicsServer3D.shape_get_data(sh)).left(80), str((hit["position"] as Vector3).snappedf(0.1)), str(eye.snappedf(0.1))]
			out += " %.1f m: %.1f m short: %s;" % [h, (hit["position"] as Vector3).distance_to(q.to), what]
	return out


## What the store keeps of it: the den's own life and this player's hunting there.
static func _kept(pl: ValleyPlaces, v: LivingValley, id: String) -> String:
	var slot := pl.store(v).slot(v.local_slot)
	return JSON.stringify({"life": pl.nest_state(v, id), "hunts": (slot["hunts"] as Dictionary).get(id), "tracked": (slot["tracked"] as Dictionary).get(id)}, "", true)


static func _beasts(pl: ValleyPlaces, v: LivingValley, id: String, at: Vector3) -> int:
	return pl.encounter_hooks(v, at).filter(func(h: Dictionary) -> bool: return String(h["kind"]) == "beast_on_kill" and String(h.get("ref", "")) == id).size()


## Walks up to a place as a player does: W held toward a point inside its reach on this side (its post may be inside
## a hut or a farmhouse), the camera on it; LifeJourney's stepping only for the last few metres when stuck.
func approach(p: Variant, at: Vector3, reach: float) -> float:
	var v: LivingValley = p.v
	var me: Vector3 = v.player_actor.global_position
	var away := Vector2(me.x - at.x, me.z - at.z)
	var stand := clampf(reach - 3.0, 2.0, 8.0)
	var to := at + Vector3(away.normalized().x, 0.0, away.normalized().y) * stand if away.length() > stand else me
	await ground_ready(p, me, to)
	var left: float = await p.walk_keys(to, 1.5, 60.0, true)
	if left > 1.5 and left < 25.0:
		await p.go(to, 1.5)
	p.look_at(at)
	await p.frames(12)
	var now: Vector3 = v.player_actor.global_position
	return Vector2(at.x - now.x, at.z - now.z).length()


## A player waits where the world has not loaded yet: up to 20 s for the floor (a physics ray) to be under every few
## metres from here to `to` (headless the country's blocks stream in behind; a body set on a block before its floor
## is there falls through, which FallNet catches and sends home).
func ground_ready(p: Variant, from: Vector3, to: Vector3) -> bool:
	var v: LivingValley = p.v
	var w := v.world
	var end := Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < end:
		var space := v.player_actor.get_world_3d().direct_space_state
		var ok := true
		var n := maxi(1, int(Vector2(to.x - from.x, to.z - from.z).length() / 3.0))
		for k in range(n + 1):
			var q := from.lerp(to, float(k) / float(n))
			if not w.ground_live_at(q.x, q.z):          # the pager's own word: the block's floor and trees are in
				ok = false
				break
			var gy := w.ground_y_at(q.x, q.z)
			var rq := PhysicsRayQueryParameters3D.create(Vector3(q.x, gy + 2.5, q.z), Vector3(q.x, gy - 4.0, q.z))
			rq.exclude = [v.player_actor.get_rid()]
			if space.intersect_ray(rq).is_empty():
				ok = false
				break
		if ok:
			return true
		await p.frames(10)
	print("  no floor yet between (%d,%d) and (%d,%d) after 20 s" % [roundi(from.x), roundi(from.z), roundi(to.x), roundi(to.z)])
	return false


func _run() -> void:
	var p := QP.new(self, "y_country_nests")
	var wall := Time.get_ticks_msec()
	var seed_s := OS.get_environment("Y_COUNTRY_SEED")      # to try another seed by hand; CI uses the default
	var booted: bool = await p.boot(true, "old_empire", int(seed_s) if seed_s.is_valid_int() else SEED)
	var v: LivingValley = p.v if booted else null
	if v == null or v.world == null or v.world.region == null:
		_gate("WN0", false, "New Journey boots with the country on", "booted %s" % str(booted))
		_end(p)
		return
	var w := v.world
	var d := w.region.design
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	pl.live_to_today(v)
	var st := pl.store(v)
	var rows := pl.country_nests
	var kinds := {"nest": 0, "ground": 0}
	var alive := true
	for r: Dictionary in rows:
		var at: Vector3 = r["pos"]
		kinds[String(r["kind"])] = int(kinds[String(r["kind"])]) + 1
		alive = alive and float((st.nests.get(String(r["id"]), {}) as Dictionary).get("n", 0.0)) > 0.0 and maxf(absf(at.x), absf(at.z)) > 256.0
		print("  COUNTRY %s %s at (%d, %d) biome %s, %.0f m off the road, n %s" % [r["kind"], r["id"], roundi(at.x), roundi(at.z), r["biome"], float(r["road_m"]),
			str((st.nests.get(String(r["id"]), {}) as Dictionary).get("n"))])
	_gate("WN0", rows.size() >= int(pl.wcn.rules["count"][0]) and rows.size() <= int(pl.wcn.rules["count"][1]) and alive and pl.nest_list.size() == rows.size() + 5 and st.nests.has_all(pl.wn.ids),
		"the country has its own few dens and grounds, alive, beside the basin's five", "%d %s, %s" % [rows.size(), str(kinds), "planned in %.1f ms (tried %d)" % [float(pl.wcn.stats["ms"]), int(pl.wcn.stats["tried"])] if pl.wcn.stats.has("ms") else "taken from the journey's own record"])
	var t := WildCountry.RegionTerrain.new(d, w.hamlet_places, w.wild_monsters)
	var bad: Array = []
	for r: Dictionary in rows:
		var q := Vector2((r["pos"] as Vector3).x, (r["pos"] as Vector3).z)
		var why := pl.wcn.spot_fault(t, q, WildCountryNests.road_dist(t.roads(), q), pl.country_list, rows.filter(func(o: Dictionary) -> bool: return o != r))
		if why != "":
			bad.append("%s: %s" % [r["id"], why])
	_gate("WN1", bad.is_empty(), "they keep their rules on the real country", "live lairs known %s, faults %s" % [str(w.wild_monsters != null), str(bad)])

	# The nearest by road; a den before a ground that is not much nearer (its card always has something to give).
	var g := CP.road_graph(d)
	var from_hub := CP.shortest(g, "hub")
	var target := {}
	var route := {"length_m": INF}
	var only := OS.get_environment("Y_NEST_KIND")          # "nest" or "ground", to walk to one of that kind by hand
	for r: Dictionary in rows:
		if only != "" and String(r["kind"]) != only:
			continue
		if pl.hunt.body_of(String(r["id"])) != "":         # hunted with bow and body (test_wild_hunt_journey), not on a card
			continue
		var rt := road_to(d, g, from_hub, Vector2((r["pos"] as Vector3).x, (r["pos"] as Vector3).z))
		rt["cost"] = float(rt["length_m"]) * (1.0 if String(r["kind"]) == "nest" else 1.5)
		if float(rt["cost"]) < float(route.get("cost", INF)):
			route = rt
			target = r
	if target.is_empty():
		_gate("WN2", false, "a den or ground the roads lead to")
		_end(p)
		return
	var id := String(target["id"])
	var at: Vector3 = target["pos"]
	var nest := String(target["kind"]) == "nest"
	var sight := pl.sight_m_of(id)
	print("  to %s: %.0f m by %s" % [id, float(route["length_m"]), str(route["roads"])])
	var found: Dictionary = st.slot(v.local_slot)["discovered"]
	var known0 := rows.filter(func(r: Dictionary) -> bool: return found.has(String(r["id"]))).size()
	var pins0: int = p.markers().size()
	var falls0 := w.respawns
	var found_at := -1.0
	var lost := false
	var stops: Array[Vector3] = []
	for q: Vector2 in route["points"]:
		stops.append(Vector3(q.x, 0.0, q.y))
	for i in range(stops.size()):
		await ground_ready(p, v.player_actor.global_position, stops[i])
		await p.go(stops[i], 3.0)
		if v._is_any_modal_open():
			await p.close_all()
		var me: Vector3 = v.player_actor.global_position
		if found.has(id) and found_at < 0.0:
			found_at = Vector2(at.x - me.x, at.z - me.z).length()
		if i % 10 == 0:
			print("  leg %d of %d, at (%d,%d) %s" % [i, stops.size(), roundi(me.x), roundi(me.z), p.clock_str()])
		if w.respawns > falls0 or Vector2(me.x - stops[i].x, me.z - stops[i].z).length() > 120.0:
			print("  the walk lost the road at leg %d (FallNet respawns %d)" % [i, w.respawns - falls0])
			lost = true
			break
	if not lost:                                           # off the road, eyes on where the going looks trodden
		for left: float in [sight + 6.0, sight - 4.0, 36.0, 28.0, 20.0, 14.0]:
			var me: Vector3 = v.player_actor.global_position
			var gap := Vector2(me.x - at.x, me.z - at.z)
			if found.has(id) or gap.length() <= left:
				continue
			var to := at + Vector3(gap.normalized().x, 0.0, gap.normalized().y) * left
			await ground_ready(p, me, to)
			var short: float = await p.walk_keys(to, 1.5, 40.0, true)
			for side: float in [6.0, -12.0, 18.0]:           # nose against a tree: step round it, one side then the other
				if short <= 3.0 or found.has(id):
					break
				var here: Vector3 = v.player_actor.global_position
				var ahead := Vector3(at.x - here.x, 0.0, at.z - here.z).normalized()
				await p.walk_keys(here + Vector3(-ahead.z, 0.0, ahead.x) * side - ahead * 1.5, 1.5, 12.0, true)
				short = await p.walk_keys(to, 1.5, 40.0, true)
			p.look_at(at)
			await p.frames(45)
			print("  looked from %.0f m: %s" % [Vector2(v.player_actor.global_position.x - at.x, v.player_actor.global_position.z - at.z).length(), str(pl.sees(v, at, sight)) + _between(pl, v, at, sight)])
		if found_at < 0.0 and found.has(id):
			var me: Vector3 = v.player_actor.global_position
			found_at = Vector2(at.x - me.x, at.z - me.z).length()
	var name := String((pl.wn.rec(id)["words"] as Dictionary)["name"])
	var told: Array = p.toasts.filter(func(x: Dictionary) -> bool: return String(x["text"]).containsn(name))
	_gate("WN2", known0 == 0 and found.has(id) and found_at > 0.0 and found_at <= sight + STEP_M and not told.is_empty() and p.markers().size() > pins0,
		"unknown at the start, found when it comes in sight, said and pinned", "known at the start %d; found from about %.0f m (sight %.0f); told %s; pins %d -> %d" % [known0, found_at, sight, str(told.slice(0, 1)), pins0, p.markers().size()])

	if nest:                                                # its grown beasts are live (BeastLairs): walked at upright they are on him before its words can be read, so he creeps, as the place's own prompt says
		Input.action_press(&"crouch")
	var dist: float = await approach(p, at, pl.reach_of(id)) if not lost else INF
	var prompt: String = p.hud_prompt()
	print("  at the den: fight on '%s', its beasts live %s, pick %s" % [str(ValleyKeyGate.fight_on(v)), str(pl.dens.is_live(id)), str(v.last_interact_target.get("kind", ""))])
	await p.key("E")
	await p.frames(6)
	var card: String = p.panel()
	var b0 := has_now(p)
	var idle := CP.changed(b0, has_now(p)).is_empty()        # planted fault: nothing pressed, nothing read as changed
	var ch: Array = []
	var said: Array = []
	var before := _beasts(pl, v, id, at)
	var ns := pl.nest_state(v, id)
	var presses: Array = ["scout", "fight"] if nest else ["track", "stalk", "stalk"]
	for cid: String in presses:
		if not ch.is_empty():
			break
		if await p.press_card(cid):
			await p.frames(8)
			said.append("%s: %s" % [cid, String(pl.last_outcome.get("text", ""))])
			ch = CP.changed(b0, has_now(p))
	_gate("WN3", prompt == "[@interact] " + String((pl.wn.rec(id)["words"] as Dictionary)["prompt"]) and card.contains("card:") and not ch.is_empty() and idle,
		"at it: its prompt, E, its card, and a button changes the pack, the purse or the health (planted fault: no press, no change)",
		"%.1f m '%s' %s | %s | %s" % [dist, prompt, card, str(said), str(ch)])
	if not nest:
		_gate("WN4", before == 0, "a hunting ground sends no beasts to the road")
	else:
		var strong := pl.wn.pressure(id, ns, ValleyPlaces.today(v), ValleyPlaces.hour(v)) >= float(pl.wn.model["swollen_at"]) * 0.5
		var now := _beasts(pl, v, id, at)
		await p.press_card("drive")
		await p.frames(8)
		var drove := bool(pl.last_outcome.get("ok", false)) and String(pl.last_outcome.get("choice", "")) == "drive"
		var after := _beasts(pl, v, id, at)
		_gate("WN4", (now == 1) == strong and ((after == 0) if drove else (after == now)), "a den presses on the road by its numbers; driven off, it does not",
			"pressing %s: %d on the road; drive %s: %d; %s" % [str(strong), now, str(drove), after, String(pl.last_outcome.get("text", ""))])

	Input.action_release(&"crouch")
	await p.close_all()
	var trunk := await _hidden_by(v, pl, 0.5)
	var wall_h := await _hidden_by(v, pl, 8.0)
	var rules: Dictionary = pl.wp.valley["sight"]
	var thin: Variant = rules["thin_m"]
	rules["thin_m"] = 0.0
	var no_thin := await _hidden_by(v, pl, 0.5)
	rules["thin_m"] = thin
	var nothing := await _hidden_by(v, pl, 0.0)
	_gate("WN7", not nothing and not trunk and wall_h and no_thin, "a trunk before the eye does not hide a place, a wall does (planted fault: with nothing thin the trunk hides it)",
		"hidden by nothing %s, a trunk %s, a wall %s, a trunk with nothing thin %s" % [str(nothing), str(trunk), str(wall_h), str(no_thin)])
	var saved := _kept(pl, v, id)
	await LJ.press(self, v, &"quick_save")
	await p.frames(20)
	await p.key("E")
	await p.frames(6)
	await p.press_card("fight" if nest else "stalk")
	await p.frames(6)
	await p.press_card("track" if not nest else "fight")
	await p.frames(6)
	var mid := _kept(pl, v, id)
	await p.close_all()
	await LJ.press(self, v, &"quick_load")
	await p.frames(60)
	pl = ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	var back := _kept(pl, v, id)
	_gate("WN5", back == saved and mid != saved and pl.is_discovered(v, id) and not pl.nest_by_id(id).is_empty(),
		"a save keeps it as it was left, found and all", "saved %s, then %s, loaded %s" % [saved, mid, back])
	_gate("WN6", p.trap.count == 0 and int(p.how["tp"]) == 0 and not lost and w.respawns == falls0, "no SCRIPT ERROR; walked by keys (no teleport); never fell through the world",
		"errors %d %s | how %s | FallNet respawns %d" % [p.trap.count, str(p.trap.lines.slice(0, 4)), str(p.how), w.respawns - falls0])
	print("  wall %.0f s, clock %s" % [(Time.get_ticks_msec() - wall) / 1000.0, p.clock_str()])
	_end(p)


func _end(p: Variant) -> void:
	print("test_wild_country_nests: %d/%d passed" % [checks - fails, checks])
	if p != null and p.v != null:
		await p.finish()
	quit(1 if fails > 0 else 0)
