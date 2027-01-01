extends SceneTree
## Gates for the region's biome looks (docs/cloud/l/LOOKS.md, RegionBiomeLook):
##   data: every listed biome has a look, 3-6 shades per class, valid hex, no two biomes share a turf ramp;
##   determinism: the same seed gives the same ground map bytes, another seed a different map;
##   transition: across a border between two biomes the ground colour changes over >= 20 m, near monotone, no big
##     single-metre jump in the blend, and patchy (the grain dither makes clumps, not a gradient);
##   region off: Belorgard's terrain and water materials keep the look path off, and the page material is a copy;
##   the map builds on workers (time recorded), and the viewer queries answer.
## godot --headless --path game --script res://world/region/tests/test_biome_looks.gd

const HomeLand := preload("res://world/region/home_land.gd")
const F := preload("res://world/grammar/voxel_terrain_field.gd")
const LISTED: Array[String] = ["temperate_meadow", "mixed_forest", "birch_hills", "taiga", "pine_upland", "highland_moor",
	"fen", "coastal_cliffs", "alpine", "steppe", "desert_dunes", "badlands", "ashlands", "jungle", "witchwood", "deepwood", "lakeland", "olive_terraces", "laurel_forest", "cactus_scrub",
	"blossom_vale", "chalk_downs", "karst", "savanna", "redrock_canyon", "tundra", "glacier", "crystal_barrens", "obsidian_fields", "fungal_forest",
	"necropolis_plain", "river_delta", "salt_marsh", "mangrove", "archipelago", "warscar", "oasis", "blighted_land", "skyshard_reach"]
## Looks whose registry file is being added on another lane (checked only when present).
const REGISTRY_PENDING: Array[String] = []

var fails := 0
var passes := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if c:
		passes += 1
	else:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


static func design_for(bel: ValleyLandscapeBuilder, seed_v: int, overrides := {}) -> RegionDesign:
	var d := RegionDesign.new()
	d.setup(bel, seed_v, RegionDesign.make_plan(seed_v, [], 0, overrides), true)
	return d


static func _dist(a: Color, b: Color) -> float:
	var ca := a.linear_to_srgb()
	var cb := b.linear_to_srgb()
	return Vector3(ca.r - cb.r, ca.g - cb.g, ca.b - cb.b).length()


