extends SceneTree
## The furniture of every house of every people, drawn finer than its voxels (FineRooms, FinePieces).
##   FR1  the house one walks in is the same to the voxel with and without it, for every form of every people
##   FR2  what one sees keeps to the body one walks against: no piece reaches more than three voxels out of its box, and what one lies or sits
##        on is as high as the body has it
##   FR3  two houses of one prefab side by side are not furnished with the same things to the piece, in every form
##   FR4  a house asks for a people, means and a seed: none of it names a place or a resident
##   FR5  a journey keeps the rooms it was begun with; one begun today has these in every kind of house, in the towns and in the walked one
##   FR6  a house's things are there before he can look in, stay while he is near, and go far behind him
##   planted faults: -- plant=body | reach | same | far
##   godot --headless --path game --script res://tests/rooms/test_fine_rooms.gd

const Craft := preload("res://world/grammar/voxel_craft.gd")
const REACH := 3.0
const SOURCES := ["res://world/interiors/fine_rooms.gd", "res://world/interiors/fine_pieces.gd"]
const TOLD := ["Belorgard", "Belabrook", "Flagon", "Harrow", "Aldric", "Hartley", "Fenwick", "Merrow", "Tenpenny"]      # theme-lint: ok (names that must not be there)
const OLDER := ["cottage", "croft", "longhouse", "townhouse", "shop_house", "inn", "tavern", "smithy", "general_store", "manor_house", "palace", "chapel", "temple", "apothecary", "warehouse", "stabbur", "tree_house"]      # theme-lint: ok (ids of forms)
const PEOPLES := {"clanfolk": ["roundhouse", "blackhouse", "broch", "chief_blackhouse", "clan_store", "land_house"], "fenfolk": ["stilt_house", "stilt_long", "stilt_store", "eel_house"],  # theme-lint: ok (ids of forms)
	"imperial": ["villa", "insula", "taberna", "podium_temple", "basilica"], "fjordfolk": ["boat_longhouse", "naust", "stave_hall", "fjord_store", "fjord_farm", "chief_mead_hall", "stabbur"],  # theme-lint: ok (ids of forms)
	"wellfolk": ["court_house", "dome_house", "wind_house", "dome_temple", "water_court"], "steppe_riders": ["yurt", "yurt_great", "wagon_tent", "khan_tent"],  # theme-lint: ok (ids of forms)
	"canopy_kin": ["saddle_house", "spirit_house", "tree_house"], "hedgefolk": ["burrow", "burrow_long"], "forgefolk": ["hold_house", "vent_house", "hold_hall"]}  # theme-lint: ok (ids of forms)

var fails := 0
var plant := ""


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, str(detail).left(1400)])
	fails += 0 if good else 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("plant="):
			plant = a.trim_prefix("plant=")
	if not plant in ["far"]:
		_houses()
	_names()
	_journeys()
	await _near_and_far()
	print("fine_rooms: %d failed" % fails)
	quit(1 if fails > 0 else 0)


static func _people_of(kind: String) -> String:
	for p: String in PEOPLES:
		if kind in (PEOPLES[p] as Array):
			return p
	return "hearthfolk"


