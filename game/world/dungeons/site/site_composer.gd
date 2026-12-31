class_name SiteComposer
extends RefCounted
## Lays a whole dungeon out as an author would (DUNGEON_DIRECTION sections 2, 3 and 7), and writes it down as the SAME document a place
## laid out by hand has (SitePreset). Everything after that (builder, checks, riddles, lords, save, lights) reads it like any other.
##   id_of(idea, seed) / parts(id)   "made_<idea>_<seed>": the name says all, so nothing of the place is kept but its name
##   doc(id)                         the document ({} for a name it does not know)
## It takes an idea (one thing he does with his hands), the frame that idea wants (rooms by beat, ways, windows, links), and for each room one of
## the rows of its beat in the place's group (dead, wet, rock): form, stone, light, the one large thing it is known by. No row twice in a
## place while another is left. All of it stands in the theme's dungeons/composer.json. Pure, worker-safe, no raw RNG, no nouns.

const SUB := "dungeons/composer.json"
const HEAD := "made_"
const K_MADE := 0x3AD3
const DOOR_FREE := 12                    # voxels a thing by the wall keeps from the edge of a way
const UNSIDED := ["dais", "sunk", "heap", "ashring", "lamptree", "windmast", "bier_hung", "coffin_hung", "cage", "mound", "dead", "bowl", "drip", "crown", "wax", "coil", "block",      # theme-lint: ok (shape id of SiteShapes, not shown)
	"cavein", "nest", "web", "root", "net", "fall", "daylight", "offerings"]
const RELIEF := ["dais", "sunk"]         # floor, not a thing: others stand on it
const ALOFT := ["cage", "crown", "bier_hung", "coffin_hung", "web", "net"]      # theme-lint: ok (shape id of SiteShapes, not shown)
const MIDDLE := ["banquet", "wagon", "boat", "sunk", "root", "ribs", "fall"]      # what takes the middle of a quiet room for itself; theme-lint: ok (shape id of SiteShapes, not shown)
const OUT := {"n": "s", "s": "n", "e": "w", "w": "e"}


static func data() -> Dictionary:
	var v: Variant = SiteDungeonBuilder.data(ThemeData.resolve_rel(SUB))
	return SiteDungeonRoster._ints(v) as Dictionary if v is Dictionary else {}


static func id_of(idea: String, seed_v: int) -> String:
	return "%s%s_%d" % [HEAD, idea, seed_v]


static func parts(id: String) -> Dictionary:
	if not id.begins_with(HEAD):
		return {}
	var s := id.trim_prefix(HEAD)
	var at := s.rfind("_")
	if at < 1 or not s.substr(at + 1).is_valid_int():
		return {}
	return {idea = s.substr(0, at), seed = int(s.substr(at + 1))}


static func doc(id: String) -> Dictionary:
	var w := parts(id)
	var C := data()
	if w.is_empty() or not (C.get("ideas", {}) as Dictionary).has(String(w.idea)):
		return {}
	return compose(C, String(w.idea), int(w.seed))


static func compose(C: Dictionary, idea: String, seed_v: int) -> Dictionary:
	var I: Dictionary = (C.ideas as Dictionary)[idea]
	var F: Dictionary = (C.frames as Dictionary)[String(I.frame)]
	var G: Dictionary = (C.groups as Dictionary)[String(I.group)]
	var R := SiteRng.new(seed_v, K_MADE)
	var flips: Array = [R.chance(0.5), R.chance(0.5)]        # one level may lie the other way round (north for south)
	var used := {}
	var by_beat := {}                                        # beat -> [room names]
	var levels: Array = []
	var packs: Array = []
	var locks := 0
	for li in (F.levels as Array).size():
		var A: Dictionary = (F.levels as Array)[li]
		var rooms := {}
		var deep := int((A.size as Array)[2])
		for nm: String in A.rooms:
			var s: Dictionary = (A.rooms as Dictionary)[nm]
			var row := _row(G, String(s.beat), used, R)
			rooms[nm] = _room(G, s, row, deep, bool(flips[li]))
			(by_beat.get_or_add(String(s.beat), []) as Array).append(nm)
		var edges: Array = []
		if int(G.get("rough", 0)) > 0:                           # (props and rock take from the height of the least room too)
			for r0: Dictionary in rooms.values():
				r0["ceil"] = maxi(int(r0.ceil), 48)
		for e0: Dictionary in A.edges:
			var e := _turned(e0, deep, A.rooms) if bool(flips[li]) else e0.duplicate(true)
			if e.has("lock"):
				var key := _of_beat(rooms, String(e.lock))
				e["lock"] = {id = "lock%d" % locks, kind = "seal" if String(e.kind) == "door" else "lever", key = key}
				locks += 1
			if bool(e.get("secret", false)):
				e["secret"] = {id = "sec0", room = String(e.b), tell = "draught"}
			var rough := int(G.get("rough", 0))                  # (bare rock comes in from both sides of a way and from over it)
			if rough > 0:
				var least := mini(int((rooms[String(e.a)] as Dictionary).ceil), int((rooms[String(e.b)] as Dictionary).ceil)) - 2
				e["w"] = int(e.w) + rough
				e["h"] = maxi(int(e.get("h", 48)), mini(int(e.get("h", 48)) + rough, least))
			if e.has("out"):
				e["from"] = e.out
				e.erase("out")
			edges.append(e)
		var L := {name = String((((C.get("words", {}) as Dictionary).get(idea, {}) as Dictionary).get("floors", ["", ""]) as Array)[li]), size = A.size, entry = A.entry, exit = A.exit, rooms = rooms, edges = edges}
		for k: String in ["views", "voids"]:
			if A.has(k):
				L[k] = (A[k] as Array).map(func(v: Dictionary) -> Dictionary: return _box(v, deep, bool(flips[li])))
		levels.append(L)
	var pieces: Array = []
	var riddles: Array = []
	var posts := {rests = [], loads = []}
	for L2: Dictionary in levels:
		var doors := _doors(L2)
		for nm2: String in L2.rooms:
			var rm: Dictionary = (L2.rooms as Dictionary)[nm2]
			var beat := String(rm.beat)
			var kept: Array = []                                 # what must stay free: [x, z, reach]
			if I.get(beat) is Dictionary:
				riddles.append(_riddle(I[beat], beat, nm2, rm, doors[nm2], kept, R))
			if nm2 == String(F.get("fire", "")):
				(posts.rests as Array).append(_fire(nm2, rm, doors[nm2], kept))
			if nm2 == String(F.get("hearth", "")):                # before the lord's door: it burns always, and he goes in whole
				(posts.rests as Array).append(_fire(nm2, rm, doors[nm2], kept).merged({hearth = true}))
			var H: Dictionary = I.get("hung", {})
			if nm2 == String(H.get("by", "")):
				(posts.loads as Array).append(_hung(H, rm, (L2.rooms as Dictionary)[String(H.over)], kept))
			if beat == "lord":
				pieces = _hall(String(I.lord), rm, kept, rm.shapes)
			_great(rm, doors[nm2], kept)
			_room_to_move(rm, doors[nm2], kept)
			if nm2 == String(L2.get("entry", "")) and is_same(L2, levels[0]):      # the stair back to the daylight, never where a draw would put it
				_ladder_place(rm, doors[nm2], kept, "surface")
			if F.has("short") and nm2 == String(F.short[0]):
				_ladder_place(rm, doors[nm2], kept, "ladder")
			for lk: Array in F.links:                              # and the ropes out of the lord's hall, at both their ends
				if String(lk[2]) == "lift" and nm2 in [String(lk[0]), String(lk[1])]:
					_ladder_place(rm, doors[nm2], kept, "lift")
			_dress(rm, doors[nm2], kept, R)
			_scene(G, nm2, rm, packs, R)
	for L3: Dictionary in levels:
		for nm3: String in L3.rooms:
			var rm3: Dictionary = (L3.rooms as Dictionary)[nm3]
			for k3: String in ["beat", "play", "rows", "great", "shift", "ways", "great_at"]:
				rm3.erase(k3)
	return _document(C, I, F, idea, seed_v, levels, packs, riddles, pieces, by_beat, posts)


