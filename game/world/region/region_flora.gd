extends RefCounted
## Which tree, shrub or rock stands at a scatter point of a region page (docs/cloud/l/FLORA.md). Each point draws
## its biome from RegionDesign.biome_weights (dithered and clumpy, so two biomes interfinger over tens of metres) and
## draws from that biome's lists in data/themes/fantasy/lands/biome_flora.json: how dense, how the trees gather
## (forest, copse, groves, scattered), lone trees, stands of one species, waterside trees by rivers. A biome the data
## does not list answers "legacy" and the scatter keeps Belorgard's shared variants for it.
##
## Pure: a function of the design, the point, its lattice cell and the page seed. Any thread.

const SHORE := {"reed_clump": 3, "rocks": 1}      # what lines the water where a biome names nothing ("shore")

var design: RegionDesign
var data := {}
var salt := 17
var stand_m := 36.0                  # a stand of one species is about this wide
var stray := 0.25
var warp_m := 14.0
var warp_fine_m := 4.0
var clump_m := 10.0                    # the share of trees drawn one by one, not by their stand
var entries: Array = []              # per design.biome_ids index: Dictionary or null
var flora_k := 1.0                    # content.flora_density (LookKnobs)
var nature: NatureDesign = null       # deer paths, glades, gloom and age of the woods (null: the voxel plants' even scatter)
var _climb_on := OS.get_environment("REALM_CLIMB") != "0"      # 0: the slopes as they were, for pictures beside each other
var moods := {}                       # ground_plants.json `moods`: the biomes where fey and stark patches may lie
var home := {}                       # tree species of Belorgard's design -> entry ("" for any other); empty without fine flora
var _open: Array = []                 # [x, z, metres]: the farm and its pens, which that forest leaves open
var _woods := 0.0                     # how close the forest comes to Belorgard's fields (HomeLand.wear)
var _dead_as := {}                    # a dead tree of the pages -> the shapes it takes there (data `dead_as`), as _draw wants them
var _home_as := {}                    # what stands in Belorgard where another climate lies on it: temperate kind -> kinds (data `home_as`)
var _snow: Array[PackedFloat64Array] = []      # per biome: its snow (RegionBiomeLook.snow_of)
var _snow_from := INF                 # no snow lies lower than this
var _snow_as := {}                    # what stands in a kind's place where the ground is snow (data `snow_as`); a kind that stays is not in it
## A journey keeps the plants of the country it was begun on: the gathered lands, the wide groves and the clear ground round homes hold
## from this country number on (RegionSwitch). `from_rev` is moved by pictures alone, which look at the new lands before the number is there.
const LANDS_FROM := 3
static var from_rev := LANDS_FROM
var late := false

static func of_late(d: RegionDesign) -> bool:
	return is_instance_valid(d) and d.country_rev >= from_rev


var names: Array = []                # every variant the region's biomes name (built by BiomeFloraSet)


