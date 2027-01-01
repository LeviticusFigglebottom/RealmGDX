extends SceneTree
## AI track gate: the real LivingValley, headless. Residents keep their schedule (walked, not teleported), sit one to
## a seat, carry real names; at most one caption is ever up; road traffic and wildlife respect their limits; nothing
## raises a script error and nothing is left behind on teardown.
##   Godot --headless --path game --script res://ai/tests/test_valley_life.gd

const PEOPLE := 23                     # Belorgard's nineteen and the four of the Flagon's old room (flagon_house.json)
const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const _Log := preload("res://ai/tests/ai_test_log.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")

var _passed := 0
var _failed := 0
var _log: Logger = null


## Out of the beasts' sight and still near enough that the open country, which keeps only the beasts round a player, keeps the valley's.
const AFAR := Vector3(WildlifeHerds.STREAM_R_M * 0.75, 0.0, 0.0)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(id: String, cond: bool, title: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] [%s] %s -- %s" % [id, title, detail])
	else:
		_failed += 1
		print("  [FAIL] [%s] %s -- %s" % [id, title, detail])


func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _sim(d: AiDirector, seconds: float, step := 0.1) -> void:
	var n := int(ceil(seconds / step))
	for _i in n:
		d.tick(step)


## Where a player stands who comes close to somebody at `base`.
func places_near(base: Vector2) -> Vector3:
	return Vector3(base.x + 0.3, 0.0, base.y)


func _scene_sig(d: AiDirector) -> String:
	var parts: PackedStringArray = []
	for r: Dictionary in d.residents.roster():
		parts.append("%s=%s/%s" % [String(r["key"]), String(r["zone"]), String(r["activity"])])
	return "|".join(parts)