## A fire to rest by that brings nobody: by a wall, away from the ways and from the riddle.
static func _fire(nm: String, rm: Dictionary, doors: Array, kept: Array) -> Dictionary:
	for side: String in ["s", "n", "w", "e"]:
		for share: float in [0.6, -0.6, 0.35, -0.35]:
			var along := int(float(rm.half[0] if side in ["n", "s"] else rm.half[1]) * share)
			var p := _by_wall(rm, side, along, 26)
			if _free(doors, side, along, 16) and _clear(kept, int(p[0]), int(p[1]), 26):
				kept.append([p[0], p[1], 18])
				return {room = nm, at = [p[0], p[1]], alone = true}
	return {room = nm, alone = true}


## Stones on a rope over the round of whoever walks the far side of a gap (SiteHungLoad), let go from this side.
static func _hung(H: Dictionary, rm: Dictionary, far: Dictionary, kept: Array) -> Dictionary:
	var east := int(far.at[0]) > int(rm.at[0])
	var to := 1 if east else -1
	var u := int(int(far.half[0]) * 0.55)
	var x := int(far.at[0]) - u / 2                               # (where _scene has him walk)
	var z := int(far.at[1]) + 40
	var rope := [int(rm.at[0]) + to * (int(rm.half[0]) - 12), int(rm.at[1]) + 52]
	kept.append([rope[0], rope[1], 14])
	var edge := int(far.at[0]) - to * int(far.half[0])
	return {id = "bale", room = String(H.over), by = String(H.by), at = rope, over = [x, z], hang = 46, roof = int(far.ceil) - 4, r_m = 1.1, share = 1.2,
		roll = [[edge + to * 2, int(far.floor) + 9, z], [edge - to * 14, int(H.bottom) + 9, z]], words = (H.words as Dictionary).duplicate()}


## One of the beat's rows, one this place has not had while there is one.
static func _row(G: Dictionary, beat: String, used: Dictionary, R: SiteRng) -> Dictionary:
	var all: Array = G[beat]
	var left: Array = range(all.size()).filter(func(i: int) -> bool: return not used.has("%s%d" % [beat, i]))
	var i: int = R.pick(left if not left.is_empty() else range(all.size()))
	used["%s%d" % [beat, i]] = true
	return all[i]


static func _room(G: Dictionary, s: Dictionary, row: Dictionary, deep: int, turn: bool) -> Dictionary:
	var at: Array = [int(s.at[0]), deep - int(s.at[1]) if turn else int(s.at[1])]
	var roles := {"threshold": "entrance", "promise": "hall", "lesson": "lever", "trial": "lever", "mastery": "lever", "lord": "boss", "hoard": "reward",
		"side": "side", "secret": "secret", "down": "stair_down", "up": "stair_up", "quiet": "set_piece"}
	var shape := String(s.get("shape", row.get("shape", "rect")))
	var niches := int(row.get("niches", 0))
	var stone: Array = (G.stone as Array)[int(row.get("stone", 0))]
	var half: Array = (s.half as Array).duplicate()
	var high := int(s.ceil)
	if row.has("trim"):                                          # a small room is small, so that a great one is great: [half x, half z, height], 0 the frame's own
		var tr: Array = row.trim
		for i in 2:
			if int(tr[i]) > 0:
				half[i] = mini(int(half[i]), int(tr[i]))
		if int(tr[2]) > 0:
			high = int(tr[2])
	if shape == "round" and not s.has("shape"):
		half = [mini(int(half[0]), int(half[1])), mini(int(half[0]), int(half[1]))]
	var out := {at = at, half = half, floor = int(s.floor), ceil = high, shape = shape, role = String(roles.get(String(s.beat), "room")),
		purpose = String(row.get("purpose", "")), label = String(row.label), bare = true, fine = true, features = row.get("features", []), skin = {"wall": stone, "niches": niches},
		beat = String(s.beat), play = String(row.get("play", "")), rows = row.shapes, shapes = []}
	if row.has("great"):
		out["great"] = row.great
	if s.has("steps"):
		var side := String((s.steps as Dictionary).side)
		out["steps"] = {side = _across(side) if turn else side, rise = int((s.steps as Dictionary).rise)}
	var li: Dictionary = row.light
	var light := {fill = li.fill}
	var from := String((out.steps as Dictionary).side) if out.has("steps") else "w"
	light["glow"] = (li.glow as Array).map(func(g0: Array) -> Array:
		var g := g0.duplicate()                                  # (written for one who comes in by the west)
		if from == "e":
			g[0] = 1.0 - float(g0[0])
		elif from in ["n", "s"]:
			g[0] = g0[2]
			g[2] = g0[0] if from == "n" else 1.0 - float(g0[0])
		return [int(at[0]) + roundi(float(half[0]) * (2.0 * float(g[0]) - 1.0)), roundi(clampf(float(high) * float(g[1]), 20.0, float(high) - 6.0)),
			int(at[1]) + roundi(float(half[1]) * (2.0 * float(g[2]) - 1.0)), String(g[3]), float(g[4]), int(g[5])])
	if li.has("sky"):                                            # a hole in the roof: over the middle, or [half its width, across, along]
		var sk: Array = li.sky if li.sky is Array else [li.sky, 0.5, 0.5]
		light["sky"] = [[int(at[0]) + roundi(int(half[0]) * (2.0 * float(sk[1]) - 1.0)), int(at[1]) + roundi(int(half[1]) * (2.0 * float(sk[2]) - 1.0)), mini(int(sk[0]), mini(int(half[0]), int(half[1])) * 2 / 3)]]
	if String(s.beat) in ["down", "up"]:
		light["link"] = ["ffb468", 3.0, 9] if String(s.beat) == "down" else ["9fc4ff", 2.6, 9]
	out["light"] = light
	return out


