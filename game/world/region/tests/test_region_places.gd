extends SceneTree
## B1 places (docs/slice/b1/PLACES.md): with the region on, the settlements of this country are the plan's, and
## everything that names "where the player is" reads them by plan id.
##   P0  units: RegionPlaces matches a roster made from the plan by plan id (synthetic hamlets too); ValleyMap.adopt_plan
##       makes the roster the plan's, in its order, and keeps it through a rebuild from the Chronicle (a load)
##   P1  the whole Living Valley, seed 1, region on: the roster is the plan's settlements; the map lists exactly them
##   P2  at each plan settlement's centre: hamlet_containing is its index, the active settlement, the slot's place, the
##       price board and the place's name are that settlement's
##   P3  travel from the map to a plan settlement arrives on its ground in the same world (no rebuild)
##   P4  pins laid at a plan settlement and the pinned quest's waypoint are on the map's chart, where it is
##   P5  saves: a save there loads there, under the same settlement; an old id (a settlement no longer in the
##       roster) gives way to the nearest plan settlement
##   P6  region off: the roster is the four fixed slots, untouched by the plan, and nothing follows the position
## godot --headless --path game --script res://world/region/tests/test_region_places.gd      (two to four minutes)

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const WAIT_MS := 330000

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
	create_timer(1500.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 1500 s")
		quit(2))
	_run.call_deferred()


func _run() -> void:
	_units()
	await _region_on()
	await _region_off()
	for d in _tmp_dirs:
		OS.move_to_trash(d)
	print("REGION PLACES: %s (%d passed, %d failed)" % ["PASS" if fails == 0 else "FAILED", passes, fails])
	quit(0 if fails == 0 else 1)


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _tmp(tag: String) -> String:
	var p := OS.get_user_data_dir().path_join("region_places_" + tag)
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


func _chart(x: float, z: float) -> Vector2:
	return Vector2(clampf((x + 1000.0) / 2000.0, 0.02, 0.98), clampf((z + 1000.0) / 2000.0, 0.02, 0.98))


# ------------------------------------------------------------------ P0 units

