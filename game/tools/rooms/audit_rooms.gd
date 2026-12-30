extends SceneTree
## Every kind of interior the world can grow, measured (RoomAudit, RoomPieces; docs/ROOMS.md). Geometry only: nothing is
## meshed, nothing is played.
##   godot --headless --path game --script res://tools/rooms/audit_rooms.gd -- [kinds=tavern,smithy] [seeds=3] [shard=0/4]
##        [out=<file.json>] [verbose=1] [map=1: its plan in signs] [before=1: as older journeys have it]
##        [pieces=1: every piece with its corners, for RoomFit.MENDS] [boards=1: how far every seat is from its table]
## One row a room: its largest open floor, how much of the floor the furniture takes, and how often each rule is broken.

const Craft := preload("res://world/grammar/voxel_craft.gd")

const SEATS := ["bench", "stool", "chair", "armchair", "pew"]
const TABLES := ["table", "round_table", "trestle_table", "desk"]
const BIG := ["table", "round_table", "trestle_table", "desk", "bed", "bunk_bed", "pallet_bed", "chest", "strongbox", "wardrobe", "barrel", "crate", "sack", "counter", "washstand", "bench", "stool", "chair", "pew", "four_poster", "bathtub", "keg"]


func _initialize() -> void:
	var a := {"kinds": "", "seeds": "3", "shard": "0/1", "out": "", "verbose": "0", "map": "0", "before": "0", "pieces": "0", "boards": "0"}
	for s: String in OS.get_cmdline_user_args():
		if s.contains("="):
			a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	list_pieces = a["pieces"] == "1"
	list_boards = a["boards"] == "1"
	rooms = 0 if a["before"] == "1" else RoomsSwitch.NEW_JOURNEYS
	var kinds := all_kinds() if a["kinds"] == "" else PackedStringArray(String(a["kinds"]).split(","))
	var me := int(String(a["shard"]).get_slice("/", 0))
	var of := maxi(int(String(a["shard"]).get_slice("/", 1)), 1)
	var rows: Array = []
	for i in kinds.size():
		if i % of != me:
			continue
		for sd in range(1, int(a["seeds"]) + 1):
			var r := room(String(kinds[i]), sd, a["map"] == "1")
			rows.append(r)
			_say(r, a["verbose"] == "1")
	if a["out"] != "":
		var f := FileAccess.open(a["out"], FileAccess.WRITE)
		f.store_string(JSON.stringify(rows))
	print("ROOMS_AUDIT_SUMMARY rooms=%d" % rows.size())
	quit(0)


static func all_kinds() -> PackedStringArray:
	var out := PackedStringArray(["tavern_hall"])
	for l: Array in [M4StructureBuilder.ALL_TYPES, M5StructureBuilder.ALL_TYPES, M7StructureBuilder.ALL_TYPES, M8TownStructureBuilder.ALL_TYPES, M8CityStructureBuilder.ALL_TYPES,
			M9Structures.ALL_TYPES, M12CraftCivicBuilder.ALL_TYPES, M12GrandSacredBuilder.ALL_TYPES, CottageGrammar.TYPES, CultureForms.LOT_SIZES.keys()]:
		for t: Variant in l:
			if not out.has(String(t)):
				out.append(String(t))
	return out


## Houses built round one great thing, which is no furniture: a boat in its shed, the trunk of the tree the hut hangs in.
const BUILT_ROUND := ["naust", "tree_house"]
## Known and left: the front door's leaf stands open between the door and the bench, 1.1 m go by its
## end (1.25 m past the round one of the burrow's shop); the tithe barn is grown
## again by the deeds that burn and empty it (RoomFit.LEAVE), so it stays as it is.
const NARROW := {"moot_hall": ["moot_assembly_bench 16"], "granary": ["granary_official_desk 9"],
	"burrow_store": ["counter 20", "window 20", "hearth 20"]}

