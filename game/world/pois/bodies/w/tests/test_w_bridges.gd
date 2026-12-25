extends SceneTree
## Lane W's two bridges on the country's own ground: spans of 9.7 to 16 m (worldgen's ten bridges, 24 December) and land that falls
## away beside the road. Bodies only, no world, about a minute.
##   BR1  every span up to 16 m: all it offers stands on the bank, on its ground, and the country's deck is left clear
##   BR2  the keeper is within TALK_M of the place the toll is paid at
##   BR3  where the land falls beside the road one walks from it into the booth, a voxel a step
##   BR4  where the land rises on the booth's side the booth stands on the other
##   BR5  planted: the booth without its stair is caught by BR3
## Run: godot --headless --path game --script res://world/pois/bodies/w/tests/test_w_bridges.gd

const T := preload("res://tests/wild/test_place_bodies.gd")
const TALK_M := 2.8
const LANE := 2.0

var _failed := 0


func _initialize() -> void:
	_run()
	print("W_BRIDGES: %d failed" % _failed)
	quit(_failed)


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	_failed += int(not good)
	print("  [%s] [%s] %s  -- %s" % ["PASS" if good else "FAIL", id, what, str(detail).left(900)])


## `fall`: how much a metre the land falls towards +x (negative: towards -x), from the road's edge on.
func _made(kind: String, sd: int, span: float, fall := 0.0, both := false) -> Dictionary:
	var spec := PoiBody.spec_of(kind, sd, "mixed_forest", "hearthfolk", {"water": -2.5, "extras": {"span_half": span, "lane_half": LANE, "drop_m": 3.0, "deck_y": 0.0}})
	spec["keep_canvas"] = true
	if fall != 0.0:
		spec["relief"] = PoiBody.relief(kind, Vector2.ZERO, 0.0, 0.0, func(x: float, _z: float) -> float:
			var off := maxf(absf(x) - LANE, 0.0)
			return -off * absf(fall) if both else -off * signf(x) * fall)
	var m := PoiBody.make(spec, false)
	m["spec"] = spec
	return m


func _hook(m: Dictionary, k: String) -> Vector3:
	for h: Dictionary in m["hooks"]:
		if String(h["kind"]) == k:
			return h["pos"]
	return Vector3.INF


## Can he walk from the land beside the booth to its keeper? Quarter metres, a voxel up a step, a drop of 0.6 m.
func _gets_in(m: Dictionary) -> bool:
	var c: PoiCanvas = m["canvas"]
	var land: PackedInt32Array = m["land"]
	var to := _hook(m, "person:keeper")
	var side := signf(to.x)
	var seen := {}
	var open: Array = []
	for z: float in [to.z - 3.0, to.z, to.z + 2.6]:                 # from the land outward of it
		var x := side * (PoiBody.half_of("toll_bridge").x - 0.5)
		open.append([Vector2i(roundi(x * 4.0), roundi(z * 4.0)), PoiBody.land_at(m["spec"], x, z)])
	var head := 0
	while head < open.size():
		var q: Vector2i = open[head][0]
		var y: float = open[head][1]
		head += 1
		if seen.has(q):
			continue
		seen[q] = true
		if Vector2(q.x * 0.25 - to.x, q.y * 0.25 - to.z).length() < 0.6 and absf(y - to.y) < 0.3:
			return true
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var p := q + d
			if seen.has(p) or absf(p.x * 0.25 - to.x) > 7.0 or absf(p.y * 0.25 - to.z) > 5.0 or absf(p.x * 0.25) < LANE + 1.0:
				continue
			# Half a quarter at a time, as he goes: two voxels of a stair in one stride are two steps.
			var half := T.stands(c, land, (q.x + d.x * 0.5) * 0.25, (q.y + d.y * 0.5) * 0.25, y, 0.13)
			var f := T.stands(c, land, p.x * 0.25, p.y * 0.25, half, 0.13) if half != INF else INF
			if f != INF and y - f < 0.6:
				open.append([p, f])
	return false


func _run() -> void:
	PoiBody.warm()
	for kind: String in ["toll_bridge", "troll_bridge"]:  # theme-lint: ok (kind ids of the 88)
		var bad: Array = []
		var most := 0.0
		for span: float in [4.0, 7.0, 9.7, 12.0, 15.1, 16.0]:
			for sd: int in [5, 8, 23, 40]:
				var m := _made(kind, sd, span)
				most = maxf(most, float(m["ms"]))
				var c: PoiCanvas = m["canvas"]
				var half := PoiBody.half_of(kind)
				for h: Dictionary in m["hooks"]:
					var p: Vector3 = h["pos"]
					var hk := String(h["kind"])
					if absf(p.x) > half.x or absf(p.z) > half.y or ((hk.begins_with("act:") or hk.begins_with("person:")) and absf(p.z) < span):
						bad.append([span, sd, hk, p])
				var n := 0
				for k in range(c.vk(-span + 0.5), c.vk(span - 0.5)):
					for i in range(c.vi(-LANE), c.vi(LANE)):
						n += int(c.vol.get_voxel(i, c.gy + 2, k) != 0 or c.vol.get_voxel(i, c.gy + 10, k) != 0)
				if n > 0:
					bad.append([span, sd, "on the deck", n])
				var wi := T.way_in(kind, m)
				if wi != "":
					bad.append([span, sd, wi])
		_ok("BR1", bad.is_empty(), "%s: every span up to 16 m" % kind, bad if not bad.is_empty() else "%.0f ms at the most" % most)
	var far: Array = []
	var shut: Array = []
	var rises: Array = []
	var bare := 0
	var tried := 0
	for sd: int in [5, 8, 23, 40, 61, 62]:
		for span: float in [9.7, 16.0]:
			for fall: float in [0.0, 0.1, 0.25, 0.35]:
				var m := _made("toll_bridge", sd, span, fall, true)
				var keeper := _hook(m, "person:keeper")
				var toll := _hook(m, "act:toll")
				if Vector2(keeper.x - toll.x, keeper.z - toll.z).length() > TALK_M:
					far.append([sd, span, keeper, toll])
				var opens := _gets_in(m)
				if not opens:
					shut.append([sd, span, fall])
				if fall >= 0.25 and opens:                      # taken away from one he does walk into
					tried += 1
					var c: PoiCanvas = m["canvas"]
					c.clear(0, 0, c.vk(keeper.z - 0.1 + 1.4), c.sx - 1, c.gy, c.sz - 1)
					bare += int(not _gets_in(m))
			var up := _made("toll_bridge", sd, span, 0.2)
			var x := _hook(up, "person:keeper").x
			if PoiBody.land_at(up["spec"], x, _hook(up, "person:keeper").z) > 0.0:
				rises.append([sd, span, x])
	_ok("BR2", far.is_empty(), "the keeper is spoken to from where the toll is paid", far)
	_ok("BR3", shut.is_empty(), "where the land falls beside the road one walks into the booth", shut)
	_ok("BR4", rises.is_empty(), "the booth stands where the land does not rise into it", rises)
	_ok("BR5", tried > 0 and bare == tried, "planted: a booth without its stair is caught", "%d of %d" % [bare, tried])
