extends SceneTree
## The earth of a place is one smooth skin and no stair of cubes (PoiSod):
##   SD1  over a mound, a down, a rampart and trenches no step of the voxels shows through the skin
##   SD2  it lies close to the columns it covers, so that hooks, plants and what is built still stand on it
##   SD3  the ground between two of its points is no steeper than the voxels say: no spikes
##   SD4  rooms under a mound keep their walls and roofs: what was air under the earth's surface is as shut in as before
##   SD5  its height is told to the country's grass, and nothing is told beside it
##   SD6  living rock and old bark (PoiCrag, the kinds with `crag`) face outward, lie where their voxels lay, and leave none of them behind
##   SD7  the country's water lies on all the open water a kind has drawn (PoiWater.skin), and on nothing else; a stream falls from its lip to
##        its pool in one sheet, and pool and rill lie on their bed
##   SD8  roofs and tent cloth (PoiRoof) slope from step to step and lie over their voxels
##   SD9  crystals and blades of glass (PoiGem) stand where their voxels stood, in either image of the place, and take those away with them
##   SD10 slanting timbers, ropes and boughs are straight and whole: their own body stands in their voxels' place, and what was cut away stays cut
##   SD11 a place's living rock is handed over as the hill's own (RockBody's channels), in the world's axes, and is not drawn twice
##   SD12 a round wall is round and a cone slopes (PoiRound): each corner lies on the true circle, in either image, none has gone farther than to it, and
##        every edge of the mesh still has its fellow, a doorway's too
##   SD13 a ship's planks run from end to end where their voxels were, a stove hole stays a hole, and none of the voxels is left
##   SD14 a timber keeps its grain: its broad faces are parted along and across, light and dark, and lie in the same planes as its plain walls
##   SD15 what is carved in fine (PoiFine) stands where it was told, mirrored too, no larger than a thing of its name, seen in more tones than one,
##        nearer than the ground by a hand at the most, and is stopped at by few faces
##   SD16 a round wall is cut finely enough that no course stands proud of the one below; each stone and board drawn knows its own size (PoiWorked)
##   SD18 what a moment needs of a body is there (MOMENTS): the great tree and its neighbour, five free stake places, the beacon, the worn boards; and
##        nothing solid of it in a journey begun before the places had ground of their own
##   SD19 what lies on a carved thing stays there (PoiFine.stand_in)
##   SD17 the figure in the turf is whole, faces the road, and is cut sharper than the turf's points lie
##   planted: with the steps left in, and with a mound's fill all taken out, SD1 and SD4 are red
## Run: godot --headless --path game --script res://world/pois/bodies/tests/test_place_sod.gd   Exit code = failures.

const Kit := preload("res://world/pois/bodies/y/water_kit.gd")
const Hull := preload("res://world/pois/bodies/dg/dg_draw_b.gd")
const Crag := preload("res://world/pois/bodies/poi_crag.gd")
const Sod := preload("res://world/pois/bodies/poi_sod.gd")
const Gem := preload("res://world/pois/bodies/poi_gem.gd")
const SkShapes := preload("res://world/pois/bodies/sk/shapes.gd")
const Roof := preload("res://world/pois/bodies/poi_roof.gd")
const Water := preload("res://world/pois/bodies/poi_water.gd")
const Grotto := preload("res://world/pois/bodies/y/waterfall_grotto.gd")
const KINDS := {"kurgan": "steppe", "chalk_figure": "chalk_downs", "hillfort": "highland_moor", "battlefield": "temperate_meadow", "peat_cuttings": "highland_moor", "execution_block": "temperate_meadow"}

const ROOM := 100                       # voxels: beside a step or under a board a few may go; a chamber's wall is thousands

var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	_failed += int(not good)
	print("%s %s" % ["ok  " if good else "FAIL", what])


## Columns under the skin whose own top stands out of it by more than a hair, of those `vol` holds.
static func through(c: PoiCanvas, grid: Dictionary, vol: VoxelVolume, earth: Dictionary) -> int:
	var n := 0
	for k in range(4, c.sz - 4, 3):
		for i in range(4, c.sx - 4, 3):
			var at := Sod.height_at(grid, (float(i - c.cx) + 0.5) * PoiCanvas.S, (float(k - c.cz) + 0.5) * PoiCanvas.S)
			var t := vol.get_column_top(i, k)
			if is_nan(at.x) or t < 0 or not earth.has(vol.get_voxel(i, t, k)):
				continue
			n += int(float(t + 1 - c.gy) * PoiCanvas.S > at.x + 0.03)
	return n


## Air that lies under the earth's surface and touches the sky from the side or above, through where earth was.
static func opened(c: PoiCanvas, vol: VoxelVolume, grid: Dictionary) -> int:
	var a := c.vol.get_data()
	var b := vol.get_data()
	var lay := c.sx * c.sz
	var n := 0
	for k in range(3, c.sz - 3):
		for i in range(3, c.sx - 3):
			var at := Sod.height_at(grid, (float(i - c.cx) + 0.5) * PoiCanvas.S, (float(k - c.cz) + 0.5) * PoiCanvas.S)
			var by := Sod.height_at(grid, (float(i - c.cx) + 1.5) * PoiCanvas.S, (float(k - c.cz) + 1.5) * PoiCanvas.S)
			var bz := Sod.height_at(grid, (float(i - c.cx) - 0.5) * PoiCanvas.S, (float(k - c.cz) - 0.5) * PoiCanvas.S)
			if is_nan(at.x) or is_nan(by.x) or is_nan(bz.x) or absf(by.x - bz.x) > 0.25:      # on the face of a bank there is sky beside every step
				continue
			for y in range(1, mini(c.vol.get_column_top(i, k), int(at.x * PoiCanvas.INV) + c.gy - 2)):      # well under the surface: a room
				var q := y * lay + k * c.sx + i
				if a[q] != 0:
					continue
				for d: int in [-1, 1, -c.sx, c.sx, lay]:      # what shut this air in is gone
					n += int(a[q + d] != 0 and b[q + d] == 0)
	return n


