class_name WarPlaces
extends RefCounted
## Cloud U: the places war makes in the open country (lead 2026-12-24; docs/cloud/u/WAR_PLACES.md). Pure: rows for ValleyPlaces' plan
## list, of the shape of WildCountry's, from what the Chronicle's realms and hosts do now. Never a place without its cause:
##   border_post   on the road between two towns of different realms, half way: always there, shut and doubled in war
##   war_camp      where a host lies: beside the road it stands on by night, or before its own town while it musters
##   siege_lines   before the gate of a besieged town, on its busiest road
##   battlefield   where two hosts met in the last FRESH_DAYS days (the card and the body of the old kind, its dead not yet buried)
## At most MAX rows; none nearer another than SPACE_M, nor on Belorgard's own page (ValleySiege and the valley's war have that).
##
## w: {day, basin: Rect2, towns: {sid: {pos: Vector2, radius, name, owner}}, realms: {id: {name, enemies: [id]}},
##     hosts: [{id, realm, troops, road, s, still}], sieges: [{sid, realm, men, day}], battles: [{id, pos: Vector2, day, year, a, b, dead}]}
## roads: RoadLife's records {id: {pts, cum, len, ...}}; net: RoadRoutes.graph

const SOURCE := "war"
const FRESH_DAYS := 60
const MAX := 8
const SPACE_M := 60.0
const OFF_ROAD_M := 16.0            # a camp lies this far beside its road
const POST_OFF_M := 5.0
const LINES_OUT_M := 45.0           # the besiegers' lines, past the town's edge
const TOWN_CLEAR_M := 60.0


## `fit`: Callable(Vector2) -> bool, may a place stand there (dry, off the road, not steep).
static func plan(w: Dictionary, net: Dictionary, roads: Dictionary, fit: Callable) -> Array:
	var out: Array = []
	for r: Dictionary in _sieges(w, net, roads) + _camps(w, roads) + _battles(w) + _borders(w, net, roads):
		if out.size() >= MAX:
			break
		var at := _settle(r, w, out, fit)
		if at == Vector2.INF:
			continue
		r["pos"] = Vector3(at.x, 0.0, at.y)
		r.erase("beside")
		out.append(r)
	return out


static func _row(poi: String, key: String, at: Vector2, beside: Array, site: Dictionary, road := "") -> Dictionary:
	return {"id": "war:%s:%s" % [poi, key], "poi": poi, "pos": at, "anchor": false, "source": SOURCE, "how": "war", "site": site, "beside": beside, "road": road}


## The first of a few spots by the place it belongs to that takes it; INF when none does.
static func _settle(r: Dictionary, w: Dictionary, have: Array, fit: Callable) -> Vector2:
	for at: Vector2 in [r["pos"]] + (r["beside"] as Array):
		if (w.get("basin", Rect2()) as Rect2).has_point(at):
			continue
		var ok := true
		for h: Dictionary in have:
			ok = ok and Vector2((h["pos"] as Vector3).x, (h["pos"] as Vector3).z).distance_to(at) >= SPACE_M
		if r["poi"] != "siege_lines":
			for sid: int in w["towns"]:
				var t: Dictionary = w["towns"][sid]
				ok = ok and (t["pos"] as Vector2).distance_to(at) >= float(t["radius"]) + (TOWN_CLEAR_M if r["poi"] != "war_camp" else 20.0)
		if ok and bool(fit.call(at)):
			return at
	return Vector2.INF


## Spots at either side of road `r` round metre `s`: `off` from its middle, then a little further along and out.
static func _by_road(r: Dictionary, s: float, off: float) -> Array:
	var out: Array = []
	for ds: float in [0.0, 14.0, -14.0, 30.0, -30.0, 55.0, -55.0]:
		var q := _point(r, clampf(s + ds, 0.0, float(r["len"])))
		var right := Vector2(-(q[1] as Vector2).y, (q[1] as Vector2).x)
		for k: float in [1.0, -1.0, 1.7, -1.7]:
			out.append((q[0] as Vector2) + right * off * k)
	return out


