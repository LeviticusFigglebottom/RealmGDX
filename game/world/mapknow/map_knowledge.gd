class_name MapKnowledge
extends RefCounted
## Cloud U part 5 (docs/cloud/u/MAP.md): what one player slot knows of the walked world, for the map the PC's UI
## lane draws. A GameSession subsystem ("map_knowledge", chunk PLYR, per slot). Pure data and logic: no nodes, no RNG.
##
##   fog      a bit grid of CELL_M cells round the origin (ORIGIN_M .. ORIGIN_M + GRID * CELL_M on x and z), wider than
##            any country: revealed by walking, seeing from high places, a bought map, a signpost. What lies beyond it
##            is refused aloud (_beyond). A save holds the window of it he has seen, with the window's own place and
##            size (fog_window), so the grid may grow without a new form; a save without one is the first 128 x 128
##            cells from -1024 m. A save of batch 9 may hold a coarser `fog_far` for a rim beyond that: it is laid in
##            here on loading and never written again.
##   roads    road id -> {klass: arterial | lane | trail, how: walked | told | sign | map, tick}; known roads only.
##   marks    id -> {id, kind (rumour | sign | book | place), pos [x, z], words (in the teller's words), source,
##            truth (what was meant: true | exaggerated | false | ""), state (rumoured | true | exaggerated | false |
##            faded | known), tick, resolved_tick}
##   notes    the player's own notes [{id, pos, text, tick, kind?}] (kind: the map page's marks); pins: the player's own pins [{id, pos, label, tick}]
##   dangers  key -> {pos, level 0..1, tick (when it was heard), words, source}; fading with DANGER_HALF_LIFE_TICKS
##
## Bounds (named): MARKS_MAX (resolved and faded marks go first), DANGERS_MAX (the oldest goes), ROADS_MAX (the oldest he
## only heard of goes). NOTES_MAX and PINS_MAX are his own: none of them is ever taken off for another, a new one is refused.
## Snapshot: snapshot(slot, filters) is a read-only view for the UI (never saved). Per slot (MULTIPLAYER_READY).

const SUB_NAME := "map_knowledge"
const META := &"map_knowledge"
const SCHEMA_VERSION := 1
const CELL_M := 16.0
const ORIGIN_M := -4096.0
const GRID := 512                      # cells a side: 512 x 16 m = 8192 m
const FIRST_ORIGIN_M := -1024.0        # the grid of the saves without a window
const FIRST_GRID := 128
const FAR_CELL_M := 32.0               # and of their `fog_far`: 128 x 32 m from -2048 m
const FAR_ORIGIN_M := -2048.0
const FOG_BYTES := GRID * GRID / 8
const MARKS_MAX := 512                 # every place, nest and mouth of a country of 6 km (some 400 by today's density)
const NOTES_MAX := 128
const PINS_MAX := 128
const DANGERS_MAX := 96
const BEEN_MAX := 512
const ROADS_MAX := 256
const TICKS_PER_DAY := 1440
const DANGER_HALF_LIFE_TICKS := 3 * TICKS_PER_DAY
const DANGER_FLOOR := 0.1              # faded below this: dropped
const ROAD_CLASSES: Array[String] = ["arterial", "lane", "trail"]
const MARK_STATES: Array[String] = ["rumoured", "true", "exaggerated", "false", "faded", "known"]
const OPEN_STATES: Array[String] = ["rumoured"]
const ROAD_HOW: Array[String] = ["walked", "told", "sign", "map"]
## Planted faults for the model test (each must turn a check red): "no_fade" stops danger fading, "no_cap" lifts
## MARKS_MAX, "fog_off" makes reveal a no-op, "beyond_mute" loses what lies beyond the grid without a word.
var fault := ""
var refused := {}                      # "slot:kilometre" -> [x, z] of what was refused because it lies beyond the grid (not saved)

var _slots: Dictionary = {}           # slot -> state


static func blank() -> Dictionary:
	var fog := PackedByteArray()
	fog.resize(FOG_BYTES)
	return {"fog": fog, "revealed": 0, "roads": {}, "marks": {}, "notes": [], "pins": [], "dangers": {}, "been": {}, "seq": 1}