func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	root.size = Vector2i(1600, 900)
	await _settle(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var tmp := OS.get_user_data_dir().path_join("ai_valley_life_test")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	await _settle(4)
	lv.set_process(false)          # the test drives the AI itself, with a fixed step
	lv._mount_ai_stack(true)       # build the bodies too (headless boots without them)
	var d: AiDirector = lv.ai_director
	_gate("LIFE-01", d != null and d.residents != null and d.residents.agents.size() == PEOPLE and lv.world.villagers.is_empty(),
		"AiDirector is mounted with the 23 residents (the four of the Flagon's old room among them) and the old route-walkers are gone",
		"agents=%d legacy=%d clock_mode=%s" % [d.residents.agents.size() if d != null else -1, lv.world.villagers.size(), String(d.clock.mode)])

	# ---- the four hours: where the schedule says, four different scenes ----
	var golden: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../docs/ai-schedules/golden.json")))
	var sigs: Dictionary = {}
	var hour_notes: PackedStringArray = []
	var mismatch := 0
	var checked := 0
	var outdoors_by_hour: Dictionary = {}
	for hour: int in [6, 12, 18, 0]:
		d.set_hour(float(hour), 0)
		_sim(d, 3.0)
		sigs[hour] = _scene_sig(d)
		var out := 0
		var seated := 0
		for r: Dictionary in d.residents.roster():
			if String(r["phase"]) in ["at", "walk"]:
				out += 1
			if bool(r["seated"]):
				seated += 1
			var a := d.residents.agent(String(r["key"]))
			var want := d.table.at(String(a.person["row_key"]), hour * 60, false, 0)
			# What the table plans for that person (at_person: the jittered row, then the town's crisis layer, cloud P
			# part 2: a town in plenty sends some to the Flagon's tables of an evening); the live agent must be there.
			var got := d.table.at_person(a.person, hour * 60, false)
			checked += 1
			# The live agent runs the jittered row; it must be what the table says for that person.
			if String(r["zone"]) != String(got["zone"]) or String(r["activity"]) != String(got["activity"]):
				mismatch += 1
			if want.is_empty():
				mismatch += 1
		outdoors_by_hour[hour] = out
		hour_notes.append("%02d:00 outdoors=%d seated=%d" % [hour, out, seated])
	var distinct := {}
	for h: int in sigs.keys():
		distinct[sigs[h]] = true
	_gate("LIFE-02", mismatch == 0 and checked == 4 * PEOPLE and not golden.is_empty(),
		"At 06:00, 12:00, 18:00 and 00:00 every resident is in the zone and activity the schedule table gives",
		"checked=%d mismatches=%d" % [checked, mismatch])
	_gate("LIFE-03", distinct.size() == 4 and int(outdoors_by_hour[12]) >= 12 and int(outdoors_by_hour[0]) <= 4 and int(outdoors_by_hour[18]) >= 10,
		"The four hours are four different scenes: a working noon, a tavern evening, a sleeping midnight",
		"; ".join(hour_notes))

	# ---- a walked morning: 05:30 -> 09:00 with the clock running ----
	d.set_hour(5.5, 0)
	d.clock.set_free_running(5.5 * 60.0)
	var max_walking := 0
	var t := 0.0
	while d.clock.minute_f() < 9.0 * 60.0 and t < 1200.0:
		d.tick(0.1)
		t += 0.1
		max_walking = maxi(max_walking, int(d.residents.counts.get("walking", 0)))
	var at_place := 0
	var awake := 0
	var worst := ""
	var in_wall := 0
	for r: Dictionary in d.residents.roster():
		if not (String(r["phase"]) in ["at", "walk"]):
			continue
		awake += 1
		var pos: Vector3 = r["pos"]
		var a := d.residents.agent(String(r["key"]))
		var zone_o := d.places.zone_origin(String(r["zone"]))
		var near_target := Vector2(pos.x, pos.z).distance_to(r["target"] as Vector2) <= 6.0
		var roaming := bool(a.act.get("patrol", false)) or a.act.has("rows") or a.act.has("cycle") or a.act.has("alt_anchor")
		if (near_target and String(r["phase"]) == "at") or (roaming and Vector2(pos.x, pos.z).distance_to(zone_o) < 90.0):
			at_place += 1
		else:
			worst += "%s(%s %s %.0fm) " % [String(r["name"]), String(r["activity"]), String(r["phase"]), Vector2(pos.x, pos.z).distance_to(r["target"] as Vector2)]
		if d.nav.box_index_at(Vector2(pos.x, pos.z), -0.25) >= 0 and not (String(r["activity"]) in ["stall_front", "closing_stall"]):
			in_wall += 1
			worst += "%s(in wall: %s %s, box %s) " % [String(r["name"]), pos, String(r["activity"]), d.nav.boxes[d.nav.box_index_at(Vector2(pos.x, pos.z), -0.25)]]
	_gate("LIFE-04", awake >= 12 and float(at_place) >= 0.9 * float(awake) and max_walking >= 5 and in_wall == 0,
		"From 05:30 to 09:00 people leave their doors, walk to work and are at their stations (>= 90 %), none inside a wall",
		"sim=%.0fs awake=%d at_place=%d peak_walking=%d in_wall=%d %s" % [t, awake, at_place, max_walking, in_wall, worst])

	# ---- somebody who gave a player room goes back to his place, also when he is no longer among the nearest who look round ----
	var aside := 0
	var kept_off: PackedStringArray = []
	d.set_hour(10.5, 0)
	_sim(d, 4.0)
	for a: ValleyResidents.Agent in d.residents.agents:
		if a.phase != ValleyResidents.PH_AT or a.seat_id != "" or not is_finite(a.dwell_t) or aside >= 4:
			continue
		var by := places_near(a.base)
		for _i in 24:
			await process_frame
			d.residents.tick(0.1, [by])
		if a.tier != ValleyResidents.TIER_A or a.aside.at.length() < 0.4:
			continue
		while (Engine.get_process_frames() + a.eid) % 4 == 0:      # not in the very frame he looks round in: the player is gone before that
			await process_frame
		for _i in 6:
			d.residents.tick(0.1, [by + Vector3(ValleyResidents.TIER_A_M + 20.0, 0.0, 0.0)])
		if a.tier == ValleyResidents.TIER_A:
			continue
		aside += 1
		for _i in 40:
			await process_frame
			d.residents.tick(0.1, [by + Vector3(ValleyResidents.TIER_A_M + 20.0, 0.0, 0.0)])
		if a.aside.at.length() > 0.05:
			kept_off.append("%s stands %.2f m beside his place" % [a.speaker, a.aside.at.length()])
	_gate("LIFE-19", aside >= 2 and kept_off.is_empty(), "Who stepped aside for a player and is then out of the nearest twelve goes back to his place",
		"asked=%d %s" % [aside, ", ".join(kept_off)])

	# ---- a walked evening: 17:00 -> 19:30, the tavern forecourt fills, one person to a seat ----
	d.set_hour(17.0, 0)
	d.clock.set_free_running(17.0 * 60.0)
	t = 0.0
	var max_double := 0
	while d.clock.minute_f() < 19.5 * 60.0 and t < 900.0:
		d.tick(0.1)
		t += 0.1
		max_double = maxi(max_double, d.places.double_booked())
	var seated_n := 0
	var seat_ids := {}
	var seat_far := 0
	for r: Dictionary in d.residents.roster():
		if bool(r["seated"]):
			seated_n += 1
			seat_ids[String(r["seat"])] = true
			var s: Dictionary = d.places.seats[String(r["seat"])]
			var pos: Vector3 = r["pos"]
			if Vector2(pos.x, pos.z).distance_to(s["pos"] as Vector2) > 0.05:
				seat_far += 1
	_gate("LIFE-05", seated_n >= 6 and seat_ids.size() == seated_n and max_double == 0 and seat_far == 0,
		"By 19:30 the tavern benches are taken, one person to a seat, each sitting exactly on it",
		"seated=%d distinct_seats=%d double_booked_peak=%d off_seat=%d" % [seated_n, seat_ids.size(), max_double, seat_far])

	# ---- names ----
	var bad_names: PackedStringArray = []
	var seen := {}
	for a: ValleyResidents.Agent in d.residents.agents:
		if not d.gate.is_real_name(a.speaker) or seen.has(a.speaker):
			bad_names.append(a.speaker)
		seen[a.speaker] = true
	for g: Dictionary in d.traffic.roster():
		for n_v: Variant in (g["names"] as Array):
			if not d.gate.is_real_name(String(n_v)):
				bad_names.append(String(n_v))
	_gate("LIFE-06", bad_names.is_empty() and not d.gate.is_real_name("merchant") and not d.gate.is_real_name("night_watch_1"),
		"Every resident and road person has a real, unique speaker name; role ids are refused", "bad=%s" % ", ".join(bad_names))

	# ---- one draw call a body ----
	d.set_hour(12.0, 0)
	_sim(d, 4.0)
	var rigs := 0
	var multi := 0
	for a: ValleyResidents.Agent in d.residents.agents:
		if a.rig != null:
			rigs += 1
			# The rig keeps hidden per-bone source meshes for its bake; what is DRAWN is its skin list.
			var drawn_n := 0
			for sk: MeshInstance3D in a.rig.skins:
				if sk.visible:
					drawn_n += 1
			if drawn_n != 1 or a.rig.body_mesh.mesh.get_surface_count() != 1 or not a.rig.is_in_group(VoxelRig.GROUP):
				multi += 1
	var shadow_n := int(d.residents.counts.get("shadow", 0))
	_gate("LIFE-07", rigs >= 10 and multi == 0 and shadow_n <= ValleyResidents.SHADOW_CASTERS,
		"A drawn resident is one skinned draw in the VoxelRig group; at most %d cast shadows" % ValleyResidents.SHADOW_CASTERS,
		"rigs=%d not_single=%d shadow_casters=%d drawn_meshes=%d counts=%s" % [rigs, multi, shadow_n, d.drawn_mesh_count(), str(d.residents.counts)])

	# ---- captions: never two at once, never a role id ----
	var strip: CaptionStrip = lv.caption_strip
	var peak := 0
	var market := d.places.zone_origin("market")
	var actor: Node3D = lv.player_actor
	var said_before := d.gate.shown
	for i in 2400:
		var ang := float(i) * 0.011
		var p := market + Vector2(cos(ang), sin(ang)) * (4.0 + 3.0 * sin(float(i) * 0.003))
		actor.global_position = Vector3(p.x, lv.world.ground_y_at(p.x, p.y) + 0.1, p.y)
		d.tick(0.1)
		if i % 600 == 300:
			# Other systems push straight at the strip (shops, combat feel): still one at a time.
			for k in 3:
				strip.push_caption(&"test_direct", "Direct line %d" % (i + k), SoundBank.BUS_VOICE, "Marta Brewer", true)
		peak = maxi(peak, strip.visible_caption_count())
		if i % 10 == 0:
			strip._process(1.0)
	var bad_caps: PackedStringArray = []
	for rec: Dictionary in d.gate.log:
		var line := "%s: %s" % [String(rec["speaker"]), String(rec["text"])]
		if line.length() > 48 or not d.gate.is_real_name(String(rec["speaker"])):
			bad_caps.append(line)
	_gate("LIFE-08", peak <= 1 and d.gate.shown > said_before and bad_caps.is_empty() and d.gate.max_seen_visible <= 1,
		"Four minutes in the market: never more than one caption up, every line under a real name and <= 48 characters",
		"max=%d peak_visible=%d barks_shown=%d dropped=%d bad=%s sample=%s" % [strip.max_visible_captions, peak, d.gate.shown - said_before, d.gate.dropped, ", ".join(bad_caps),
			("%s: %s" % [String(d.gate.last_record.get("speaker", "")), String(d.gate.last_record.get("text", ""))])])

	# ---- road traffic ----
	d.set_hour(10.0, 0)
	var carts := 0
	var in_keep_out := 0
	var peak_people := 0
	var peak_carts := 0
	for g: Dictionary in d.traffic.roster():
		if String(g["type"]) == "cart":
			carts += 1
	for i in 3000:
		d.tick(0.2)
		peak_people = maxi(peak_people, int(d.traffic.counts["drawn_people"]))
		peak_carts = maxi(peak_carts, int(d.traffic.counts["drawn_carts"]))
		if i % 25 == 0:
			for g: Dictionary in d.traffic.roster():
				var gp: Vector3 = g["pos"]
				for ko: Dictionary in d.traffic.keep_out:
					if bool(g["moving"]) and String(g["road"]) == String(ko["road"]) and Vector2(gp.x, gp.z).distance_to(ko["c"] as Vector2) < float(ko["r"]) - 1.5:
						in_keep_out += 1
	# Stand in front of a cart: it stops, and it does not push.
	var cart: RoadTraffic.Group = null
	for g: RoadTraffic.Group in d.traffic.groups:
		if g.is_cart and g.moving:
			cart = g
			break
	var stopped := false
	var cart_gap := 0.0
	if cart != null:
		for i in 80:
			var fwd := Vector3(sin(cart.yaw), 0.0, cos(cart.yaw))
			if i == 0:
				actor.global_position = cart.pos + fwd * 3.0
			d.tick(0.1)
		stopped = cart.slow < 0.05
		cart_gap = cart.pos.distance_to(actor.global_position)
	_gate("LIFE-09", d.traffic.groups.size() >= 8 and carts >= 1 and carts <= 4 and peak_carts <= 4 and peak_people <= 12 and in_keep_out == 0 and stopped and cart_gap > 1.5,
		"Roads carry carts and walkers inside the caps, never into the bandit camp or the wolf den, and a cart stops for a player",
		"groups=%d carts=%d peak_drawn_people=%d peak_drawn_carts=%d in_keep_out=%d cart_stopped=%s gap=%.1fm share@03:00=%.2f" % [
			d.traffic.groups.size(), carts, peak_people, peak_carts, in_keep_out, str(stopped), cart_gap, d.traffic.moving_share(180.0)])

	# ---- wildlife ----
	var w := d.wildlife
	var bad_place := 0
	for a: WildlifeHerds.Animal in w.animals:
		for ko: Dictionary in w.keep_out:
			if a.home.distance_to(ko["c"] as Vector2) < float(ko["r"]):
				bad_place += 1
	var deer := w.nearest("deer", Vector3(200, 0, 200))
	var sneak_ok := false
	var sprint_ok := false
	var herd_ok := false
	if deer != null:
		var at := Vector3(deer.pos.x + 12.0, 0.0, deer.pos.y)
		for _i in 30:
			w.tick(0.1, [{"pos": at, "gait": "sneak"}])
		sneak_ok = deer.state != WildlifeHerds.FLEE
		var before := w.flee_events
		for _i in 10:
			w.tick(0.1, [{"pos": at, "gait": "sprint"}])
		sprint_ok = deer.state == WildlifeHerds.FLEE
		herd_ok = w.flee_events - before >= 2
	_gate("LIFE-10", int(w.counts["deer"]) >= 3 and int(w.counts["birds"]) >= 3 and bad_place == 0 and sneak_ok and sprint_ok and herd_ok
			and is_equal_approx(w.flee_radius("deer", "sneak"), 6.0) and is_equal_approx(w.flee_radius("deer", "sprint"), 21.0),
		"Wildlife is placed outside town, camp and den; a deer ignores a sneaking hunter at 12 m and the herd bolts from a sprinting one",
		"deer=%d rabbits=%d birds=%d bad_place=%d sneak_calm=%s sprint_flees=%s herd_follows=%s draw_meshes=%d" % [
			int(w.counts["deer"]), int(w.counts["rabbit"]), int(w.counts["birds"]), bad_place, str(sneak_ok), str(sprint_ok), str(herd_ok), w.drawn_mesh_count()])

	# ---- round two: walk frames, crows, the wagon, unstretched tables, a taken seat, over-head lines ----
	var frames_seen: Dictionary = {}
	for _i in 600:
		w.tick(0.1, [{"pos": AFAR, "gait": "walk"}])
		for a: WildlifeHerds.Animal in w.animals:
			frames_seen[String(WildlifeHerds.MODEL[a.species]) + "_" + WildlifeHerds.frame_of(a)] = true
	var rabbit := w.nearest("rabbit", Vector3(200, 0, 200))
	var alert_seen := false
	if rabbit != null:
		var r_at := Vector3(rabbit.pos.x + w.flee_radius("rabbit", "walk") * 1.3, 0.0, rabbit.pos.y)
		for _i in 12:
			w.tick(0.1, [{"pos": r_at, "gait": "walk"}])
			alert_seen = alert_seen or WildlifeHerds.frame_of(rabbit) == "alert"
	var want_frames := ["deer_walk_a", "deer_walk_b", "boar_walk_a", "fox_walk_a", "crow_walk_a", "crow_peck", "bird_peck", "rabbit_hop_b"]
	var missing_frames: PackedStringArray = []
	for fr: String in want_frames:
		if not frames_seen.has(fr) or not AiVoxelModels.has_model(fr):
			missing_frames.append(fr)
	_gate("LIFE-13", missing_frames.is_empty() and alert_seen and int(w.counts["crow"]) >= 2,
		"Animals amble on their walk frames between mouthfuls, birds peck, a wary rabbit sits up, and there are crows",
		"crows=%d ambling_now=%d frames_seen=%d missing=%s rabbit_alert=%s" % [int(w.counts["crow"]), int(w.counts["ambling"]), frames_seen.size(), ", ".join(missing_frames), str(alert_seen)])

	# ---- round three: an arrow landing near a herd scatters it; a passing cart makes deer look up ----
	var deer2 := w.nearest("deer", Vector3(-200, 0, -200))
	var arrow_ok := false
	var cart_ok := false
	var cart_calm := false
	if deer2 != null:
		for _i in 80:
			w.tick(0.1, [{"pos": AFAR, "gait": "walk"}])
		var calm_before := deer2.state != WildlifeHerds.FLEE
		var scares := w.arrow_scares
		w.notify_arrow_impact(Vector3(deer2.pos.x + 3.0, 0.0, deer2.pos.y))
		w.tick(0.1, [{"pos": AFAR, "gait": "sneak"}])
		arrow_ok = calm_before and deer2.state == WildlifeHerds.FLEE and w.arrow_scares > scares
	var deer3: WildlifeHerds.Animal = null
	for a: WildlifeHerds.Animal in w.animals:
		if a.species == "deer" and a.state == WildlifeHerds.GRAZE and (deer2 == null or a.herd != deer2.herd):
			deer3 = a
			break
	if deer3 != null:
		var cart_at := Vector3(deer3.pos.x + 7.0, 0.0, deer3.pos.y)
		w.set_carts([cart_at])
		for _i in 5:
			w.tick(0.1, [{"pos": AFAR, "gait": "walk"}])
		cart_ok = deer3.state == WildlifeHerds.WARY and w.cart_wary >= 1
		w.set_carts([])
		for _i in 120:
			w.tick(0.1, [{"pos": AFAR, "gait": "walk"}])
		cart_calm = deer3.state == WildlifeHerds.GRAZE
	var col_body := d.residents.find_child("SeatsAndTablesColliders", false, false) as StaticBody3D
	var col_n := col_body.get_child_count() if col_body != null else 0
	# WS2 (51854692): when the world's walkable Flagon hall furnishes inn_bar / inn_tables, ValleyResidents leaves
	# out its own seats, tables, serving board and casks there, so fewer boxes remain (16 on 900cf90, was >= 20).
	var inn_world := bool(d.residents.call(&"_world_furnished", "inn_bar"))
	var col_min := 12 if inn_world else 20
	_gate("LIFE-17", arrow_ok and cart_ok and cart_calm and col_body != null and col_body.collision_layer == 1 and col_n >= col_min,
		"An arrow landing 3 m from a grazing deer sends it running; a cart passing 7 m off makes a deer look up, and it grazes again once the cart is gone; seats and tables carry world colliders",
		"arrow_bolts=%s cart_wary=%s calm_after=%s colliders=%d" % [str(arrow_ok), str(cart_ok), str(cart_calm), col_n])

	var wagons := 0
	for g: RoadTraffic.Group in d.traffic.groups:
		if g.wagon:
			wagons += 1
	var asm: Dictionary = d.traffic.get(&"_assemblies")
	var hub_off := 0.0
	var wheel_n := {"cart": 0, "wagon": 0}
	for an: String in asm.keys():
		var parts: Array = asm[an]
		var body := String((parts[0] as Dictionary)["model"])
		var markers: Dictionary = ((AiVoxelModels.doc()["models"] as Dictionary)[body] as Dictionary).get("markers", {})
		for i in range(1, parts.size()):
			wheel_n[an] = int(wheel_n[an]) + 1
			var at: Vector3 = (parts[i] as Dictionary)["at"]
			var best := INF
			for mk: String in markers.keys():
				if mk.begins_with("hub"):
					var m: Array = markers[mk]
					best = minf(best, at.distance_to(Vector3(float(m[0]), float(m[1]), float(m[2])) * AiVoxelModels.S))
			hub_off = maxf(hub_off, best)
	var table_mesh := AiProps.build_furniture([], [{"pos": Vector3.ZERO, "yaw": 0.0, "size": Vector2(3.0, 0.8)}])
	var one_table := AiVoxelModels.size_m("table")
	var tb := table_mesh.get_aabb().size if table_mesh != null else Vector3.ZERO
	var table_ok := absf(tb.z - one_table.z) < 0.01 and absf(tb.y - one_table.y) < 0.01 and absf(tb.x - 2.0 * one_table.x) < 0.01
	var goods_n := (d.residents.call(&"_goods_list") as Array).size()
	_gate("LIFE-14", wagons == 1 and int(wheel_n["cart"]) == 2 and int(wheel_n["wagon"]) == 4 and hub_off < 0.001 and table_ok and goods_n >= (4 if inn_world else 7),
		"One arterial cart is a four-wheel wagon, every wheel sits on its hub marker, a 3 m table is two models end to end, goods stand by the serving board and the granary bay",
		"wagons=%d cart_wheels=%d wagon_wheels=%d worst_hub_offset=%.4f m table=%s (model %s) goods=%d" % [wagons, int(wheel_n["cart"]), int(wheel_n["wagon"]), hub_off, str(tb), str(one_table), goods_n])

	# A player sits down on a bench somebody holds: the resident goes to another seat or stands by.
	d.set_hour(20.0, 0)
	_sim(d, 60.0)
	var sitter: ValleyResidents.Agent = null
	for a: ValleyResidents.Agent in d.residents.agents:
		if a.seated and a.seat_id != "":
			sitter = a
			break
	var took := false
	var moved := false
	var freed := false
	var taken_id := ""
	if sitter != null:
		taken_id = sitter.seat_id
		var sp2: Vector2 = (d.places.seats[taken_id] as Dictionary)["pos"]
		actor.global_position = Vector3(sp2.x, lv.world.ground_y_at(sp2.x, sp2.y) + 0.05, sp2.y)
		actor.set(&"sitting", &"sit")
		d.tick(0.1)
		took = String((d.places.seats[taken_id] as Dictionary)["holder"]) == "player:%d" % int(actor.get(&"slot"))
		moved = sitter.seat_id != taken_id and not sitter.seated
		_sim(d, 20.0)
		var doubled_seat := sitter.seat_id == taken_id
		actor.set(&"sitting", &"")
		d.tick(0.1)
		freed = String((d.places.seats[taken_id] as Dictionary)["holder"]) == "" and not doubled_seat
	_gate("LIFE-15", sitter != null and took and moved and freed and d.residents.reseats >= 1,
		"The player sitting on a held bench takes the seat; the resident re-routes; the seat is free again when the player stands",
		"seat=%s player_holds=%s resident_moved=%s to=%s freed_after=%s reseats=%d" % [taken_id, str(took), str(moved), (sitter.seat_id if sitter != null and sitter.seat_id != "" else "standing"), str(freed), d.residents.reseats])

	# An ambient line from within 6 m goes over the speaker's head, not on the strip; from 9 m it goes on the strip.
	var speaker_a: ValleyResidents.Agent = null
	for a: ValleyResidents.Agent in d.residents.agents:
		if a.drawn and a.rig != null and a.rig.is_inside_tree() and (sitter == null or a != sitter):
			speaker_a = a
			break
	var near_ok := false
	var far_ok := false
	var strip_during_label := -1
	var label_cleared := false
	if speaker_a != null:
		strip.clear_captions()
		d.gate.now_s += 200.0
		var before_l := d.gate.labels_shown
		near_ok = d.gate.say(speaker_a.speaker, "Mind the step there.", {"speaker_pos": speaker_a.pos, "listener_pos": speaker_a.pos + Vector3(3.0, 0.0, 0.0),
			"head_node": speaker_a.rig, "head_height": speaker_a.rig.height}) and d.gate.labels_shown == before_l + 1 and d.gate.label_visible()
		strip_during_label = strip.visible_caption_count()
		d.gate.now_s += 200.0
		far_ok = d.gate.say(speaker_a.speaker, "Fine weather for it.", {"speaker_pos": speaker_a.pos, "listener_pos": speaker_a.pos + Vector3(9.0, 0.0, 0.0),
			"head_node": speaker_a.rig, "head_height": speaker_a.rig.height}) and d.gate.labels_shown == before_l + 1 and strip.visible_caption_count() == 1
		label_cleared = not d.gate.label_visible()
		await _settle(2)
	_gate("LIFE-16", speaker_a != null and near_ok and strip_during_label == 0 and far_ok and label_cleared,
		"A line spoken within 6 m hangs over the speaker's head and the strip stays empty; from 9 m it goes on the strip and the label comes down",
		"near_overhead=%s strip_while_label=%d far_on_strip=%s label_cleared=%s radius=%.0f m" % [str(near_ok), strip_during_label, str(far_ok), str(label_cleared), d.gate.label_radius_m])

	# ---- Ser Aldric is one man: on the yard post by day, not at midnight ----
	var ce: Node = lv.combat_encounters
	d.set_hour(0.0, 0)
	d.tick(0.1)
	var night_present := bool((ce.call(&"get_target_status", "duelist_ser_aldric") as Dictionary).get("alive", false)) \
		and bool(((ce.get(&"_targets_by_id") as Dictionary)["duelist_ser_aldric"] as Dictionary).get("present", true))
	var night_duel: Dictionary = ce.call(&"start_sparring_duel")
	d.set_hour(12.0, 0)
	d.tick(0.1)
	var day_present := bool(((ce.get(&"_targets_by_id") as Dictionary)["duelist_ser_aldric"] as Dictionary).get("present", true))
	var aldric := d.residents.agent("ser_aldric")
	var doubled := aldric != null and aldric.rig != null and aldric.rig.visible and day_present and d.residents.duelist_proxy
	var day_duel: Dictionary = ce.call(&"start_sparring_duel")
	_gate("LIFE-12", not night_present and not bool(night_duel.get("ok", true)) and day_present and bool(day_duel.get("ok", false)) and not doubled,
		"Ser Aldric is asleep at midnight (no duel) and on the yard post at noon (duel offered), never drawn twice",
		"night_present=%s night_duel=%s day_present=%s day_duel=%s drawn_twice=%s" % [str(night_present), str(night_duel.get("error", "ok")), str(day_present), str(day_duel.get("ok", false)), str(doubled)])

	# ---- the turn of a shift: they set out one after another, in their order, all within a second; a jump of the time finds all in place
	var rs := d.residents
	var turn := -1
	var most := 0
	for m in range(5 * 60, 22 * 60):
		var turning := 0
		for a: ValleyResidents.Agent in rs.agents:
			var x := d.table.at_person(a.person, m - 1, false)
			var y := d.table.at_person(a.person, m, false)
			turning += int(String(x["zone"]) != String(y["zone"]) or String(x["activity"]) != String(y["activity"]))
		if turning > most:
			most = turning
			turn = m
	var out_of_step := func(m: int) -> Array:
		var late: Array = []
		for a: ValleyResidents.Agent in rs.agents:
			var pl := d.table.at_person(a.person, m, false)
			if String(pl["zone"]) != a.zone or String(pl["activity"]) != a.activity:
				late.append(a.key)
		return late
	var before := func() -> void:
		d.set_hour(float(turn - 1) / 60.0, 0)
		rs.tick(1.0 / 60.0)
		rs.tick(1.0 / 60.0)
		d.clock.set_free_running(float(turn))
		for i in range(0, rs.agents.size(), 4):           # and a town with more on one watch than this one: every fourth is due too
			rs.agents[i].zone = "before the turn"
	before.call()
	var due: Array = out_of_step.call(turn)
	var a_frame := 0
	var left_in_order := true
	var frames := 0
	while frames < 120:
		var waiting: Array = out_of_step.call(turn)
		if waiting.is_empty():
			break
		rs.tick(1.0 / 60.0)
		frames += 1
		var gone := waiting.size() - (out_of_step.call(turn) as Array).size()
		a_frame = maxi(a_frame, gone)
		left_in_order = left_in_order and out_of_step.call(turn) == waiting.slice(gone)
	before.call()
	rs.tick(1.0 / 60.0)
	var half: Array = out_of_step.call(turn)
	d.set_hour(3.0, 0)                                # he lies down in the middle of it
	rs.tick(1.0 / 60.0)
	var slept: Array = out_of_step.call(3 * 60)
	before.call()
	rs.tick(0.4)
	rs.tick(0.4)
	var slow: Array = out_of_step.call(turn)          # a slow machine: the second holds all the same
	_gate("LIFE-18", due.size() >= 5 and a_frame == 1 and left_in_order and frames <= 60 and half.size() == due.size() - 1 and slept.is_empty() and slow.is_empty(),
		"At the turn of a shift they set out one a frame in their order, all within a second; a sleep in the middle of it finds everybody in place",
		"%02d:%02d turning=%d a_frame=%d in_order=%s frames=%d left_after_one=%d after_sleep=%d slow_left=%d" % [turn / 60, turn % 60, due.size(), a_frame, str(left_in_order), frames, half.size(), slept.size(), slow.size()])

	# ---- teardown ----
	var errs_before_teardown := _log.call(&"error_count") as int
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _settle(3)
	_PropMats.clear_cache()
	WeaponMeshFactory.clear_cache()
	AiData.clear_cache()
	await _settle(3)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	var errs := _log.call(&"error_count") as int
	_gate("LIFE-11", errs == 0 and orphans == 0, "Zero script errors and zero orphan nodes after teardown",
		"errors=%d (before teardown %d) orphans=%d %s" % [errs, errs_before_teardown, orphans, String(_log.call(&"first_errors", 4))])
	OS.remove_logger(_log)
	print("AI_VALLEY_LIFE_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)