static func _across(side: String) -> String:
	return String(OUT[side]) if side in ["n", "s"] else side


## A way of a level laid the other way round. Along an east or a west wall north is south now; along the others nothing moves.
static func _turned(e0: Dictionary, deep: int, slots: Dictionary) -> Dictionary:
	var e := e0.duplicate(true)
	for k: String in ["a", "b"]:
		if e.has("side_" + k):
			e["side_" + k] = _across(String(e["side_" + k]))
		# without a side of its own the way goes by the line between the rooms: only one that leaves by east or west has its place mirrored
		if e.has("at_" + k) and (_by_x(slots[String(e.a)], slots[String(e.b)]) if not e.has("side_" + k) else String(e["side_" + k]) in ["e", "w"]):
			e["at_" + k] = -int(e["at_" + k])
	if e.has("via"):
		e["via"] = (e.via as Array).map(func(q: Array) -> Array: return [int(q[0]), deep - int(q[1])])
	return e


## Do two rooms face each other east to west (as SitePreset.route has it)?
static func _by_x(a: Dictionary, b: Dictionary) -> bool:
	return absi(int(a.at[0]) - int(b.at[0])) - int(a.half[0]) - int(b.half[0]) >= absi(int(a.at[1]) - int(b.at[1])) - int(a.half[1]) - int(b.half[1])


static func _box(v0: Dictionary, deep: int, turn: bool) -> Dictionary:
	var v := v0.duplicate(true)
	if turn:
		var a := deep - int(v.hi[2])
		v.hi[2] = deep - int(v.lo[2])
		v.lo[2] = a
	return v


static func _of_beat(rooms: Dictionary, beat: String) -> String:
	for nm: String in rooms:
		if String((rooms[nm] as Dictionary).beat) == beat:
			return nm
	return ""


## Where the ways come in: room -> [[side, along (voxels from the wall's middle), half the way's width], ...]. A window counts as a way.
static func _doors(L: Dictionary) -> Dictionary:
	var out := {}
	var box := {}
	for nm: String in L.rooms:
		out[nm] = []
		var r: Dictionary = (L.rooms as Dictionary)[nm]
		box[nm] = {lo = Vector3i(int(r.at[0]) - int(r.half[0]), int(r.floor), int(r.at[1]) - int(r.half[1])), hi = Vector3i(int(r.at[0]) + int(r.half[0]), int(r.floor) + 50, int(r.at[1]) + int(r.half[1])),
			floor_y = int(r.floor)}
	for e: Dictionary in L.edges:
		var way := SitePreset.route(box[String(e.a)], box[String(e.b)], e, int(e.w))
		for end: Array in [[String(e.a), way[0]], [String(e.b), way[way.size() - 1]]]:
			(out[end[0]] as Array).append(_door_of(box[end[0]], end[1], int(e.w) / 2))
	for v: Dictionary in L.get("views", []):
		var mid := (Vector3(int(v.lo[0]), 0, int(v.lo[2])) + Vector3(int(v.hi[0]), 0, int(v.hi[2]))) * 0.5
		for nm2: String in [String(v.from), String(v.to)]:
			var b: Dictionary = box[nm2]
			var q := Vector3i(clampi(int(mid.x), (b.lo as Vector3i).x, (b.hi as Vector3i).x), 0, clampi(int(mid.z), (b.lo as Vector3i).z, (b.hi as Vector3i).z))
			var wide := (int(v.hi[0]) - int(v.lo[0])) if q.z in [(b.lo as Vector3i).z, (b.hi as Vector3i).z] else (int(v.hi[2]) - int(v.lo[2]))
			(out[nm2] as Array).append(_door_of(b, q, wide / 2))
	return out


static func _door_of(b: Dictionary, q: Vector3i, w: int) -> Array:
	var lo: Vector3i = b.lo
	var hi: Vector3i = b.hi
	if q.z == lo.z or q.z == hi.z:
		return ["n" if q.z == lo.z else "s", q.x - (lo.x + hi.x) / 2, w]
	return ["w" if q.x == lo.x else "e", q.z - (lo.z + hi.z) / 2, w]


# ------------------------------------------------------------------ dressing

## How far the wall `side` stands from the room's middle at `along`; 0 where there is none.
static func _reach(rm: Dictionary, side: String, along: float) -> int:
	var ns := side in ["n", "s"]
	var h := float(rm.half[1] if ns else rm.half[0])
	var w := float(rm.half[0] if ns else rm.half[1])
	var k := absf(along) / w
	if k >= 1.0:
		return 0
	match String(rm.shape):
		"round", "blob":
			return int(h * sqrt(1.0 - k * k) * (0.86 if String(rm.shape) == "blob" else 1.0))
		"octagon":
			return int(h * minf(1.0, 1.42 - k))
		"cross":
			return int(h) if k < 0.5 else int(h * 0.5)
	return int(h)


## The spot `inset` voxels in from the wall: [x, z, which way it faces].
static func _by_wall(rm: Dictionary, side: String, along: int, inset: int) -> Array:
	var d := _reach(rm, side, along) - inset
	var v: Vector2i = SiteShapes.SIDES[side]
	return [int(rm.at[0]) + (v.x * d if v.x != 0 else along), int(rm.at[1]) + (v.y * d if v.y != 0 else along), String(OUT[side])]


