extends SceneTree
## Cloud Y (docs/cloud/y/RIDE.md): what a rider meets along the roads of a real country, read from its plan (no world). For each road between
## two towns: every place he can make out from it (PoiBody.found_m, the ground between not asked), in the order he passes them.
##   gap        metres of road from one to the next
##   kin        two of one family one after the other (data/surfacing/place_kin.json)
##   same       two of one kind one after the other
## Run: godot --headless --path game --script res://tests/wild/tools/place_ride.gd -- seeds=1,5,11 [unlike=1200] [show=1]
## `unlike=<metres>` lays the country with the rule on, looking so far round (WildCountry.rules unlike), whatever its number says.

const STEP_M := 20.0
const TURN_OFF_M := 140.0                    # farther off the road than this nobody turns aside for it on a whim


func _initialize() -> void:
	_run.call_deferred()


static func families() -> Dictionary:
	var out := {}
	var f: Dictionary = (WildPlaces.load_json("surfacing/place_kin.json") as Dictionary)["families"]
	for k: String in f:
		for poi: String in f[k]:
			out[poi] = k
	return out


## The places along one road: [{along, off, poi, family}], by where he passes them.
static func along(pts: PackedVector2Array, rows: Array, fam: Dictionary) -> Array:
	var out: Array = []
	for r: Dictionary in rows:
		var p := Vector2((r["pos"] as Vector3).x, (r["pos"] as Vector3).z)
		var best := INF
		var at := 0.0
		var run := 0.0
		for i in range(1, pts.size()):
			var q := Geometry2D.get_closest_point_to_segment(p, pts[i - 1], pts[i])
			if q.distance_to(p) < best:
				best = q.distance_to(p)
				at = run + pts[i - 1].distance_to(q)
			run += pts[i - 1].distance_to(pts[i])
		if best <= TURN_OFF_M:
			out.append({"along": at, "off": best, "poi": String(r["poi"]), "family": String(fam.get(String(r["poi"]), String(r["poi"])))})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["along"]) < float(b["along"]))
	return out


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	PoiBody.warm()
	var fam := families()
	var wp := WildPlaces.new(WildPlaces.whole(WildPlaces.load_json(ValleyPlaces.ACTS_REL)))
	var all := {"m": 0.0, "n": 0, "pairs": 0, "kin": 0, "same": 0, "gaps": []}
	for s: String in String(args.get("seeds", "1,5,11")).split(","):
		var sd := int(s)
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(sd)
		var d := RegionDesign.new()
		d.setup(bel, sd, RegionDesign.make_plan(sd, [], 0, {}), true)
		var t := WildCountry.RegionTerrain.new(d, RegionPlaces.hamlet_places(d.plan["hamlets"] as Array, []))
		var wc := WildCountry.new(wp)
		if args.has("unlike"):
			wc.rules = wc.rules.merged({"unlike": float(args["unlike"])}, true)
		var rows := wc.plan(sd, t, []).filter(func(r: Dictionary) -> bool: return not String(r["poi"]).contains(":"))
		var line := {"m": 0.0, "n": 0, "pairs": 0, "kin": 0, "same": 0}
		for rd: Dictionary in t.roads():
			var pts: PackedVector2Array = rd["points"]
			var on := along(pts, rows, fam)
			for i in range(1, pts.size()):
				line["m"] += pts[i - 1].distance_to(pts[i])
			line["n"] += on.size()
			for i in range(1, on.size()):
				line["pairs"] += 1
				line["kin"] += int(on[i]["family"] == on[i - 1]["family"])
				line["same"] += int(on[i]["poi"] == on[i - 1]["poi"])
				(all["gaps"] as Array).append(float(on[i]["along"]) - float(on[i - 1]["along"]))
			if args.has("show"):
				print("  %s: %s" % [rd["id"], ", ".join(on.map(func(o: Dictionary) -> String: return "%d m %s (%s)" % [roundi(o["along"]), o["poi"], o["family"]]))])
		for k: String in line:
			all[k] += line[k]
		print("RIDE seed %d: %d places in the country, %d along %.1f km of road, %d pairs, %d of one family, %d of one kind" % [sd, rows.size(), line["n"], line["m"] / 1000.0, line["pairs"], line["kin"], line["same"]])
	var g: Array = all["gaps"]
	g.sort()
	print("RIDE all: one place to %.0f m of road; between two: middle %.0f m, longest %.0f m; %d of %d pairs of one family, %d of one kind" % [float(all["m"]) / maxf(float(all["n"]), 1.0),
		g[g.size() / 2] if not g.is_empty() else -1.0, g[-1] if not g.is_empty() else -1.0, all["kin"], all["pairs"], all["same"]])
	quit(0)
