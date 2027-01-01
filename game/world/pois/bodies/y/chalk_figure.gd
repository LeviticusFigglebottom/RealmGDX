extends RefCounted
## The chalk hill figure: a great horse cut through the turf of a down, so that the white under it shows, seen across a whole
## country. Grass takes it back year by year; whoever scours it clean claims the downs, and sets his pole there.
##   plan    the down itself, five by the seed, each in its own lie and length, turned and mirrored:
##           `scarp` a steep face, the horse high up on it, a beacon on the edge; `long` a low back from end to end, a barrow with its
##           stone door on the crown; `knoll` round, a ring bank about its head and a thorn in it; `combe` a hollow with arms, the horse
##           on one flank, a spring on its floor; `slip` one half gone down in some wet winter, and part of the horse with it
##   horse   one of five, on another part of the hill each time: old and running, proud, rearing, leaping, a mare with her foal
##   card    ritual: at the lowest hoof, by the scourers' trod (that stretch white and keen-edged, the sods heaped, a pennant set up);
##           rest: on the turf bench
##   beasts  sheep on the down; what the scourers left: spade, broom, basket
##   snow    where the land's own cover is white the figure is cut down to the dark

const L := preload("res://world/pois/bodies/y/land_shapes.gd")
const Green := preload("res://world/pois/bodies/poi_green.gd")
const Sod := preload("res://world/pois/bodies/poi_sod.gd")
const GROWN := 2.6                       # how far the grass comes in over the white from its edges: one sees that it wants scouring, and that it has been
const WAY_Z := 9.7                       # nothing of the hill stands before this at its middle: the way in

## The drawings, seen from the front: strokes [half width, x, y, x, y, ...], to 24 wide and 6.6 high, looking to +x.
const HORSES := {
	"old": [
		[0.34, -11.4, 2.6, -9.6, 3.6, -7.0, 4.2, -4.0, 4.0, -1.0, 3.8, 2.0, 4.0, 4.6, 4.7, 6.6, 5.4], [0.24, -0.6, 3.3, 1.6, 3.2, 4.4, 3.9],
		[0.26, 6.6, 5.4, 8.4, 5.6, 9.8, 5.1, 10.9, 4.2], [0.18, 9.0, 4.9, 9.9, 4.0], [0.17, 7.2, 5.5, 6.9, 6.3], [0.17, 7.9, 5.6, 7.9, 6.3], [0.22, 8.05, 4.75, 8.1, 4.75],
		[0.27, 4.8, 4.5, 6.4, 3.2, 9.0, 3.0, 9.6, 1.7], [0.27, 3.0, 2.7, 4.2, 1.5, 7.0, 1.1, 7.4, 0.3],
		[0.29, -5.4, 3.8, -6.6, 2.4, -9.2, 1.8, -10.0, 0.7], [0.27, -3.2, 2.9, -3.7, 1.6, -5.8, 0.9, -6.2, 0.2]],
	"proud": [
		[1.15, -3.6, 3.5, 0.0, 3.4, 3.4, 3.6], [0.85, -3.8, 3.6, -3.5, 3.4], [0.75, 3.8, 3.9, 5.2, 4.9, 6.2, 5.6], [0.42, 6.2, 5.7, 7.6, 5.3, 8.7, 4.6], [0.16, 6.0, 6.0, 6.1, 6.5],
		[0.36, -4.3, 2.9, -4.9, 1.7, -4.6, 0.3], [0.34, -3.0, 2.6, -3.1, 1.4, -2.9, 0.3], [0.34, 3.0, 2.6, 3.1, 1.4, 2.9, 0.3], [0.36, 4.0, 2.9, 4.6, 1.8, 5.6, 1.2],
		[0.26, -4.6, 4.2, -6.0, 4.2, -6.7, 2.8, -6.6, 1.3]],
	"rearing": [
		[1.0, -2.8, 2.3, -0.6, 3.1, 1.6, 3.9], [0.62, 1.8, 4.2, 2.9, 5.2, 3.6, 5.8], [0.36, 3.6, 5.8, 4.9, 5.5, 5.9, 4.8], [0.15, 3.4, 6.1, 3.3, 6.6],
		[0.36, -3.2, 2.0, -4.6, 1.4, -3.9, 0.3], [0.34, -2.0, 1.7, -2.0, 0.9, -1.2, 0.2], [0.29, 2.2, 3.9, 4.6, 4.0, 5.6, 3.1], [0.29, 1.7, 3.2, 3.9, 2.8, 4.4, 1.8],
		[0.28, -3.6, 2.7, -5.6, 3.6, -7.6, 3.2, -8.8, 1.8], [0.2, 2.4, 5.4, 1.4, 5.6, 0.6, 5.3]],
	"leaping": [
		[0.85, -3.4, 2.8, 0.0, 3.6, 3.0, 4.0], [0.52, 3.2, 4.2, 5.0, 5.3], [0.36, 5.0, 5.4, 7.3, 4.7], [0.16, 4.9, 5.8, 4.6, 6.4],
		[0.29, 3.2, 3.6, 5.6, 3.1, 7.6, 3.6], [0.27, 2.6, 3.2, 4.8, 2.2, 6.8, 2.4], [0.32, -3.4, 2.5, -5.6, 1.7, -7.8, 2.1], [0.29, -2.6, 2.2, -4.6, 0.9, -6.8, 0.8],
		[0.25, -4.1, 3.2, -6.2, 4.0, -8.4, 3.4]],
	"mare": [
		[0.24, -6.0, 3.9, -4.0, 4.5, -1.0, 4.2, 1.4, 4.4, 3.2, 5.6, 4.6, 6.1, 6.6, 5.0, 6.2, 4.5, 4.6, 4.8, 3.6, 3.7, 3.4, 2.4], [0.2, 4.4, 6.1, 4.3, 6.6], [0.2, 4.95, 5.4, 5.0, 5.4],
		[0.24, 3.4, 2.4, 3.6, 0.4], [0.24, 2.4, 2.6, 2.3, 0.4], [0.24, 2.4, 2.6, -0.6, 2.3, -3.4, 2.7], [0.24, -3.4, 2.7, -3.6, 0.4], [0.24, -5.0, 2.6, -5.3, 0.4], [0.24, -6.0, 3.9, -5.6, 3.0, -5.0, 2.6],
		[0.22, -6.0, 3.9, -7.3, 3.4, -7.6, 1.6],
		[0.42, 7.0, 1.9, 8.6, 2.0], [0.3, 8.8, 2.1, 9.6, 2.8], [0.22, 9.6, 2.9, 10.4, 2.5], [0.17, 6.8, 1.6, 6.6, 0.4], [0.17, 7.4, 1.6, 7.5, 0.4], [0.17, 8.5, 1.7, 8.4, 0.4], [0.17, 9.0, 1.8, 9.3, 0.4], [0.14, 6.7, 2.1, 6.0, 1.6]],
}