static func _wide(what: String, extra: Array) -> int:
	match what:
		"pipe": return int(extra[1]) / 2
		"cloth": return int(extra[1]) / 2 + 4 if extra.size() > 1 else 22
		"wheel": return int(extra[0]) + 4
		"crates", "coffin", "berth": return 20
		"harness", "prop": return 18
		"fallen", "boat": return 34
		"bearer": return 14
		"arms": return int(extra[0]) * 15 + 4
		"goods": return 26
	return 11


static func _free(doors: Array, side: String, along: int, wide: int) -> bool:
	for d: Array in doors:
		if String(d[0]) == side and absi(int(d[1]) - along) < int(d[2]) + wide + (DOOR_FREE if wide < 40 else 2):
			return false
	return true


## The great thing along one whole wall ([what, how deep, how wide, ...]): the wall where nobody comes in, the farthest from the ways. Where the
## room is fought in, the floor of the fight lies that much off the middle.
static func _great(rm: Dictionary, doors: Array, kept: Array) -> void:
	if not rm.has("great"):
		return
	var q: Array = rm.great
	var deep := int(q[1])
	var wide := int(q[2])
	var fought := String(rm.beat) in ["fight", "watch", "promise"]
	var best := ""
	var most := -1.0
	for side: String in (["s", "n", "e", "w"] if String(rm.beat) == "threshold" else ["n", "s", "e", "w"]):      # (the ladder of the short way stands by the north wall)
		if String(rm.beat) == "threshold" and doors.any(func(d0: Array) -> bool: return String(d0[0]) == String(OUT[side])):
			continue                                             # (there the stair comes down that he came in by)
		var ns := side in ["n", "s"]
		var spare := int(rm.half[1] if ns else rm.half[0]) - DungeonSpace.FIGHT_R - 2
		if int(rm.half[0] if ns else rm.half[1]) * 2 < wide + 12 or (fought and spare * 2 < deep):
			continue
		var p := _by_wall(rm, side, 0, deep / 2 + 2)
		if not _free(doors, side, 0, wide / 2) or not _strip_clear(kept, p, wide / 2 if ns else deep / 2, deep / 2 if ns else wide / 2):
			continue
		var far := 1000.0
		for d: Array in doors:
			var w := _by_wall(rm, String(d[0]), int(d[1]), 0)
			far = minf(far, Vector2(int(w[0]) - int(p[0]), int(w[1]) - int(p[1])).length())
		if far > most:
			most = far
			best = side
			if String(rm.beat) == "threshold":
				break                                                # (the first that is free: the farthest is the ladder's)
	if best == "":
		return
	var at := _by_wall(rm, best, 0, deep / 2 + 2)
	rm["great_at"] = [best, deep, int(_by_wall(rm, best, 0, 0)[0]), int(_by_wall(rm, best, 0, 0)[1])]
	(rm.shapes as Array).append([String(q[0]), at[0], at[1], at[2], wide] + q.slice(3))
	if String(q[0]) == "ship":                                   # he stands in the breach of her bow and looks out
		var s := _by_wall(rm, best, 0, 78)
		var way: Vector2i = -(SiteShapes.SIDES[best] as Vector2i)
		rm["seat"] = [s[0], s[1], roundi(rad_to_deg(atan2(way.x, way.y)))]
		var bed := _by_wall(rm, best, 0, 45)
		var mast := _by_wall(rm, best, 0, 22)
		rm["ship"] = {bed = [bed[0], bed[1]], out = [s[0], s[1]], mast = [mast[0], mast[1]], way = [way.x, way.y], wide = wide}
	for k in range(-1, 2):
		var a := _by_wall(rm, best, k * wide / 3, deep / 2 + 2)
		kept.append([a[0], a[1], deep / 2 + 2])
	if fought:
		var v: Vector2i = SiteShapes.SIDES[best]
		var ns2 := best in ["n", "s"]
		var spare2 := int(rm.half[1] if ns2 else rm.half[0]) - DungeonSpace.FIGHT_R - 2
		rm["shift"] = [-v.x * spare2, -v.y * spare2]


## Where the ladder of the short way comes up (or the stair to the daylight, `surface`: it takes more floor): by a wall that neither the
## ways nor the great thing want, and nothing is set before it.
static func _ladder_place(rm: Dictionary, doors: Array, kept: Array, what: String) -> void:
	var stair := what == "surface"
	var r := 24 if stair else 14
	var taken := String((rm.great_at as Array)[0]) if rm.has("great_at") else ""
	for side: String in ["n", "s", "w", "e"]:
		if side == taken or side == String((rm.get("steps", {}) as Dictionary).get("side", "")):
			continue
		for share: float in [-0.35, 0.35, 0.0, -0.6, 0.6]:
			var along := int(int(rm.half[0] if side in ["n", "s"] else rm.half[1]) * share)
			var p := _by_wall(rm, side, along, 17 if stair else 10)
			if _free(doors, side, along, r) and _clear(kept, int(p[0]), int(p[1]), r):
				rm[what] = [p[0], p[1]]
				kept.append([p[0], p[1], r + 6])
				return


## What stays free in every room: a step inside each way in, and the floor a fight wants where somebody is met (DungeonSpace).
static func _room_to_move(rm: Dictionary, doors: Array, kept: Array) -> void:
	for d: Array in doors:
		var p := _by_wall(rm, String(d[0]), int(d[1]), 14)
		kept.append([p[0], p[1], int(d[2])])
		(rm.get_or_add("ways", []) as Array).append(kept[-1])
	var beat := String(rm.beat)
	if beat == "quiet" and not (rm.rows as Array).any(func(q: Array) -> bool: return q.size() > 1 and String(q[0]) in MIDDLE):
		kept.append([int(rm.at[0]), int(rm.at[1]), 14])
	elif beat == "lord":                                        # where he stands and waits: over against the stair
		var seat := _by_wall(rm, String(OUT[String((rm.get("steps", {}) as Dictionary).get("side", "w"))]), 0, 40)
		kept.append([seat[0], seat[1], 30])
		kept.append([int(rm.at[0]), int(rm.at[1]), 24])
	elif beat in ["fight", "watch"] or (beat == "promise" and mini(int(rm.half[0]), int(rm.half[1])) >= DungeonSpace.FIGHT_R + 6):
		var off := maxi(0, int(rm.half[1]) - DungeonSpace.FIGHT_R - 2) if beat == "watch" else 0        # (the watch has its great wheel at one end)
		var by: Array = rm.get("shift", [0, 0])
		kept.append([int(rm.at[0]) + int(by[0]), int(rm.at[1]) - off + int(by[1]), DungeonSpace.FIGHT_R + 2, true])


