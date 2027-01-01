extends SceneTree
## Probe (not a test), cloud W (the lead, 1 January): how many wares a keeper lays out, over every place of countries as the menu lays them.
## What a place holds does not change with the year (services.stock_own, stock_other: the same each dawn); a siege and who stands at the
## stall that day do. So one day's count is the year's.
##   godot --headless --path game --script res://tests/w_travel/probe_w_thin_stalls.gd -- [lay=old_empire:1,free_cities:2] [before=1]

func _initialize() -> void:
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _run() -> void:
	var lays := "old_empire:1,old_empire:2"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("lay="):
			lays = a.trim_prefix("lay=")
		if a == "before=1":
			SettlementServices.planted_single = true
	for j: String in lays.split(","):
		var d: RegionDesign = load("res://world/settlement/tools/journey_country.gd").lay(int(j.get_slice(":", 1)), j.get_slice(":", 0))
		var by := {"square": {}, "door": {}}
		var tiers := {}
		for p: Dictionary in SettlementServices.points_of(d):
			if String(p["kind"]) != "stall":
				continue
			var st: Dictionary = p["stall"]
			var goods := SettlementServices.tradable(st["goods"], p["rec"])
			var own: Array = (p["rec"] as Dictionary).get("goods", [])
			var at := "door" if st.has("building") else "square"
			var n := goods.size()
			by[at][n] = int((by[at] as Dictionary).get(n, 0)) + 1
			var t := String((p["rec"] as Dictionary).get("tier", "?"))
			if not tiers.has(t):
				tiers[t] = [0, 0, 0]
			tiers[t][0] += 1
			if n == 1:
				tiers[t][1] += 1
				if not (goods[0] in own):
					tiers[t][2] += 1
		print("THIN %s | square %s | doors %s | by size [stalls, one ware, one ware and a handful of it] %s" % [j, str(by["square"]), str(by["door"]), str(tiers)])
	quit(0)