static func _point(r: Dictionary, s: float) -> Array:
	var pts: PackedVector2Array = r["pts"]
	var at := 0.0
	for i in range(1, pts.size()):
		var l := pts[i].distance_to(pts[i - 1])
		if at + l >= s or i == pts.size() - 1:
			var d := (pts[i] - pts[i - 1]) / maxf(l, 0.001)
			return [pts[i - 1] + d * clampf(s - at, 0.0, l), d]
		at += l
	return [pts[0], Vector2.RIGHT]


static func _at_war(w: Dictionary, a: int, b: int) -> bool:
	return b in (((w["realms"] as Dictionary).get(a, {}) as Dictionary).get("enemies", []) as Array)


static func _name(w: Dictionary, realm: int) -> String:
	return String(((w["realms"] as Dictionary).get(realm, {}) as Dictionary).get("name", "a realm nobody names"))


static func _sieges(w: Dictionary, net: Dictionary, roads: Dictionary) -> Array:
	var out: Array = []
	for s: Dictionary in w.get("sieges", []):
		var t: Dictionary = (w["towns"] as Dictionary).get(int(s["sid"]), {})
		var node := String((net.get("sids", {}) as Dictionary).get(int(s["sid"]), ""))
		if t.is_empty() or node == "":
			continue
		var spots: Array = []
		for e: Dictionary in net["ways"][node]:           # each road out of the town, the longest way first
			var r: Dictionary = roads[e["road"]]
			var out_m := float(t["radius"]) + LINES_OUT_M
			spots.append_array(_by_road(r, out_m if bool(e["fwd"]) else float(r["len"]) - out_m, OFF_ROAD_M))
		if spots.is_empty():
			continue
		out.append(_row("siege_lines", str(s["sid"]), spots[0], spots.slice(1), {"kind": "war", "realm": int(s["realm"]), "town": int(s["sid"]), "men": int(s["men"]), "war": true,
			"story": "%d men of %s lie before %s, and nothing goes in or out but by night. They have been here %s." % [int(s["men"]), _name(w, int(s["realm"])), String(t["name"]), _days(int(w["day"]) - int(s["day"]))]}))
	return out


static func _camps(w: Dictionary, roads: Dictionary) -> Array:
	var out: Array = []
	var held := {}
	for s: Dictionary in w.get("sieges", []):
		held[int(s.get("host", 0))] = true                 # those who lie in the lines have no other camp
	for h: Dictionary in w.get("hosts", []):
		if not bool(h.get("still", false)) or held.has(int(h["id"])) or not roads.has(String(h["road"])):
			continue
		var spots := _by_road(roads[h["road"]], float(h["s"]), OFF_ROAD_M)
		out.append(_row("war_camp", str(h["id"]), spots[0], spots.slice(1), {"kind": "war", "realm": int(h["realm"]), "host": int(h["id"]), "men": int(h["troops"]), "war": true,
			"story": "The host of %s, %d men by their own count, on its way from %s to %s." % [_name(w, int(h["realm"])), int(h["troops"]), String(h.get("from", "home")), String(h.get("to", "the war"))]},
			String(h["road"])))
	return out


static func _battles(w: Dictionary) -> Array:
	var out: Array = []
	for b: Dictionary in w.get("battles", []):
		var ago := int(w["day"]) - int(b["day"])
		if ago < 0 or ago > FRESH_DAYS:
			continue
		var at: Vector2 = b["pos"]
		var spots: Array = []
		for r: float in [18.0, 36.0, 60.0]:
			for k in 8:
				spots.append(at + Vector2.from_angle(TAU * k / 8.0) * r)
		var row := _row("battlefield", str(b["id"]), at, spots, {"kind": "battlefield", "year": int(b["year"]), "realm": int(b["a"]), "fresh": true,
			"source": {"dead": int(b["dead"]), "sides": [int(b["a"]), int(b["b"])]}, "story": "It was %s." % _ago(ago)})
		out.append(row)
	return out