## The free spot nearest to where a thing should stand, `r` about it: [x, z], [] when the room has none.
static func _beside(kept: Array, rm: Dictionary, x: int, z: int, r: int) -> Array:
	if _clear(kept, x, z, r):
		return [x, z]
	var got: Array = []
	var least := INF
	var hx := int(rm.half[0])
	var hz := int(rm.half[1])
	for u in range(-hx, hx + 1, 6):
		for v in range(-hz, hz + 1, 6):
			if absi(u) + r + 4 > _reach(rm, "e", v) or absi(v) + r + 4 > _reach(rm, "n", u) or not _clear(kept, int(rm.at[0]) + u, int(rm.at[1]) + v, r):
				continue
			var d := Vector2(int(rm.at[0]) + u - x, int(rm.at[1]) + v - z).length()
			if d < least:
				least = d
				got = [int(rm.at[0]) + u, int(rm.at[1]) + v]
	return got


## How far a thing that stands free reaches from its middle.
static func _about(what: String, ex: Array) -> int:
	match what:
		"block": return maxi(int(ex[0]), int(ex[2])) / 2
		"mound", "drip": return int(ex[0])
		"boat": return int(ex[1]) / 2
		"wreck": return int(ex[1]) / 2
		"wagon", "horse": return 24      # theme-lint: ok (shape id of SiteShapes, not shown)
		"fallen": return int(ex[1]) / 2 if ex.size() > 1 else 24
		"crates", "coffin", "berth": return 18
		"heap", "ashring": return int(ex[0]) + 2
		"dais", "sunk": return maxi(int(ex[0]), int(ex[1]))
		"banquet", "doorstone": return 34 if what == "banquet" else 30
		"toybier": return 30
		"windmast", "lamptree": return 19
		"cavein": return int(ex[0]) + 3
		"nest": return int(ex[0]) + 2
		"cart", "bunks": return 34      # theme-lint: ok (shape id of SiteShapes, not shown)
		"spit", "winch": return 28
		"root", "fall": return 24
		"ribs": return int(ex[1]) / 2 + 2
		"coffer": return 28
		"offerings": return 16
	return 11


static func _dress(rm: Dictionary, doors: Array, kept: Array, R: SiteRng) -> void:
	var out: Array = rm.shapes
	var hx := int(rm.half[0])
	var hz := int(rm.half[1])
	var cx := int(rm.at[0])
	var cz := int(rm.at[1])
	for q: Array in rm.rows:
		var what := String(q[0])
		if q.size() == 1:
			match what:
				"stair": out.append(["stair", cx, cz, _faced(doors)])
				"arch", "spilled", "windlass", "hauled", "sluice", "mooring": out.append(["stair", cx, cz, _faced(doors), what])
				"carved":                                       # over the two doors that stand side by side, else over the one
					var by := {}
					for d3: Array in doors:
						(by.get_or_add(String(d3[0]), []) as Array).append(int(d3[1]))
					var most := ""
					for sd: String in by:
						if most == "" or (by[sd] as Array).size() > (by[most] as Array).size():
							most = sd
					if most != "":
						var sum := 0
						for al: int in by[most]:
							sum += al
						var over := _by_wall(rm, most, sum / (by[most] as Array).size(), 2)
						out.append(["carved", over[0], over[1], over[2], 56])
				"sunkhall":                                     # the floor before the lord goes down a step, as wide as what stands about it lets it
					if rm.has("great_at"):
						var m := _before(rm)
						for r3 in range(108, 50, -6):
							if _clear(kept.filter(func(k: Array) -> bool: return k.size() < 4 and not int(k[2]) in [30, 24] and not k in (rm.get("ways", []) as Array)), int(m.x), int(m.y), r3):
								out.append(["sunk", int(m.x), int(m.y), r3, r3, 1, ""])
								kept.append([int(m.x), int(m.y), r3])
								break
				"rowers":                                       # four benches of them, about the floor, looking in on it
					if rm.has("great_at"):
						var m2 := _before(rm)
						var nth := 0
						for q4: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
							var v4: Vector2i = SiteShapes.SIDES[String(rm.great_at[0])]
							var w4 := Vector2i(-v4.y, v4.x)
							var p4 := Vector2i(m2) + w4 * q4.x * 128 + v4 * q4.y * 46
							var free4 := _beside(kept, rm, p4.x, p4.y, 31)
							if not free4.is_empty():
								var to := Vector2(m2) - Vector2(int(free4[0]), int(free4[1]))
								out.append(["rowers", free4[0], free4[1], ("e" if to.x > 0.0 else "w") if absf(to.x) > absf(to.y) else ("s" if to.y > 0.0 else "n"), nth % 3])
								nth += 1
								kept.append([free4[0], free4[1], 31])
				"tiers":                                        # two graves of his guard at the far end, to stand on, one on each hand
					if rm.has("great_at"):
						var m3 := _before(rm)
						var v5: Vector2i = SiteShapes.SIDES[String(rm.great_at[0])]
						for q5: int in [-1, 1]:
							var p5 := Vector2i(m3) + Vector2i(-v5.y, v5.x) * q5 * 84 - v5 * 92
							var free5 := _beside(kept, rm, p5.x, p5.y, 40)
							if not free5.is_empty():
								out.append(["tier", free5[0], free5[1], String(rm.great_at[0])])
								kept.append([free5[0], free5[1], 40])
				"aisles":                                       # both long sides a step higher than the way between them
					var deep := 24
					if hx >= hz:
						out.append(["aisles", cx - hx + 22, cz - hz, cx + hx - 22, cz - hz + deep])
						out.append(["aisles", cx - hx + 22, cz + hz - deep, cx + hx - 22, cz + hz])
					else:
						out.append(["aisles", cx - hx, cz - hz + 22, cx - hx + deep, cz + hz - 22])
						out.append(["aisles", cx + hx - deep, cz - hz + 22, cx + hx, cz + hz - 22])
				"inlay":
					for d: Array in doors:
						var p := _by_wall(rm, String(d[0]), int(d[1]), 6)
						out.append(["inlay", p[0], p[1], cx, cz])
				_:                                                  # a carpet, a gutter: along the longer way, between its two ways if they face
					var long_x := hx >= hz
					if what == "runner" and rm.has("steps"):          # the lord's: from the foot of the stair to where he waits
						long_x = String((rm.steps as Dictionary).side) in ["e", "w"]
					var inset := 14
					var a0 := (cx - hx if long_x else cz - hz) + inset
					var a1 := (cx + hx if long_x else cz + hz) - inset
					var across := cz if long_x else cx
					for d2: Array in doors:
						if String(d2[0]) in (["e", "w"] if long_x else ["n", "s"]) and int(d2[2]) >= 24:
							across = (cz if long_x else cx) + int(d2[1])
							break
					if long_x:
						out.append([what, a0, across - 13, a1, across + 13])
					elif what == "runner":
						out.append([what, across - 13, a0, across + 13, a1])
		elif String(q[1]) == "c":
			var x := cx - hx + int(2.0 * hx * float(q[2]))
			var z := cz - hz + int(2.0 * hz * float(q[3]))
			var ex: Array = q.slice(4)
			if what == "mound":                                  # a heap lies; it does not stand up like a cone
				ex[1] = mini(int(ex[1]), ceili(int(ex[0]) * 0.55))
			if what in RELIEF:                                   # one step lies under a fight and under what stands there; a pit wants its place free
				var flat := kept.filter(func(k: Array) -> bool: return k.size() < 4 and not k in (rm.get("ways", []) as Array)) if int(ex[2]) == 1 else kept
				if not _clear(flat, x, z, maxi(int(ex[0]), int(ex[1]))):
					continue
			elif what != "daylight" and not (what in ALOFT and int(ex[0] if not ex.is_empty() else 0) >= DungeonSpace.FIGHT_H + 4):       # what hangs over his head stands in nobody's way
				var r := _about(what, ex)
				var free := _beside(kept, rm, x, z, r)
				if free.is_empty():
					continue
				x = free[0]
				z = free[1]
				kept.append([x, z, r])
			if what == "block" and String(ex[3]) == "dplank" and int(ex[1]) >= 8:      # boards are a table or a crate, not a lump of wood
				if int(ex[0]) >= 24:
					out.append(["table", x, z, "n", int(ex[0]), int(ex[1]), int(ex[2])])
				else:
					out.append(["crates", x, z, "n", 1])
			elif what == "block":
				out.append(["block", x - int(ex[0]) / 2, 0, z - int(ex[2]) / 2, x + int(ex[0]) / 2, int(ex[1]), z + int(ex[2]) / 2, String(ex[3])])
			else:
				out.append(([what, x, z] if UNSIDED.has(what) or what in ALOFT else [what, x, z]) + ex)
		elif String(q[1]) == "pairs":                               # n on each of the two long walls, facing one another
			var walls: Array = ["n", "s"] if hx >= hz else ["w", "e"]
			var half := maxi(hx, hz)
			for i in int(q[2]):
				var along := int(-half + (2.0 * half) * (i + 1.0) / (int(q[2]) + 1.0))
				for w: String in walls:
					_put(rm, doors, kept, out, what, w, along, int(q[3]), q.slice(4))
		else:
			var many := String(q[1]).begins_with("row:")
			var where := String(q[1]).trim_prefix("row:")
			var walls2: Array = ["n", "e", "s", "w"] if where == "*" else [where]
			if where == "*" :
				walls2 = R.shuffled(walls2)
			if many:
				var want := int(q[2])
				for w2: String in walls2:
					var len_h := hx if w2 in ["n", "s"] else hz
					for share: float in ([0.5, -0.5, 0.0] if want < 3 else [0.62, -0.62, 0.0, 0.3, -0.3]):
						if want > 0 and _put(rm, doors, kept, out, what, w2, int(len_h * share), int(q[3]), q.slice(4)):
							want -= 1
			else:
				for w3: String in walls2 + ["n", "s", "e", "w"]:
					var len2 := hx if w3 in ["n", "s"] else hz
					var ok := false
					for off: float in [0.0, 0.25, -0.25, 0.5, -0.5]:
						if _put(rm, doors, kept, out, what, w3, int(len2 * clampf(float(q[2]) * 2.0 - 1.0 + off, -0.8, 0.8)), int(q[3]), q.slice(4)):
							ok = true
							break
					if ok:
						break


