extends SceneTree
## Gates for the biome flora of the region's pages (docs/cloud/l/FLORA.md, data/themes/fantasy/lands/biome_flora.json):
##   A Belorgard is untouched: its flora scatter (every bucket, every transform) and the eight shared variants' meshes
##     hash to the digest they had before biome flora existed;
##   B every variant builds, twice the same (determinism), with no floating voxel (1/16 m) and no floating cell in its
##     mesh grid, under 255 palette ids, with the sway semantics of docs/BIOMES.md 5;
##   C every biome's flora set (trees, understory, rocks) differs from every other biome's;
##   D on a page, the scatter picks each point's flora by RegionDesign.biome_pick: across a biome border the share of
##     biome A's variants falls off over 20 m or more, interfingered (the draws switch back and forth), never at a line;
##     the same page twice gives the same flora;
##   E draw calls: the kinds of far tree in the whole country (one MultiMesh each); what one block holds is printed.
##   I a field of stone over a page's edge is the same field for both pages (each page draws its plants with a seed of its own).
## godot --headless --path game --script res://world/region/tests/test_biome_flora.gd [-- digest_only=1]

const FloraSet := preload("res://world/foliage/biome_flora_set.gd")
const RegionFloraT := preload("res://world/region/region_flora.gd")
const ALLOWED_SWAY := [0.0, 0.35, 0.4, 0.5, 0.95, 1.0]

# Belorgard's flora scatter + shared variant meshes, before biome flora. It was e06d99166c033a12/11645 until the river of 12-22,
# which took eleven trees and nothing else (the lists compared plant by plant, the meshes' own hash unchanged): two oaks where the
# barn stands now (111, 9) and (120, 12), and three birches and six oaks in the trough west of the stone bridge that was filled to the road's level.
# Then the wild places got clearings and lanes to the road (ValleySight): 546 plants fewer; without them it is 11634 again. Then no
# shrub stood in a tree's foot any more: 3 fewer.
# Then the Chronicle's kernel told seed 1 another past: five of the wild places that keep clear of its battles stand elsewhere, 91
# plants went and 109 came round them, no other changed (11199). Then the ground sloped by itself (11263).
# Then no plant stood in or within a metre of anything solid, a pen, a prop's place or the sellswords' tents any more (BuiltGround): 137 fewer.
# Then no tree's crown reached into a wild place's clearing (234a3370f): the same number, other trees at the clearings' edges.
# Then a wild place with a form of its own kept the ground behind it free as well (ValleySight.clearings, batch 9 dca0b2f0e): 66 plants
# gone and 4 new, listed plant by plant (docs/cloud/gate/RES_1225_062708_nature_gt10.md on the hub). They lie in six new clearings,
# (4.6, -219.1) 17, (-204, 67) 15, (-108, 211) 9, (-129, -125) 9, (168.7, -73.7) 7, (28.6, -78.7) 5, and 8 along the way to the
# boars' wallow, which begins 3 m further on. No other plant moved.
# Then came ground 4 with new journeys (old ones keep theirs: OLD_BEL). Listed plant by plant against ground 3: 4 gone, 17 new, 51 stand up
# to 9 cm higher or lower. All but seven of the 21 lie about the falls, x -114 .. -50, z -251 .. -160, where wet or bare rock became forest
# floor or the slope another; none of them stands on, under or in one of the falls' stones. The seven, (114.1, 129.6), (117.1, 131.9), (96.2, 130.4),
# (83.6, 121.0), (82.4, 119.6), (79.0, 118.4) and (-60.3, 177.8), are new where the trails' fences stood, which new journeys have only before a drop.
const BEL_DIGEST := "3801b8f80fca9414/11077"
## The woods the game plants there now (RegionFlora.choose_home, fine flora): which tree stands where, no meshes. BEL_DIGEST above
## guards the voxel plants, which only REALM_FINE_FLORA=0 still draws (before-and-after pictures); it goes when that does.
## It was 4533 plants: the same clearings took 192, the trees' feet 4, and 1948 came with the slopes, where each kind now climbs
## as steep as it can (biome_flora.json `climbs`; REALM_CLIMB=0 leaves them out: 4337).
## Then hawthorn and briar went off the slopes, for what grows where feet and arrows go may not be thorns: 225 fewer; and the oaks and
## beeches of a wood's edge are kinds of their own (`rim`): the same trees in the same places by other names.
## The other past made it 6078, the natural slopes 6244. Clear ground round everything built (BuiltGround) took 46.
## Crowns out of the clearings (234a3370f): 2 fewer.
## The six clearings and the way to the wallow, as above: 46 fewer.
## Ground 4 and the trails without fences, as above: 14 gone, 14 new (five of them where the fences stood), 71 up to 10 cm higher or lower.
const LIVE_DIGEST := "1aad5c7964da82fd/6150"

## An OLD journey: ground 3 and the near country of twelve mouths (RegionSwitch.MOUTHS). Every plant stands where it stood when the journey was
## begun, whatever newer ground, rail or rule there is. Taken on a8dd8c4863, before ground 4 and before post and rail; never to be moved.
const OLD_GROUND := 3
const OLD_BEL := "31a8341e1807426e/11057"
const OLD_LIVE := "ba6f48882afd83e9/6146"

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


static func hash_arrays(ctx: HashingContext, arr: Array) -> void:
	if arr.is_empty():
		return
	ctx.update((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).to_byte_array())
	ctx.update((arr[Mesh.ARRAY_COLOR] as PackedColorArray).to_byte_array())
	ctx.update((arr[Mesh.ARRAY_INDEX] as PackedInt32Array).to_byte_array())


## (undergrowth nearer to a tree than its foot, all undergrowth) over the buckets of a page's blocks. `plant`: as if each stood by a tree.
static func at_feet(sets: Array, bank: Object, plant := false) -> Vector2i:
	var feet: PackedVector2Array = []
	var low: PackedVector2Array = []
	for buckets: Dictionary in sets:
		for key: String in buckets:
			var tree := bool(bank.call(&"is_tree", key.get_slice("|", 2)))
			for xf: Transform3D in buckets[key]:
				(feet if tree else low).append(Vector2(xf.origin.x, xf.origin.z))
	var bad := 0
	for i in low.size():
		var p := feet[i % feet.size()] + Vector2(0.9, 0.0) if plant else low[i]
		for f: Vector2 in feet:
			if f.distance_to(p) < VoxelOverworld.FOOT_M - 0.1:
				bad += 1
				break
	return Vector2i(bad, low.size())


## Belorgard's flora: the scatter over its whole square (with the keep-outs the build set) and the shared variants.
static func bel_digest(ow: VoxelOverworld, meshes := true) -> String:
	var buckets := {}
	ow._scatter_flora(buckets, Rect2i(0, 0, int(512.0 / VoxelOverworld.SCATTER_M), int(512.0 / VoxelOverworld.SCATTER_M)), Rect2(-253.0, -253.0, 506.0, 506.0))
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	var keys := buckets.keys()
	keys.sort()
	var n := 0
	for k: String in keys:
		ctx.update(k.to_utf8_buffer())
		for xf: Transform3D in buckets[k]:
			ctx.update(var_to_bytes(xf))
			n += 1
	for v: String in (VoxelOverworld.Bank.SOLID if meshes else []):
		hash_arrays(ctx, ow.bank.arrays[v] as Array)
		hash_arrays(ctx, ow.bank.arrays[v + VoxelOverworld.Bank.FAR_SUFFIX] as Array if ow.bank.arrays.has(v + VoxelOverworld.Bank.FAR_SUFFIX) else [])
	return "%s/%d" % [ctx.finish().hex_encode().substr(0, 16), n]


