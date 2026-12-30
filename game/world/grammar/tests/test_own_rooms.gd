extends SceneTree
## Cloud X: every house one can buy can be lived in. Each kind of home any people raises (settlement_rules.json: town_cultures' homes
## and district_homes, the trades' homes), grown for the player to own as RegionSites marks the empty ones (OwnRoom):
##   OR1  a bed, a chest and a fire, and the place one uses each from is walked to from outside the front door (test_homes_inside'
##        own walk over the voxels, not OwnRoom's); a chamber's bed up the stairs too
##   OR2  the floor's corners are known, and every place on the ground floor lies between them
##   OR3  outside it is the house it was: the columns' tops, the doorway, the footprint
##   OR4  the craft key tells it from the house next door that somebody lives in, and that one's key is what it was
##   OR5  the vacant homes of a planned village carry the mark, nobody else's does, and none in a journey of the first country
##   OR6  PLANTED: with the builders' pieces unseen and nothing set in, OR1's question finds houses without
##   OR8  a fire that was set in lies on a hearthstone in the floor, never on boards; PLANTED: on the bare floor it is caught
##   OR7  the grown house read back from the cache's words has the same looks and floor
##   godot --headless --path game --script res://world/grammar/tests/test_own_rooms.gd -- [types=yurt,villa] [seeds=101,202]

const Craft := preload("res://world/grammar/voxel_craft.gd")
const CraftJob := preload("res://world/grammar/voxel_craft_job.gd")
const OwnRoom := preload("res://world/grammar/own_room.gd")
const Inside := preload("res://world/grammar/tests/test_homes_inside.gd")
const OWN := {"own": true, "household": 2}

var fails := 0
var _rows: Array = []
var _mutex := Mutex.new()


func _ok(good: bool, what: String) -> void:
	print(("ok   " if good else "FAIL ") + what)
	fails += 0 if good else 1


func _initialize() -> void:
	_run.call_deferred()


## [[type, people]] of every home the rules raise.
static func homes() -> Array:
	var out := {}
	var rules := SettlementPlanner.rules()
	var towns: Dictionary = rules["town_cultures"]
	for people: String in towns:
		if not (towns[people] is Dictionary):
			continue
		var rows: Array = ((towns[people] as Dictionary).get("homes", []) as Array).duplicate()
		rows.append_array(((towns[people] as Dictionary).get("district_homes", {}) as Dictionary).values())
		for row: Array in rows:
			for h: Array in row:
				out["%s|%s" % [h[0], "hearthfolk" if people == "default" else people]] = true
	for tr: Dictionary in (rules["trades"] as Array):
		for t: String in tr.get("homes", []):
			out[t + "|hearthfolk"] = true
	var ids := out.keys()
	ids.sort()
	return ids.map(func(k: String) -> Array: return Array(k.split("|")))


static func solid_of(vol: VoxelVolume) -> PackedByteArray:
	return RoomAudit.solid_of(vol.get_meta(&"m4_palette") if vol.has_meta(&"m4_palette") else VoxelPalette.new(&"cottage"))


## What a grown house lacks to be lived in ("" nothing).
static func fault(g: Dictionary) -> String:
	var vol: VoxelVolume = g["vol"]
	var meta: Dictionary = g["meta"]
	var looks: Array = meta.get("looks", [])
	var kinds: Array = looks.map(func(l: Array) -> String: return String(l[0]))
	for want: String in ["bed", "chest", "hearth"]:
		if not kinds.any(func(k: String) -> bool: return k.begins_with(want)):
			return "no " + want
	if not meta.has("room"):
		return "no floor"
	var rm: Array = meta["room"]
	for l: Array in looks:
		if String(l[1]) == "g" and (int(l[2]) < int(rm[0]) or int(l[2]) > int(rm[3]) or int(l[4]) < int(rm[2]) or int(l[4]) > int(rm[4])):
			return "%s beside the floor" % l[0]
	var fd: Array = meta["front_door"] if meta.has("front_door") else meta["door"]
	var n: Array = meta.get("door_n", [0, 0, 1])
	var solid := solid_of(vol)
	# (from the sill: what lies before a door is test_house_entries' question)
	if meta.has("gy"):            # the yard behind a gate is the country's ground
		var with := VoxelVolume.new()
		with.create(vol.get_size())
		with.set_data(vol.get_data())
		for z in vol.get_size().z:
			for x in vol.get_size().x:
				if vol.get_voxel(x, int(meta["gy"]) - 1, z) == 0:
					with.set_voxel(x, int(meta["gy"]) - 1, z, solid.find(1))
		vol = with
	var far: Array = looks
	for y: int in [int(rm[1]), int(meta.get("gy", rm[1]))]:
		if not far.is_empty():
			far = Inside.unreached(looks, Inside.walk(vol, solid, Vector3i(int(fd[0]) - int(n[0]) * 6, y, int(fd[2]) - int(n[2]) * 6)))
	for a: int in looks.size():
		for b: int in a:
			if looks[a][1] == looks[b][1] and Vector2(int(looks[a][2]) - int(looks[b][2]), int(looks[a][4]) - int(looks[b][4])).length() < 4.0 \
					and absf(Vector2(int(looks[a][5]), int(looks[a][6])).angle_to(Vector2(int(looks[b][5]), int(looks[b][6])))) < PI / 4.0:      # (from one spot, but he turns for it: well enough)
				return "%s and %s from one spot" % [looks[a][0], looks[b][0]]
	return "" if far.is_empty() else "not walked to: " + ", ".join(far)


