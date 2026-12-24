extends SceneTree
## Cloud Y, scenic places by biome (docs/cloud/y/SCENIC.md): data/surfacing/scenic.json and how the country sets them down.
## Headless, no world, seconds.
##   SC1  every one of the 40 lands (37 in data/biomes, three in data/world/region_biomes) has two of its own, and no two places share a title, a line, a tale, a form or an
##        outcome (planted: a copied tale is caught)
##   SC2  each has at any hour a free act with a consequence, its own two acts, a tale and a form; its items, boons and hours
##        exist; no unfilled word (planted: a boon nobody knows)
##   SC3  each act does what it says when taken: the outcome carries the effect of the data; a thing taken is gone for days
##   SC4  a made-up country of each biome gets both of that biome's places, once each, never another biome's, clear of
##        towns and water as every place is, the same twice (planted: without the once-only rule a place stands twice)
##   SC5  the shipped file is what its sources say (tools/scenic/build_scenic.py writes it)
##   SC6  every scenic place has a form (scenic_palette.json `forms`: scenic_forms.gd or ScenicPieces), but the few named in COMING
##   SC7  each form of the second kit (ScenicPieces; test_wild_scenic_forms has the first) is whole, at most 60 000 triangles and 46 m, the same each time, follows the ground, no two alike, and
##        leaves the spot and the way to it open (planted: a wall before it)
##
## Run: godot --headless --path game --script res://tests/wild/test_wild_scenic.gd

const CD := preload("res://tests/wild/test_wild_country_data.gd")

const COMING: Array[String] = []      # forms still in work

var checks := 0
var fails := 0


class OneLand extends CD.MadeCountry:
	var land := ""
	func biome(_x: float, _z: float) -> String:
		return land


