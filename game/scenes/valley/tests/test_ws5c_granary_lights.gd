extends SceneTree
## WS5c: the burnt granary's own lights go out with it (docs/slice/ws5c/README.md).
##   - The valley is built with its visuals: VoxelOverworld tags every prefab light with its site, and the town chunk's
##     dressing index (CraftCellPatch.index) keeps them per site.
##   - NIGHT, ARSON: the granary's deed at 22:00, the patch swaps the burnt mesh in: no light of the granary site is
##     drawn or lit any more; a control building's lights are exactly as built.
##   - RELIEF: the scorched granary's lights burn dim (ValleyGranaryMesh.SCORCHED_LIGHT of their built energy).
##   - LOAD: a valley built on the scorched session has the dim lights at once.
##   - Counts: every light of the dressing, the granary's, the control's; the extra draw (the replacement mesh).
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/tests/test_ws5c_granary_lights.gd

const SEED := 1
const SITE := "granary"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(label: String, cond: bool, detail: Variant = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + str(detail)) if str(detail) != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s%s" % [label, (" — " + str(detail)) if str(detail) != "" else ""])


func _settle(w: ValleyWorld) -> void:
	var frames := 0
	while w.granary_mesh != null and w.granary_mesh.patch != null and frames < 4000:
		await process_frame
		frames += 1


## [visible, energy] of each light, in order.
static func _state(ls: Array) -> Array:
	var out: Array = []
	for l: Light3D in ls:
		out.append([l.visible, snappedf(l.light_energy, 0.0001)])
	return out


static func _lit(ls: Array) -> int:
	var n := 0
	for l: Light3D in ls:
		if l.visible and l.light_energy > 0.0:
			n += 1
	return n


## Every Light3D under `n` within `r` metres (xz) of `at` that is drawn and lit, by position (not by tag).
static func _lit_near(n: Node, at: Vector3, r: float) -> int:
	var c := 0
	for ch: Node in n.get_children():
		if ch is Light3D:
			var l := ch as Light3D
			if l.is_visible_in_tree() and l.light_energy > 0.0 and Vector2(l.global_position.x - at.x, l.global_position.z - at.z).length() <= r:
				c += 1
		c += _lit_near(ch, at, r)
	return c


static func _all_lights(n: Node) -> int:
	var c := 1 if n is Light3D else 0
	for ch: Node in n.get_children():
		c += _all_lights(ch)
	return c


## A town building other than the granary that has lights of its own (the control).
static func _control_site(ow: Node) -> String:
	var d: Dictionary = ow.dress
	var best := ""
	var ids: Array = (d.get("lights", {}) as Dictionary).keys()
	ids.sort()
	for si: int in ids:
		var id := String(((d["sites"] as Array)[si] as Dictionary).get("id", ""))
		if id != SITE and not ((d["lights"] as Dictionary)[si] as Array).is_empty():
			best = id
			break
	return best


