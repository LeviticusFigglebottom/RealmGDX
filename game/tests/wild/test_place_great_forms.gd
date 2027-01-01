extends SceneTree
## Cloud Y (docs/cloud/y/GREAT_SIX.md): what the bodies of the great places show of their moment, without a world.
##   GF1  the chalk horse: cut clean a third at a time more of it is white; gone there is none; home it lies the other way; sulking on its back
##   GF2  the way up to its hoof is the same in every state
##   GF3  the lighthouse: in the night its lamp fails there is no fire, no light, no shutter; else there is
##   GF4  planted: a mark that says nothing to the body changes nothing
## Args: show prints the horse as one sees it from the front, seeds=<n> (5)
## Run: godot --headless --path game --script res://tests/wild/test_place_great_forms.gd

const ChalkFigure := preload("res://world/pois/bodies/y/chalk_figure.gd")

var checks := 0
var fails := 0


func _init() -> void:
	call_deferred(&"_run")


func _gate(id: String, ok: bool, what: String, more := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("  [%s] %s %s%s" % ["PASS" if ok else "FAIL", id, what, " | " + more if more != "" else ""])


## On a meadow: there the chalk is the horse's alone, on its own downs the bare places among the turf are of it too.
static func _grow(kind: String, seed_v: int, did: Array) -> Dictionary:
	var d := {}
	for k: String in did:
		d[k] = 0
	return PoiBody.make(PoiBody.spec_of(kind, seed_v, "temperate_meadow" if kind == "chalk_figure" else "coastal_cliffs", "hearthfolk", {"marks": {"did": d}, "only_canvas": true, "wear": 0.6}), false)


## What is chalk on the hill as one sees it from the front: column -> layer -> 1. The white is laid on the turf as a drawing (cut_turf), not in
## voxels any more: asked as it is asked there, the grass that comes back from the edges too.
static func _seen(m: Dictionary) -> Dictionary:
	var c: PoiCanvas = m["canvas"]
	var f: Dictionary = c.get_meta(&"figure")
	var hs: PackedFloat32Array = f["hs"]
	var nx: int = f["nx"]
	var nz: int = f["nz"]
	var out := {}
	for b in range(1, nz - 2):
		for a in range(1, nx - 2):
			var h := hs[b * nx + a]
			if h < 0.3 or hs[(b - 1) * nx + a] <= hs[(b + 1) * nx + a] + 0.01:
				continue
			var x := float(4 + a * 2 + 1 - c.cx) * 0.125
			var z := float(4 + b * 2 + 1 - c.cz) * 0.125
			var bites := 0.0
			if not (bool(f["kept"]) or h <= float(f["white"])):
				bites = maxf(minf(float(f["lost"]), 0.34) - VoxelVolume.value_noise(x * 1.1, z * 0.9, c.seed_v + 3), 0.0) * ChalkFigure.GROWN
			if ChalkFigure._from_line(f["figure"], x, h) + bites < 0.0:
				out[Vector2i(a * 2 + 4 - c.cx, roundi(h * 8.0)) / 2] = 1
	return out


static func _show(s: Dictionary) -> void:
	for y in range(36, -1, -1):
		var l := ""
		for x in range(-60, 61):
			l += "#" if s.has(Vector2i(x, y)) else " "
		if l.strip_edges() != "":
			print("|" + l)


func _run() -> void:
	PoiBody.warm()
	var args := OS.get_cmdline_user_args()
	var n := 5
	for a in args:
		if a.begins_with("seeds="):
			n = int(a.trim_prefix("seeds="))
	for q in n:
		var sd := 101 + q * 7
		var was := _grow("chalk_figure", sd, [])
		var at := {}
		for w: Array in [["old", []], ["s1", ["mo_s1"]], ["s2", ["mo_s1", "mo_s2"]], ["s3", ["mo_s1", "mo_s2", "mo_s3"]], ["gone", ["mo_s1", "mo_s2", "mo_s3", "mo_gone"]], ["home", ["mo_s1", "mo_s2", "mo_s3", "mo_gone", "mo_home"]],
				["free", ["mo_gone", "mo_free"]], ["sulks", ["mo_gone", "mo_sulks"]], ["none", ["mo_nothing"]]]:
			at[w[0]] = _grow("chalk_figure", sd, w[1])
		var s := {}
		for k: String in at:
			s[k] = _seen(at[k])
			if "show" in args and q < 2 and k in ["old", "s1", "s3", "gone", "home", "sulks"]:
				print("--- seed %d %s" % [sd, k])
				_show(s[k])
		var num: Array = ["old", "s1", "s2", "s3", "gone", "home", "free", "sulks"].map(func(k: String) -> int: return (s[k] as Dictionary).size())
		var same := func(a: String, b: String) -> float:                       # how much of a is in b as well
			var both := 0
			for v: Vector2i in s[a]:
				both += int((s[b] as Dictionary).has(v))
			return float(both) / maxf(float((s[a] as Dictionary).size()), 1.0)
		var bare := int(num[4])
		_gate("GF1 %d" % sd, num[0] <= num[1] and num[1] <= num[2] and num[2] <= num[3] and num[3] > num[0] and bare < num[3] * 0.35 and num[6] == bare and num[5] > num[3] * 0.4 and num[7] > num[3] * 0.4 \
			and float(same.call("home", "s3")) < 0.8 and float(same.call("sulks", "s3")) < 0.8,      # (a proud one stands nearly alike to both sides: three quarters of it fall on the old place)
			"whiter with each stretch, green when it is gone, the other way round, on its back", "%s; of home %.2f, of sulks %.2f lies where the old one lay" % [num, same.call("home", "s3"), same.call("sulks", "s3")])
		var hoof := func(m: Dictionary) -> Vector3:
			for h: Dictionary in m["hooks"]:
				if String(h["kind"]) == "act:ritual":
					return h["pos"]
			return Vector3.INF
		_gate("GF2 %d" % sd, at.values().all(func(m: Dictionary) -> bool: return (hoof.call(m) as Vector3).distance_to(hoof.call(was)) < 0.2), "one comes up to its hoof the same way in every state")
		_gate("GF4 %d" % sd, str(s["none"]) == str(s["old"]), "planted: a mark it does not know changes nothing")
	var lit := _light(_make_whole([]))
	var out_ := _light(_make_whole(["mo_dark"]))
	_gate("GF3", lit[0] > out_[0] and lit[1] > out_[1] and lit[2] and not out_[2], "the night its lamp fails there is no fire up there, no light and no shutter", "%s and %s" % [lit, out_])
	print("test_place_great_forms: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


static func _make_whole(did: Array) -> Dictionary:
	var d := {}
	for k: String in did:
		d[k] = 0
	return PoiBody.make(PoiBody.spec_of("lighthouse", 101, "coastal_cliffs", "hearthfolk", {"marks": {"did": d}, "state": "occupied"}), false)


static func _light(m: Dictionary) -> Array:
	return [(m["flames"] as Array).size(), (m["lights"] as Array).size(), (m["parts"] as Array).any(func(p: Dictionary) -> bool: return String(p["id"]) == "shutter")]