static func _put(rm: Dictionary, doors: Array, kept: Array, out: Array, what: String, side: String, along: int, inset: int, ex: Array) -> bool:
	var wide := _wide(what, ex)
	var len_h := int(rm.half[0] if side in ["n", "s"] else rm.half[1])
	if absi(along) + wide > len_h or not _free(doors, side, along, wide):
		return false
	var p := _by_wall(rm, side, along, inset)
	for k: Array in kept:                                       # (against the floor of a fight it is its depth that counts, not its breadth)
		var r := wide if k.size() < 4 else (16 if what == "wheel" else (-2 if inset <= 14 and wide < 20 else 10))
		if Vector2(int(p[0]) - int(k[0]), int(p[1]) - int(k[1])).length() < r + int(k[2]):
			return false
	if not what in ["cloth", "pipe", "arms"]:
		kept.append([p[0], p[1], wide])
	out.append([what, p[0], p[1]] + ([] if UNSIDED.has(what) else [p[2]]) + ex)
	return true


static func _clear(kept: Array, x: int, z: int, r: int) -> bool:
	for k: Array in kept:
		if Vector2(x - int(k[0]), z - int(k[1])).length() < r + int(k[2]):
			return false
	return true


## The middle of what the great thing along its wall leaves of the floor.
static func _before(rm: Dictionary) -> Vector2:
	var g: Array = rm.great_at
	var v: Vector2i = SiteShapes.SIDES[String(g[0])]
	var other := _by_wall(rm, String(OUT[String(g[0])]), 0, int((rm.get("steps", {}) as Dictionary).get("rise", 0)) * 2 if rm.has("steps") else 0)
	return (Vector2(int(g[2]) - v.x * int(g[1]), int(g[3]) - v.y * int(g[1])) + Vector2(int(other[0]), int(other[1]))) * 0.5


## Nothing kept free reaches into the strip `hx` by `hz` about `p`.
static func _strip_clear(kept: Array, p: Array, hx: int, hz: int) -> bool:
	for k: Array in kept:
		if Vector2(maxi(0, absi(int(k[0]) - int(p[0])) - hx), maxi(0, absi(int(k[1]) - int(p[1])) - hz)).length() < int(k[2]):
			return false
	return true


## The hoist over a stair looks to the way he comes by.
static func _faced(doors: Array) -> String:
	return String((doors[0] as Array)[0]) if not doors.is_empty() else "s"