func _houses() -> void:
	var kinds: Array = HouseFill.rows().keys()
	for o: String in OLDER:
		if not o in kinds:
			kinds.append(o)
	kinds.sort()
	var craft := Craft.new()
	craft.surfaces_only = true
	var other: Array = []
	var out: Array = []
	var low: Array = []
	var same: Array = []
	var bare: Array = []
	var ms := 0.0
	var corners := 0
	var n := 0
	for kind: String in kinds:
		for use: String in ["home", "inn"]:
			if use == "inn" and not HouseFill.takes(kind):
				continue
			var who := _people_of(kind)
			var wealth := 1 if use == "home" else 2
			var ctx := {"culture": who, "biome": "temperate_meadow", "wealth": wealth, "rooms": RoomsSwitch.LIVED_IN if HouseFill.takes(kind) else 0, "use": use}
			var a: Dictionary = craft.grow_structure(kind, 127, ctx)
			if a.is_empty():
				continue
			var b: Dictionary = craft.grow_structure(kind, 127, ctx.merged({"fine": 1}))
			if plant == "body":
				(b["vol"] as VoxelVolume).set_voxel(1, 1, 1, 7)
			var before := (b["vol"] as VoxelVolume).get_data()
			var pf: Dictionary = craft.finish_structure(b)
			if before != (a["vol"] as VoxelVolume).get_data():
				other.append(kind + "/" + use)
			if not pf.has("fine"):
				bare.append(kind + "/" + use)
				continue
			n += 1
			var set_of: Dictionary = pf["fine"]
			var t0 := Time.get_ticks_usec()
			var one := FineRooms.arrays_of(set_of, FineRooms.style_of({"id": "a_b1", "seed": 127, "style": {"culture": who, "wealth": wealth}}))
			ms += float(Time.get_ticks_usec() - t0) / 1000.0
			corners += (one[0][Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			var two := FineRooms.arrays_of(set_of, FineRooms.style_of({"id": "a_b1" if plant == "same" else "a_b2", "seed": 127, "style": {"culture": who, "wealth": wealth}}))
			if (one[0][Mesh.ARRAY_VERTEX] as PackedVector3Array) == (two[0][Mesh.ARRAY_VERTEX] as PackedVector3Array):
				same.append(kind + "/" + use)
			for r: Array in set_of["rows"]:
				var far := _reach(r, set_of, who, wealth)
				if far.x > REACH:
					out.append("%s/%s %s %.1f" % [kind, use, r[0], far.x])
				if absf(far.y) > 2.5 and FinePieces.thing(String(r[0])) in ["bed", "bench"]:
					low.append("%s/%s %s %.1f" % [kind, use, r[0], far.y])
	_ok("FR1", other.is_empty() and n > 60, "the house is the same to the voxel, with its things drawn and without, in %d houses; without any piece told: %d" % [n, bare.size()], other if not other.is_empty() else bare)
	_ok("FR2", out.is_empty() and low.is_empty(), "no piece reaches out of its body, and beds and benches are as high as theirs", [out.size(), out, low])
	_ok("FR3", same.is_empty(), "two houses of one prefab have not the same things", same)
	print("COST a house: %.0f ms on a worker, %d corners, %.0f kB" % [ms / maxf(n, 1.0), corners / maxi(n, 1), float(corners) / maxf(n, 1.0) * 52.0 / 1024.0])


## (how far the drawn piece goes out of its box at the sides, how much higher than its body it is where one lies): voxels.
func _reach(r: Array, set_of: Dictionary, who: String, wealth: int) -> Vector2:
	var got := FineRooms.arrays_of({"rows": [r], "at": set_of["at"], "stuff": set_of["stuff"]}, FinePieces.of(who, wealth, 5))
	var n: PackedInt32Array = r[1]
	var o := Vector3(n[0], n[1], n[2]) + (set_of["at"] as Vector3)
	var e := o + Vector3(n[3], 0, n[4]) * n[7] + Vector3(n[5], 0, n[6]) * n[8]
	var lo := Vector2(minf(o.x, e.x), minf(o.z, e.z))
	var hi := Vector2(maxf(o.x, e.x), maxf(o.z, e.z))
	var far := 0.0
	var top := -INF
	for s: Variant in got.slice(0, 2):
		if typeof(s) == TYPE_NIL:
			continue
		for v: Vector3 in (s as Array)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			var q := v * 16.0 + (Vector3(5, 0, 0) if plant == "reach" else Vector3.ZERO)
			far = maxf(far, maxf(maxf(lo.x - q.x, q.x - hi.x), maxf(lo.y - q.z, q.z - hi.y)))
			var m := Vector2(q.x, q.z) - (lo + hi) * 0.5
			if absf(m.x) < 3.0 and absf(m.y) < 3.0:
				top = maxf(top, q.y - o.y)
	return Vector2(far, top - float(n[10]) if top > -INF else 0.0)


func _names() -> void:
	var found: Array = []
	for p: String in SOURCES:
		var src := FileAccess.get_file_as_string(p).replace("in the grain of the Flagon", "").replace("FlagonLook", "")
		for t: String in TOLD:
			if src.contains(t):
				found.append([p.get_file(), t])
	var a := FineRooms.style_of({"id": "x", "seed": 3, "style": {"culture": "fenfolk", "wealth": 2}, "home": {"who": "Somebody", "trade": "bakery"}})      # theme-lint: ok (a trade id)
	var b := FineRooms.style_of({"id": "x", "seed": 3, "style": {"culture": "fenfolk", "wealth": 2}})
	_ok("FR4", found.is_empty() and a == b, "a house's things ask for a people, means and a seed alone", found)


func _journeys() -> void:
	var was := RoomsSwitch.now()
	var got := {}
	for rev: int in [0, 1, 2, 4, 5]:
		RoomsSwitch.play(rev)
		var fine := 0
		for kind: String in ["cottage", "inn", "stilt_house", "warehouse", "temple"]:      # theme-lint: ok (ids of forms)
			var site := {"kind": "structure", "type": kind, "seed": 1}
			RoomsSwitch.tell(site, kind)
			fine += int(site.get("fine", 0))
			if (int(site.get("fine", 0)) > 0) != RoomsSwitch.tag(site).contains("fine"):
				fine = -99
		got[rev] = fine
	RoomsSwitch.play(was)
	_ok("FR5", got == {0: 0, 1: 0, 2: 0, 4: 0, 5: 5} and RoomsSwitch.NEW_JOURNEYS >= RoomsSwitch.FINE_PIECES, "older journeys keep their rooms, one begun today has these in every kind", got)


func _near_and_far() -> void:
	var craft := Craft.new()
	craft.surfaces_only = true
	var pf: Dictionary = craft.finish_structure(craft.grow_structure("cottage", 127, {"culture": "hearthfolk", "biome": "temperate_meadow", "wealth": 1, "fine": 1}))
	var houses: Array = []
	for i in 6:
		houses.append([Transform3D(Basis.IDENTITY, Vector3(i * 30.0, 0, 0)), pf["fine"], FinePieces.of("hearthfolk", 1, i)])
	var n := FineRooms.make(houses, null, null)
	n.set_process(false)
	root.add_child(n)
	var eye := Vector3(0, 1.6, 0)
	for _k in 600:
		n.step(eye)
		await create_timer(0.02).timeout
		if FineRooms.all_hung(eye, FineRooms.DRAW_M - 1.0):
			break
	var near := n.get_child_count()
	var walked := true
	for x in range(0, 150, 2):                                      # he rides past them, ten metres a second: each is there before he is within twelve metres
		eye.x = float(x)
		n.step(eye)
		await create_timer(0.2).timeout
		walked = walked and FineRooms.all_hung(eye, 12.0)
	eye.x = 90.0 if plant == "far" else 1000.0
	for _q in 30:
		n.step(eye)
		await create_timer(0.02).timeout
	_ok("FR6", near == 2 and walked and n.get_child_count() == 0, "drawn before he can look in, gone far behind him", [near, walked, n.get_child_count()])
	n.queue_free()
	await process_frame
