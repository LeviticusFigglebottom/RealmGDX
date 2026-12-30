extends SceneTree
## Tool (not a test): how often a walked place of a New Journey is its realm's own capital, and how large it is there (docs/cloud/ct/SEATS.md).
##   godot --headless --path game --script res://world/settlement/tools/seat_count.gd -- [presets=a,b] [seeds=1,2] [rev=5]

const WW := preload("res://tests/war/war_worlds.gd")
const RegionPlanInputs := preload("res://world/region/region_plan_inputs.gd")
const Knobs := preload("res://core/journey_knobs.gd")
const TIERS := ["hamlet", "village", "town", "city", "metropolis"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := {"presets": "old_empire,shattered_provinces,free_cities,dark_age,frontier_colonies,daggerfall_classic", "seeds": "1,2,3,5,7,11,13,42"}
	for s: String in OS.get_cmdline_user_args():
		a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	for preset: String in String(a["presets"]).split(","):
		var with := 0
		var home_too := 0
		var n := 0
		var by := {}
		for sd: String in String(a["seeds"]).split(","):
			var ch := WW.grow(preset, int(sd), "")
			var home := int(Knobs.first_town(ch).get("id", 0))
			WW.open(ch, home)
			var rev := int(a.get("rev", RegionSwitch.NEW_JOURNEYS))
			var plan := RegionDesign.make_plan(int(sd), RegionPlanInputs.with_rulers(ch.call(&"get_settlements"), ch, home, rev), home, {}, "?", rev)
			var caps := {}
			for r: Dictionary in ch.call(&"get_realms"):
				if bool(r.get("alive", false)):
					caps[int(r["capital"])] = r
			var tier := {}
			for t: Dictionary in ch.call(&"get_settlements"):
				tier[int(t["id"])] = int(t["tier"])
			var here := 0
			for h: Dictionary in plan.get("hamlets", []):
				if h.has("ruled_by"):                    # number 5 on: a capital in reach, or a governor
					print("  RULED %s %s: %s, tier %d, by a %s" % [preset, sd, h.get("name", "?"), int(h.get("tier", 0)), h["ruled_by"]])
				var sid := int(h.get("settlement_id", 0))
				if sid == home or not caps.has(sid):
					continue
				here += 1
				var k := String(TIERS[clampi(int(tier.get(sid, 0)), 0, 4)])
				by[k] = int(by.get(k, 0)) + 1
				print("  %s %s: %s, a %s of the %s, seat of %s" % [preset, sd, h.get("name", "?"), k, CultureRegistry.id_of(SettlementPlanner._culture_of(ch, {"id": sid, "name": h.get("name", "")})), caps[sid]["name"]])
			n += 1
			with += int(here > 0)
			home_too += int(caps.has(home))
		print("SEATS %-20s of %d journeys %d walk to a capital, in %d home is one; by size %s" % [preset, n, with, home_too, str(by)])
	quit(0)