static var list_pieces := false
static var list_boards := false
static var rooms := RoomsSwitch.NEW_JOURNEYS             # as in a journey begun since the rooms were set out; before=1: as before


## {kind, seed, size, seen: a room was found behind its door, largest, dense, bad: {rule: [..]}, pieces}
static func room(kind: String, sd: int, drawn := false) -> Dictionary:
	var craft: RefCounted = Craft.new()
	var led := RoomPieces.new()
	var vol: VoxelVolume
	var pal: VoxelPalette
	var door := Vector3i.ZERO
	var out := Vector2i(0, 1)
	var uses: Array = []
	var level := -1
	var meta := {}
	if kind == "tavern_hall":
		var pf: Dictionary = craft.call("build_prop", kind, 11, rooms)
		vol = pf["vol"]
		pal = craft.get("pal")
		door = Vector3i(104, int(pf["gy"]) + 1, 88 + 71)
		uses.append({"kind": "bar", "at": [Vector2i(104 + 38, 96)]})
	else:
		var g: Dictionary = craft.call("grow_structure", kind, sd, {"wealth": 1 + sd % 3, "pieces": led, "rooms": rooms})
		vol = g["vol"]
		meta = g["meta"]
		if int(meta["m"]) == 1:
			pal = meta["palette"]
			var d: Array = meta.get("door", [])
			if d.is_empty():
				return {"kind": kind, "seed": sd, "seen": false}
			door = Vector3i(int(d[0]), int(d[1]), int(d[2]))
			var n: Array = meta.get("door_n", [0, 0, 1])
			out = Vector2i(int(n[0]), int(n[2]))
			uses = RoomAudit.uses_of(meta.get("slots", {}))
		else:
			pal = VoxelPalette.new(&"cottage")
			var fd: Array = meta.get("front_door", [])
			if fd.is_empty():
				return {"kind": kind, "seed": sd, "seen": false}
			door = Vector3i(int(fd[0]), int(fd[1]), int(fd[2]))
			for u: Array in meta.get("uses", []):
				uses.append({"kind": String(u[0]), "staff": String(u[0]) in RoomAudit.STAFF or kind == "shop_house" and String(u[0]) == "hearth", "at": (u[1] as Array).map(func(q: Array) -> Vector2i: return Vector2i(int(q[0]), int(q[1])))})
	var au := RoomAudit.new(vol, RoomAudit.solid_of(pal), int(meta["gy"]) if int(meta.get("m", 0)) == 1 else -1)
	if not au.stand_in(door, out, level, uses) and list_pieces:
		for k in range(0, 40, 3):
			var col := ""
			for y in range(maxi(door.y - 10, 0), door.y + 20):
				col += "#" if au.met(door.x - out.x * k, y, door.z - out.y * k) else "."
			print("      %d in from the door %s, y from %d: %s" % [k, door, maxi(door.y - 10, 0), col])
	if au.fy < 0:
		return {"kind": kind, "seed": sd, "seen": false}
	var big := au.largest()
	if big == 0 and list_pieces:
		print("%s: no way in, floor %d, door %s out %s\n%s" % [kind, au.fy, door, out, au.plan([])])
	var here := uses.filter(func(u: Dictionary) -> bool: return absi(int(u.get("y", au.fy)) - au.fy) <= 6)
	au.pieces = led if int(meta.get("m", 0)) == 1 else null
	var bad := au.report(here, RoomAudit.is_public(kind))
	if drawn:
		print(au.plan(here, RoomAudit.WAY_PUBLIC if RoomAudit.is_public(kind) else RoomAudit.WAY))
	if bad.has("ghost"):                     # a cat gives way
		bad["ghost"] = (bad["ghost"] as Array).filter(func(t: String) -> bool:
			var n := t.trim_prefix("(").get_slice(")", 0).split(", ")
			return not led.list.any(func(p: Dictionary) -> bool: return String(p["kind"]) == "cat" and (p["vox"] as Dictionary).has(Vector3i(int(n[0]), int(n[1]), int(n[2])))))
		if (bad["ghost"] as Array).is_empty():
			bad.erase("ghost")
	if bad.has("ghost"):
		for g: StringName in pal.groups:
			for id: Variant in pal.groups[g]:
				bad["ghost"] = (bad["ghost"] as Array).map(func(t: String) -> String: return t.replace("of id %d" % int(id), "of " + String(g)) if t.ends_with("of id %d" % int(id)) else t)
	if list_pieces:
		for p: Dictionary in led.list:
			if int(p["n"]) > 0:
				print("      piece %s %s to %s" % [p["kind"], p["lo"], p["hi"]])
	var fit: Dictionary = meta.get("fit", {})
	for m: Variant in fit.get("lost", []):
		(bad.get_or_add("mend", []) as Array).append("no such piece %s" % str(m))
	if (fit.get("left", []) as Array).size() * 5 > int(fit.get("loose", 0)):
		(bad.get_or_add("mend", []) as Array).append("%d of %d sets left out: mend it by hand" % [(fit["left"] as Array).size(), fit["loose"]])
	for c: Array in led.clips() if RoomFit.takes(kind) else []:
		(bad.get_or_add("clip", []) as Array).append("%s in %s %d at %s" % [c[0], "the building" if c[1] == "" else c[1], c[2], c[3]])
	seats(led, au, bad)
	if list_boards:
		var bs := boards(led, au)
		print("BOARDS %s %d | %s" % [kind, sd, "; ".join(bs[0])])
		for t: String in bs[1]:
			print("      no seat at the %s" % t)
	var dn := dense(au, bad)
	idle(led, au, bad, RoomAudit.is_public(kind))
	if BUILT_ROUND.has(kind):
		bad.erase("door")
	if BUILT_ROUND.has(kind) or au.open_air():
		bad.erase("dense")
	for w: String in NARROW.get(kind, []):
		if bad.has("way"):
			(bad["way"] as Array).erase(w)
			if (bad["way"] as Array).is_empty():
				bad.erase("way")
	return {"kind": kind, "seed": sd, "seen": big > 0, "public": RoomAudit.is_public(kind), "largest": big, "dense": float(dn["share"]), "floor": int(dn["floor"]), "uses": here.size(), "pieces": led.list.size(), "bad": bad, "fit": meta.get("fit", {})}