static func outside_fault(a: Dictionary, b: Dictionary) -> String:
	var va: VoxelVolume = a["vol"]
	var vb: VoxelVolume = b["vol"]
	if va.get_size() != vb.get_size():
		return "size"
	for z in va.get_size().z:
		for x in va.get_size().x:
			if va.get_column_top(x, z) != vb.get_column_top(x, z):
				return "top at %d,%d" % [x, z]
	for k: String in a["meta"]:
		if k not in ["uses", "looks", "lights"] and str(a["meta"][k]) != str(b["meta"].get(k)):
			return k
	return ""


## The embers set into the house (`plain` has nothing there): [how many, how many of them with wood right under them].
static func embers(plain: Dictionary, own: Dictionary) -> Array:
	var vol: VoxelVolume = own["vol"]
	var was: VoxelVolume = plain["vol"]
	var pal: VoxelPalette = vol.get_meta(&"m4_palette") if vol.has_meta(&"m4_palette") else VoxelPalette.new(&"cottage")
	var glow := {}
	var wood := {}
	for n: StringName in [&"ember", &"lamp", &"fire"]:
		for v: int in pal.groups.get(n, []):
			glow[v] = true
	for n2: StringName in [&"plank", &"dplank", &"oak", &"doak", &"wood"]:
		for v2: int in pal.groups.get(n2, []):
			wood[v2] = true
	var out := [0, 0]
	var s := vol.get_size()
	if was.get_size() != s:
		return out
	for y in range(1, s.y):
		for z in s.z:
			for x in s.x:
				if glow.has(vol.get_voxel(x, y, z)) and was.get_voxel(x, y, z) == 0:
					out[0] += 1
					out[1] += 1 if wood.has(vol.get_voxel(x, y - 1, z)) else 0
	return out


func _grow(rows: Array, i: int) -> void:
	var r: Array = rows[i]
	var ctx := {"culture": r[1], "biome": "temperate_meadow", "wealth": r[3]}
	var t0 := Time.get_ticks_msec()
	var plain := Craft.new().grow_structure(r[0], r[2], ctx)
	var own := Craft.new().grow_structure(r[0], r[2], ctx.merged({"home": OWN}))
	var f := fault(own)
	var o := outside_fault(plain, own)
	_mutex.lock()
	_rows.append([i, "%s %s %d w%d" % [r[0], r[1], r[2], r[3]], f, o, Time.get_ticks_msec() - t0, str(own["meta"].get("looks", [])), embers(plain, own)])
	_mutex.unlock()


func _grow_all(rows: Array) -> Array:
	_rows = []
	var id := WorkerThreadPool.add_group_task(func(i: int) -> void: _grow(rows, i), rows.size())
	while not WorkerThreadPool.is_group_task_completed(id):
		await process_frame
	WorkerThreadPool.wait_for_group_task_completion(id)
	_rows.sort()
	return _rows