func _run() -> void:
	print("== WS5c granary lights ==")
	var sess := ValleySession.new()
	var boot := sess.boot({"seed": SEED, "player_slots": [0]})
	_ok("the valley session boots", bool(boot.get("ok", false)), boot.get("error", ""))
	var dl: ValleyDeeds = sess.deeds
	dl.join_slot(0, "Aaron Wayfarer", "a red hood and muddy boots")
	dl.advance_to_hour(22)
	var w := ValleyWorld.new()
	root.add_child(w)
	w.build_valley(sess, 0, {build_visuals = true, enable_streamer = false, build_dungeon = false})
	var ow := w.overworld
	var gl := CraftCellPatch.site_lights(ow, SITE)
	var e0: Array = gl.map(func(l: Light3D) -> float: return l.light_energy)
	var ctl_id := _control_site(ow)
	var cl := CraftCellPatch.site_lights(ow, ctl_id)
	var ctl0 := _state(cl)
	var tracked := 0
	for v: Array in (ow.dress.get("lights", {}) as Dictionary).values():
		tracked += v.size()
	var all0 := _all_lights(w)
	var gpos := ValleyDeeds.GRANARY_POS
	var near_r := 6.0
	var lit_near0 := _lit_near(ow, gpos, near_r)
	print("  lights: %d in the valley world, %d prefab lights of the dressing (stats craft_lights %d), %d tracked in the town chunk; granary %d (energy %s), control %s %d"
		% [all0, int(ow.stats.get("craft_lights", -1)), int(ow.stats.get("craft_lights", -1)), tracked, gl.size(), str(e0), ctl_id, cl.size()])
	_ok("the granary site's lights are tracked (its windows and hearth)", gl.size() > 0 and _lit(gl) == gl.size(), "%d lights" % gl.size())
	_ok("a control building in the town has lights of its own", ctl_id != "" and cl.size() > 0 and _lit(cl) == cl.size(), "%s: %d" % [ctl_id, cl.size()])
	_ok("before: every overworld light within %.0f m of the granary is lit, the granary's among them" % near_r, lit_near0 >= gl.size(), "%d lit" % lit_near0)

	# NIGHT, ARSON.
	var places := BelorgardPlaces.new()
	places.setup(null)
	var table := ResidentScheduleTable.new(SEED, true)
	var obs := ValleyPeople.observers_from_schedule(dl.store, table, places, dl.chronicle_tick() % 1440, false)
	# A dry night, set by code: the home land has weather of its own in the open country, and wet thatch only smoulders, by rule.
	dl.session.set_weather_mode("clear")
	dl.session.weather_sim.ground_soak_bps = 0
	dl.session.weather_sim.ground_snow_bps = 0
	var burn := dl.burn_granary(0, gpos + Vector3(-4.0, 0.0, 1.0), obs)
	_ok("the arson deed is taken at night", bool(burn.get("ok", false)) and dl.chronicle_tick() % 1440 >= 22 * 60, burn.get("error", ""))
	var sites0: int = (CraftCellPatch.cell_digest(ow, ValleyWorld._VoxelOverworldT.TOWN_KEY) as Dictionary).get("sites", 0)
	w.apply_deed_voxel_update("burn_granary")
	await _settle(w)
	var last: Dictionary = w.granary_mesh.last
	var sites1: int = (CraftCellPatch.cell_digest(ow, ValleyWorld._VoxelOverworldT.TOWN_KEY) as Dictionary).get("sites", 0)
	var lit_g := _lit(gl)
	var lit_near := _lit_near(ow, gpos, near_r)
	print("  after the arson: patch %s; granary lights %s; overworld lights lit within %.0f m: %d; replacement meshes %d -> %d"
		% [str(last.get("result", {})), str(_state(gl)), near_r, lit_near, int(sites0), int(sites1)])
	_ok("ARSON: the granary is drawn burnt", String(last.get("state", "")) == "burnt" and CraftCellPatch.site_state(ow, SITE) == "replaced")
	_ok("ARSON: no light of the granary site is enabled (not drawn, no energy)", lit_g == 0 and gl.all(func(l: Light3D) -> bool: return not l.visible and l.light_energy == 0.0),
		str(_state(gl)))
	_ok("ARSON: the patch switched exactly the granary's lights", int((last.get("result", {}) as Dictionary).get("lights", -1)) == gl.size())
	_ok("ARSON: no overworld light within %.0f m of the granary is lit any more" % near_r, lit_near == lit_near0 - gl.size() and lit_near == 0,
		"%d -> %d" % [lit_near0, lit_near])
	_ok("ARSON: the control building's lights are unchanged", _state(cl) == ctl0, "%s %s" % [ctl_id, str(_state(cl))])
	_ok("ARSON: one extra draw (the replacement granary), no light added", int(sites1) == int(sites0) + 1 and _all_lights(w) <= all0 + 1,
		"lights %d -> %d (ValleyLighting's fire glow over the ash: %s)" % [all0, _all_lights(w), str(w.get_node_or_null("ValleyLighting") != null)])

	# A day on: still out.
	dl.advance_minutes(24 * 60)
	w.apply_deed_voxel_update("none")
	await _settle(w)
	_ok("NEXT NIGHT: the burnt granary's lights stay out", _lit(gl) == 0)

	# RELIEF: scorched, dim.
	dl.advance_to_hour(9)
	var obs2 := ValleyPeople.observers_from_schedule(dl.store, table, places, dl.chronicle_tick() % 1440, false)
	var rel := dl.deliver_grain(0, gpos + Vector3(-4.0, 0.0, 1.0), obs2, 10, true)
	w.apply_deed_voxel_update("deliver_grain")
	await _settle(w)
	var dim := true
	for i in gl.size():
		var l := gl[i] as Light3D
		dim = dim and l.visible and is_equal_approx(l.light_energy, float(e0[i]) * ValleyGranaryMesh.SCORCHED_LIGHT)
	_ok("RELIEF: the scorched granary's lights burn dim", bool(rel.get("ok", false)) and String(w.granary_mesh.last.get("state", "")) == "scorched" and dim,
		str(_state(gl)))
	_ok("RELIEF: the control building's lights are unchanged", _state(cl) == ctl0)

	# RESTORE: back to the prefab, the lights as built (the API's restore path).
	var rp := CraftCellPatch.restore_site(ow, SITE).finish()
	_ok("RESTORE: the prefab granary has its lights back at their built energy", rp.error == "" and _state(gl) == e0.map(func(e: float) -> Array: return [true, snappedf(e, 0.0001)]),
		str(_state(gl)))
	w.queue_free()
	await process_frame
	await process_frame

	# LOAD: a new world on the scorched session.
	var w2 := ValleyWorld.new()
	root.add_child(w2)
	w2.build_valley(sess, 0, {build_visuals = true, enable_streamer = false, build_dungeon = false})
	var gl2 := CraftCellPatch.site_lights(w2.overworld, SITE)
	var dim2 := gl2.size() == gl.size()
	for i in gl2.size():
		dim2 = dim2 and (gl2[i] as Light3D).visible and is_equal_approx((gl2[i] as Light3D).light_energy, float(e0[i]) * ValleyGranaryMesh.SCORCHED_LIGHT)
	_ok("LOAD: a valley built on the scorched session has the granary's lights dim at once", dim2, str(_state(gl2)))
	w2.queue_free()
	await process_frame
	await process_frame
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)