## Of the skin's triangles: how many look out of the rock into the open, and how many the other way.
static func looks(c: PoiCanvas, faces: PackedVector3Array) -> Vector2i:
	var out := Vector2i.ZERO
	for q in range(0, faces.size(), 3):
		var n := (faces[q + 2] - faces[q]).cross(faces[q + 1] - faces[q]).normalized() * 0.2                 # (farther in it is out again at the back of a slender stone)
		var mid := (faces[q] + faces[q + 1] + faces[q + 2]) / 3.0
		var within := c.vol.get_voxel(c.vi(mid.x - n.x), floori((mid.y - n.y) * PoiCanvas.INV) + c.gy, c.vk(mid.z - n.z)) != 0
		var without := c.vol.get_voxel(c.vi(mid.x + n.x), floori((mid.y + n.y) * PoiCanvas.INV) + c.gy, c.vk(mid.z + n.z)) != 0
		out.x += int(within and not without)
		out.y += int(without and not within)
	return out


func _crags() -> void:
	var wrong: Array[String] = []
	var left: Array[String] = []
	var turned := 0
	for kind: String in PoiBody.rows():
		var row := PoiBody.row(kind)
		if not (row.has("crag") or row.has("crag_soft")):
			continue
		var made := PoiBody.make(PoiBody.spec_of(kind, 57, "highland_moor", "hearthfolk", {"keep_canvas": true}), false)
		var c: PoiCanvas = made["canvas"]
		var got: Dictionary = Crag.lay(c, c.vol.get_data(), row.get("crag", []), row.get("crag_soft", []), false)
		if got.is_empty():
			wrong.append("%s has none" % kind)
			continue
		var faces: PackedVector3Array = got["faces"]
		var n := looks(c, faces)
		if n.y * 40 > n.x or n.x * 3 < faces.size() / 3:
			wrong.append("%s %s of %d" % [kind, n, faces.size() / 3])
		faces.reverse()
		var back := looks(c, faces)
		turned += int(back.y > back.x)
		var was := 0
		var stays := 0
		var a := c.vol.get_data()
		var b: PackedByteArray = got["data"]
		var rock := {}
		for role: String in row.get("crag", []) + row.get("crag_soft", []):
			for id_v: int in c.ids(role):
				rock[id_v] = true
		for q in a.size():
			if a[q] != 0 and rock.has(a[q]):
				was += 1
				stays += int(b[q] != 0)
		if stays * 12 > was:
			left.append("%s %d of %d" % [kind, stays, was])
	_ok(wrong.is_empty(), "SD6 living rock looks out into the open: %s" % [wrong])
	_ok(left.is_empty(), "SD6 no cubes are left of it: %s" % [left])
	_ok(turned > 2, "SD6 ... and turned inside out the check is red (%d kinds)" % turned)


## Square metres of a water skin, and how many of its corners lie on no water.
static func wet_of(c: PoiCanvas, arr: Array) -> Vector2:
	if arr.is_empty():
		return Vector2.ZERO
	var ids := c.ids("water")
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var out := Vector2.ZERO
	for q in range(0, v.size(), 4):
		out.x += (v[q + 1].x - v[q].x) * (v[q + 3].z - v[q].z)
		for e: Vector2 in [Vector2(v[q].x + 0.03, v[q].z + 0.03), Vector2(v[q + 2].x - 0.03, v[q + 2].z - 0.03)]:
			var y := roundi((v[q].y - 0.012) * PoiCanvas.INV) + c.gy
			var i := floori(e.x * PoiCanvas.INV) + c.cx
			var k := floori(e.y * PoiCanvas.INV) + c.cz
			out.y += float(c.vol.get_voxel(i, y - 1, k) not in ids or c.vol.get_voxel(i, y, k) != 0)
	return out


func _waters() -> void:
	var bad: Array[String] = []
	var none := 0
	for kind: String in ["wishing_well", "waterhole", "caravanserai"]:
		var made := PoiBody.make(PoiBody.spec_of(kind, 57, "temperate_meadow", "hearthfolk", {"keep_canvas": true}), true)
		var c: PoiCanvas = made["canvas"]
		var a := c.vol.get_data()
		var ids := c.ids("water")
		var open_n := 0
		for id_v: int in ids:
			var at := a.find(id_v)
			while at >= 0:
				open_n += int(at + c.sx * c.sz >= a.size() or a[at + c.sx * c.sz] == 0)
				at = a.find(id_v, at + 1)
		var got := wet_of(c, Water.skin(c, ids))
		var named: Array = []
		var m: ArrayMesh = made["mesh"]
		for si in m.get_surface_count():
			named.append(m.surface_get_name(si))
		if got.y > 0.0 or absf(got.x - float(open_n) * PoiCanvas.S * PoiCanvas.S) > 0.02 or named.count("water") != int(open_n > 0):
			bad.append("%s %s of %d voxels, %s" % [kind, got, open_n, named])
		none += int(open_n > 0 and wet_of(c, Water.skin(c, PackedInt32Array())).x == 0.0 and wet_of(c, Water.skin(c, c.ids("stone"))).y > 0.0)
	_ok(bad.is_empty(), "SD7 the country's water lies on what is drawn as water: %s" % [bad])
	_ok(none > 1, "SD7 ... and laid on stone, or not at all, the check is red (%d kinds)" % none)
	var worst := 0.0
	for s in 6:
		var spec := PoiBody.spec_of("waterfall_grotto", 31 + s * 7, "temperate_meadow", "hearthfolk")
		for p: Dictionary in Grotto.parts(spec):
			var node: Node3D = Grotto.node_part(String(p["id"]), spec)
			if String(p["id"]).begins_with("fall"):
				var f: Dictionary = Grotto.plan(spec)["falls"][int(String(p["id"]).right(1))]
				var box := (node.get_child(0) as MeshInstance3D).mesh.get_aabb()
				worst = maxf(worst, maxf(absf((p["at"] as Vector3).y + box.end.y - float(f["top"])), absf((p["at"] as Vector3).y + box.position.y - float(f["foot"]))))
			node.free()
	_ok(worst < 0.1, "SD7 a stream falls from its lip to its pool (%.2f m off)" % worst)


