extends SceneTree
## Gate for the owner's report of 2026-12-21 (SettlementAudit): hamlets, villages, towns, cities and capitals of every
## culture, over several seeds, laid out by reason; and the planted faults the check must catch.
## godot --headless --path game --script res://world/settlement/tests/test_settlement_placement.gd [-- seeds=1,2,3]

const D := preload("res://world/region/region_design.gd")
const Lab := preload("res://world/settlement/tools/town_lab.gd")
const SETS := [["town:hearthfolk", "city:imperial", "village:fjordfolk"], ["town:clanfolk", "town:fenfolk", "town:wellfolk"],
	["city:hearthfolk", "town:steppe_riders", "village:hedgefolk"], ["town:forgefolk", "town:canopy_kin", "village:imperial"],
	["town:fjordfolk", "capital:hearthfolk", "village:clanfolk"], ["hamlet/hamlet:hearthfolk", "hamlet/hamlet:fenfolk", "town:imperial"],
	["city:fenfolk", "village:hearthfolk", "town:hedgefolk"]]

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var seeds: Array = [1, 2]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = Array(a.get_slice("=", 1).split(",")).map(func(x: String) -> int: return x.to_int())
	var places := 0
	var total := 0
	var kinds := {}
	var keep: RegionDesign = null
	for si in seeds.size():
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(seeds[si])
		for k in SETS.size():
			if k % seeds.size() != si and seeds.size() > 1 and OS.get_environment("PLACEMENT_ALL") == "":
				continue
			SettlementPlanner.tool_facts = (SETS[k] as Array).map(func(p: String) -> Dictionary: return Lab.facts_of(p))
			var d := RegionDesign.new()
			d.setup(bel, seeds[si], D.make_plan(seeds[si], [], 0, {}), true)
			for rec: Dictionary in d.settlement_recs:
				places += 1
				var f := SettlementAudit.faults(d, rec)
				total += f.size()
				for line: String in f:
					var kd := line.get_slice(" ", 0)
					kinds[kd] = int(kinds.get(kd, 0)) + 1
				print("       seed %d %s %s %s: %d buildings, misses %s, %d faults" % [seeds[si], rec["hamlet_id"], rec["culture"], rec.get("tier", "hamlet"), (rec["buildings"] as Array).size(), str(rec["misses"]), f.size()])
				for q in mini(f.size(), 8):
					print("         " + String(f[q]))
			if keep == null:
				keep = d
	SettlementPlanner.tool_facts = []
	_ok(places >= 20, "%d settlements looked at" % places)
	_ok(total == 0, "nothing loose, nothing askew: %d faults %s" % [total, str(kinds)])
	_planted(keep)
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


func _has(d: RegionDesign, rec: Dictionary, kind: String) -> bool:
	return SettlementAudit.faults(d, rec).any(func(x: String) -> bool: return x.begins_with(kind + " ") or x.contains(" %s: " % kind))


## Neither end of it lies by water or where a road passes: there the ring may stop.
func _whole_ring_there(d: RegionDesign, w: Dictionary) -> bool:
	for e: Vector2 in SettlementAudit.ends(w):
		if SettlementAudit._by_water(d, e):
			return false
		for r: Dictionary in d.plan.get("roads", []):
			if SettlementPlanner.poly_dist(e, r["points"]) < float(r["half_width"]) + 12.0:
				return false
	return true