## `p_design` null: Belorgard alone, no country round it (choose_home only), its woods planned from `p_seed`.
func _init(p_design: RegionDesign, p_data: Dictionary, p_seed := 0, home_land := "") -> void:
	design = p_design
	data = p_data
	flora_k = LookKnobs.num(LookKnobs.of_design(p_design), "flora")
	salt = int(data.get("salt", 17))
	if _climb_on:
		_climbs = data.get("climbs", {})
	if preload("res://world/nature/fine_flora.gd").on():
		nature = NatureDesign.new(p_design.seed_val if is_instance_valid(p_design) else p_seed)
		var gp: Variant = ThemeData.load_json("lands/ground_plants.json")
		moods = (gp as Dictionary).get("moods", {}) if gp is Dictionary else {}
	stand_m = float(data.get("stand_m", 36.0))
	stray = float(data.get("stray", 0.25))
	warp_m = float(data.get("warp_m", 14.0))
	warp_fine_m = float(data.get("warp_fine_m", 4.0))
	clump_m = float(data.get("clump_m", 10.0))
	var seen := {}
	var ids: Array = Array(design.biome_ids) if is_instance_valid(design) else []
	var table: Dictionary = preload("res://world/region/land_rows.gd").whole(data, ids, "its trees and bushes").get("biomes", {})
	late = of_late(design)
	_wide = late
	var rows: Dictionary = data.get("biomes_3", {}) if late else {}
	for id: Variant in ids:
		var e: Variant = rows.get(String(id), table.get(String(id)))
		if e is Dictionary:
			var ed := _prepare(e)
			entries.append(ed)
			for fd: Array in ed["gather"]:
				for gv: String in ((fd[0] as Array)[0] as Array) + (fd[5] as Array):
					seen[gv] = true
			for yl: Array in ed["yard"]:
				for yv: String in yl[0]:
					seen[yv] = true
			for key in ["trees", "under", "rocks", "waterside", "shore"]:
				for v: String in (ed[key] as Array)[0]:
					seen[v] = true
		else:
			entries.append(null)
	if is_instance_valid(nature):
		var hs: Dictionary = data.get("home", {})
		for sp: String in hs:
			var he := _prepare(hs[sp])
			home[sp] = he
			for key2 in ["trees", "under", "rocks", "waterside", "shore"]:
				for v0: String in (he[key2] as Array)[0]:
					seen[v0] = true
		_woods = float(preload("res://world/region/home_land.gd").wear(home_land).get("woods", 0.0))
		_open = preload("res://world/region/home_land.gd").wear(home_land).get("woods_open", [])
		_home_as = (data.get("home_as", {}) as Dictionary).get(home_land, {})
		for from: String in _home_as:
			for to: String in _home_as[from]:
				if to != "":
					seen[to.trim_prefix(".")] = true
	# A far look-alike (far_as) is built with the species that draws with it.
	var far_as: Dictionary = data.get("far_as", {})
	for v: String in seen.keys():
		if far_as.has(v):
			seen[String((far_as[v] as Array)[0]) if far_as[v] is Array else String(far_as[v])] = true
	if is_instance_valid(nature):
		var ages: Dictionary = data.get("ages", {})
		var rims: Dictionary = data.get("rim", {})
		for v5: String in seen.keys():
			if rims.has(v5):
				seen[String(rims[v5])] = true
		for v2: String in seen.keys():
			for w: Variant in ages.get(v2, []):
				if String(w) != "":
					seen[String(w)] = true
		var shapes: Dictionary = data.get("far_shape", {})          # whose outline draws it from far
		for v4: String in seen.keys():
			if shapes.has(v4):
				seen[String((shapes[v4] as Array)[0])] = true
		for pt: String in (NaturePlaces.TREES if is_instance_valid(design) else []):
			if (data.get("variants", {}) as Dictionary).has(pt):
				seen[pt] = true
		var dress: Dictionary = (ThemeData.load_json(NaturePlaces.REL) as Dictionary).get("dress", {}) if is_instance_valid(design) else {}
		for id4: Variant in ids:
			for dt: String in NaturePlaces.DRESS_TREES.get(String(dress.get(String(id4), "")), []):
				seen[dt] = true
		var spoil: Dictionary = data.get("spoils", {})
		for id3: String in spoil:
			var at := Array(ids).find(id3)
			if at >= 0 and is_instance_valid(design):
				_spoils.append([at, spoil[id3]])
				_harsh[at] = true
				for d3: String in spoil[id3]:
					seen[d3] = true
		for id2: Variant in ids:
			if (moods.get("fey_in", []) as Array).has(String(id2)):
				seen[String(((data["biomes"] as Dictionary).get(String(id2), {}) as Dictionary).get("fey_tree", "blossom"))] = true
				seen["giant_cap_teal"] = true
			if (moods.get("stark_in", []) as Array).has(String(id2)):
				seen["oak_dead"] = true
				seen["charred_snag"] = true
	if is_instance_valid(nature):
		for dead: String in data.get("dead_as", {}):
			if seen.has(dead):
				_dead_as[dead] = _tally(data["dead_as"][dead])
				for kind2: String in data["dead_as"][dead]:
					seen[kind2] = true
		_read_snow(ids, seen)
	names = seen.keys()
	names.sort()


## Leaves, and what is green flesh: none of it stands in snow (data `snow_as`). Needles, stone and dead wood do.
const LEAFY := ["round", "birch", "weeping", "twisted", "bearded", "flat_crown", "palm", "tree_fern", "buttress", "stilts", "knees", "mound", "tangle", "bigleaf", "whips", "clump", "thicket"]      # theme-lint: ok (the form of a tree)


func _read_snow(ids: Array, seen: Dictionary) -> void:
	var raw: Variant = ThemeData.load_json("lands/biome_looks.json")
	var looks: Dictionary = (raw as Dictionary).get("biomes", {}) if raw is Dictionary else {}
	var mean_c := float((design.plan.get("knobs", {}) as Dictionary).get("climate_c", 9.0)) if is_instance_valid(design) else 9.0
	for id: Variant in ids:
		var sn: Dictionary = (looks.get(String(id), {}) as Dictionary).get("snow", {})
		var worn := design.home_land != "" and String(id) == design.home_land
		var fall := RegionBiomeLook.snow_of(sn, worn, mean_c, worn and bool(preload("res://world/region/home_land.gd").wear(design.home_land).get("winter", false)))
		_snow.append(fall)
		_snow_from = minf(_snow_from, RegionBiomeLook.lowest_snow(fall))
	if _snow_from == INF:
		return
	var table: Dictionary = data.get("snow_as", {})
	var specs: Dictionary = data.get("variants", {})
	for v: String in seen.keys():
		var sp: Dictionary = specs.get(v, {})
		var to: Array = table.get(v, table.get("*tree" if bool(sp.get("tree", false)) else "*under", []) if String(sp.get("form", "")) in LEAFY else [])
		if not to.is_empty():
			_snow_as[v] = to
	for wt: String in NaturePlaces.DRESS_TREES["white"]:
		seen[wt] = true
	for to2: Array in _snow_as.values():
		for v2: String in to2:
			if v2 != "":
				seen[v2] = true


