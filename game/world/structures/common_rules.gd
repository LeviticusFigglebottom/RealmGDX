class_name CommonRules
extends RefCounted
## The rules by which things stand on a common ground (data/themes/<theme>/lands/common_things.json; docs/cloud/dg/COMMON_GROUND.md).
## A planner asks `wants` what a place has cause for, lays it where it likes, and asks `faults` whether every thing still has its reason.
## Metres, x and z of the country as Vector2. Pure.
##
## place:  {size, wealth, trade, water_m, has: [building types], law, paved, bank_m}
## ground: {poly, middle, anchors: {name: [PackedVector2Array, ..]} (a point, or a line), ways: [{points, half_width}],
##          houses: [{pos, dir, half, door, thatch}], flow (which way its water runs)}
## thing:  {type, pos, dir (where its front looks), half (only for one these rules do not name)}

const TABLE := "lands/common_things.json"
const STEM_M := 2.2                    # half of what a crown needs at the ground
const MAN_M := 0.9                     # a way for feet


static func table() -> Dictionary:
	var v: Variant = ThemeData.load_json(TABLE)
	return v if v is Dictionary else {}


static func half(type: String, r: Dictionary = {}) -> Vector2:
	var t: Dictionary = (r.get("things", {}) as Dictionary).get(type, {})
	if bool(t.get("crown", false)):  # theme-lint: ok (a tree's crown, a key of the table)
		return Vector2(STEM_M, STEM_M)
	var b: Array = (SettlementPlanner.rules()["bodies"] as Dictionary).get(type, [])
	return Vector2(float(b[0]), float(b[1])) if b.size() == 2 else SettlementCity._square_half(type, 0)


## "" where a place has cause for it, else what is lacking.
static func lacks(t: Dictionary, place: Dictionary) -> String:
	if int((t["most"] as Dictionary).get(String(place["size"]), 0)) == 0:
		return "no place of this size has it"
	var wh: Dictionary = t.get("when", {})
	if wh.has("trades") and not (wh["trades"] as Array).has(String(place.get("trade", ""))):
		return "its trade is another"
	if int(place.get("wealth", 0)) < int(wh.get("wealth", 0)):
		return "too poor for it"
	if wh.has("water_m") and float(place.get("water_m", INF)) > float(wh["water_m"]):
		return "no water near"
	if wh.has("has") and not (wh["has"] as Array).any(func(b: String) -> bool: return (place.get("has", []) as Array).has(b)):
		return "the house it belongs to is not there"
	if bool(wh.get("law", false)) and not bool(place.get("law", false)):
		return "nobody judges here"
	if bool(wh.get("paved", false)) and not bool(place.get("paved", false)):
		return "nothing is paved"
	if wh.has("bank_m"):
		var b := float(place.get("bank_m", 0.0))
		if b < float(wh["bank_m"][0]) or b > float(wh["bank_m"][1]):
			return "no bank of its height"
	return ""


## What this place has cause for, the first in rank first: [{type, most, beside, instead_of}]. Of two that never stand together the
## first in rank is named; the ground's own limit (`open.things`) is for `faults`.
static func wants(place: Dictionary, r: Dictionary = table()) -> Array:
	var things: Dictionary = r["things"]
	var names := things.keys()
	names.sort_custom(func(a: String, b: String) -> bool:
		var ra := int(things[a]["rank"])
		var rb := int(things[b]["rank"])
		return ra < rb if ra != rb else a < b)
	var out: Array = []
	var taken := {}
	for b0: String in place.get("has", []):
		taken[b0] = true
	for n: String in names:
		var t: Dictionary = things[n]
		if lacks(t, place) != "" or (t.get("not_with", []) as Array).any(func(o: String) -> bool: return taken.has(o)):
			continue
		taken[n] = true
		out.append({"type": n, "most": int(t["most"][String(place["size"])]), "beside": t["beside"], "instead_of": t.get("instead_of", [])})
	return out


