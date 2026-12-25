extends SceneTree
## Probe (not a test), cloud W: what every stall of the wide country's towns lays out. seed=<n>
const TD := preload("res://tests/townlife/town_drive.gd")

func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()

func _run() -> void:
	var seed_v := 11
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_v = int(a.get_slice("=", 1))
	var D = TD.new(self, "probe_w_stalls")
	await D.boot("", seed_v, (TD.COUNTRY as Dictionary))
	var d := SettlementServices.design_of(D.v)
	var by := {}
	for pt: Dictionary in SettlementServices.points_of(d, null):
		if String(pt["kind"]) == "stall":
			var rec: Dictionary = pt["rec"]
			var key := "%s %s %s %s" % [rec["name"], rec.get("tier", "-"), rec["culture"], rec["goods"]]
			if not by.has(key):
				by[key] = []
			var st: Dictionary = pt["stall"]
			(by[key] as Array).append("%s:%s" % [String(SettlementServices._building(rec, String(st.get("building", ""))).get("type", "square")), "+".join(st["goods"])])
	for k: String in by:
		print("STALLS %s (%d) %s" % [k, (by[k] as Array).size(), str(by[k])])
	await D.finish()
	quit(0)
