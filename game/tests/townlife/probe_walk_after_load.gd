extends SceneTree
## Probe (not a test): walks out into the country, quick saves, quick loads, walks on; prints how long the ground kept the
## player waiting on each leg (ValleyWorld.arrive holds him until it is live), and what the pager has under way.
##   godot --headless --path game --script res://tests/townlife/probe_walk_after_load.gd [-- noload] [preset=...]
const TD := preload("res://tests/townlife/town_drive.gd")
const LJ := preload("res://tests/life/life_journey.gd")
var D: RefCounted = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _leg(name: String, to: Vector2) -> void:
	var t0 := Time.get_ticks_msec()
	var stuck := ""
	var from: Vector3 = D.v.player_actor.global_position
	var n := maxi(1, ceili(Vector2(from.x, from.z).distance_to(to) / 0.5))
	var longest := 0
	for i in range(1, n + 1):
		var p := Vector2(from.x, from.z).lerp(to, float(i) / n)
		LJ.stand(D.v, Vector3(p.x, 0.0, p.y), Vector3(to.x, 0.0, to.y))
		await physics_frame
		var h0 := Time.get_ticks_msec()
		while bool(D.v.world.call(&"is_held", D.v.player_actor)) and Time.get_ticks_msec() - h0 < 90000:
			await physics_frame
		longest = maxi(longest, Time.get_ticks_msec() - h0)
		if longest >= 90000:
			stuck = "STUCK at %s after %d m" % [str(p), int(Vector2(from.x, from.z).distance_to(p))]
			var rg: Object = D.v.world.region
			for k: String in ["_near_blocks", "_pages", "_steps", "_queue"]:
				var val: Variant = rg.get(k)
				if val is Array or val is Dictionary:
					stuck += " %s=%d" % [k, val.size()]
			for b: Object in (rg.get("_near_blocks") as Array):
				if (b.get("rect") as Rect2).has_point(p):
					var st := {}
					for pr: Dictionary in b.get_property_list():
						if int(pr["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and typeof(b.get(pr["name"])) in [TYPE_INT, TYPE_BOOL, TYPE_FLOAT, TYPE_STRING]:
							st[pr["name"]] = b.get(pr["name"])
					stuck += " block " + str(st)
			break
	print("LEG %s: %s to %s, %d s, longest wait %d ms %s" % [name, str(Vector2(from.x, from.z)), str(to), (Time.get_ticks_msec() - t0) / 1000, longest, stuck])


func _run() -> void:
	var knobs := TD.COUNTRY.duplicate()
	var load_it := true
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("preset="):
			knobs["preset"] = a.get_slice("=", 1)
		load_it = load_it and a != "noload"
	D = TD.new(self, "probe_walk")
	await D.boot("", 5, knobs)
	var orient := ValleyOrientation.of(D.v)
	if orient != null:
		orient.choose("skip")
	await _leg("out", Vector2(-200, -580) if knobs.has("preset") else Vector2(0, -400))
	if load_it:
		await D.press(&"quick_save")
		await D.frames(30)
		await D.press(&"quick_load")
		await D.frames(60)
		D.v = D.launcher.active_world as LivingValley
		print("LOADED at ", D.v.player_actor.global_position)
	await _leg("back", Vector2(0, 0))
	await _leg("on", Vector2(20, 580) if knobs.has("preset") else Vector2(0, 450))
	quit()