func _run() -> void:
	# ---- data
	var looks := RegionBiomeLook.load_looks()
	var bl: Dictionary = looks.get("biomes", {})
	var missing: Array = []
	var bad_ramps: Array = []
	var turf := {}
	for id in LISTED:
		if not bl.has(id):
			missing.append(id)
			continue
		var g: Dictionary = (bl[id] as Dictionary)["ground"]
		for cls: String in RegionBiomeLook.CLASS_MATS:
			var hx: Array = g.get(cls, [])
			var good := hx.size() >= 3 and hx.size() <= 6
			for h: Variant in hx:
				good = good and Color.html_is_valid(String(h))
			if not good:
				bad_ramps.append("%s.%s" % [id, cls])
		turf[str([g["meadow"], g["lush"], g["dry"], g["verge"]])] = id
		if DataRoot.load_json(DataRoot.biomes_dir().path_join(id + ".json")) == null:
			if id in REGISTRY_PENDING:
				print("     %s: no registry file in this branch yet (look only; sounds, fauna, weather odds come when it lands)" % id)
			else:
				missing.append(id + " (registry)")
	_ok(missing.is_empty(), "every listed biome (%d) has a look and a registry file %s" % [LISTED.size(), str(missing)])
	_ok(bad_ramps.is_empty(), "every class ramp has 3-6 valid sRGB shades %s" % str(bad_ramps))
	_ok(turf.size() == bl.size(), "no two biomes share a turf ramp (%d distinct of %d)" % [turf.size(), bl.size()])
	var meadows := {}
	for id: String in bl:
		meadows[str((bl[id] as Dictionary)["ground"]["meadow"])] = id
	_ok(meadows.size() == bl.size(), "no two biomes share even the meadow class (%d of %d)" % [meadows.size(), bl.size()])
	# Earthy strata: badlands' bands keep to reds, ochres, buff and grey-mauve (no purple, nothing near full saturation).
	var loud: Array = []
	for h: Variant in ((bl.get("badlands", {}) as Dictionary).get("strata", {}) as Dictionary).get("hex", []):
		var c := Color(String(h))
		if c.s > 0.6 or (c.s > 0.12 and c.h > 0.68 and c.h < 0.95):
			loud.append(String(h))
	_ok(loud.is_empty(), "badlands strata are earthy: no purple, saturation <= 0.6 %s" % str(loud))
	# ---- a design and its look
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1, &"temperate_meadow", false)
	var d1 := design_for(bel, 1)
	print("     seed 1 biomes %s, extent %s" % [str(d1.biome_ids), d1.extent()])
	var t0 := Time.get_ticks_usec()
	var lk := RegionBiomeLook.new()
	lk.start(d1)
	var start_ms := (Time.get_ticks_usec() - t0) / 1000.0
	lk.wait()
	print("     map %d x %d texels at %.1f m, start (main thread) %.1f ms, worker build %.0f ms" % [lk.map_n, lk.map_n, lk.map_cell, start_ms, lk.map_ms])
	_ok(start_ms < 100.0, "the main-thread part of start() stays under 100 ms (%.1f ms)" % start_ms)
	_ok(lk.map_ms < 20000.0, "the map builds on workers in %.0f ms" % lk.map_ms)
	# ---- determinism
	var lk2 := RegionBiomeLook.new()
	lk2.start(d1, true)
	_ok(lk.map_bytes() == lk2.map_bytes(), "same seed, same map bytes (%d bytes)" % lk.map_bytes().size())
	var d2 := design_for(bel, 2)
	var lk3 := RegionBiomeLook.new()
	lk3.start(d2, true)
	_ok(lk3.map_bytes() != lk.map_bytes(), "another seed, another map")
	_white_home()
	# ---- transition across a border
	_transition(lk)
	RegionBiomeLook.planted_hard = true
	var hard := RegionBiomeLook.new()
	hard.start(d1, true)
	RegionBiomeLook.planted_hard = false
	_transition(hard, true)
	_transition(lk3)
	# ---- region off: Belorgard's materials
	var ow := VoxelOverworld.new()
	var base := ow.terrain_material()
	var water := VoxelOverworld.water_material(-1.6)
	var page := lk.page_material(base)
	var pw := lk.water_material(water)
	_ok(base.get_shader_parameter(&"region_look") in [null, false] and water.get_shader_parameter(&"region_look") in [null, false],
		"Belorgard's terrain and water materials keep the look path off")
	_ok(page != base and bool(page.get_shader_parameter(&"region_look")) and bool(pw.get_shader_parameter(&"region_look")) and page.shader == base.shader,
		"the page materials are copies with the path on (same shader)")
	ow.free()
	# ---- viewer queries
	var far := Vector3(900.0, 0.0, -700.0)
	var at := lk.atmosphere_at(far)
	var am := lk.ambience_at(far)
	var fa := lk.fauna_at(far)
	var wo := lk.weather_odds_at(far)
	print("     at %s: %s" % [far, str(at)])
	print("     ambience %s" % str(am))
	print("     fauna %s" % str(fa))
	print("     weather %s" % str(wo))
	_ok(Color.html_is_valid(String(at["sky_tint"])) and float(at["fog_density"]) > 0.0 and String(at["biome"]) != "", "atmosphere_at answers (%s)" % at["biome"])
	_ok(not (am["day"] as Dictionary).is_empty() and not (fa["critters"] as Dictionary).is_empty() and (wo["fronts"] as Dictionary).size() == 6, "ambience_at, fauna_at and weather_odds_at answer")
	var snap := lk.tint_snapshot({"weather_state": "clear", "sky_tint": "#9cc8ee"}, far)
	_ok(snap.has("biome_fog_density") and String(snap["sky_tint"]) == String(at["sky_tint"]), "tint_snapshot carries the blended tints")
	_cover_layers()
	print("%s: %d passed, %d failed" % ["PASS" if fails == 0 else "FAIL", passes, fails])
	quit(1 if fails > 0 else 0)


## Set down far off, he has more blocks shown than there are layers of covers. Those that found none get one as soon as others go:
## without it their covers kept the square edges of their cells.
func _cover_layers() -> void:
	var pg := RegionPager.new()
	pg.open_pages = [Vector2i(-3, -3), Vector2i(3, 3)]
	pg._page_mat = ShaderMaterial.new()
	pg._shown_start()
	var blocks: Array = []
	for k in RegionPager.COVER_LAYERS + 6:
		var b := RegionPager.Block.new()
		b.rect = Rect2(Vector2(k % 20, k / 20) * RegionGrid.BLOCK_M + pg._shown_rect.position, Vector2.ONE * RegionGrid.BLOCK_M)
		b.out["cover_img"] = Image.create_empty(RegionPager.COVER_N, RegionPager.COVER_N, false, Image.FORMAT_R8)
		blocks.append(b)
		pg._note_shown(b, true)
	var bare := func() -> int: return blocks.filter(func(q: RegionPager.Block) -> bool: return q.cover_layer < 0 or pg._shown_img.get_pixelv(pg._shown_at(q.rect)).g8 != q.cover_layer + 1).size()
	_ok(int(bare.call()) == 6, "planted: %d of %d shown blocks find no layer for their covers" % [bare.call(), blocks.size()])
	pg._note_shown(blocks.pop_back(), false)         # one of those that wait goes: nobody gets its place
	for k in 5:
		pg._note_shown(blocks.pop_front(), false)
	_ok(int(bare.call()) == 0, "when others go the ones that waited get theirs (%d without)" % bare.call())
	pg.free()


