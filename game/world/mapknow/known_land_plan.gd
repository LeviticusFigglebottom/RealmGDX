extends RefCounted
## Cloud U, the drawn map (docs/cloud/u/MAP.md): what goes on the valley's sheet and where. Pure: a MapKnowledge
## snapshot, the roads' lines and a view (metres on the page) in, a list of drawing orders out. No nodes, no words, no
## RNG; the chart (known_land_chart.gd) paints the orders and the tests read them.
##
##   {op: "road", id, klass, how, style: walked | told | mapped | ahead, pts}     told and ahead are broken lines
##   {op: "danger", key, at, r, level, words, days}
##   {op: "mark", key, id, kind, state, shape, at, words, source}
##   {op: "pin" | "note", key, id, shape, at, words}
##   {op: "house", rect}  {op: "town", at, words}  {op: "me", at, yaw}
##
## Every state of a mark has a shape of its own, so colour is never the only sign.

const MARK_SHAPES := {"rumoured": "asking_ring", "true": "ticked_diamond", "exaggerated": "half_drop", "false": "struck_cross",
	"known": "square", "faded": "dotted_ring"}
const OWN_SHAPES := {"pin": "flag", "note": "leaf"}
const DANGER_SHAPE := "spikes"
## The toggles, in their order on the page: [id, what it filters]. The page's words are in the string table.
const TOGGLES: Array[String] = ["arterial", "lane", "trail", "rumoured", "true", "exaggerated", "false", "known", "faded", "danger", "own"]
const DEFAULT_ON := {"arterial": true, "lane": true, "trail": true, "rumoured": true, "true": true, "exaggerated": true, "false": true,
	"known": true, "faded": false, "danger": true, "own": true}
const ROAD_STEP_M := 6.0
const MIN_SPAN_M := 240.0
const MARGIN_M := 26.0
const HIT_PX := 16.0
const LIST_ORDER: Array[String] = ["rumoured", "danger", "exaggerated", "false", "true", "known", "pin", "note", "faded"]

## Planted faults for the tests: "no_fog" treats every cell as seen, "one_shape" gives every mark the same shape,
## "told_as_walked" draws hearsay roads as walked ones.
var fault := ""


## MapKnowledge.snapshot filters from the page's toggles (id -> on).
static func filters_of(on: Dictionary, tick: int) -> Dictionary:
	var roads: Array = []
	for k: String in MapKnowledge.ROAD_CLASSES:
		if bool(on.get(k, true)):
			roads.append(k)
	var marks: Array = []
	for k: String in MapKnowledge.MARK_STATES:
		if bool(on.get(k, DEFAULT_ON.get(k, true))):
			marks.append(k)
	var own := bool(on.get("own", true))
	return {"roads": roads, "marks": marks, "danger": bool(on.get("danger", true)), "notes": own, "pins": own, "tick": tick}


func lit(fog: Dictionary, x: float, z: float) -> bool:
	if fault == "no_fog":
		return true
	var c := MapKnowledge.cell_of(x, z)
	if fog.is_empty() or not MapKnowledge.in_grid(c):
		return false
	var i := c.y * MapKnowledge.GRID + c.x
	return ((fog["bits"] as PackedByteArray)[i >> 3] >> (i & 7)) & 1 == 1


## The land seen, in metres (an empty Rect2 when none is).
static func lit_bounds(fog: Dictionary) -> Rect2:
	var bits: PackedByteArray = fog.get("bits", PackedByteArray())
	var lo := Vector2i(1 << 20, 1 << 20)
	var hi := Vector2i(-1, -1)
	for b in bits.size():
		if bits[b] == 0:
			continue
		for k in 8:
			if (bits[b] >> k) & 1:
				var i := b * 8 + k
				@warning_ignore("integer_division")
				var c := Vector2i(i % MapKnowledge.GRID, i / MapKnowledge.GRID)
				lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
				hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
	if hi.x < 0:
		return Rect2()
	return Rect2(Vector2(lo) * MapKnowledge.CELL_M + Vector2.ONE * MapKnowledge.ORIGIN_M, Vector2(hi - lo + Vector2i.ONE) * MapKnowledge.CELL_M)


