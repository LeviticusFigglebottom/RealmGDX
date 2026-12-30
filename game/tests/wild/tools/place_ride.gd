extends SceneTree
## Cloud Y (docs/cloud/y/RIDE.md): what a rider meets on his way through a real country, read from its plan (no world). A ride goes from the
## town in the middle to each other town along the roads (their pieces joined where they meet), and every place he passes within TURN_OFF_M
## of the road counts, in the order he passes it; the scenic places count for the gaps, each is one of a kind.
##   gap        metres of road from one to the next
##   kin        two of one family one after the other (data/surfacing/place_kin.json)
##   same       two of one kind one after the other
## Run: godot --headless --path game --script res://tests/wild/tools/place_ride.gd -- seeds=1,5,11 [unlike=1200] [show=1] [scenic=1] [gaps=250-400-600]
## `gaps`: the metres from one place to the next along a road, each as likely (road_gaps_m).
## `unlike=<metres>` lays the country with the rule on, looking so far round (WildCountry.rules unlike), whatever its number says.

const STREETS_M := 90.0
const JOIN_M := 18.0                         # ends of two roads this near are one crossing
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
			out.append({"along": at, "off": best, "poi": String(r["poi"]), "family": String(fam.get(String(r["poi"]), "scenic " + String(r["poi"]).trim_prefix("sc:")))})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["along"]) < float(b["along"]))
	return out


## The roads as a net: [crossings, pieces between them [a, b, metres, points]]. A road ends at a town's edge: through its streets the way goes on.
static func net(roads: Array, towns: Array) -> Array:
	var nodes: Array[Vector2] = []
	var node_of := func(p: Vector2) -> int:
		for i in nodes.size():
			if nodes[i].distance_to(p) <= JOIN_M:
				return i
		nodes.append(p)
		return nodes.size() - 1
	var edges: Array = []
	var ends := PackedVector2Array()
	for rd: Dictionary in roads:
		var e: PackedVector2Array = rd["points"]
		ends.append(e[0])
		ends.append(e[e.size() - 1])
	for rd: Dictionary in roads:                     # cut where another road's end lies on it
		var pts: PackedVector2Array = rd["points"]
		var piece := PackedVector2Array([pts[0]])
		for i in range(1, pts.size()):
			piece.append(pts[i])
			var meets := i == pts.size() - 1
			for q in ends:
				meets = meets or (q.distance_to(pts[i]) <= JOIN_M * 0.5 and q.distance_to(pts[0]) > JOIN_M and q.distance_to(pts[pts.size() - 1]) > JOIN_M and q.distance_to(piece[0]) > JOIN_M)
			if meets and piece.size() > 1:
				var m := 0.0
				for k in range(1, piece.size()):
					m += piece[k - 1].distance_to(piece[k])
				edges.append([int(node_of.call(piece[0])), int(node_of.call(piece[piece.size() - 1])), m, piece])
				piece = PackedVector2Array([pts[i]])
	for i in nodes.size():
		for tw: Dictionary in towns + [{"pos": Vector2.ZERO, "radius": 290.0}]:
			var c: Vector2 = tw["pos"]
			if nodes[i].distance_to(c) > 1.0 and nodes[i].distance_to(c) <= float(tw["radius"]) + STREETS_M:
				edges.append([i, int(node_of.call(c)), nodes[i].distance_to(c), PackedVector2Array([nodes[i], c])])
	return [nodes, edges]


