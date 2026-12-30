extends SceneTree
## B1 entrances (docs/slice/b1/ENTRANCES.md): with the region on, every dungeon site of the plan has one mouth on its
## pad, and the interact key there takes the player into that site's own dungeon slot and back out by the same mouth.
##   N0  the plan, seeds 1, 2, 5: one mouth per roster spec (slots 1..N), each a site of kind "entrance" with its pads
##       allowed, its piece from RegionSites.entrance_piece, its mouth on its forecourt pad and its arch on its own
##   N1  the whole Living Valley, seed 1, region on: at each mouth the ground is live and level with the pad; the key
##       there (InteractPick's candidate) takes the player into that dungeon's own slot (in_dungeon, slot index); the
##       way out sets him down within 1 m of the same mouth, facing out, and the toast names that place, not Belorgard
##   N2  saves: a save inside slot N loads inside slot N, and the way out after the load is still its mouth; a record
##       without a mouth (an older save) loads as before
##   N3  region off: no mouths, no roster, no mouth candidate, Belorgard's portal in and out as before
## godot --headless --path game --script res://world/region/tests/test_region_entrances.gd      (three to six minutes)

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const WAIT_MS := 330000
const SEEDS: Array[int] = [1, 2, 3, 5]

var fails := 0
var passes := 0
var _tmp_dirs: Array[String] = []


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if c:
		passes += 1
	else:
		fails += 1


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1800.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 1800 s")
		quit(2))
	_run.call_deferred()


func _run() -> void:
	for sd in SEEDS:
		_plan(sd)
	await _region_on()
	await _region_off()
	for d in _tmp_dirs:
		OS.move_to_trash(d)
	print("REGION ENTRANCES: %s (%d passed, %d failed)" % ["PASS" if fails == 0 else "FAILED", passes, fails])
	quit(0 if fails == 0 else 1)


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _tmp(tag: String) -> String:
	var p := OS.get_user_data_dir().path_join("region_entrances_" + tag)
	DirAccess.make_dir_recursive_absolute(p)
	_tmp_dirs.append(p)
	return p


func _boot(tag: String) -> LivingValley:
	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	var lv: LivingValley = ps.instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = _tmp(tag + "_saves")
	lv.prefs_dir = _tmp(tag + "_prefs")
	lv.enable_autosave = false
	lv.quick_save_base = _tmp(tag + "_quick").path_join("quick.rlmsav")
	root.add_child(lv)
	for _i in 6:
		await physics_frame
	return lv


func _held_out(lv: LivingValley) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < WAIT_MS and lv.world.is_held(lv.player_actor):
		await physics_frame
	return not lv.world.is_held(lv.player_actor)


func _toast(lv: LivingValley) -> String:
	var l: Variant = lv.hud.get("_status_toast_lbl") if lv.hud != null else null
	return String((l as Label).text) if l is Label else ""


## The pad of `pads` (8 numbers each) whose rectangle or disc holds `p`, or -1.
static func _pad_holding(pads: PackedFloat64Array, p: Vector2) -> int:
	for k in range(0, pads.size(), 8):
		var c := Vector2(pads[k], pads[k + 1])
		var inside := absf(p.x - c.x) <= pads[k + 5] + 0.01 and absf(p.y - c.y) <= pads[k + 6] + 0.01
		if pads[k + 2] > 0.0:
			inside = inside or p.distance_to(c) <= pads[k + 2] + 0.01
		if inside:
			return k / 8
	return -1


# ------------------------------------------------------------------ N0 the plan

