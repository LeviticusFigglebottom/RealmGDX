extends SceneTree
## Probe (not a test): the towns of a journey's country, booted by the menu, and the Chronicle's crises there day by day
## (the Chronicle advanced directly), with the matter each town would tell of.
##   godot --headless --path game --script res://tests/townlife/probe_crises.gd -- seed=5 preset=shattered_provinces days=40
const TD := preload("res://tests/townlife/town_drive.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _run() -> void:
	var a := {"seed": "5", "preset": "", "days": "40"}
	for x: String in OS.get_cmdline_user_args():
		a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	var knobs := TD.COUNTRY.duplicate()
	if String(a["preset"]) != "":
		knobs["preset"] = a["preset"]
	var D: RefCounted = TD.new(self, "probe_crises_" + String(a["seed"]))
	var j: Dictionary = await D.boot("", int(a["seed"]), knobs)
	print("BOOT ", j)
	var v: LivingValley = D.v
	var tl: TownLife = ValleyLife.of(v).provider("townlife") as TownLife
	var tm: TownMatter = tl.handlers["matter"]
	var own: Array = tl.towns(v).filter(func(e: Dictionary) -> bool: return bool((e["town"] as Dictionary).get("own_people", false)))
	for e: Dictionary in own:
		var t: Dictionary = e["town"]
		print("TOWN %s %s %s w%d kinds %s" % [t["name"], t["tier"], t["culture"], t["wealth"], str((e["businesses"] as Array).map(func(b: Dictionary) -> String: return b["kind"]))])
	var was := {}
	for d in int(a["days"]) + 1:
		for e: Dictionary in own:
			var sid := String((e["town"] as Dictionary)["sid"])
			var now := str(tl.crises_at(v, sid)) + " " + String(tm.state(tl, v, sid).get("id", "-"))
			if was.get(sid, "") != now:
				was[sid] = now
				print("DAY %d (%d) %s: %s" % [d, TownLife.today(v), (e["town"] as Dictionary)["name"], now])
		v.session.chronicle.call(&"advance_days", 1)
	await D.finish()
	quit()
