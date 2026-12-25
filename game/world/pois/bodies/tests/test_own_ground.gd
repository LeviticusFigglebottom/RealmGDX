extends SceneTree
## A place's own ground is the country's surface, only shaped (lead, 25 December): what a body lays of earth in voxels is told here, kind by
## kind, on level land and on land that falls 1 in 8: how much of its ground, how much of it stands two voxels and more over the land,
## how much is water in voxels, and how much is the earth bank PoiBody heaps round a level floor.
##   OG1  no kind lays earth in voxels but those whose row says `built` (a barrow, a cairn, a quay)
##   OG2  no kind draws standing water in voxels
##   OG3  no bank is heaped in voxels
## godot --headless --path game --script res://world/pois/bodies/tests/test_own_ground.gd [-- kinds=windmill,waterhole]

const LANDS := [["temperate_meadow", "hearthfolk"], ["taiga", "fjordfolk"], ["desert_dunes", "wellfolk"]]
const SOME_M2 := 1.0


func _initialize() -> void:
	_run.call_deferred()


## [m2 of earth on top, m2 of it two voxels and more over the land, m2 of water]
static func laid(kind: String, sd: int, slope: float) -> Array:
	var spec := PoiBody.spec_of(kind, 501 + sd, LANDS[sd][0], LANDS[sd][1], {"keep_canvas": true})
	var half := PoiBody.half_of(kind)
	spec["relief"] = PoiBody.relief(kind, Vector2.ZERO, 0.0, 0.0, func(x: float, _z: float) -> float: return minf(0.0, (x - half.x) * slope))
	var m := PoiBody.make(spec, false)
	var c: PoiCanvas = m["canvas"]
	var land: PackedInt32Array = m["land"]
	var what := {}
	for role: String in PoiBody.EARTH:
		for id_v: int in c.ids(role):
			what[id_v] = 1
	for id_w: int in c.ids("water"):
		what[id_w] = 2
	var out := [0.0, 0.0, 0.0]
	for k in c.sz:
		for i in c.sx:
			var t := c.vol.get_column_top(i, k)
			var is_ := int(what.get(c.vol.get_voxel(i, t, k), 0)) if t >= 0 else 0
			if is_ == 2:
				out[2] += 1.0 / 64.0
			elif is_ == 1:
				out[0] += 1.0 / 64.0
				if t - land[i + k * c.sx] >= 2:
					out[1] += 1.0 / 64.0
	return out


func _run() -> void:
	var only: PackedStringArray = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("kinds="):
			only = a.substr(6).split(",", false)
	PoiBody.warm()
	var fails := 0
	var n := [0, 0, 0, 0]
	for kind: String in PoiBody.rows():
		if not only.is_empty() and kind not in only:
			continue
		var r := PoiBody.row(kind)
		var flat := [0.0, 0.0, 0.0]
		var fall := [0.0, 0.0, 0.0]
		for sd in 3:
			var a := laid(kind, sd, 0.0)
			var b := laid(kind, sd, 0.125)
			for q in 3:
				flat[q] += a[q] / 3.0
				fall[q] += b[q] / 3.0
		var bank: float = maxf(fall[0] - flat[0], 0.0) if String(r.get("lay", "level")) == "level" else 0.0
		var bad: bool = (flat[0] > SOME_M2 and not bool(r.get("built", false))) or flat[2] > SOME_M2 or bank > SOME_M2
		n[0] += 1
		n[1] += int(flat[0] > SOME_M2)
		n[2] += int(flat[2] > SOME_M2)
		n[3] += int(bank > SOME_M2)
		fails += int(bad)
		var h := PoiBody.half_of(kind)
		print("%s OG %s %s, %s on %s, %.0f m2: earth %.0f, of it heaped %.0f; water %.0f; bank on falling land %.0f" % ["FAIL" if bad else "PASS", r["lane"], kind, r.get("lay", "level"), r.get("ground", "level"), h.x * h.y * 4.0, flat[0], flat[1], flat[2], bank])
	print("%s OG in all %d kinds: %d lay earth in voxels, %d water, %d a bank" % ["FAIL" if fails > 0 else "PASS", n[0], n[1], n[2], n[3]])
	print("SUMMARY test_own_ground: %d failed" % fails)
	quit(0 if fails == 0 else 1)