func _units() -> void:
	var plan := [
		{"id": "hub", "hub": true, "settlement_id": 11, "name": "Home", "pos": Vector2.ZERO, "radius_m": 54.0},
		{"id": "hamlet_1", "settlement_id": 40, "name": "Far", "pos": Vector2(500, -300), "radius_m": 60.0, "biome": "pine_upland", "culture": "fjordfolk"},
		{"id": "hamlet_2", "settlement_id": 0, "name": "", "pos": Vector2(-600, 200), "radius_m": 50.0, "biome": "lakeland"},
		{"id": "hamlet_3", "settlement_id": 23, "name": "Near", "pos": Vector2(300, 650), "radius_m": 70.0},
	]
	var vm := ValleyMap.new()
	vm.build_from_chronicle(null, 0)
	var fixed: Array = vm.hamlets.map(func(h: Dictionary) -> String: return String(h["key"]))
	var hub_sid := int(vm.hamlets[0]["settlement_id"])
	vm.adopt_plan(plan, null)
	var ids: Array = vm.hamlets.map(func(h: Dictionary) -> String: return String(h.get("plan_id", "")))
	_ok(fixed == ["hub_meadow", "east_forest", "north_upland", "west_lakeland"] and ids == ["hub", "hamlet_1", "hamlet_2", "hamlet_3"],
		"P0 the roster becomes the plan's hamlets in the plan's order (%s)" % [ids])
	_ok(int(vm.hamlets[0]["settlement_id"]) == hub_sid and String(vm.hamlets[0]["name"]) == ValleyMap.HOME_NAME and int(vm.hamlets[1]["settlement_id"]) == 40
			and int(vm.hamlets[3]["settlement_id"]) == 23 and int(vm.hamlets[2]["settlement_id"]) != 0 and vm.hamlets[1]["pos_m"] == Vector2(500, -300)
			and String(vm.hamlets[1]["name"]) == "Far" and String(vm.hamlets[1]["culture"]) == "fjordfolk" and String(vm.hamlets[2]["biome"]) == "lakeland",
		"P0 the hub keeps its entry; each other hamlet carries its plan settlement id, name, place, biome and culture; a synthetic one gets its own id")
	_ok(vm.hamlet_by_settlement(23).get("plan_id") == "hamlet_3" and vm.hamlet_by_settlement(int(vm.hamlets[2]["settlement_id"])).get("plan_id") == "hamlet_2"
			and vm.verify_road_connectivity()["connected"] == true,
		"P0 the roster finds each by settlement id, and its roads join them all")
	var places := RegionPlaces.hamlet_places(plan, vm.hamlets)
	var pidx: Array = places.map(func(p: Dictionary) -> int: return int(p["idx"]))
	_ok(pidx == [0, 1, 2, 3] and int(places[2]["settlement_id"]) == int(vm.hamlets[2]["settlement_id"]) and int(places[0]["settlement_id"]) == hub_sid,
		"P0 RegionPlaces matches plan to roster by plan id, the synthetic hamlet too (%s)" % [pidx])
	var old_roster := [{"settlement_id": 11}, {"settlement_id": 12}, {"settlement_id": 40}]
	var oldp: Array = RegionPlaces.hamlet_places(plan, old_roster).map(func(p: Dictionary) -> int: return int(p["idx"]))
	_ok(oldp == [0, 2], "P0 a roster not made from the plan is still matched by settlement id (%s)" % [oldp])
	vm.build_from_chronicle(null, 0)
	var again: Array = vm.hamlets.map(func(h: Dictionary) -> String: return String(h.get("plan_id", "")))
	_ok(again == ["hub", "hamlet_1", "hamlet_2", "hamlet_3"], "P0 a roster built again from the Chronicle (a load) is the country's again")
	var d := vm.to_dict()
	_ok((d["hamlets"] as Array).size() == 4 and int((d["hamlets"][3] as Dictionary)["settlement_id"]) == 23, "P0 the save names the plan's settlements")


# ------------------------------------------------------------------ P1 to P5: region on