## A line across a border between two biomes that both have looks: the blend (no grain) changes over >= 20 m and has
## no jump over 25 % of the whole change in one metre; the grain makes it patchy.
## A home in deep winter is white: neither meadow, plough nor wood floor shows through, on low land or high.
func _white_home() -> void:
	var lk := RegionBiomeLook.of_home("taiga", -14.0, 5)
	var thin := _thinnest(lk)
	_ok(thin >= 0.99, "a frozen home lies white in field and wood (thinnest snow %.2f)" % thin)
	var how := lk._pal_f[RegionBiomeLook.C_SNOW_HOW]          # what snow_at reads: the copy, not the image
	lk._pal_f[RegionBiomeLook.C_SNOW_HOW] = Color(1.05, 0.7, how.b, how.a)
	thin = _thinnest(lk)
	_ok(thin < 0.9, "planted: snow that thins above the snowline is caught (%.2f)" % thin)
	# ... and no other: a land whose snow begins on its heights is green in the valley (its least was once taken for a frozen wood's).
	var white: Array[String] = []
	var most := 0.0
	for id: String in HomeLand.known_lands():
		if bool(HomeLand.wear(id).get("winter", false)):
			continue
		var of := RegionBiomeLook.of_home(id, 9.0, 5)
		if _whitest(of) > 0.0:
			white.append(id)
		var had := of._pal_f[RegionBiomeLook.C_SNOW_HOW]
		of._pal_f[RegionBiomeLook.C_SNOW_HOW] = Color(RegionBiomeLook.WORN_SNOW, had.g, had.b, had.a)
		most = maxf(most, _whitest(of))
	_ok(white.is_empty(), "no snow lies in the valley of a home that is not frozen %s" % [white])
	_ok(most > 0.9, "planted: a frozen wood's drifts on the moor are caught (%.2f)" % most)


func _whitest(lk: RegionBiomeLook) -> float:
	var out := 0.0
	for i in 60:
		for j in 60:
			for y: float in [2.0, 30.0]:
				out = maxf(out, lk.snow_at(-240.0 + 8.3 * i, y, -240.0 + 8.3 * j, VoxelTerrainField.Mat.MEADOW * 4 + 1))
	return out


func _thinnest(lk: RegionBiomeLook) -> float:
	var out := 1.0
	for m: int in [VoxelTerrainField.Mat.MEADOW, VoxelTerrainField.Mat.FOREST, VoxelTerrainField.Mat.SOIL]:
		for i in 60:
			for j in 60:
				for y: float in [2.0, 30.0]:
					out = minf(out, lk.snow_at(-240.0 + 8.3 * i, y, -240.0 + 8.3 * j, m * 4 + 1))
	return out


