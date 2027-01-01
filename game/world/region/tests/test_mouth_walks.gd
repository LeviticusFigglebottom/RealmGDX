extends SceneTree
## The walk from the road to every dungeon's mouth has no wall across it and no fall in it (country number 5).
##   MW1  over the countries of `--seeds` journeys no step of more than half a metre within half a metre of the way, pads and all
##   MP1  planted: the walk ends at the mouth itself, within the level ground, as before, and walls are found
## godot --headless --path game --script res://world/region/tests/test_mouth_walks.gd [-- --seeds=6]

const JC := preload("res://world/settlement/tools/journey_country.gd")
const MOST := 0.5


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var seeds := 6
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seeds = a.get_slice("=", 1).to_int()
	var bad: Array = []
	var was: Array = []
	var n := 0
	for s in range(1, seeds + 1):
		RegionSites.planted_gate_within = false
		var d := JC.lay(s, "old_empire", 5)
		n += d.entrances.size()
		bad.append_array(walls(d, s))
		if s <= 2:
			RegionSites.planted_gate_within = true
			was.append_array(walls(JC.lay(s, "old_empire", 5), s))
			RegionSites.planted_gate_within = false
	print("  [%s] MW1 %d mouths of %d countries, a step over %.1f m on the way in: %d %s" % ["PASS" if bad.is_empty() and n > 20 else "FAIL", n, seeds, MOST, bad.size(), bad])
	print("  [%s] MP1 planted: the walk ends at the mouth, and %d have one %s" % ["PASS" if not was.is_empty() else "FAIL", was.size(), was.slice(0, 4)])
	var red := int(not bad.is_empty() or n <= 20) + int(was.is_empty())
	print("SUMMARY: %d PASS, %d FAIL" % [2 - red, red])
	quit(red)


static func walls(d: RegionDesign, s: int) -> Array:
	var out: Array = []
	var site := {}
	for t: Dictionary in d.sites:
		site[String(t["id"])] = t
	for e: Dictionary in d.entrances:
		var st: Dictionary = site.get(String(e["id"]), {})
		if st.is_empty():
			continue
		var gate: Vector2 = st["gate"]
		var m: Vector2 = e["mouth"]
		var way: Array[Vector2] = []
		for kc: Vector3 in st["keep_clear"]:
			var q := Vector2(kc.x, kc.y)
			if q.distance_to(gate) > 0.05 and q.distance_to(m) > 0.05:
				way.append(q)
		way.append(gate)
		way.append(m)
		var w := worst(d, way)
		if w.x > MOST:
			out.append("seed %d %s (%.0f, %.0f): %.2f m, %.1f m before it" % [s, e["piece"], (e["pos"] as Vector2).x, (e["pos"] as Vector2).y, w.x, w.y])
	return out


## The greatest change of the ground within half a metre along `way`, and how far before its end.
static func worst(d: RegionDesign, way: Array[Vector2]) -> Vector2:
	var ps: Array[Vector2] = []
	for i in way.size() - 1:
		var k := maxi(ceili(way[i].distance_to(way[i + 1]) / 0.25), 1)
		for q in k:
			ps.append(way[i].lerp(way[i + 1], float(q) / float(k)))
	ps.append(way[-1])
	var hs: Array[float] = []
	for p in ps:
		hs.append(d.pads_height(p.x, p.y, d.sample_height(p.x, p.y)))
	var most := Vector2.ZERO
	for i in range(2, ps.size()):
		if absf(hs[i] - hs[i - 2]) > most.x:
			most = Vector2(absf(hs[i] - hs[i - 2]), ps[i].distance_to(way[-1]))
	return most