func _region_on() -> void:
	print("--- region on, seed 1")
	OS.set_environment("REALM_REGION", "1")
	var lv := await _boot("on")
	var vw: ValleyWorld = lv.world
	_ok(vw != null and vw.region != null, "P1 the valley is up with the region on")
	if vw == null or vw.region == null:
		return
	vw.arrival_timeout_s = 300.0       # a cold first page out there may take past a minute on a shared machine: places, not load time, are tested here
	var slot := lv.local_slot
	var plan: Array = vw.region.design.plan["hamlets"]
	var roster: Array = lv.session.valley_map.hamlets
	var plan_sids: Array = plan.map(func(h: Dictionary) -> int: return int(h["settlement_id"]))
	var roster_sids: Array = roster.map(func(h: Dictionary) -> int: return int(h["settlement_id"]))
	var names: Array = plan.map(func(h: Dictionary) -> String: return String(h.get("name", "")))
	print("     plan settlements %s %s; roster %s" % [plan_sids, names, roster_sids])
	var same := roster.size() == plan.size()
	for k in mini(roster.size(), plan.size()):
		same = same and String((roster[k] as Dictionary).get("plan_id", "")) == String((plan[k] as Dictionary)["id"])
		if k > 0:
			same = same and int(roster_sids[k]) == int(plan_sids[k]) and (roster[k] as Dictionary)["pos_m"] == RegionPlaces.hamlet_pos(plan[k])
	_ok(same and plan.size() >= 4, "P1 the session's hamlets are the plan's %d settlements, in its order, by plan id" % plan.size())
	var hp_idx: Array = vw.hamlet_places.map(func(p: Dictionary) -> int: return int(p["idx"]))
	_ok(hp_idx == range(plan.size()), "P1 the world's places are all of them (%s)" % [hp_idx])
	var sites: Array = lv._build_orchestrator_sites()
	var listed: Array = []
	for s: Dictionary in sites:
		if String(s["kind"]) == "settlement":
			listed.append(int(s["id"]))
	_ok(listed == roster_sids, "P1 the map lists exactly the plan's settlements (%s)" % [listed])

	# P2: at each plan settlement's centre.
	for k in range(1, plan.size()):
		var h: Dictionary = plan[k]
		var c := RegionPlaces.hamlet_pos(h)
		var sid := int(roster_sids[k])
		var want := String((roster[k] as Dictionary)["name"])
		vw.teleport_player(lv.player_actor, Vector3(c.x, vw.ground_y_at(c.x, c.y) + 0.4, c.y))
		var rel := await _held_out(lv)
		await _frames(40)                         # the binding's own tick (0.25 s) follows the place
		var at := lv.player_actor.global_position
		var js := lv.journey_state()
		var district := vw.get_district_at(at)
		print("     %s: at %s, containing %d, active %d, name '%s', district '%s'" % [h["id"], at, vw.hamlet_containing(at), lv.session.active_settlement_id, js.get("settlement_name", ""), district])
		_ok(rel and vw.hamlet_containing(at) == k and vw.hamlet_index_at(at) == k, "P2 at %s's centre hamlet_containing is %d" % [want, k])
		_ok(lv.session.active_settlement_id == sid and int(lv.session.slot_locations.get(slot, 0)) == sid and String(js.get("settlement_name", "")) == want
				and want == String(h.get("name", want)) and want != ValleyMap.HOME_NAME,
			"P2 there the active settlement, the slot's place and the place name are %s's" % want)
		_ok(int(lv.session.price_board().get("settlement_id", 0)) == sid and int(lv._build_orchestrator_market_state().get("settlement_id", 0)) == sid,
			"P2 and the market and its stock are %s's" % want)
		_ok(district == want, "P2 the place's banner there says %s ('%s')" % [want, district])

	# P3: travel from the map.
	var ow_id := vw.overworld.get_instance_id()
	var to := plan.size() - 1
	lv._on_map_travel_requested(int(roster_sids[0]))
	await _held_out(lv)
	await _frames(30)
	lv._on_map_travel_requested(int(roster_sids[to]))
	var rel2 := await _held_out(lv)
	await _frames(40)
	var arr := lv.player_actor.global_position
	_ok(rel2 and lv.world == vw and vw.overworld.get_instance_id() == ow_id and vw.hamlet_containing(arr) == to and lv.session.active_settlement_id == int(roster_sids[to])
			and absf(arr.y - vw.ground_y_at(arr.x, arr.z)) < 0.6 and vw.respawns == 0,
		"P3 travel from the map to %s arrives on its ground (%s), in the same world" % [roster[to]["name"], arr])

	# P4: pins and the waypoint on the map's chart.
	var sid1 := int(roster_sids[1])
	var pinned := SettlementReasons.pin(lv.session, slot, "Errand", sid1)
	var wp := lv._map_world_pins()
	var c1 := RegionPlaces.hamlet_pos(plan[1])
	var found := false
	for p: Dictionary in wp:
		if String(p["label"]) == "Errand" and (p["pos"] as Vector2).distance_to(_chart(c1.x, c1.y)) < 0.05:
			found = true
	_ok(pinned and found, "P4 a pin laid at %s is on the map's chart where it stands (%d pins)" % [roster[1]["name"], wp.size()])
	var host: Variant = lv.hud_orchestrator.screens_host if lv.hud_orchestrator != null else null
	var ms: Variant = (host as Object).call(&"get_screen", &"map") if host != null else null
	lv._refresh_orchestrator_context()
	lv.action_open_realm_hub(&"map")                # (a shut page is filled when it is opened)
	await _frames(6)
	_ok(ms is MapScreen and (ms as MapScreen).get_world_pins().size() == wp.size(), "P4 the map page holds them to draw")
	lv.hud_orchestrator.close_screens()
	await _frames(4)

	# P5: saves.
	var c2 := RegionPlaces.hamlet_pos(plan[2])
	vw.teleport_player(lv.player_actor, Vector3(c2.x + 3.0, vw.ground_y_at(c2.x + 3.0, c2.y) + 0.4, c2.y))
	await _held_out(lv)
	await _frames(40)
	var stood := lv.player_actor.global_position
	var sv := lv.action_quick_save(true)
	vw.teleport_player(lv.player_actor, Vector3(4.0, vw.ground_y_at(4.0, 4.0) + 0.3, 4.0))
	await _frames(20)
	var ld := lv.action_quick_load(true)
	vw = lv.world
	await _held_out(lv)
	await _frames(40)
	var back := lv.player_actor.global_position
	var r2: Array = lv.session.valley_map.hamlets.map(func(h: Dictionary) -> int: return int(h["settlement_id"]))
	_ok(bool(sv.get("ok", false)) and bool(ld.get("ok", false)) and r2 == roster_sids and Vector2(back.x - stood.x, back.z - stood.z).length() < 0.1
			and lv.session.active_settlement_id == int(roster_sids[2]) and vw.hamlet_containing(back) == 2,
		"P5 a save at %s loads there, the roster still the plan's, the active settlement still it" % roster[2]["name"])
	var old_sid := 0
	for s: Variant in lv.session.chronicle.call(&"get_settlements"):
		var id := int((s as Dictionary)["id"])
		if not r2.has(id):
			old_sid = id
			break
	var between := c2 * 0.5
	if absf(between.x) < 300.0 and absf(between.y) < 300.0:
		between = c2.normalized() * (c2.length() - 120.0)
	var bp := Vector3(between.x, vw.ground_y_at(between.x, between.y) + 0.3, between.y)
	lv.session.active_settlement_id = old_sid
	lv.session.slot_locations[slot] = old_sid
	var ch := ValleyEconomyBinding.of(lv).follow_place({slot: bp})
	var near_sid := int(r2[vw.hamlet_index_at(bp)])
	_ok(old_sid != 0 and vw.hamlet_containing(bp) == -1 and int(ch.get(slot, 0)) == near_sid and lv.session.active_settlement_id == near_sid,
		"P5 an old id (%d, no settlement of this country) gives way to the nearest plan settlement (%d) even between hamlets" % [old_sid, near_sid])
	lv.queue_free()
	await _frames(10)