## The whole of what is known, in metres: the land seen, every mark shown, and where the player stands.
static func bounds_of(snap: Dictionary, land: Rect2, me: Variant) -> Rect2:
	var pts: Array[Vector2] = []
	if land.has_area():
		pts.append(land.position)
		pts.append(land.end)
	for m: Dictionary in snap.get("marks", []):
		pts.append(Vector2(float(m["x"]), float(m["z"])))
	for own: String in ["pins", "notes"]:
		for p: Dictionary in snap.get(own, []):
			pts.append(Vector2(float(p["pos"][0]), float(p["pos"][1])))
	for d: Dictionary in snap.get("dangers", []):
		pts.append(Vector2(float(d["x"]), float(d["z"])))
	if me is Vector2:
		pts.append(me)
	if pts.is_empty():
		pts.append(Vector2.ZERO)
	var r := Rect2(pts[0], Vector2.ZERO)
	for p: Vector2 in pts:
		r = r.expand(p)
	return r


## The view: `bounds` with a margin, never closer than MIN_SPAN_M, in the page's shape; `closer` times nearer round
## `focus` (metres) when that is over 1.
static func fit(bounds: Rect2, size: Vector2, closer := 1.0, focus: Variant = null) -> Rect2:
	var r := bounds.grow(MARGIN_M)
	var shape := maxf(size.x, 1.0) / maxf(size.y, 1.0)
	var h := maxf(maxf(r.size.y, r.size.x / shape), MIN_SPAN_M) / maxf(closer, 1.0)
	var span := Vector2(h * shape, h)
	var at := r.get_center()
	if closer > 1.0 and focus is Vector2:
		at = focus
	return Rect2(at - span * 0.5, span)


static func to_page(view: Rect2, size: Vector2, m: Vector2) -> Vector2:
	return (m - view.position) / view.size * size


static func to_metres(view: Rect2, size: Vector2, p: Vector2) -> Vector2:
	return view.position + p / size * view.size