## A roof's skin: (its sloping triangles, those that lie under a voxel).
static func roof_of(c: PoiCanvas, arr: Array) -> Vector2i:
	if arr.is_empty():
		return Vector2i.ZERO
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var sloped := 0
	var out := 0
	for t in range(0, v.size(), 3):
		if n[t].y < 0.05:                                         # its cut edge
			continue
		if n[t].y < 0.985:
			sloped += 1
		var mid := (v[t] + v[t + 1] + v[t + 2]) / 3.0
		var i := c.vi(mid.x)
		var k := c.vk(mid.z)
		if float(c.vol.get_column_top(i, k) + 1 - c.gy) * PoiCanvas.S > mid.y + 0.02:
			out += 1
	return Vector2i(sloped, out)


func _roofs() -> void:
	var bad: Array[String] = []
	var off := 0
	for row: Array in [["witch_hut", ["roof"], false], ["woodcutters_camp", ["roof"], false], ["hermit_cottage", ["roof"], false], ["nomad_camp", ["canvas", "hide"], true], ["war_camp", ["canvas", "cloth"], true]]:
		var made := PoiBody.make(PoiBody.spec_of(String(row[0]), 57, "temperate_meadow", "hearthfolk", {"keep_canvas": true}), true)
		var c: PoiCanvas = made["canvas"]
		var got := roof_of(c, Roof.lay(c, c.vol, PackedStringArray(row[1]), row[2]))
		var named: Array = []
		var m: ArrayMesh = made["mesh"]
		for si in m.get_surface_count():
			named.append(m.surface_get_name(si))
		if got.x < 40 or got.y * 50 > got.x or not named.has("sod"):
			bad.append("%s %s, %s" % [row[0], got, named])
		off += int(Roof.lay(c, c.vol, PackedStringArray(["iron"]), false).is_empty())
	_ok(bad.is_empty(), "SD8 roofs and tents slope from step to step, over their voxels: %s" % [bad])
	_ok(off == 5, "SD8 ... and where no roof is drawn none is laid (%d)" % off)


## Of a skin's triangles: how many, and how many have nothing the kind has drawn within two voxels of their middle.
func astray(c: PoiCanvas, faces: PackedVector3Array) -> Vector2i:
	var out := Vector2i.ZERO
	for t in range(0, faces.size(), 3):
		var mid := (faces[t] + faces[t + 1] + faces[t + 2]) / 3.0
		out.x += 1
		var near := false
		for dy in range(-2, 3):
			for dz in range(-2, 3):
				for dx in range(-2, 3):
					near = near or c.vol.get_voxel(c.vi(mid.x) + dx, floori(mid.y * PoiCanvas.INV) + c.gy + dy, c.vk(mid.z) + dz) != 0
		out.y += int(not near)
	return out


func _gems() -> void:
	var bad: Array[String] = []
	var sides := {}
	var lost := 0
	var seen: Array[int] = []
	for kind: String in ["glass_garden", "resonance_spire"]:
		for s in 6:
			var spec := PoiBody.spec_of(kind, 40 + s, "obsidian_fields", "hearthfolk", {"keep_canvas": true})
			var made := PoiBody.make(spec, true)
			var c: PoiCanvas = made["canvas"]
			var got := Gem.lay(c, c.vol.get_data(), true)
			var at := astray(c, got["faces"])
			var left := 0
			var data: PackedByteArray = got["data"]
			for gem: Dictionary in c.get_meta(Gem.META):
				for q: int in gem["cells"]:
					left += int(q >= 0 and (gem["ids"] as PackedInt32Array).has(data[q]))
			sides[SkShapes.side(spec)] = true
			if at.x < (3000 if kind == "glass_garden" else 150) or at.y * 25 > at.x or left > 0 or (got["far"] as Array).is_empty():
				bad.append("%s %d: %s, %d left" % [kind, s, at, left])
			if kind == "glass_garden":                        # planted: the other image's (a spire is much the same from both sides)
				Gem.turned(c)
				var wrong := astray(c, Gem.lay(c, c.vol.get_data(), false)["faces"])
				lost += int(wrong.y * 25 > wrong.x or wrong.x < 3000)      # (a blade is laid only where its voxels are: most of it is missing)
				seen.append(wrong.x)
	_ok(bad.is_empty() and sides.size() == 2, "SD9 crystals stand where they were drawn, in both images: %s %s" % [bad, sides])
	_ok(lost >= 5, "SD9 ... and turned over once too often the check is red (%d of 6: %s)" % [lost, seen])