func _plan(sd: int) -> void:
	var s := ValleySession.new()
	s.boot({"seed": sd, "player_slots": [0], "jump_in_year": 8})
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(sd)
	var plan := RegionDesign.plan_for(s, int(s.active_settlement_id), sd, {})
	var inp := SettlementPlanner.journey_inputs(s, plan)
	var d := RegionDesign.new()
	d.settlement_facts = inp.get("facts", {})
	d.settlement_knobs = inp.get("knobs", {})
	d.setup(bel, sd, plan, true)
	var specs: Array = d.dungeon_roster.get("specs", [])
	var n_sites := (plan.get("sites", []) as Array).size()
	var slots: Array = specs.map(func(sp: Dictionary) -> int: return int(sp.slot))
	_ok(n_sites > 0 and specs.size() == n_sites and slots == range(1, n_sites + 1) and bool(d.dungeon_roster.get("ok", false)),
		"seed %d: N0 the roster has one spec per dungeon site, slots %s" % [sd, slots])
	var good := 0
	var heads := SiteMouths.heads(plan, d.dungeon_roster)
	for sp: Dictionary in specs:
		var mine: Array = d.entrances.filter(func(e: Dictionary) -> bool: return String(e["plan_site"]) == String(sp.id))
		if mine.size() != 1:
			print("     %s: %d mouths" % [sp.id, mine.size()])
			continue
		var e: Dictionary = mine[0]
		var st: Dictionary = {}
		for x: Dictionary in d.sites:
			if String(x["id"]) == String(e["id"]):
				st = x
		var pads: PackedFloat64Array = st.get("pads", PackedFloat64Array())
		var allowed := not pads.is_empty()
		for k in range(0, pads.size(), 8):
			allowed = allowed and RegionSites.pad_allowed(d, pads, k)
		var piece := RegionSites.entrance_piece(sp.merged({"in_body": mine[0].has("body")}), heads.get(String(sp.id), {}))
		var part: Dictionary = (st.get("parts", [{}]) as Array)[0] if not e.has("body") else {"type": "body/" + String(e["body"])}      # (its own body, not a piece)
		var ok := int(e["slot"]) == int(sp.slot) and String(st.get("kind", "")) == "entrance" and allowed \
			and _pad_holding(pads, e["mouth"]) >= 0 and _pad_holding(pads, e["pos"]) >= 0 \
			and String(part.get("type", "")) == String(piece["type"]) and String(e["piece"]) == String(piece["type"]) \
			and (e["pos"] as Vector2).distance_to(sp.pos) <= RegionSites.MOUTH_SEEK_M + 0.5 \
			and absf(d.sample_height((e["mouth"] as Vector2).x, (e["mouth"] as Vector2).y) - float(e["y"])) < 0.6
		if ok:
			good += 1
		else:
			print("     %s: mouth %s slot %d kind %s allowed %s piece %s y %.2f ground %.2f" % [e["id"], e["mouth"], int(e["slot"]), st.get("kind"), allowed,
				part.get("type"), float(e["y"]), d.sample_height((e["mouth"] as Vector2).x, (e["mouth"] as Vector2).y)])
	var across := RegionSites.across_roads(d)
	_ok(across.is_empty(), "seed %d: N0 every mouth stands beside its road, none in it %s" % [sd, "; ".join(across)])
	var cliffs := d.road_cliffs()
	_ok(cliffs.is_empty(), "seed %d: N0 no road has a cliff in it %s" % [sd, "; ".join(cliffs)])
	var beds: PackedFloat64Array = d.road_beds[d.road_ids[0]]
	var was := beds.duplicate()
	beds[1] = beds[0] + 5.75                             # as the junction at (-760, 0) stood until 2026-12-22
	d.road_beds[d.road_ids[0]] = beds
	_ok(not d.road_cliffs().is_empty(), "seed %d: N0 and one put in is caught" % sd)
	d.road_beds[d.road_ids[0]] = was
	_ok(good == specs.size() and d.entrances.size() == specs.size(),
		"seed %d: N0 %d of %d dungeon sites have exactly one mouth, on its own pads (allowed), level with them, its piece the one entrance_piece chooses" % [sd, good, specs.size()])


# ------------------------------------------------------------------ N1, N2: region on

