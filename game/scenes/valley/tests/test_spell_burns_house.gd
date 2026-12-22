extends SceneTree
## A real fire to the end of the line, in the live valley: the hero's staff, his Flame at the thatch of a cottage, the
## MatterSim fire, and then what everybody knows of it.
##   SB1  his casts set the thatch alight: the record says the house burns, by his hand
##   SB2  the fire goes out by itself; the house is burnt or scorched by what is really left of it
##   SB3  burnt: the Chronicle marks a dwelling burned and counts one ruin more, answering to his deed
##   SB4  the live fire's site is dropped (he walks away): the house is still to be drawn burnt
##   SB5  the town's own fire (debug_ignite) burns for real in the house the record names when he is near
## godot --headless --path game --script res://scenes/valley/tests/test_spell_burns_house.gd [-- secs=300]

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
	var secs := 300.0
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
	lv.world.teleport_player(lv.player_actor, at + Vector3(0.0, 0.3, 9.0))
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
	var roof := site.to_world(site.region.cell_to_world((Vector3(site.footprint.from) + Vector3(site.footprint.to)) * 0.5))
	lv.action_select_spell(0)
	var lit := false
	var t0 := Time.get_ticks_msec()
	while not lit and Time.get_ticks_msec() - t0 < 60000:
		sp.cast(lv.local_slot, lv.player_actor.global_position + Vector3(0, 1.4, 0), roof)
		await _frames(45)
		lit = String(m.house(town, id).get("state", "")) == "burning"
	_ok("SB1", lit and String(m.house(town, id).by) == "player", "the thatch is alight and the record says who (%s)" % str(m.house(town, id)))
	for k in 5:                                       # he means it: the length of the roof
		var f: Dictionary = site.footprint
		var cell := Vector3(lerpf(f.from.x, f.to.x, 0.2 + 0.15 * k), lerpf(f.from.y, f.to.y, 0.6), lerpf(f.from.z, f.to.z, 0.5))
		sp.will_of(int(sp.players[lv.local_slot].actor)).cur = 74.0       # (rested between casts)
		sp.cast(lv.local_slot, lv.player_actor.global_position + Vector3(0, 1.4, 0), site.to_world(site.region.cell_to_world(cell)))
		await _frames(50)
	t0 = Time.get_ticks_msec()
	while String(m.house(town, id).get("state", "")) == "burning" and Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		await _frames(10)
	var st := String(m.house(town, id).get("state", ""))
	var lost := ValleyTownMarks._lost(site)
	_ok("SB2", st == ("burnt" if int(m.house(town, id).get("how", 0)) >= TownMarks.BURNT_FROM else "scorched") and not site.watch.fires.size() > 0,
		"out after %d s of play: %s, %d%% of it gone" % [(Time.get_ticks_msec() - t0) / 1000, st, lost])
	if st != "burnt":                                # the rest is about a ruin: bring this one down
		print("    (the crew saved it: a second fire is set in what is left)")
		m.set_burning(town, id, 90, "player", tm.tick())
		m.burnt_out(town, id, tm.tick(), lv.local_slot)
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
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(1 if _f > 0 else 0)


func _ruined(town: int) -> int:
	return int((lv.session.chronicle.call(&"get_site_descriptor", town) as Dictionary).ruined)