## How much of the ground at (x, z), y high, is snow, 0..1: the edge the ground's look draws (RegionBiomeLook.snow_at), from the design
## itself, not from the look's map: workers make that, and what grows must not hang on who is first.
func snow_share(x: float, z: float, y: float) -> float:
	if y < _snow_from:
		return 0.0
	var w := design.biome_weights(x, z)
	var tot := 0.0
	var out := 0.0
	for i in w.size():
		tot += w[i]
		out += w[i] * RegionBiomeLook.snow_much(_snow[i], y)
	return RegionBiomeLook.snow_edge(out / maxf(tot, 0.0001), x, z)


const SNOW_FROM := Vector2(0.25, 0.5)      # share of snow in which the first leafy kind gives way, and the last


## What choose() gave, as it stands in the snow of its place: bare birch for leafy trees, bare dwarf willow for bushes, no fungi, no flesh.
func in_snow(got: Array, x: float, z: float, y: float, gi: int, gj: int, s: int) -> Array:
	if y < _snow_from or got.size() < 2 or not _snow_as.has(got[0]):
		return got
	if snow_share(x, z, y) < lerpf(SNOW_FROM.x, SNOW_FROM.y, _h2(gi, gj, s + 523)):
		return got
	var to: Array = _snow_as[got[0]]
	var v := String(to[mini(int(_h2(gi, gj, s + 527) * float(to.size())), to.size() - 1)])
	return [v, bool(got[1])] if v != "" else [""]


## The tree or shrub `v` of a settlement's people, as it stands in this land (data `yard`: no spruce in a savanna village) and in its snow.
func kept_tree(v: String, is_tree: bool, x: float, z: float, y: float) -> String:
	if not late:
		return v
	var gi := int(floor(x * 2.0))
	var gj := int(floor(z * 2.0))
	var bi := biome_at(x, z)
	var e: Variant = entries[bi] if bi >= 0 and bi < entries.size() else null
	var own: Array = (e as Dictionary)["yard"] if e is Dictionary else []
	var got := _draw(own[0 if is_tree else 1], _h2(gi, gj, 563)) if not own.is_empty() else v
	return String(in_snow([got, is_tree], x, z, y, gi, gj, 569)[0])


## How far the ground may rise over the 1.4 m of a plant's foot (m). Birch, pine and rowan hold on to a steep slope, a beech does not
## (data `climbs`, degrees). `STEP_M`: the ground goes up in steps, so a slope's rise is read a step too high now and then.
func climb(v: String) -> float:
	var deg := float(_climbs.get(v, 0.0))
	return tan(deg_to_rad(deg)) * 1.4 + STEP_M if deg > 0.0 else 0.0


## VoxelOverworld._h2, the scatter's own hash.
static func _h2(ix: int, iz: int, s: int) -> float:
	var n: int = ix * 374761393 + iz * 668265263 + s * 1442695041
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0x7FFFFFFF) / 2147483647.0


## Lists as [names, cumulative weights] for weighted draws.
static func _prepare(e: Dictionary) -> Dictionary:
	var out := e.duplicate()
	if not e.has("shore"):
		e = e.duplicate()
		e["shore"] = SHORE
	for key in ["trees", "under", "rocks", "waterside", "shore", "far_trees"]:
		out[key] = _tally(e.get(key, {}))
	var fields: Array = []
	for g: Dictionary in e.get("gather", []):
		fields.append([_tally(g["of"]), float(g["scale"]), float(g["cut"]), float(g["p"]), bool(g.get("tree", false)), g.get("field", []), float(g.get("group_m", g.get("field_m", 24.0))),
				float(g.get("band", 0.0)), g.has("group_m"), float(g.get("own", 0.0))])     # `band`: along the line where the noise is `cut`, that far to both sides. `group_m`: round middles, so wide. `own`: only where the ground is so much this land's
	out["gather"] = fields
	var yd: Dictionary = e.get("yard", {})
	out["yard"] = [_tally(yd["trees"]), _tally(yd["under"])] if not yd.is_empty() else []
	return out


## {kind: weight} as _draw wants it: [the kinds in order, their weights summed up].
static func _tally(src: Dictionary) -> Array:
	var ks: Array = src.keys()
	ks.sort()
	var cum := PackedFloat32Array()
	var acc := 0.0
	for k: String in ks:
		acc += float(src[k])
		cum.append(acc)
	return [ks, cum]


static func _draw(list: Array, u: float) -> String:
	var ks: Array = list[0]
	var cum: PackedFloat32Array = list[1]
	if ks.is_empty():
		return ""
	var t := u * cum[cum.size() - 1]
	for i in cum.size():
		if t < cum[i]:
			return ks[i]
	return ks[ks.size() - 1]


const FAR_SLOPE_M := Vector2(110.0, 170.0)      # from the green (the origin): the near mix up to x, `far_trees` alone past y
const STEP_M := 0.25
const LONE_SHARE := 0.25              # of what gathers, so much stands scattered besides
const RIM_FW := 0.55                  # woods thinner than this are an edge (data `rim`)
var _climbs := {}
const SPOIL_M := 45.0
var _spoils: Array = []               # [biome index, its dead trees] of the laid biomes that sicken their neighbours' woods (data `spoils`)
var _harsh := {}                       # ... as a set: they do not spoil each other
const Burial := preload("res://world/nature/burial_ground.gd")
const APART_M := 2.2                  # no two stems stand nearer
const CLOSE: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1)]
const CROSS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const AROUND: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1)]


