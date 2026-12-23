extends "res://tests/life/test_fix_crime.gd"
## Cloud WE, weather and fire from New Journey, by keys and card buttons (docs/cloud/we/fire.md). The weather is held
## by hand (LivingValley.set_live_weather); walking is LifeJourney's step walk.
##   WF1  storm: the granary's card says before he tries that the thatch is wet; pressed all the same, it smokes and
##        goes out: the granary stands, the Chronicle is told nothing, nobody is charged with arson.
##        PLANTED: with the weather's consequences off the same card says nothing of the wet
##   WF7  on the screen the feather hangs to the lee side of the crosshair
##   WF2  storm, bow drawn by the attack key: the feather hangs beside the crosshair, downwind, and the arrow let go
##        comes down by it; at ten metres there is none. PLANTED: in still air there is none either
##   WF3  an enemy's arrow takes the same wind
##   WF4  a bolt strikes near him: it is drawn, a tree burns and goes out, or a thatch wakes; nobody is blamed. The
##        hours are drawn: rare, the same again, none in clear weather
##   WF5  dry and windy: the card warns of sparks when a roof lies downwind; the button burns the granary, the sparks
##        fly to the next roof and it takes fire under his blame
##   WF6  zero script errors
##   godot --headless --path game --script res://scenes/valley/we/tests/test_we_fire_journey.gd


func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	var j := await LJ.begin(self, "we_fire")
	v = j.get("v")
	if not _gate("WF0", bool(j.get("ok", false)), "New Journey boots", String(j.get("error", ""))):
		_over()
		return
	slot = v.local_slot
	await _frames(30)
	await _esc()
	var only := OS.get_environment("WE_ONLY")               # one part alone, while working on it
	for part: String in ["_wet_granary", "_bow", "_bolt", "_dry_granary"]:
		if only == "" or only.contains(part):
			await call(part)
	var errs: Array = _log.get(&"errors") if _log.get(&"errors") is Array else []
	_gate("WF6", errs.is_empty(), "no script errors", str(errs.slice(0, 3)))
	await _feather()
	await LJ.finish(self, j)
	_over()


