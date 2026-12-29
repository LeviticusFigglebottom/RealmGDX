extends SceneTree
## Every kind of interior the world can grow, measured (RoomAudit, RoomPieces; docs/ROOMS.md). Geometry only: nothing is
## meshed, nothing is played.
##   godot --headless --path game --script res://tools/rooms/audit_rooms.gd -- [kinds=tavern,smithy] [seeds=3] [shard=0/4]
##        [out=<file.json>] [verbose=1]
## One row a room: its largest open floor, how much of the floor the furniture takes, and how often each rule is broken.

const Craft := preload("res://world/grammar/voxel_craft.gd")

## Rooms the public comes into: ways of 1.5 m. The rest: 1.0 m.
const PUBLIC := ["tavern", "wayside_inn", "inn", "coaching_inn", "chapel", "church", "temple", "shrine", "moot_hall", "guildhall", "courthouse", "trading_post", "general_store", "bakery",
	"apothecary", "armourer", "bathhouse", "gaming_house", "covered_bazaar", "library", "hospital", "theatre", "cathedral", "monastery", "bank", "temple_citadel", "village_hall", "polder_hall",
	"council_longhouse", "chief_mead_hall", "chief_blackhouse", "stave_hall", "hold_hall", "dome_temple", "podium_temple", "spirit_house", "basilica", "ziggurat_court", "clan_store",
	"stilt_store", "fjord_store", "taberna", "spice_store", "trade_tent", "canopy_store", "burrow_store", "hold_store", "bank_house", "argentaria", "money_court", "khan_tent", "shop_house",
	"smithy", "guild_hall", "town_hall", "tavern_hall"]
const STAFF := ["bar", "work", "shop", "vault", "guard", "store"]
const SEATS := ["bench", "stool", "chair", "armchair", "pew"]
const TABLES := ["table", "round_table", "trestle_table", "desk"]
const BIG := ["table", "round_table", "trestle_table", "desk", "bed", "bunk_bed", "pallet_bed", "chest", "strongbox", "wardrobe", "barrel", "crate", "sack", "counter", "washstand", "bench", "stool", "chair", "pew", "four_poster", "bathtub", "keg"]


func _initialize() -> void:
	var a := {"kinds": "", "seeds": "3", "shard": "0/1", "out": "", "verbose": "0"}
	for s: String in OS.get_cmdline_user_args():
		if s.contains("="):
			a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var kinds := all_kinds() if a["kinds"] == "" else PackedStringArray(String(a["kinds"]).split(","))
	var me := int(String(a["shard"]).get_slice("/", 0))
	var of := maxi(int(String(a["shard"]).get_slice("/", 1)), 1)
	var rows: Array = []
	for i in kinds.size():
		if i % of != me:
			continue
		for sd in range(1, int(a["seeds"]) + 1):
			var r := room(String(kinds[i]), sd)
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


## {kind, seed, size, seen: a room was found behind its door, largest, dense, bad: {rule: [..]}, pieces}
static func room(kind: String, sd: int) -> Dictionary:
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
		var pf: Dictionary = craft.call("build_prop", kind, 11)
		vol = pf["vol"]
		pal = craft.get("pal")
		door = Vector3i(104, int(pf["gy"]) + 1, 88 + 71)
		uses.append({"kind": "bar", "at": [Vector2i(104 + 38, 96)]})
	else:
		var g: Dictionary = craft.call("grow_structure", kind, sd, {"wealth": 1 + sd % 3, "pieces": led})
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
			for what: Variant in meta.get("slots", {}):
				for s: Dictionary in meta["slots"][what]:
					var p := Vector3i(s["pos"])
					uses.append({"kind": String(s.get("id", what)), "at": [Vector2i(p.x, p.z)], "y": p.y, "staff": String(what) in STAFF})
		else:
			pal = VoxelPalette.new(&"cottage")
			var fd: Array = meta.get("front_door", [])
			if fd.is_empty():
				return {"kind": kind, "seed": sd, "seen": false}
			door = Vector3i(int(fd[0]), int(fd[1]), int(fd[2]))
			for u: Array in meta.get("uses", []):
				uses.append({"kind": String(u[0]), "at": (u[1] as Array).map(func(q: Array) -> Vector2i: return Vector2i(int(q[0]), int(q[1])))})
	var au := RoomAudit.new(vol, RoomAudit.solid_of(pal))
	if not au.stand_in(door, out, level):
		return {"kind": kind, "seed": sd, "seen": false}
	var big := au.largest()
	var here := uses.filter(func(u: Dictionary) -> bool: return absi(int(u.get("y", au.fy)) - au.fy) <= 6)
	var bad := au.report(here, kind in PUBLIC)
	for c: Array in led.clips():
		(bad.get_or_add("clip", []) as Array).append("%s in %s %d at %s" % [c[0], "the building" if c[1] == "" else c[1], c[2], c[3]])
	seats(led, au, bad)
	idle(led, au, bad)
	var dn := dense(au, bad)
	return {"kind": kind, "seed": sd, "seen": big > 0, "public": kind in PUBLIC, "largest": big, "dense": float(dn["share"]), "floor": int(dn["floor"]), "uses": here.size(), "pieces": led.list.size(), "bad": bad}