# ------------------------------------------------------------------ P6: region off

func _region_off() -> void:
	print("--- region off, seed 1")
	OS.set_environment("REALM_REGION", "0")
	var lv := await _boot("off")
	var vw: ValleyWorld = lv.world
	_ok(vw != null and vw.region == null, "P6 the valley is up with the region off")
	if vw == null:
		return
	var keys: Array = lv.session.valley_map.hamlets.map(func(h: Dictionary) -> String: return String(h["key"]))
	var any_plan := false
	for h: Dictionary in lv.session.valley_map.hamlets:
		any_plan = any_plan or h.has("plan_id")
	_ok(keys == ["hub_meadow", "east_forest", "north_upland", "west_lakeland"] and not any_plan and lv.session.valley_map.plan_hamlets.is_empty() and vw.hamlet_places.is_empty(),
		"P6 the roster is the four fixed slots, untouched")
	var sid0 := lv.session.active_settlement_id
	var ch := ValleyEconomyBinding.of(lv).follow_place({lv.local_slot: Vector3(300.0, 12.0, 0.0)})
	_ok(ch.is_empty() and lv.session.active_settlement_id == sid0 and lv._map_world_pins().size() >= 0, "P6 nothing follows the position")
	print("     region off: landscape %s, hamlet %s, map %s" % [vw.landscape_digest, vw.hamlet_voxel_hash, lv.session.valley_map.map_state_hash()])
	lv.queue_free()
	await _frames(10)