## Every broken rule in words, one line each; nothing where all is well.
static func faults(place: Dictionary, ground: Dictionary, laid: Array, r: Dictionary = table()) -> Array[String]:
	var out: Array[String] = []
	var things: Dictionary = r["things"]
	var open: Dictionary = (r["open"] as Dictionary).get(String(place["size"]), {})
	var count := {}
	for o: Dictionary in laid:
		count[o["type"]] = int(count.get(o["type"], 0)) + 1
	var anchors: Dictionary = ground["anchors"]
	var loose := 0
	for i in laid.size():
		var q: Dictionary = laid[i]
		var type := String(q["type"])
		var p: Vector2 = q["pos"]
		var f: Vector2 = (q["dir"] as Vector2).normalized()
		var h: Vector2 = q["half"] if q.has("half") else half(type, r)
		if not things.has(type):
			loose += 1 if type != "market_stall" and Geometry2D.is_point_in_polygon(p, ground["poly"]) else 0
			continue
		var t: Dictionary = things[type]
		var tag := "%s:" % type
		var why := lacks(t, place)
		if why != "":
			out.append("%s %s" % [tag, why])
		if not bool(t.get("wall", false)) and not bool(t.get("joins", false)) and not bool(t.get("over_way", false)) and not bool(t.get("off_way", false)) and Geometry2D.is_point_in_polygon(p, ground["poly"]):
			loose += 1
		# ---- beside what it stands
		var by := ""
		var near := INF
		for a: String in t["beside"]:
			var spots: Array = anchors.get(a, [])
			if a == "middle" and ground.has("middle"):
				spots = [PackedVector2Array([ground["middle"]])]
			if things.has(a):
				spots = laid.filter(func(o2: Dictionary) -> bool: return o2["type"] == a).map(func(o3: Dictionary) -> PackedVector2Array: return PackedVector2Array([o3["pos"]]))
			var least := INF
			for line: PackedVector2Array in spots:
				least = minf(least, _off(p, f, h, line))
			if least < near and near > float(t["beside_m"][1]):          # the first that is near enough, else the nearest
				by = a
				near = least
		if by == "":
			out.append("%s nothing it belongs to is here (%s)" % [tag, ", ".join(PackedStringArray(t["beside"]))])
		elif near > float(t["beside_m"][1]) + 0.05 or near < float(t["beside_m"][0]) - 0.05:
			out.append("%s %.1f m from %s, not %.1f to %.1f" % [tag, near, by, t["beside_m"][0], t["beside_m"][1]])
		if t.has("off_middle_m") and ground.has("middle") and p.distance_to(ground["middle"]) < float(t["off_middle_m"]):
			out.append("%s stands in the middle" % tag)
		# ---- its room: what else stands, houses, ways
		var need := h + Vector2(float(t["round_m"]), float(t["round_m"]))
		var fm := float(t["front_m"])
		var ahead := p + f * (h.y + fm * 0.5)
		var ahead_h := Vector2(minf(h.x, 1.4), fm * 0.5)
		for j in laid.size():
			if j == i:
				continue
			var o4: Dictionary = laid[j]
			var ot := String(o4["type"])
			var oh: Vector2 = o4["half"] if o4.has("half") else half(ot, r)
			var od := (o4["dir"] as Vector2).normalized()
			if ot == type and t.has("apart_m") and p.distance_to(o4["pos"]) < float(t["apart_m"]) and j > i:
				out.append("%s two within %.0f m" % [tag, t["apart_m"]])
			var joined: bool = bool(t.get("joins", false)) and ot == type
			if joined:
				continue
			var hung: bool = bool((things.get(ot, {}) as Dictionary).get("wall", false))
			if SettlementCity.crosses(p, f, h if hung else need, o4["pos"], od, oh, -0.02):
				out.append("%s no room beside %s" % [tag, ot])
			elif fm > 0.0 and not hung and SettlementCity.crosses(ahead, f, ahead_h, o4["pos"], od, oh, -0.02):
				out.append("%s %s stands before its front" % [tag, ot])
			elif ot == "market_stall" and not hung and SettlementCity.crosses(p, f, h, (o4["pos"] as Vector2) + od * (oh.y + float(open["cart_m"]) * 0.5), od, Vector2(oh.x, float(open["cart_m"]) * 0.5), -0.02):  # theme-lint: ok (a key of the table)
				out.append("%s stands before a stall" % tag)
		for bd: Dictionary in ground.get("houses", []):
			var leans: bool = bool(t.get("wall", false)) or bool(t.get("joins", false)) or bool(t.get("off_way", false))
			if SettlementCity.crosses(p, f, h, bd["pos"], bd["dir"], bd["half"], -0.1):
				out.append("%s stands in a house" % tag)
			elif fm > 0.0 and not bool(t.get("joins", false)) and SettlementCity.crosses(ahead, f, ahead_h, bd["pos"], bd["dir"], bd["half"], -0.1):
				out.append("%s a house before its front" % tag)
			if bool(bd.get("thatch", false)) and t.has("from_thatch_m") and _off(bd["pos"], bd["dir"], bd["half"], PackedVector2Array([p])) < float(t["from_thatch_m"]):
				out.append("%s its sparks reach a thatch" % tag)
			if bd.has("door") and not bool(t.get("joins", false)):
				var dr: Vector2 = bd["door"]
				var step := (bd["dir"] as Vector2).normalized() * 2.0
				if _off(p, f, h, PackedVector2Array([dr, dr + step])) < (0.5 if leans else MAN_M):
					out.append("%s before a door" % tag)
		if not bool(t.get("over_way", false)):
			for w: Dictionary in ground.get("ways", []):
				var gap := _off(p, f, h, w["points"]) - float(w["half_width"])
				if gap < 0.0:
					out.append("%s stands in a way" % tag)
			if t.has("at_way_m") and (ground.get("ways", []) as Array).all(func(w2: Dictionary) -> bool: return _off(p, f, h, w2["points"]) - float(w2["half_width"]) > float(t["at_way_m"])):
				out.append("%s no way passes it" % tag)
		for up: String in t.get("downstream_of", []):
			for o5: Dictionary in laid:
				if o5["type"] == up and ground.has("flow") and (p - (o5["pos"] as Vector2)).dot(ground["flow"]) < 0.0:
					out.append("%s above the %s" % [tag, up])
		for no: String in t.get("not_with", []):
			if count.has(no) or (place.get("has", []) as Array).has(no):
				out.append("%s and %s on one ground" % [tag, no])
		for ins: String in t.get("instead_of", []):
			if count.has(ins):
				out.append("%s and %s both" % [tag, ins])
	for ty: String in count:
		if things.has(ty) and int(count[ty]) > int((things[ty]["most"] as Dictionary).get(String(place["size"]), 0)):
			out.append("%s: %d, too many" % [ty, count[ty]])
	if not open.is_empty():
		if loose > int(open["things"]):
			out.append("%d things on one ground, %d at most" % [loose, open["things"]])
		var free := free_share(ground, laid, r)
		if free < float(open["share"]):
			out.append("only %.0f of 100 of the ground is free" % (free * 100.0))
	return out


