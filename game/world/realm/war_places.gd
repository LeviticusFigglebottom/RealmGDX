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
##     hosts: [{id, realm, troops, road, s, still}], sieges: [{sid, host, realm, men, progress}], battles: [{id, pos: Vector2, day, year, a, b, dead}]}
## roads: RoadLife's records {id: {pts, cum, len, ...}}; net: RoadRoutes.graph

const SOURCE := "war"
const FRESH_DAYS := 60
const MAX := 8
const SPACE_M := 60.0
const OFF_ROAD_M := 8.0             # a camp's front lies this far from the middle of its road, the camp behind it
const POST_OFF_M := 5.0
const LINES_OFF_M := 20.0           # the lines lie across, their end clear of the road: half their width and the road's
const LINES_OUT_M := 45.0           # the besiegers' lines, past the town's edge
const TOWN_CLEAR_M := 60.0


## `fit`: Callable(row) -> bool, may this row stand at its `pos` (a Vector2 here) with its front to `face` (dry, off the road, not steep).
static func plan(w: Dictionary, net: Dictionary, roads: Dictionary, fit: Callable) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "war_places.gd plan:29")
	for r: Dictionary in _sieges(w, net, roads) + _camps(w, roads) + _battles(w) + _borders(w, net, roads):
		if out.size() >= MAX:
			break
		var at := _settle(r, w, roads, out, fit)
		if at == Vector2.INF:
			continue
		r["pos"] = Vector3(at.x, 0.0, at.y)
		r.erase("beside")
		out.append(r)
	zzt = LoadTrace.zz(zzt, "war_places.gd plan:38")
	return out


static func _row(poi: String, key: String, at: Vector2, beside: Array, site: Dictionary, road := "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"id": "war:%s:%s" % [poi, key], "poi": poi, "pos": at, "anchor": false, "source": SOURCE, "how": "war", "site": site, "beside": beside, "road": road}


## The first of a few spots by the place it belongs to that takes it; INF when none does.
static func _settle(r: Dictionary, w: Dictionary, roads: Dictionary, have: Array, fit: Callable) -> Vector2:
	var zzt := Time.get_ticks_usec()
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
		if not ok:
			continue
		var q := r.duplicate()
		q["pos"] = at
		q["face"] = _face(r, w, roads, at)
		if bool(fit.call(q)):
			r["face"] = q["face"]
			return at
	zzt = LoadTrace.zz(zzt, "war_places.gd _settle:65")
	return Vector2.INF


## Which way its front looks: the lines away from their town, the rest to their road; ZERO when it does not matter.
static func _face(r: Dictionary, w: Dictionary, roads: Dictionary, at: Vector2) -> Vector2:
	var zzt := Time.get_ticks_usec()
	if r["poi"] == "siege_lines":
		return (at - (w["towns"][int(r["site"]["town"])]["pos"] as Vector2)).normalized()
	zzt = LoadTrace.zz(zzt, "war_places.gd _face:72")
	if String(r["road"]) == "":
		return Vector2.ZERO
	zzt = LoadTrace.zz(zzt, "war_places.gd _face:74")
	var best := Vector2.ZERO
	zzt = LoadTrace.zz(zzt, "war_places.gd _face:75")
	var pts: PackedVector2Array = roads[r["road"]]["pts"]
	zzt = LoadTrace.zz(zzt, "war_places.gd _face:76")
	for i in range(1, pts.size()):
		var q := Geometry2D.get_closest_point_to_segment(at, pts[i - 1], pts[i])
		if best == Vector2.ZERO or q.distance_to(at) < best.length():
			best = q - at
	zzt = LoadTrace.zz(zzt, "war_places.gd _face:80")
	return best.normalized()


## Spots at either side of road `r` round metre `s`: `off` from its middle, then a little further along and out.
static func _by_road(r: Dictionary, s: float, off: float) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "war_places.gd _by_road:86")
	for ds: float in [0.0, 14.0, -14.0, 30.0, -30.0, 55.0, -55.0, 90.0, -90.0, 140.0, -140.0]:
		var q := _point(r, clampf(s + ds, 0.0, float(r["len"])))
		var right := Vector2(-(q[1] as Vector2).y, (q[1] as Vector2).x)
		for k: float in [1.0, -1.0, 1.7, -1.7]:
			out.append((q[0] as Vector2) + right * off * k)
	zzt = LoadTrace.zz(zzt, "war_places.gd _by_road:91")
	return out


