extends SceneTree
## Cloud WE, a driver and no gate: ten nights of a rider in the open country, by the keys (W and Shift held, the mouse steering), nine in the
## evening to about three: along this country's roads, town to town, at the horse's own pace. Counts what he heard, saw and lost.
##   preset=old_empire|dark_age  nights=10  first=0 (days let go by before)  foot=1 (he walks)  off=1 (he rides 20 m beside the road)
## godot --headless --fixed-fps 60 --path game --script res://tests/we/we_ten_nights.gd -- nights=10

const LJ := preload("res://tests/life/life_journey.gd")
const ZJ := preload("res://tests/z/z_journey.gd")

var v: LivingValley = null
var opt := {"preset": "old_empire", "nights": "10", "foot": "0", "off": "0", "seed": "1", "m": "3000", "first": "0"}
var said: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	for s: String in OS.get_cmdline_user_args():
		opt[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var j := await ZJ.begin(self, "we_ten_nights_" + String(opt["preset"]) + String(opt["off"]), String(opt["preset"]), int(opt["seed"]), "market_craft", {})
	v = j.get("v")
	if not bool(j["ok"]) or v.world.region == null:
		print("no journey: ", j.get("error"))
		quit(1)
		return
	await _frames(60)
	var hook := v.hud.shown_hook
	v.hud.shown_hook = func(t: String) -> void:
		said.append(t)
		if hook.is_valid():
			hook.call(t)
	var wild := ValleyLife.of(v).provider("wild") as WildEncounters
	var hn := HungryNight.of(v)
	var m := ValleyMounts.of(v)
	m.grant_horse(v.local_slot, "bramble", "earned")
	var roads := wild.roads(v)
	var ids: Array = roads.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return float(roads[a]["s1"]) > float(roads[b]["s1"]))
	for _i in int(opt["first"]):
		ValleyOrientation.pass_minutes(v, 1440)       # HARNESS: the days before
		await _frames(10)
	var sum := {"met": 0, "hurt": 0, "downs": 0}
	for night in range(int(opt["first"]), int(opt["first"]) + int(opt["nights"])):
		ValleyOrientation.pass_minutes(v, int(fposmod(21.0 - WildEncounters.hour_of(v), 24.0) * 60.0))
		await _frames(30)
		var a := v.player_actor
		a.vitals.hp = a.vitals.max_hp
		said.clear()
		hn.met.clear()
		var parties := {}
		var ridden := 0.0
		var low := a.vitals.hp
		var k := night
		var hour0 := WildEncounters.hour_of(v)
		while ridden < float(opt["m"]) and (WildEncounters.hour_of(v) >= 20.9 or WildEncounters.hour_of(v) < 4.0):
			var r: Dictionary = roads[ids[k % mini(ids.size(), 6)]]
			k += 1
			var s := float(r["s0"]) + 4.0
			var end := float(r["s1"]) - 6.0
			if end - s < 80.0:
				continue
			var p0 := WildEncounters._road_xz(r, s)
			if m.is_mounted(v.local_slot):
				m.dismount(v.local_slot, true)
			LJ.stand(v, Vector3(p0.x, 0, p0.y))           # HARNESS: set down where the next road begins
			await _frames(5)
			while v.world.is_held(a):
				await process_frame
			await _frames(10)
			if String(opt["foot"]) == "0":
				for side: Vector3 in [Vector3(1.4, 0, 0), Vector3(-1.4, 0, 0), Vector3(0, 0, 1.4), Vector3(0, 0, -1.4)]:
					m.body(v.local_slot).mode = &"idle"
					m.body(v.local_slot).place(LJ.ground(v, a.global_position + side), 0.0)
					await _frames(10)
					if bool(m.mount(v.local_slot)["ok"]):
						break
			Input.action_press(&"move_forward")
			Input.action_press(&"sprint")
			var last := a.global_position
			var stuck := 0
			while s < end and ridden < float(opt["m"]):
				var q := WildEncounters._road_xz(r, s)
				var d := (WildEncounters._road_xz(r, s + 1.0) - q).normalized()
				q += Vector2(-d.y, d.x) * (20.0 if String(opt["off"]) == "1" else 0.0)
				if Vector2(a.global_position.x, a.global_position.z).distance_to(q) < 5.0:
					s += 2.0
				v.player_ctrl.cam_yaw = atan2(-(q.x - a.global_position.x), -(q.y - a.global_position.z))
				await physics_frame
				var step := Vector2(a.global_position.x - last.x, a.global_position.z - last.z).length()
				last = a.global_position
				ridden += step if step < 2.0 else 0.0
				low = minf(low, a.vitals.hp)
				stuck = stuck + 1 if step < 0.01 else 0
				if stuck > 180:
					stuck = 0
					if v._is_any_modal_open():
						await LJ.press(self, v, &"ui_cancel")
					s += 8.0
					var on := WildEncounters._road_xz(r, s)
					v.world.teleport_player(a, Vector3(on.x, v.world.ground_y_at(on.x, on.y) + 0.1, on.y))      # HARNESS: he stuck
					last = a.global_position
				if a.is_down() or v._downed_t >= 0.0:
					sum["downs"] += 1
					ridden = 1.0e9
					break
				var rl := ValleyLife.of(v).provider("roadlife") as RoadLife
				if rl != null:
					for q2: Dictionary in rl.near():
						if (q2["pos"] as Vector3).distance_to(a.global_position) < 25.0:
							parties[String(q2["sid"])] = String(q2["kind"]) + ("*" if bool(q2.get("lantern", false)) else "")
			Input.action_release(&"move_forward")
			Input.action_release(&"sprint")
		sum["met"] += int(not hn.met.is_empty())
		sum["hurt"] += int(low < a.vitals.max_hp - 0.5)
		print("NIGHT %d: %.0f m, %.1f to %.1f h; %s; health at the lowest %.0f of %.0f; on the road %s" % [night + 1, minf(ridden, 99999.0), hour0, WildEncounters.hour_of(v),
			hn.met.map(func(x: Dictionary) -> String: return "%s: %s%s" % [x["kind"], x["how"], "" if bool(x["near"]) else " (only heard)"]) if not hn.met.is_empty() else "nothing", low, a.vitals.max_hp, parties.values()])
		if a.is_down() or v._downed_t >= 0.0:
			for _i in 1800:
				await physics_frame
				if not a.is_down() and v._downed_t < 0.0:
					break
	print("TEN NIGHTS %s: %s" % [opt, sum])
	await LJ.finish(self, j)
	quit(0)