# ------------------------------------------------------------------ riddles and lords

static func _riddle(Z: Dictionary, beat: String, nm: String, rm: Dictionary, doors: Array, kept: Array, R: SiteRng) -> Dictionary:
	var out := {id = beat, room = nm, family = String(Z.family), name = String(Z.name), intro = String(Z.intro), solved = String(Z.solved),
		params = (Z.get("params", {}) as Dictionary).duplicate(true), start = (Z.get("start", []) as Array).duplicate(), hands = {},
		clues = [{slot = String(Z.get("slot", "order")), text = String(Z.clue)}]}
	if Z.has("grade"):                                           # drawn, as hard as its beat: 1 teaches, 2 varies, 3 and 4 combine
		var fam: Dictionary = (SitePuzzles.theme().get("families", {}) as Dictionary).get(String(Z.family), {})
		var g := SitePuzzles._gen(String(fam.get("model", "")), {}, int(Z.grade), R.fork(77 + int(Z.grade)), {})
		out.params = g.params
		out.start = (g.v as Array).duplicate()
		out.clues = (g.clues as Array).map(func(c: Dictionary) -> Dictionary: return {slot = String(c.slot), args = c.args})
	if String(Z.family) != "bearers_fires":
		kept.append([int(rm.at[0]), int(rm.at[1]), 34])
		return out
	# the picture on a wall nobody comes through (else over the door), a bowl under each of its bearers
	var n := int(Z.n)
	var shut := int(Z.get("shut", 0))
	var order: Array = R.shuffled(range(n))
	while order == range(n):
		order = R.shuffled(range(n))
	out.params = {n = n, order = order, gusts = []}
	out.start = []
	for i in n + shut:
		out.start.append(0)
	if shut > 0:                                                # the wind lies across the first and the last but one of the row
		out.params.gusts = [[0, 0], [n - 1, 1]]
	var gap := 44 if n == 2 else 25
	var best := "n"
	var most := -1000
	for side: String in ["n", "s", "e", "w"]:
		var room := int(rm.half[0] if side in ["n", "s"] else rm.half[1])
		var worth := room
		for d: Array in doors:
			if String(d[0]) == side:
				worth -= 300
		if String(rm.shape) == "round" and doors.any(func(d2: Array) -> bool: return String(d2[0]) == String(OUT[side])):
			worth += 40                                            # what he sees as he comes in
		if worth > most:
			most = worth
			best = side
	var at := {}
	var offs: Array = []
	var face := String(OUT[best])
	for i in n:                                                 # left to right as he looks at it
		var off := int((i - (n - 1) * 0.5) * gap) * (1 if best in ["n", "e"] else -1)
		offs.append(int((i - (n - 1) * 0.5) * gap))
		var p := _by_wall(rm, best, off, 30)
		at["fire%d" % i] = [p[0], p[1], face]
		kept.append([p[0], p[1], 12])
	var sg := _by_wall(rm, best, 0, 3 if String(rm.shape) != "round" else 12)
	at["sign"] = [sg[0], sg[1], face]
	kept.append([sg[0], sg[1], n * gap / 2 + 6])
	(rm.get_or_add("ways", []) as Array).append(kept[-1])        # (a step of the floor may lie before it)
	for j in shut:
		var lever := _by_wall(rm, best, (gap * (n - 1) / 2 + 30) * (1 if j == 0 else -1), 40)
		at["lever%d" % j] = [lever[0], lever[1], face]
		kept.append([lever[0], lever[1], 12])
	var opp := _by_wall(rm, face, int(float(rm.half[0] if face in ["n", "s"] else rm.half[1]) * 0.6), 24)
	at["heart"] = [opp[0], opp[1], best]
	kept.append([opp[0], opp[1], 16])
	out.hands = {at = at, frieze = {at = offs, y = 18, scale = 8}, prompts = {"fire.out": "", "fire.torch": ""}, told = {}}
	if n == 2:
		(out.hands as Dictionary).frieze.merge({tells = true, scale = 10}, true)
	return out


static func _hall(play: String, rm: Dictionary, kept: Array, shapes: Array) -> Array:
	var box := {lo = Vector3i(int(rm.at[0]) - int(rm.half[0]), int(rm.floor), int(rm.at[1]) - int(rm.half[1])),
		hi = Vector3i(int(rm.at[0]) + int(rm.half[0]), int(rm.floor) + int(rm.ceil), int(rm.at[1]) + int(rm.half[1]))}
	var out: Array = []
	match play:
		"pillars": out = LordPieces.square(box)
		"quays": out = LordPieces.quays(box)
		"stones": out = LordPieces.bow(box)
		"bowls":
			var way := String((rm.get("steps", {}) as Dictionary).get("side", "w"))      # the bowls stand round the half he does not come from
			var i := 0
			for spot: Array in _bowl_spots(rm, way):
				var tall: int = [18, 36, 48, 60][i]
				var b := _by_wall(rm, String(spot[0]), int(spot[1]), 48)
				var v: Vector2i = SiteShapes.SIDES[String(spot[0])]
				var bx := int(b[0]) + v.x * 22
				var bz := int(b[1]) + v.y * 22
				var w := 5 + tall / 12 + 5
				shapes.append(["bowl", b[0], b[1]])
				shapes.append(["bearer", bx, bz, String(b[2]), tall, 0])
				kept.append([b[0], b[1], 14])
				kept.append([bx, bz, 18])
				out.append({id = "bowl%d" % i, kind = "bowl", at = [b[0], b[1]], tall = i, states = ["lit", "cold"], on = {key = "lit"}, hand = [bx - v.x * w, tall + 2, bz - v.y * w]})
				i += 1
	for p: Dictionary in out:
		if String(p.kind) != "bowl":
			kept.append([p.at[0], p.at[1], 40])
	return out


static func _bowl_spots(rm: Dictionary, way: String) -> Array:
	var a := int(minf(rm.half[0], rm.half[1]) * 0.42)
	var o := a * 7 / 5                                            # (the two on one wall leave the middle of it to what stands there)
	match way:
		"n": return [["e", -a], ["w", a / 2], ["s", -o], ["s", o]]
		"s": return [["w", a], ["e", -a / 2], ["n", o], ["n", -o]]
		"e": return [["s", a / 2], ["n", -a / 2], ["w", o], ["w", -o]]
	return [["n", a / 2], ["s", -a / 2], ["e", o], ["e", -o]]


# ------------------------------------------------------------------ who is there