## Where no road has room: spots all round the town, those nearest `road_side` first, each ring a little further out.
static func _ring(t: Dictionary, road_side: Vector2) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "war_places.gd _ring:97")
	for more: float in [0.0, 18.0, 36.0, 60.0]:
		for k in 24:
			out.append((t["pos"] as Vector2) + Vector2.from_angle(TAU * k / 24.0) * (float(t["radius"]) + LINES_OUT_M + more))
	zzt = LoadTrace.zz(zzt, "war_places.gd _ring:100")
	out.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(road_side) < b.distance_squared_to(road_side))
	zzt = LoadTrace.zz(zzt, "war_places.gd _ring:101")
	return out


static func _point(r: Dictionary, s: float) -> Array:
	var zzt := Time.get_ticks_usec()
	var pts: PackedVector2Array = r["pts"]
	zzt = LoadTrace.zz(zzt, "war_places.gd _point:106")
	var at := 0.0
	zzt = LoadTrace.zz(zzt, "war_places.gd _point:107")
	for i in range(1, pts.size()):
		var l := pts[i].distance_to(pts[i - 1])
		if at + l >= s or i == pts.size() - 1:
			var d := (pts[i] - pts[i - 1]) / maxf(l, 0.001)
			return [pts[i - 1] + d * clampf(s - at, 0.0, l), d]
		at += l
	zzt = LoadTrace.zz(zzt, "war_places.gd _point:113")
	return [pts[0], Vector2.RIGHT]