func _run() -> void:
	var only: Array = []
	var seeds: Array = [101, 202]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("types="):
			only = Array(a.trim_prefix("types=").split(","))
		elif a.begins_with("seeds="):
			seeds = Array(a.trim_prefix("seeds=").split(",")).map(func(x: String) -> int: return int(x))
	ThemeTown.pack()
	SettlementPlanner.rules()
	var rows: Array = []
	for h: Array in homes():
		if only.is_empty() or only.has(h[0]):
			for s in seeds.size():
				rows.append([h[0], h[1], int(seeds[s]), (s + 1) % 4])
	var got: Array = await _grow_all(rows)
	var bad: Array = []
	var changed: Array = []
	for g: Array in got:
		print("     %-40s %6d ms  %s" % [g[1], g[4], g[5]])
		if g[2] != "":
			bad.append("%s: %s" % [g[1], g[2]])
		if g[3] != "":
			changed.append("%s: %s" % [g[1], g[3]])
	_ok(got.size() == rows.size() and not rows.is_empty() and bad.is_empty(), "OR1 OR2 %d houses of %d kinds to buy, each with a bed, a chest and a fire that are walked to: %s" % [rows.size(), rows.size() / seeds.size(), bad])
	_ok(changed.is_empty(), "OR3 outside each is the house it was: %s" % [changed])
	var set_in := got.filter(func(g: Array) -> bool: return int(g[6][0]) > 0)
	var on_boards := set_in.filter(func(g: Array) -> bool: return int(g[6][1]) > 0).map(func(g: Array) -> String: return "%s %s" % [g[1], str(g[6])])
	OwnRoom.planted = "on_planks"
	var caught := ""
	for g2: Array in set_in:
		if caught == "" and OwnRoom.planted != "":
			var b0: Array = await _grow_all([rows[int(g2[0])]])
			caught = String(b0[0][1]) if int(b0[0][6][1]) > 0 else ""
	OwnRoom.planted = ""
	_ok(on_boards.is_empty() and (set_in.is_empty() or not only.is_empty() or caught != ""), "OR8 %d fires set in, none on boards: %s; PLANTED: on the bare floor caught in %s" % [set_in.size(), on_boards, caught])
	if only.is_empty():
		_marks()
		_words()
		OwnRoom.planted = "blind"
		var b1: Array = await _grow_all([["roundhouse", "clanfolk", 101, 1]])
		_ok(b1[0][2] == "", "OR6 a house whose pieces nobody told gets its own: %s" % b1[0][2])
		OwnRoom.planted = "bare"
		var b2: Array = await _grow_all([["naust", "fjordfolk", 101, 1]])
		_ok(b2[0][2] != "", "OR6 PLANTED: a boat shed as it was built is caught: %s" % b2[0][2])
		OwnRoom.planted = ""
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


func _marks() -> void:
	var part := {"id": "p", "kind": "structure", "type": "yurt", "seed": 7, "style": {"culture": "steppe_riders", "biome": "temperate_meadow", "wealth": 1}}
	var mine := part.duplicate(true)
	mine["home"] = OWN
	_ok(CraftJob.key_of(part) == "structure|yurt|7|steppe_riders|temperate_meadow|1" and CraftJob.key_of(mine) != CraftJob.key_of(part), "OR4 its key is its own: %s" % CraftJob.key_of(mine))
	var ids: Array = range(6).map(func(i: int) -> String: return "b%d" % i)
	var rec := {"id": "vale", "tier": "village", "buildings": ids.map(func(id: String) -> Dictionary: return {"id": id, "role": "home"})}
	var marked := func(r: Dictionary) -> Array:
		var d := RegionDesign.new()
		d.sites = [{"settlement": "vale", "parts": ids.map(func(id: String) -> Dictionary: return {"id": id, "kind": "structure", "type": "croft"})}]
		RegionSites._own_houses(d, r)
		return (d.sites[0]["parts"] as Array).filter(func(p: Dictionary) -> bool: return bool((p.get("home", {}) as Dictionary).get("own", false))).map(func(p: Dictionary) -> String: return p["id"])
	var some: Array = marked.call(rec)
	_ok(some.size() == 1 and some == Array(SettlementPeople.vacant_homes(rec)), "OR5 the empty house is marked, it alone: %s" % [some])
	_ok((marked.call(rec.merged({"first": true})) as Array).is_empty(), "OR5 none in a journey of the first country")


func _words() -> void:
	var g := Craft.new().grow_structure("roundhouse", 101, {"culture": "clanfolk", "biome": "temperate_meadow", "wealth": 1, "home": OWN})
	var words: Dictionary = JSON.parse_string(JSON.stringify(g["meta"], "", true, true))
	var a := {}
	var b := {}
	Craft._inside_of(g["meta"], Vector3.ZERO, a)
	Craft._inside_of(words, Vector3.ZERO, b)
	_ok(a.has("room") and a.has("looks") and a["room"] == b["room"] and str(a["looks"]) == str(b["looks"]), "OR7 the same from the cache's words")