func _planted(d: RegionDesign) -> void:
	var rec: Dictionary = {}
	for r: Dictionary in d.settlement_recs:
		if not (r.get("walls", []) as Array).is_empty():
			rec = r
			break
	if rec.is_empty():
		_ok(false, "a walled town to plant faults in")
		return
	var part: Dictionary = {}
	for st: Dictionary in d.sites:
		if String(st.get("settlement", "")) == String(rec["id"]) and st.has("dress"):
			for p: Dictionary in st["dress"]["props"]:
				if part.is_empty() and String(p["of"]).contains("_b") and String(p["type"]) != "hitching_rail" and String(p["type"]) != "water_trough":
					part = p
	var was: Vector2 = part["pos"]
	part["pos"] = was + Vector2(6.0, 6.0)
	_ok(_has(d, rec, "prop"), "a barrel rolled into the open is caught")
	part["pos"] = was
	part["rot"] = (int(part["rot"]) + 2) & 3
	if part.has("dir"):
		part["dir"] = -(part["dir"] as Vector2)
	_ok(_has(d, rec, "prop"), "a thing turned to the wall is caught")
	part["rot"] = (int(part["rot"]) + 2) & 3
	if part.has("dir"):
		part["dir"] = -(part["dir"] as Vector2)
	var of := String(part["of"])
	part["of"] = ""
	_ok(_has(d, rec, "prop"), "a thing of nobody's is caught")
	part["of"] = of
	var mid: Dictionary = (rec["centre_pieces"] as Array).filter(func(o: Dictionary) -> bool: return String(o["by"]) != "heart")[0]      # (what is the very middle may have ways lead up to it)
	var stood: Vector2 = mid["pos"]
	var on := INF                                          # where every well stood until 2026-12-22: on the way that runs by the middle
	for st5: Dictionary in rec["streets"]:
		if int(st5.get("level", 1)) != 0:
			continue
		var pts5: PackedVector2Array = st5["points"]
		for i5 in range(1, pts5.size()):
			var q5 := Geometry2D.get_closest_point_to_segment(rec["pos"], pts5[i5 - 1], pts5[i5])
			if q5.distance_to(rec["pos"]) < on:
				on = q5.distance_to(rec["pos"])
				mid["pos"] = q5
	_ok(_has(d, rec, "square"), "a well in the middle of the way is caught")
	mid["pos"] = stood
	var walls: Array = rec["walls"]
	for w: Dictionary in walls:
		if String(w["side"]) == "gate":
			var wd: Vector2 = w["dir"]
			w["dir"] = wd.rotated(0.2)
			_ok(_has(d, rec, "gate"), "a gate turned eleven degrees is caught")
			w["dir"] = wd
			w["gate"] = false                       # the gate walled up: its road runs into a plain wall
			w["side"] = "run"
			_ok(SettlementAudit.faults(d, rec).any(func(x: String) -> bool: return x.contains("a road runs into it")), "a road that meets a wall and no gate is caught")
			w["gate"] = true
			w["side"] = "gate"
			break
	for wq: Dictionary in walls:
		if bool(wq["gate"]) and String(wq["side"]) == "gate" and is_finite(d.graded_way(wq["pos"])):
			wq["y"] = float(wq["y"]) + 0.35
			_ok(_has(d, rec, "way"), "a gate with its sill a foot above the road is caught")
			wq["y"] = float(wq["y"]) - 0.35
			break
	# the way in: a street torn up, and one raised a metre and a half across
	var keep_pads := d.site_pads.duplicate()
	var bare := PackedFloat64Array()
	for p0 in range(0, keep_pads.size(), 8):
		if not RegionPageField.is_way(keep_pads, p0):
			bare.append_array(keep_pads.slice(p0, p0 + 8))
	d.site_pads = bare
	d.index_site_pads()
	_ok(_has(d, rec, "way"), "a gate with turf behind it is caught")
	d.site_pads = keep_pads.duplicate()
	for wg: Dictionary in walls:
		if not bool(wg["gate"]) or String(wg["side"]) != "gate":
			continue
		for p1 in range(0, d.site_pads.size(), 8):
			var off := Vector2(d.site_pads[p1], d.site_pads[p1 + 1]).distance_to(wg["pos"])
			if RegionPageField.is_way(d.site_pads, p1) and off > 14.0 and off < 22.0:
				d.site_pads[p1 + 3] += 2.5
	d.index_site_pads()
	_ok(_has(d, rec, "way"), "a stair across the way in is caught")
	d.site_pads = keep_pads
	d.index_site_pads()
	for i in walls.size():
		if String(walls[i]["side"]) == "run" and _whole_ring_there(d, walls[i]):
			var w2: Dictionary = walls[i]
			walls.remove_at(i)
			_ok(_has(d, rec, "wall"), "a missing run is caught")
			walls.insert(i, w2)
			w2["y"] = float(w2["y"]) + 1.5
			_ok(_has(d, rec, "wall"), "a run a metre and a half too high is caught")
			w2["y"] = float(w2["y"]) - 1.5
			break