## How much of the ground nothing stands on, 0..1.
static func free_share(ground: Dictionary, laid: Array, r: Dictionary = table()) -> float:
	var poly: PackedVector2Array = ground["poly"]
	var rc := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		rc = rc.expand(p)
	var stood: Array = laid.map(func(o: Dictionary) -> Array: return [o["pos"], (o["dir"] as Vector2).normalized(), o["half"] if o.has("half") else half(String(o["type"]), r)])
	var all := 0
	var under := 0
	var z := rc.position.y + 0.25
	while z < rc.end.y:
		var x := rc.position.x + 0.25
		while x < rc.end.x:
			var c := Vector2(x, z)
			x += 0.5
			if not Geometry2D.is_point_in_polygon(c, poly):
				continue
			all += 1
			for o2: Array in stood:
				var f: Vector2 = o2[1]
				var h: Vector2 = o2[2]
				var d: Vector2 = c - (o2[0] as Vector2)
				if absf(d.dot(f)) <= h.y and absf(d.dot(Vector2(f.y, -f.x))) <= h.x:
					under += 1
					break
		z += 0.5
	return 1.0 - float(under) / float(maxi(all, 1))


## From a thing's edge to a point or a line.
static func _off(p: Vector2, f: Vector2, h: Vector2, line: PackedVector2Array) -> float:
	var x := Vector2(f.y, -f.x)
	var rc := Rect2(-h, h * 2.0)
	var least := INF
	for k in maxi(line.size() - 1, 1):
		var a := line[k] - p
		var b := line[mini(k + 1, line.size() - 1)] - p
		least = minf(least, SettlementCity.rect_seg_dist(rc, Vector2(a.dot(x), a.dot(f)), Vector2(b.dot(x), b.dot(f))))
	return least