## Between every two towns that lie next to each other by road, no third between, and answer to different realms.
static func _borders(w: Dictionary, net: Dictionary, roads: Dictionary) -> Array:
	var out: Array = []
	var sids: Array = (net.get("sids", {}) as Dictionary).keys()
	sids.sort()
	var nodes := {}
	for sid: int in sids:
		nodes[net["sids"][sid]] = sid
	for i in sids.size():
		for j in range(i + 1, sids.size()):
			var a := int(sids[i])
			var b := int(sids[j])
			var ta: Dictionary = (w["towns"] as Dictionary).get(a, {})
			var tb: Dictionary = (w["towns"] as Dictionary).get(b, {})
			if ta.is_empty() or tb.is_empty() or int(ta["owner"]) == int(tb["owner"]) or int(ta["owner"]) == 0 or int(tb["owner"]) == 0:
				continue
			var way := RoadRoutes.way(net, net["sids"][a], net["sids"][b])
			if way.is_empty() or _through_town(net, way, nodes, a, b):
				continue
			var half := RoadRoutes.length(way) * 0.5
			for leg: Dictionary in way:
				if half <= float(leg["from_m"]) + float(leg["len"]):
					var s := half - float(leg["from_m"])
					if not bool(leg["fwd"]):
						s = float(leg["len"]) - s
					var war := _at_war(w, int(ta["owner"]), int(tb["owner"]))
					var spots := _by_road(roads[leg["road"]], s, POST_OFF_M)
					out.append(_row("border_post", "%d-%d" % [a, b], spots[0], spots.slice(1), {"kind": "war", "realm": int(ta["owner"]), "other": int(tb["owner"]), "war": war,
						"story": ("This side is %s, that side %s, and the two are at war: the bar is down, the guard is doubled, and every load is turned out." if war
							else "This side is %s, that side %s. They are at peace, and the bar goes up for anybody who gives a name.") % [_name(w, int(ta["owner"])), _name(w, int(tb["owner"]))]}, String(leg["road"])))
					break
	return out


static func _through_town(net: Dictionary, way: Array, nodes: Dictionary, a: int, b: int) -> bool:
	var at := String(net["sids"][a])
	for leg: Dictionary in way:
		for e: Dictionary in net["ways"][at]:
			if e["road"] == leg["road"]:
				at = String(e["to"])
				break
		if nodes.has(at) and int(nodes[at]) != b:
			return true
	return false


static func _days(n: int) -> String:
	return "since today" if n <= 0 else ("a day" if n == 1 else "%d days" % n)


static func _ago(n: int) -> String:
	return "today" if n <= 0 else ("yesterday" if n == 1 else "%d days ago" % n)


# ------------------------------------------------------------------ the living world

const ACTS_REL := "surfacing/war_places.json"
const AT_TOWN_VOX := 40.0 * 16.0      # a host this near a town's own place in the Chronicle lies at that town


## The war's places of the walked country today; [] while the country is shut. `t`: WildCountry.RegionTerrain of its design.
static func of_world(lv: Node, t: Object, basin: Rect2) -> Array:
	var vl := ValleyLife.of(lv)
	var rl := vl.provider("roadlife") as RoadLife if vl != null else null
	var s: Object = lv.get(&"session")
	var ch: Object = s.get(&"chronicle") if s != null else null
	if rl == null or ch == null:
		return []
	var roads := rl.roads(lv)
	var net := rl.net()
	if net.is_empty():
		return []
	var w := read(ch, net, rl.plan_of(lv), basin)
	return plan(w, net, roads, func(p: Vector2) -> bool:
		return bool(t.call(&"playable").has_point(p)) and float(t.call(&"road_edge", p.x, p.y)) > 1.5 and float(t.call(&"river_edge", p.x, p.y)) > 6.0 and bool(t.call(&"building_clear", p.x, p.y)) and _even(t, p))


