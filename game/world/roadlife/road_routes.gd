class_name RoadRoutes
extends RefCounted
## Cloud U, the country's roads (ledger V26, P29; docs/cloud/u/TRAFFIC.md "Between the towns"): the Chronicle's own caravans and
## hosts on the way they really go. Pure.
##
##   graph(roads, plan)   the walked world's roads as a net: {at: {node: Vector2}, ways: {node: [{road, to, len, fwd}]}, sids:
##                        {settlement id: node}, gates: [the nodes at the country's edge]}
##   way(g, a, b)         the shortest way from node to node: [{road, fwd, from_m, len}]; [] when no road joins them
##   route(g, cp, vox)    the way of one Chronicle party and how far along it is (metres): between two towns of this country by the
##                        share of its road it has behind it in the Chronicle; to or from a place outside by the gate that lies in
##                        that direction, at its true distance from the town (16 voxels a metre). {} when it is not on these roads
##   on_roads(rt, rec)    the party record on every road of its way (RoadParties draws it on the one it walks now), so that it
##                        goes on over a crossroads and does not end there

const VOX_PER_M := 16.0
## A gate serves a far place when it lies at least this much in its direction (the cosine).
const GATE_DOT_MIN := 0.2


static func graph(roads: Dictionary, plan: Dictionary) -> Dictionary:
	var g := {"at": {}, "ways": {}, "sids": {}, "gates": []}
	for nd: Dictionary in plan.get("nodes", []):
		if String(nd.get("id", "")).begins_with("edge_"):
			(g.gates as Array).append(String(nd["id"]))
	for rd: Dictionary in plan.get("roads", []):
		var id := String(rd.get("id", ""))
		if not roads.has(id):
			continue
		var r: Dictionary = roads[id]
		var pts: PackedVector2Array = r["pts"]
		var a := String(rd.get("from", ""))
		var b := String(rd.get("to", ""))
		if a == "" or b == "" or a == b:
			continue
		for e: Array in [[a, b, true], [b, a, false]]:
			if not (g.ways as Dictionary).has(e[0]):
				g.ways[e[0]] = []
			(g.ways[e[0]] as Array).append({"road": id, "to": e[1], "len": float(r["len"]), "fwd": e[2]})
		g.at[a] = pts[0]
		g.at[b] = pts[pts.size() - 1]
	for h: Dictionary in plan.get("hamlets", []):
		var sid := int(h.get("settlement_id", 0))
		var node := String(h.get("node", h.get("id", "")))
		if sid != 0 and not h.has("of") and (g.ways as Dictionary).has(node):      # (a village's hamlets bear its number: the way to it ends in the village)
			g.sids[sid] = node
	return g


static func way(g: Dictionary, a: String, b: String) -> Array:
	var ways: Dictionary = g.ways
	if a == b or not ways.has(a) or not ways.has(b):
		return []
	var dist := {a: 0.0}
	var back := {}
	var done := {}
	while true:
		var at := ""
		var ids: Array = dist.keys()
		ids.sort()
		for id: String in ids:
			if not done.has(id) and (at == "" or float(dist[id]) < float(dist[at])):
				at = id
		if at == "":
			return []
		if at == b:
			break
		done[at] = true
		for e: Dictionary in ways[at]:
			var d := float(dist[at]) + float(e.len)
			if d < float(dist.get(e.to, INF)):
				dist[e.to] = d
				back[e.to] = [at, e]
	var legs: Array = []
	var n := b
	while n != a:
		legs.push_front((back[n] as Array)[1])
		n = String((back[n] as Array)[0])
	var out: Array = []
	var m := 0.0
	for e: Dictionary in legs:
		out.append({"road": e.road, "fwd": e.fwd, "from_m": m, "len": e.len})
		m += float(e.len)
	return out


static func length(w: Array) -> float:
	return float((w[-1] as Dictionary).from_m) + float((w[-1] as Dictionary).len) if not w.is_empty() else 0.0


## `cp` {origin | home, destination | goal, x, z}; `vox` settlement id -> its place in the Chronicle (voxels).
static func route(g: Dictionary, cp: Dictionary, vox: Dictionary) -> Dictionary:
	var a := int(cp.get("origin", cp.get("home", 0)))
	var b := int(cp.get("destination", cp.get("goal", 0)))
	if a == b or not vox.has(a) or not vox.has(b):
		return {}
	var va: Vector2 = vox[a]
	var vb: Vector2 = vox[b]
	var here := Vector2(float(cp.get("x", 0)), float(cp.get("z", 0)))
	var ina := (g.sids as Dictionary).has(a)
	var inb := (g.sids as Dictionary).has(b)
	if ina and inb:
		var w := way(g, String(g.sids[a]), String(g.sids[b]))
		if w.is_empty():
			return {}
		var da := here.distance_to(va)
		var db := here.distance_to(vb)
		return {"way": w, "m": length(w) * da / maxf(da + db, 1.0)}
	if not ina and not inb:
		return {}                                    # it only passes: which roads it would take is not known here
	var node := String(g.sids[a if ina else b])
	var gate := gate_toward(g, node, (vb - va) if ina else (va - vb))
	if gate == "":
		return {}
	var w := way(g, node, gate) if ina else way(g, gate, node)
	var off := here.distance_to(va if ina else vb) / VOX_PER_M
	var L := length(w)
	if w.is_empty() or off > L:
		return {}
	return {"way": w, "m": off if ina else L - off}


## The gate of the country that lies furthest in direction `dir` seen from `node`; "" when none does.
static func gate_toward(g: Dictionary, node: String, dir: Vector2) -> String:
	var best := ""
	var score := GATE_DOT_MIN
	for id: String in g.gates:
		if not (g.at as Dictionary).has(id) or not (g.at as Dictionary).has(node) or id == node:
			continue
		var dot := ((g.at[id] as Vector2) - (g.at[node] as Vector2)).normalized().dot(dir.normalized())
		if dot > score:
			score = dot
			best = id
	return best


## The record on each road of the way. `s_at` may lie before the road's beginning or past its end: there it is not drawn yet, or no more.
static func on_roads(rt: Dictionary, rec: Dictionary) -> Array:
	var out: Array = []
	var m := float(rt.m)
	var L := length(rt.way)
	for leg: Dictionary in rt.way:
		var r := rec.duplicate()
		var on := m - float(leg.from_m)
		r["road"] = String(leg.road)
		r["s_at"] = on if bool(leg.fwd) else float(leg.len) - on
		r["heading"] = 1.0 if bool(leg.fwd) else -1.0
		r["whole"] = true                            # the road's whole length is its to walk, crossroads and all
		r["ends_m"] = [float(leg.from_m), L]         # where this road begins on its way, and the way's length
		out.append(r)
	return out