func _limbs() -> void:
	var c := PoiCanvas.new(PoiStyle.make("hearthfolk", "temperate_meadow"), Vector2(4.0, 4.0), 4.0, 0.5, 5, "intact", "low")
	c.beam("timber", Vector3(c.cx, c.gy, c.cz), Vector3(c.cx + 20, c.gy + 20, c.cz), 2)      # forgotten: nobody lays it here
	_ok(Gem.lay(c, c.vol.get_data(), true).is_empty(), "SD10 a canvas nobody opened tells of nothing")
	Gem.open(c)
	var a := Vector3(c.cx - 20, c.gy + 1, c.cz - 6)
	c.beam("timber", a, a + Vector3(24, 20, 0), 2)
	c.beam("timber", Vector3(c.cx - 20, c.gy, c.cz + 9), Vector3(c.cx + 20, c.gy, c.cz + 9), 2)      # level: it has no stairs
	var got := Gem.lay(c, c.vol.get_data(), true)
	var whole: PackedVector3Array = got["faces"]
	var gone := 0
	for q: int in (c.get_meta(Gem.META) as Array)[0]["cells"]:
		gone += int((got["data"] as PackedByteArray)[q] == 0)
	var at := astray(c, whole)
	_ok((c.get_meta(Gem.META) as Array).size() == 1 and whole.size() == 48 and gone > 100 and at.y == 0, "SD10 one timber, one body, no voxel of it left: %d corners, %d voxels, %s" % [whole.size(), gone, at])
	var along := (a + Vector3(24, 20, 0) - a).normalized()
	var off := 0.0
	for p in whole:
		var d := p - Vector3(-20 + 1, 1 + 1, -6 + 1) * PoiCanvas.S
		off = maxf(off, (d - along * d.dot(along)).length())
	_ok(off < PoiCanvas.S * 1.5, "SD10 ... straight: no corner farther than %.2f m from its middle" % off)
	c.clear(c.cx - 14, c.gy, c.cz - 8, c.cx - 4, c.gy + 30, c.cz - 3)
	var cut: PackedVector3Array = Gem.lay(c, c.vol.get_data(), true)["faces"]
	var within := 0
	for t in range(0, cut.size(), 3):
		var mid := (cut[t] + cut[t + 1] + cut[t + 2]) / 3.0 * PoiCanvas.INV
		within += int(mid.x > -12.0 and mid.x < -6.0)
	var arr: Array = got["near"]
	var seen: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var tones := {}
	var light := 0.0
	for col: Color in arr[Mesh.ARRAY_COLOR] as PackedColorArray:
		light = maxf(light, col.get_luminance())
	for col: Color in arr[Mesh.ARRAY_COLOR] as PackedColorArray:
		tones[snappedf(col.get_luminance() / light, 0.05)] = true
	var past := 0.0
	for p in seen:
		var d2 := p - Vector3(-20 + 1, 1 + 1, -6 + 1) * PoiCanvas.S
		past = maxf(past, (d2 - along * d2.dot(along)).length())
	_ok(seen.size() > whole.size() * 2 and tones.size() >= 5 and past <= off + 0.001, "SD14 ... and is no smooth stick: %d corners seen, %d tones, none outside its walls (%.3f of %.3f m)" % [seen.size(), tones.size(), past, off])
	_ok(cut.size() == 96 and within == 0, "SD10 ... and sawn through it is two, with the gap between them (%d corners, %d in the gap)" % [cut.size(), within])
	var bad: Array[String] = []
	for quarter in 4:
		for mirror: bool in [false, true]:
			var d := PoiCanvas.new(PoiStyle.make("hearthfolk", "temperate_meadow"), Vector2(6.0, 6.0), 5.0, 0.5, 5, "intact", "low")
			Gem.open(d)
			var sub := Kit.apart(d, Vector2(3.0, 3.0), 4.0)
			sub.beam("timber", Vector3(sub.cx - 14, sub.gy + 2, sub.cz + 3), Vector3(sub.cx + 9, sub.gy + 18, sub.cz - 11), 2)
			Kit.stamp(d, sub, Vector2(1.0, -0.75), quarter, mirror)
			var put := Gem.lay(d, d.vol.get_data(), true)
			var off_it := astray(d, put["faces"]) if not put.is_empty() else Vector2i(0, 99)
			var left := (put["data"] as PackedByteArray).size() - (put["data"] as PackedByteArray).count(0) if not put.is_empty() else 99
			if off_it.x < 12 or off_it.y > 0 or left > 6:
				bad.append("%d%s %s %d" % [quarter, "m" if mirror else "", off_it, left])
	_ok(bad.is_empty(), "SD10 ... and goes along with what was drawn apart, turned and mirrored: %s" % [bad])


const CARVED := {"spear": 2.8, "sword": 1.2, "axe": 0.9, "arrow": 0.8, "helm": 0.4, "round_shield": 0.5, "kite_shield": 1.1, "banner": 4.9, "coat": 2.0, "wheel": 0.6,
	"barrel": 1.0, "basket": 1.1, "skull": 0.3, "spade": 1.2, "bones": 1.2, "cross": 1.3, "hurdle": 1.5, "cresset": 2.5, "lantern": 1.75, "crank": 0.35, "rower": 1.0, "shroud": 0.95, "guardian": 2.4, "guardian_head": 3.1}


func _carved() -> void:
	var bad: Array[String] = []
	var most := 0
	for what: String in CARVED:
		var feet: Array[Vector3] = []
		for over: bool in [false, true]:
			var c := PoiCanvas.new(PoiStyle.make("hearthfolk", "temperate_meadow"), Vector2(6.0, 6.0), 8.0, 0.5, 5, "intact", "low")
			Gem.open(c)
			var at := Vector3(2.0, 0.5, -1.0)
			PoiFine.put(c, what, at, PoiFine.stood(0.7, 0.2))
			if over:
				Gem.turned(c)
				at.x = PoiCanvas.S - at.x
			var got := Gem.lay(c, c.vol.get_data(), true)
			var arr: Array = got["near"]
			var seen: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var tones := {}
			var light := 0.0
			var low := INF
			var far := 0.0
			var sum := Vector3.ZERO
			for q in seen.size():
				far = maxf(far, seen[q].distance_to(at))
				low = minf(low, seen[q].y - at.y)
				sum += seen[q] / float(seen.size())
				light = maxf(light, (arr[Mesh.ARRAY_COLOR] as PackedColorArray)[q].get_luminance())
			for col: Color in arr[Mesh.ARRAY_COLOR] as PackedColorArray:
				tones[snappedf(col.get_luminance() / light, 0.05)] = true
			sum.x = PoiCanvas.S - sum.x if over else sum.x
			feet.append(sum)
			most = maxi(most, seen.size() / 3)
			if seen.is_empty() or far > float(CARVED[what]) + 0.35 or far < float(CARVED[what]) * 0.5 or tones.size() < 5 or (got["faces"] as PackedVector3Array).size() > 36:
				bad.append("%s%s: %d faces, reaches %.2f m, %d tones, %d faces to stop at" % [what, " mirrored" if over else "", seen.size() / 3, far, tones.size(), (got["faces"] as PackedVector3Array).size() / 3])
		if feet[0].distance_to(feet[1]) > 0.02:
			bad.append("%s: mirrored it stands elsewhere: %s, %s" % [what, feet[0], feet[1]])
	_ok(bad.is_empty() and most < 2200, "SD15 what is carved stands where it was told (%d faces at most): %s" % [most, bad])


