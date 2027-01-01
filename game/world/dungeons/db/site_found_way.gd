class_name SiteFoundWay
extends RefCounted
## Another way INTO a dungeon that somebody finds (country number 5 on; the lead, 1 January 2027): a vault whose roof fell in, a dry well,
## a cave at the water's edge. Three or four places in a country have one, nobody marks it, and it leads to a room past the first guards;
## never past a lock, nor behind a door that opens from the deep side only, nor to the lord's door. The rope stays: it is a way out too.
##   found_kinds(head)     which of KINDS suit what lies below ([] none); the country picks the places and the spots (second_mouths.gd)
##   room_for(plan)        the room it comes down in, "" when the plan has none
##   lead_in(plan, kind)   the link of it, from that room up into the country; nothing happens the second time
##   open_rooms(plan)      {room: {n: rooms from the way in, guards: packs on the way}} of all a man reaches without key, bar or search
##   grow(spec)            the piece, in SiteSecondMouth's space; what it goes down into is black, and he goes in by the key
## Pure and worker-safe.

const KINDS: Array[String] = ["roof", "well", "sea"]
const LINK := "F00"
const S := SiteSecondMouth.S
const SUNK := SiteSecondMouth.SUNK
const SUITS := {                         # theme-lint: ok (ids of dungeon kinds)
	"barrow": ["roof"], "catacomb": ["well", "roof"], "crypt": ["roof", "well"], "vault_library": ["roof", "well"], "haunted_manor": ["well"],      # theme-lint: ok
	"delve_hold": ["well"], "sewer": ["well"], "siege_tunnel": ["well", "roof"], "oubliette": ["well"], "ruin_hideout": ["roof", "well"],      # theme-lint: ok
	"cult_shrine": ["roof", "sea"], "cave": ["sea", "roof"], "smugglers_cove": ["sea"], "sunken_temple": ["sea", "roof"], "flooded_depth": ["sea", "well"],      # theme-lint: ok
	"lair": ["roof", "sea"], "warren": ["roof", "well"], "mine": ["roof"], "beast_nest": ["roof"], "ice_cavern": ["sea", "roof"], "fey_hollow": ["well"]}      # theme-lint: ok
const AS_FAR := 0.45                     # of the way to the lord, in rooms: there it comes down, where it can


## A den of one fire has no other side.
static func found_kinds(head: Dictionary) -> Array:
	return [] if String(head.get("size", "")) in ["", "den"] else (SUITS.get(String(head.get("kind", "")), []) as Array).duplicate()


static func open_rooms(plan: Dictionary) -> Dictionary:
	var packs := {}
	for pk: Dictionary in (plan.get("occupants", {}) as Dictionary).get("packs", []):
		if String(pk.get("role", "")) != "wander":
			packs[String(pk.get("room", ""))] = int(packs.get(String(pk.get("room", "")), 0)) + 1
	var adj := {}
	for L: Dictionary in plan.levels:
		for e: Dictionary in L.edges:
			if String(e.get("lock", "")) != "" or not String(e.kind) in SiteDungeonLint.PASSABLE or String(e.kind) == "secret":
				continue
			(adj.get_or_add(String(e.a), []) as Array).append(String(e.b))
			(adj.get_or_add(String(e.b), []) as Array).append(String(e.a))
	for lk: Dictionary in plan.links:
		if String(lk.from_room) == "" or String(lk.to_room) == "" or bool(lk.get("shortcut", false)) or bool(lk.get("oneway", false)):
			continue
		(adj.get_or_add(String(lk.from_room), []) as Array).append(String(lk.to_room))
		(adj.get_or_add(String(lk.to_room), []) as Array).append(String(lk.from_room))
	var entry := String(plan.levels[0].entry)
	var out := {entry: {n = 0, guards = 0}}
	var q: Array = [entry]
	while not q.is_empty():
		var x: String = q.pop_front()
		var nxt: Array = adj.get(x, [])
		nxt.sort()
		for y: String in nxt:
			if not out.has(y):
				out[y] = {n = int(out[x].n) + 1, guards = int(out[x].guards) + (int(packs.get(x, 0)) if x != entry else 0)}
				q.append(y)
	return out


