extends SceneTree
const D := preload("res://world/region/region_design.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	print("REV ", RegionSwitch.NEW_JOURNEYS)
	for a: String in OS.get_cmdline_user_args():
		var sd := int(a.get_slice(":", 0))
		var tiers := a.get_slice(":", 1)
		SettlementPlanner.tool_tiers = [0, 0, 0] if tiers == "0" else []
		Quarter.tool_on = tiers == "0"
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(sd)
		var d := D.new()
		var t0 := Time.get_ticks_msec()
		d.setup(bel, sd, D.make_plan(sd, [], 0, {}), true)
		print("== %s: %d places, %d ms" % [a, d.settlement_recs.size(), Time.get_ticks_msec() - t0])
		for rec: Dictionary in d.settlement_recs:
			for f: String in SettlementAudit.faults(d, rec):
				print("  A %s" % f)
			for q: Dictionary in rec.get("quarters", []):
				var st: Dictionary = {}
				for s: Dictionary in d.sites:
					if String(s.get("settlement", "")) == String(rec["id"]) and s.has("dress"):
						st = s["dress"]
			print("  %s %s %s %s q %s misses %s" % [rec["id"], rec["tier"], rec["name"], rec["pos"], (rec.get("quarters", []) as Array).map(func(q2: Dictionary) -> String: return "%s/%s/%s" % [q2["kind"], q2["lies"], (q2["common"] as Dictionary).get("type", "-")]), rec["misses"]])
		for f2: String in SettlementDress.audit(d):
			print("  D %s" % f2)
	quit(0)