func _region_on() -> void:
	print("--- region on, seed 1")
	OS.set_environment("REALM_REGION", "1")
	var lv := await _boot("on")
	var vw: ValleyWorld = lv.world
	_ok(vw != null and vw.region != null, "N1 the valley is up with the region on")
	if vw == null or vw.region == null:
		return
	vw.arrival_timeout_s = 300.0       # a cold first page out there may take past a minute on a shared machine
	var ents: Array = vw.region.design.entrances
	var home := ValleyMap.HOME_NAME
	var bel_name := String(lv.session.valley_map.hamlets[0]["name"]) if not lv.session.valley_map.hamlets.is_empty() else home
	_ok(ents.size() == (vw.region.design.plan["sites"] as Array).size() and ents.size() > 0, "N1 the world has a mouth per dungeon site (%d)" % ents.size())
	for e: Dictionary in ents:
		var m: Vector2 = e["mouth"]
		var c: Vector2 = e["pos"]
		var t0 := Time.get_ticks_msec()
		var to_arch := (c - m).normalized()
		vw.teleport_player(lv.player_actor, Vector3(m.x - to_arch.x * 0.5, vw.ground_y_at(m.x, m.y) + 0.4, m.y - to_arch.y * 0.5))
		var rel := await _held_out(lv)
		var held_ms := Time.get_ticks_msec() - t0
		await _frames(30)
		var here := lv.player_actor.global_position
		lv.player_actor.face_yaw = atan2(to_arch.x, to_arch.y)
		lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
		lv.player_actor.rotation.y = lv.player_actor.face_yaw
		print("     %s (%s, slot %d) mouth %s y %.2f: held %d ms, stands %s, ground %.2f" % [e["id"], e["poi"], int(e["slot"]), m, float(e["y"]), held_ms, here, vw.ground_y_at(m.x, m.y)])
		_ok(rel and vw.region.collision_live(m.x, m.y) and absf(vw.ground_y_at(m.x, m.y) - float(e["y"])) < 0.6 and Vector2(here.x, here.z).distance_to(m) < 1.5
				and absf(here.y - float(e["y"])) < 1.5,
			"N1 %s: the mouth is on live ground, level with its pad (%.2f against %.2f)" % [e["id"], vw.ground_y_at(m.x, m.y), float(e["y"])])
		_ok(e.has("body") or not vw.find_children("SiteCollision_%s" % String(e["id"]), "", true, false).is_empty(), "N1 %s: its piece stands (built with its block)" % e["id"])
		var t := lv.interact_target()
		# cloud DB: one place, one name: the prompt names the site by its dungeon's title (as the banner does), the
		# POI's place name only when the slot has no plan
		var dm: Dictionary = vw.site_dungeons.site_for_slot(int(e["slot"])) if vw.site_dungeons != null else {}
		var want := SiteDungeonStory.title_name(dm.plan, dm.get("near", {})) if not dm.is_empty() else SettlementEntrances.place_name(lv, e)
		_ok(String(t.get("kind", "")) == "dungeon_mouth" and lv.interact_prompt().contains(want),
			"N1 %s: the key's pick is the mouth ('%s')" % [e["id"], lv.interact_prompt()])
		lv.action_context_interact()
		await _through_door(lv)
		await _frames(20)
		var inside := lv.player_actor.global_position
		var want_slot := int(e["slot"])
		print("     inside %s: slot %d, in_dungeon %s" % [inside, ValleyWorld.dungeon_slot_at(inside), lv._in_dungeon])
		_ok(lv._in_dungeon and ValleyWorld.in_dungeon(inside) and ValleyWorld.dungeon_slot_at(inside) == want_slot and inside.y > -4.0
				and inside.distance_to(vw.dungeon_entry(want_slot).origin) < 2.0,
			"N1 %s: the key takes the player into its own dungeon, slot %d (at %s)" % [e["id"], want_slot, inside])
		var place := SettlementEntrances.place_name(lv, e)
		var said: Array[String] = []          # every line shown on the way out: the sky may have the last word (weather_words)
		var hear := func() -> void:
			var now := _toast(lv)
			if now != "" and (said.is_empty() or said.back() != now):
				said.append(now)
		process_frame.connect(hear)
		lv.action_context_interact()          # in a dungeon the key is the way out
		await _frames(5)
		var rel2 := await _held_out(lv)
		await _frames(20)
		var out := lv.player_actor.global_position
		var out_dir: Vector2 = e["out"]
		var facing := Vector2(sin(lv.player_actor.face_yaw), cos(lv.player_actor.face_yaw))
		process_frame.disconnect(hear)
		var toast := " / ".join(said)
		print("     out at %s (%.2f m from the mouth), facing %s, toast '%s'" % [out, Vector2(out.x, out.z).distance_to(m), facing, toast])
		_ok(rel2 and not lv._in_dungeon and not ValleyWorld.in_dungeon(out) and Vector2(out.x, out.z).distance_to(m) < 1.0 and vw.respawns == 0
				and facing.dot(out_dir) > 0.98,
			"N1 %s: the way out is the same mouth (%.2f m), facing out" % [e["id"], Vector2(out.x, out.z).distance_to(m)])
		_ok(place != "" and not place.contains(home) and not place.contains(bel_name) and (toast == "" or (toast.contains(place) and not toast.contains(home))),
			"N1 %s: the way out names the place, '%s' (toast '%s')" % [e["id"], place, toast])

	# a dungeon he has left behind is put away: only what lies near him stands (it was every one he had been in)
	var standing: Array = vw.site_dungeons.slots.keys() if vw.site_dungeons != null else []
	_ok(standing.size() <= 2, "N1 after %d dungeons only those near him stand: slots %s" % [ents.size(), standing])

	# N2: a save inside the last dungeon slot loads inside it, and still knows its mouth.
	var e2: Dictionary = ents[ents.size() - 1]
	var m2: Vector2 = e2["mouth"]
	vw.teleport_player(lv.player_actor, Vector3(m2.x, vw.ground_y_at(m2.x, m2.y) + 0.4, m2.y))
	await _held_out(lv)
	await _frames(20)
	SettlementEntrances.of(lv).enter(e2)
	await _through_door(lv)
	await _frames(20)
	var stood := lv.player_actor.global_position
	var sv := lv.action_quick_save(true)
	lv.action_toggle_dungeon()                       # out again, and walk off, so the load has to put him back
	await _held_out(lv)
	vw.teleport_player(lv.player_actor, Vector3(4.0, vw.ground_y_at(4.0, 4.0) + 0.3, 4.0))
	await _frames(20)
	var ld := lv.action_quick_load(true)
	vw = lv.world
	await _held_out(lv)
	await _frames(30)
	var back := lv.player_actor.global_position
	print("     saved at %s, loaded at %s (slot %d)" % [stood, back, ValleyWorld.dungeon_slot_at(back)])
	_ok(bool(sv.get("ok", false)) and bool(ld.get("ok", false)) and lv._in_dungeon and ValleyWorld.dungeon_slot_at(back) == int(e2["slot"])
			and Vector2(back.x - stood.x, back.z - stood.z).length() < 0.5,
		"N2 a save inside slot %d loads inside slot %d" % [int(e2["slot"]), ValleyWorld.dungeon_slot_at(back)])
	lv.action_toggle_dungeon()
	await _held_out(lv)
	await _frames(10)
	var out2 := lv.player_actor.global_position
	_ok(not lv._in_dungeon and Vector2(out2.x, out2.z).distance_to(m2) < 1.0 and _toast(lv).find(home) < 0,
		"N2 after the load the way out is still its mouth (%.2f m)" % Vector2(out2.x, out2.z).distance_to(m2))
	var rec := ValleyEconomySave.make_player_slot(stood, 0.0, 0, true, {}, "country")
	_ok(ValleyEconomySave.validate_player_slot(rec) == "" and ValleyEconomySave.validate_player_slot(rec.merged({"mouth": {"id": String(e2["id"]), "pos_mm": [1, 2, 3], "yaw_mrad": 5, "place": "x", "slot": 3}})) == ""
			and ValleyEconomySave.validate_player_slot(rec.merged({"mouth": {"pos_mm": [1, 2]}})) != "",
		"N2 a record with no mouth (an older save) is valid as before; a bad mouth is refused")
	lv.queue_free()
	await _frames(10)