## Every seat that has a table: [its kind, how far its middle is from the board's edge (cm), its corner], and the tables without a seat.
static func boards(led: RoomPieces, au: RoomAudit) -> Array:
	var out: Array = []
	var used: Array = []
	for p: Dictionary in led.list:
		if String(p["kind"]) not in SEATS or int(p["n"]) == 0:
			continue
		var b := au.board_of(p["lo"], p["hi"])
		if not b.is_empty():
			out.append("%s %.1f %s" % [p["kind"], float(b[1]) * 6.25, p["lo"]])
			var d: Vector2i = b[0]
			var m := Vector2((p["lo"] as Vector3i).x + (p["hi"] as Vector3i).x + 1, (p["lo"] as Vector3i).z + (p["hi"] as Vector3i).z + 1) * 0.5 + Vector2(d) * (float(b[1]) + 0.5)
			used.append(m)
	var bare: Array = []
	for t: Dictionary in led.list:
		if String(t["kind"]) in TABLES and int(t["n"]) > 0:
			var lo: Vector3i = t["lo"]
			var hi: Vector3i = t["hi"]
			if not used.any(func(m: Vector2) -> bool: return Rect2(lo.x - 1, lo.z - 1, hi.x - lo.x + 3, hi.z - lo.z + 3).has_point(m)):
				bare.append("%s at %s to %s" % [t["kind"], lo, hi])
	return [out, bare]