## A tower with a door under a cone. How far the corners of its faces lie off the true wall: [the farthest, how many were asked].
func _off_round(c: PoiCanvas, faces: PackedVector3Array, ci: float) -> Vector2:
	var out := Vector2.ZERO
	for p in faces:
		var q := p * PoiCanvas.INV + Vector3(c.cx, c.gy, c.cz)
		var d := Vector2(q.x - ci - 0.5, q.z - float(c.cz) - 0.5).length()
		var y := q.y - float(c.gy)
		var r := 20.25
		if y > 30.5:
			r = 20.0 - 1.0 * (y - 30.5) + 0.25
		if absf(d - r) < 1.6 and y > 0.5 and y < 44.0 and absf(y - 30.0) > 0.6:
			out = Vector2(maxf(out.x, absf(d - r)), out.y + 1.0)
	return out


func _rounds() -> void:
	var worst := Vector2.ZERO
	var least := 1.0e9
	var ribbed := 0.0
	for over: bool in [false, true]:
		var c := PoiCanvas.new(PoiStyle.make("hearthfolk", "temperate_meadow"), Vector2(6.0, 4.0), 8.0, 0.5, 5, "intact", "low")
		Gem.open(c)
		var ci := c.cx + 9
		c.ring("stone", ci, c.cz, 20.0, 12.0, c.gy, c.gy + 29)
		c.cone("plank", ci, c.cz, c.gy + 30, 16, 20.0, 5.0)
		c.clear(ci - 4, c.gy, c.cz + 8, ci + 4, c.gy + 15, c.cz + 24)
		if over:                                                   # the same turned: what K.finish does with a place
			ci = 2 * c.cx - ci
			var turned := PoiCanvas.new(PoiStyle.make("hearthfolk", "temperate_meadow"), Vector2(6.0, 4.0), 8.0, 0.5, 5, "intact", "low")
			turned.ring("stone", ci, c.cz, 20.0, 12.0, c.gy, c.gy + 29)
			turned.cone("plank", ci, c.cz, c.gy + 30, 16, 20.0, 5.0)
			turned.clear(ci - 4, c.gy, c.cz + 8, ci + 4, c.gy + 15, c.cz + 24)
			c.vol.set_data(turned.vol.get_data())
			Gem.turned(c)
		var off := Vector3(-c.cx, -c.gy, -c.cz)
		var raw: PackedVector3Array = c.vol.build_collision(Vector2i.ZERO, Vector2i(c.sx, c.sz), PoiCanvas.S, off)
		var faces := PoiRound.faces(c, raw, off)
		var got := _off_round(c, faces, float(ci))
		worst.x = maxf(worst.x, got.x)
		least = minf(least, got.y)
		ribbed = maxf(ribbed, _off_round(c, raw, float(ci)).x)
		for q in raw.size():
			worst.y = maxf(worst.y, raw[q].distance_to(faces[q]) * PoiCanvas.INV)
		var made := PoiBody._shape(c, true, off)
		var at := astray(c, made["faces"])
		_ok(at.x > 200 and at.y == 0, "SD12 the round body stands where it was drawn, turned over %s: %s" % [over, at])
		var arr := (made["mesh"] as ArrayMesh).surface_get_arrays(0)
		var no: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var askew := 0
		var asked := 0
		for q in ix:
			var p := vs[q] * PoiCanvas.INV + Vector3(c.cx - ci, 0.0, 0.0) - Vector3(0.5, 0.0, 0.5)
			var d := Vector2(p.x, p.z)
			if absf(d.length() - 20.25) < 0.1 and p.y > 17.0 and p.y < 29.0 and absf(no[q].y) < 0.5:
				asked += 1
				askew += int(Vector2(no[q].x, no[q].z).normalized().dot(d.normalized()) < 0.95)
		var proud := 0.0                                           # how far the middle of a piece of the wall lies within the circle its ends lie on
		for t in range(0, ix.size(), 3):
			for e: Array in [[ix[t], ix[t + 1]], [ix[t + 1], ix[t + 2]], [ix[t + 2], ix[t]]]:
				var p := vs[e[0]] * PoiCanvas.INV + Vector3(c.cx - ci, 0.0, 0.0) - Vector3(0.5, 0.0, 0.5)
				var q := vs[e[1]] * PoiCanvas.INV + Vector3(c.cx - ci, 0.0, 0.0) - Vector3(0.5, 0.0, 0.5)
				if absf(Vector2(p.x, p.z).length() - 20.25) < 0.05 and absf(Vector2(q.x, q.z).length() - 20.25) < 0.05 and minf(p.y, q.y) > 17.0 and maxf(p.y, q.y) < 29.0:
					proud = maxf(proud, 20.25 - Vector2(p.x + q.x, p.z + q.z).length() * 0.5)
		_ok(proud < 0.08, "SD16 no piece of a round wall is so wide that the course over it throws a shadow on it: %.3f voxels" % proud)
		_ok(asked > 100 and askew == 0, "SD12 ... and takes the light as a round wall does: %d of %d corners askew" % [askew, asked])
	_ok(worst.x < 0.02 and least > 100.0, "SD12 every corner of the wall and the cone lies on it: off by %.3f voxels, %d asked" % [worst.x, int(least)])
	_ok(worst.y < 3.0 and ribbed > 0.4, "SD12 ... none went farther than to it (%.2f); the voxels themselves are red (%.2f)" % [worst.y, ribbed])


