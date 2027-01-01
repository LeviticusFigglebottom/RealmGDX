extends SceneTree
## What a place gives its first finder lies there to be seen (PoiFinds, data/surfacing/bodies/_finds.json). Headless, a second a kind.
##   FI1  every act with a `first` has a form of its own for it, every part of a known word and of a role that exists; no form for nothing
##   FI2  it lies in its place once, within reach of where its deed is done, not under the ground and not over a man's eyes
##   FI3  once somebody has it, it is gone, and nothing else of the place is another
##   FI4  the same looks catch a form left out and a thing that stays after it was found
## Run: godot --headless --path game --script res://tests/wild/test_place_finds.gd [-- kinds=windmill,tor]

const Finds := preload("res://world/pois/bodies/poi_finds.gd")
const WORDS: Array[String] = ["box", "pole", "lathe", "lying", "loop"]
const REACH_M := 1.6

var checks := 0
var fails := 0


func _initialize() -> void:
	_run()
	print("test_place_finds: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


static func _made(kind: String, found := {}) -> PoiCanvas:
	var spec := PoiBody.spec_of(kind, 4711, "temperate_meadow", "hearthfolk", {"only_canvas": true, "marks": {"did": {}, "found": found}})
	return PoiBody.make(spec, false)["canvas"]


static func _lying(c: PoiCanvas) -> Array:
	return (c.get_meta(PoiGem.META) as Array).filter(func(g: Dictionary) -> bool: return String(g.get("what", "")) == "find")


## What is wrong with a form; "" when nothing is.
static func _wrong(form: Dictionary, roles: Dictionary) -> String:
	if (form.get("parts", []) as Array).is_empty():
		return "no form"
	for a: Array in form["parts"]:
		if String(a[0]) not in WORDS:
			return "word " + String(a[0])
		var named := a.slice(1).filter(func(v: Variant) -> bool: return v is String)
		if named.size() != 1 or not roles.has(named[0]):
			return "role %s" % [named]
	return ""


## Is it in the air, in the ground or in the water there, as the body is drawn and as one walks on it?
static func _hangs(made: Dictionary, surfaces: Array, at: Vector3) -> bool:
	var c: PoiCanvas = made["canvas"]
	var on := Finds.under(made["faces"], at.x, at.z, at.y + 0.02)
	var cover := Finds.under(made["faces"], at.x, at.z, at.y + 0.5)
	for arr: Array in surfaces:
		on = maxf(on, Finds.under_drawn(arr, at.x, at.z, at.y + 0.02))
		cover = maxf(cover, Finds.under_drawn(arr, at.x, at.z, at.y + 0.5))
	return absf(at.y) > 0.01 and at.y - on > 0.02 or cover > at.y + 0.02 or c.vol.get_voxel(c.vi(at.x), c.vy(at.y), c.vk(at.z)) in c.ids("water")


static func _all(firsts: Array) -> Dictionary:
	var out := {}
	for one: Array in firsts:
		out[one[0]] = true
	return out


func _run() -> void:
	var only := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("kinds="):
			only = a.trim_prefix("kinds=").split(",", false)
	var forms: Dictionary = PoiStyle._json(Finds.FORMS)["finds"]
	var roles: Dictionary = PoiStyle.rules()["roles"]
	var bad := PackedStringArray()
	var used := {}
	var away := PackedStringArray()
	var stay := PackedStringArray()
	var hover := PackedStringArray()
	var lifted := 0
	var sunk := 0
	var n := 0
	for kind: String in PoiBody.rows():
		var firsts := Finds.of(kind)
		for one: Array in firsts:
			used[one[1]] = true
			var w := _wrong(forms.get(one[1], {}), roles)
			if w != "":
				bad.append("%s %s: %s" % [kind, one[1], w])
		if firsts.is_empty() or not only.is_empty() and kind not in only:
			continue
		var c := _made(kind)
		var lie := _lying(c)
		n += lie.size()
		if lie.size() != firsts.size():
			away.append("%s: %d of %d" % [kind, lie.size(), firsts.size()])
		for g: Dictionary in lie:
			var at: Vector3 = (g["xf"] as Transform3D).origin
			var from := Vector3.INF
			for h: Dictionary in c.hooks:                      # the nearest thing one does or finds somebody at
				if (h["pos"] as Vector3).distance_to(at) < from.distance_to(at):
					from = h["pos"]
			var s := PoiBody.spot_of(kind)
			var near := minf(Vector2(from.x - at.x, from.z - at.z).length(), Vector2(s.x - at.x, s.y - at.z).length())
			var i := c.vi(at.x)
			var k := c.vk(at.z)
			var foot := float(c.stand[i + k * c.sx] - c.gy) * PoiCanvas.S if i >= 0 and k >= 0 and i < c.sx and k < c.sz else 0.0
			if near > REACH_M or at.y < minf(foot, 0.0) - 0.2 or at.y > maxf(foot, from.y if from.is_finite() else 0.0) + 1.6:
				away.append("%s: %.1f m off, at %.2f over %.2f" % [kind, near, at.y, foot])
		var whole := PoiBody.spec_of(kind, 4711, "temperate_meadow", "hearthfolk", {"keep_canvas": true, "marks": {"did": {}, "found": {}}})
		var made := PoiBody.make(whole)
		var bare := PoiBody.spec_of(kind, 4711, "temperate_meadow", "hearthfolk", {"marks": {"did": {}, "found": _all(firsts)}})
		var surfaces: Array = []                                 # the place without its find, or it would lie under itself
		var mesh: ArrayMesh = PoiBody.make(bare)["mesh"]
		for q in mesh.get_surface_count():
			if mesh.surface_get_name(q) != "water":
				surfaces.append(mesh.surface_get_arrays(q))
		for g: Dictionary in _lying(made["canvas"]):               # ... and where it is drawn in the end
			var at: Vector3 = (g["xf"] as Transform3D).origin
			if _hangs(made, surfaces, at):
				hover.append("%s at %.2f, %.2f, %.2f" % [kind, at.x, at.y, at.z])
			lifted += int(_hangs(made, surfaces, at + Vector3(0.0, 0.3, 0.0)))
			sunk += int(_hangs(made, surfaces, at - Vector3(0.0, 0.1, 0.0)) or at.y <= 0.01)
		var after := _made(kind, _all(firsts))
		if not _lying(after).is_empty() or after.vol.get_data() != c.vol.get_data():
			stay.append(kind)
	for item: String in forms:
		if not used.has(item):
			bad.append("%s: no place gives it" % item)
	_gate("FI1", bad.is_empty(), "every first find has its form, and every form its place", "; ".join(bad))
	_gate("FI2", away.is_empty() and n > 0, "it lies within reach of its deed: %d finds" % n, "; ".join(away))
	_gate("FI5", hover.is_empty() and lifted == n and sunk == n, "it lies on something, and on no water; planted: lifted a foot, or sunk a hand deep, each is found out", "; ".join(hover) + " lifted %d, sunk %d of %d" % [lifted, sunk, n])
	_gate("FI3", stay.is_empty(), "found, it is gone, and the place is as it was", "; ".join(stay))
	var kept := _made("tor", {"rest": true})                   # somebody did another thing there
	_gate("FI4", _wrong({}, roles) != "" and _wrong({"parts": [["box", 0, 0, 0, 1, 1, 1, "marble", 1, 0]]}, roles) != "" and _lying(kept).size() == 1, "planted: a form left out, a role that is none; another's deed leaves it lying")