## The age of a tree: data `ages`, species -> [young, old, dead] ("" for none of its own). A young wood is mostly
## saplings, an ancient one holds giants and standing dead.
func _aged(v: String, old: float, u: float) -> String:
	var a: Array = (data.get("ages", {}) as Dictionary).get(v, [])
	if a.size() < 3:
		return v
	var young := lerpf(0.24, 0.04, old)
	var giant := 0.02 + 0.30 * old * old
	var dead := 0.015 + 0.055 * old
	if u < young:
		return String(a[0]) if String(a[0]) != "" else v
	if u > 1.0 - giant:
		return String(a[1]) if String(a[1]) != "" else v
	if u > 1.0 - giant - dead:
		return String(a[2]) if String(a[2]) != "" else v
	return v


## The biome index whose flora stands at (x, z): one draw from RegionDesign.biome_weights, made clumpy and uniform.
## The point is first pushed about by a two-scale wander (`warp_m` over some 30 m, `warp_fine_m` over some 9 m), so a
## border's stands reach into the neighbour in lobes and tongues; then the draw is one uniform number per wobbly cell
## about `clump_m` across (a clump of one biome's flora, never salt and pepper). Uniform matters: biome_pick's own
## clump noise gathers round 0.5, which turns the plan's ~50 m blend into a ~10 m step (docs/cloud/l/FLORA.md 4);
## with a uniform draw the share of a biome's flora follows its weight, so the fall-off is as wide as the blend.
func biome_at(x: float, z: float) -> int:
	var sv := design.seed_val
	var wx := x + (ValleyLandscapeBuilder._vnoise(x / 30.0 + 3.0, z / 30.0 - 1.0, sv + 4901) - 0.5) * 2.0 * warp_m \
			+ (ValleyLandscapeBuilder._vnoise(x / 9.0 - 6.0, z / 9.0 + 2.0, sv + 4903) - 0.5) * 2.0 * warp_fine_m
	var wz := z + (ValleyLandscapeBuilder._vnoise(x / 30.0 - 8.0, z / 30.0 + 5.0, sv + 4907) - 0.5) * 2.0 * warp_m \
			+ (ValleyLandscapeBuilder._vnoise(x / 9.0 + 4.0, z / 9.0 - 7.0, sv + 4909) - 0.5) * 2.0 * warp_fine_m
	var w := design.biome_weights(wx, wz)
	if w.is_empty():
		return -1
	var tot := 0.0
	for v in w:
		tot += v
	if tot <= 0.0:
		return 0
	var cx := x + (ValleyLandscapeBuilder._vnoise(x / 7.0 + 1.0, z / 7.0 + 9.0, sv + 4913) - 0.5) * clump_m
	var cz := z + (ValleyLandscapeBuilder._vnoise(x / 7.0 - 3.0, z / 7.0 - 4.0, sv + 4917) - 0.5) * clump_m
	var u := _h2(int(floor(cx / clump_m)), int(floor(cz / clump_m)), sv + 4919 + salt) * tot
	var acc := 0.0
	for b in w.size():
		acc += w[b]
		if u < acc:
			return b
	return w.size() - 1


func _barrows(bi: int) -> bool:
	return String(design.biome_ids[bi]) == Burial.LAND


## [] for a biome the data does not list (the caller keeps Belorgard's rule); [""] for nothing here; else
## [variant, is_tree]. `b` is the design's sample_biome at the point, `copse` and `clump` the scatter's own noises.
func choose(x: float, z: float, gi: int, gj: int, s: int, b: Dictionary, road: float, clump: float, copse: float) -> Array:
	var bi := biome_at(x, z)
	if bi < 0 or bi >= entries.size() or entries[bi] == null:
		return []
	if _barrows(bi) and Burial.bars_tree(Burial.fields(design, Rect2(x, z, 0.1, 0.1).grow(4.0)), Vector2(x, z)):
		return [""]
	var got := _choose_of(entries[bi], bi, String(design.biome_ids[bi]), x, z, gi, gj, s, b, road, clump, copse)
	if got.size() > 1 and bool(got[1]) and not _harsh.has(bi):
		for sick: Array in _spoils:
			# A wood that looks on a blight sickens, one beside a desert thins to what bears drought: the nearer, the more of its trees.
			var near := design.biome_weights(x, z)[int(sick[0])]
			for o: Vector2i in CROSS:
				near = maxf(near, 0.75 * design.biome_weights(x + float(o.x) * SPOIL_M, z + float(o.y) * SPOIL_M)[int(sick[0])])
				near = maxf(near, 0.35 * design.biome_weights(x + float(o.x) * SPOIL_M * 2.0, z + float(o.y) * SPOIL_M * 2.0)[int(sick[0])])
			var u := _h2(gi, gj, s + 511)
			if u < near:
				var dead: Array = sick[1]
				got[0] = String(dead[posmod(gi + gj, dead.size())])
	return got