## Told where furniture stands on more than half of the floor.
static func dense(au: RoomAudit, bad: Dictionary) -> Dictionary:
	var dn := au.dense()
	if float(dn["share"]) > 0.5:
		(bad.get_or_add("dense", []) as Array).append("%d%%" % roundi(float(dn["share"]) * 100.0))
	return dn


## A seat 0.38 to 0.56 m high; a table within reach of it neither over his lap (0.25 m) nor lower than his thigh allows; air for a
## head over it (1.0 m over the board); its table's edge at AT_BOARD.
static func seats(led: RoomPieces, au: RoomAudit, bad: Dictionary) -> void:
	for p: Dictionary in led.list:
		if String(p["kind"]) not in SEATS or int(p["n"]) == 0:
			continue
		var lo: Vector3i = p["lo"]
		var hi: Vector3i = p["hi"]
		var mid := Vector2i((lo.x + hi.x) / 2, (lo.z + hi.z) / 2)
		var foot := lo.y
		var top := foot
		while top < hi.y and not au.met(mid.x, top, mid.y):
			top += 1                              # under a bench's board, between its legs
		while top < foot + 14 and au.met(mid.x, top, mid.y):
			top += 1
		var say := func(what: String) -> void: (bad.get_or_add("seat", []) as Array).append("%s %s at %s" % [p["kind"], what, lo])
		if top - foot < 6 or top - foot > 9:
			say.call("%d high" % (top - foot))
		var air := 0
		while air < 18 and not au.met(mid.x, top + air, mid.y):
			air += 1
		if air < 18:
			say.call("%d of air" % air)
		var b0 := au.board_of(lo, hi)
		if not b0.is_empty() and (float(b0[1]) < RoomAudit.AT_BOARD.x or float(b0[1]) > RoomAudit.AT_BOARD.y):
			say.call("%.0f cm from its table's edge" % (float(b0[1]) * 6.25))
		for t: Dictionary in led.list:
			if String(t["kind"]) not in TABLES or int(t["n"]) == 0 or absi((t["lo"] as Vector3i).y - foot) > 3:
				continue
			var a := Rect2i(lo.x, lo.z, hi.x - lo.x + 1, hi.z - lo.z + 1)
			var b := Rect2i((t["lo"] as Vector3i).x, (t["lo"] as Vector3i).z, (t["hi"] as Vector3i).x - (t["lo"] as Vector3i).x + 1, (t["hi"] as Vector3i).z - (t["lo"] as Vector3i).z + 1)
			var o := a.intersection(b)
			if o.has_area() and mini(o.size.x, o.size.y) > 4:
				say.call("%d under its %s" % [mini(o.size.x, o.size.y), t["kind"]])


## What stands on the floor and nobody can come near (0.8 m), or a seat with neither table, counter nor fire within 1.5 m (where
## the public comes in a bench needs none: people wait there, and listen).
static func idle(led: RoomPieces, au: RoomAudit, bad: Dictionary, public := false) -> void:
	if au.within.is_empty():
		au.dense()
	var c := au.cover(9)
	for p: Dictionary in led.list:
		var kind := String(p["kind"])
		if kind not in BIG or int(p["n"]) == 0 or absi((p["lo"] as Vector3i).y - au.fy) > 2:
			continue
		var lo: Vector3i = p["lo"]
		var hi: Vector3i = p["hi"]
		if not au.roofed(Vector2i((lo.x + hi.x) / 2, (lo.z + hi.z) / 2)) or au.within[(lo.x + hi.x) / 2 + au.sz.x * ((lo.z + hi.z) / 2)] == 0:
			continue                     # out in the yard, or in another house on it
		var near := false
		for z in range(maxi(lo.z - 13, 0), mini(hi.z + 14, au.sz.z)):
			for x in range(maxi(lo.x - 13, 0), mini(hi.x + 14, au.sz.x)):
				near = near or c[x + au.sz.x * z] == 1
		if not near:
			(bad.get_or_add("idle", []) as Array).append("%s out of reach at %s" % [kind, lo])
		elif kind in SEATS and kind != "pew" and not (public and kind == "bench"):
			var box := Rect2i(lo.x, lo.z, hi.x - lo.x + 1, hi.z - lo.z + 1).grow(24)
			if not _board_near(au, Rect2i(lo.x, lo.z, hi.x - lo.x + 1, hi.z - lo.z + 1).grow(10)) and not led.list.any(func(t: Dictionary) -> bool:
					return int(t["n"]) > 0 and (String(t["kind"]) in TABLES or String(t["kind"]) in ["counter", "interior_hearth"]) and box.intersects(Rect2i((t["lo"] as Vector3i).x,
						(t["lo"] as Vector3i).z, (t["hi"] as Vector3i).x - (t["lo"] as Vector3i).x + 1, (t["hi"] as Vector3i).z - (t["lo"] as Vector3i).z + 1))):
				(bad.get_or_add("idle", []) as Array).append("%s before nothing at %s" % [kind, lo])


