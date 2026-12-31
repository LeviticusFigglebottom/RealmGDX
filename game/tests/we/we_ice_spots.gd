extends SceneTree
## Cloud WE, a driver and no gate: how much of the water within 40 m of a road has shore ice in deep winter (docs/cloud/we/between.md: none on
## seeds 3, 7 and 11 of old_empire, so nobody stands on the road who trusts it). With ice on somebody's road, there is a meeting to be had.
## godot --headless --fixed-fps 60 --path game --script res://tests/we/we_ice_spots.gd -- seed=7

const ZJ := preload("res://tests/z/z_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var o := {"seed": "7", "preset": "old_empire"}
	for s: String in OS.get_cmdline_user_args():
		o[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var j := await ZJ.begin(self, "we_ice_spots_" + String(o["seed"]), String(o["preset"]), int(o["seed"]), "market_craft", {"time.days_per_season": 30})
	var v := j.get("v") as LivingValley
	if not bool(j["ok"]) or v.world.region == null:
		print("no journey: ", j.get("error"))
		quit(1)
		return
	var ws := v.session.weather_sim
	var guard := 0
	while ws.season_on_day(ws.day) != "winter" and guard < 130:
		ValleyOrientation.pass_minutes(v, 1440)
		guard += 1
		if guard % 10 == 0:
			await physics_frame
	for _i in 12:                                         # twelve days into it
		ValleyOrientation.pass_minutes(v, 1440)
	await physics_frame
	var wild := ValleyLife.of(v).provider("wild") as WildEncounters
	var ice := ValleyWeIce.of(v)                          # thin ice within 40 m of any road, in a town or out of it
	var by := {}
	var asked := 0
	var water := 0
	for id: String in wild.roads(v):
		var r: Dictionary = wild.roads(v)[id]
		var s := float(r["s0"])
		while s < float(r["s1"]):
			var q := WildEncounters._road_xz(r, s)
			for x: float in range(-40, 41, 4):
				for z: float in range(-40, 41, 4):
					var c := Vector3(q.x + x, 0.0, q.y + z)
					asked += 1
					water += int(v.world.region.water_y(c.x, c.z) > -900.0)
					if ice.kind_at(c) != "":
						by[id] = int(by.get(id, 0)) + 1
			s += 40.0
	print("NEAR seed %s: %d points by %d roads, %d of them water, ice by road %s" % [o["seed"], asked, wild.roads(v).size(), water, by])
	await LJ.finish(self, j)
	quit(0)