## Belorgard's own ground (the basin the country lies round): its design says where wood stands and of what sort, the lists are
## those of `home` in the data, so the first forest a player sees is grown like every other.
func choose_home(x: float, z: float, gi: int, gj: int, s: int, b: Dictionary, road: float, clump: float, copse: float) -> Array:
	var e: Variant = home.get(String(b["tree_species"]), home.get("", null))
	if not (e is Dictionary):
		return []
	if _woods > 0.0 and road > 3.5 and float(b.get("reed_weight", 0.0)) <= 0.5:
		# An old forest: it stands to the edge of the fields, open only about the village and in a few glades.
		var glade := ValleyLandscapeBuilder._vnoise(x * 0.021 + 31.0, z * 0.021 - 17.0, s + 233)
		var near := smoothstep(52.0, 84.0, Vector2(x, z).length()) * smoothstep(0.30, 0.42, glade) * smoothstep(3.5, 9.0, road)
		for o: Array in _open:
			near *= smoothstep(float(o[2]), float(o[2]) + 8.0, Vector2(x - float(o[0]), z - float(o[1])).length())
		b = b.duplicate()
		b["forest_weight"] = maxf(float(b["forest_weight"]), _woods * near)
	var got := _choose_of(e, 61, "home", x, z, gi, gj, s, b, road, clump, copse)
	if not _home_as.is_empty() and got.size() > 1:
		got.append(got[0])                               # the scatter asks the temperate kind how steep it may stand,
		got.append(bool(got[1]))                         # and gives a low plant no room where its tree had none
		var now := _of_climate(String(got[0]), bool(got[1]), gi, gj, s, road)
		if now == "":
			return [""]
		got[0] = now.trim_prefix(".")
		got[1] = bool(got[1]) and not now.begins_with(".")
	return got


## The kind another climate has where the temperate one has `v`: the same place, no draw changed. "" leaves the place open, a
## name with a dot before it is a low plant where a tree stood. The first of a list is what stands beside a road: never the thickest.
func _of_climate(v: String, tree: bool, gi: int, gj: int, s: int, road: float) -> String:
	if v == "" or (v == "reed_clump" and not _home_as.has(v)) or v == "deadfall":
		return v
	var to: Array = _home_as.get(v, _home_as["*tree" if tree else ("*rock" if v.contains("rocks") or v.contains("stones") else "*under")])
	var got := String(to[mini(int(_h2(gi, gj, s + 521) * float(to.size())), to.size() - 1)])
	return String(to[0]) if (not tree and climb(v) > 0.0 and climb(got) == 0.0) or (tree and road < 4.0 and got.ends_with("_old")) else got          # no thorns where feet climb


## The tree a townsman plants in this climate where the temperate town has `v`: always one that stands, never thicket or gap.
func town_tree(v: String) -> String:
	if _home_as.is_empty():
		return v
	var to: Array = _home_as.get(v, _home_as["*tree"])
	return v if String(to[0]) == "" or String(to[0]).begins_with(".") else String(to[0])


## A field of fallen stone (data `field`: large, medium, rubble) and what of it lies in this cell: a kind, "" for ground it keeps open,
## "-" where no field is. The middles are the high corners of the gather's own noise, shifted. One or two large blocks lie there, medium
## ones round them, rubble at the rim and farther out downhill, and past the large blocks a way stays open for a horse.
func _in_field(fd: Array, k: int, x: float, z: float, gi: int, gj: int, s: int, ns: int) -> String:
	var kinds: Array = fd[5]
	var p := Vector2(x, z)
	var near := fields_near(fd, k, p, ns)
	if _lanes:
		for other: Array in near:                          # where two fields meet, neither lies in the other's lane
			if p.distance_to(other[0] as Vector2) <= float(other[1]) and lane_off(other, p) < LANE_M + 0.6:
				return ""
	for fld: Array in near:
		var mid: Vector2 = fld[0]
		var r := float(fld[1])
		var way: Vector2 = fld[2]
		var d := p - mid
		var off := lane_off(fld, p) if _lanes else 99.0
		var out := d.length()
		var fall := _fall_at(mid)
		var ahead := d.dot(fall)
		if ahead > 0.0:                                    # rubble rolls: the field reaches half as far again down the slope
			out = Vector2((d - fall * ahead).length(), ahead / FIELD_DOWN).length()
		if out > r:
			continue
		if off < LANE_M:
			return ""
		var cell := Vector2i(gi, gj)
		var second := mid - way.orthogonal().rotated(float(fld[4]) - 0.5) * 7.5
		if off > 4.4 and (cell == _cell_of(mid) or (float(fld[3]) < 0.5 and cell == _cell_of(second))):
			return String(kinds[0])
		var u := _h2(gi, gj, s + 541 + k)
		if off > 3.6 and d.length() > 3.2 and d.length() < 0.52 * r and u < 0.20:
			return String(kinds[1])
		var rim := clampf((out / r - 0.35) / 0.65, 0.0, 1.0)
		if off > 3.0 and out > 0.35 * r and u < float(fd[3]) * (1.0 - 0.75 * rim):
			return String(kinds[2])
		return "" if out < 0.6 * r else "-"
	return "-"


## How much of the ground at (x, z) is land `bi`, 0..1.
func _share_of(bi: int, x: float, z: float) -> float:
	if not is_instance_valid(design):
		return 1.0
	var w := design.biome_weights(x, z)
	var tot := 0.0
	for v: float in w:
		tot += v
	return w[bi] / maxf(tot, 0.0001) if bi < w.size() else 0.0