## Told where furniture stands on more than half of the floor.
static func dense(au: RoomAudit, bad: Dictionary) -> Dictionary:
	var dn := au.dense()
	if float(dn["share"]) > 0.5:
		(bad.get_or_add("dense", []) as Array).append("%d%%" % roundi(float(dn["share"]) * 100.0))
	return dn


## A seat 0.38 to 0.56 m high; a table within reach of it neither over his lap (0.25 m) nor lower than his thigh allows; air for a
## head over it (1.0 m over the board).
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
		for t: Dictionary in led.list:
			if String(t["kind"]) not in TABLES or int(t["n"]) == 0 or absi((t["lo"] as Vector3i).y - foot) > 3:
				continue
			var a := Rect2i(lo.x, lo.z, hi.x - lo.x + 1, hi.z - lo.z + 1)
			var b := Rect2i((t["lo"] as Vector3i).x, (t["lo"] as Vector3i).z, (t["hi"] as Vector3i).x - (t["lo"] as Vector3i).x + 1, (t["hi"] as Vector3i).z - (t["lo"] as Vector3i).z + 1)
			var o := a.intersection(b)
			if o.has_area() and mini(o.size.x, o.size.y) > 4:
				say.call("%d under its %s" % [mini(o.size.x, o.size.y), t["kind"]])


## What stands on the floor and nobody can come near (0.8 m), or a seat with neither table, counter nor fire within 1.5 m.
static func idle(led: RoomPieces, au: RoomAudit, bad: Dictionary) -> void:
	var c := au.cover(9)
	for p: Dictionary in led.list:
		var kind := String(p["kind"])
		if kind not in BIG or int(p["n"]) == 0 or absi((p["lo"] as Vector3i).y - au.fy) > 2:
			continue
		var lo: Vector3i = p["lo"]
		var hi: Vector3i = p["hi"]
		var near := false
		for z in range(maxi(lo.z - 13, 0), mini(hi.z + 14, au.sz.z)):
			for x in range(maxi(lo.x - 13, 0), mini(hi.x + 14, au.sz.x)):
				near = near or c[x + au.sz.x * z] == 1
		if not near:
			(bad.get_or_add("idle", []) as Array).append("%s out of reach at %s" % [kind, lo])
		elif kind in SEATS and kind != "pew":
			var box := Rect2i(lo.x, lo.z, hi.x - lo.x + 1, hi.z - lo.z + 1).grow(24)
			if not led.list.any(func(t: Dictionary) -> bool:
					return int(t["n"]) > 0 and (String(t["kind"]) in TABLES or String(t["kind"]) in ["counter", "interior_hearth"]) and box.intersects(Rect2i((t["lo"] as Vector3i).x,
						(t["lo"] as Vector3i).z, (t["hi"] as Vector3i).x - (t["lo"] as Vector3i).x + 1, (t["hi"] as Vector3i).z - (t["lo"] as Vector3i).z + 1))):
				(bad.get_or_add("idle", []) as Array).append("%s before nothing at %s" % [kind, lo])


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
		r["uses"], r["pieces"], ", ".join(t)]


## A part of all kinds as a gate (tests/world/test_rooms_kinds_*.gd): a row a room, red where a rule is broken. Houses that
## a seed changes are grown for seeds 1 to 3; a builder's hand-set room is the same for each and is grown once. Returns reds.
static func gate(part: int, of: int) -> int:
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
