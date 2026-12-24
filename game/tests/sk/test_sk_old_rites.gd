extends SceneTree
## Cloud SK, the old rites (docs/cloud/sk/MAGIC_PLACES.md): the rules, the data and what a rite leaves on a body. No world; under a minute.
##   OR1  the data: every rite can be done, costs, gives only what the game has, is explained and remembered; planted faults are named
##   OR2  one way shuts the other, a rite waits for the one it needs, and what it ended is off the card
##   OR3  what was done is seen: six seeds of each kind, with and without; one can still stand at every thing; a rite nobody draws is caught
##   OR4  the thing a spell is laid on is there: before its hook, for twelve seeds; a spell past it, or at the sky, is not laid on it
##   OR5  what can be learned at a rite can be learned elsewhere too: no school and no shape stands at one place only
## Run: godot --headless --path game --script res://tests/sk/test_sk_old_rites.gd

const T := preload("res://tests/wild/test_place_bodies.gd")
const HOME := {"standing_stones": "highland_moor", "wishing_well": "blossom_vale", "fairy_ring": "blossom_vale", "ice_shrine": "glacier", "glass_garden": "obsidian_fields",
	"resonance_spire": "crystal_barrens", "skyshard_isle": "skyshard_reach", "inverted_waterfall": "skyshard_reach", "mirage_pool": "desert_dunes", "mirage_shrine": "desert_dunes",
	"spore_shrine": "fungal_forest", "sulfur_vent": "ashlands", "hanging_tree": "deepwood", "haunted_manor": "witchwood"}
const SEEN_VOXELS := 10

var checks := 0
var fails := 0