## How likely a tree stands at p for the groups near it (data `group_m`): a few close together, then open ground. Every second cell is
## asked, so no two grow into each other.
func _in_group(fd: Array, k: int, p: Vector2, ns: int) -> float:
	var best := 0.0
	for grp: Array in fields_near(fd, k, p, ns):
		best = maxf(best, 1.0 - p.distance_squared_to(grp[0] as Vector2) / (float(grp[1]) * float(grp[1])))
	return best * 2.0 * float(fd[3])


## The fields that may reach p: [middle, radius, the way of its lane, two draws for a second large block].
func fields_near(fd: Array, k: int, p: Vector2, ns: int) -> Array:
	var out: Array = []
	var at := float(fd[1])
	var cut := float(fd[2]) + 0.08
	var nx := int(floor(p.x * at + 11.0 + float(k) * 5.0))
	var nz := int(floor(p.y * at - 3.0))
	for cz in range(nz - 1, nz + 3):
		for cx in range(nx - 1, nx + 3):
			var high := ValleyLandscapeBuilder._hash2(cx, cz, ns)
			if high < cut:
				continue
			var mid := Vector2((float(cx) - 11.0 - float(k) * 5.0) / at + (_h2(cx, cz, ns + 400) - 0.5) * 18.0, (float(cz) + 3.0) / at + (_h2(cx, cz, ns + 401) - 0.5) * 18.0)
			var r := float(fd[6]) * (0.7 + 0.3 * minf((high - cut) / 0.2, 1.0))
			if p.distance_to(mid) <= r * FIELD_DOWN:
				out.append([mid, r, Vector2.from_angle(_h2(cx, cz, ns + 402) * TAU), _h2(cx, cz, ns + 403), _h2(cx, cz, ns + 404)])
	return out


## How far p lies from the middle of the lane through a field.
static func lane_off(fld: Array, p: Vector2) -> float:
	var d: Vector2 = p - (fld[0] as Vector2)
	var way: Vector2 = fld[2]
	return absf(d.dot(way.orthogonal()) - 7.0 - 2.0 * sin(d.dot(way) * 0.15))


const LANE_M := 2.4                    # half the lane a horse has through a field of stone
var _lanes := true                     # false only where a test plants the fault


const FIELD_DOWN := 1.5                # how much farther a field reaches down its slope than across it


## Which way the ground falls at p, a unit vector; zero on level ground.
func _fall_at(p: Vector2) -> Vector2:
	if not is_instance_valid(design):
		return Vector2.ZERO
	var g := Vector2(design.design_height(p.x - 8.0, p.y) - design.design_height(p.x + 8.0, p.y), design.design_height(p.x, p.y - 8.0) - design.design_height(p.x, p.y + 8.0))
	return g.normalized() if g.length() > 0.8 else Vector2.ZERO


## The seed of whatever is wider than a plant (groves, clumps, fields of stone). `s` is the page's own, another on each page: a grove
## drawn with it ended in a straight line at the page's edge, and a field of stone lost its other half there.
func _over(s: int) -> int:
	return design.seed_val if _wide and is_instance_valid(design) else s


var _wide := true                      # false only where a test plants the fault


static func _cell_of(p: Vector2) -> Vector2i:
	return Vector2i(((p + Vector2(256.0, 256.0)) / VoxelOverworld.SCATTER_M).floor())


## By a settlement a dead tree is firewood before it falls: none stands or lies there.
const HOMES_M := 45.0


func _by_homes(x: float, z: float) -> bool:
	if not is_instance_valid(design):
		return false
	for rec: Dictionary in design.settlement_recs:
		if (rec["pos"] as Vector2).distance_to(Vector2(x, z)) < float(rec.get("radius", 0.0)) + HOMES_M:
			return true
	return false


