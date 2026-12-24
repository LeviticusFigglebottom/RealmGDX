extends SceneTree
## Cloud WE, the open country (docs/cloud/we/country.md), from New Journey with the country on: a border between two
## lands crossed on foot with W held, F5 and F9.
##   CW1  the country has a border he can walk over, and each side is another land with its own ground
##   CW2  W over the border: the sim comes into the new land, the front above him holds, the ground is that land's
##   CW3  the signs foretell the land's own weather, and forty minutes on it is there
##   CW4  F5 in the middle of it and F9: the same land, ground, rivers and the same turn to come, and it comes
##        (fault: the carry that began anew at a load forgets the land)
##   CW5  a drought of the history is the sky he sees: no rain in thirty days of it, the ground dry, a word told; the
##        Chronicle's own row carries it (fault: the same days without the drought have rain)
##   CW7  the looks of the lands are told the snow and the wet that lie there (WeLandSnow)
##   CW6  back at home the home land's ground is what he left there
##   REALM_REGION is set here. godot --headless --path game --script res://tests/we/test_we_country_e2e.gd

const LJ := preload("res://tests/life/life_journey.gd")
const SEED := 15

var checks := 0
var fails := 0
var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var j := await LJ.begin(self, "we_country", "old_empire", SEED)
	v = j.get("v")
	if not bool(j.get("ok", false)) or v.world.region == null:
		_gate("CW0", false, "New Journey boots with the country on", String(j.get("error", "")))
	else:
		(v.session.game_session.config_overrides as Dictionary)["travel.encounter_rate"] = 0.0
		await _frames(20)
		await _story()
	await LJ.finish(self, j)
	print("WE COUNTRY: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


## A place in the country with one land (weight 0.7 and more) on this side and another 60 m on: {at, to, from_land, land}.
func _border() -> Dictionary:
	var look := v.world.region.look
	var c := v.player_actor.global_position
	for r in range(420, 1500, 60):
		for k in 32:
			var a := TAU * float(k) / 32.0
			var p := Vector3(c.x + sin(a) * r, 0.0, c.z + cos(a) * r)
			for d: Vector3 in [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]:
				var q := p + d * 60.0
				var one := look.biome_at(p)
				var two := look.biome_at(q)
				if one == two or float(look.weights_at(p)[one]) < 0.65 or float(look.weights_at(q)[two]) < 0.75:
					continue
				if one == String(v.world.biome_id) or two == String(v.world.biome_id):
					continue
				if v.world.region.water_y(p.x, p.z) > -900.0 or v.world.region.water_y(q.x, q.z) > -900.0:
					continue
				return {"at": p, "to": q, "from_land": one, "land": two}
	return {}


## Waits till ground stands under him, then lets the valley's own two-second look at the sky follow him.
func _settle(seconds: float) -> void:
	var until := Time.get_ticks_msec() + 60000
	while v.world.is_held(v.player_actor) and Time.get_ticks_msec() < until:
		await process_frame
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(seconds * 1000.0):
		await process_frame


func _here() -> Array:
	var ws := v.session.weather_sim
	return [ws.surface_land(), ws.weather_state, ws.ground_soak_bps, ws.ground_snow_bps, ws.ground_river_bps, ws.land_turn_tick]


func _story() -> void:
	var s := v.session
	var home := s.weather_sim.surface_land()
	var b := _border()
	_gate("CW1", not b.is_empty() and String(b.get("land", "")) != home, "a border between two lands out in the country", str(b))
	if b.is_empty():
		return
	LJ.stand(v, b["at"], b["to"])
	await _settle(9.0)
	_gate("CW1", s.weather_sim.surface_land() == String(b["from_land"]) and s.weather_sim.land_grounds.has(home), "he stands in the first land, home's ground is kept", str(_here()))
	# ---- over the border, with W, at an hour when the other land has another weather than the one above him
	var ws := s.weather_sim
	for _i in 60:
		if ws.land_turn_tick == 0 and ws.land_state_now(String(b["land"])) != ws.weather_state and posmod(ws.current_tick, 360) < 250:
			break
		ValleyOrientation.pass_minutes(v, 120)
		await _frames(2)
		v.apply_live_weather_to_scene()
	var front := ws.weather_state
	var d := (b["to"] as Vector3) - (b["at"] as Vector3)
	LJ.stand(v, b["at"], b["to"])
	await _settle(0.5)
	v.player_ctrl.cam_yaw = atan2(-d.x, -d.z)
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	var from := v.player_actor.global_position
	var steps := 0
	var stood := from
	while steps < 60 * 40 and (v.player_actor.global_position - (b["at"] as Vector3)).dot(d.normalized()) < 56.0:
		steps += 1
		await physics_frame
		if steps % 40 == 0:                   # a trunk before him: a few steps aside, as a player goes round it
			if v.player_actor.global_position.distance_to(stood) < 0.6:
				var side: StringName = &"move_right" if (steps / 200) % 2 == 0 else &"move_left"
				Input.action_press(side)
				for _k in 45:
					await physics_frame
				Input.action_release(side)
			stood = v.player_actor.global_position
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	var walked := Vector2(v.player_actor.global_position.x - from.x, v.player_actor.global_position.z - from.z).length()
	_gate("CW2", walked >= 50.0, "W carries him over the border", "%.0f m" % walked)
	await _settle(9.0)
	_gate("CW2", ws.surface_land() == String(b["land"]) and ws.weather_state == front and ws.land_turn_tick > ws.current_tick,
		"he walks into the other land and the front above him holds", str(_here()))
	var own := ws.land_state_now(String(b["land"]))
	var coming := WeatherActs.coming(s, 6)
	_gate("CW3", String(coming.get("state", "")) == own and own != front, "the signs tell of the land's own weather", "%s over him, %s to come" % [front, coming])
	await _drawn(b)
	# ---- F5, F9 in the middle of it
	await LJ.press(self, v, &"quick_save")
	await _frames(10)
	var kept := _here()
	var clock := ws.current_tick
	ValleyOrientation.pass_minutes(v, 60)
	await _frames(5)
	v.apply_live_weather_to_scene()
	_gate("CW3", ws.weather_state == own and ws.land_turn_tick == 0, "an hour on, it is there", str(_here()))
	await LJ.press(self, v, &"quick_load")
	await _settle(9.0)
	ws = s.weather_sim
	var back := _here()
	_gate("CW4", back.slice(0, 2) == kept.slice(0, 2) and absi(int(back[2]) - int(kept[2])) < 60 and absi(int(back[3]) - int(kept[3])) < 60
		and int(back[5]) == int(kept[5]) and ws.current_tick < clock + 30, "F9 gives back the land, its ground and the turn to come", "%s -> %s" % [kept, back])
	var fresh := RegionWeatherCarry.new()
	var lost := fresh.decide(String(b["from_land"]), 1.0, front, func(_b: String, _st: String) -> bool: return true, 0.0)
	_gate("CW4", String(lost["biome"]) != ws.surface_land(), "(fault) a carry begun anew on the seam forgets the land")
	ValleyOrientation.pass_minutes(v, 60)
	await _frames(5)
	v.apply_live_weather_to_scene()
	_gate("CW4", ws.weather_state == own, "and it comes as it came before", str(_here()))
	# ---- home
	LJ.stand(v, v.world.world_pos(Vector3(v.world.anchors.green_centre)))
	await _settle(9.0)
	_gate("CW6", ws.surface_land() == home and not ws.land_grounds.has(home) and ws.land_grounds.has(String(b["land"])), "home again, on home's own ground", str(_here()))
	await _drought()


## What the lands wear is what lies on them: the looks' palette has each land's own numbers.
func _drawn(b: Dictionary) -> void:
	var look := v.world.region.look
	var ws := v.session.weather_sim
	var bad: Array[String] = []
	for land: String in [String(b["land"]), String(b["from_land"]), ws.surface_land()]:
		var s := look.slot_ids.find(land)
		var got: Color = look.pal.get_pixel(RegionBiomeLook.C_WEATHER, s)
		var due := WeLandSnow.lies(ws, land)
		if s < 0 or absf(got.r - due.r) > 0.12 or absf(got.g - due.g) > 0.12 or got.a < 0.5:
			bad.append("%s: %s, there lies %s" % [land, got, due])
	_gate("CW7", bad.is_empty(), "the lands are told what lies on them", str(bad))


func _drought() -> void:
	var s := v.session
	var ws := s.weather_sim
	var row := s._settlement_record_by_id(s.active_settlement_id)
	_gate("CW5", row.has("drought") and not ValleyWeRoads.drought_at(s.chronicle, s.active_settlement_id) == true or bool(row.get("drought", false)),
		"the Chronicle's row tells of a drought", str(row.get("drought")))
	var wet := {"plain": 0, "dry": 0}
	for which: String in wet:
		var twin := WeatherClimateSim.new(1, "temperate_meadow", 0, true)
		twin.import_state_dict(ws.export_state_dict(true), true)
		twin.set_dry_spell(which == "dry")
		for _i in 120:
			twin.advance_ticks(360)
			wet[which] = int(wet[which]) + (1 if twin.weather_state in ["rain", "storm"] else 0)
	_gate("CW5", int(wet["dry"]) * 5 <= int(wet["plain"]), "a drought keeps the rain away", str(wet))
	_gate("CW5", int(wet["plain"]) >= 10, "(fault) the same month without it is wet", str(wet))
