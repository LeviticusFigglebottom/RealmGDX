extends SceneTree
## The second mouths of dungeons (region/second_mouths.gd), in countries as journeys begin them.
##   SM1 number 5: a hole or a shaft by what lies below, one at most, for three in four who want a hole and half who want a shaft; number 3 has none
##   SM2 each stands on level, dry, free ground off the roads, in no town, and nothing planned later lies over its ground
##   SM3 the same at every start
##   P1  planted: a house set over one, and one set in a road, are named
const JC := preload("res://world/settlement/tools/journey_country.gd")
const SM := preload("res://world/region/second_mouths.gd")
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, more := "") -> void:
	fails += int(not good)
	print("%s %s %s%s" % ["PASS" if good else "FAIL", id, what, "  [%s]" % more if more != "" else ""])


static func faults(d: RegionDesign) -> Array:
	var out: Array = []
	for row: Dictionary in d.second_mouths:
		var site := SM.site_of(d, "entrance_%s" % row["site"])
		var p: Vector2 = row["pos"]
		var why := SM.why_not(d, SM.near_of(d, site["gate"], String(row["site"])), site, String(row["kind"]), p)
		if why != "":
			out.append("%s %s at %s: %s" % [row["site"], row["kind"], p, why])
		if absf(d.sample_height(p.x, p.y) - float(row["y"])) > 0.3:
			out.append("%s: the ground lies at %.2f, its row says %.2f" % [row["site"], d.sample_height(p.x, p.y), row["y"]])
		for st: Dictionary in d.sites:
			if String(st["id"]) != "second_%s" % row["site"] and (st.get("keep_rects", []) as Array).any(func(r: Rect2) -> bool: return r.intersects(row["keep_rects"][0])):
				out.append("%s: %s lies over its ground" % [row["site"], st["id"]])
	return out


func _run() -> void:
	var want := {"hole": 0, "shaft": 0}
	var wrong := 0
	var got := {"hole": 0, "shaft": 0}
	var bad: Array = []
	var twice := 0
	var last: RegionDesign = null
	for a: Array in [[1, "old_empire"], [2, "frontier_colonies"], [1, "dark_age"]]:
		var d := JC.lay(a[0], a[1], RegionSwitch.TOWNED)
		var below := {}
		for e: Dictionary in d.entrances:
			below[String(e["plan_site"])] = String(SM.BELOW.get(String(e.get("below", "")), ""))
			if below[String(e["plan_site"])] != "":
				want[below[String(e["plan_site"])]] += 1
		var had := {}
		for row: Dictionary in d.second_mouths:
			got[row["kind"]] += 1
			wrong += int(String(below.get(row["site"], "")) != String(row["kind"]))
			twice += int(had.has(row["site"]))
			had[row["site"]] = true
		for f: String in faults(d):
			bad.append("%s:%d %s" % [a[1], a[0], f])
		last = d
	var three := JC.lay(1, "old_empire", RegionSwitch.GROUNDED)
	_ok("SM1", want["hole"] > 0 and want["shaft"] > 0 and got["hole"] * 4 >= want["hole"] * 3 and got["shaft"] * 2 >= want["shaft"] and twice == 0 and wrong == 0 and three.second_mouths.is_empty() \
			and not three.sites.any(func(s: Dictionary) -> bool: return String(s["kind"]) == "second_mouth"),
		"number 5 lets him out elsewhere by what lies below, number 3 never", "wanted %s, found %s, of the wrong kind %d" % [want, got, wrong])
	_ok("SM2", bad.is_empty(), "each on level, dry, free ground", "; ".join(PackedStringArray(bad.slice(0, 12))))
	var again := JC.lay(1, "dark_age", RegionSwitch.TOWNED)
	_ok("SM3", var_to_str(again.second_mouths) == var_to_str(last.second_mouths), "the same at every start")
	if last.second_mouths.is_empty():
		_ok("P1", false, "nothing to plant on")
	else:
		var at: Vector2 = last.second_mouths[0]["pos"]
		var was := faults(last).size()
		last.sites.append({"id": "planted", "kind": "poi", "pos": at, "half": Vector2(3, 3), "keep_rects": [Rect2(at - Vector2(3, 3), Vector2(6, 6))], "keep_clear": []})
		var house := faults(last).size()
		last.sites.pop_back()
		last.second_mouths[0]["pos"] = (last.plan["roads"][0]["points"] as PackedVector2Array)[1]
		_ok("P1", house > was and faults(last).size() > was, "planted: a house over one, and one set in a road, are named")
	print("test_second_mouths: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(int(fails > 0))