func _initialize() -> void:
	_run()
	print("test_wild_scenic: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


static func _same(ps: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var seen := {}
	for id: Variant in ps.keys():
		var p: Dictionary = ps[id]
		var all: Array = [p["title"], p["line"], p["tale"], p["form"], p["prompt"]]
		for m: Dictionary in p["more"]:
			all.append(m["result"])
		for t: Variant in all:
			if seen.has(t):
				out.append("%s and %s: %s" % [seen[t], id, String(t).left(40)])
			seen[t] = id
	return out


static func _faults(wp: WildPlaces, ps: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var hours: Dictionary = (wp.data["words"] as Dictionary)["hours_hint"]
	for id: Variant in ps.keys():
		var p: Dictionary = ps[id]
		if (p["more"] as Array).size() != 2 or String(p["tale"]).length() < 60 or String(p["form"]).length() < 60:
			out.append("%s: acts, tale or form" % id)
		var free := false
		for m: Dictionary in p["more"]:
			var e: Dictionary = m["effect"]
			if e.has("boon") and not (wp.data["boons"] as Dictionary).has(e["boon"]):
				out.append("%s: boon %s" % [id, e["boon"]])
			if e.has("item") and not (wp.data["items"] as Dictionary).has(e["item"]):
				out.append("%s: item %s" % [id, e["item"]])
			if e.has("hours") and not hours.has(e["hours"]):
				out.append("%s: hours %s" % [id, e["hours"]])
			free = free or (not e.has("cost_cp") and not e.has("hours"))
			for t: String in [m["text"], m["hint"], m["result"]]:
				if t.replace("{boon_note}", "").contains("{"):
					out.append("%s: unfilled %s" % [id, t.left(40)])
		if not free:
			out.append("%s: nothing free at every hour" % id)
	return out


func _run() -> void:
	var sc := WildPlaces.load_json(WildPlaces.SCENIC_REL)
	var ps: Dictionary = sc["places"]
	var wp := WildPlaces.new(WildPlaces.whole(WildPlaces.load_json(ValleyPlaces.ACTS_REL)))
	var short: Array[String] = []
	var biomes: Array[String] = []
	for dir: String in ["biomes", "world/region_biomes"]:
		for f: String in DirAccess.get_files_at(DataRoot.path(dir)):
			if f.ends_with(".json") and not f.begins_with("_") and not biomes.has(f.get_basename()):
				biomes.append(f.get_basename())
	for b: String in biomes:
		if ((sc["by_biome"] as Dictionary).get(b, []) as Array).size() < 2:
			short.append(b)
	var copy := ps.duplicate(true)
	copy[copy.keys()[0]]["tale"] = copy[copy.keys()[1]]["tale"]
	_gate("SC1", biomes.size() == 40 and short.is_empty() and _same(ps).is_empty() and not _same(copy).is_empty(), "two of its own for each biome, none a copy",
		"%d biomes, %d places, short %s, same %s" % [biomes.size(), ps.size(), str(short), str(_same(ps).slice(0, 3))])

	var bad := _faults(wp, ps)
	var bent := ps.duplicate(true)
	bent[bent.keys()[0]]["more"][0]["effect"]["boon"] = "no_such_boon"
	_gate("SC2", bad.is_empty() and not _faults(wp, bent).is_empty(), "each has two acts of its own, one of them free at every hour, and names only what exists", str(bad.slice(0, 5)))

	var off: Array[String] = []
	for id: Variant in ps.keys():
		var hour := 12.0
		var look := wp.resolve(String(id), "look", {"day": 5, "hour": hour, "money": 50, "st": {}, "slot_st": {}, "facts": {}})
		if not bool(look["ok"]) or String(look["text"]) != String(ps[id]["tale"]) or not bool(look["reveal"]):
			off.append("%s look" % id)
		for m: Dictionary in ps[id]["more"]:
			var e: Dictionary = m["effect"]
			hour = {"night": 23.0, "dusk": 18.5}.get(String(e.get("hours", "")), 12.0)
			var r := wp.resolve(String(id), String(m["id"]), {"day": 5, "hour": hour, "money": 50, "st": {}, "slot_st": {}, "facts": {}})
			var w: String = "%s/%s" % [id, m["id"]]
			if not bool(r["ok"]) or String(r["item"]) != String(e.get("item", "")) or String(r["boon"]) != String(e.get("boon", "")) \
					or not is_equal_approx(float(r["heal"]), float(e.get("heal", 0.0))) or int(r["cost_cp"]) != int(e.get("cost_cp", 0)) or String(r["text"]).contains("{"):
				off.append(w)
			if e.has("item"):
				var again := wp.resolve(String(id), String(m["id"]), {"day": 6, "hour": hour, "money": 50, "st": r["set"], "slot_st": {}, "facts": {}})
				if bool(again["ok"]) or String(again["text"]) == "":
					off.append(w + " twice")
	_gate("SC3", off.is_empty(), "each act does what its data says; what is taken is gone for days", str(off.slice(0, 5)))

	var wrong: Array[String] = []
	var worst := 0.0
	for b: String in biomes:
		var t := OneLand.new()
		t.land = b
		var wc := WildCountry.new(wp)
		var a := wc.plan(11, t)
		var dens := WildCountryNests.new(wc).plan(11, t, a)
		wc.add_scenic(11, t, a, dens)
		worst = maxf(worst, float(wc.stats["ms"]))
		var got := {}
		for r: Dictionary in a:
			var poi := String(r["poi"])
			if poi.begins_with(WildPlaces.SCENIC):
				got[poi] = int(got.get(poi, 0)) + 1
				var why := wc.ground_ok(t, (r["pos"] as Vector3).x, (r["pos"] as Vector3).z)
				if why != "" or String(ps[poi]["biome"]) != b:
					wrong.append("%s in %s %s" % [poi, b, why])
		for poi: Variant in sc["by_biome"][b]:
			if int(got.get(poi, 0)) != 1:
				wrong.append("%s stands %d times" % [poi, int(got.get(poi, 0))])
		for r: Dictionary in a:                             # the dens keep the room their own rule asks for
			for dn: Dictionary in dens:
				if String(r["poi"]).begins_with(WildPlaces.SCENIC) and Vector2((r["pos"] as Vector3).x - (dn["pos"] as Vector3).x, (r["pos"] as Vector3).z - (dn["pos"] as Vector3).z).length() < 260.0:
					wrong.append("%s crowds %s" % [r["poi"], dn["id"]])
		var a2 := wc.plan(11, t)
		wc.add_scenic(11, t, a2, dens)
		if str(a) != str(a2):
			wrong.append(b + " differs the second time")
	# Planted: the same kind as an ordinary place (no once-only rule) with a short repeat distance stands more than once.
	var loose := WildPlaces.new(WildPlaces.whole(WildPlaces.load_json(ValleyPlaces.ACTS_REL)))
	var lt := OneLand.new()
	lt.land = "tundra"
	loose.data["by_biome"] = {"tundra": []}
	loose.places["plain"] = (ps["sc:one_tree"] as Dictionary).duplicate(true)
	var lw := WildCountry.new(loose)
	lw.rules = lw.rules.duplicate()
	lw.rules["repeat_m"] = 1.0
	var n := 0
	for i in 2:
		if lw._spaced(Vector2(i * 400.0, 600.0), "plain", [{"pos": Vector3(1200.0, 0, 600.0), "poi": "plain"}]):
			n += 1
	var once := lw._spaced(Vector2(0, 600.0), "sc:one_tree", [{"pos": Vector3(1200.0, 0, 600.0), "poi": "sc:one_tree"}])
	_gate("SC4", wrong.is_empty() and n == 2 and not once, "each biome's country has both of its places, once, on fit ground, the same every time",
		"%s; slowest plan %.0f ms" % [str(wrong.slice(0, 5)), worst])

	_forms(ps)

	var ex: Array = []
	var py := "python3"
	var rc := OS.execute(py, ["-I", "-B", ProjectSettings.globalize_path("res://").path_join("../tools/scenic/build_scenic.py"), "--check"], ex)
	if rc == -1 or rc == 127:
		print("SKIP SC5 no python3 here")
	else:
		_gate("SC5", rc == 0, "the shipped file is what its sources say", str(ex).strip_edges())


## What is wrong with a made form: [] when it is sound.
static func form_faults(id: String, made: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if made.is_empty() or (made["arrays"][Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
		return ["%s: nothing built" % id]
	var vs: PackedVector3Array = made["arrays"][Mesh.ARRAY_VERTEX]
	var tris := (made["arrays"][Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	if tris > 60000:
		out.append("%s: %d triangles" % [id, tris])
	var box := AABB(vs[0], Vector3.ZERO)
	for q: Vector3 in vs:
		if not q.is_finite():
			return ["%s: a corner at no place" % id]
		box = box.expand(q)
	if maxf(box.size.x, box.size.z) > 46.0 or box.position.y < -6.0 or box.size.y > 48.0:
		out.append("%s: %s big" % [id, str(box.size)])
	for s: Array in made["solids"]:                                      # the spot, and three metres towards the road, stay open
		var inv := Transform3D(Basis(Vector3.UP, float(s[2])), s[0] as Vector3).affine_inverse()
		for z: float in [0.0, 1.0, 2.0, 3.0]:
			var l := inv * Vector3(0, 0.9, z)
			var h: Vector3 = (s[1] as Vector3) * 0.5
			if absf(l.x) < h.x + 0.35 and absf(l.z) < h.z + 0.35 and absf(l.y) < h.y + 0.8:
				out.append("%s: a solid at %s stands in the way at z %.0f" % [id, str(s[0]), z])
				break
	return out


func _forms(ps: Dictionary) -> void:
	var none: Array[String] = []
	var bad: Array[String] = []
	var alike := {}
	var slow := 0.0
	for id_v: Variant in ps.keys():
		var id := String(id_v).trim_prefix(WildPlaces.SCENIC)
		if ScenicStand.seen_m(String(id_v)) <= 0.0 and not COMING.has(id):
			none.append(id)
		if ScenicStand.seen_m(String(id_v)) > 0.0 and COMING.has(id):
			none.append(id + " has come: take it off COMING")
		if not ScenicPieces.has(id):
			continue
		var t0 := Time.get_ticks_usec()
		var a := ScenicPieces.make(id, 77)
		slow = maxf(slow, float(Time.get_ticks_usec() - t0) / 1000.0)
		bad.append_array(form_faults(id, a))
		var va: PackedVector3Array = a["arrays"][Mesh.ARRAY_VERTEX]
		if va != (ScenicPieces.make(id, 77)["arrays"][Mesh.ARRAY_VERTEX] as PackedVector3Array):
			bad.append(id + ": another form the second time")
		var up := ScenicPieces.make(id, 77, func(x: float, _z: float) -> float: return x * 0.12)
		if (up["arrays"][Mesh.ARRAY_VERTEX] as PackedVector3Array) == va:
			bad.append(id + ": does not follow the ground")
		var h := hash(va)
		if alike.has(h):
			bad.append("%s is %s" % [id, alike[h]])
		alike[h] = id
	var wall := {"arrays": ScenicPieces.make(ScenicPieces.ids()[0], 77)["arrays"], "solids": [[Vector3(0, 1, 1), Vector3(2, 2, 1), 0.0]]}
	_gate("SC6", none.is_empty(), "every scenic place has a form", "%d without: %s" % [none.size(), str(none.slice(0, 12))])
	_gate("SC7", bad.is_empty() and not form_faults("planted", wall).is_empty(), "each form is whole, bounded, the same each time, on its ground, and leaves the spot open (planted: a wall before it)",
		"%s; slowest %.0f ms" % [str(bad.slice(0, 6)), slow])