## What the mesher drew as one stone or board is told its size, and where on it a corner lies; what bears a voxel's own shade only, is not.
func _worked() -> void:
	var c := PoiCanvas.new(PoiStyle.make("hearthfolk", "temperate_meadow"), Vector2(4.0, 4.0), 4.0, 0.5, 5, "intact", "low")
	Gem.open(c)
	c.set_meta(PoiWorked.META, true)
	c.fill("stone", c.cx, c.gy, c.cz, c.cx + 9, c.gy + 2, c.cz + 1)
	c.fill("leaf", c.cx, c.gy + 12, c.cz, c.cx + 9, c.gy + 13, c.cz + 1)
	var arr := (PoiBody._shape(c, true, Vector3(-c.cx, -c.gy, -c.cz))["mesh"] as ArrayMesh).surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var at: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var fronts := 0
	var wrong := 0
	for q in v.size():
		if not PoiWorked.takes(uv[q].y):
			wrong += int(uv[q].x < 0.0)
			continue
		var said := int(-uv[q].x) - 1
		var half := Vector2(said % 512, said / 512) * PoiCanvas.S * 0.5
		wrong += int(uv[q].x >= 0.0 or absf(at[q].x) > half.x + 0.001 or absf(at[q].y) > half.y + 0.001)
		if n[q].z > 0.9 and half.is_equal_approx(Vector2(10, 1) * PoiCanvas.S * 0.5):
			fronts += 1
	for q in (v.size() if wrong > 0 or fronts < 12 else 0):
		print("     ", v[q] * PoiCanvas.INV, n[q], uv[q], at[q])
	_ok(wrong == 0 and fronts >= 12, "SD16 each stone knows its size and where on it one looks: %d corners do not, %d of three stones ten long and one high" % [wrong, fronts])


const NEEDED := {"woodcutters_camp": ["tree:great", "tree:next"], "plague_pit": ["stake:0", "stake:1", "stake:2", "stake:3", "stake:4"], "hillfort": ["beacon"],
	"execution_block": ["worn:block", "worn:judge", "worn:rail"]}


## A board laid on two carved casks is not swept away as something that hangs, and what stood in for the casks is not drawn.
func _laid_on_carved() -> void:
	var left := PackedInt32Array()
	var drawn := PackedInt32Array()
	for told: bool in [true, false]:
		var c := PoiCanvas.new(PoiStyle.make("hearthfolk", "temperate_meadow"), Vector2(4.0, 4.0), 4.0, 0.5, 5, "intact", "low")
		Gem.open(c)
		for x: float in [-0.6, 0.6]:
			PoiFine.put(c, "barrel", Vector3(x, 0.0, 0.0))
		c.fill("door", c.cx - 8, c.gy + 7, c.cz - 3, c.cx + 8, c.gy + 7, c.cz + 3)
		if told:
			PoiFine.stand_in(c)
		c.clear_border()
		c.sweep_floaters()
		var d := c.vol.get_data()
		left.append(d.size() - d.count(0))
		var cut: PackedByteArray = Gem.lay(c, d, false)["data"]
		drawn.append(cut.size() - cut.count(0))
	_ok(drawn[0] == 17 * 7 and left[0] > drawn[0] and left[1] == 0, "SD19 a board on two casks stays, and only it is drawn in voxels (planted: untold it is swept away): %s %s" % [left, drawn])