static func _at_war(w: Dictionary, a: int, b: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return b in (((w["realms"] as Dictionary).get(a, {}) as Dictionary).get("enemies", []) as Array)


static func _name(w: Dictionary, realm: int) -> String:
	var zzt := Time.get_ticks_usec()
	return String(((w["realms"] as Dictionary).get(realm, {}) as Dictionary).get("name", "a realm nobody names"))


static func _sieges(w: Dictionary, net: Dictionary, roads: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "war_places.gd _sieges:126")
	for s: Dictionary in w.get("sieges", []):
		var t: Dictionary = (w["towns"] as Dictionary).get(int(s["sid"]), {})
		var node := String((net.get("sids", {}) as Dictionary).get(int(s["sid"]), ""))
		if t.is_empty() or node == "":
			continue
		var spots: Array = []
		for e: Dictionary in net["ways"][node]:           # each road out of the town, the longest way first
			var r: Dictionary = roads[e["road"]]
			for more: float in [0.0, 25.0, 50.0]:         # a little further out where the ground is taken
				var out_m := float(t["radius"]) + LINES_OUT_M + more
				if out_m < float(r["len"]):
					spots.append_array(_by_road(r, out_m if bool(e["fwd"]) else float(r["len"]) - out_m, LINES_OFF_M))
		var by: Vector2 = t["pos"]                        # every road out may end at a crossroads nearer than the lines: then the ring alone
		if not spots.is_empty():
			by = spots[0]
		elif not (net["ways"][node] as Array).is_empty():
			var e: Dictionary = net["ways"][node][0]
			by = _point(roads[e["road"]], float(e["len"]) if bool(e["fwd"]) else 0.0)[0]
		spots.append_array(_ring(t, by))
		out.append(_row("siege_lines", str(s["sid"]), spots[0], spots.slice(1), {"kind": "war", "realm": int(s["realm"]), "town": int(s["sid"]), "men": int(s["men"]), "war": true,
			"story": "%d men of %s lie before %s, and nothing goes in or out but by night. %s" % [int(s["men"]), _name(w, int(s["realm"])), String(t["name"]), _how_far(float(s.get("progress", 0.0)))]}))
	zzt = LoadTrace.zz(zzt, "war_places.gd _sieges:147")
	return out


static func _camps(w: Dictionary, roads: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "war_places.gd _camps:152")
	var held := {}
	zzt = LoadTrace.zz(zzt, "war_places.gd _camps:153")
	for s: Dictionary in w.get("sieges", []):
		held[int(s.get("host", 0))] = true                 # those who lie in the lines have no other camp
	zzt = LoadTrace.zz(zzt, "war_places.gd _camps:155")
	for h: Dictionary in w.get("hosts", []):
		if not bool(h.get("still", false)) or held.has(int(h["id"])) or not roads.has(String(h["road"])):
			continue
		var spots := _by_road(roads[h["road"]], float(h["s"]), OFF_ROAD_M)
		out.append(_row("war_camp", str(h["id"]), spots[0], spots.slice(1), {"kind": "war", "realm": int(h["realm"]), "host": int(h["id"]), "men": int(h["troops"]), "war": true,
			"story": "The host of %s, %d men by their own count, on its way from %s to %s." % [_name(w, int(h["realm"])), int(h["troops"]), String(h.get("from", "home")), String(h.get("to", "the war"))]},
			String(h["road"])))
	zzt = LoadTrace.zz(zzt, "war_places.gd _camps:162")
	return out


static func _battles(w: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "war_places.gd _battles:167")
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
	zzt = LoadTrace.zz(zzt, "war_places.gd _battles:179")
	return out


## Between every two towns that lie next to each other by road, no third between, and answer to different realms.
static func _borders(w: Dictionary, net: Dictionary, roads: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "war_places.gd _borders:185")
	var sids: Array = (net.get("sids", {}) as Dictionary).keys()
	zzt = LoadTrace.zz(zzt, "war_places.gd _borders:186")
	sids.sort()
	zzt = LoadTrace.zz(zzt, "war_places.gd _borders:187")
	var nodes := {}
	zzt = LoadTrace.zz(zzt, "war_places.gd _borders:188")
	for sid: int in sids:
		nodes[net["sids"][sid]] = sid
	zzt = LoadTrace.zz(zzt, "war_places.gd _borders:190")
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
	zzt = LoadTrace.zz(zzt, "war_places.gd _borders:213")
	return out


static func _through_town(net: Dictionary, way: Array, nodes: Dictionary, a: int, b: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var at := String(net["sids"][a])
	zzt = LoadTrace.zz(zzt, "war_places.gd _through_town:218")
	for leg: Dictionary in way:
		for e: Dictionary in net["ways"][at]:
			if e["road"] == leg["road"]:
				at = String(e["to"])
				break
		if nodes.has(at) and int(nodes[at]) != b:
			return true
	zzt = LoadTrace.zz(zzt, "war_places.gd _through_town:225")
	return false


## How far a siege has come (the Chronicle's own measure, 0 to 1), as a digger tells it.
static func _how_far(p: float) -> String:
	var zzt := Time.get_ticks_usec()
	var said: Array = WildPlaces.load_json(ACTS_REL).get("how_far", ["", "", ""])
	zzt = LoadTrace.zz(zzt, "war_places.gd _how_far:231")
	return String(said[0 if p < 0.2 else (1 if p < 0.6 else 2)])


static func _ago(n: int) -> String:
	var zzt := Time.get_ticks_usec()
	return "today" if n <= 0 else ("yesterday" if n == 1 else "%d days ago" % n)


# ------------------------------------------------------------------ the living world

const ACTS_REL := "surfacing/war_places.json"
const AT_TOWN_VOX := 40.0 * 16.0      # a host this near a town's own place in the Chronicle lies at that town


## The war's places of the walked country today; [] while the country is shut. `t`: WildCountry.RegionTerrain of its design; `own`: the
## country's own places, which were there first.
static func of_world(lv: Node, t: Object, basin: Rect2, own: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "war_places.gd of_world:248")
	var rl := vl.provider("roadlife") as RoadLife if vl != null else null
	zzt = LoadTrace.zz(zzt, "war_places.gd of_world:249")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "war_places.gd of_world:250")
	var ch: Object = s.get(&"chronicle") if s != null else null
	zzt = LoadTrace.zz(zzt, "war_places.gd of_world:251")
	if rl == null or ch == null:
		return []
	zzt = LoadTrace.zz(zzt, "war_places.gd of_world:253")
	var roads := rl.roads(lv)
	zzt = LoadTrace.zz(zzt, "war_places.gd of_world:254")
	var net := rl.net()
	zzt = LoadTrace.zz(zzt, "war_places.gd of_world:255")
	if net.is_empty():
		return []
	zzt = LoadTrace.zz(zzt, "war_places.gd of_world:257")
	var rows := plan(read(ch, net, RoadLife.plan_of(lv), basin), net, roads, fits.bind(t, own))
	zzt = LoadTrace.zz(zzt, "war_places.gd of_world:258")
	for r: Dictionary in rows:
		var lie := lie_of(r, Vector2((r["pos"] as Vector3).x, (r["pos"] as Vector3).z), t)
		r["pos"] = Vector3((r["pos"] as Vector3).x, float(t.call(&"height", (r["pos"] as Vector3).x, (r["pos"] as Vector3).z)), (r["pos"] as Vector3).z)
		if not lie.is_empty():
			r["ground"] = {"pos": lie["mid"], "y": lie["y"], "yaw": lie["yaw"], "ground": "roadside"}
	zzt = LoadTrace.zz(zzt, "war_places.gd of_world:263")
	return rows


const FALL_MAX_M := 3.2              # the ground under a camp may fall by so much, it lies on it as it is
const FLAT_MAX_M := 1.2              # ... under a hut


## How its body lies with its spot at `at` and its front to `face`: {mid, yaw, y, fall, clear}; {} for one laid by its own rule.
static func lie_of(r: Dictionary, at: Vector2, t: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var kind := String(r["poi"])
	zzt = LoadTrace.zz(zzt, "war_places.gd lie_of:273")
	var face: Vector2 = r.get("face", Vector2.ZERO)
	zzt = LoadTrace.zz(zzt, "war_places.gd lie_of:274")
	if face == Vector2.ZERO or not PoiBody.has_body(kind):
		return {}
	zzt = LoadTrace.zz(zzt, "war_places.gd lie_of:276")
	var yaw := atan2(face.x, face.y)
	zzt = LoadTrace.zz(zzt, "war_places.gd lie_of:277")
	var half := PoiBody.half_of(kind)
	zzt = LoadTrace.zz(zzt, "war_places.gd lie_of:278")
	var mid := at - PoiBody.turn(PoiBody.spot_of(kind), yaw)
	zzt = LoadTrace.zz(zzt, "war_places.gd lie_of:279")
	var lo := INF
	zzt = LoadTrace.zz(zzt, "war_places.gd lie_of:280")
	var hi := -INF
	zzt = LoadTrace.zz(zzt, "war_places.gd lie_of:281")
	var clear := true
	zzt = LoadTrace.zz(zzt, "war_places.gd lie_of:282")
	var hs := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "war_places.gd lie_of:283")
	for j in 5:
		for i in 5:
			var q := mid + PoiBody.turn(Vector2((float(i) * 0.5 - 1.0) * half.x, (float(j) * 0.5 - 1.0) * half.y), yaw)
			var h := float(t.call(&"height", q.x, q.y))
			lo = minf(lo, h)
			hi = maxf(hi, h)
			hs.append(h)
			clear = clear and float(t.call(&"road_edge", q.x, q.y)) > 0.5 and float(t.call(&"river_edge", q.x, q.y)) > 2.0 and bool(t.call(&"building_clear", q.x, q.y))
	zzt = LoadTrace.zz(zzt, "war_places.gd lie_of:291")
	var open := String(PoiBody.row(kind).get("lay", "level")) == "open"
	zzt = LoadTrace.zz(zzt, "war_places.gd lie_of:292")
	return {"mid": mid, "yaw": yaw, "y": float(t.call(&"height", mid.x, mid.y)) if open else PoiBody.floor_of(hs), "fall": hi - lo, "clear": clear and hi - lo <= (FALL_MAX_M if open else FLAT_MAX_M)}


static func fits(r: Dictionary, t: Object, own: Array) -> bool:
	var zzt := Time.get_ticks_usec()
	var at: Vector2 = r["pos"]
	zzt = LoadTrace.zz(zzt, "war_places.gd fits:297")
	if not (t.call(&"playable") as Rect2).has_point(at) or float(t.call(&"road_edge", at.x, at.y)) < 0.5 or float(t.call(&"river_edge", at.x, at.y)) < 6.0:
		return false
	zzt = LoadTrace.zz(zzt, "war_places.gd fits:299")
	for c: Dictionary in own:
		if Vector2((c["pos"] as Vector3).x, (c["pos"] as Vector3).z).distance_to(at) < SPACE_M * 0.6:
			return false
	zzt = LoadTrace.zz(zzt, "war_places.gd fits:302")
	var lie := lie_of(r, at, t)
	zzt = LoadTrace.zz(zzt, "war_places.gd fits:303")
	return lie.is_empty() or bool(lie["clear"])


## `w` of plan() out of the Chronicle.
static func read(ch: Object, net: Dictionary, country: Dictionary, basin: Rect2) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var day := int(ch.call(&"get_tick")) / 1440
	zzt = LoadTrace.zz(zzt, "war_places.gd read:309")
	var w := {"day": day, "basin": basin, "towns": {}, "realms": {}, "hosts": [], "sieges": [], "battles": []}
	zzt = LoadTrace.zz(zzt, "war_places.gd read:310")
	for r: Dictionary in ch.call(&"get_realms"):
		w["realms"][int(r["id"])] = {"name": String(r.get("name", "")), "enemies": Array(r.get("enemies", PackedInt64Array())).map(func(x: Variant) -> int: return int(x))}
	zzt = LoadTrace.zz(zzt, "war_places.gd read:312")
	var vox := {}
	zzt = LoadTrace.zz(zzt, "war_places.gd read:313")
	var names := {}
	zzt = LoadTrace.zz(zzt, "war_places.gd read:314")
	var hosts := {}
	zzt = LoadTrace.zz(zzt, "war_places.gd read:315")
	for p: Dictionary in ch.call(&"get_parties"):
		if String(p.get("kind", "")) == "army":
			hosts[int(p["id"])] = p
	zzt = LoadTrace.zz(zzt, "war_places.gd read:318")
	var at := {}
	zzt = LoadTrace.zz(zzt, "war_places.gd read:319")
	for h: Dictionary in country.get("hamlets", []):
		at[int(h.get("settlement_id", 0))] = h
	zzt = LoadTrace.zz(zzt, "war_places.gd read:321")
	for st: Dictionary in ch.call(&"get_settlements"):
		var sid := int(st["id"])
		vox[sid] = Vector2(float(st["x"]), float(st["z"]))
		names[sid] = String(st["name"])
		if not at.has(sid) or sid == 0:
			continue
		w["towns"][sid] = {"pos": at[sid]["pos"], "radius": float(at[sid].get("radius_m", 50.0)), "name": String(st["name"]), "owner": int(st["owner"])}
		if bool(st.get("besieged", false)):
			var h: Dictionary = hosts.get(int(st["besieger"]), {})
			w["sieges"].append({"sid": sid, "host": int(st["besieger"]), "realm": int(h.get("owner", 0)), "men": int(h.get("troops", 0)), "progress": float(st.get("siege_progress", 0.0))})
	zzt = LoadTrace.zz(zzt, "war_places.gd read:331")
	var ids: Array = hosts.keys()
	zzt = LoadTrace.zz(zzt, "war_places.gd read:332")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "war_places.gd read:333")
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
	zzt = LoadTrace.zz(zzt, "war_places.gd read:344")
	var when := {}
	zzt = LoadTrace.zz(zzt, "war_places.gd read:345")
	for e: Dictionary in ch.call(&"get_poi_events"):
		when[int(e["event_id"])] = int(e["tick"]) / 1440
	zzt = LoadTrace.zz(zzt, "war_places.gd read:347")
	for b: Dictionary in ch.call(&"get_sites", "battlefield"):
		var src: Dictionary = b.get("source", {})
		var near := int(b.get("near", 0))
		if not when.has(int(src.get("battle", 0))) or not (w["towns"] as Dictionary).has(near):
			continue
		var sides: Array = src.get("sides", [])
		w["battles"].append({"id": int(b["id"]), "pos": (w["towns"][near]["pos"] as Vector2) + (Vector2(float(b["x"]), float(b["z"])) - (vox[near] as Vector2)) / RoadRoutes.VOX_PER_M,
			"day": when[int(src["battle"])], "year": int(b.get("year", 0)), "a": int(sides[0]) if not sides.is_empty() else 0, "b": int(sides[1]) if sides.size() > 1 else 0, "dead": int(src.get("dead", 0))})
	zzt = LoadTrace.zz(zzt, "war_places.gd read:355")
	return w