## Belorgard as a journey begun before ground 4 and before post and rail has it.
func old_journey() -> ValleyWorld:
	var s := ValleySession.new()
	s.home_land_rev = OLD_GROUND
	s.country_rev = RegionSwitch.MOUTHS
	RegionSwitch.play(RegionSwitch.MOUTHS)
	var w := ValleyWorld.new()
	root.add_child(w)
	w.build_valley(s, 0, {"region": false, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	return w


func _run() -> void:
	var digest_only := false
	for a: String in OS.get_cmdline_user_args():
		if a == "digest_only=1":
			digest_only = true
	var t0 := Time.get_ticks_msec()
	# A judges the scatter (which tree stands where) with the voxel meshes it was fixed with; the fine meshes
	# (world/nature) take over for the rest.
	OS.set_environment("REALM_FINE_FLORA", "0")
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": false, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	var dg := bel_digest(vw.overworld)
	print("     Belorgard flora digest %s (%d ms)" % [dg, Time.get_ticks_msec() - t0])
	OS.set_environment("REALM_FINE_FLORA", "")
	_ok(BEL_DIGEST == "" or dg == BEL_DIGEST, "A Belorgard's flora scatter and shared variants unchanged (%s, expected %s)" % [dg, BEL_DIGEST])
	var live := ValleyWorld.new()
	root.add_child(live)
	live.build_valley(null, 0, {"region": false, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	var ld := bel_digest(live.overworld, false)
	print("     Belorgard live digest %s" % ld)
	if digest_only:
		quit(0)
		return
	_ok(ld == LIVE_DIGEST, "A the woods the game plants in Belorgard unchanged (%s, expected %s)" % [ld, LIVE_DIGEST])
	for fine: Array in [["0", OLD_BEL, "voxel plants"], ["", OLD_LIVE, "woods the game plants"]]:
		OS.set_environment("REALM_FINE_FLORA", fine[0])
		var before := old_journey()
		var od := bel_digest(before.overworld, fine[0] == "0")
		before.free()
		_ok(od == fine[1], "A an old journey keeps every one of its %s (%s, expected %s)" % [fine[2], od, fine[1]])
	OS.set_environment("REALM_FINE_FLORA", "")
	RegionSwitch.play(RegionSwitch.for_new())
	_climates(live.overworld)
	live.free()
	if not OS.get_cmdline_user_args().has("skip_b=1"):
		_variants()
	_sets()
	_transitions(vw)
	print("FAILS %d" % fails)
	quit(1 if fails > 0 else 0)


## Another climate on Belorgard (biome_flora.json `home_as`): every plant where the temperate one stands, by another name.
func _climates(ow: VoxelOverworld) -> void:
	var data: Dictionary = FloraSet.new().data
	var was: RefCounted = ow.home_flora
	var stand := func(land: String, forget: String) -> Array:
		var ch: RefCounted = RegionFloraT.new(null, data, ow.world_seed, land)
		ch.set(&"flora_k", ow.flora_k)
		if forget != "":
			var as2: Dictionary = (ch.get(&"_home_as") as Dictionary).duplicate()
			as2.erase(forget)
			as2["*tree"] = [""]
			ch.set(&"_home_as", as2)
		ow.home_flora = ch
		var buckets := {}
		ow._scatter_flora(buckets, Rect2i(0, 0, int(512.0 / VoxelOverworld.SCATTER_M), int(512.0 / VoxelOverworld.SCATTER_M)), Rect2(-253.0, -253.0, 506.0, 506.0))
		var at := {}
		var kinds := {}
		for key: String in buckets:
			var v := key.get_slice("|", 2)
			kinds[v] = int(kinds.get(v, 0)) + (buckets[key] as Array).size()
			for xf: Transform3D in buckets[key]:
				at[xf.origin] = ow.bank.is_tree(v)
		return [at, kinds]
	var mild: Array = stand.call("", "")
	# How many low plants stand in the foot of a tree of their own land: none may.
	var trampled := func(at: Dictionary) -> int:
		var feet := {}
		for q: Vector3 in at:
			if bool(at[q]):
				feet[Vector2i(int(floor(q.x / 2.0)), int(floor(q.z / 2.0)))] = feet.get(Vector2i(int(floor(q.x / 2.0)), int(floor(q.z / 2.0))), []) + [q]
		var n0 := 0
		for q: Vector3 in at:
			if bool(at[q]):
				continue
			for i in 9:
				var near: Array = feet.get(Vector2i(int(floor(q.x / 2.0)) + i % 3 - 1, int(floor(q.z / 2.0)) + i / 3 - 1), [])
				if near.any(func(t: Vector3) -> bool: return Vector2(t.x - q.x, t.z - q.z).length() < VoxelOverworld.FOOT_M - 0.1):
					n0 += 1
					break
		return n0
	var spoilt: Dictionary = (mild[0] as Dictionary).duplicate()
	for q0: Vector3 in mild[0]:
		if bool(mild[0][q0]):
			spoilt[q0 + Vector3(0.5, 0.0, 0.0)] = false
			break
	_ok(int(trampled.call(mild[0])) == 0 and int(trampled.call(spoilt)) == 1, "A2 no low plant in a tree's foot (%d), and one set there is found (%d)" % [trampled.call(mild[0]), trampled.call(spoilt)])
	var table: Dictionary = data.get("home_as", {})
	_ok(table.size() == 9 and (mild[0] as Dictionary).size() > 5000, "A2 nine lands over %d plants" % [(mild[0] as Dictionary).size()])
	for land: String in table:
		var got: Array = stand.call(land, "")
		var left: Array = (got[1] as Dictionary).keys().filter(func(k: String) -> bool: return (mild[1] as Dictionary).has(k) and k != "deadfall" and k != "reed_clump")
		# An open land leaves places empty; a shrub may then stand where a tree's foot was in the way.
		var gaps: bool = (table[land] as Dictionary).values().any(func(to: Array) -> bool: return to.any(func(k: String) -> bool: return k == "" or k.begins_with(".")))
		var now: Dictionary = got[0]
		var then: Dictionary = mild[0]
		var other: Array = now.keys().filter(func(at: Vector3) -> bool: return not then.has(at))
		var wear: Dictionary = preload("res://world/region/home_land.gd").wear(land)
		if wear.has("woods"):
			# An old forest (home_wear `woods`) closes in from outside, but not on the village nor on the pens it is told to leave open.
			var open: Array = [[0.0, 0.0, 50.0]] + (wear.get("woods_open", []) as Array)
			var inside := func(at: Vector3) -> bool:
				return open.any(func(o: Array) -> bool: return Vector2(at.x, at.z).distance_to(Vector2(float(o[0]), float(o[1]))) < float(o[2]) - VoxelOverworld.SCATTER_M)
			var closed: Array = other.filter(inside)
			var gone: Array = then.keys().filter(func(at: Vector3) -> bool: return not now.has(at))
			_ok(now.size() > then.size() and closed.size() < 12, "A2 %s: the forest closes in (%d plants for %d), not on the village and the pens (%d there)" % [land, now.size(), then.size(), closed.size()])
			_ok((other + gone).any(func(at: Vector3) -> bool: return not inside.call(at)) and gone.size() * 5 < then.size(), "A2 %s: and most of the temperate places stay (%d gone)" % [land, gone.size()])
		else:
			var strange := other.filter(func(at: Vector3) -> bool: return not then.keys().any(func(m: Vector3) -> bool: return Vector2(m.x - at.x, m.z - at.z).length() < VoxelOverworld.FOOT_M + 0.1))      # both are set on the 1/16 m lattice after they are drawn
			var same: bool = now.size() == then.size() and other.is_empty()       # (what is a tree there may be none here)
			_ok(same if not gaps else (now.size() < then.size() and strange.is_empty()), "A2 %s: nothing stands where the temperate land has no room (%d plants for %d; %d took the room of a tree that is not there, %d without a reason)" % [land, now.size(), then.size(), other.size() - strange.size(), strange.size()])
		_ok(int(trampled.call(now)) == 0, "A2 %s: no low plant in a tree's foot (%d)" % [land, trampled.call(now)])
		print("     %s %s; also temperate: %s" % [land, got[1], left])
		for v3: String in got[1]:
			_ok(data["variants"].has(v3) or v3 in ["pine_a", "pine_b", "birch_a", "oak_a", "oak_b", "rocks", "thicket", "deadfall"], "A2 %s is grown" % v3)
	_ok((stand.call("savanna", "oak_a")[0] as Dictionary).size() != (stand.call("savanna", "")[0] as Dictionary).size(), "A2 ... and a climate that forgets the oak is caught")
	ow.home_flora = was


static func arrays_hash(arr: Array) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(PackedByteArray([1]))
	hash_arrays(ctx, arr)
	return ctx.finish().hex_encode().substr(0, 16)


## Side silhouette at 1/4 m (x-y occupancy) of a variant's final voxels, for the "every tree reads differently" check.
static func silhouette(d: PackedByteArray, size: Vector3i) -> Dictionary:
	var out := {}
	var sxz := size.x * size.z
	for y in size.y:
		for z in size.z:
			var row := y * sxz + z * size.x
			for x in size.x:
				if d[row + x] != 0:
					out[Vector2i((x - size.x / 2) / 4, y / 4)] = true
	return out


# ---------------------------------------------------------------- B variants
## Square metres of sky seen from below through a stone built of voxels: what faces up above the ground, less what faces down, less what
## stands on the ground, which its grid tells. `planted`: without its undersides, as grass is meshed.
static func _through(a: Dictionary, planted: bool) -> float:
	var arr: Array = a["arrays"]
	var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var out := 0.0
	for t in range(0, ix.size(), 3):
		if absf(nr[ix[t]].y) < 0.5 or vv[ix[t]].y < 0.01 or (planted and nr[ix[t]].y < 0.0):
			continue
		out += (vv[ix[t + 1]] - vv[ix[t]]).cross(vv[ix[t + 2]] - vv[ix[t]]).length() * 0.5 * signf(nr[ix[t]].y)
	var down := int(a["down"])
	var size: Vector3i = a["size"]
	var cells := FloraSet.cells_of(a["data"], size, a["entries"], down)
	var per := (size.x / down) * (size.z / down)
	var low := (FloraSet.GY + 1) / down
	for i in range(low * per, (low + 1) * per):
		out -= pow(float(down) / 16.0, 2.0) if cells[i] != 0 else 0.0
	return out


func _variants() -> void:
	var fs := FloraSet.new()
	_ok(not fs.variants.is_empty(), "B the data names %d variants" % fs.variants.size())
	var bad_det: Array = []
	var bad_float: Array = []
	var bad_ids: Array = []
	var bad_missing: Array = []
	var empty: Array = []
	var sil := {}
	var glow_of := {}
	var open: Array = []
	var closed := 0
	var caught := 0
	var t0 := Time.get_ticks_msec()
	var names: Array = fs.variants.keys()
	names.sort()
	for v: String in names:
		var a := fs.build_variant(v, true)
		var b := fs.build_variant(v)
		var ha := arrays_hash(a["arrays"])
		if ha != arrays_hash(b["arrays"]) or (a.has("far") and arrays_hash(a["far"]) != arrays_hash(b["far"])):
			bad_det.append(v)
		if a.has("glow"):
			glow_of[v] = ((a["glow"] as Array)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		var fl := FloraSet.floating(a["data"], a["size"], a["entries"], int(a["down"]))
		var inf: Dictionary = a["info"]
		if fl != Vector2i.ZERO:
			bad_float.append("%s %s" % [v, fl])
		if int(inf["ids"]) > 255:
			bad_ids.append(v)
		if not (inf["missing"] as Array).is_empty():
			bad_missing.append("%s %s" % [v, inf["missing"]])
		if (a["arrays"] as Array).is_empty():
			empty.append(v)
		if fs.is_solid(v) and not fs.is_tree(v) and not a.has("glow") and not FloraSet.Fine.knows(String(fs.variants[v]["form"])):
			closed += 1
			if absf(_through(a, false)) > 0.004:
				open.append("%s %.3f m2" % [v, _through(a, false)])
			caught += 1 if absf(_through(a, true)) > 0.004 else 0
		if fs.is_tree(v):
			sil[v] = silhouette(a["data"], a["size"])
		print("     %-16s %-10s %6d tris  far %5d  ids %3d  grown-loose vox %5d cells %3d  %6.0f ms" % [v, String(fs.variants[v]["form"]), int(inf["tris"]),
			0 if not a.has("far") or (a["far"] as Array).is_empty() else ((a["far"] as Array)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3,
			int(inf["ids"]), int(inf["floating_vox"]), int(inf["floating_cells"]), float(inf["ms"])])
	_ok(closed > 0 and open.is_empty(), "K %d kinds of stone built of voxels are closed where they overhang: %s" % [closed, open])
	_ok(caught > 0, "K planted, without their undersides: %d of them let the sky through" % caught)
	_ok(bad_det.is_empty(), "B every variant builds twice the same (%d variants, %d ms): %s" % [names.size(), Time.get_ticks_msec() - t0, bad_det])
	_ok(bad_float.is_empty(), "B no floating voxel (1/16 m) and no floating mesh cell in any variant: %s" % [bad_float])
	_ok(bad_ids.is_empty() and bad_missing.is_empty(), "B every variant's palette is under 255 ids and every group it names exists: %s %s" % [bad_ids, bad_missing])
	_ok(empty.is_empty(), "B no variant is empty: %s" % [empty])
	# Glow (embers, charm beads): every variant that names a glowing group gets a glow surface of its own.
	var want_glow: Array = []
	var pal_g: Dictionary = fs.data.get("palette", {})
	for v2: String in names:
		for role: String in (fs.variants[v2].get("groups", {}) as Dictionary):
			var gname := String(fs.variants[v2]["groups"][role])
			if pal_g.has(gname) and bool((pal_g[gname] as Dictionary).get("glow", false)) and not want_glow.has(v2):
				want_glow.append(v2)
	var no_glow: Array = []
	for v3: String in want_glow:
		if not glow_of.has(v3):
			no_glow.append(v3)
	_ok(not want_glow.is_empty() and no_glow.is_empty(), "B the variants with glowing groups (%s) carry a glow surface (%s): missing %s" % [str(want_glow), str(glow_of), str(no_glow)])
	var bad_sway: Array = []
	var pal: Dictionary = fs.data.get("palette", {})
	for gname: String in pal:
		var e: Dictionary = pal[gname]
		var sw := float(e.get("sway", 0.0))
		if not ALLOWED_SWAY.has(sw) or ((String(e.get("surface", "")) == "HANG") != (sw == 0.95)):
			bad_sway.append(gname)
		if (e["hex"] as Array).size() < 2 or (e["hex"] as Array).size() > 6:
			bad_sway.append(gname + " shades")
	_ok(bad_sway.is_empty(), "B the %d palette groups keep the sway semantics and 2-6 shades (BIOMES.md 5): %s" % [pal.size(), bad_sway])
	# Every tree's side silhouette differs from every other's (overlap / union under 0.85).
	var worst := 0.0
	var worst_pair := ""
	var tk: Array = sil.keys()
	for i in tk.size():
		for j in range(i + 1, tk.size()):
			var a2: Dictionary = sil[tk[i]]
			var b2: Dictionary = sil[tk[j]]
			var inter := 0
			for k: Vector2i in a2:
				if b2.has(k):
					inter += 1
			var iou := float(inter) / float(a2.size() + b2.size() - inter)
			if iou > worst:
				worst = iou
				worst_pair = "%s/%s" % [tk[i], tk[j]]
	_ok(worst < 0.85, "B every tree's side silhouette differs from every other's (closest pair %s, overlap %.2f)" % [worst_pair, worst])


# ---------------------------------------------------------------- C sets
func _sets() -> void:
	var fs := FloraSet.new()
	var biomes: Dictionary = fs.data.get("biomes", {})
	var sets := {}
	var unknown: Array = []
	for id: String in biomes:
		var e: Dictionary = biomes[id]
		var all: Array = []
		for key in ["trees", "under", "rocks"]:
			for v: String in (e.get(key, {}) as Dictionary):
				all.append(v)
		for key2 in ["trees", "under", "rocks", "waterside"]:
			for v2: String in (e.get(key2, {}) as Dictionary):
				if not fs.has_variant(v2) and not (v2 in VoxelOverworld.Bank.SOLID):
					unknown.append("%s:%s" % [id, v2])
		all.sort()
		sets[id] = all
	_ok(unknown.is_empty(), "C every variant a biome names exists: %s" % [unknown])
	var same: Array = []
	var ids: Array = sets.keys()
	ids.sort()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			if sets[ids[i]] == sets[ids[j]]:
				same.append("%s=%s" % [ids[i], ids[j]])
	_ok(same.is_empty() and ids.size() >= 15, "C each of the %d biomes' flora sets differs from every other's: %s" % [ids.size(), same])
	var must := ["temperate_meadow", "mixed_forest", "birch_hills", "taiga", "pine_upland", "highland_moor", "fen", "coastal_cliffs", "alpine", "steppe", "desert_dunes", "badlands", "ashlands", "jungle", "witchwood"]
	var lacking: Array = []
	for m: String in must:
		if not sets.has(m):
			lacking.append(m)
	_ok(lacking.is_empty(), "C the fifteen biomes of the brief all have flora: %s" % [lacking])


## A journey begun on an earlier country keeps every plant: what the chooser gives on 40 000 points of all lands, by its digest, taken
## from the game of 29 December (c6b837517e) before the lands were gathered. Planted: the later rows give another.
const OLD_LANDS := "61268ee08d7029e7aad79268b23113bb"

func _old_journeys(design: RegionDesign, fs: RefCounted) -> void:
	var got: Array = []
	for rev: int in [0, 1, 2, RegionFloraT.LANDS_FROM]:
		design.country_rev = rev
		var ch: RefCounted = RegionFloraT.new(design, fs.data)
		var all := PackedStringArray()
		for k in 40000:
			var x := -950.0 + float(k % 200) * 9.5
			var z := -950.0 + float(k / 200) * 9.5
			var r: Array = ch.call(&"choose", x, z, int(floor(x / 3.0)), int(floor(z / 3.0)), 77, design.sample_biome(x, z), 30.0, 0.5, 0.5)
			all.append(str(r))
		got.append(",".join(all).md5_text())
	print("     old lands ", got)
	_ok(got[0] == OLD_LANDS and got[1] == OLD_LANDS and got[2] == OLD_LANDS, "P journeys of country 0, 1 and 2 keep every plant of their lands")
	_ok(got[3] != OLD_LANDS, "P planted, the later lands give another digest")


# ---------------------------------------------------------------- D transitions
func _transitions(vw: ValleyWorld) -> void:
	var fs := FloraSet.new()
	var want: Array = (fs.data.get("biomes", {}) as Dictionary).keys()
	want.sort()
	var plan := RegionDesign.make_plan(1, [], 0, {"biomes.enabled": want, "biomes.target_count": want.size(), "world.size": "large"})
	var design := RegionDesign.new()
	design.setup(vw.landscape, 1, plan, true)
	_old_journeys(design, fs)
	design.country_rev = RegionFloraT.LANDS_FROM             # from here on the lands as a journey begun there has them
	var ch: RefCounted = RegionFloraT.new(design, fs.data)
	var ch2: RefCounted = RegionFloraT.new(design, fs.data)
	_ok(design.biome_ids.size() >= 12, "D a plan with %d of the listed biomes: %s" % [design.biome_ids.size(), str(design.biome_ids)])
	# Determinism: two choosers over the same design draw the same flora at every point.
	var same := true
	var nonempty := 0
	for k in 4000:
		var x := -900.0 + float(k % 80) * 22.5
		var z := -900.0 + float(k / 80) * 36.0
		var b := design.sample_biome(x, z)
		var r1: Array = ch.call(&"choose", x, z, k, k * 3, 77, b, 30.0, 0.5, 0.5)
		var r2: Array = ch2.call(&"choose", x, z, k, k * 3, 77, b, 30.0, 0.5, 0.5)
		same = same and r1 == r2
		if not r1.is_empty() and String(r1[0]) != "":
			nonempty += 1
	_ok(same and nonempty > 400, "D the chooser is deterministic (4000 points, %d with flora)" % nonempty)
	# Borders: walk along rays; where the dominant biome changes, measure across the border (along the weights'
	# gradient) the share of points whose flora comes from biome A.
	var found := 0
	var narrow := 0
	var lines := 0
	var widths: Array = []
	var switches_min := 1 << 30
	for k in 48:
		var a := k * TAU / 48.0
		var prev := -1
		var r := 380.0
		while r < design.half - 80.0:
			var p := Vector2(cos(a), sin(a)) * r
			var w := design.biome_weights(p.x, p.y)
			var best := _argmax(w)
			if prev >= 0 and best != prev and w[best] > 0.45:
				var res := _measure(design, ch, p, prev, best)
				if res.x >= 0.0:
					found += 1
					widths.append(snappedf(res.x, 0.5))
					if res.x < 20.0:
						narrow += 1
					switches_min = mini(switches_min, int(res.y))
					if res.y < 4:
						lines += 1
				r += 120.0
			prev = best
			r += 6.0
	widths.sort()
	# The fall-off follows the plan's own blend (biomes.edge_blend_m, 48 m) widened by the wander; where the plan's
	# blend is itself steep (an oblique or curved border) one in twenty may measure a little under 20 m with this
	# estimator (2 m lines, 10 m smoothing): none may be under 14 m, the median must be 30 m or more.
	var med: float = widths[widths.size() / 2] if not widths.is_empty() else 0.0
	_ok(found >= 10 and narrow * 20 <= found and widths[0] >= 14.0 and med >= 30.0, "D across %d biome borders the share of biome A's flora falls from 80%% to 20%% over 20 m or more at %d, over 14 m at all, median %.0f m (widths %s)" % [found, found - narrow, med, str(widths)])
	_ok(found >= 10 and lines == 0, "D every border interfingers: along the border's middle the draws switch biome at least 4 times in 160 m (fewest %d)" % switches_min)
	_gathers(design, ch)
	_fields(design, ch)
	_groups(design, ch)
	_own_ground(design, ch)
	_over_edges(design, ch)
	_yards(design, ch)
	_pages(vw, design)


## What a land gathers (data `gather`) stands thicker where its noise is high than elsewhere, by four to one at least; planted: with the
## rule taken out of the same land it does not.
func _gathers(design: RegionDesign, ch: RefCounted) -> void:
	var spots := {}
	var z := -design.half + 60.0
	while z < design.half - 60.0:
		var x := -design.half + 60.0
		while x < design.half - 60.0:
			var w := design.biome_weights(x, z)
			var b := _argmax(w)
			if w[b] > 0.95 and maxf(absf(x), absf(z)) > 320.0 and not (ch.entries[b] as Dictionary)["gather"].is_empty() and (spots.get(b, []) as Array).size() < 90:
				(spots.get_or_add(b, []) as Array).append(Vector2(x, z))
			x += 35.0
		z += 35.0
	var seen := 0
	for b2: int in spots:
		var e: Dictionary = ch.entries[b2]
		var full: Array = e["gather"]
		for planted: bool in [false, true]:
			e["gather"] = [] if planted else full
			var fd: Array = full[0]
			var kinds: Array = (fd[0] as Array)[0]
			var n := [0, 0]
			var cells := [0, 0]
			for at: Vector2 in spots[b2]:
				var sb := design.sample_biome(at.x, at.y)
				for k in 64:
					var x2 := at.x + float(k % 8) * 2.0
					var z2 := at.y + float(k / 8) * 2.0
					var f := float(fd[1])
					if bool(fd[8]) or not (fd[5] as Array).is_empty():     # a field of stone, a group round a middle: in it is within its radius, outside is where none reaches
						var near: Array = ch.call(&"fields_near", fd, 0, Vector2(x2, z2), design.seed_val + 251 + b2 * 13)
						if near.is_empty() or near.any(func(fld: Array) -> bool: return Vector2(x2, z2).distance_to(fld[0]) <= float(fld[1])):
							var in_it := 0 if near.is_empty() else 1
							var lies: Array = ch.call(&"choose", x2, z2, int(floor(x2 / 2.0)), int(floor(z2 / 2.0)), 77, sb, 30.0, 0.5, 0.5)
							cells[in_it] += 1
							n[in_it] += 1 if not lies.is_empty() and lies[0] in kinds else 0
						continue
					var side := 1 if ValleyLandscapeBuilder._vnoise(x2 * f + 11.0, z2 * f - 3.0, design.seed_val + 251 + b2 * 13) > float(fd[2]) + 0.04 else 0
					var got: Array = ch.call(&"choose", x2, z2, int(floor(x2 / 2.0)), int(floor(z2 / 2.0)), 77, sb, 30.0, 0.5, 0.5)
					cells[side] += 1
					n[side] += 1 if not got.is_empty() and got[0] in kinds else 0
			if cells[1] < 300:
				continue
			var more := (float(n[1]) / float(cells[1])) / maxf(float(n[0]) / float(maxi(cells[0], 1)), 0.0005)
			seen += 0 if planted else 1
			var what := "%s: %s stand %.1f times as thick where they gather (%d of %d cells, %d of %d outside)" % [design.biome_ids[b2], kinds, more, n[1], cells[1], n[0], cells[0]]
			_ok(more < 4.0 if planted else more >= 4.0, ("F planted, no gathering in " if planted else "F ") + what)
		e["gather"] = full
	_ok(seen >= 3, "F %d lands gather something" % seen)


## What stands only on its own land's ground (data `own`: ice on ice) is not found where that land runs out into another. Planted: with the
## rule taken out it is.
func _own_ground(design: RegionDesign, ch: RefCounted) -> void:
	for b: int in ch.entries.size():
		if ch.entries[b] == null:
			continue
		var gs: Array = (ch.entries[b] as Dictionary)["gather"]
		for k in gs.size():
			var need := float((gs[k] as Array)[9])
			if need <= 0.0:
				continue
			for planted: bool in [false, true]:
				(gs[k] as Array)[9] = 0.0 if planted else need
				var on := [0, 0]
				var z := -design.half + 60.0
				while z < design.half - 60.0:
					var x := -design.half + 60.0
					while x < design.half - 60.0:
						var got: Array = ch.call(&"choose", x, z, int(floor(x / 3.0)), int(floor(z / 3.0)), 77, design.sample_biome(x, z), 30.0, 0.5, 0.5)
						if got.size() > 1 and got[0] in ((gs[k] as Array)[0] as Array)[0]:
							var w := design.biome_weights(x, z)
							var tot := 0.0
							for v: float in w:
								tot += v
							on[1 if w[b] / maxf(tot, 0.0001) < need else 0] += 1
						x += 9.0
					z += 9.0
				(gs[k] as Array)[9] = need
				if on[0] + on[1] == 0:
					continue
				_ok(on[1] > 0 if planted else on[1] == 0 and on[0] > 10, "%s %s: %s on their own ground %d, off it %d" % ["O planted, off its ground is found in" if planted else "O", design.biome_ids[b], ((gs[k] as Array)[0] as Array)[0], on[0], on[1]])


## Between the houses stands what the land bears (data `yard`), whatever tree the culture that built them brings: no spruce in a savanna
## village. Low ground, below any snow. Planted: without the list the spruce stands.
## Trees that gather round middles (data `group_m`) stand in small groups with open ground between: near each other for their number, few
## alone, none in a long grove. Planted: the groups' trees strewn over the land instead.
func _groups(design: RegionDesign, ch: RefCounted) -> void:
	for b: int in ch.entries.size():
		if ch.entries[b] == null:
			continue
		var e: Dictionary = ch.entries[b]
		var gs: Array = e["gather"]
		if not gs.any(func(g: Array) -> bool: return bool(g[8])):
			continue
		for planted: bool in [false, true]:
			var p0: float = e["scatter_p"]
			if planted:
				e["gather"] = gs.filter(func(g: Array) -> bool: return not bool(g[8]))
				e["scatter_p"] = p0 + 0.009
			var got := tree_groups(design, ch, b)
			e["gather"] = gs
			e["scatter_p"] = p0
			var good: bool = got["squares"] >= 1 and got["ha"] > 6.0 and got["ha"] < 22.0 and got["r"] < 0.72 and got["grouped"] > 0.6 and got["most"] <= 16
			_ok(not good if planted else good, "%s %s: %.1f trees a hectare on %d squares, spacing %.2f of strewn ones', %d in a hundred in groups of three and more, %d in the largest" % [
				"J planted, strewn trees are found in" if planted else "J", design.biome_ids[b], got["ha"], got["squares"], got["r"], int(100.0 * got["grouped"]), got["most"]])


## The trees of land `b` on up to 14 squares of 120 m that lie wholly in it.
static func tree_groups(design: RegionDesign, ch: RefCounted, b: int, map: Array = []) -> Dictionary:
	var n := 0
	var squares := 0
	var rsum := 0.0
	var grouped := 0
	var most := 0
	var z := -design.half + 60.0
	while z < design.half - 180.0 and squares < 14:
		var x := -design.half + 60.0
		while x < design.half - 180.0 and squares < 14:
			var o := Vector2(x, z)
			x += 120.0
			if maxf(absf(o.x + 60.0), absf(o.y + 60.0)) < 380.0 or not [Vector2(5, 5), Vector2(115, 5), Vector2(5, 115), Vector2(115, 115), Vector2(60, 60)].all(func(c: Vector2) -> bool: return _argmax(design.biome_weights(o.x + c.x, o.y + c.y)) == b):
				continue
			squares += 1
			var pts := PackedVector2Array()
			var rows: PackedStringArray = []
			for j in 40:
				var row := ""
				for i in 40:
					var p := o + Vector2(float(i) + 0.5, float(j) + 0.5) * VoxelOverworld.SCATTER_M
					var c := RegionFloraT._cell_of(p)
					var got: Array = ch.call(&"choose", p.x, p.y, c.x, c.y, 77, design.sample_biome(p.x, p.y), 30.0, 0.5, 0.5)
					var tree := got.size() > 1 and bool(got[1])
					row += "T" if tree else ("." if got.size() < 2 else "o")
					if tree:
						pts.append(p)
				rows.append(row)
			map.append(rows)
			n += pts.size()
			if pts.size() < 2:
				continue
			var near := 0.0
			for q in pts.size():
				var best := INF
				for q2 in pts.size():
					if q2 != q:
						best = minf(best, pts[q].distance_to(pts[q2]))
				near += best
			rsum += near / (0.5 / sqrt(float(pts.size()) / 14400.0))
			var left: Array = range(pts.size())
			while not left.is_empty():
				var g: Array = [left.pop_back()]
				var at := 0
				while at < g.size():
					for q3: int in left.duplicate():
						if pts[q3].distance_to(pts[g[at]]) < 10.0:
							g.append(q3)
							left.erase(q3)
					at += 1
				most = maxi(most, g.size())
				grouped += g.size() if g.size() >= 3 else 0
		z += 120.0
	return {"ha": float(n) / maxf(float(squares) * 1.44, 0.01), "r": rsum / maxf(float(n), 1.0), "grouped": float(grouped) / maxf(float(n), 1.0), "most": most, "squares": squares}


## A field of fallen stone has a middle: large blocks there, medium ones round them, rubble farthest out, and nothing stands in the lane a
## horse takes through it. Planted: the sizes turned round, and the lane forgotten.
func _fields(design: RegionDesign, ch: RefCounted) -> void:
	var seen := 0
	for b: int in ch.entries.size():
		if ch.entries[b] == null:
			continue
		var gs: Array = (ch.entries[b] as Dictionary)["gather"]
		for k: int in gs.size():
			var fd: Array = gs[k]
			var kinds: Array = fd[5]
			if kinds.is_empty():
				continue
			seen += 1
			var ns := 77 + 251 + b * 13 + k
			var found := {}                                # middle -> field: how one lies does not hang on the land
			for gz: int in range(-int(design.half) + 60, int(design.half) - 60, 30):
				for gx: int in range(-int(design.half) + 60, int(design.half) - 60, 30):
					if found.size() >= 30:
						continue
					for fld: Array in ch.call(&"fields_near", fd, k, Vector2(gx, gz), ns):
						var m: Vector2 = fld[0]
						if maxf(absf(m.x), absf(m.y)) > 360.0:
							found[m] = fld
			for plant: String in ["", "sizes", "lane"]:
				var mine := fd.duplicate()
				mine[5] = [kinds[2], kinds[1], kinds[0]] if plant == "sizes" else kinds
				ch._lanes = plant != "lane"
				var far := {}
				var n := {}
				var in_lane := 0
				for m2: Vector2 in found:
					var c0: Vector2i = ch.call(&"_cell_of", m2)
					for q: int in 29 * 29:
						var cell := c0 + Vector2i(q % 29 - 14, floori(float(q) / 29.0) - 14)
						var p := Vector2(-256.0 + (float(cell.x) + 0.5) * 3.0, -256.0 + (float(cell.y) + 0.5) * 3.0)
						var near: Array = ch.call(&"fields_near", mine, k, p, ns)
						var got: String = ch.call(&"_in_field", mine, k, p.x, p.y, cell.x, cell.y, 77, ns)
						if got == "" or got == "-":
							continue
						if p.distance_to(m2) <= float(found[m2][1]) and float(ch.call(&"lane_off", found[m2], p)) < 2.4:
							in_lane += 1                   # whichever field the stone is of
						if near.size() != 1 or near[0][0] != m2:
							continue                       # where two fields meet a point has two middles
						far[got] = float(far.get(got, 0.0)) + p.distance_to(m2) / float(found[m2][1])
						n[got] = int(n.get(got, 0)) + 1
				ch._lanes = true
				var avg: Array = kinds.map(func(v: String) -> float: return float(far.get(v, 0.0)) / maxf(float(n.get(v, 0)), 1.0))
				var falls: bool = found.size() >= 5 and n.size() == 3 and avg[0] < avg[1] and avg[1] < avg[2]
				var what := "%s, %d fields: %s lie %s of the field's radius from its middle (%s of them), %d stones in the lane" % [design.biome_ids[b], found.size(), kinds, avg.map(func(v: float) -> float: return snappedf(v, 0.01)), kinds.map(func(v: String) -> int: return int(n.get(v, 0))), in_lane]
				match plant:
					"": _ok(falls and in_lane == 0, "H " + what)
					"sizes": _ok(not falls, "H planted, sizes turned round: " + what)
					"lane": _ok(in_lane > 0, "H planted, no lane kept: " + what)
	_ok(seen >= 1, "H %d lands have fields of stone" % seen)


## A page draws its plants with a seed of its own, but a field of stone and a grove lie over the pages' edges: two neighbours must see
## the same one, or it ends there in a straight line. Asked by the large block in a field's middle, and by the lanes' ground.
func _over_edges(design: RegionDesign, ch: RefCounted) -> void:
	var s1 := design.seed_val + 1 * 7919 - 1 * 104729
	var s2 := design.seed_val + 2 * 7919 - 1 * 104729
	var asked := 0
	for b: int in ch.entries.size():
		if ch.entries[b] == null:
			continue
		var e: Dictionary = ch.entries[b]
		var gs: Array = e["gather"]
		for k: int in gs.size():
			if ((gs[k] as Array)[5] as Array).is_empty() or k > 0:
				continue
			asked += 1
			var large := String(((gs[k] as Array)[5] as Array)[0])
			var mids := {}
			for gz: int in range(-int(design.half) + 60, int(design.half) - 60, 30):
				for gx: int in range(-int(design.half) + 60, int(design.half) - 60, 30):
					for fld: Array in ch.call(&"fields_near", gs[k], k, Vector2(gx, gz), design.seed_val + 251 + b * 13 + k):
						var m: Vector2 = fld[0]
						if maxf(absf(m.x), absf(m.y)) > 360.0 and (ch.call(&"fields_near", gs[k], k, m, design.seed_val + 251 + b * 13 + k) as Array).size() == 1:
							mids[m] = true
			for wide: bool in [true, false]:
				ch._wide = wide
				var got := [0, 0]
				for m2: Vector2 in mids:
					var c: Vector2i = ch.call(&"_cell_of", m2)
					var row: Dictionary = design.sample_biome(m2.x, m2.y)
					row["reed_weight"] = 0.0
					for q in 2:
						var pick: Array = ch.call(&"_choose_of", e, b, String(design.biome_ids[b]), m2.x, m2.y, c.x, c.y, [s1, s2][q], row, 99.0, 0.5, 0.5)
						got[q] += int(not pick.is_empty() and String(pick[0]) == large)
				ch._wide = true
				var whole: bool = mids.size() >= 5 and got[0] == mids.size() and got[1] == mids.size()
				var what := "%s, %d fields: the large block of the middle is there for one page %d times, for its neighbour %d times" % [design.biome_ids[b], mids.size(), got[0], got[1]]
				_ok(whole == wide, ("I " if wide else "I planted, each page with its own seed: ") + what)
	_ok(asked >= 1, "I %d lands with fields asked over the pages' edges" % asked)


func _yards(design: RegionDesign, ch: RefCounted) -> void:
	var lands := {}
	var wrong := {}
	var planted := 0
	var snowed := 0
	for k in 3600:
		var x := -900.0 + float(k % 60) * 30.0
		var z := -900.0 + floorf(float(k) / 60.0) * 30.0
		var bi: int = ch.call(&"biome_at", x, z)
		if bi < 0 or ch.entries[bi] == null or (ch.entries[bi]["yard"] as Array).is_empty():
			continue
		var own: Array = ch.entries[bi]["yard"]
		lands[design.biome_ids[bi]] = true
		for tree: bool in [true, false]:
			var got: String = ch.call(&"kept_tree", "pine_a" if tree else "thicket", tree, x, z, -50.0)
			# Drifts lie at any height in a snowy land: a kind's snow form stands where snow does, and nowhere else.
			var bears: Array = (own[0 if tree else 1] as Array)[0]
			var share: float = ch.call(&"snow_share", x, z, -50.0)
			var fits: bool = got in bears and (share < 0.5 or not ch._snow_as.has(got))      # RegionFlora.SNOW_FROM: from a quarter some give way, from a half all
			if share >= 0.25:
				snowed += 1
				for v: String in bears:
					fits = fits or (ch._snow_as.has(v) and got in ch._snow_as[v])
			if not fits or not got in ch.names:
				wrong[got] = design.biome_ids[bi]
		ch.entries[bi]["yard"] = []
		planted += 1 if ch.call(&"kept_tree", "pine_a", true, x, z, -50.0) == "pine_a" else 0
		ch.entries[bi]["yard"] = own
	_ok(lands.size() >= 3 and wrong.is_empty(), "G in the villages of %s stands only what the land bears, in its snow form where snow lies (%d of the draws): %s" % [lands.keys(), snowed, wrong])
	_ok(planted > 200, "G planted, without the list: a spruce at %d places" % planted)


static func _argmax(w: PackedFloat32Array) -> int:
	var best := 0
	for i in w.size():
		if w[i] > w[best]:
			best = i
	return best


## (width of the 80 % -> 20 % fall of biome A's share across the border, switches along the border's middle), or
## (-1, 0) when the border is not a clean two-biome one.
func _measure(design: RegionDesign, ch: RefCounted, p: Vector2, a: int, b: int) -> Vector2:
	# The direction from A to B: the gradient of (wB - wA).
	var e := 4.0
	var f := func(q: Vector2) -> float:
		var w := design.biome_weights(q.x, q.y)
		return w[b] - w[a]
	var gx: float = f.call(p + Vector2(e, 0)) - f.call(p - Vector2(e, 0))
	var gz: float = f.call(p + Vector2(0, e)) - f.call(p - Vector2(0, e))
	var g := Vector2(gx, gz)
	if g.length() < 1e-4:
		return Vector2(-1, 0)
	var n := g.normalized()
	var t := Vector2(-n.y, n.x)
	# Centre: where wB - wA crosses 0 along n.
	var c := p
	for _i in 30:
		var v: float = f.call(c)
		c -= n * clampf(v * 20.0, -4.0, 4.0)
	# Share of A's flora on lines parallel to the border, 2 m apart, 81 points each over 160 m.
	var share := {}
	for s in range(-60, 61, 2):
		var na := 0
		var nb := 0
		for k in 81:
			var q := c + n * float(s) + t * (float(k) * 2.0 - 80.0)
			var bi := int(ch.call(&"biome_at", q.x, q.y))
			if bi == a:
				na += 1
			elif bi == b:
				nb += 1
		if na + nb < 66:
			return Vector2(-1, 0)
		share[s] = float(na) / float(na + nb)
	if float(share[-60]) < 0.8 or float(share[60]) > 0.2:
		return Vector2(-1, 0)
	# The mixed band: from the first line (coming from A) whose share, smoothed over three lines, is under 80 %, to the
	# last one (going on to B) still over 20 %.
	var sm := {}
	for s1 in range(-60, 61, 2):
		var acc := 0.0
		var nn := 0
		for d in [-4, -2, 0, 2, 4]:
			if share.has(s1 + d):
				acc += float(share[s1 + d])
				nn += 1
		sm[s1] = acc / nn
	var first_lo := -60
	var last_hi := -60
	for s2 in range(-60, 61, 2):
		if float(sm[s2]) < 0.8:
			last_hi = s2
			break
	for s3 in range(60, -61, -2):
		if float(sm[s3]) > 0.2:
			first_lo = s3
			break
	var mid := 0
	for s5 in range(-60, 61, 2):
		if absf(float(sm[s5]) - 0.5) < absf(float(sm[mid]) - 0.5):
			mid = s5
	# On the middle line and one 6 m to each side, the mean of the three: one straight line can run along a tongue.
	var sw := 0
	for off: float in [-6.0, 0.0, 6.0]:
		var prev := -1
		for k2 in 161:
			var q2 := c + n * (float(mid) + off) + t * (float(k2) - 80.0)
			var bi2 := int(ch.call(&"biome_at", q2.x, q2.y))
			if prev >= 0 and bi2 != prev:
				sw += 1
			prev = bi2
	sw = int(floor(float(sw) / 3.0))
	if first_lo - last_hi + 2 < 20:
		var prof := []
		for s4 in range(-60, 61, 6):
			var wa := 0.0
			var pk := 0.0
			for k in 61:
				var q := c + n * float(s4) + t * (float(k) * 2.0 - 60.0)
				var w := design.biome_weights(q.x, q.y)
				wa += w[a] / maxf(w[a] + w[b], 0.001)
				pk += 1.0 if design.biome_pick(q.x, q.y, 17) == a else 0.0
			prof.append("%.2f/%.2f/%.2f" % [float(share[s4]), wa / 61.0, pk / 61.0])
		print("     narrow border at %s n %s (%s|%s): %s sw %d" % [c, n, design.biome_ids[a], design.biome_ids[b], str(prof), sw])
	return Vector2(float(first_lo - last_hi + 2), sw)


# ---------------------------------------------------------------- D2/E a real page
## A page that holds several biomes, scattered block by block with the very call the pager makes, twice; its blocks'
## tree species (one near MultiMesh, one far MultiMesh, one shadow set each) against Belorgard's rule on the same page.
func _pages(vw: ValleyWorld, design: RegionDesign) -> void:
	var ch: RefCounted = RegionFloraT.new(design, FloraSet.new().data)
	var best := Vector2i.ZERO
	var best_n := 0
	for p: Vector2i in design.open_pages():
		var r := RegionGrid.page_rect(p)
		if r.end.x > design.half or r.end.y > design.half or r.position.x < -design.half or r.position.y < -design.half:
			continue
		var seen := {}
		for k in 64:
			seen[int(ch.call(&"biome_at", r.position.x + 32.0 + (k % 8) * 64.0, r.position.y + 32.0 + (k / 8) * 64.0))] = true
		if seen.size() > best_n:
			best_n = seen.size()
			best = p
	var t0 := Time.get_ticks_msec()
	var f := RegionPageField.new()
	f.setup_page(design, best, 1, true)
	f.build_page()
	var page_ms := Time.get_ticks_msec() - t0
	t0 = Time.get_ticks_msec()
	var runs: Array = []
	for mode in 3:                               # 0, 1: biome flora twice; 2: Belorgard's rule
		var per_block: Array = []
		var all := {}
		for bz in RegionGrid.BLOCKS:
			for bx in RegionGrid.BLOCKS:
				var br := RegionGrid.block_rect(best, Vector2i(bx, bz))
				var gen := VoxelOverworld.new()
				gen.setup_page(design, f, vw.overworld, 1 + best.x * 7919 + best.y * 104729)
				if mode == 2:
					gen.page_flora = null
				var ko := RegionSites.keep_outs(design.sites, br)
				gen.keep_rects = ko[0]
				gen.keep_clear = ko[1]
				var buckets := {}
				gen.scatter_flora(buckets, br)
				gen.free()
				var species := {}
				var unders := {}
				for key: String in buckets:
					var v := key.get_slice("|", 2)
					all[v] = int(all.get(v, 0)) + (buckets[key] as Array).size()
					if vw.overworld.bank.is_tree(v):
						# Near and middle trees are one MultiMesh a species for the whole world (FloraField): what a block
						# adds to a view is its far meshes, which look-alikes share.
						species[vw.overworld.bank.far_key(v)] = true
					else:
						unders[v] = true
				per_block.append([species.size(), unders.size(), buckets])
		runs.append([per_block, all])
		if mode == 0:
			print("     page %s (%d biomes by the flora draw), field %d ms, first scatter with the variants built %d ms" % [best, best_n, page_ms, Time.get_ticks_msec() - t0])
	var same := true
	for k in (runs[0][0] as Array).size():
		var a0: Dictionary = runs[0][0][k][2]
		var a1: Dictionary = runs[1][0][k][2]
		same = same and a0.keys() == a1.keys()
		for key2: String in a0:
			same = same and a1.has(key2) and str(a0[key2]) == str(a1[key2])
	_ok(same, "D the same page scattered twice gives the same flora, block for block")
	var sets: Array = (runs[0][0] as Array).map(func(b: Array) -> Dictionary: return b[2])
	var bank_d: Object = vw.overworld.bank
	var in_feet := at_feet(sets, bank_d)
	var planted := at_feet(sets, bank_d, true)
	_ok(in_feet.x == 0 and in_feet.y > 100, "D no shrub, stone or log of the page stands in a tree's foot (%d of %d; set beside their trees on purpose: %d)" % [in_feet.x, in_feet.y, planted.x])
	_ok(planted.x == planted.y, "D the check finds each that is put there (%d of %d)" % [planted.x, planted.y])
	var new_max := 0
	var old_max := 0
	var new_sum := 0
	var old_sum := 0
	for k in (runs[0][0] as Array).size():
		new_max = maxi(new_max, int(runs[0][0][k][0]))
		old_max = maxi(old_max, int(runs[2][0][k][0]))
		new_sum += int(runs[0][0][k][0])
		old_sum += int(runs[2][0][k][0])
	var nb := (runs[0][0] as Array).size()
	print("     page flora: %s" % str(runs[0][1]))
	print("     Belorgard's rule on it: %s" % str(runs[2][1]))
	print("     E kinds of far tree in one block: biome flora at most %d, mean %.1f; Belorgard's rule at most %d, mean %.1f" % [new_max, float(new_sum) / nb, old_max, float(old_sum) / nb])
	# Each kind of far tree is one MultiMesh for the whole world (FloraField), so what a view can draw is the count of kinds, not
	# blocks times kinds: this bounds it whatever the plan puts side by side.
	var far_all := {}
	var fd: Dictionary = vw.overworld.bank.region.get(&"data")
	for bid: String in (fd["biomes"] as Dictionary):
		for role: String in ["trees", "waterside"]:
			for v2: String in (((fd["biomes"] as Dictionary)[bid] as Dictionary).get(role, {}) as Dictionary):
				for v3: String in [v2] + ((fd.get("ages", {}) as Dictionary).get(v2, []) as Array):
					if v3 != "":
						far_all[vw.overworld.bank.far_shape_of(vw.overworld.bank.far_key(v3))[0]] = true
	_ok(far_all.size() <= 30, "E outlines of far tree over all %d biomes: %d, a draw call each for the whole country (at most 30)" % [(fd["biomes"] as Dictionary).size(), far_all.size()])
