extends SceneTree
## The burial plain's places (region_necropolis.gd): every plain large enough has its way, from its edge to the great stela, in
## short steps, dry, not steep and off the roads; nothing stands in the way, nor two things in one place; rows, barrows, tombs and
## stones lie within the plain and on ground that bears them; the same seed gives the same places.
##   godot --headless --path game --script res://world/region/tests/test_region_necropolis.gd -- [seeds=1,7] [map=/abs/folder]

const Necropolis := preload("res://world/region/region_necropolis.gd")
const Poi := preload("res://world/pois/setpieces/poi_setpiece_plan.gd")

## The land of the biome tour's dark group (tools/biome_tour.gd), where the pictures are taken.
const LAND := {"biomes.enabled": ["temperate_meadow", "deepwood", "witchwood", "fen", "highland_moor", "pine_upland", "necropolis_plain", "blighted_land"],
	"biomes.target_count": 7, "biomes.climate_fidelity": 0.0, "biomes.overlay_rate": 4.0, "biomes.weights": {"blighted_land": 10.0}}

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


## Everything of a field that stands on the ground, as [name, centre, radius].
static func things(f: Dictionary) -> Array:
	var out: Array = [["stela", f["stela"]["pos"], 1.2]]
	for b: Dictionary in f["barrows"]:
		out.append(["barrow", b["pos"], b["r"]])
	for t: Dictionary in f["tombs"]:
		out.append(["tomb", t["pos"], 3.6])
	for s: Dictionary in f["stones"]:
		out.append(["stone", s["pos"], 1.2])
	for r: Dictionary in f["rows"]:
		for k in int(r["n"]):
			out.append(["grave", (r["pos"] as Vector2) + (r["dir"] as Vector2) * float(r["length"]) * ((float(k) + 0.5) / float(r["n"]) - 0.5), 0.6])
	return out


## What stands in the way or in something else's place ("" when nothing does).
static func in_way(f: Dictionary) -> String:
	var all := things(f)
	for t: Array in all:
		if String(t[0]) != "stela" and Necropolis.way_m(f, t[1]) < float(t[2]) + 0.3:
			return "a %s %.1f m from the way" % [t[0], Necropolis.way_m(f, t[1])]
	for i in all.size():
		for j in range(i + 1, all.size()):
			if (all[i][1] as Vector2).distance_to(all[j][1]) < float(all[i][2]) + float(all[j][2]) + 0.2:
				return "a %s in a %s at %s" % [all[i][0], all[j][0], all[i][1]]
	return ""


func _run() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var found := 0
	for sv: String in String(args.get("seeds", "1")).split(","):
		var seed_v := int(sv)
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(seed_v)
		var d := RegionDesign.new()
		d.setup(bel, seed_v, RegionDesign.make_plan(seed_v, [], 0, LAND))
		var t0 := Time.get_ticks_usec()
		Necropolis.plan_into(d)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		var again := var_to_str(d.necropolis)
		Necropolis.plan_into(d)
		_ok(again == var_to_str(d.necropolis), "seed %d: the same twice (%d fields, %.0f ms)" % [seed_v, d.necropolis.size(), ms])
		found += d.necropolis.size()
		var segs := Poi._road_segments(d)
		for f in d.necropolis:
			var pts: PackedVector2Array = f["way"]["pts"]
			var most := 0.0
			var steep := 0.0
			var wet := 0
			var road := INF
			for i in range(1, pts.size()):
				most = maxf(most, pts[i].distance_to(pts[i - 1]))
				steep = maxf(steep, absf(d.sample_height(pts[i].x, pts[i].y) - d.sample_height(pts[i - 1].x, pts[i - 1].y)) / maxf(pts[i].distance_to(pts[i - 1]), 0.1))
				wet += 1 if Poi.wet(d, pts[i].x, pts[i].y) else 0
				road = minf(road, Poi._road_dist(segs, pts[i]))
			var long := float(pts.size() - 1) * most
			_ok(long > 100.0 and most <= 8.0 and wet == 0 and steep < 0.36, "seed %d: a way of %.0f m from %s to the stela at %s, steps of %.1f m, steepest %.2f, dry" % [seed_v, long, pts[0], f["stela"]["pos"], most, steep])
			var spare := {}
			for t: Array in things(f):
				spare[t[0]] = int(spare.get(t[0], 0)) + 1
			_ok(in_way(f) == "", "seed %d: nothing in the way, nothing in another's place %s %s" % [seed_v, spare, in_way(f)])
			_ok(int(spare.get("grave", 0)) >= 24 and int(spare.get("barrow", 0)) >= 3 and int(spare.get("tomb", 0)) >= 1, "seed %d: a burial plain, not three stones" % seed_v)
			var off := 0
			var bi := d.biome_ids.find(Necropolis.BIOME)
			for t2: Array in things(f):
				off += 1 if d.biome_weights((t2[1] as Vector2).x, (t2[1] as Vector2).y)[bi] < 0.3 or Poi.wet(d, (t2[1] as Vector2).x, (t2[1] as Vector2).y) else 0
			_ok(off == 0, "seed %d: all of it on the plain and dry (%d not)" % [seed_v, off])
			_ok(d.necropolis_in(Rect2(pts[0], Vector2.ONE)).has(f) and not d.necropolis_in(Rect2(9000, 9000, 1, 1)).has(f), "seed %d: asked by rectangle" % seed_v)
			var worse := f.duplicate(true)
			(worse["barrows"] as Array).append({"pos": pts[pts.size() / 2], "r": 5.0, "h": 2.0})
			_ok(in_way(worse) != "", "seed %d: planted, a barrow in the way is caught" % seed_v)
			if args.has("map"):
				_map(d, f, "%s/necropolis_%d_%d.png" % [args["map"], seed_v, d.necropolis.find(f)])
	_ok(found > 0, "at least one plain in the seeds looked at")
	print("SUMMARY %s" % ["PASS" if fails == 0 else "%d FAILED" % fails])
	quit(0 if fails == 0 else 1)


## A plan of the field, four pixels a metre: shaded ground, the way, rows, barrows, tombs (red), stones (white).
func _map(d: RegionDesign, f: Dictionary, path: String) -> void:
	var b: Rect2 = f["box"]
	var k := 3.0
	var im := Image.create(int(b.size.x * k), int(b.size.y * k), false, Image.FORMAT_RGB8)
	for j in im.get_height():
		for i in im.get_width():
			var p := b.position + Vector2(i, j) / k
			var g := d.sample_height(p.x + 1.0, p.y + 1.0) - d.sample_height(p.x - 1.0, p.y - 1.0)
			var w := Necropolis.way_m(f, p)
			im.set_pixel(i, j, Color(0.8, 0.77, 0.68) if w < 0.0 else Color(0.36, 0.42, 0.3) * clampf(1.0 + g * 0.9, 0.4, 1.8))
	for t: Array in things(f):
		var c: Vector2 = (t[1] as Vector2 - b.position) * k
		var r := float(t[2]) * k
		var col: Color = {"stela": Color.WHITE, "stone": Color.WHITE, "tomb": Color(0.75, 0.25, 0.2), "barrow": Color(0.25, 0.5, 0.2), "grave": Color(0.1, 0.1, 0.12)}[t[0]]
		for y in range(int(c.y - r), int(c.y + r) + 1):
			for x in range(int(c.x - r), int(c.x + r) + 1):
				if Vector2(x, y).distance_to(c) <= r and x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height():
					im.set_pixel(x, y, col)
	im.save_png(path)