## The way from `from` to `to` along the net, as one line of points; empty when they do not hang together.
static func way(p_net: Array, from: Vector2, to: Vector2) -> PackedVector2Array:
	var nodes: Array[Vector2] = p_net[0]
	var edges: Array = p_net[1]
	var a := -1
	var b := -1
	for i in nodes.size():
		if a < 0 or nodes[i].distance_to(from) < nodes[a].distance_to(from):
			a = i
		if b < 0 or nodes[i].distance_to(to) < nodes[b].distance_to(to):
			b = i
	var best := {a: 0.0}
	var by := {}
	var open: Array = [a]
	while not open.is_empty():
		open.sort_custom(func(x: int, y: int) -> bool: return float(best[x]) < float(best[y]))
		var n: int = open.pop_front()
		if n == b:
			break
		for e: Array in edges:
			if int(e[0]) != n and int(e[1]) != n:
				continue
			var o: int = e[1] if int(e[0]) == n else e[0]
			var m := float(best[n]) + float(e[2])
			if not best.has(o) or m < float(best[o]) - 0.01:
				best[o] = m
				by[o] = [n, e]
				if not open.has(o):
					open.append(o)
	var out := PackedVector2Array()
	var n := b
	while by.has(n) and n != a:
		var pts: PackedVector2Array = (by[n][1] as Array)[3]
		var fwd := pts.duplicate()
		if int((by[n][1] as Array)[1]) == n:
			fwd.reverse()
		out.append_array(fwd)
		n = int(by[n][0])
	out.reverse()
	return out if n == a else PackedVector2Array()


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
		if args.has("gaps"):
			wc.rules = wc.rules.merged({"road_gaps_m": Array(String(args["gaps"]).split("-")).map(func(m: String) -> Array: return [m.to_float(), 1.0])}, true)
		var rows := wc.plan(sd, t, [])
		var places := rows.size()
		if args.has("scenic"):                        # (some forty seconds a country)
			wc.add_scenic(sd, t, rows, [])
		var line := {"m": 0.0, "n": 0, "pairs": 0, "kin": 0, "same": 0}
		var rides := 0
		var roads := net(t.roads(), t.towns())
		var hub := Vector2.ZERO                       # (Belorgard, at the middle; its own streets are no part of the ride)
		for tw: Dictionary in t.towns():
			if bool(tw["hub"]):
				hub = tw["pos"]
		for tw: Dictionary in t.towns():
			var pts := way(roads, hub, tw["pos"]) if not bool(tw["hub"]) else PackedVector2Array()
			if pts.is_empty():
				if args.has("show") and not bool(tw["hub"]):
					print("  no way to the town at %s: %d crossings, %d pieces" % [tw["pos"], (roads[0] as Array).size(), (roads[1] as Array).size()])
				continue
			rides += 1
			var on := along(pts, rows, fam)
			var m := 0.0
			for i in range(1, pts.size()):
				m += pts[i - 1].distance_to(pts[i])
			line["m"] += m
			line["n"] += on.size()
			var last := 0.0
			for i in on.size():
				(all["gaps"] as Array).append(float(on[i]["along"]) - last)
				last = float(on[i]["along"])
				if i > 0:
					line["pairs"] += 1
					line["kin"] += int(on[i]["family"] == on[i - 1]["family"])
					line["same"] += int(on[i]["poi"] == on[i - 1]["poi"])
			if args.has("show"):
				print("  ride of %.1f km: %s" % [m / 1000.0, ", ".join(on.map(func(o: Dictionary) -> String: return "%d m %s (%s)" % [roundi(o["along"]), o["poi"], o["family"]]))])
		for k: String in line:
			all[k] += line[k]
		print("RIDE seed %d: %d places and %d scenic ones; %d rides, %.1f km, %d passed, %d pairs, %d of one family, %d of one kind" % [sd, places, rows.size() - places, rides, line["m"] / 1000.0, line["n"], line["pairs"], line["kin"], line["same"]])
	var g: Array = all["gaps"]
	g.sort()
	print("RIDE all: one place to %.0f m of road; between two: middle %.0f m, longest %.0f m; %d of %d pairs of one family, %d of one kind" % [float(all["m"]) / maxf(float(all["n"]), 1.0),
		g[g.size() / 2] if not g.is_empty() else -1.0, g[-1] if not g.is_empty() else -1.0, all["kin"], all["pairs"], all["same"]])
	quit(0)