func _for_moments() -> void:
	var bad: Array = []
	for kind: String in NEEDED:
		for sd in range(41, 49):
			for rev: int in [RegionSwitch.GROUNDED, RegionSwitch.GROUNDED - 1]:
				var made := PoiBody.make(PoiBody.spec_of(kind, sd, "temperate_meadow", "hearthfolk", {"keep_canvas": true, "rev": rev}))
				var c: PoiCanvas = made["canvas"]
				var at := {}
				for h: Dictionary in made["hooks"]:
					at[String(h["kind"])] = h["pos"]
				if rev < RegionSwitch.GROUNDED:
					if kind != "execution_block" and at.has(NEEDED[kind][0]):
						bad.append([kind, sd, "in an old journey"])
					continue
				var there := PackedVector3Array()
				for w: String in NEEDED[kind]:
					if not at.has(w):
						bad.append([kind, sd, "no " + w])
						continue
					there.append(at[w])
				if kind != "plague_pit":
					continue
				for q in there.size():
					var p := there[q]
					for o in q:
						if there[o].distance_to(p) < 1.4:
							bad.append([kind, sd, "stakes %d and %d stand together" % [o, q]])
					var full := 0
					for dz in range(-2, 3):
						for dx in range(-2, 3):
							var i := c.vi(p.x) + dx
							var k := c.vk(p.z) + dz
							for y in range(c.ground_at(i, k) + 4, c.ground_at(i, k) + 14):
								full += int(c.vol.get_voxel(i, y, k) != 0)
					if full > 0:
						bad.append([kind, sd, "stake %d stands in something" % q, full])
	for sd in range(41, 45):                                      # the great tree felled; the slab drawn aside, and he can go in
		var stood := PoiBody.make(PoiBody.spec_of("woodcutters_camp", sd, "taiga", "fjordfolk", {"keep_canvas": true}))
		var felled := PoiBody.make(PoiBody.spec_of("woodcutters_camp", sd, "taiga", "fjordfolk", {"keep_canvas": true, "marks": {"did": {}, "felled": true}}))
		if (stood["canvas"] as PoiCanvas).plants.size() != (felled["canvas"] as PoiCanvas).plants.size() + 1:
			bad.append(["woodcutters_camp", sd, "the great tree does not go"])
		var shut := PoiBody.make(PoiBody.spec_of("kurgan", sd, "steppe", "hearthfolk", {"keep_canvas": true}))
		var wide := PoiBody.make(PoiBody.spec_of("kurgan", sd, "steppe", "hearthfolk", {"keep_canvas": true, "marks": {"did": {}, "open": true}}))
		var inside := func(m: Dictionary) -> int:
			return (m["hooks"] as Array).filter(func(h: Dictionary) -> bool: return String(h["kind"]) == "inside").size()
		if int(inside.call(shut)) != 0 or int(inside.call(wide)) != 1:
			bad.append(["kurgan", sd, "its slab does not open", inside.call(shut), inside.call(wide)])
	for sd in range(41, 45):                                      # the ship he is rowed away in: 24 m, thirty benches, nothing before her bow
		var tell := func(rev: int) -> Array:
			var made := PoiBody.make(PoiBody.spec_of("frozen_ship", sd, "glacier", "fjordfolk", {"keep_canvas": true, "rev": rev}))
			var at := {}
			for h: Dictionary in made["hooks"]:
				at[String(h["kind"])] = h["pos"]
			if not at.has("bow"):
				return [0.0, 0]
			var c: PoiCanvas = made["canvas"]
			var fore := ((at["bow"] as Vector3) - (at["stern"] as Vector3)) * Vector3(1, 0, 1)
			var full := 0
			for q in 12:
				for side in range(-6, 7):
					var p := (at["bow"] as Vector3) + fore.normalized() * (1.2 + 0.2 * float(q)) + fore.normalized().cross(Vector3.UP) * 0.2 * float(side)
					if absf(p.x) < c.half.x - 0.3:
						for y in range(c.gy + 4, c.gy + 24):
							full += int(c.vol.get_voxel(c.vi(p.x), y, c.vk(p.z)) != 0)
			return [fore.length(), full]
		var big: Array = tell.call(RegionSwitch.GROUNDED)
		if float(big[0]) < 22.5 or int(big[1]) > 0 or float((tell.call(RegionSwitch.GROUNDED - 1) as Array)[0]) > 0.0:
			bad.append(["frozen_ship", sd, big])
	if load("res://world/pois/bodies/dg/frozen_ship.gd").benches().size() != 15:
		bad.append("not thirty benches")
	_ok(bad.is_empty(), "SD18 the bodies have what their moments need: %s" % [bad.slice(0, 12)])


## The chalk figure of eight downs: as long as a figure must be to be known from the road, whole, and its white as sharp as it is drawn.
func _figure() -> void:
	var bad: Array = []
	var least := 99.0
	for sd in range(1, 9):
		var made := PoiBody.make(PoiBody.spec_of("chalk_figure", sd, "chalk_downs", "hearthfolk", {"keep_canvas": true}))
		var c: PoiCanvas = made["canvas"]
		var figure: Dictionary = (c.get_meta(&"figure") as Dictionary)["figure"]
		var lo := 99.0
		var hi := -99.0
		var far := 0
		var n := 0
		for si in (made["mesh"] as ArrayMesh).get_surface_count():
			if (made["mesh"] as ArrayMesh).surface_get_name(si) != "sod":
				continue
			var arr := (made["mesh"] as ArrayMesh).surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if (made["mesh"] as ArrayMesh).surface_get_array_index_len(si) != v.size():       # the turf's own skin
				continue
			for p in v:
				n += 1
				lo = minf(lo, p.x)
				hi = maxf(hi, p.x)
				far += int(Vector2(p.x, 0.0).distance_to(Vector2((figure["at"] as Vector2).x, 0.0)) > 13.0 * float(figure["big"]))
		least = minf(least, hi - lo)
		if n < 600 or far > 0 or hi - lo < 6.0:
			bad.append([sd, n, far, snappedf(hi - lo, 0.1), figure["big"]])
	_ok(bad.is_empty(), "SD17 the figure lies whole on its hill, the smallest %.1f m long: %s" % [least, bad])


func _hulls() -> void:
	var c := PoiCanvas.new(PoiStyle.make("hearthfolk", "archipelago"), Vector2(8.0, 12.0), 8.0, 1.0, 5, "intact", "low")
	Gem.open(c)
	var f := Hull.Frame.new(c, Vector3(0.0, 0.3, 0.0), Basis(Vector3.BACK, 0.35))
	Hull.skin(f, Hull.Lines.new(), "plank", -0.95, 0.95, func(u: float, h: float, side: float) -> bool: return side > 0.0 and absf(u) < 0.15 and h > 0.4 and h < 0.8, 400.0)
	var gem: Dictionary = (c.get_meta(Gem.META) as Array).filter(func(g: Dictionary) -> bool: return String(g["form"]) == "planks")[0]
	c.set_meta(Gem.META, [gem])                                  # (the ribs apart)
	var got := Gem.lay(c, c.vol.get_data(), true)
	var left := 0
	for q: int in gem["cells"]:
		left += int(q >= 0 and (gem["ids"] as PackedInt32Array).has((got["data"] as PackedByteArray)[q]))      # (a rib over it stays)
	var at := astray(c, got["faces"])
	_ok(at.x > 400 and float(at.y) < float(at.x) * 0.01 and left == 0, "SD13 the planks lie where the hull was drawn, no voxel of it left: %s, %d" % [at, left])
	var in_hole := 0
	var l := Hull.Lines.new()
	var mid := f.w(l.at(0.0, 0.6, 1.0))
	var arr: Array = got["near"]
	for p: Vector3 in arr[Mesh.ARRAY_VERTEX]:
		in_hole += int(p.distance_to(mid) < 0.7)
	_ok(in_hole == 0, "SD13 ... and the stove hole is open: %d corners in it" % in_hole)


