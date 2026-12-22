extends SceneTree
## A real fire to the end of the line, in the live valley: the hero's staff, his Flame at the thatch of a cottage, the
## MatterSim fire, and then what everybody knows of it.
##   SB1  his casts set the thatch alight: the record says the house burns, by his hand
##   SB2  the fire runs its course and the house is a ruin by what is really left of it, with nobody's help but his
##   SB3  burnt: the Chronicle marks a dwelling burned and counts one ruin more, answering to his deed
##   SB4  the live fire's site is dropped (he walks away): the house is still to be drawn burnt
##   SB5  the town's own fire (debug_ignite) burns for real in the house the record names when he is near
##   SB6  he walks away from it: it burns down without him, no live fire stands still for ever
## godot --headless --path game --script res://scenes/valley/tests/test_spell_burns_house.gd [-- secs=400]

var _p := 0
var _f := 0
var lv: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _go() -> void:
	var secs := 400.0                               # of the fire's own time (its site's steps); a slow machine needs longer for them
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("secs="):
			secs = float(a.trim_prefix("secs="))
	OS.set_environment("REALM_REGION", "0")
	var base := OS.get_user_data_dir().path_join("test_spell_burns_house")
	DirAccess.make_dir_recursive_absolute(base)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = base
	lv.prefs_dir = base
	lv.enable_autosave = false
	root.add_child(lv)
	await _frames(10)
	var tm: ValleyTownMarks = lv.world.town_marks
	var m := tm.marks
	var town := tm.town
	var sp: ValleySpellCaster = lv._valley_spells()
	var id := "cottage_nw"
	var at := tm.house_pos(id)
	lv.action_equip_weapon_in_slot(1, "spell_staff")
	# before the front door, where the wall is plaster and timber (behind stands the stone chimney, which does not burn)
	var out2: Vector2 = lv.ai_director.residents.places.home(id)["out"]
	lv.world.teleport_player(lv.player_actor, at + Vector3(out2.x, 0.0, out2.y) * 9.0 + Vector3(0.0, 0.3, 0.0))
	var site: ValleyMatterSite = null
	for i in 1200:
		site = sp.ensure_site_near(at)
		if site != null:
			break
		await _frames(1)
	_ok("SB0", site != null and site.site_id == id, "the cottage wakes as a live site")
	if site == null:
		quit(1)
		return
	var ruins0 := _ruined(town)
	lv.set_live_weather("clear")
	lv.action_select_spell(0)
	var lit := false
	var t0 := Time.get_ticks_msec()
	while not lit and Time.get_ticks_msec() - t0 < 60000:
		await _cast_at(sp, at + Vector3(0.0, 2.9, 0.0))
		lit = String(m.house(town, id).get("state", "")) == "burning"
	_ok("SB1", lit and String(m.house(town, id).by) == "player", "the thatch is alight and the record says who (%s)" % str(m.house(town, id)))
	for k in 4:                                       # he means it
		await _cast_at(sp, at + Vector3(0.0, 2.9, 0.0))
	var said := -1
	var lit_at: int = site.region.tick
	t0 = Time.get_ticks_msec()
	while String(m.house(town, id).get("state", "")) == "burning" and (site.region.tick - lit_at) / 30.0 < secs and Time.get_ticks_msec() - t0 < 1800000:
		await _frames(10)
		if (site.region.tick - lit_at) / 600 != said:
			said = (site.region.tick - lit_at) / 600
			print("    %d s: %d%% gone, %d fires" % [said * 20, ValleyTownMarks._lost(site), site.watch.fires.size()])
	var st := String(m.house(town, id).get("state", ""))
	var lost := ValleyTownMarks._lost(site)
	_ok("SB2", st == "burnt" and lost >= TownMarks.BURNT_FROM,
		"out after %d s of the fire's time (%d s on the clock): %s, %d%% of it gone" % [(site.region.tick - lit_at) / 30, (Time.get_ticks_msec() - t0) / 1000, st, lost])
	lv.session.chronicle.call(&"run_to_tick", tm.tick() + 120)
	var by_him := false
	for b: Dictionary in (lv.session.chronicle.call(&"get_site_descriptor", town) as Dictionary).buildings:
		if int(b.id) == int(m.house(town, id).bld):
			by_him = (b.flags as Array).has(&"ruined")
	_ok("SB3", by_him and _ruined(town) == ruins0 + 1, "the Chronicle's ruins %d -> %d, that dwelling among them" % [ruins0, _ruined(town)])
	sp.remove_site(site)
	await _frames(3)
	_ok("SB4", not tm._live(id) and m.variant_of(town, id) == &"burnt", "with the fire's own site gone the house is still to be drawn burnt (the drawing itself: test_valley_town_marks)")

	lv.session.chronicle.call(&"debug_ignite", town, 90, 0)
	var seen := ""
	for h in 6:
		lv.session.chronicle.call(&"run_to_tick", tm.tick() + 60)
		m.sync(town, tm.tick())
		seen = m.burning_house(town)
		if seen != "":
			break
	if seen != "":
		lv.world.teleport_player(lv.player_actor, tm.house_pos(seen) + Vector3(0.0, 0.3, 10.0))
	var burns := false
	t0 = Time.get_ticks_msec()
	while seen != "" and not burns and Time.get_ticks_msec() - t0 < 60000:
		tm.step()
		await _frames(1)
		for s: ValleyMatterSite in sp.sites:
			burns = burns or (s.site_id == seen and not s.watch.fires.is_empty())
	_ok("SB5", seen != "" and seen != id and burns, "the town's fire is in %s, and it burns before him" % seen)
	# ... and he walks away from it
	var there := tm.house_pos(seen) if seen != "" else Vector3.ZERO
	var corner := Vector3(-78.0 if there.x > 0.0 else 78.0, 0.0, -78.0 if there.z > 0.0 else 78.0)      # (130 m on lay outside the valley)
	corner.y = lv.world.landscape.sample_grid_height(corner.x, corner.z) + 0.3
	lv.world.teleport_player(lv.player_actor, corner)
	t0 = Time.get_ticks_msec()
	while tm._live(seen) and Time.get_ticks_msec() - t0 < 20000:
		tm.step()
		await _frames(1)
	_ok("SB6", burns and not tm._live(seen) and int(m.house(town, seen).get("live", 0)) >= TownMarks.BURNT_FROM and m.variant_of(town, seen) == &"burnt", "left alone (%.0f m off) it burns down: its live site is %s, %d%% taken as lost, to be drawn %s" % [lv.player_actor.global_position.distance_to(there), "awake" if tm._live(seen) else "gone", int(m.house(town, seen).get("live", -1)), m.variant_of(town, seen)])
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	site = null                                    # (the test's own hold on the burnt site)
	await _frames(5)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(1 if _f > 0 else 0)


## As a player does it: he looks at the place and lets the staff go (LivingValley.action_cast_spell).
func _cast_at(sp: ValleySpellCaster, p: Vector3) -> void:
	sp.will_of(int(sp.players[lv.local_slot].actor)).cur = 74.0       # (rested between casts)
	var pc := lv.player_ctrl
	for i in 6:
		var d := p - pc.cam.global_position
		pc.cam_yaw = atan2(-d.x, -d.z)
		lv.player_actor.face_yaw = atan2(d.x, d.z)
		pc.cam_pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.2, 1.2)
		await _frames(2)
	print("    aims at %s, gets %s" % [p, lv._solve_shot(34.0, 0.0, 0.4)["aim_point"]])
	var res := lv.action_cast_spell(1.0)
	if not bool(res.get("ok", false)):
		print("    cast: ", res)
	await _frames(55)


func _ruined(town: int) -> int:
	return int((lv.session.chronicle.call(&"get_site_descriptor", town) as Dictionary).ruined)