static func plan(spec: Dictionary) -> Dictionary:
	var s := int(spec["seed"])
	var u := func(n: int) -> float: return VoxelVolume.hash3(int(VoxelVolume.hash3(s, n, 53) * 999983.0), n, 11)
	var form: String = ["scarp", "long", "knoll", "combe", "slip"][L.pick(s, 9, 5)]
	var side := 1.0 if float(u.call(2)) < 0.5 else -1.0
	var p := {"form": form, "side": side, "look": 1.0 if float(u.call(3)) < 0.5 else -1.0, "u": float(u.call(4)), "v": float(u.call(5)), "w": float(u.call(6)), "seed": s}
	var fit: Array = {"scarp": ["old", "proud", "leaping", "rearing", "mare"], "long": ["old", "leaping", "proud"], "knoll": ["proud", "rearing", "leaping"],
		"combe": ["leaping", "proud", "rearing"], "slip": ["old", "proud", "leaping"]}[form]
	p["pose"] = fit[L.pick(s, 8, fit.size())]
	# mid: its middle; turn: how it lies; long, deep: half its ground; high; fig: the horse's middle in x and foot as part of the height; big: metres to a unit
	match form:
		"scarp":
			p.merge({"mid": Vector2(side * (0.5 + 2.0 * p["u"]), -1.0 - 1.4 * p["v"]), "turn": 0.42 * (float(u.call(7)) - 0.5), "long": 10.5 + 3.5 * p["w"], "deep": 8.4 + 1.6 * float(u.call(8)),
				"high": 7.8 + 1.4 * float(u.call(9)), "fig": Vector2(side * 1.5 * p["u"], 0.36), "big": 0.74 + 0.10 * p["w"]})
		"long":
			p.merge({"mid": Vector2(side * 2.4 * float(u.call(10)), 1.8 - 5.0 * p["u"]), "turn": 0.8 * (float(u.call(7)) - 0.5), "long": 11.0 + 3.6 * p["w"], "deep": 4.4 + 2.8 * float(u.call(8)),
				"high": 4.6 + 0.9 * float(u.call(9)), "fig": Vector2(-side * (1.0 + 2.6 * p["v"]), 0.12), "big": 0.80 + 0.10 * p["w"]})
		"knoll":
			p.merge({"mid": Vector2(side * (0.8 + 4.6 * p["u"]), -0.6 - 2.4 * p["v"]), "turn": PI * float(u.call(7)), "long": 8.6 + 2.6 * p["w"], "deep": 8.2 + 1.8 * float(u.call(8)),
				"high": 5.8 + 1.0 * float(u.call(9)), "fig": Vector2(side * (0.8 + 4.6 * p["u"]), 0.10), "big": 0.76 + 0.10 * p["w"]})
		"combe":
			p.merge({"mid": Vector2(side * (3.4 * p["u"] - 0.6), 5.0 + 2.2 * p["v"]), "turn": 0.5 * (float(u.call(12)) - 0.5), "long": 8.4 + 1.6 * p["w"], "deep": 4.6 + 1.5 * float(u.call(8)),
				"high": 4.6 + 1.1 * float(u.call(9)), "fig": Vector2(-side * (1.6 + 1.4 * p["w"]), 0.12), "big": 0.70 + 0.08 * p["w"], "arm": 0.6 + 1.0 * float(u.call(10)), "arm2": 0.1 + 0.9 * float(u.call(11))})
		_:
			p.merge({"mid": Vector2(-side * (2.8 * p["u"] - 0.6), -1.2 - 1.8 * p["v"]), "turn": 0.6 * (float(u.call(7)) - 0.5), "long": 11.4 + 2.4 * p["w"], "deep": 7.8 + 1.2 * float(u.call(8)),
				"high": 6.3 + 1.0 * float(u.call(9)), "fig": Vector2(-side * 1.4, 0.16), "big": 0.70 + 0.08 * p["w"], "cut": 0.4 + 4.4 * float(u.call(10))})
	return p