## A board at a table's height (0.6 to 0.95 m) in the rectangle, a builder's own that is no noted piece: 12 columns of it.
static func _board_near(au: RoomAudit, r: Rect2i) -> bool:
	var n := 0
	for z in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			for y in range(au.fy + 9, au.fy + 15):
				if au.met(x, y, z) and not au.met(x, y + 1, z) and not au.met(x, y + 2, z):
					n += 1
					break
	return n >= 12


func _say(r: Dictionary, verbose: bool) -> void:
	print(told(r))
	if verbose and bool(r["seen"]):
		for rule: String in r["bad"]:
			print("      %s: %s" % [rule, "; ".join(r["bad"][rule])])


static func told(r: Dictionary) -> String:
	if not bool(r["seen"]):
		return "%-20s %d  no room behind its door" % [r["kind"], r["seed"]]
	var t: Array = []
	for rule: String in RoomAudit.RULES:
		if r["bad"].has(rule):
			t.append("%s %d" % [rule, (r["bad"][rule] as Array).size()])
	return "%-20s %d%s open %2d taken %2d%% uses %d pieces %d | %s" % [r["kind"], r["seed"], " P" if bool(r["public"]) else "  ", r["largest"], roundi(float(r["dense"]) * 100.0),
		r["uses"], r["pieces"], ", ".join(t)] + ("" if (r["fit"] as Dictionary).is_empty() else " | loose %d moved %s left %s" % [r["fit"]["loose"], JSON.stringify(r["fit"]["moved"]), JSON.stringify(r["fit"]["left"])])


## A part of all kinds as a gate (tests/world/test_rooms_kinds_*.gd): a row a room, red where a rule is broken. Houses that
## a seed changes are grown for seeds 1 to 3; a builder's hand-set room is the same for each and is grown once. Returns reds.
static func gate(part: int, of: int) -> int:
	list_boards = true
	var kinds := all_kinds()
	var red := 0
	var n := 0
	for i in kinds.size():
		if i % of != part:
			continue
		for sd in range(1, (3 if kinds[i] in CottageGrammar.TYPES or CultureForms.LOT_SIZES.has(StringName(kinds[i])) else 1) + 1):
			var r := room(kinds[i], sd)
			var ok := not bool(r["seen"]) or (r["bad"] as Dictionary).is_empty()
			n += 1
			red += 0 if ok else 1
			var why := ""
			if not ok:
				var parts: Array = []
				for rule: String in r["bad"]:
					parts.append("%s: %s" % [rule, "; ".join((r["bad"][rule] as Array).slice(0, 4))])
				why = " # " + " / ".join(parts)
			print("  [%s] ROOM %s%s" % ["PASS" if ok else "FAIL", told(r), why.left(700)])
	print("ROOMS_KINDS_SUMMARY part %d of %d: rooms=%d red=%d" % [part, of, n, red])
	return red