func _transition(lk: RegionBiomeLook, planted := false) -> void:
	var d := lk.design
	var ms := F.Mat.MEADOW * 4 + 1
	var found_n := 0
	var widths: Array[int] = []
	var tries := 0
	for a_i in 64:
		var ang := float(a_i) * 0.7
		var dir := Vector2(cos(ang), sin(ang))
		for r_i in range(6, 30):
			var p := dir * float(r_i) * 40.0
			if maxf(absf(p.x), absf(p.y)) < 420.0 or not d.extent().grow(-120.0).has_point(p):
				continue
			var ida := lk.biome_at(Vector3(p.x, 0, p.y))
			var q := p + dir * 40.0
			var idb := lk.biome_at(Vector3(q.x, 0, q.y))
			if ida == idb or not lk.has_look[lk.slot_ids.find(ida)] or not lk.has_look[lk.slot_ids.find(idb)]:
				continue
			tries += 1
			var c := (p + q) * 0.5
			# One border and no more: where the line meets a third land or comes back into the first, it says nothing about how two meet.
			var turns := 0
			var was := ida
			for k0 in 101:
				var s0 := c + dir * (float(k0) * 2.0 - 100.0)
				var here := lk.biome_at(Vector3(s0.x, 0.0, s0.y))
				turns += 1 if k0 == 0 and here != ida or here != was and here != idb else 0
				turns += 1 if here == ida and was == idb else 0
				was = here
			# (nor where a third, winning nowhere on the line, still colours it from beside)
			var third := 0.0
			var ia := lk.slot_ids.find(ida)
			var ib := lk.slot_ids.find(idb)
			for k1 in 101:
				var s1 := c + dir * (float(k1) * 2.0 - 100.0)
				var w1 := d.biome_weights(s1.x, s1.y)
				if w1.size() > maxi(ia, ib):
					third = maxf(third, 1.0 - w1[ia] - w1[ib])
			# (and it begins in the one land and ends in the other: what changes over it is measured against its two ends)
			var e0 := c - dir * 100.0
			var e1 := c + dir * 100.0
			if ia >= d.biome_weights(e0.x, e0.y).size() or ib >= d.biome_weights(e1.x, e1.y).size() or d.biome_weights(e0.x, e0.y)[ia] < 0.8 or d.biome_weights(e1.x, e1.y)[ib] < 0.8:
				continue
			if turns > 0 or third > 0.2:
				continue
			var smooth: Array[Color] = []
			var grain: Array[Color] = []
			for k in 201:
				var s := c + dir * (float(k) - 100.0)
				smooth.append(lk.ground_colour(s.x, 0.0, s.y, ms, false, false))
				grain.append(lk.ground_colour(s.x, 0.0, s.y, ms, true, false))
			var total := _dist(smooth[0], smooth[200])
			if total < 0.06:
				continue
			# Projection of each sample onto the start->end colour line, 0..1.
			var c0 := smooth[0].linear_to_srgb()
			var c1 := smooth[200].linear_to_srgb()
			var axis := Vector3(c1.r - c0.r, c1.g - c0.g, c1.b - c0.b)
			var proj := PackedFloat32Array()
			for col in smooth:
				var cs := col.linear_to_srgb()
				proj.append(Vector3(cs.r - c0.r, cs.g - c0.g, cs.b - c0.b).dot(axis) / axis.length_squared())
			var i10 := -1
			var i90 := -1
			for k in 201:
				if i10 < 0 and proj[k] > 0.1:
					i10 = k
				if proj[k] < 0.9:
					i90 = k + 1
			var width := i90 - i10
			var jump := 0.0
			var back := 0.0
			var peak := -INF
			for k in 200:
				jump = maxf(jump, _dist(smooth[k], smooth[k + 1]) / total)
				peak = maxf(peak, proj[k])
				back = maxf(back, peak - proj[k])
			# Patchy: the grain dither pulls single metres well off the smooth blend inside the transition.
			var patch := 0
			for k in 201:
				var cg := grain[k].linear_to_srgb()
				var pg := Vector3(cg.r - c0.r, cg.g - c0.g, cg.b - c0.b).dot(axis) / axis.length_squared()
				if absf(pg - proj[k]) > 0.15:
					patch += 1
			print("     border %s -> %s at (%.0f, %.0f): change %.3f, 10-90 %% width %d m, biggest 1 m step %.0f %%, worst step back %.0f %%, patchy metres %d, a third land %.2f" % [ida, idb, c.x, c.y, total, width, jump * 100.0, back * 100.0, patch, third])
			widths.append(width)
			_ok(planted or jump <= 0.25, "border %s/%s: no 1 m step over 25 %% of the change (%.0f %%)" % [ida, idb, jump * 100.0])
			_ok(planted or back <= 0.45, "border %s/%s: near monotone (worst step back %.0f %%)" % [ida, idb, back * 100.0])
			_ok(planted or patch >= 2, "border %s/%s: patchy, not a plain gradient (%d metres off the smooth blend by > 15 %%)" % [ida, idb, patch])
			found_n += 1
			break
	# Every clean border the 64 lines meet, not the first few.
	widths.sort()
	if planted:
		_ok(not _wide_enough(widths), "planted: the edge of a village's fields as it was, with clumps in its line, is caught (%s)" % str(widths))
		return
	_ok(_wide_enough(widths), "every border changes colour over >= 20 m (%s)" % str(widths))
	_ok(not _wide_enough([13, 25, 30, 40, 50, 60]) and not _wide_enough([]), "planted: one soft border of 13 m among five wide ones is caught, and so is a run that met none")
	var found := found_n >= 5
	_ok(found, "a border between two looked biomes was found and sampled (%d sampled of %d candidates)" % [found_n, tries])


static func _wide_enough(sorted_m: Array) -> bool:
	return not sorted_m.is_empty() and int(sorted_m[0]) >= 20