func _initialize() -> void:
	PoiBody.warm()
	_run()
	print("sk_old_rites: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 5 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _grow(kind: String, seed_v: int, rites: Array) -> Dictionary:
	var marks := {"did": {}}
	if not rites.is_empty():
		marks["rites"] = rites
	return T.grow(kind, seed_v, [HOME.get(kind, "temperate_meadow"), "hearthfolk"], 0.0, {"marks": marks, "only_canvas": true})


## How many voxels differ, counted up to a thousand.
static func _changed(a: PoiCanvas, b: PoiCanvas) -> int:
	var p := a.vol.get_data()
	var q := b.vol.get_data()
	if p == q:
		return 0
	var n := 0
	for i in mini(p.size(), q.size()):
		if p[i] != q[i]:
			n += 1
			if n >= 1000:
				break
	return n


func _run() -> void:
	var wp := WildPlaces.new(WildPlaces.load_json(WildPlaces.DATA_REL))
	var rules := SpellCraft.rules()
	var schools: Array = (rules["skill_of"] as Dictionary).keys()
	var forms: Array = (rules["start"]["forms"] as Array) + (rules["forms"] as Dictionary).keys()
	var skills: Array = ["elements", "mysteries"]
	var d := OldRites.doc()
	var errs := OldRites.check(d, wp, schools, forms, skills)
	var bad: Dictionary = d.duplicate(true)
	bad["kinds"]["standing_stones"]["rites"][0]["cast"] = ["thunder"]
	bad["kinds"]["wishing_well"]["rites"][1].erase("price")
	bad["kinds"]["wishing_well"]["rites"][2].erase("closes")
	bad["kinds"]["fairy_ring"]["rites"][0]["win"]["learn"] = ["forms", "dance"]
	bad["kinds"]["ice_shrine"]["rites"][0]["shuts"] = ["offering"]
	bad["kinds"]["ice_shrine"]["rites"][1].erase("after")
	var named := OldRites.check(bad, wp, schools, forms, skills)
	_gate("OR1", errs.is_empty() and (d["kinds"] as Dictionary).size() >= 4 and named.size() == 6, "every rite can be done, costs, and is remembered; six planted faults are named", "%s; planted %d: %s" % [errs, named.size(), named])

	var ids := func(poi: String, pst: Dictionary) -> Array: return OldRites.open(poi, pst).map(func(r: Dictionary) -> String: return String(r["id"]))
	var well0: Array = ids.call("wishing_well", {})
	var well1: Array = ids.call("wishing_well", {"rite_raise": 4})
	var well2: Array = ids.call("wishing_well", {"rite_raise": 4, "rite_take": 4})
	var ice: Array = ids.call("ice_shrine", {"rite_watch": 9})
	_gate("OR2", well0 == ["raise"] and well1 == ["take", "give"] and well2.is_empty() and ice.is_empty()
		and OldRites.is_shut("wishing_well", {"rite_take": 4}, "ritual") and not OldRites.is_shut("wishing_well", {"rite_give": 4}, "ritual")
		and OldRites.is_shut("ice_shrine", {"rite_free": 4}, ValleyMagicLife.VIGIL + "sanctity") and not OldRites.is_shut("ice_shrine", {}, "pray"),
		"one way shuts the other, and what is ended is off the card", "%s %s %s %s" % [well0, well1, well2, ice])

	var unseen: Array[String] = []
	var stuck: Array[String] = []
	var astray: Array[String] = []
	var least := {}
	for poi: String in d["kinds"]:
		if not PoiBody.has_body(poi):
			print("INFO %s has no body on this tree: what its rites leave is not seen yet" % poi)
			continue
		for n in 12:
			var plain := _grow(poi, 9001 + n * 37, [])
			var c: PoiCanvas = plain["canvas"]
			for r: Dictionary in d["kinds"][poi]["rites"]:
				if r.has("cast"):
					var h := OldRitesMarks.at_hook(c, String(r["at"]))
					if h.is_empty() or not (bool(r.get("low", false)) or _there(c, h, float(r.get("at_m", 0.0)), 2.7 if is_zero_approx(float(r.get("at_m", 0.0))) else 0.9)):
						astray.append("%s.%s@%d" % [poi, r["id"], n])
				if n >= 6:
					continue
				var before: Array = [r["needs"]] if r.has("needs") else []
				var a := plain if before.is_empty() else _grow(poi, 9001 + n * 37, before)
				var b := _grow(poi, 9001 + n * 37, before + [r["id"]])
				var diff := _changed(a["canvas"], b["canvas"])
				var key := "%s.%s" % [poi, r["id"]]
				# (the well that is given stays as the raised one: what shows there is the copper's own, the day's `did`)
				if key != "wishing_well.give":
					least[key] = mini(int(least.get(key, 1 << 30)), diff)
					if diff < SEEN_VOXELS:
						unseen.append("%s@%d (%d)" % [key, n, diff])
				for hk: Dictionary in b["hooks"]:
					if String(hk["kind"]).begins_with("act:"):
						var hp: Vector3 = hk["pos"]
						if is_finite(T.stands(a["canvas"], PackedInt32Array(), hp.x, hp.z, hp.y)) and not is_finite(T.stands(b["canvas"], PackedInt32Array(), hp.x, hp.z, hp.y)):
							stuck.append("%s@%d %s" % [key, n, hk["kind"]])
	var nobody := _changed(_grow("standing_stones", 9001, [])["canvas"], _grow("standing_stones", 9001, ["unknown"])["canvas"])
	_gate("OR3", unseen.is_empty() and stuck.is_empty() and nobody == 0, "what was done is seen on six of each, and nobody is stuck by it", "unseen %s; stuck %s; fewest voxels %s; a rite nobody draws changes %d" % [unseen, stuck, least, nobody])

	var thing := Vector3(0, 0, 3)
	var eye := Vector3(0, 1.6, 0)
	var on := OldRites.laid_on(eye, Vector3(0, 1.2, 2.6), thing, 2.0)
	var past := OldRites.laid_on(eye, Vector3(6, 1.2, 2.6), thing, 2.0)
	var sky := OldRites.laid_on(eye, Vector3(0, 30, 12), thing, 2.0)
	_gate("OR4", astray.is_empty() and on and not past and not sky, "the thing a spell is laid on stands before its hook; past it or at the sky is not on it", "astray %s; on %s past %s sky %s" % [astray, on, past, sky])

	var only: Array[String] = []
	for poi: String in d["kinds"]:
		for r: Dictionary in d["kinds"][poi]["rites"]:
			var l: Array = (r["win"] as Dictionary).get("learn", [])
			if not l.is_empty() and not (rules[l[0]] as Dictionary).has(l[1]):
				only.append("%s.%s" % [poi, r["id"]])
	_gate("OR5", only.is_empty(), "nothing is taught at one place only", str(only))


## Something solid within `r` of the point `m` before a hook, between his knee and his head.
static func _there(c: PoiCanvas, h: Array, m: float, r: float) -> bool:
	var o: Vector3 = h[0]
	var q := Vector2(o.x, o.z) + (h[1] as Vector2) * m
	var n := c.vn(r)
	for dk in range(-n, n + 1):
		for di in range(-n, n + 1):
			for y in range(c.vy(o.y) + 3, c.vy(o.y) + 15):
				if c.vol.get_voxel(c.vi(q.x) + di, y, c.vk(q.y) + dk) != 0:
					return true
	return false