static func room_for(plan: Dictionary) -> String:
	var boss := String(((plan.get("mission", {}) as Dictionary).get("boss", {}) as Dictionary).get("room", ""))
	var near_lord := {boss: true}
	for L: Dictionary in plan.levels:
		for e: Dictionary in L.edges:
			if String(e.a) == boss:
				near_lord[String(e.b)] = true
			elif String(e.b) == boss:
				near_lord[String(e.a)] = true
	var busy := {}
	for pk: Dictionary in (plan.get("occupants", {}) as Dictionary).get("packs", []):
		busy[String(pk.get("room", ""))] = true
	for lk: Dictionary in plan.links:
		busy[String(lk.from_room)] = true
		busy[String(lk.to_room)] = true
	var open := open_rooms(plan)
	var deep := 0
	for id: String in open:
		deep = maxi(deep, int(open[id].n))
	var far := float(SiteJudge.walks(plan).get("in", deep))
	var best := ""
	var bs := -INF
	var ids := open.keys()
	ids.sort()
	for id: String in ids:
		var o: Dictionary = open[id]
		if int(o.n) < 2 or int(o.guards) < 1 or near_lord.has(id):      # past the first guards, out of sight of the front, short of the lord
			continue
		var s := -absf(float(o.n) - maxf(far * AS_FAR, 2.0)) - (1.5 if busy.has(id) else 0.0)
		if s > bs:
			bs = s
			best = id
	return best


static func lead_in(plan: Dictionary, kind: String) -> bool:
	for lk: Dictionary in plan.links:
		if String(lk.id) == LINK:
			return true
	var to := room_for(plan)
	if to == "":
		return false
	(plan.links as Array).append({id = LINK, from_level = SiteMission._lvl(to), from_room = to, to_level = -1, to_room = "", kind = "rope",
		oneway = false, shortcut = false, up = kind, found = true})
	return true


static func link_of(plan: Dictionary) -> Dictionary:
	for lk: Dictionary in plan.get("links", []):
		if bool(lk.get("found", false)):
			return lk
	return {}


# ------------------------------------------------------------------ the pieces

static func size_of(kind: String) -> Vector3i:
	return Vector3i(80, SUNK + 54, 48) if kind == "sea" else Vector3i(72, SUNK + 46, 44)


static func grow(spec: Dictionary) -> VoxelVolume:
	var b := _F.new(int(spec.seed), size_of(String(spec.way)))
	match String(spec.way):
		"roof": b.roof()
		"well": b.well()
		_: b.sea()
	return b.vol