## The session's store (lv or a ValleySession), created and registered with its GameSession on first use.
static func of(holder: Object) -> MapKnowledge:
	var s: Object = holder
	if holder != null and holder.get(&"session") is Object:
		s = holder.get(&"session") as Object
	return register(s)


func slots() -> Array:
	return _slots.keys()


## Has anyone been, or seen from a height, within `m` metres of a point? Yes beyond the map's edge: there it does not know.
func anyone_was_near(at: Vector2, m: float) -> bool:
	var c0 := cell_of(at.x - m, at.y - m)
	var c1 := cell_of(at.x + m, at.y + m)
	if not in_grid(c0) or not in_grid(c1):
		return true
	for s: int in _slots:
		var fog: PackedByteArray = _slots[s]["fog"]
		for cz in range(c0.y, c1.y + 1):
			for cx in range(c0.x, c1.x + 1):
				var i := cz * GRID + cx
				if (fog[i >> 3] >> (i & 7)) & 1 == 1 and Rect2(ORIGIN_M + cx * CELL_M, ORIGIN_M + cz * CELL_M, CELL_M, CELL_M).grow(m).has_point(at):
					return true
	return false


static func register(session: Object) -> MapKnowledge:
	if session == null:
		return null
	var cur: MapKnowledge = session.get_meta(META) as MapKnowledge if session.has_meta(META) else null
	if cur == null:
		cur = MapKnowledge.new()
		session.set_meta(META, cur)
	var gs: Variant = session.get(&"game_session")
	if gs is Object and gs != null and (gs as Object).call(&"get_subsystem", SUB_NAME) != cur:
		(gs as Object).call(&"register_subsystem", SUB_NAME, cur)
	return cur


## Before a save is read: one from before the map was kept must not take over what the journey left behind has uncovered (its places had
## bodies or none by where the other had been).
static func begin_load(session: Object) -> void:
	var mk := register(session)
	if mk != null:
		mk._slots = {}


func slot(s: int) -> Dictionary:
	if not _slots.has(s):
		_slots[s] = blank()
	return _slots[s]


func has_slot(s: int) -> bool:
	return _slots.has(s)


# ------------------------------------------------------------------ fog

static func cell_of(x: float, z: float) -> Vector2i:
	return Vector2i(floori((x - ORIGIN_M) / CELL_M), floori((z - ORIGIN_M) / CELL_M))