func _over() -> void:
	OS.remove_logger(_log)
	print("SUMMARY %s %d/%d" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
	quit(fails)


func _sky(state: String, dkts := -1, az := -1) -> void:
	v.set_live_weather(state)
	if dkts >= 0:
		v.session.weather_sim.wind_speed_dkts = dkts
		v.session.weather_sim.wind_azimuth_deg = az
		v.session.weather_sim._recompute_wind_vector()


func _hint(id: String) -> String:
	var c: Control = v.hud_orchestrator.interaction_card
	for ch: Dictionary in ((c.get(&"_spec") as Dictionary).get("choices", []) as Array):
		if String(ch["id"]) == id:
			return String(ch["hint"])
	return ""


func _granary_card() -> bool:
	var g: Vector3 = ValleyDeeds.GRANARY_POS
	for off: Vector3 in [Vector3(5.5, 0.0, -2.0), Vector3(-5.5, 0.0, 0.0), Vector3(0.0, 0.0, 6.0)]:
		await _esc()
		await LJ.walk_to(self, v, g + off, 0.0)
		LJ.face(v, g)
		await _frames(4)
		await _key(&"interact")
		await _frames(2)
		if "burn" in LJ.card_ids(v):
			return true
	return false


func _wet_granary() -> void:
	_sky("storm")
	var open := await _granary_card()
	var wet := _hint("burn") if open else ""
	_gate("WF1", open and wet.contains("rain"), "the card says the thatch is wet before he tries", wet)
	v.session.weather_sim.knob_consequences = 0.0
	var off := dp().burn_hint()
	v.session.weather_sim.knob_consequences = 1.0
	_gate("WF1", not off.contains("rain"), "PLANTED: with the consequences off it says nothing of it", off)
	var n: int = v.session.deeds.log.size()
	await _press_card("burn")
	var rec: Dictionary = v.session.deeds.log[-1] if v.session.deeds.log.size() > n else {}
	var st: Dictionary = v.session.get_structure_state(0)
	_gate("WF1", bool(rec.get("smoulder", false)) and not bool(st.get("granary_burned", false)) and String(rec.get("chronicle", "")) == "",
		"his fire smokes and goes out: the granary stands and the Chronicle hears nothing", str(rec.get("kind")))
	_gate("WF1", law().open_charges(slot).all(func(c: Dictionary) -> bool: return String(c.kind) != "Arson"), "nobody is charged with arson", str(law().open_charges(slot)))


## Draws by the attack key until the bow is nearly full, with the lens on `at`.
func _draw(at: Vector3) -> void:
	v.player_ctrl.force_captured_input_for_test = true
	Input.parse_input_event(LJ.action_event(&"attack", true))
	for _i in 90:
		var eye: Vector3 = v.player_ctrl.cam.global_position
		var d := at - eye
		v.player_ctrl.cam_yaw = atan2(-d.x, -d.z)
		v.player_ctrl.cam_pitch = atan2(d.y, Vector2(d.x, d.z).length())
		await _frames(1)
		if v._bow_draw_t > 0.9:
			break
	await _frames(12)


func _loose() -> RangedArrowProjectile:
	Input.parse_input_event(LJ.action_event(&"attack", false))
	for _i in 30:
		await _frames(1)
		var p: Variant = v.last_projectile_fired.get("projectile")
		if is_instance_valid(p) and (p as RangedArrowProjectile).is_flying():
			return p as RangedArrowProjectile
	return null


func _bow() -> void:
	await _esc()
	v.action_equip_weapon_in_slot(v.weapon_loadout.get_active_slot(), "recurve_bow")
	v.last_projectile_fired = {}
	# Open meadow west of the square, looking north; the wind out of the west (270) blows across.
	_sky("storm", 213, 270)
	var from := v.player_actor.global_position
	var far := from + Vector3(0.0, 1.0, -30.0)
	await _draw(far)
	var m: Dictionary = v.wind_aim.mark.duplicate()
	_gate("WF2", v._bow_draw_t > 0.5, "the attack key draws the bow", "%.2f" % v._bow_draw_t)
	_gate("WF2", not m.is_empty() and v.hud.is_wind_mark_visible() and (m["drift"] as Vector3).x > 0.1, "a feather stands by the crosshair, for a shot carried downwind", str(m.get("drift")))
	var p := await _loose()
	_gate("WF2", p != null and p.wind.x > 1.0, "the arrow he looses takes the wind", str(p.wind) if p != null else "none")
	# `landing` against the flown arrow is test_we_wind_shot W5; here: the game's own arrow has the mark's wind.
	_gate("WF2", p != null and p.wind.is_equal_approx(ValleyWindAim.push(v, "arrow")), "the same wind the feather was reckoned with")
	await _frames(60)
	_sky("clear", 20, 270)
	await _draw(far)
	_gate("WF2", v.wind_aim.mark.is_empty() and not v.hud.is_wind_mark_visible() and v._bow_draw_t > 0.5, "PLANTED: in still air a drawn bow has no feather")
	await _loose()
	_sky("storm", 213, 270)
	var ce := v.combat_encounters
	var foe := {"pos": from + Vector3(0.0, 0.0, -25.0), "id": "bandit_marksman", "attack_damage": 1.0}
	var n: int = ce._enemy_arrows.size()
	ce._fire_marksman_arrow(foe, from)
	var ea: RangedArrowProjectile = ce._live_arrow(ce._enemy_arrows[-1]) if ce._enemy_arrows.size() > n else null
	_gate("WF3", ea != null and ea.wind.x > 1.0, "an enemy's arrow takes the same wind", str(ea.wind) if ea != null else "")


## Where the feather stands on the screen. Last, for a headless window has no size (in its picture of two pixels nothing stands beside
## anything); given one, the engine complains of every input it turns through that window.
func _feather() -> void:
	await _esc()
	_sky("storm", 213, 270)
	v.action_equip_weapon_in_slot(v.weapon_loadout.get_active_slot(), "recurve_bow")
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(1600, 900)
	await _draw(v.player_actor.global_position + Vector3(0.0, 1.0, -30.0))
	var off := v.hud.wind_mark_offset()
	_gate("WF7", v.hud.is_wind_mark_visible() and off.x > 5.0 and absf(off.y) < off.x, "looking north in a west wind the feather hangs to the right of the crosshair", str(off))
	await _loose()


func _bolt() -> void:
	var wf := ValleyWeatherFire.of(v)
	var hits := 0
	for h in 2000:
		if ValleyWeatherFire.strike_minute(v.session.world_seed, h, 0.04) >= 0:
			hits += 1
	_gate("WF4", hits > 40 and hits < 130 and ValleyWeatherFire.strike_minute(v.session.world_seed, 5, 0.0) < 0, "in 2000 hours of storm %d strikes; none when no storm may strike" % hits)
	var deeds: int = v.session.deeds.log.size()
	# The first hour whose draw names a tree here; the clock itself brings a strike at the hour's own minute.
	var me := v.player_actor.global_position
	# A headless valley draws no wood, so it keeps no list of its trees: three stand where the drawing would have noted them.
	var ow := v.world.overworld as VoxelOverworld
	for off: Vector3 in [Vector3(20.0, 0.0, 6.0), Vector3(-24.0, 0.0, 9.0), Vector3(5.0, 0.0, 2.0)]:
		var at := LJ.ground(v, me + off)
		var ck := Vector2i(floori(at.x / VoxelOverworld.SHADOW_CELL_M), floori(at.z / VoxelOverworld.SHADOW_CELL_M))
		ow._tree_hash.get_or_add("oak_0", {}).get_or_add(ck, []).append(Transform3D(Basis.IDENTITY, at))
	var woods := wf.trees(me)
	_gate("WF4", woods.size() in [1, 2] and woods.all(func(t: Dictionary) -> bool: return Vector2((t["at"] as Vector3).x - me.x, (t["at"] as Vector3).z - me.z).length() >= ValleyWeatherFire.NEAR_M.x), "the tree five metres from him is not among those a bolt may take (%d)" % woods.size())
	var roofs := wf.thatches(me)
	var hour := 0
	while hour < 200 and String(ValleyWeatherFire.pick(v.session.world_seed, hour, roofs, woods).get("kind", "")) != "tree":
		hour += 1
	var t0 := Time.get_ticks_usec()
	var hit := wf.strike(hour)
	var us := Time.get_ticks_usec() - t0
	await _frames(2)
	_gate("WF4", String(hit.get("kind", "")) == "tree" and wf.fx != null and wf.fx.flash > 0.0 and wf.fx._bolt.multimesh.visible_instance_count > 50,
		"a bolt is drawn onto a tree %.0f m off (%d trees, %d thatches in reach, %d us)" % [(hit.get("at", me) as Vector3).distance_to(me), woods.size(), roofs.size(), us])
	_gate("WF4", (hit.get("at", me) as Vector3).distance_to(me) >= ValleyWeatherFire.NEAR_M.x, "never on him")
	_gate("WF4", wf.struck_trees.size() == 1, "the tree burns")
	for _i in 60:
		wf._tick_trees(0.5)
	await _frames(2)
	_gate("WF4", wf.struck_trees.is_empty(), "and the rain has put it out within half a minute")
	_gate("WF4", v.session.deeds.log.size() == deeds, "nobody is blamed")


func _dry_granary() -> void:
	await _esc()
	# From the granary toward cottage_e the wind must blow out of the north-west (azimuth 313).
	_sky("overcast", 160, 313)
	v.session.weather_sim.ground_soak_bps = 0
	v.session.weather_sim.ground_snow_bps = 0
	var open := await _granary_card()
	_sky("overcast", 160, 313)
	var hint := dp().burn_hint()
	_gate("WF5", open and hint.contains("sparks"), "the card warns that the wind blows toward the next roof", hint)
	_sky("overcast", 160, 43)                       # toward the south-west: open ground
	_gate("WF5", not dp().burn_hint().contains("sparks"), "PLANTED: with the wind the other way it does not")
	_sky("overcast", 160, 313)
	await _press_card("burn")
	_gate("WF5", bool(v.session.get_structure_state(0).get("granary_burned", false)), "dry, the granary burns")
	var caught := [{}]
	var told := [{}]
	var t0 := Time.get_ticks_msec()
	var wired := false
	while Time.get_ticks_msec() - t0 < 200000 and (caught[0] as Dictionary).is_empty():
		v.session.weather_sim.wind_speed_dkts = 160
		v.session.weather_sim.wind_azimuth_deg = 313
		v.session.weather_sim._recompute_wind_vector()
		if not wired and v._spells != null:
			wired = true
			v._spells.fire_wind.warned.connect(func(r: Dictionary) -> void: told[0] = r)
			v._spells.fire_wind.caught.connect(func(r: Dictionary) -> void: caught[0] = r)
		await _frames(5)
	_gate("WF5", String((told[0] as Dictionary).get("id", "")) == "cottage_e" and String((caught[0] as Dictionary).get("id", "")) == "cottage_e",
		"sparks fly to the next roof, he is told, and it takes fire", "%.0f s of play" % ((Time.get_ticks_msec() - t0) / 1000.0))
	_gate("WF5", int((caught[0] as Dictionary).get("agent", 0)) == v.player_actor.actor_id, "under the blame of whoever lit the first")