static func _ease(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


## The down's height over its own foot at (x, z) metres.
static func _down(p: Dictionary, x: float, z: float) -> float:
	var q := (Vector2(x, z) - (p["mid"] as Vector2)).rotated(float(p["turn"]))
	var ln: float = p["long"]
	var dp: float = p["deep"]
	var high: float = p["high"]
	var side: float = p["side"]
	var h := 0.0
	match String(p["form"]):
		"scarp":                                                            # steep before, a long slope off behind
			var edge := 0.5 + 1.2 * sin(q.x * 0.24 + float(p["u"]) * 6.0)
			var f := _ease((dp - q.y) / (dp - edge + 0.6)) if q.y > edge else 1.0 - 0.9 * _ease((edge - q.y) / (dp + edge)) * 1.1
			h = high * maxf(f, 0.0) * _ease((ln - q.x * side) / 7.5) * _ease((ln + q.x * side) / 3.4)
		"long":
			var back := sin(q.x * 0.33 + float(p["v"]) * 6.0) * 0.18 + 0.84
			var r := absf(q.y - 1.4 * sin(q.x * 0.16 + float(p["w"]) * 6.0)) / dp
			h = high * back * _ease((1.0 - r) * 1.25) * _ease((ln - absf(q.x)) / 6.0)
			h += 1.0 * _ease(1.5 - Vector2((q.x - side * (2.5 + 6.0 * float(p["v"]))) / 3.0, q.y / 1.7).length()) * 0.8                      # the barrow on it
		"knoll":
			var r := Vector2(q.x / ln, q.y / dp).length()
			h = high * _ease((1.0 - r) * 1.22)
			h += 0.7 * _ease(1.0 - absf(r - 0.26) / 0.10)            # bank and ditch about its head
		"combe":                                                            # a ring of hill open to the front, one arm the longer
			var d := Vector2(q.x, q.y * 1.05)
			var a := absf(atan2(d.x, -d.y))                                  # 0 behind, PI before
			var ends: float = PI * 0.5 + 0.9 * (float(p["arm"]) if d.x * side < 0.0 else float(p["arm2"])) - 0.35
			h = high * _ease((1.0 - absf(d.length() - ln) / dp) * 1.15) * _ease((ends - a) / 0.75 + 0.1) * (0.85 + 0.15 * cos(a))
		_:
			var f := _ease((1.0 - absf(q.y + 0.8) / dp) * 1.18)
			h = high * f * _ease((ln - absf(q.x)) / 6.0)
			var gone := (q.x * side - float(p["cut"]) - 0.9 * sin(q.y * 0.8) - 0.12 * q.y) / 1.0             # past the scar
			if gone > 0.0:
				var low := 0.42 * h * (0.8 + 0.3 * sin(q.x * 1.3) * sin(q.y * 1.1))
				var tongue := 1.9 * _ease(1.5 - Vector2((q.x * side - float(p["cut"]) - 4.0) / 4.6, (q.y - dp + 1.6) / 3.4).length())
				h = lerpf(h, maxf(low, tongue), _ease(gone * 1.6))
	h += 0.3 * (VoxelVolume.value_noise(x * 0.22 + 40.0, z * 0.22, int(p["seed"])) - 0.5) * minf(h, 1.0)
	h *= _ease((15.0 - absf(x)) / 2.6) * _ease((z + 11.2) / 2.6)
	return h * _ease(((WAY_Z - z) if absf(x) < 5.0 else lerpf(WAY_Z, 11.2, minf((absf(x) - 5.0) / 4.0, 1.0)) - z) / 2.4)


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var p := plan(spec)
	var cold := L.family(c) == "cold"
	var ch := _chalk(c, cold)
	var gr := L.tones(c, "ground")
	var so := L.tones(c, "soil")
	var under: int = ch[0]
	var nx := (c.sx - 8) / 2
	var nz := (c.sz - 8) / 2
	var look: float = p["look"]
	var high: float = p["high"]
	var mid: Vector2 = p["mid"]
	var keen := PoiBody.did(spec, "ritual")
	# What he and it did (moments/kinds/chalk_figure.gd): cut clean from the hoof up, a third of the hill at a time; got up and gone; or lying
	# down again the other way round, or on its back. The hoof, and with it the way up, stays where the old one was.
	var white := float(int(PoiBody.did(spec, "mo_s1")) + int(PoiBody.did(spec, "mo_s2")) + int(PoiBody.did(spec, "mo_s3"))) / 3.0
	var home := PoiBody.did(spec, "mo_home")
	var back := PoiBody.did(spec, "mo_sulks")
	var away := PoiBody.did(spec, "mo_free") or PoiBody.did(spec, "mo_gone") and not home and not back
	var kept := PoiBody.marked(spec, "tended") or home or back
	var lost: float = 0.12 + 0.2 * float(spec["wear"]) + {"ruined": 0.16, "abandoned": 0.09}.get(String(spec["state"]), 0.0) as float
	var slip: bool = p["form"] == "slip"
	var hs := PackedFloat32Array()
	hs.resize(nx * nz)
	for b in nz:
		var z := float(4 + b * 2 + 1 - c.cz) * 0.125
		for a in nx:
			hs[b * nx + a] = _down(p, float(4 + a * 2 + 1 - c.cx) * 0.125, z)
	var tops := PackedFloat32Array()                                                               # how high its face goes over each step along its front
	tops.resize(nx)
	for a in nx:
		for b in range(0, nz, 2):
			if slip and hs[b * nx + a] > 0.5 and _slid(p, float(4 + a * 2 + 1 - c.cx) * 0.125, float(4 + b * 2 + 1 - c.cz) * 0.125):
				tops[a] = 0.0
				break
			tops[a] = maxf(tops[a], hs[b * nx + a])
	# What of it is cut: the drawing as one sees it from the road, straight on, as large as this face of the hill can bear it whole.
	var figure := _set_out(HORSES[p["pose"]], tops, float(4 + 1 - c.cx) * 0.125, (p["fig"] as Vector2).x, look)
	var now := figure                                                                               # the horse as it lies today
	if away:
		now = figure.merged({"segs": []}, true)
	elif home or back:
		now = _set_out(_on_its_back(HORSES[p["pose"]]) if back else HORSES[p["pose"]], tops, float(4 + 1 - c.cx) * 0.125, (figure["at"] as Vector2).x, -look if home else look)
	c.set_meta(&"figure", {"figure": now, "white": high * (0.15 + white) if white > 0.0 else -1.0, "p": p, "hs": hs, "nx": nx, "nz": nz, "keen": keen, "kept": kept, "lost": lost, "chalk": ch, "soil": so})
	var at_x: float = (figure["at"] as Vector2).x
	var big: float = figure["big"]
	var cut := PackedByteArray()
	cut.resize(nx * nz)
	var hoof := Vector3.ZERO
	var best := INF
	for b in range(1, nz - 1):
		var z := float(4 + b * 2 + 1 - c.cz) * 0.125
		for a in range(1, nx - 1):
			var h := hs[b * nx + a]
			if h < 0.3 or hs[(b - 1) * nx + a] <= hs[(b + 1) * nx + a] + 0.01:
				continue
			var x := float(4 + a * 2 + 1 - c.cx) * 0.125
			if _from_line(now, x, h) <= 0.06:
				cut[b * nx + a] = 1
			if _from_line(figure, x, h) > 0.06:
				continue
			var far := Vector2(x, WAY_Z - z).length()
			var hard := h + 0.10 * far + 8.0 * maxf(h / maxf(far - 0.6, 0.1) - 0.72, 0.0)                  # low, near, not too steep to come to
			if hard < best and absf(x) < 9.0:
				best = hard
				hoof = Vector3(x, h, z)
	for b in nz:
		for a in nx:
			var t := int(roundf(hs[b * nx + a] * 8.0))
			if t <= 0:
				continue
			var i := 4 + a * 2
			var k := 4 + b * 2
			var x := float(i + 1 - c.cx) * 0.125
			var z := float(k + 1 - c.cz) * 0.125
			var land := c.stand[i + k * c.sx]
			var g := land + t                                                                      # its first free layer
			var id_v := L.tone(gr, 0.75 * VoxelVolume.value_noise(x * 0.35, z * 0.35, c.seed_v + 2) + 0.2)
			var fall := maxf(absf(hs[b * nx + maxi(a - 1, 0)] - hs[b * nx + mini(a + 1, nx - 1)]), absf(hs[maxi(b - 1, 0) * nx + a] - hs[mini(b + 1, nz - 1) * nx + a]))
			if cut[b * nx + a] == 1:
				pass                                                                                # its white is laid on sharper than this (cut_turf)
			elif fall > 1.0 and slip:                                                                      # too steep for turf: the bare chalk
				id_v = L.tone(ch, VoxelVolume.value_noise(x * 0.6, float(t) * 0.12, c.seed_v + 6) * 0.8)
			elif VoxelVolume.value_noise(x * 0.8, z * 0.45, c.seed_v + 5) > 0.88 and (z < mid.y - 1.0 or absf(x - at_x) > big * 11.0):                     # where sheep have broken the turf
				id_v = so[so.size() - 1] if not cold else gr[0]
			var from := maxi(land - 4, 1)
			var skin := maxi(g - 3 - int(fall * 5.0), 1)                                           # turf down over its own edge, however steep
			if skin - 1 >= from:
				c.vol.fill_box(Vector3i(i, from, k), Vector3i(i + 1, skin - 1, k + 1), under)
			c.vol.fill_box(Vector3i(i, skin, k), Vector3i(i + 1, g - 1, k + 1), id_v)
			for q in 4:
				c.stand[(i + (q & 1)) + (k + (q >> 1)) * c.sx] = g
	_trod(c, hoof)
	_own(c, spec, p, ch, hs, nx, nz)
	(c.get_meta(&"figure") as Dictionary)["hoof"] = hoof
	_things(c, spec, p, hoof, keen, cut, hs, nx, nz)


## Did (x, z) go down with the slip?
static func _slid(p: Dictionary, x: float, z: float) -> bool:
	var q := (Vector2(x, z) - (p["mid"] as Vector2)).rotated(float(p["turn"]))
	return q.x * float(p["side"]) - float(p["cut"]) - 0.9 * sin(q.y * 0.8) - 0.12 * q.y > -0.1


## The way the scourers go up, trodden into the slope from the foot to the hoof: nowhere steeper than a man walks.
static func _trod(c: PoiCanvas, hoof: Vector3) -> void:
	var a := Vector2(c.vi(0.0), c.vk(WAY_Z + 0.2))
	var b := Vector2(c.vi(hoof.x), c.vk(hoof.z))
	var n := int(a.distance_to(b))
	var dir := (b - a) / float(n)
	var way := PackedFloat32Array()
	for t in n + 1:
		var q := a + dir * float(t)
		way.append(float(c.ground_at(int(q.x), int(q.y))))
	for t in range(1, n + 1):
		way[t] = minf(way[t], way[t - 1] + 0.7)
	for t in range(n - 1, -1, -1):
		way[t] = maxf(way[t], way[t + 1] - 0.85)
	var pa := L.tones(c, "path")
	var lo := Vector2(minf(a.x, b.x) - 6.0, minf(a.y, b.y) - 3.0)
	var hi := Vector2(maxf(a.x, b.x) + 6.0, maxf(a.y, b.y) + 1.0)
	for k in range(int(lo.y), int(hi.y) + 1):
		for i in range(int(lo.x), int(hi.x) + 1):
			var q := Vector2(i, k) - a
			var t := q.dot(dir) / dir.length_squared()
			var off := absf(q.cross(dir.normalized()))
			if t < 0.0 or t > float(n) + 2.0 or off > 4.4:
				continue
			var g := int(roundf(way[mini(int(t), n)]))
			var was := c.ground_at(i, k)
			c.clear(i, g, k, i, maxi(was + 1, g), k)
			c.vol.fill_column(i, k, maxi(mini(was, g) - 5, 1), g - 1, pa[int(c.h(i / 4, k / 3, 19) * 1.99)] if off < 2.6 or g < was else c.vol.get_voxel(i, mini(was, g) - 1, k))
			if c.vol.get_voxel(i, g - 1, k) == 0:
				c.vol.set_voxel(i, g - 1, k, pa[0])
			c.stand[i + k * c.sx] = g


## White of the chalk country, wherever this is; in a white land the dark under it.
static func _chalk(c: PoiCanvas, cold: bool) -> PackedInt32Array:
	if cold:
		return L.tones(c, "soil")
	if not c.pal.groups.has(&"chalkrock"):
		c.pal.register_group(&"chalkrock", PoiStyle.group_hexes("chalkrock", PoiStyle.biome_json("chalk_downs")).slice(0, 3))
		c.pal.apply_to(c.vol)
	c.roles["chalk"] = &"chalkrock"
	return L.tones(c, "chalk")


## Where the drawing goes: {segs in metres over the foot of the down, as [from, to, half width]}, the largest that lies whole on the face whose
## height over each quarter metre from `x0` is `tops`; at two that are as large, the one nearer `want`.
static func _set_out(d: Array, tops: PackedFloat32Array, x0: float, want: float, look: float) -> Dictionary:
	var pts := PackedVector3Array()                             # x, y, half width
	for s: Array in d:
		for q in range(1, s.size() - 1, 2):
			pts.append(Vector3(float(s[q]) * look, s[q + 1], s[0]))
			if q > 1:
				pts.append(Vector3((float(s[q]) + float(s[q - 2])) * 0.5 * look, (float(s[q + 1]) + float(s[q - 1])) * 0.5, s[0]))
	var big := 1.25
	var best := Vector3(want, 0.45, 0.4)
	while big > 0.4:
		var least := INF
		for fx in range(-16, 17):
			var x := float(fx) * 0.75
			var spare := INF
			for p in pts:
				var a := int(((p.x * big + x) - x0) * 4.0)
				spare = minf(spare, (tops[a] if a >= 0 and a < tops.size() else 0.0) - 0.45 - (p.y + p.z) * big - 0.2)
				if spare < 0.0:
					break
			if spare >= 0.0 and absf(x - want) < least:
				least = absf(x - want)
				best = Vector3(x, 0.45 + spare * 0.6, big)
		if least < INF:
			break
		big -= 0.05
	var segs: Array = []
	for s: Array in d:
		for q in range(1, s.size() - 3, 2):
			segs.append([Vector2(float(s[q]) * look * best.z + best.x, float(s[q + 1]) * best.z + best.y), Vector2(float(s[q + 2]) * look * best.z + best.x, float(s[q + 3]) * best.z + best.y),
				maxf((float(s[0]) + 0.05) * best.z, 0.27)])
	return {"segs": segs, "big": best.z, "at": Vector2(best.x, best.y)}


## A drawing the other way up: he rolled over and stayed like that.
static func _on_its_back(d: Array) -> Array:
	var out: Array = []
	for s: Array in d:
		var t := s.duplicate()
		for q in range(2, t.size(), 2):
			t[q] = 6.6 - float(t[q])
		out.append(t)
	return out


## Metres from the edge of the drawing at a place of the face, `x` along it and `y` up it; less than nothing within it.
static func _from_line(figure: Dictionary, x: float, y: float) -> float:
	var best := 9.0
	var q := Vector2(x, y)
	for s: Array in figure["segs"]:
		var a: Vector2 = s[0]
		var to: Vector2 = s[1]
		var ab := to - a
		var off: Vector2 = q - a - ab * clampf((q - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		var broad: float = s[2]
		best = minf(best, off.length() - broad)
	return best


## The drawing itself, upon the turf's skin (`grid`, PoiSod): white with a keen edge, and round it the dark lip of the cut turf, as true as a line drawn on
## the hill can be; nothing grows in it. Gives the surfaces for near by and for far.
static func cut_turf(c: PoiCanvas, spec: Dictionary, grid: Dictionary) -> Array:
	var m: Dictionary = c.get_meta(&"figure")
	var figure: Dictionary = m["figure"]
	var hs: PackedFloat32Array = m["hs"]
	var nx: int = m["nx"]
	var nz: int = m["nz"]
	var hoof: Vector3 = m["hoof"]
	var kept: bool = m["kept"]
	var keen: bool = m["keen"]
	var white_to: float = m["white"]                             # so high up the hill he has scoured it
	var ch: PackedInt32Array = m["chalk"]
	var white := PackedColorArray()
	for v in ch:
		white.append(c.pal.color_of(v).srgb_to_linear())
	var dark := c.pal.color_of((m["soil"] as PackedInt32Array)[0]).srgb_to_linear() * 0.62
	dark.a = 1.0
	var kind := float(maxi(c.pal.surface_of(ch[0]), 0))
	var out: Array = []
	var x0 := float(4 + 1 - c.cx) * 0.125
	var z0 := float(4 + 1 - c.cz) * 0.125
	var green: PackedByteArray = grid["green"]
	var hoof_y: Vector2 = Sod.height_at(grid, hoof.x, hoof.z)
	var hoof_lies := hoof.y if is_nan(hoof_y.x) else hoof_y.x      # the drawing's heights are over the down's foot, the turf's over the floor
	for far: bool in [false, true]:
		var step := 0.25 if far else 0.125
		var n := roundi(0.25 / step)
		var wide := nx * n
		var d := PackedFloat32Array()                          # how far from the line, and where that lies
		var at := PackedVector3Array()
		d.resize(wide * nz * n)
		d.fill(9.0)
		at.resize(d.size())
		for b in range(1, nz - 2):
			for a in range(1, nx - 2):
				var h := hs[b * nx + a]
				if h < 0.3 or hs[(b - 1) * nx + a] <= hs[(b + 1) * nx + a] + 0.01 or _from_line(figure, x0 + float(a) * 0.25, h) > 0.9:
					continue
				for q in n * n:
					var i := a * n + q % n
					var k := b * n + q / n
					var x := x0 + float(i) * step
					var z := z0 + float(k) * step
					var u := float(q % n) / float(n)
					var w := float(q / n) / float(n)
					var up := lerpf(lerpf(h, hs[b * nx + a + 1], u), lerpf(hs[(b + 1) * nx + a], hs[(b + 1) * nx + a + 1], u), w)
					var lies: Vector2 = Sod.height_at(grid, x, z)
					if is_nan(lies.x):
						continue
					var far_off := Vector2(x - hoof.x, z - hoof.z).length()
					var bites := 0.0
					if not (kept or h <= white_to or keen and far_off < 2.6):
						bites = maxf(minf(float(m["lost"]), 0.34) - VoxelVolume.value_noise(x * 1.1, z * 0.9, c.seed_v + 3), 0.0) * GROWN      # the grass comes back from its edges
					d[k * wide + i] = _from_line(figure, x, up) + bites
					at[k * wide + i] = Vector3(x, lies.x, z)
					if not far and d[k * wide + i] < 0.2:
						var g := Vector2i(((Vector2(x, z) - (grid["at"] as Vector2)) / float(grid["step"])).round())
						if g.x >= 0 and g.x < int(grid["nx"]) and g.y >= 0 and g.y < int(grid["nz"]):
							green[g.x + g.y * int(grid["nx"])] = 2
		var v := PackedVector3Array()
		var nn := PackedVector3Array()
		var cl := PackedColorArray()
		for layer in 2:
			var level := 0.13 if layer == 0 else 0.0                # the lip, and the white within
			var lift := (0.42 if far else 0.03) + 0.02 * float(layer)
			for k in range(1, nz * n - 1):
				for i in range(1, wide - 1):
					var e := [k * wide + i, k * wide + i + 1, (k + 1) * wide + i + 1, (k + 1) * wide + i]
					var some := false
					var whole := true
					for q: int in e:
						if d[q] < level:
							some = true
						if d[q] > 8.0:
							whole = false
					if not some or not whole:
						continue
					var poly := PackedVector3Array()
					for q in 4:
						var f: int = e[q]
						var t: int = e[(q + 1) % 4]
						if d[f] < level:
							poly.append(at[f])
						if (d[f] < level) != (d[t] < level):
							poly.append(at[f].lerp(at[t], (level - d[f]) / (d[t] - d[f])))
					var no := (at[e[1]] - at[e[3]]).cross(at[e[0]] - at[e[2]]).normalized()
					no = no if no.y > 0.0 else -no
					var shade := dark
					if layer == 1:
						var mid := at[e[0]]
						shade = white[white.size() - 1] if kept or mid.y - hoof_lies <= white_to - hoof.y or (keen and Vector2(mid.x - hoof.x, mid.z - hoof.z).length() < 2.6) \
							else white[clampi(int((0.35 + 0.65 * VoxelVolume.value_noise(mid.x * 0.5, mid.z * 0.5, c.seed_v + 4)) * float(white.size())), 0, white.size() - 1)]
					for q in range(1, poly.size() - 1):
						for p: Vector3 in [poly[0], poly[q], poly[q + 1]]:
							v.append(p + no * lift)
							nn.append(no)
							cl.append(shade)
		if v.is_empty():
			out.append([])
			continue
		var uv := PackedVector2Array()
		uv.resize(v.size())
		uv.fill(Vector2(0.0, kind))
		var uv2 := PackedVector2Array()
		uv2.resize(v.size())
		var ix := PackedInt32Array()
		ix.resize(v.size())
		for q in v.size():
			ix[q] = q
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = nn
		arr[Mesh.ARRAY_COLOR] = cl
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		arr[Mesh.ARRAY_INDEX] = ix
		out.append(arr)
	grid["green"] = green
	return out


## The highest place of the down, or of that part of it on one side of `x0` (side 0: all of it), metres.
static func _crown(c: PoiCanvas, hs: PackedFloat32Array, nx: int, nz: int, x0 := 0.0, side := 0.0) -> Vector2:
	var best := 0.0
	var at := Vector2.ZERO
	for b in range(2, nz - 2, 2):
		for a in range(2, nx - 2, 2):
			var x := float(4 + a * 2 + 1 - c.cx) * 0.125
			if hs[b * nx + a] > best and (side == 0.0 or (x - x0) * side > 0.0):
				best = hs[b * nx + a]
				at = Vector2(x, float(4 + b * 2 + 1 - c.cz) * 0.125)
	return at


## What only this down has.
static func _own(c: PoiCanvas, spec: Dictionary, p: Dictionary, ch: PackedInt32Array, hs: PackedFloat32Array, nx: int, nz: int) -> void:
	var tn := L.tones(c, "rubble")
	var side: float = p["side"]
	var m := L.seat_marks(spec)
	var mid: Vector2 = p["mid"]
	match String(p["form"]):
		"scarp":                                                            # a beacon: a basket of fire on a braced mast
			var at := _crown(c, hs, nx, nz)
			var i := c.vi(at.x)
			var k := c.vk(at.y)
			var y := c.ground_at(i, k)
			for q: Vector2i in [Vector2i(5, 0), Vector2i(-5, 0), Vector2i(0, 5), Vector2i(0, -5)]:
				c.beam("timber", Vector3(i + q.x, c.ground_at(i + q.x, k + q.y) - 1, k + q.y), Vector3(i, y + 12, k), 1)
			c.fill("timber", i, y - 2, k, i + 1, y + 20, k + 1)
			c.fill(L.METAL, i - 2, y + 21, k - 2, i + 3, y + 21, k + 3)
			for q: Vector2i in [Vector2i(-2, -2), Vector2i(3, -2), Vector2i(-2, 3), Vector2i(3, 3), Vector2i(0, -2), Vector2i(0, 3), Vector2i(-2, 0), Vector2i(3, 0)]:
				c.fill(L.METAL, i + q.x, y + 22, k + q.y, i + q.x, y + 25, k + q.y)
			c.fill("char", i - 1, y + 22, k - 1, i + 2, y + 23, k + 2)
			if not m["forsaken"]:
				c.fill("ember", i, y + 24, k, i + 1, y + 25, k + 1)
				c.lamp_light("ember", c.at_m(i, y + 27, k), 2.2, 16.0)
		"long":                                                             # the old ones' house in the down, its door of three stones
			var at := (mid + Vector2(side * 6.0, 0.0).rotated(-float(p["turn"])))
			var x := at.x
			var z := at.y + 1.7
			for s: float in [-1.0, 1.0]:
				L.menhir(c, tn, x + s * 0.55, z, Vector3(0.45, 0.95, 0.5), 0.1 * s, 0.0, 0.0, {"taper": 0.1, "slant": 0.0})
			var y := c.ground_m(x, z)
			L.rock(c, tn, Vector3(c.vi(x), y + 8.6, c.vk(z)), Vector3(7.5, 2.2, 3.8), L.lie(0.05, 0.03), {"salt": 3, "rough": 0.25})
			c.fill("dark", c.vi(x) - 2, y, c.vk(z) - 3, c.vi(x) + 2, y + 6, c.vk(z) - 2)
			for q in 4:
				L.menhir(c, tn, x + (1.35 + 0.6 * float(q / 2)) * (1.0 if q % 2 == 0 else -1.0), z - 0.1 - 0.3 * float(q / 2), Vector3(0.4, 0.45 + 0.4 * c.h(q, 31), 0.35), c.h(q, 32), 0.15, q)
			L.gift(c, "skull", x + 0.2, z + 0.7)
		"knoll":                                                            # a thorn in the old ring, bent by the wind
			var at := mid + Vector2(0.5, -0.4)
			var ends := Green.put(c, "crooked", at.x, at.y, 3.4 if not m["forsaken"] else 2.4)
			if not m["forsaken"]:
				Green.tie(c, ends, ["cloth", "accent", "canvas"], 6)
		"combe":                                                            # a spring rises where the arms meet
			var x := mid.x + side * 2.6
			var z := mid.y - float(p["long"]) + float(p["deep"]) + 1.6
			var wa := c.ids("water")
			for k in range(c.vk(z - 1.6), c.vk(z + 1.6) + 1):
				for i in range(c.vi(x - 2.0), c.vi(x + 2.0) + 1):
					var d := Vector2(float(i - c.vi(x)) / 14.0, float(k - c.vk(z)) / 10.0).length() + 0.25 * VoxelVolume.value_noise(i * 0.2, k * 0.2, c.seed_v + 41)
					if d < 0.95:
						L.ground_id(c, i, k, wa[0] if d < 0.8 else L.tones(c, "soil")[0])
			for q in 7:
				var a := PI * (0.95 + 1.1 * float(q) / 6.0)
				var r := Vector2(x + cos(a) * 1.75, z + sin(a) * 1.3)
				L.rock(c, tn, Vector3(c.vi(r.x), float(c.ground_m(r.x, r.y)) + 1.5, c.vk(r.y)), Vector3(3.5 + 2.5 * c.h(q, 35), 3.0 + 2.0 * c.h(q, 36), 3.5), L.lie(a), {"salt": q + 40})
			L.gift(c, "glints", x + 0.4, z + 1.5)
			L.gift(c, "jar", x - 0.8, z + 1.6)
		_:                                                                  # white lumps where the hill came down, and a pole that came with them
			for q in 12:
				var l := Vector2(side * (float(p["cut"]) + 1.2 + 6.6 * c.h(q, 37)), float(p["deep"]) - 5.5 + 5.5 * c.h(q, 38)).rotated(-float(p["turn"])) + mid
				if absf(l.x) > 14.2 or l.y > 10.6 or absf(l.x) < 2.0 and l.y > 5.0:
					continue
				var r := 0.3 + 0.7 * c.h(q, 39) * c.h(q, 40)
				L.rock(c, ch, Vector3(c.vi(l.x), float(c.ground_m(l.x, l.y)) + r * 3.0, c.vk(l.y)), Vector3(r * 8.0, r * 6.0, r * 7.0), L.lie(c.h(q, 41) * PI, 0.5 * c.h(q, 42), q), {"salt": q + 50, "rough": 0.2})
			var w := Vector2(side * (float(p["cut"]) + 3.6), float(p["deep"]) - 4.0).rotated(-float(p["turn"])) + mid
			var y := c.ground_m(w.x, w.y)
			c.beam("timber", Vector3(c.vi(w.x), y - 2, c.vk(w.y)), Vector3(c.vi(w.x) + side * 9.0, y + 13, c.vk(w.y) + 3), 1)


static func _things(c: PoiCanvas, spec: Dictionary, p: Dictionary, hoof: Vector3, keen: bool, cut: PackedByteArray, hs: PackedFloat32Array, nx: int, nz: int) -> void:
	var side: float = p["side"]
	var m := L.seat_marks(spec)
	L.path(c, L.tones(c, "path"), [Vector2(0.2, 11.2), Vector2(0.0, 9.8)], 0.8)
	# At the hoof: sods in a heap, what they are cut with, a pennant when it was done.
	var s := 1.0 if hoof.x >= 0.0 else -1.0
	var tx := hoof.x + s * 1.2
	var tz := hoof.z + 0.4
	for q in 4 + (9 if keen else 0):
		var i := c.vi(tx + s * 0.42 * float(q % 3))
		var k := c.vk(tz + 0.34 * float((q / 3) % 2))
		var y := L.top_at(c, i, k)
		c.fill("soil", i - 1, y - 1, k - 1, i + 1, y, k)
		c.fill("ground", i - 1, y + 1, k - 1, i + 1, y + 1, k)
	if not m["forsaken"]:
		var i := c.vi(tx + s * 1.6)
		var k := c.vk(tz)
		var y := c.ground_at(i, k)
		c.fill("timber", i, y, k, i, y + 8, k)                                     # a spade in the turf
		c.fill("timber", i - 1, y + 9, k, i + 1, y + 9, k)
		c.fill(L.METAL, i - 1, y - 1, k, i + 1, y + 2, k)
		var j := i + int(s) * 5
		y = c.ground_at(j, k + 2)
		c.fill("timber", j, y, k + 2, j, y + 6, k + 2)                             # a broom on its head
		c.fill("straw", j - 1, y + 7, k + 1, j + 1, y + 10, k + 3)
		L.gift(c, "bowl", tx + s * 2.6, tz + 0.7)
	if keen:
		_pole(c, c.vi(hoof.x - s * 1.1), c.vk(hoof.z), 22, "cloth", 1)
	# On the crown the poles of those who claimed it before.
	var top := _crown(c, hs, nx, nz, float(p["cut"]) * side if p["form"] == "slip" else 0.0, -side if p["form"] == "slip" else 0.0)
	for q in 1 + int(c.h(4, 62) * 3.0):
		var x := top.x + side * (1.6 + 1.7 * float(q))
		if absf(x) < 14.0:
			_pole(c, c.vi(x), c.vk(top.y + 0.5 * c.h(q, 61)), 11 + int(c.h(q, 63) * 8.0), ["canvas", "accent", "cloth"][q], 0 if m["forsaken"] or q == 0 else 1)
	# The bench of turf at its foot, laid up with stones.
	var tn := L.tones(c, "rubble")
	var bx := -s * (2.6 + 1.2 * float(p["w"]))
	var bz := 9.9
	for t in range(-8, 9):
		for d in range(-2, 3):
			var i := c.vi(bx) + t
			var k := c.vk(bz) + d
			var y := c.ground_at(i, k)
			c.vol.fill_column(i, k, y, y + 2, tn[int(c.h(t / 3, d, 67) * 2.0)])
			c.vol.set_voxel(i, y + 3, k, L.tones(c, "ground")[1])
	if PoiBody.did(spec, "rest"):
		L.sat_here(c, bx + s * 1.5, bz + 0.8)
	L.hook(c, "act:rest", bx, bz + 0.7, 0.0, Vector2(s * 0.5, 0.5))
	c.hook("act:ritual", Vector3(hoof.x, float(c.ground_m(hoof.x, hoof.z) - c.gy) * 0.125, hoof.z), PI)
	var n := 0
	for q in 60:                                                                   # sheep where it is not too steep for them
		var a := 6 + int(c.h(q, 68) * float(nx - 12))
		var b := 6 + int(c.h(q, 69) * float(nz - 12))
		var h := hs[b * nx + a]
		if h < 1.6 or absf(hs[b * nx + a - 3] - hs[b * nx + a + 3]) > 0.9 or absf(hs[(b - 3) * nx + a] - hs[(b + 3) * nx + a]) > 0.9 and q < 50:
			continue
		var x := float(4 + a * 2 + 1 - c.cx) * 0.125
		var z := float(4 + b * 2 + 1 - c.cz) * 0.125
		if Vector2(x - top.x, z - top.y).length() < 1.6:
			continue
		c.hook("beast:sheep", Vector3(x, float(c.ground_m(x, z) - c.gy) * 0.125, z), c.h(q, 70) * TAU)
		n += 1
		if n == 3:
			break
	if n == 0:
		L.hook(c, "beast:sheep", -s * 6.5, 10.4, side)
	for q in 24:
		var x := (c.h(q, 71) - 0.5) * 27.0
		var z := 10.6 - 20.0 * c.h(q, 72)
		var i := c.vi(x)
		var k := c.vk(z)
		if cut[clampi((k - 4) / 2, 0, nz - 1) * nx + clampi((i - 4) / 2, 0, nx - 1)] == 1 or absf(x) < 1.2 and z > 6.0 or absf(x - bx) < 1.6 and z > 8.5:
			continue
		L.tuft(c, x, z, 4)
		if q % 3 == 0:
			L.flower(c, x + 0.4, z + 0.2)


static func _pole(c: PoiCanvas, i: int, k: int, hv: int, role: String, rag: int) -> void:
	var y := c.ground_at(i, k)
	c.fill("timber", i, y, k, i, y + hv, k)
	if rag == 0:
		c.fill(role, i + 1, y + hv - 1, k, i + 1, y + hv, k)
		return
	for t in range(1, 8):                                                        # a pennant, cut to a point
		var w := maxi(2 - t / 3, 0)
		c.fill(role, i + t, y + hv - 3 - w + int(sin(float(t) * 0.9) * 1.2), k, i + t, y + hv - 3 + w + int(sin(float(t) * 0.9) * 1.2), k)