func _choose_of(e: Dictionary, bi: int, bid: String, x: float, z: float, gi: int, gj: int, s: int, b: Dictionary, road: float, clump: float, copse: float) -> Array:
	var fw := clampf(float(b["forest_weight"]) * float(e.get("forest_mul", 1.0)) + float(e.get("forest_add", 0.0)), 0.0, 0.95)
	if float(b.get("reed_weight", 0.0)) > 0.5:
		fw = 0.0                                       # the river's own edge: reeds and cover only
	if float(b.get("reed_weight", 0.0)) <= 0.25:
		var gs0: Array = e["gather"]
		for k0 in gs0.size():
			if not ((gs0[k0] as Array)[5] as Array).is_empty():
				var fell := _in_field(gs0[k0], k0, x, z, gi, gj, s, _over(s) + 251 + bi * 13 + k0)
				if fell != "-":
					return [fell, false] if fell != "" else [""]
	var rw := float(b["rock_weight"])
	var waterside := String(b["tree_species"]) == "willow" and not ((e["waterside"] as Array)[0] as Array).is_empty()
	var p_tree := 0.0
	match String(e.get("cluster", "copse")):
		"forest", "copse":
			p_tree = clampf(fw * 1.25 - 0.16, 0.0, 0.85) * (0.35 + clump * 1.1)
			if fw < 0.3:
				p_tree = 0.42 if copse > 0.74 else (0.10 if (road > 5.0 and road < 9.0 and copse > 0.5) else 0.004)
				if b.has("copse"):
					p_tree *= float(b["copse"])
		"groves":
			var gs := float(e.get("grove_scale", 0.035))
			var grove := ValleyLandscapeBuilder._vnoise(x * gs + 3.0, z * gs - 7.0, _over(s) + 227 + bi * 13)
			p_tree = float(e.get("grove_p", 0.5)) * (0.6 + fw) if grove > float(e.get("grove_cut", 0.6)) else 0.0
		"scattered":
			p_tree = float(e.get("scatter_p", 0.005)) * (0.5 + fw * 2.0)
	p_tree = maxf(p_tree, float(e.get("lone_tree", 0.0)))
	if waterside:
		p_tree = maxf(p_tree, 0.075)          # willows here and there: closer, their strands shut the river away
	if flora_k != 1.0:
		p_tree = minf(p_tree * flora_k, 0.92)            # content.flora_density
	var roll := _h2(gi, gj, s + 3)
	var thick := 0.0
	var old := 0.5
	var crowded := false
	if is_instance_valid(nature):
		# The wood's own plan: open floors and deer paths a rider can take, windows on the view along a road, room
		# round every grown tree, close dark places between.
		var open := nature.wood_open(x, z)
		if open <= 0.0 and not waterside:
			return [""]
		# A land whose trees stand scattered or in groves has no closed woods, however wooded the plan has the place: cacti and
		# acacias stood there in thickets.
		var woody := String(e.get("cluster", "copse")) == "forest" or (fw > 0.45 and String(e.get("cluster", "copse")) == "copse")
		var shut := (nature.stand(x, z) if not bool(e.get("close", false)) else maxf(nature.stand(x, z), 0.8)) if woody else 0.0
		thick = maxf(nature.gloom(x, z), 0.55 * shut) * fw
		old = nature.age(x, z)
		if shut > 0.5 and fw > 0.35:
			p_tree = maxf(p_tree, minf(0.80 * flora_k, 0.90))                    # a stand is full to its edge: no thin fringe one sees through
		p_tree *= open
		if road < 40.0 and road > 2.0:
			p_tree *= lerpf(1.0, 0.12, nature.vista(x, z))
		var mine := _h2(gi, gj, s + 501)
		for o: Vector2i in (CLOSE if shut > 0.5 else (CROSS if woody else AROUND)):
			if _h2(gi + o.x, gj + o.y, s + 501) > mine and _h2(gi + o.x, gj + o.y, s + 3) < p_tree:
				crowded = true
				break
		var beside := false                                # a bole within arm's reach, in whichever of the eight cells round it
		if roll < p_tree:
			var jx := _h2(gi, gj, s + 1) * 0.7
			var jz := _h2(gi, gj, s + 2) * 0.7
			for oz in range(-1, 2):
				for oxi in range(-1, 2):
					if (oxi == 0 and oz == 0) or _h2(gi + oxi, gj + oz, s + 3) >= p_tree:
						continue
					var gap := Vector2(float(oxi) + _h2(gi + oxi, gj + oz, s + 1) * 0.7 - jx, float(oz) + _h2(gi + oxi, gj + oz, s + 2) * 0.7 - jz)
					if gap.length() * VoxelOverworld.SCATTER_M < APART_M:
						beside = true
						crowded = crowded or _h2(gi + oxi, gj + oz, s + 501) > mine
		if crowded and roll < p_tree:
			# In a grown tree's shade: saplings and shrubs, thick in a stand, and else the open floor.
			var u0 := _h2(gi, gj, s + 503)
			var sap := 0.06 + 0.09 * shut
			if u0 < sap and not beside:
				var par := _draw(e["trees"], clampf(_h2(int(float(gi) / 6.0), int(float(gj) / 6.0), s + 19 + bi * 7), 0.0, 0.9999))
				var yg: Array = (data.get("ages", {}) as Dictionary).get(par, [])
				if yg.size() > 0 and String(yg[0]) != "":
					return [String(yg[0]), true]
			if u0 < sap + 0.12 + 0.30 * thick:
				return [_draw(e["under"], _h2(gi, gj, s + 9)), false]
			return [""]
	if roll < p_tree:
		# Stands: one species over a patch some `stand_m` across (wobbly cells, each with its own uniform draw), and a
		# share of strays drawn one by one. Both draws are uniform, so the weights hold over a region.
		var wx := x + (ValleyLandscapeBuilder._vnoise(x * 0.03 + 1.0, z * 0.03 - 5.0, s + 31) - 0.5) * stand_m
		var wz := z + (ValleyLandscapeBuilder._vnoise(x * 0.03 - 7.0, z * 0.03 + 2.0, s + 37) - 0.5) * stand_m
		var u := _h2(int(floor(wx / stand_m)), int(floor(wz / stand_m)), s + 19 + bi * 7)
		if _h2(gi, gj, s + 5) < stray:
			u = _h2(gi, gj, s + 4)
		var kinds: Array = e["trees"]
		var dark: Array = e["far_trees"]
		if bid == "home" and not (dark[0] as Array).is_empty():
			# The slopes one sees from the green are one dark wood: the light kinds thin out with the way from it, tree by tree.
			if _h2(gi, gj, s + 509) < smoothstep(FAR_SLOPE_M.x, FAR_SLOPE_M.y, sqrt(x * x + z * z)):
				kinds = dark
		var v := _draw(e["waterside"] if waterside else kinds, clampf(u, 0.0, 0.9999))
		if is_instance_valid(nature) and v != "":
			v = _aged(v, old, _h2(gi, gj, s + 505))
			# Where light comes in from the side a tree keeps its low boughs: at the wood's edge, round a glade, alone in a field.
			if fw < RIM_FW or nature.glade_edge(x, z) < 4.0:
				v = String((data.get("rim", {}) as Dictionary).get(v, v))
			var md := nature.mood(x, z)
			var mu := _h2(gi, gj, s + 507)
			if mu < md.x * 0.55 and (moods.get("fey_in", []) as Array).has(bid):
				v = String(e.get("fey_tree", "blossom")) if mu < md.x * 0.47 else "giant_cap_teal"
			elif mu < md.y * 0.12 and (moods.get("stark_in", []) as Array).has(bid) and not (late and _by_homes(x, z)):
				# A wood that has lost heart: one tree in fifteen is dead, not every third one, and some of those lie.
				v = "oak_dead" if mu < md.y * 0.07 else "charred_snag"
				if mu >= md.y * 0.08:
					return ["deadfall", false]
			if bid != "home" and _dead_as.has(v):
				v = _draw(_dead_as[v], _h2(gi, gj, s + 511))       # no two dead trunks beside each other are one shape
		return [v, true] if v != "" else [""]
	# What gathers in this land (data `gather`): hoodoos in groves, boulders in fields, cacti in gardens, and open ground between them.
	var gathers: Array = e["gather"]
	for k in gathers.size():
		var fd: Array = gathers[k]
		if not (fd[5] as Array).is_empty():
			continue                                       # a field with a middle: _in_field
		if float(fd[9]) > 0.0 and _share_of(bi, x, z) < float(fd[9]):
			continue                                       # ice stands on ice, not on the meadow the land runs out into
		if bool(fd[8]):
			if posmod(gi + gj, 2) == 0 and _h2(gi, gj, s + 541 + k) < _in_group(fd, k, Vector2(x, z), _over(s) + 251 + bi * 13 + k) * flora_k:
				return [_draw(fd[0], _h2(gi, gj, s + 547 + k)), bool(fd[4])]
			continue
		var at := float(fd[1])
		var over := ValleyLandscapeBuilder._vnoise(x * at + 11.0 + float(k) * 5.0, z * at - 3.0, _over(s) + 251 + bi * 13 + k) - float(fd[2])
		var band := float(fd[7])
		var thick_here := over / 0.08 if band <= 0.0 else 2.0 - 2.0 * absf(over) / band
		if thick_here > 0.0 and _h2(gi, gj, s + 541 + k) < float(fd[3]) * minf(thick_here, 1.0) * flora_k:
			return [_draw(fd[0], _h2(gi, gj, s + 547 + k)), bool(fd[4])]
	var p_under := (fw * 0.30 + (0.10 if copse > 0.7 else 0.012) + rw * 0.05) * float(e.get("under_mul", 1.0)) + float(e.get("under_add", 0.0))
	if float(b.get("reed_weight", 0.0)) > 0.25:
		# Along the water: reeds in stands and a stone here and there, so a bank is never a bare lip.
		var stand := ValleyLandscapeBuilder._vnoise(x * 0.16 + 6.0, z * 0.16 - 2.0, s + 241)
		if roll < p_tree + (0.42 if stand > 0.52 else 0.07) * flora_k:
			return [_draw(e["shore"], _h2(gi, gj, s + 10)), false]
	if is_instance_valid(nature):
		p_under *= 1.0 + 2.2 * thick                     # thickets: real obstacles, off the paths
		# The wood's mantle: shrubs crowd where trees meet the open, round a copse and along a glade's rim.
		var rim := clampf(1.0 - absf(fw - 0.42) / 0.26, 0.0, 1.0)
		var ge := nature.glade_edge(x, z)
		if ge > 1.0 and ge < 6.0:
			rim = maxf(rim, 0.8 * fw)
		p_under += 0.17 * rim * float(e.get("under_mul", 1.0))
	if flora_k != 1.0:
		p_under *= flora_k
	if roll < p_tree + p_under:
		var pk := _h2(gi, gj, s + 6)
		var rocks: Array = e["rocks"]
		var v2 := ""
		if pk < float(e.get("rock_share", 0.15)) + rw * float(e.get("rock_rw", 0.5)) and not (rocks[0] as Array).is_empty():
			v2 = _draw(rocks, _h2(gi, gj, s + 8))
		else:
			v2 = _draw(e["under"], _h2(gi, gj, s + 9))
		for fd2: Array in gathers:                       # what gathers stands by itself only now and then, or no group is seen
			if ((fd2[0] as Array)[0] as Array).has(v2) and _h2(gi, gj, s + 557) > LONE_SHARE:
				return [""]
		return [v2, false] if v2 != "" else [""]
	return [""]