## src: {snap, roads: id -> PackedVector2Array (metres), houses: Array[Rect2] (metres), town: {words, at}, me: Vector2
## or null, yaw}. The orders come in painting order: land's things, roads, danger, marks, own, the player.
func build(src: Dictionary, view: Rect2, size: Vector2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var snap: Dictionary = src.get("snap", {})
	var fog: Dictionary = snap.get("fog", {})
	var k := size.x / view.size.x
	var page := Rect2(Vector2.ZERO, size).grow(8.0)
	for r: Rect2 in src.get("houses", []):
		var mid := r.get_center()
		if lit(fog, mid.x, mid.y):
			out.append({"op": "house", "rect": Rect2(to_page(view, size, r.position), r.size * k)})
	var lines: Dictionary = src.get("roads", {})
	for rd: Dictionary in snap.get("roads", []):
		if lines.has(String(rd["id"])):
			_road(out, rd, lines[String(rd["id"])], fog, view, size)
	for d: Dictionary in snap.get("dangers", []):
		var at := to_page(view, size, Vector2(float(d["x"]), float(d["z"])))
		if page.has_point(at):
			out.append({"op": "danger", "key": "d:%d:%d" % [int(d["x"]), int(d["z"])], "at": at, "r": 13.0 + 12.0 * float(d["level"]), "level": float(d["level"]),
				"shape": DANGER_SHAPE, "words": String(d["words"]), "days": int(d["age_days"]), "m": Vector2(float(d["x"]), float(d["z"]))})
	for m: Dictionary in snap.get("marks", []):
		var at := to_page(view, size, Vector2(float(m["x"]), float(m["z"])))
		if page.has_point(at):
			var state := String(m["state"])
			out.append({"op": "mark", "key": "m:" + String(m["id"]), "id": String(m["id"]), "kind": String(m["kind"]), "state": state, "at": at,
				"shape": "square" if fault == "one_shape" else String(MARK_SHAPES.get(state, "asking_ring")),
				"words": String(m["words"]), "source": String(m["source"]), "m": Vector2(float(m["x"]), float(m["z"]))})
	for own: Array in [["pins", "pin", "label"], ["notes", "note", "text"]]:
		for p: Dictionary in snap.get(own[0], []):
			var pm := Vector2(float(p["pos"][0]), float(p["pos"][1]))
			var at := to_page(view, size, pm)
			if page.has_point(at):
				out.append({"op": own[1], "key": "o:%d" % int(p["id"]), "id": int(p["id"]), "shape": String(OWN_SHAPES[own[1]]), "at": at, "words": String(p[own[2]]), "m": pm})
	var town: Dictionary = src.get("town", {})
	if not town.is_empty() and lit(fog, (town["at"] as Vector2).x, (town["at"] as Vector2).y):
		out.append({"op": "town", "at": to_page(view, size, town["at"]), "words": String(town["words"])})
	if src.get("me") is Vector2:
		out.append({"op": "me", "at": to_page(view, size, src["me"]), "yaw": float(src.get("yaw", 0.0)), "m": src["me"]})
	return out


## One known road: where its land has been seen, in the manner it is known by; past that a broken line ("ahead"), for
## the land there is blank.
func _road(out: Array[Dictionary], rd: Dictionary, line: PackedVector2Array, fog: Dictionary, view: Rect2, size: Vector2) -> void:
	var how := String(rd["how"])
	var style := "walked" if how == "walked" else ("told" if how == "told" else "mapped")
	if fault == "told_as_walked":
		style = "walked"
	var run := PackedVector2Array()
	var cur := ""
	for i in range(1, line.size()):
		var seg := line[i] - line[i - 1]
		var n := maxi(1, ceili(seg.length() / ROAD_STEP_M))
		for s in n:
			var a := line[i - 1] + seg * (float(s) / n)
			var b := line[i - 1] + seg * (float(s + 1) / n)
			var mid := (a + b) * 0.5
			var st := style if lit(fog, mid.x, mid.y) or style == "told" else "ahead"
			if st != cur:
				_end_run(out, rd, how, cur, run)
				run = PackedVector2Array([to_page(view, size, a)])
				cur = st
			run.append(to_page(view, size, b))
	_end_run(out, rd, how, cur, run)


func _end_run(out: Array[Dictionary], rd: Dictionary, how: String, style: String, run: PackedVector2Array) -> void:
	if run.size() >= 2 and style != "":
		out.append({"op": "road", "id": String(rd["id"]), "klass": String(rd["klass"]), "how": how, "style": style, "pts": run})


## The thing under a point of the page: the nearest mark, pin or note within HIT_PX, else a danger whose ring holds
## the point ({} when none).
static func hit(ops: Array[Dictionary], p: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var bd := HIT_PX
	for o: Dictionary in ops:
		if o.has("key") and o["op"] != "danger" and (o["at"] as Vector2).distance_to(p) <= bd:
			bd = (o["at"] as Vector2).distance_to(p)
			best = o
	if best.is_empty():
		for o: Dictionary in ops:
			if o["op"] == "danger" and (o["at"] as Vector2).distance_to(p) <= float(o["r"]):
				best = o
	return best


## Everything that can be picked from the list, whatever the view shows: [{key, op, state, shape, words, source, m,
## id, level, days}], hearsay first.
static func entries(snap: Dictionary) -> Array[Dictionary]:
	var p := new()
	var all := p.build({"snap": snap}, Rect2(MapKnowledge.ORIGIN_M, MapKnowledge.ORIGIN_M, MapKnowledge.GRID * MapKnowledge.CELL_M, MapKnowledge.GRID * MapKnowledge.CELL_M), Vector2(4096, 4096))
	var out: Array[Dictionary] = []
	for o: Dictionary in all:
		if o.has("key"):
			out.append(o)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra := LIST_ORDER.find(rank_of(a))
		var rb := LIST_ORDER.find(rank_of(b))
		return ra < rb if ra != rb else String(a["key"]) < String(b["key"]))
	return out


static func rank_of(o: Dictionary) -> String:
	return String(o["state"]) if o["op"] == "mark" else String(o["op"])