class _F extends SiteSecondMouth._B:
	const BRICK := &"ashlar"             # theme-lint: ok (ids of the palette's groups)
	const GREEN := &"moss"               # theme-lint: ok
	const BEAM := &"oak"                 # theme-lint: ok
	const DRIFT := &"deadwood"           # theme-lint: ok
	const WET := &"strata"               # theme-lint: ok
	const SAND := &"sand"                # theme-lint: ok
	const GREY := &"pebble"              # theme-lint: ok
	const SHAKE := &"bark"               # theme-lint: ok

	func rough(x: float, z: float, s := 0) -> float:
		return VoxelVolume.fbm(x / 9.0, z / 9.0, salt + s, 3) - 0.5

	## The back of a vault, turf over brick. The middle of it has gone down: what is left of the shell stands round the hole, two
	## ribs still spring across, and the rafter that gave way leans out of the dark.
	func roof() -> void:
		var c := Vector2(nx * 0.5, 21.0)
		for z in nz:
			for x in nx:
				var q := Vector2((x + 0.5 - c.x) / 34.0, (z + 0.5 - c.y) / (21.0 if z < c.y else 22.0))
				var r := q.length() + rough(x, z) * 0.2
				if r >= 1.0:
					continue
				var top := int(17.0 * sqrt(1.0 - r * r) + rough(x, z, 5) * 3.0)
				var hole := Vector2((x + 0.5 - c.x) / 17.0, (z + 0.5 - c.y - 3.0) / 14.0).length() + rough(x * 1.7, z * 1.7, 9) * 0.5
				if hole < 1.0:
					for y in range(0, SUNK + 2):
						put(x, y, z, DARK)
					continue
				var edge := hole < 1.34
				if edge:
					top = mini(top, 15 - int(VoxelVolume.hash3(x / 5, salt, z / 5) * 7.0))
				for y in range(0, SUNK + maxi(top, 0)):
					var up := SUNK + top - y
					var joint := posmod(y, 4) == 3 or posmod(x + (y / 4) * 4 + z, 8) == 0
					put(x, y, z, (EARTH if joint else BRICK) if edge or up > 4 else GREEN if up <= 1 else EARTH)
		for side: int in [-1, 1]:                            # the two ribs, one of them broken off short
			var n := 30 if side < 0 else 13
			for i in n:
				var a := PI * (0.10 + 0.80 * float(i) / 29.0)
				var p := Vector3(c.x - cos(a) * 19.0, SUNK + 3.0 + sin(a) * 13.0, c.y + 3.0 + side * 7.0)
				box(Vector3i(p.round()) - Vector3i(1, 1, 1), Vector3i(p.round()) + Vector3i(1, 1, 1), BRICK if i % 5 < 4 else EARTH)
		bar(Vector3(c.x + 7, SUNK, c.y - 5), Vector3(c.x + 15, SUNK + 23, c.y + 13), 3, BEAM)
		bar(Vector3(c.x - 9, SUNK, c.y + 8), Vector3(c.x - 17, SUNK + 15, c.y - 2), 2, BEAM)
		for k in 6:                                          # roots and ivy over the edge
			var x := int(c.x) + R.i(-15, 14)
			bar(Vector3(x, SUNK + 11, c.y - 9), Vector3(x + R.i(-2, 2), SUNK + 2, c.y - 6), 1, ROOT if k % 2 == 0 else GREEN)
		for k in 9:                                          # what fell outward
			var at := Vector3(R.i(7, nx - 8), SUNK + 0.5, R.i(36, nz - 3))
			box(Vector3i(at), Vector3i(at) + Vector3i(R.i(2, 4), R.i(1, 2), R.i(2, 3)), BRICK if k % 3 else EARTH)

	## A farm's well, long dry: its kerb stands, its little roof hangs by one post, the bucket lies beside it. Iron rungs go down inside.
	func well() -> void:
		var c := Vector2(nx * 0.5, 22.0)
		for z in nz:
			for x in nx:
				var r := Vector2(x + 0.5, z + 0.5).distance_to(c)
				var ang := atan2(z + 0.5 - c.y, x + 0.5 - c.x)
				if r < 11.5:
					for y in range(0, SUNK + 2):
						put(x, y, z, DARK)
				elif r < 17.0:
					var top := SUNK + 13 - int(VoxelVolume.hash3(int(floor(ang * 3.0)), salt, 3) * 2.4)
					if absf(angle_difference(ang, 0.9)) < 0.42:     # a piece of it has gone in
						top = SUNK + 6 + int(absf(angle_difference(ang, 0.9)) * 12.0)
					for y in range(0, top):
						var joint := posmod(y, 5) == 4 or posmod(int(ang * 17.0) + (y / 5) * 4, 8) == 0
						put(x, y, z, GREEN if y > SUNK and (joint and VoxelVolume.hash3(x, y, z) < 0.45 or y == top - 1 and rough(x, z) > 0.1) else EARTH if joint else STONE)
				elif r < 19.5 + rough(x, z) * 5.0:
					for y in range(0, SUNK + 1):
						put(x, y, z, EARTH)
		for y in range(SUNK + 3, SUNK + 13, 4):              # the rungs, on the far side of it
			box(Vector3i(int(c.x) - 3, y, int(c.y) - 10), Vector3i(int(c.x) + 2, y, int(c.y) - 10), IRON)
			for x: int in [-3, 2]:
				box(Vector3i(int(c.x) + x, y, int(c.y) - 11), Vector3i(int(c.x) + x, y, int(c.y) - 10), IRON)
		var lx := int(c.x) - 20
		var rx := int(c.x) + 18
		box(Vector3i(lx, 0, int(c.y) - 1), Vector3i(lx + 2, SUNK + 37, int(c.y) + 1), BEAM)
		box(Vector3i(rx, 0, int(c.y) - 1), Vector3i(rx + 2, SUNK + 24, int(c.y) + 1), BEAM)      # the other post is broken
		bar(Vector3(rx, SUNK + 24, c.y), Vector3(rx + 1, SUNK + 27, c.y + 1), 1, BEAM)
		# its roof: two slopes of shakes on a ridge that has come down at the broken post
		for i in 48:
			var t := float(i) / 47.0
			var x := lx - 4 + i
			var y := int(SUNK + 41.0 - t * 13.0)
			box(Vector3i(x, y, int(c.y)), Vector3i(x, y + 1, int(c.y) + 1), BEAM)
			for k in range(1, 12):
				for side: int in [-1, 1]:
					if VoxelVolume.hash3(x / 5, k / 4, side + salt) < 0.20:      # shakes gone
						continue
					var z := int(c.y) + (k if side > 0 else 1 - k)
					box(Vector3i(x, y - int(k * 0.8), z), Vector3i(x, y - int(k * 0.8) + int(k % 4 == 0), z), SHAKE if (x / 5 + k / 4) % 3 else BEAM)
		bar(Vector3(lx + 2, SUNK + 18, c.y), Vector3(rx, SUNK + 18, c.y), 2, WOOD)         # the roller, and the rope on it
		for k in 4:
			box(Vector3i(int(c.x) - 5 + k * 2, SUNK + 17, int(c.y) - 1), Vector3i(int(c.x) - 5 + k * 2, SUNK + 20, int(c.y) + 2), ROPE)
		bar(Vector3(c.x + 1, SUNK + 17, c.y + 2), Vector3(c.x + 1, SUNK + 2, c.y + 2), 1, ROPE)
		var bx := 11 if R.f() < 0.5 else nx - 21                # the bucket on its side
		for y in range(0, 9):
			for z in range(0, 10):
				for x in range(0, 9):
					var q := Vector2(x - 4.0, y - 4.0).length()
					if q <= 4.4 and (q > 3.2 or z == 0):
						put(bx + x, SUNK + y, 33 + z, IRON if z in [2, 7] else WOOD)

	## Rock at the water's edge with a cleft in it that goes back into the dark: taller than a man, weed up to the line the water reaches.
	func sea() -> void:
		var c := nx * 0.5
		var flood := SUNK + 7
		for z in nz:
			for x in nx:
				var dx := absf(x + 0.5 - c) / (nx * 0.5)
				var back := 1.0 - float(z) / float(nz)
				var face := 25.0 + 8.0 * (1.0 - dx * dx) + rough(x * 1.3, 3.0, 2) * 15.0      # how far out it stands
				if z > face or dx > 0.97 + rough(z, 7.0) * 0.3:
					continue
				var high := SUNK + int((49.0 - 30.0 * pow(dx, 2.4)) * clampf((face - z) / 9.0 + 0.45, 0.0, 1.0) * (0.9 + back * 0.1) + rough(x, z, 4) * 9.0)
				var cleft := (11.0 + rough(1.0, z, 6) * 5.0)
				for y in range(0, maxi(high, SUNK + 2)):
					var up := float(y - SUNK)
					var wide := cleft * (1.0 - pow(clampf(up / 33.0, 0.0, 1.0), 2.2)) + rough(y, z, 8) * 4.0
					if up >= 1.0 and up < 33.0 and absf(x + 0.5 - c - sin(up * 0.12) * 2.0) < wide:
						if z < 12:
							put(x, y, z, DARK)
						continue
					var bed := posmod(int(y + rough(x, z, 11) * 9.0), 9)
					put(x, y, z, GREEN if y >= high - 1 and high > SUNK + 26 else GREEN if y < flood and VoxelVolume.hash3(x / 2, y / 2, z / 2) < 0.34 else WET if bed < 2 or y < flood else STONE)
		for z in range(12, nz):                               # its floor: sand, wet stones
			for x in range(int(c) - 15, int(c) + 15):
				if vol.get_voxel(x, SUNK + 1, z) == 0:
					for y in range(0, SUNK + 1):
						put(x, y, z, SAND if rough(x, z, 13) > -0.08 else GREY)
		for k in 12:
			stone(Vector3(R.i(6, nx - 7), SUNK + 0.6, R.i(30, nz - 3)), Vector3(R.i(1, 4), R.i(1, 3), R.i(1, 3)))
		# the ribs of a boat somebody drew up here and never came back for
		var bx := 14.0 if R.f() < 0.5 else nx - 15.0
		bar(Vector3(bx - 6, SUNK, 45), Vector3(bx + 7, SUNK + 1, 37), 2, DRIFT)
		for k in 4:
			var p := Vector3(bx - 5 + k * 3.6, SUNK + 1, 44.0 - k * 2.3)
			bar(p, p + Vector3(-1.5, 5, -3.5), 1, DRIFT)
			bar(p + Vector3(-1.5, 5, -3.5), p + Vector3(-1.5, 9 - k, -4.0), 1, DRIFT)