# ------------------------------------------------------------------ N3: region off

func _region_off() -> void:
	print("--- region off, seed 1")
	OS.set_environment("REALM_REGION", "0")
	var lv := await _boot("off")
	var vw: ValleyWorld = lv.world
	_ok(vw != null and vw.region == null, "N3 the valley is up with the region off")
	if vw == null:
		return
	var way_up: Vector3 = vw.barrow_way_up()["pos"]
	_ok(SettlementEntrances.entrances_of(lv).is_empty() and vw.roster_spec(1).is_empty() and vw.ensure_dungeon(1) == null,
		"N3 no mouths, no roster, no dungeon but the barrow")
	vw.teleport_player(lv.player_actor, way_up)
	await _frames(10)
	var kinds: Array = lv.interact_candidates().map(func(c: Dictionary) -> String: return String(c["kind"]))
	_ok(not kinds.has("dungeon_mouth"), "N3 the key's pick has no mouth (%s)" % [kinds])
	lv.action_context_interact()
	await _frames(10)
	var inside := lv.player_actor.global_position
	_ok(lv._in_dungeon and ValleyWorld.dungeon_slot_at(inside) == 0 and inside.distance_to(vw.dungeon_entrance_world()) < 1.0,
		"N3 the archway on the hill leads into the barrow, slot 0, as before")
	lv.action_context_interact()
	await _frames(10)
	var out := lv.player_actor.global_position
	_ok(not lv._in_dungeon and out.distance_to(way_up) < 1.0 and (_toast(lv).begins_with(String(BarrowEnd.text()["coming_out"])) or _toast(lv) == ""),
		"N3 and out at the portal, the toast as before ('%s')" % _toast(lv))
	_ok(vw.get_node_or_null("SettlementEntrances") == null and lv.get_node_or_null(SettlementEntrances.NODE_NAME) == null,
		"N3 the entrance hook made nothing")
	lv.queue_free()
	await _frames(10)


## The door's hold (SiteDescent): a level still building when the key is pressed is gone into when it stands.
func _through_door(lv: Node) -> void:
	var t0 := Time.get_ticks_msec()
	while SiteDescent.is_waiting(lv) and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