static func _pack(packs: Array, nm: String, species: String, at: Array, more: Dictionary) -> void:
	var sc := {at = at, doing = "rest"}
	sc.merge(more, true)
	packs.append({room = nm, role = "guard", species = species, count = [at.size(), at.size()], scene = sc})


static func _scene(G: Dictionary, nm: String, rm: Dictionary, packs: Array, R: SiteRng) -> void:
	var by: Array = rm.get("shift", [0, 0])                      # (the middle of the floor they fight on)
	var x := int(rm.at[0]) + int(by[0])
	var z := int(rm.at[1]) + int(by[1])
	var u := mini(int(int(rm.half[0]) * 0.55), int(rm.half[0]) - absi(int(by[0])) - 22)
	var v := mini(int(int(rm.half[1]) * 0.55), int(rm.half[1]) - absi(int(by[1])) - 22)
	match String(rm.beat):
		"promise":                                              # awake, going to and fro: heard and seen before it sees him
			_pack(packs, nm, String(G.guard), [[x + u, z, 270]], {walk = [[[x - u / 2, z]]]})
		"watch":
			_pack(packs, nm, String(G.guard), [[x - u / 2, z - v, 270], [x, z + v, 270]], {walk = [[[x - u / 2, z + v]], []]})
		"mastery":
			_pack(packs, nm, String(G.ghost), [[x + u, z + v, 0]], {asleep = true})
		"fight":
			match String(rm.play):
				"sleep": _pack(packs, nm, String(G.sleeper), [[x - u, z - v, 0], [x + u, z + v, 180], [x + u, z - v, 270]], {asleep = true})
				"odds":
					_pack(packs, nm, String((G.foes as Array)[0]), [[x - 18, z, 90]], {odds = "a"})
					_pack(packs, nm, String((G.foes as Array)[2]), [[x + 18, z, 270]], {odds = "b"})
				_:
					_pack(packs, nm, String((G.foes as Array)[2]), [[x - u / 2, z - v, 180]], {doing = "feed", unaware = true})
					_pack(packs, nm, String(G.guard), [[x + u, z - v, 0], [x - u, z + v, 180]], {walk = [[[x + u, z + v]], [[x - u, z], [x + u / 2, z]]]})


# ------------------------------------------------------------------ the document

static func _document(C: Dictionary, I: Dictionary, F: Dictionary, idea: String, seed_v: int, levels: Array, packs: Array, riddles: Array, pieces: Array, by_beat: Dictionary, posts: Dictionary) -> Dictionary:
	var lord := String((by_beat.lord as Array)[0])
	packs.append({room = lord, role = "boss", scene = _seat_of(levels, lord), species = _lord_species(I), count = [1, 1], escort = [0, 0], escort_species = String((C.groups[I.group] as Dictionary).guard)})
	var rewards: Array = [{room = lord, kind = "relic", tier = 3}]
	for r: Array in [["hoard", "hoard", 3, false], ["side", "hoard", 1, false], ["secret", "relic", 2, true]]:
		for nm: String in by_beat.get(String(r[0]), []):
			rewards.append({room = nm, kind = r[1], tier = r[2]} if not bool(r[3]) else {room = nm, kind = r[1], tier = r[2], secret = true})
	var links: Array = []
	for k: Array in F.links:
		links.append({from = k[0], to = k[1], kind = k[2]} if String(k[2]) != "lift" else {from = k[0], to = k[1], kind = "lift", way_out = true})
	var short: Array = []
	if F.has("short"):                                            # after the second riddle a ladder goes up beside the mouth
		short.append({from = F.short[0], to = F.short[1], after = "trial"})
		for z0: Dictionary in riddles:
			if String(z0.id) == "trial":
				z0.solved = "%s %s" % [String(z0.solved), String(F.short_words)]
	var T: Dictionary = C.get("words", {})
	var id := id_of(idea, seed_v)
	var words := (T.get(idea, {}) as Dictionary).duplicate(true)
	words["way_out_prompt"] = String(I.way_out[1])
	words["shortcut"] = String(I.way_out[2])
	for z: Dictionary in riddles:
		if (z.hands as Dictionary).has("prompts"):
			z.hands.prompts = (T.get("prompts", {}) as Dictionary).duplicate()
			z.hands.told = (T.get("told", {}) as Dictionary).duplicate()
	return {format = "realm-site-preset", schema_version = 1, id = id, doc = String(F.doc), kind = String(I.kind), tier = 2, size = "hold", faction = String(I.faction),
		danger = 0.3, boss_id = String(I.boss), era_layers = [{era = "builder", culture = String(I.culture[0]), years_ago = int(I.culture[1]), style = "axial"}], place = {}, quiet = true,
		story = {reason = String(words.get("reason", "")), reward = "relic"}, levels = levels, links = links, short_ways = short,
		mission = {posts = posts, boss = lord, rewards = rewards, traps = [], set_pieces = (by_beat.get("quiet", []) as Array).slice(0, 1), lord = {pieces = pieces}.merged(T.get("bowls", {}) if String(I.lord) == "bowls" else {}).merged(_ship_of(levels, lord)),
			moment = {type = "procession", room = String((by_beat.lesson as Array)[0])}, choice = String(I.choice), way_out = String(I.way_out[0])},
		stores = {"0": [["healing_draught", 1], ["bandages", 1]], "1": [["healing_draught", 1], ["bandages", 2]]}, packs = packs, puzzles = riddles,
		secrets = {"sec0": {tell = String(words.get("tell", "")), note_room = String((by_beat.get("side", by_beat.quiet) as Array)[0]), note = String(words.get("note", ""))}}, notes = [], words = words, made = true, sees = F.sees}


## Where in the hall his ship has her bed and her mast (LordShip); nothing when there is none.
static func _ship_of(levels: Array, lord: String) -> Dictionary:
	for L: Dictionary in levels:
		var rm: Dictionary = (L.rooms as Dictionary).get(lord, {})
		if rm.has("ship"):
			return {ship = rm.ship}
	return {}


## He waits in what stands along his wall (his ship, its bow broken open), not in the middle of an empty floor.
static func _seat_of(levels: Array, lord: String) -> Dictionary:
	for L: Dictionary in levels:
		var rm: Dictionary = (L.rooms as Dictionary).get(lord, {})
		if rm.has("seat"):
			return {at = [rm.seat]}
	return {}


static func _lord_species(I: Dictionary) -> String:
	return String(I.get("body", "skeleton"))