static func _even(t: Object, p: Vector2) -> bool:
	var lo := INF
	var hi := -INF
	for q: Vector2 in [Vector2.ZERO, Vector2(6, 0), Vector2(-6, 0), Vector2(0, 6), Vector2(0, -6)]:
		var y := float(t.call(&"height", p.x + q.x, p.y + q.y))
		lo = minf(lo, y)
		hi = maxf(hi, y)
	return hi - lo < 2.5


## `w` of plan() out of the Chronicle.
static func read(ch: Object, net: Dictionary, country: Dictionary, basin: Rect2) -> Dictionary:
	var day := int(ch.call(&"get_tick")) / 1440
	var w := {"day": day, "basin": basin, "towns": {}, "realms": {}, "hosts": [], "sieges": [], "battles": []}
	for r: Dictionary in ch.call(&"get_realms"):
		w["realms"][int(r["id"])] = {"name": String(r.get("name", "")), "enemies": Array(r.get("enemies", PackedInt64Array())).map(func(x: Variant) -> int: return int(x))}
	var vox := {}
	var names := {}
	var hosts := {}
	for p: Dictionary in ch.call(&"get_parties"):
		if String(p.get("kind", "")) == "army":
			hosts[int(p["id"])] = p
	var at := {}
	for h: Dictionary in country.get("hamlets", []):
		at[int(h.get("settlement_id", 0))] = h
	for st: Dictionary in ch.call(&"get_settlements"):
		var sid := int(st["id"])
		vox[sid] = Vector2(float(st["x"]), float(st["z"]))
		names[sid] = String(st["name"])
		if not at.has(sid) or sid == 0:
			continue
		w["towns"][sid] = {"pos": at[sid]["pos"], "radius": float(at[sid].get("radius_m", 50.0)), "name": String(st["name"]), "owner": int(st["owner"])}
		if bool(st.get("besieged", false)):
			var h: Dictionary = hosts.get(int(st["besieger"]), {})
			w["sieges"].append({"sid": sid, "host": int(st["besieger"]), "realm": int(h.get("owner", 0)), "men": int(h.get("troops", 0)), "day": day})
	var ids: Array = hosts.keys()
	ids.sort()
	for id: int in ids:
		var p: Dictionary = hosts[id]
		var here := Vector2(float(p["x"]), float(p["z"]))
		for sid: int in w["towns"]:
			if here.distance_to(vox[sid]) > AT_TOWN_VOX or not (net["sids"] as Dictionary).has(sid):
				continue
			var e: Dictionary = (net["ways"][net["sids"][sid]] as Array)[0]
			var out_m := float(w["towns"][sid]["radius"]) + 45.0
			w["hosts"].append({"id": id, "realm": int(p["owner"]), "troops": int(p["troops"]), "road": e["road"], "s": out_m if bool(e["fwd"]) else float(e["len"]) - out_m, "still": true,
				"from": String(names.get(int(p.get("home", 0)), "home")), "to": String(names.get(int(p.get("goal", 0)), "the war"))})
			break
	var when := {}
	for e: Dictionary in ch.call(&"get_poi_events"):
		when[int(e["event_id"])] = int(e["tick"]) / 1440
	for b: Dictionary in ch.call(&"get_sites", "battlefield"):
		var src: Dictionary = b.get("source", {})
		var near := int(b.get("near", 0))
		if not when.has(int(src.get("battle", 0))) or not (w["towns"] as Dictionary).has(near):
			continue
		var sides: Array = src.get("sides", [])
		w["battles"].append({"id": int(b["id"]), "pos": (w["towns"][near]["pos"] as Vector2) + (Vector2(float(b["x"]), float(b["z"])) - (vox[near] as Vector2)) / RoadRoutes.VOX_PER_M,
			"day": when[int(src["battle"])], "year": int(b.get("year", 0)), "a": int(sides[0]) if not sides.is_empty() else 0, "b": int(sides[1]) if sides.size() > 1 else 0, "dead": int(src.get("dead", 0))})
	return w
