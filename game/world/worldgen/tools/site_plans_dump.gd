extends SceneTree
## Worldgen lane: the Chronicle's own plans of real settlements (get_site_plan_json) of several v2 worlds, as exemplars
## for tier_frames.gd and the tier tests: for each tier (and kind) the place with the most households. Headless:
##
##   godot --headless --path game --script res://world/worldgen/tools/site_plans_dump.gd -- out=/abs/file.json \
##       [seeds=1,2,3,4] [presets=old_empire] [years=100]
##
## Prints how many places of each tier and culture the worlds hold (what a player will really meet).


func _initialize() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var years := String(args.get("years", "100")).to_int()
	var best := {}
	for preset: String in String(args.get("presets", "old_empire")).split(",", false):
		for sv: String in String(args.get("seeds", "1,2,3,4")).split(",", false):
			var ch: Object = ClassDB.instantiate("Chronicle")
			if not bool(ch.call("create_with", DataRoot.preset_path(preset), sv.to_int(), DataRoot.schema_path(), {"world.generator": "v2"})):
				print("site_plans_dump: create failed: %s" % str(ch.call("get_error")))
				quit(1)
				return
			ch.call("run_years", years)
			var tiers := {}
			var cults := {}
			var hh: Array = []
			for st: Dictionary in ch.call("get_settlements"):
				var pj: Variant = JSON.parse_string(str(ch.call("get_site_plan_json", int(st["id"]))))
				if not (pj is Dictionary):
					continue
				var p: Dictionary = pj
				var t := String(p.get("tier_name", "?"))
				tiers[t] = int(tiers.get(t, 0)) + 1
				var sd: Variant = JSON.parse_string(str(ch.call("get_site_descriptor_json", int(st["id"]))))
				var ci := int((sd as Dictionary).get("culture", -1)) if sd is Dictionary else -1
				cults[ci] = int(cults.get(ci, 0)) + 1
				hh.append(int(p.get("households", 0)))
				var k := "%s/%s" % [t, String(p.get("kind_id", ""))]
				if not best.has(k) or int(p.get("households", 0)) > int((best[k] as Dictionary)["plan"]["households"]):
					best[k] = {"from": "%s seed %s year %d %s" % [preset, sv, years, String(st.get("name", ""))], "culture_index": ci,
						"prosperity": float(st.get("prosperity", 0.5)), "population": int(st.get("population", 0)), "tier": int(st.get("tier", 0)), "plan": p}
			hh.sort()
			hh.reverse()
			print("SITEPLANS %s seed %s year %d: tiers %s cultures %s households %s" % [preset, sv, years, str(tiers), str(cults), str(hh.slice(0, 12))])
	var f := FileAccess.open(String(args.get("out", "user://site_plans.json")), FileAccess.WRITE)
	f.store_string(JSON.stringify(best, "\t", true))
	f.close()
	quit(0)