static func in_grid(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < GRID and c.y < GRID


func is_revealed(s: int, x: float, z: float) -> bool:
	var c := cell_of(x, z)
	if not in_grid(c) or not _slots.has(s):
		return false
	var i := c.y * GRID + c.x
	return ((slot(s)["fog"] as PackedByteArray)[i >> 3] >> (i & 7)) & 1 == 1


## Reveals every cell whose centre lies within radius_m of pos. Returns the cells newly revealed.
func reveal(s: int, pos: Vector3, radius_m: float) -> int:
	if fault == "fog_off" or radius_m <= 0.0 or _beyond(s, pos.x, pos.z):
		return 0
	var st := slot(s)
	var fog: PackedByteArray = st["fog"]
	var c0 := cell_of(pos.x - radius_m, pos.z - radius_m)
	var c1 := cell_of(pos.x + radius_m, pos.z + radius_m)
	var r2 := radius_m * radius_m
	var n := 0
	for cz in range(maxi(0, c0.y), mini(GRID - 1, c1.y) + 1):
		for cx in range(maxi(0, c0.x), mini(GRID - 1, c1.x) + 1):
			var mx := ORIGIN_M + (cx + 0.5) * CELL_M - pos.x
			var mz := ORIGIN_M + (cz + 0.5) * CELL_M - pos.z
			if mx * mx + mz * mz > r2:
				continue
			var i := cz * GRID + cx
			var b := fog[i >> 3]
			if (b >> (i & 7)) & 1 == 0:
				fog[i >> 3] = b | (1 << (i & 7))
				n += 1
	st["fog"] = fog
	st["revealed"] = int(st["revealed"]) + n
	return n


## Reveals a band either side of a polyline (a road on a bought map or a signpost's arm).
func reveal_line(s: int, pts: PackedVector2Array, half_width_m: float) -> int:
	var n := 0
	for i in pts.size():
		n += reveal(s, Vector3(pts[i].x, 0.0, pts[i].y), half_width_m)
		if i > 0:
			var seg := pts[i] - pts[i - 1]
			var steps := int(seg.length() / maxf(half_width_m, CELL_M))
			for k in range(1, steps):
				var q := pts[i - 1] + seg * (float(k) / steps)
				n += reveal(s, Vector3(q.x, 0.0, q.y), half_width_m)
	return n


## Whether this point lies beyond the grid, where nothing can be kept: said in the log, once a kilometre.
func _beyond(s: int, x: float, z: float) -> bool:
	if in_grid(cell_of(x, z)):
		return false
	var key := "%d:%d:%d" % [s, floori(x / 1000.0), floori(z / 1000.0)]
	if fault != "beyond_mute" and not refused.has(key):
		refused[key] = [roundi(x), roundi(z)]
		push_warning("map_knowledge: (%d, %d) lies beyond the map's %d m grid; what he sees there is not kept" % [roundi(x), roundi(z), roundi(GRID * CELL_M)])
	return true


func revealed_cells(s: int) -> int:
	return int(slot(s)["revealed"]) if _slots.has(s) else 0


## [seen, all] cells of the grid whose centres lie in `r` (world metres).
func seen_in(s: int, r: Rect2) -> Array[int]:
	var c0 := cell_of(r.position.x + CELL_M * 0.5, r.position.y + CELL_M * 0.5)
	var c1 := cell_of(r.end.x - CELL_M * 0.5, r.end.y - CELL_M * 0.5)
	var fog: PackedByteArray = slot(s)["fog"]
	var w := _window(fog).intersection(Rect2i(c0, c1 - c0 + Vector2i.ONE))
	var n := 0
	for z in range(w.position.y, w.end.y):
		for x in range(w.position.x, w.end.x):
			var i := z * GRID + x
			n += (fog[i >> 3] >> (i & 7)) & 1
	return [n, (c1.x - c0.x + 1) * (c1.y - c0.y + 1)]


## How many cells a reveal() of the same circle would add.
func unseen(s: int, pos: Vector3, radius_m: float) -> int:
	var fog: PackedByteArray = slot(s)["fog"]
	var c0 := cell_of(pos.x - radius_m, pos.z - radius_m)
	var c1 := cell_of(pos.x + radius_m, pos.z + radius_m)
	var n := 0
	for cz in range(maxi(0, c0.y), mini(GRID - 1, c1.y) + 1):
		for cx in range(maxi(0, c0.x), mini(GRID - 1, c1.x) + 1):
			var i := cz * GRID + cx
			if (fog[i >> 3] >> (i & 7)) & 1 == 0 and Vector2(ORIGIN_M + (cx + 0.5) * CELL_M - pos.x, ORIGIN_M + (cz + 0.5) * CELL_M - pos.z).length() <= radius_m:
				n += 1
	return n


# ------------------------------------------------------------------ where he has stood

func has_been(s: int, id: String) -> bool:
	return (slot(s)["been"] as Dictionary).has(id)


## A wild place he has stood at (its id), and when first.
func set_been(s: int, id: String, tick: int) -> void:
	var been: Dictionary = slot(s)["been"]
	if not been.has(id) and been.size() < BEEN_MAX:
		been[id] = tick


# ------------------------------------------------------------------ roads

## A road becomes known (walked beats told, the class is kept). False when it was known already the same way.
func know_road(s: int, id: String, klass: String, how: String, tick: int) -> bool:
	if id == "" or not (how in ROAD_HOW):
		return false
	var roads: Dictionary = slot(s)["roads"]
	var k := klass if klass in ROAD_CLASSES else "lane"
	if roads.has(id):
		var r: Dictionary = roads[id]
		if String(r["how"]) == how or String(r["how"]) == "walked":
			return false
		r["how"] = how
		r["tick"] = tick
		return true
	while roads.size() >= ROADS_MAX:
		var oldest := ""
		for rid: String in roads.keys():
			if String(roads[rid]["how"]) != "walked" and (oldest == "" or int(roads[rid]["tick"]) < int(roads[oldest]["tick"])):
				oldest = rid
		if oldest == "":
			push_warning("map_knowledge: %d roads walked, no room for %s" % [roads.size(), id])
			return false
		roads.erase(oldest)
	roads[id] = {"klass": k, "how": how, "tick": tick}
	return true


func knows_road(s: int, id: String) -> bool:
	return _slots.has(s) and (slot(s)["roads"] as Dictionary).has(id)


# ------------------------------------------------------------------ marks

## Adds or rewords a mark. m = {id, kind, pos (Vector3 or [x, z]), words, source, truth, state?, tick?}.
func mark(s: int, m: Dictionary) -> bool:
	var id := String(m.get("id", ""))
	if id == "":
		return false
	var marks: Dictionary = slot(s)["marks"]
	var row: Dictionary = marks.get(id, {})
	var p: Variant = m.get("pos", row.get("pos", [0, 0]))
	var xz: Array = [roundi((p as Vector3).x), roundi((p as Vector3).z)] if p is Vector3 else [int((p as Array)[0]), int((p as Array)[1])]
	row["id"] = id
	row["kind"] = String(m.get("kind", row.get("kind", "rumour")))
	row["pos"] = xz
	row["words"] = String(m.get("words", row.get("words", "")))
	row["source"] = String(m.get("source", row.get("source", "")))
	row["truth"] = String(m.get("truth", row.get("truth", "")))
	var state := String(m.get("state", row.get("state", "rumoured")))
	row["state"] = state if state in MARK_STATES else "rumoured"
	row["tick"] = int(m.get("tick", row.get("tick", 0)))
	row["resolved_tick"] = int(row.get("resolved_tick", -1))
	marks[id] = row
	_cap_marks(marks)
	return marks.has(id)


## Resolves a mark: outcome is true | exaggerated | false (or faded); words, when given, replace the mark's words.
func confirm(s: int, id: String, outcome: String, words := "", tick := 0) -> bool:
	var marks: Dictionary = slot(s)["marks"]
	if not marks.has(id) or not (outcome in MARK_STATES):
		return false
	var row: Dictionary = marks[id]
	row["state"] = outcome
	row["resolved_tick"] = tick
	if words != "":
		row["words"] = words
	return true


func mark_of(s: int, id: String) -> Dictionary:
	return (slot(s)["marks"] as Dictionary).get(id, {}) if _slots.has(s) else {}


func open_marks(s: int) -> int:
	var n := 0
	if _slots.has(s):
		for row: Dictionary in (slot(s)["marks"] as Dictionary).values():
			if String(row["state"]) in OPEN_STATES:
				n += 1
	return n


## Oldest resolved / faded marks go first; open marks only when nothing else is left.
func _cap_marks(marks: Dictionary) -> void:
	if fault == "no_cap":
		return
	while marks.size() > MARKS_MAX:
		var worst := ""
		var worst_key := [2, 1 << 62]
		for id: String in marks.keys():
			var row: Dictionary = marks[id]
			var open := 1 if String(row["state"]) in OPEN_STATES else 0
			var key := [open, int(row["tick"])]
			if key[0] < worst_key[0] or (key[0] == worst_key[0] and key[1] < worst_key[1]) or (key == worst_key and id < worst):
				worst = id
				worst_key = key
		marks.erase(worst)


# ------------------------------------------------------------------ notes, pins, danger

## His own; the id it got, or 0 when he has as many as the map holds (none of his is ever taken off for a new one).
func note(s: int, pos: Vector3, text: String, tick := 0, kind := "") -> int:
	var row := {"pos": [roundi(pos.x), roundi(pos.z)], "text": text, "tick": tick}
	if kind != "":
		row["kind"] = kind
	return _add_own(s, "notes", NOTES_MAX, row)


func pin(s: int, pos: Vector3, label: String, tick := 0) -> int:
	return _add_own(s, "pins", PINS_MAX, {"pos": [roundi(pos.x), roundi(pos.z)], "label": label, "tick": tick})


func unpin(s: int, id: int) -> bool:
	for list_key: String in ["pins", "notes"]:
		var list: Array = slot(s)[list_key]
		for i in list.size():
			if int((list[i] as Dictionary)["id"]) == id:
				list.remove_at(i)
				return true
	return false


func _add_own(s: int, key: String, cap: int, row: Dictionary) -> int:
	var st := slot(s)
	var list: Array = st[key]
	if list.size() >= cap:
		push_warning("map_knowledge: %d %s, no room for another" % [list.size(), key])
		return 0
	row["id"] = int(st["seq"])
	st["seq"] = int(st["seq"]) + 1
	list.append(row)
	return int(row["id"])


## Danger as last heard at pos: level 0..1, tick when it was heard. The newer word replaces the older one there.
func danger(s: int, pos: Vector3, level: float, tick: int, words := "", source := "") -> void:
	var st := slot(s)
	var d: Dictionary = st["dangers"]
	d[_square(roundi(pos.x), roundi(pos.z))] = {"pos": [roundi(pos.x), roundi(pos.z)], "level": clampf(level, 0.0, 1.0), "tick": tick, "words": words, "source": source}
	while d.size() > DANGERS_MAX:
		var oldest := ""
		var ot := 1 << 62
		for k: String in d.keys():
			if int((d[k] as Dictionary)["tick"]) < ot or (int((d[k] as Dictionary)["tick"]) == ot and k < oldest):
				ot = int((d[k] as Dictionary)["tick"])
				oldest = k
		d.erase(oldest)


## One word per 64 m square, named by the world and not by the grid.
static func _square(x: float, z: float) -> String:
	return "%d:%d" % [floori(x / 64.0), floori(z / 64.0)]


## What a danger heard at `heard_tick` with `level` is worth at `now` (half-life fading).
func danger_now(level: float, heard_tick: int, now: int) -> float:
	if fault == "no_fade":
		return level
	var age := maxi(0, now - heard_tick)
	return level * pow(0.5, float(age) / float(DANGER_HALF_LIFE_TICKS))


## Drops dangers faded below DANGER_FLOOR. Returns how many went.
func prune(s: int, now: int) -> int:
	if not _slots.has(s):
		return 0
	var d: Dictionary = slot(s)["dangers"]
	var gone: Array = []
	for k: String in d.keys():
		var r: Dictionary = d[k]
		if danger_now(float(r["level"]), int(r["tick"]), now) < DANGER_FLOOR:
			gone.append(k)
	for k: String in gone:
		d.erase(k)
	return gone.size()


# ------------------------------------------------------------------ the view the UI draws

const DEFAULT_FILTERS := {"fog": true, "roads": ["arterial", "lane", "trail"], "marks": ["rumoured", "true", "exaggerated", "false", "known"],
	"kinds": [], "notes": true, "pins": true, "danger": true, "danger_min": DANGER_FLOOR}


## A read-only view for the map (never saved). filters: DEFAULT_FILTERS keys, plus "tick" (now, for danger fading).
## {slot, fog: {cell_m, origin_m, grid, bits, revealed}, roads: [{id, klass, how}], marks: [{id, kind, x, z,
## words, source, state}], notes, pins, dangers: [{x, z, level (now), heard_tick, age_days, words}], filters}
func snapshot(s: int, filters: Dictionary = {}) -> Dictionary:
	var f := DEFAULT_FILTERS.duplicate(true)
	for k: Variant in filters.keys():
		f[k] = filters[k]
	var st: Dictionary = slot(s) if _slots.has(s) else blank()
	var now := int(f.get("tick", 0))
	var out := {"slot": s, "filters": f}
	if bool(f["fog"]):
		out["fog"] = {"cell_m": CELL_M, "origin_m": ORIGIN_M, "grid": GRID, "bits": (st["fog"] as PackedByteArray).duplicate(), "revealed": int(st["revealed"])}
	var roads: Array = []
	var rids: Array = (st["roads"] as Dictionary).keys()
	rids.sort()
	for id: String in rids:
		var r: Dictionary = st["roads"][id]
		if String(r["klass"]) in (f["roads"] as Array):
			roads.append({"id": id, "klass": String(r["klass"]), "how": String(r["how"])})
	out["roads"] = roads
	var marks: Array = []
	var mids: Array = (st["marks"] as Dictionary).keys()
	mids.sort()
	var kinds: Array = f["kinds"]
	for id: String in mids:
		var m: Dictionary = st["marks"][id]
		if not (String(m["state"]) in (f["marks"] as Array)) or (not kinds.is_empty() and not (String(m["kind"]) in kinds)):
			continue
		marks.append({"id": id, "kind": String(m["kind"]), "x": int(m["pos"][0]), "z": int(m["pos"][1]), "words": String(m["words"]),
			"source": String(m["source"]), "state": String(m["state"])})
	out["marks"] = marks
	out["notes"] = (st["notes"] as Array).duplicate(true) if bool(f["notes"]) else []
	out["pins"] = (st["pins"] as Array).duplicate(true) if bool(f["pins"]) else []
	var dangers: Array = []
	if bool(f["danger"]):
		var dk: Array = (st["dangers"] as Dictionary).keys()
		dk.sort()
		for k: String in dk:
			var d: Dictionary = st["dangers"][k]
			var lv := danger_now(float(d["level"]), int(d["tick"]), now)
			if lv >= float(f["danger_min"]):
				dangers.append({"x": int(d["pos"][0]), "z": int(d["pos"][1]), "level": lv, "heard_tick": int(d["tick"]),
					"age_days": maxi(0, now - int(d["tick"])) / TICKS_PER_DAY, "words": String(d["words"])})
	out["dangers"] = dangers
	return out


## The snapshot's marks, pins, notes and dangers as world-metre pins {label, x, z, kind} for the map screen
## (LivingValley._map_world_pins puts them on its chart; the PC's UI lane draws them).
func world_pins(s: int, now: int) -> Array:
	var snap := snapshot(s, {"fog": false, "tick": now})
	var out: Array = []
	for m: Dictionary in snap["marks"]:
		out.append({"label": String(m["words"]), "x": float(m["x"]), "z": float(m["z"]), "kind": "rumour_" + String(m["state"])})
	for p: Dictionary in snap["pins"]:
		out.append({"label": String(p["label"]), "x": float(p["pos"][0]), "z": float(p["pos"][1]), "kind": "pin"})
	for n: Dictionary in snap["notes"]:
		out.append({"label": String(n["text"]), "x": float(n["pos"][0]), "z": float(n["pos"][1]), "kind": "note"})
	for d: Dictionary in snap["dangers"]:
		out.append({"label": String(d["words"]), "x": float(d["x"]), "z": float(d["z"]), "kind": "danger"})
	return out


# ------------------------------------------------------------------ GameSession subsystem (PLYR, per slot)

func save_chunk_tag() -> String:
	return "PLYR"


func save_chunk_scope() -> String:
	return "slot"


func on_join_slot(_s: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(s: int) -> void:
	_slots.erase(s)


func to_dict(s: int = -1) -> Dictionary:
	if s < 0 or not _slots.has(s):
		return {}
	var st: Dictionary = _slots[s]
	var dangers: Dictionary = {}
	for k: String in (st["dangers"] as Dictionary).keys():
		var d: Dictionary = (st["dangers"][k] as Dictionary).duplicate(true)
		d["level_milli"] = roundi(float(d["level"]) * 1000.0)
		d.erase("level")
		dangers[k] = d
	var w := _window(st["fog"])
	var out := {"schema_version": SCHEMA_VERSION, "fog": Marshalls.raw_to_base64(_cut(st["fog"], w)),
		"fog_window": {"cell_m": roundi(CELL_M), "origin_m": [roundi(ORIGIN_M + w.position.x * CELL_M), roundi(ORIGIN_M + w.position.y * CELL_M)], "size": [w.size.x, w.size.y]},
		"revealed": int(st["revealed"]),
		"roads": (st["roads"] as Dictionary).duplicate(true), "marks": (st["marks"] as Dictionary).duplicate(true),
		"notes": (st["notes"] as Array).duplicate(true), "pins": (st["pins"] as Array).duplicate(true), "dangers": dangers, "seq": int(st["seq"])}
	if not (st["been"] as Dictionary).is_empty():
		out["been"] = (st["been"] as Dictionary).duplicate()
	return out


## Loads a slot; a malformed section is refused whole (the slot keeps what it had).
func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	if not (s is int):
		return {"ok": false, "error": "PLYR.map_knowledge needs a slot"}
	var si := int(s)
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].map_knowledge is not a Dictionary" % si}
	var dd: Dictionary = d
	if dd.is_empty():
		_slots.erase(si)
		return {"ok": true, "error": ""}
	var bad := func(what: String) -> Dictionary:
		return {"ok": false, "error": "PLYR[%d].map_knowledge: %s" % [si, what]}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION:
		return bad.call("bad schema")
	if not (dd.get("fog") is String):
		return bad.call("fog missing")
	var seen := Marshalls.base64_to_raw(String(dd["fog"]))
	var win: Variant = dd.get("fog_window", {"cell_m": CELL_M, "origin_m": [FIRST_ORIGIN_M, FIRST_ORIGIN_M], "size": [FIRST_GRID, FIRST_GRID]})
	if not (win is Dictionary) or not _xz_ok((win as Dictionary).get("origin_m")) or not _xz_ok((win as Dictionary).get("size")) or roundi(float((win as Dictionary).get("cell_m", 0))) != roundi(CELL_M):
		return bad.call("fog window malformed")
	var at := cell_of(float(win["origin_m"][0]), float(win["origin_m"][1]))
	var span := Vector2i(int(win["size"][0]), int(win["size"][1]))
	if span.x < 0 or span.y < 0 or span.x % 8 != 0 or posmod(at.x, 8) != 0 or span.x > 1 << 14 or span.y > 1 << 14:
		return bad.call("fog window malformed")
	if seen.size() != span.x / 8 * span.y:
		return bad.call("fog is %d bytes, not %d" % [seen.size(), span.x / 8 * span.y])
	var fog := _lay(seen, Rect2i(at, span))
	if _popcount(fog) != _popcount(seen):
		push_warning("map_knowledge: the save has seen more than the map's grid holds; what lies beyond it is left out")
	if dd.has("fog_far"):
		var far := Marshalls.base64_to_raw(String(dd["fog_far"])) if dd["fog_far"] is String else PackedByteArray()
		if far.size() != FIRST_GRID * FIRST_GRID / 8:
			return bad.call("the rim's fog is %d bytes, not %d" % [far.size(), FIRST_GRID * FIRST_GRID / 8])
		for i in FIRST_GRID * FIRST_GRID:
			if (far[i >> 3] >> (i & 7)) & 1 == 1:
				var c := cell_of(FAR_ORIGIN_M + (i % FIRST_GRID) * FAR_CELL_M, FAR_ORIGIN_M + (i / FIRST_GRID) * FAR_CELL_M)
				for q: Vector2i in [c, c + Vector2i(1, 0), c + Vector2i(0, 1), c + Vector2i.ONE]:
					var b := q.y * GRID + q.x
					fog[b >> 3] |= 1 << (b & 7)
	for k: String in ["roads", "marks", "dangers"]:
		if not (dd.get(k) is Dictionary):
			return bad.call(k + " is not a Dictionary")
	for k: String in ["notes", "pins"]:
		if not (dd.get(k) is Array):
			return bad.call(k + " is not an Array")
	var roads: Dictionary = {}
	for id: Variant in (dd["roads"] as Dictionary).keys():
		var r: Variant = dd["roads"][id]
		if not (r is Dictionary) or not (String((r as Dictionary).get("klass", "")) in ROAD_CLASSES) or not (String((r as Dictionary).get("how", "")) in ROAD_HOW):
			return bad.call("road %s malformed" % str(id))
		roads[String(id)] = {"klass": String(r["klass"]), "how": String(r["how"]), "tick": int(r.get("tick", 0))}
	var marks: Dictionary = {}
	for id: Variant in (dd["marks"] as Dictionary).keys():
		var m: Variant = dd["marks"][id]
		if not (m is Dictionary) or not (String((m as Dictionary).get("state", "")) in MARK_STATES) or not _xz_ok((m as Dictionary).get("pos")):
			return bad.call("mark %s malformed" % str(id))
		var mm: Dictionary = m
		marks[String(id)] = {"id": String(id), "kind": String(mm.get("kind", "rumour")), "pos": [int(mm["pos"][0]), int(mm["pos"][1])],
			"words": String(mm.get("words", "")), "source": String(mm.get("source", "")), "truth": String(mm.get("truth", "")),
			"state": String(mm["state"]), "tick": int(mm.get("tick", 0)), "resolved_tick": int(mm.get("resolved_tick", -1))}
	var own := {}
	for k: String in ["notes", "pins"]:
		var list: Array = []
		for e: Variant in dd[k]:
			if not (e is Dictionary) or not _xz_ok((e as Dictionary).get("pos")):
				return bad.call(k + " entry malformed")
			var ed: Dictionary = e
			var row := {"id": int(ed.get("id", 0)), "pos": [int(ed["pos"][0]), int(ed["pos"][1])], "tick": int(ed.get("tick", 0))}
			row["text" if k == "notes" else "label"] = String(ed.get("text" if k == "notes" else "label", ""))
			if k == "notes" and String(ed.get("kind", "")) != "":
				row["kind"] = String(ed["kind"])
			list.append(row)
		own[k] = list
	var dangers: Dictionary = {}
	for key: Variant in (dd["dangers"] as Dictionary).keys():
		var dv: Variant = dd["dangers"][key]
		if not (dv is Dictionary) or not _xz_ok((dv as Dictionary).get("pos")):
			return bad.call("danger %s malformed" % str(key))
		var dz: Dictionary = dv
		dangers[_square(float(dz["pos"][0]), float(dz["pos"][1]))] = {"pos": [int(dz["pos"][0]), int(dz["pos"][1])], "level": clampf(float(dz.get("level_milli", 0)) / 1000.0, 0.0, 1.0),
			"tick": int(dz.get("tick", 0)), "words": String(dz.get("words", "")), "source": String(dz.get("source", ""))}
	var been := {}
	if not (dd.get("been", {}) is Dictionary) or (dd.get("been", {}) as Dictionary).size() > BEEN_MAX:
		return bad.call("been malformed")
	for id: Variant in dd.get("been", {}):
		been[String(id)] = int(dd["been"][id])
	if marks.size() > MARKS_MAX or (own["notes"] as Array).size() > NOTES_MAX or (own["pins"] as Array).size() > PINS_MAX or dangers.size() > DANGERS_MAX or roads.size() > ROADS_MAX:
		return bad.call("over its bounds")
	_slots[si] = {"fog": fog, "revealed": _popcount(fog), "roads": roads, "marks": marks, "notes": own["notes"],
		"pins": own["pins"], "dangers": dangers, "been": been, "seq": maxi(1, int(dd.get("seq", 1)))}
	return {"ok": true, "error": ""}


## The cells that hold all he has seen, whole bytes across.
static func _window(fog: PackedByteArray) -> Rect2i:
	var row := GRID / 8
	var lo := Vector2i(row, GRID)
	var hi := Vector2i(-1, -1)
	for z in GRID:
		var line := fog.slice(z * row, (z + 1) * row)
		if line.count(0) == row:
			continue
		lo.y = mini(lo.y, z)
		hi.y = z
		for x in row:
			if line[x] != 0:
				lo.x = mini(lo.x, x)
				hi.x = maxi(hi.x, x)
	return Rect2i(lo.x * 8, lo.y, (hi.x - lo.x + 1) * 8, hi.y - lo.y + 1) if hi.x >= 0 else Rect2i(GRID / 2, GRID / 2, 0, 0)


static func _cut(fog: PackedByteArray, w: Rect2i) -> PackedByteArray:
	var out := PackedByteArray()
	for z in range(w.position.y, w.end.y):
		out.append_array(fog.slice((z * GRID + w.position.x) / 8, (z * GRID + w.end.x) / 8))
	return out


## The window's bits on this grid; what lies outside it is left out.
static func _lay(seen: PackedByteArray, w: Rect2i) -> PackedByteArray:
	var fog := PackedByteArray()
	fog.resize(FOG_BYTES)
	var row := w.size.x / 8
	var x0 := floori(w.position.x / 8.0)
	for z in w.size.y:
		var gz := w.position.y + z
		if gz < 0 or gz >= GRID:
			continue
		for x in row:
			var gx := x0 + x
			if gx >= 0 and gx < GRID / 8:
				fog[gz * GRID / 8 + gx] = seen[z * row + x]
	return fog


static func _popcount(bytes: PackedByteArray) -> int:
	var n := 0
	for b in bytes:
		var x := b
		while x != 0:
			n += x & 1
			x >>= 1
	return n


static func _xz_ok(p: Variant) -> bool:
	return p is Array and (p as Array).size() == 2 and ((p as Array)[0] is float or (p as Array)[0] is int) and ((p as Array)[1] is float or (p as Array)[1] is int)


func state_hash(s: int) -> String:
	return RealmRng.hash_variant(to_dict(s))
