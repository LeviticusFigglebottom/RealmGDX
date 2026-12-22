extends SceneTree
## A real fire to the end of the line, in the live valley: the hero's staff, his Flame at the thatch of a cottage, the
## MatterSim fire, and then what everybody knows of it.
##   SB1  his casts set the thatch alight: the record says the house burns, by his hand
##   SB2  the fire runs its course and the house is a ruin by what is really left of it, with nobody's help but his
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
	lv.set_live_weather("clear")
	var eye := lv.player_actor.global_position + Vector3(0, 1.4, 0)
	var thatch := _thatch_seen(site, eye)
	print("    %d points of thatch in his sight" % thatch.size())
	var roof: Vector3 = thatch[0] if not thatch.is_empty() else at + Vector3(0, 2.9, 0)
	lv.action_select_spell(0)
	var lit := false
	var t0 := Time.get_ticks_msec()
	while not lit and Time.get_ticks_msec() - t0 < 60000:
		sp.cast(lv.local_slot, lv.player_actor.global_position + Vector3(0, 1.4, 0), roof)
		await _frames(45)
		lit = String(m.house(town, id).get("state", "")) == "burning"
	_ok("SB1", lit and String(m.house(town, id).by) == "player", "the thatch is alight and the record says who (%s)" % str(m.house(town, id)))
	for k in range(1, mini(7, thatch.size())):          # he means it: along the whole roof
		sp.will_of(int(sp.players[lv.local_slot].actor)).cur = 74.0       # (rested between casts)
		sp.cast(lv.local_slot, eye, thatch[k])
		await _frames(50)
	t0 = Time.get_ticks_msec()
	while String(m.house(town, id).get("state", "")) == "burning" and Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		await _frames(10)
	var st := String(m.house(town, id).get("state", ""))
	var lost := ValleyTownMarks._lost(site)
	_ok("SB2", st == "burnt" and lost >= TownMarks.BURNT_FROM and site.watch.fires.is_empty(),
		"out after %d s of play: %s, %d%% of it gone" % [(Time.get_ticks_msec() - t0) / 1000, st, lost])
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


## Points of the roof's thatch that a straight line from `eye` meets first, spread along the house.
static func _thatch_seen(site: ValleyMatterSite, eye: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var f: Dictionary = site.footprint
	var from := site.region.world_to_cell(site.to_local(eye))
	for k in 24:
		for up in 10:
			var to := Vector3(lerpf(f.from.x, f.to.x, 0.08 + 0.84 * k / 23.0), lerpf(f.from.y, f.to.y, 0.45 + 0.05 * up), lerpf(f.from.z, f.to.z, 0.5))
			var d := to - from
			var n := int(d.length())
			var hit := ""
			var at := Vector3.ZERO
			for q in n:
				var c := from + d * (float(q) / n)
				if not site.region.inside_cell(Vector3i(c)):
					continue
				var id: int = site.region.sim.get_cell(Vector3i(c))
				if id != 0 and site.region.phase_of[id] == 0:
					hit = String(site.region.sim.get_material_name(id))
					at = c
					break
			if hit == "thatch":
				out.append(site.to_world(site.region.cell_to_world(at)))
				break
	var spread: Array[Vector3] = []
	for q in mini(7, out.size()):
		spread.append(out[q * out.size() / mini(7, out.size())])
	return spread


func _ruined(town: int) -> int:
	return int((lv.session.chronicle.call(&"get_site_descriptor", town) as Dictionary).ruined)