func _hill_rock() -> void:
	var bad: Array[String] = []
	PoiBody.RockBody.M.ensure_tables()
	for kind: String in ["natural_arch", "tor", "cliff_dwellings", "standing_stones"]:
		var yaw := 0.7
		var alone := PoiBody.make(PoiBody.spec_of(kind, 33, "temperate_meadow", "hearthfolk", {"keep_canvas": true}), true)
		var made := PoiBody.make(PoiBody.spec_of(kind, 33, "temperate_meadow", "hearthfolk", {"keep_canvas": true, "country_rock": true, "yaw": yaw}), true)
		var rock: Array = made["rock"]
		if rock.size() != 2 or not (alone["rock"] as Array).is_empty() or rock[0] == null or rock[1] == null:
			bad.append("%s: %d meshes" % [kind, rock.size()])
			continue
		var arr: Array = (rock[0] as ArrayMesh).surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var back := Transform3D(Basis(Vector3.UP, -yaw), Vector3.ZERO)
		var here := astray(made["canvas"], back * v)
		var there := astray(made["canvas"], v)
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		if here.y * 25 > here.x or (there.y * 25 <= there.x and kind != "standing_stones"):
			bad.append("%s: %s turned back, %s as it is" % [kind, here, there])
		if roundi(uv[0].x) != PoiBody.RockBody.ROCK * 4 + 2 or absf(fposmod(uv[0].y, 1.0) - fposmod(float(PoiBody.RockBody.M._kind[PoiBody.RockBody.ROCK]) + PoiBody.RockBody.BODY_KIND, 1.0)) > 0.001:
			bad.append("%s: channels %s" % [kind, uv[0]])
		if PoiBody._tris(alone["mesh"]) - PoiBody._tris(made["mesh"]) != floori(float(v.size()) / 3.0) or (alone["faces"] as PackedVector3Array).size() != (made["faces"] as PackedVector3Array).size():
			bad.append("%s: drawn twice, or its walls changed" % kind)
	_ok(bad.is_empty(), "SD11 living rock goes over to the hill's own stone: %s" % [bad])


func _run() -> void:
	var out: Array[String] = []
	var far: Array[String] = []
	var spikes: Array[String] = []
	var open: Array[String] = []
	var told := 0
	var steps := 0
	var gutted := 0
	for kind: String in KINDS:
		for s in 2:
			var made := PoiBody.make(PoiBody.spec_of(kind, 31 + s * 7, KINDS[kind], "hearthfolk", {"keep_canvas": true}), false)
			var c: PoiCanvas = made["canvas"]
			var too: Array = PoiBody.row(kind).get("earth", [])
			var got: Dictionary = Sod.lay(c, made["land"], false, too)
			if got.is_empty():
				out.append("%s %d has no earth" % [kind, s])
				continue
			var earth := {}
			var what := Sod.kinds_of(c, too)
			for id_v in 256:
				if what[id_v] == 1 or what[id_v] == 2:
					earth[id_v] = true
			var grid: Dictionary = got["grid"]
			var n := through(c, grid, got["vol"], earth)
			steps += through(c, grid, c.vol, earth)
			var cells := (got["faces"] as PackedVector3Array).size() / 6
			if n > cells / 100:
				out.append("%s %d: %d" % [kind, s, n])
			var off := 0
			for k in range(6, c.sz - 6, 5):
				for i in range(6, c.sx - 6, 5):
					var at := Sod.height_at(grid, (float(i - c.cx) + 0.5) * PoiCanvas.S, (float(k - c.cz) + 0.5) * PoiCanvas.S)
					var t := c.vol.get_column_top(i, k)
					if is_nan(at.x):
						continue
					told += 1
					if t >= 0 and earth.has(c.vol.get_voxel(i, t, k)) and absf(float(t + 1 - c.gy) * PoiCanvas.S - at.x) > 0.55:
						off += 1
			if off > told / 25:
				far.append("%s %d: %d" % [kind, s, off])
			var h: PackedFloat32Array = grid["h"]
			var nx: int = grid["nx"]
			var sharp := 0
			for q in range(nx + 1, h.size() - nx - 1):
				if h[q] >= 0.0 and minf(minf(h[q - 1], h[q + 1]), minf(h[q - nx], h[q + nx])) >= 0.0:
					sharp += int(h[q] - maxf(maxf(h[q - 1], h[q + 1]), maxf(h[q - nx], h[q + nx])) > 2.0)
			if sharp > cells / 200:
				spikes.append("%s %d: %d" % [kind, s, sharp])
			n = opened(c, got["vol"], grid)
			if n > ROOM:
				open.append("%s %d: %d" % [kind, s, n])
			if kind == "kurgan":
				var bare := VoxelVolume.new()
				bare.create(Vector3i(c.sx, c.sy, c.sz))
				var d := c.vol.get_data()
				for q in d.size():
					if earth.has(d[q]):
						d[q] = 0
				bare.set_data(d)
				gutted += opened(c, bare, grid)
			_ok(is_nan(Sod.height_at(grid, 900.0, 0.0).x), "SD5 %s %d: nothing is told of ground beside it" % [kind, s])
	_ok(out.is_empty(), "SD1 no step stands out of the skin: %s" % [out])
	_ok(steps > 300, "SD1 ... and with the steps left in the check is red (%d)" % steps)
	_ok(far.is_empty(), "SD2 it lies close to its columns: %s" % [far])
	_ok(spikes.is_empty(), "SD3 no spikes: %s" % [spikes])
	_ok(open.is_empty(), "SD4 rooms under the earth stay shut: %s" % [open])
	_ok(gutted > 100, "SD4 ... and with all the earth out of a mound the check is red (%d)" % gutted)
	_ok(told > 1000, "SD5 the grass is told the height of %d places" % told)
	_crags()
	_waters()
	_roofs()
	_gems()
	_limbs()
	_rounds()
	_worked()
	_figure()
	_for_moments()
	_laid_on_carved()
	_hulls()
	_hill_rock()
	_carved()
	print("FAILS %d" % _failed)
	quit(_failed)
