class_name RegionBiomeLook
extends RefCounted
## Each biome of the paged region its own look (docs/cloud/l/LOOKS.md): ground colours per material class, rock-face
## strata, mottling, snowline, water tint, sky/light/fog tints, and the registry's weather odds, sounds and fauna, all
## blended by RegionDesign.biome_weights with organic noise, so a border runs ragged and clumpy over tens of metres.
##
## Data: data/themes/fantasy/lands/biome_looks.json (colours) + data/biomes/<id>.json (ambience, fauna, weather).
## Runtime:
##   start(design)  makes the palette (one row per biome slot of the design, plus Belorgard's own colours as the last
##                  row) and starts the ground map on worker threads: one RGBA8 texel per `map_cell_m` over the open
##                  pages, R = biome slot a, G = slot b, B = how far toward b (clumped), A = Belorgard's weight (1 at
##                  its border, so the region meets Belorgard in Belorgard's own colours).
##   wait()         joins the worker group (the pager calls it before the first page is drawn).
##   page_material(base) / water_material(base)   duplicates with the region path of voxel_terrain.gdshader /
##                  voxel_water.gdshader turned on. Belorgard keeps the base materials, whose path stays off.
## Viewer queries (pure, any position, any number of viewers): biome_at, weights_at, atmosphere_at, weather_odds_at,
## ambience_at, fauna_at, tint_snapshot, viewer_key. Every noise is a hash of position and seed (no RNG state).

const LOOKS_REL := "lands/biome_looks.json"   # under the active theme (ThemeData)
const M := preload("res://world/grammar/voxel_terrain_mesher.gd")
const F := preload("res://world/grammar/voxel_terrain_field.gd")
const HomeLand := preload("res://world/region/home_land.gd")
const VLB := preload("res://scenes/valley/valley_landscape_builder.gd")

## Palette columns (one row per biome slot; the last row is Belorgard's default tables).
const C_PATCH := 88                   # + mat * 2 (+1): light and dark mottle patch shades (alpha 0 = none)
const C_STRATA := 132                 # 8 rock-face colours
const C_EARTH := 140                  # 3 earth riser colours
const C_WATER := 143                  # shallow, deep
const C_SNOW := 145
const C_PARAM_A := 146                # snow line y, snow soft m, strata band m, strata mode (0 hash, 1 layers)
const C_PARAM_B := 147                # mottle scale m, mottle contrast, strata count, has snow
const C_REF := 148                    # default strata mean, earth mean, meadow lip (refs for risers)
const C_SKIN := 151                   # how much of the ground's tint is turf's, wind ripples, dried cracks, ice
const C_BEDS := 152                   # how the rock's beds lie: tilt (rise over run), warp m, uneven 0..0.75, share with a dirt line
const C_SNOW_HOW := 153               # least and most of the ground snow covers, under and over its line; wet hollows; rock scars in the turf
const C_DIRT_LINE := 154              # (alpha: how far open ground takes the colour of the bed under it)
const C_WEATHER := 155                # what the weather has laid on the land now (WeLandSnow): snow 0..1, wet 0..1, river 0..1, told (0: nothing is)
const PAL_W := 156
const MAX_SLOTS := 32

## Look class name (data) -> material ids it colours.
const CLASS_MATS := {"meadow": [F.Mat.MEADOW], "lush": [F.Mat.LUSH], "dry": [F.Mat.DRY], "verge": [F.Mat.VERGE],
	"forest": [F.Mat.FOREST], "moss": [F.Mat.MOSS], "dirt": [F.Mat.DIRT], "rut": [F.Mat.RUT], "soil": [F.Mat.SOIL],
	"mud": [F.Mat.MUD], "stubble": [F.Mat.STUBBLE], "sand": [F.Mat.SAND], "gravel": [F.Mat.GRAVEL], "silt": [F.Mat.SILT],
	"rock": [F.Mat.ROCK], "scree": [F.Mat.SCREE], "wet": [F.Mat.WET]}

var design: RegionDesign = null
var looks := {}                        # the data file
var slot_ids: Array = []               # biome id per slot (= design.biome_ids)
var has_look := PackedByteArray()      # 1 where the slot's biome has its own entry in the data
var registry := {}                     # biome id -> its registry dictionary (ambience, fauna, weather)
var seed_val := 1
var pal: Image = null                  # PAL_W x (slots + 1), RGBAH, linear
var map: Image = null                  # RGBA8
var map_origin := Vector2.ZERO
var map_cell := 4.0
var map_n := 0
var map_ms := 0.0                      # worker build time of the map (wall clock)
var _map_bytes := PackedByteArray()
var _grp := -1
var _t0 := 0
var _pal_tex: ImageTexture = null
var _dressed: Array[WeakRef] = []      # the materials dress_plants has dressed: told when the first snow falls
var weather := {}                      # slot -> what C_WEATHER holds (main thread; no worker reads it)


## Whether snow lies on any land now: where there is none, plants and roofs need not ask.
func _snow_about() -> bool:
	for s in slot_ids.size() + 1:
		var now := _pc(s, C_WEATHER)
		if _pc(s, C_PARAM_B).a > 0.5 or (now.a > 0.5 and now.r > 0.04):
			return true
	return false


## Cloud WE (WeLandSnow): what lies on the lands now, {slot: Color(snow, wet, river, 1)}. One small texture is sent once, and every
## material that has the looks reads it: lk_pal(slot, 155). Belorgard's default row takes the home land's (`home` slot; -1: it is told by
## itself, as slot slot_ids.size(), where the home land is none of the lands about).
func set_weather(rows: Dictionary, home := -1) -> void:
	if pal == null or pal.get_width() <= C_WEATHER:
		return
	for s: int in rows:
		weather[s] = rows[s]
		pal.set_pixel(C_WEATHER, s, rows[s])
		if not _pal_f.is_empty():
			_pal_f[s * PAL_W + C_WEATHER] = rows[s]      # in place: the mirror has its own copy of the palette
		if s == home:
			pal.set_pixel(C_WEATHER, pal.get_height() - 1, rows[s])
			if not _pal_f.is_empty():
				_pal_f[(pal.get_height() - 1) * PAL_W + C_WEATHER] = rows[s]
			if is_instance_valid(home_twin):
				home_twin.set_weather({0: rows[s]}, 0)
	snow_from = _snow_from
	for w: Color in weather.values():
		if w.a > 0.5 and w.r > 0.04:
			snow_from = -INF               # snow may lie anywhere: ask the place
	if _pal_tex != null:
		_pal_tex.update(pal)
	if _pal_f.is_empty():
		return
	var base := base_snowed()
	for w3: WeakRef in _based:
		var bm := w3.get_ref() as ShaderMaterial
		if bm != null and bm.get_shader_parameter(&"region_look") != base:
			bm.set_shader_parameter(&"region_look", base)
	var about := _snow_about()
	for w2: WeakRef in _dressed:
		var m := w2.get_ref() as ShaderMaterial
		if m != null and m.get_shader_parameter(&"snowy") != about:
			m.set_shader_parameter(&"snowy", about)
var _map_tex: ImageTexture = null
var home_twin: RegionBiomeLook = null  # what Belorgard's own ground is drawn with where it wears another land (VoxelOverworld.home_look): told the same weather
var _based: Array[WeakRef] = []        # Belorgard's own materials in its own climate (dress_base)
var blend := {}
var _snow_from := INF                    # ... by the lands' own lines alone, whatever the weather
var snow_from := INF                     # no snow lies on the ground lower than this (m), whichever the biome
var _pal_f := PackedColorArray()       # the palette as colours, read by the CPU mirror
var wear := {}                         # what else follows it (HomeLand.wear): hedge, graze, leaf, peaks_y, haze, winter
var worn := ""                         # the land Belorgard's basin wears (HomeLand): "" its own temperate meadow
var climate_c := 9.0                   # the world's mean temperature: in a frozen one snow lies down to the valley floor
const FROZEN_C := -8.0                 # colder than this the snowline comes down,
const SNOW_DROP_M := 25.0              # so far for each degree


static func load_looks() -> Dictionary:
	var raw: Variant = ThemeData.load_json(LOOKS_REL)
	return raw if raw is Dictionary else {}


## Prepares the palette and starts the ground map on worker threads (low priority). Pure of the design and seed.
## `remap` (pictures only): draw a slot's biome with another biome's look, e.g. a coast biome on inland ground.
func start(p_design: RegionDesign, wait_now := false, remap := {}) -> void:
	design = p_design
	seed_val = design.seed_val
	looks = preload("res://world/region/land_rows.gd").whole(load_looks(), p_design.biome_ids, "the colours of its ground")
	blend = looks.get("blend", {})
	worn = design.home_land
	wear = HomeLand.wear(worn)
	climate_c = float((design.plan.get("knobs", {}) as Dictionary).get("climate_c", 9.0))
	slot_ids = []
	for id: Variant in design.biome_ids:
		slot_ids.append(String(remap.get(String(id), String(id))))
	if slot_ids.size() > MAX_SLOTS:
		slot_ids.resize(MAX_SLOTS)
	_load_registry()
	_build_palette()
	_find_tilled()
	var ext := design.extent()
	map_cell = float(blend.get("map_cell_m", 4.0))
	map_n = int(ceil(ext.size.x / map_cell))
	map_origin = ext.position
	_ready_kernel()
	_map_bytes = PackedByteArray()
	_map_bytes.resize(map_n * map_n * 4)      # whole from the first moment: the ice on the water asks for a texel before the map is made
	_strips = []
	if _kern != null:
		_strips.resize((map_n + BLOCK - 1) / BLOCK)
	_t0 = Time.get_ticks_usec()
	_grp = WorkerThreadPool.add_group_task(_map_rows, (map_n + BLOCK - 1) / BLOCK, workers, false, "region biome look map")
	if wait_now:
		wait()


## The look of one land alone, for Belorgard's own ground in another climate than the one it was made in (HomeLand): the whole map
## is that land, and needs no country round it. The last row is still Belorgard's tables, which the baked colours are read against.
static func of_home(land: String, p_climate_c: float, p_seed: int) -> RegionBiomeLook:
	var l := RegionBiomeLook.new()
	l.seed_val = p_seed
	l.looks = load_looks()
	l.blend = l.looks.get("blend", {})
	l.worn = land
	l.wear = HomeLand.wear(land)
	l.climate_c = p_climate_c
	l.slot_ids = [land]
	l._load_registry()
	l._build_palette()
	l.map_cell = 4096.0
	l.map_n = 1
	l.map_origin = Vector2(-2048.0, -2048.0)
	l._map_bytes = PackedByteArray([0, 0, 0, 0])
	l.map = Image.create_from_data(1, 1, false, Image.FORMAT_RGBA8, l._map_bytes)
	return l


func wait() -> void:
	if _grp < 0:
		return
	WorkerThreadPool.wait_for_group_task_completion(_grp)
	_grp = -1
	if not _strips.is_empty():
		var whole := PackedByteArray()
		for st: PackedByteArray in _strips:
			whole.append_array(st)
		_map_bytes = whole
		_strips = []
	map_ms = (Time.get_ticks_usec() - _t0) / 1000.0
	map = Image.create_from_data(map_n, map_n, false, Image.FORMAT_RGBA8, _map_bytes)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _grp >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_grp)   # never leave the map's workers behind
		_grp = -1


func map_bytes() -> PackedByteArray:
	return _map_bytes


# ------------------------------------------------------------------ data

func _load_registry() -> void:
	registry = {}
	has_look.resize(slot_ids.size())
	var bl: Dictionary = looks.get("biomes", {})
	for k in slot_ids.size():
		var id := String(slot_ids[k])
		has_look[k] = 1 if bl.has(id) else 0
		var raw: Variant = DataRoot.load_json(DataRoot.biomes_dir().path_join(id + ".json"))
		registry[id] = raw if raw is Dictionary else {}


static func _lin(hex: String, gain: float) -> Color:
	var c := Color(hex).srgb_to_linear()
	return Color(c.r * gain, c.g * gain, c.b * gain, 1.0)


func _build_palette() -> void:
	M.ensure_tables()
	var rows := slot_ids.size() + 1
	pal = Image.create_empty(PAL_W, rows, false, Image.FORMAT_RGBAH)
	var def_row := rows - 1
	# Belorgard's tables: the default row, and the fallback of any class or biome the data does not give.
	for ms in 88:
		pal.set_pixel(ms, def_row, M._top[ms])
	for cls: String in SNOW_ON + ["soil", "stubble"]:      # what a hard winter covers at home in its own climate, plough and stubble too
		for m: int in CLASS_MATS.get(cls, []):
			for sh in 4:
				var own: Color = M._top[m * 4 + sh]
				pal.set_pixel(m * 4 + sh, def_row, Color(own.r, own.g, own.b, 2.0))
	var plain: Dictionary = looks.get("home_snow", {})
	var white := String(plain.get("hex", "#eef0f4"))
	pal.set_pixel(C_SNOW, def_row, _lin(white, M.TONE))
	pal.set_pixel(C_SNOW_HOW, def_row, Color(float(plain.get("least", 0.0)), float(plain.get("most", 1.0)), 0.0, 0.0))
	var smean := Color(0, 0, 0)
	for c: Color in M._strata:
		smean += c
	smean /= float(M._strata.size())
	var emean := Color(0, 0, 0)
	for c: Color in M._earth:
		emean += c
	emean /= float(M._earth.size())
	for r in rows:
		pal.set_pixel(C_REF, r, Color(smean.r, smean.g, smean.b, 1.0))
		pal.set_pixel(C_REF + 1, r, Color(emean.r, emean.g, emean.b, 1.0))
		var lip: Color = M._top[F.Mat.MEADOW * 4] * 0.74
		pal.set_pixel(C_REF + 2, r, Color(lip.r, lip.g, lip.b, 1.0))
		pal.set_pixel(C_SKIN, r, Color(Color.RED, 0.0))
	for k in 8:
		pal.set_pixel(C_STRATA + k, def_row, M._strata[k % M._strata.size()])
	for k in 3:
		pal.set_pixel(C_EARTH + k, def_row, M._earth[k])
	pal.set_pixel(C_PARAM_B, def_row, Color(9.0, 0.0, float(M._strata.size()), 0.0))
	pal.set_pixel(C_PARAM_A, def_row, Color(9999.0, 1.0, 0.5, 0.0))
	var bl: Dictionary = looks.get("biomes", {})
	var tone := M.TONE
	for s in slot_ids.size():
		var id := String(slot_ids[s])
		var e: Dictionary = bl.get(id, {})
		for ms in 88:
			pal.set_pixel(ms, s, M._top[ms])
		for k in 8:
			pal.set_pixel(C_STRATA + k, s, M._strata[k % M._strata.size()])
		for k in 3:
			pal.set_pixel(C_EARTH + k, s, M._earth[k])
		var g: Dictionary = e.get("ground", {})
		var snow: Dictionary = e.get("snow", {})
		var snow_on: Array = snow.get("on", SNOW_ON)      # a land without a line of its own: what a hard winter covers
		if worn != "" and id == worn:
			snow_on = snow_on + ["soil", "stubble"]      # the basin is farmed: snow lies on its ploughland as on the meadow beside it
		for cls: String in CLASS_MATS:
			if not g.has(cls):
				continue
			var hx: Array = g[cls]
			for m: int in CLASS_MATS[cls]:
				for sh in 4:
					var c := _lin(String(hx[mini(sh, hx.size() - 1)]), tone)
					c.a = 2.0 if snow_on.has(cls) else 1.0
					pal.set_pixel(m * 4 + sh, s, c)
				if hx.size() > 4:
					pal.set_pixel(C_PATCH + m * 2, s, _lin(String(hx[4]), tone))
				if hx.size() > 5:
					pal.set_pixel(C_PATCH + m * 2 + 1, s, _lin(String(hx[5]), tone))
		# Fallen leaves lie in drifts (GroundCarpet), they are not painted: of the woods' floor only so much of its colour is left over the
		# turf's, in a country that has the drifts.
		var left := float(e.get("leaf_floor", 1.0)) if is_instance_valid(design) and design.country_rev >= RegionSwitch.QUARTERED else 1.0
		if left < 1.0:
			for sh3 in 4:
				var floor_c := pal.get_pixel(F.Mat.FOREST * 4 + sh3, s)
				var turf := pal.get_pixel(F.Mat.MEADOW * 4 + sh3, s) * 0.88
				pal.set_pixel(F.Mat.FOREST * 4 + sh3, s, Color(lerpf(turf.r, floor_c.r, left), lerpf(turf.g, floor_c.g, left), lerpf(turf.b, floor_c.b, left), floor_c.a))
			var turf2 := pal.get_pixel(F.Mat.MEADOW * 4 + 1, s) * 0.88
			for pc: int in [C_PATCH + F.Mat.FOREST * 2, C_PATCH + F.Mat.FOREST * 2 + 1, C_PATCH + F.Mat.MEADOW * 2]:
				var patch := pal.get_pixel(pc, s)
				pal.set_pixel(pc, s, Color(lerpf(turf2.r, patch.r, left), lerpf(turf2.g, patch.g, left), lerpf(turf2.b, patch.b, left), patch.a))
		var graze := float(wear.get("graze", 0.0)) if id == worn else 0.0
		if graze > 0.0:                    # no lawn in a dry land: the paddock is its own grass, cropped short
			for sh2 in 4:
				var lush := pal.get_pixel(F.Mat.LUSH * 4 + sh2, s)
				var own := pal.get_pixel(F.Mat.MEADOW * 4 + sh2, s) * 0.94
				pal.set_pixel(F.Mat.LUSH * 4 + sh2, s, Color(lerpf(lush.r, own.r, graze), lerpf(lush.g, own.g, graze), lerpf(lush.b, own.b, graze), lush.a))
		var st: Dictionary = e.get("strata", {})
		var sh_hex: Array = st.get("hex", [])
		for k in mini(sh_hex.size(), 8):
			pal.set_pixel(C_STRATA + k, s, _lin(String(sh_hex[k]), 0.8))
		var ea: Array = st.get("earth", [])
		for k in mini(ea.size(), 3):
			pal.set_pixel(C_EARTH + k, s, _lin(String(ea[k]), 0.8))
		var wt: Dictionary = e.get("water", {})
		var wsrc: Dictionary = registry.get(id, {}).get("water", {})
		var sh_c := Color(String(wt.get("shallow", wsrc.get("tint", "#3e6a6e")))).srgb_to_linear()
		var dp_c := Color(String(wt.get("deep", "#16343a"))).srgb_to_linear()
		pal.set_pixel(C_WATER, s, Color(sh_c.r, sh_c.g, sh_c.b, 1.0))
		pal.set_pixel(C_WATER + 1, s, Color(dp_c.r, dp_c.g, dp_c.b, float(wsrc.get("clarity", 0.7))))
		var sn: Array = snow.get("hex", [white])
		pal.set_pixel(C_SNOW, s, _lin(String(sn[0]), tone))
		var sk: Dictionary = e.get("skin", {})
		var fall := snow_of(snow, worn != "" and id == worn, climate_c, bool(wear.get("winter", false)))
		pal.set_pixel(C_SNOW_HOW, s, Color(fall[2] if not snow.is_empty() else 0.0, fall[3] if not snow.is_empty() else 1.0, float(sk.get("wet", 0.0)), float(sk.get("scars", 0.0))))
		pal.set_pixel(C_SKIN, s, Color(float(sk.get("grass", 1.0)), float(sk.get("ripples", 0.0)), float(sk.get("cracks", 0.0)), float(sk.get("ice", 0.0))))
		var layered := String(st.get("mode", "hash")) == "layers"
		pal.set_pixel(C_BEDS, s, Color(float(st.get("tilt", 0.07 if layered else 0.03)), float(st.get("warp_m", 2.2 if layered else 0.8)),
			clampf(float(st.get("uneven", 0.65)), 0.0, 0.75), float(st.get("dirt", 0.0))))
		var dl: Color = _lin(String(st["dirt_hex"]), 0.8) if st.has("dirt_hex") else M._strata[0]
		dl.a = float(sk.get("beds_show", 0.0))
		pal.set_pixel(C_DIRT_LINE, s, dl)
		var mo: Dictionary = e.get("mottle", {})
		pal.set_pixel(C_PARAM_A, s, Color(fall[0] if not snow.is_empty() else 9999.0, fall[1],
			float(st.get("band_m", 0.5)), 1.0 if String(st.get("mode", "hash")) == "layers" else 0.0))
		pal.set_pixel(C_PARAM_B, s, Color(float(mo.get("scale_m", 9.0)), float(mo.get("contrast", 0.0)),
			float(maxi(sh_hex.size(), 1) if not sh_hex.is_empty() else M._strata.size()), (2.0 if id == worn and bool(wear.get("winter", false)) else 1.0) if not snow.is_empty() else 0.0))
		snow_from = minf(snow_from, lowest_snow(fall)) if s > 0 else lowest_snow(fall)
	_snow_from = snow_from
	_pal_f = PackedColorArray()
	_pal_f.resize(PAL_W * rows)
	for r in rows:
		for c in PAL_W:
			_pal_f[r * PAL_W + c] = pal.get_pixel(c, r)


# ------------------------------------------------------------------ the map (worker rows)

## Belorgard's weight at a point: 1 inside its square and for `belorgard_hold_m` past it, fading out over
## `belorgard_fade_m` along a ragged front.
func belorgard_weight(x: float, z: float) -> float:
	if worn != "":
		return 0.0                         # the basin wears a land of this world itself: nothing to blend from
	var d := maxf(absf(x), absf(z)) - RegionDesign.HALF_B
	var hold := float(blend.get("belorgard_hold_m", 6.0))
	var fade := float(blend.get("belorgard_fade_m", 120.0))
	var rag := float(blend.get("belorgard_ragged_m", 40.0))
	var n := VLB._vnoise(x / 30.0 + 3.0, z / 30.0 - 9.0, seed_val + 7101) * 0.7 + VLB._vnoise(x / 9.0, z / 9.0, seed_val + 7103) * 0.3
	var u := (d - hold - rag * 0.5 + (n - 0.5) * rag) / fade
	if d <= hold:
		return 1.0
	return 1.0 - smoothstep(0.0, 1.0, clampf(u, 0.0, 1.0))


## 1 on Belorgard's own ground, 0 from 160 m past its edge: the open farmland that a land's own mist and thin snow are not made for.
const OPEN_FOG := 0.0009
const WORN_SNOW := 0.7
const WHITE_SNOW := 1.2                # no drift thin enough to show the ground, under trees either

func belorgard_ground(x: float, z: float) -> float:
	return 1.0 - smoothstep(0.0, 160.0, maxf(absf(x), absf(z)) - RegionDesign.HALF_B)


## The ground map's texel for a world point: [slot a, slot b, t toward b (0..1), Belorgard weight].
func texel_at(x: float, z: float) -> Array:
	var wm := float(blend.get("warp_m", 22.0))
	var wl := float(blend.get("warp_wavelength_m", 70.0))
	var wx := x + (VLB._vnoise(x / wl + 11.0, z / wl - 5.0, seed_val + 7001) - 0.5) * 2.0 * wm \
		+ (VLB._vnoise(x / (wl * 0.33), z / (wl * 0.33), seed_val + 7003) - 0.5) * wm * 0.6
	var wz := z + (VLB._vnoise(x / wl - 23.0, z / wl + 7.0, seed_val + 7005) - 0.5) * 2.0 * wm \
		+ (VLB._vnoise(x / (wl * 0.33) + 4.0, z / (wl * 0.33) - 2.0, seed_val + 7007) - 0.5) * wm * 0.6
	var w := design.biome_weights(wx, wz)
	# Near a border, a wider blend: the lattice's own ramp is often only some 20 m, so the weights there are the mean
	# of a cross of samples `blur_m` out (away from borders one sample is the same answer).
	var top := 0.0
	for v in w:
		top = maxf(top, v)
	var br := float(blend.get("blur_m", 18.0))
	if top < 0.999 and br > 0.0:
		for k in w.size():
			w[k] *= 2.0
		for o: Vector2 in [Vector2(br, 0.0), Vector2(-br, 0.0), Vector2(0.0, br), Vector2(0.0, -br), Vector2(br, br) * 0.6, Vector2(-br, -br) * 0.6]:
			var w2 := design.biome_weights(wx + o.x, wz + o.y)
			for k in w.size():
				w[k] += w2[k]
	var a := 0
	var b := 0
	var wa := -1.0
	var wb := -1.0
	for k in mini(w.size(), slot_ids.size()):
		var v := w[k]
		if v > wa:
			wb = wa
			b = a
			wa = v
			a = k
		elif v > wb:
			wb = v
			b = k
	if wb <= 0.0:
		b = a
		wb = 0.0
	var t := wb / maxf(wa + wb, 0.000001)              # 0..0.5
	# Clumps: patches of one biome's ground reaching into the other's, some `clump_wavelength_m` across.
	var cl := float(blend.get("clump_wavelength_m", 26.0))
	var cn := VLB._vnoise(x / cl + 1.7, z / cl - 3.1, seed_val + 7011) * 0.75 + VLB._vnoise(x / (cl * 0.3), z / (cl * 0.3), seed_val + 7013) * 0.25
	# (A clump leans to one land of the two, whichever leads there: leaning to the lesser one, it changed sides where the two
	# are even, and the ground jumped by twice the clump in one step along the middle of every border.)
	var bump := minf(1.0, t * 4.0) * (1.0 if a < b else -1.0)
	var tt := clampf(0.5 + (t - 0.5) * float(blend.get("sharpen", 1.35)) + (cn - 0.5) * float(blend.get("clump_gain", 0.85)) * bump, 0.0, 1.0)
	if b == a:
		tt = 0.0
	var hold := 0.0                            # how far the ground is a village's: the most of any of its quarters
	var own := -1
	var wander := INF
	for home: Array in tilled:
		var far := Vector2(x, z).distance_to(home[0]) - float(home[1])
		if far >= till_fade + TILLED_RAGGED_M:
			continue
		if wander == INF:                      # (the line wanders: it is no ring)
			wander = ((cn - 0.5) * till_clump + VLB._vnoise(x / till_bend + 5.0, z / till_bend - 8.0, seed_val + 7015) - 0.5) * TILLED_RAGGED_M
		var k := 1.0 - smoothstep(0.0, till_fade, far + wander)
		if k > hold:
			hold = k
			own = int(home[2])
	# The village's share is the larger of what its land has there anyway and what its fields hold, never the two on top of each
	# other: where a border runs through the fields' edge it stays as soft as the softer line of the two.
	if own >= 0:
		if a == own:
			tt = minf(tt, 1.0 - hold)
		elif b == own:
			tt = maxf(tt, hold)
		else:                                  # (a texel holds two lands: the lesser of the two gives way)
			a = a if tt < 0.5 else b
			b = own
			tt = hold
	return [a, b, tt, belorgard_weight(x, z)]


## Where a village of quarters lives and ploughs the ground is its own land's, though another land's edge runs through its fields: no corn
## grows out of the cracked floor of the land beside it. Each: middle, radius, slot. A country without quarters has none.
const TILLED_FADE_M := 96.0             # over so much the next land begins: where a border runs close by, the two lines together stay a soft one
const TILLED_RAGGED_M := 40.0
## From number 5 on the line wanders in longer bends and is softer: with clumps in it its slope added up with theirs, and the ground beside a
## village's fields turned to the next land's within 12 m. [fade, bend, share of the clumps]
const TILLED_SOFT: Array[float] = [170.0, 180.0, 0.1]
var till_fade := TILLED_FADE_M
var till_bend := 90.0
var till_clump := 0.5
static var planted_hard := false       # tests: the edge as it was
var tilled: Array = []

func _find_tilled() -> void:
	tilled = []
	var soft := design.country_rev >= RegionSwitch.TOWNED and not planted_hard
	till_fade = TILLED_SOFT[0] if soft else TILLED_FADE_M
	till_bend = TILLED_SOFT[1] if soft else 90.0
	till_clump = TILLED_SOFT[2] if soft else 0.5
	for rec: Dictionary in design.settlement_recs:
		var slot := slot_ids.find(String(rec.get("biome", "")))
		if slot < 0:
			continue
		for q: Dictionary in rec.get("quarters", []):
			var c := SettlementCity.poly_mid(q["poly"])
			var r := 0.0
			for p: Vector2 in q["edge"]:
				r = maxf(r, p.distance_to(c))
			tilled.append([c, r, slot])


const BLOCK := 8                       # texels a side: the map is made by squares of so many
static var script_only := false         # tests: the map by texel_at itself, which the kernel's look_rows answers for to the byte
static var workers := -1                # tests: how many make it at most
var _kern: Object = null
var _strips: Array = []                 # the rows each worker made, until all are there
var _look_k := PackedFloat64Array()     # RegionDesignKernel's LK_*, in its order
var _homes_k := PackedFloat64Array()

func _ready_kernel() -> void:
	_kern = null
	if script_only or design.native == null or not design.native.has_method(&"look_rows"):
		return
	_look_k = PackedFloat64Array([seed_val, map_origin.x, map_origin.y, map_cell, float(blend.get("warp_m", 22.0)), float(blend.get("warp_wavelength_m", 70.0)),
		float(blend.get("blur_m", 18.0)), float(blend.get("clump_wavelength_m", 26.0)), float(blend.get("sharpen", 1.35)), float(blend.get("clump_gain", 0.85)),
		float(blend.get("belorgard_hold_m", 6.0)), float(blend.get("belorgard_fade_m", 120.0)), float(blend.get("belorgard_ragged_m", 40.0)), 0.0 if worn == "" else 1.0,
		maxi(design.biome_ids.find(String(design.plan["basin"]["biome"])), 0), slot_ids.size(), till_fade, TILLED_RAGGED_M, till_bend, till_clump])
	_homes_k = PackedFloat64Array()
	for home: Array in tilled:
		_homes_k.append_array([(home[0] as Vector2).x, (home[0] as Vector2).y, float(home[1]), float(home[2])])
	_kern = design.native


## A strip of BLOCK rows. A square well inside one land is that land and no other, whatever way the warps and the blur lead its
## samples (`_one_land`): it is written down at once. That is most of a country, and the answer is texel_at's to the byte.
func _map_rows(strip: int) -> void:
	var j0 := strip * BLOCK
	var j1 := mini(j0 + BLOCK, map_n)
	if _kern != null:
		var ones := PackedInt32Array()
		for bk in range(0, map_n, BLOCK):
			var rk := Rect2(map_origin + Vector2(bk, j0) * map_cell, Vector2(mini(BLOCK, map_n - bk), j1 - j0) * map_cell)
			var ok := _one_land(rk)
			ones.append(ok if ok >= 0 and _tilled_as(rk, ok) else -1)
		_strips[strip] = _kern.call(&"look_rows", _look_k, _homes_k, ones, BLOCK, map_n, j0, j1)
		return
	for bi in range(0, map_n, BLOCK):
		var i1 := mini(bi + BLOCK, map_n)
		var r := Rect2(map_origin + Vector2(bi, j0) * map_cell, Vector2(i1 - bi, j1 - j0) * map_cell)
		var one := _one_land(r)
		if one >= 0 and not _tilled_as(r, one):
			one = -1
		if one >= 0 and _far_from_belorgard(r):
			for j in range(j0, j1):
				var o0 := (j * map_n + bi) * 4
				for i in range(bi, i1):
					_map_bytes[o0] = one
					_map_bytes[o0 + 1] = one
					o0 += 4                        # the other two are 0 there, as the array was made
			continue
		for j in range(j0, j1):
			var z := map_origin.y + (float(j) + 0.5) * map_cell
			var o := (j * map_n + bi) * 4
			for i in range(bi, i1):
				var x := map_origin.x + (float(i) + 0.5) * map_cell
				if one >= 0:
					_map_bytes[o] = one
					_map_bytes[o + 1] = one
					_map_bytes[o + 2] = 0
					_map_bytes[o + 3] = int(round(belorgard_weight(x, z) * 255.0))
				else:
					var tx := texel_at(x, z)
					_map_bytes[o] = int(tx[0])
					_map_bytes[o + 1] = int(tx[1])
					_map_bytes[o + 2] = int(round(float(tx[2]) * 255.0))
					_map_bytes[o + 3] = int(round(float(tx[3]) * 255.0))
				o += 4


## Whether every village about `r` has the ground of land `one` too: there is nothing to blend there.
func _tilled_as(r: Rect2, one: int) -> bool:
	for home: Array in tilled:
		if int(home[2]) != one and r.grow(float(home[1]) + till_fade + TILLED_RAGGED_M).has_point(home[0]):
			return false
	return true


## Whether belorgard_weight is 0 all over `r`, however ragged its edge.
func _far_from_belorgard(r: Rect2) -> bool:
	var dx := maxf(maxf(r.position.x, -r.end.x), 0.0)
	var dz := maxf(maxf(r.position.y, -r.end.y), 0.0)
	return worn != "" or maxf(dx, dz) - RegionDesign.HALF_B >= float(blend.get("belorgard_hold_m", 6.0)) + float(blend.get("belorgard_ragged_m", 40.0)) + float(blend.get("belorgard_fade_m", 120.0)) + 1.0


## The one land every sample of texel_at can meet in `r`, or -1 where there may be two. The samples wander: by texel_at's own warp, and
## by RegionDesign.biome_weights' (36 m wide, and more by 0.9 a metre past the bounds); the lattice's next nodes lie a cell beyond.
func _one_land(r: Rect2) -> int:
	var wm := float(blend.get("warp_m", 22.0))
	var far := maxf(maxf(absf(r.position.x), absf(r.end.x)), maxf(absf(r.position.y), absf(r.end.y)))
	var near_x := 0.0 if r.position.x <= 0.0 and r.end.x >= 0.0 else minf(absf(r.position.x), absf(r.end.x))
	var near_z := 0.0 if r.position.y <= 0.0 and r.end.y >= 0.0 else minf(absf(r.position.y), absf(r.end.y))
	var own := wm * 1.3 + 1.0
	if maxf(near_x, near_z) <= RegionDesign.HALF_B + own:
		return -1                          # Belorgard's square, which answers for itself
	var m := own + 18.0 + maxf(far + own - design.half, 0.0) * 0.45 + 1.0
	var n := design._bn
	var c := design._bcell
	var k := design._bk
	var bio := design._bio
	var i0 := clampi(int(floor((r.position.x - m - design._borg) / c)), 0, n - 1)
	var i1 := clampi(int(floor((r.end.x + m - design._borg) / c)) + 1, 0, n - 1)
	var j0 := clampi(int(floor((r.position.y - m - design._borg) / c)), 0, n - 1)
	var j1 := clampi(int(floor((r.end.y + m - design._borg) / c)) + 1, 0, n - 1)
	i0 = mini(i0, n - 2)
	j0 = mini(j0, n - 2)
	var one := -1
	var first := (j0 * n + i0) * k
	for b in k:
		if bio[first + b] == 255:
			one = b
	if one < 0 or one >= slot_ids.size():
		return -1
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			if bio[(j * n + i) * k + one] != 255:
				return -1
	return one


# ------------------------------------------------------------------ materials

func _textures() -> void:
	if _pal_tex == null:
		_pal_tex = ImageTexture.create_from_image(pal)
	if _map_tex == null:
		var lt := Time.get_ticks_usec()
		wait()
		LoadTrace.add("region.look_map", lt)      # what the loading screen still waited for
		_map_tex = ImageTexture.create_from_image(map)


func _set_common(m: ShaderMaterial) -> void:
	_textures()
	m.set_shader_parameter(&"region_look", true)
	m.set_shader_parameter(&"look_map", _map_tex)
	m.set_shader_parameter(&"look_pal", _pal_tex)
	m.set_shader_parameter(&"look_rect", Vector4(map_origin.x, map_origin.y, map_cell, float(map_n)))
	m.set_shader_parameter(&"look_def_row", slot_ids.size())
	m.set_shader_parameter(&"look_dither", float(blend.get("shader_dither", 0.55)))
	m.set_shader_parameter(&"look_grain", float(blend.get("shader_grain_m", 1.5)))
	m.set_shader_parameter(&"look_base_row", slot_ids.size() if worn == "" else -1)
	if not is_instance_valid(design):      # one land and no map: the shader reads its row at once
		m.set_shader_parameter(&"look_home_row", 0)
		m.set_shader_parameter(&"look_home_only", true)


## Belorgard's own ground or water material in its own climate: it is drawn as ever, and by the looks only while snow lies there.
func dress_base(m: ShaderMaterial) -> void:
	_set_common(m)
	m.set_shader_parameter(&"look_home_row", -1)
	m.set_shader_parameter(&"look_home_only", true)
	m.set_shader_parameter(&"region_look", base_snowed())
	_based.append(weakref(m))


## Whether snow lies in Belorgard now, in its own climate.
func base_snowed() -> bool:
	var now := _pc(slot_ids.size(), C_WEATHER)
	return worn == "" and now.a > 0.5 and now.r > 0.04


## The region pages' ground material: `base` (the overworld's terrain material) duplicated, its look path on.
func page_material(base: ShaderMaterial) -> ShaderMaterial:
	var m: ShaderMaterial = base.duplicate()
	_set_common(m)
	return m


## The region's water material with each biome's water tint (the look path of voxel_water.gdshader).
func water_material(base: ShaderMaterial) -> ShaderMaterial:
	var m: ShaderMaterial = base.duplicate()
	_set_common(m)
	return m


## Gives another material the country's colours (the view from under the water).
func dress_water(m: ShaderMaterial) -> void:
	_set_common(m)


## The plants' material: the snow that lies at a tree's foot lies on its boughs too (nature_tree.gdshader `snow_here`).
func dress_plants(m: ShaderMaterial) -> void:
	_set_common(m)
	m.set_shader_parameter(&"snowy", _snow_about())
	_dressed.append(weakref(m))
	var leaf: Array = wear.get("leaf", [])
	if leaf.size() == 4:
		m.set_shader_parameter(&"leaf_hue", Vector4(float(leaf[0]), float(leaf[1]), float(leaf[2]), float(leaf[3])))


# ------------------------------------------------------------------ CPU mirror (pictures, tests, far ground)

func _pc(row: int, col: int) -> Color:
	return _pal_f[row * PAL_W + col]


func _texel(i: int, j: int) -> Array:
	i = clampi(i, 0, map_n - 1)
	j = clampi(j, 0, map_n - 1)
	var o := (j * map_n + i) * 4
	return [_map_bytes[o], _map_bytes[o + 1], float(_map_bytes[o + 2]) / 255.0, float(_map_bytes[o + 3]) / 255.0]


## Slot `s`'s target colour for a top cell of `ms` (material * 4 + shade) at a point: the shade, its mottle patch,
## its mottle brightness and snow. Mirrors look_slot_top in region_look.gdshaderinc.
func _slot_top(s: int, ms: int, x: float, y: float, z: float, mottle := true) -> Color:
	var c := _pc(s, ms)
	var pb := _pc(s, C_PARAM_B)
	var m2 := mottle_at(x, z, pb.r) if mottle else 0.5
	var mat := ms / 4
	var pa0 := _pc(s, C_PARAM_A)
	if pa0.a > 0.5 and (mat == F.Mat.ROCK or mat == F.Mat.SCREE):
		# Layered rock (badlands, desert, ash): bare tops take the band of their height, at the shade's tone.
		var cnt := maxi(int(pb.b + 0.5), 1)
		var st := _bed_at(s, x, y, z, pa0.b, cnt)
		var tone := _pc(s, ms).get_luminance() / maxf(_pc(s, mat * 4).get_luminance(), 0.0001)
		c = Color(st.r * tone / 0.8 * M.TONE, st.g * tone / 0.8 * M.TONE, st.b * tone / 0.8 * M.TONE, c.a)
	var p := _pc(s, C_PATCH + mat * 2)
	if p.a > 0.5:
		c = c.lerp(Color(p.r, p.g, p.b, c.a), smoothstep(0.62, 0.86, m2) * 0.45)
	var p2 := _pc(s, C_PATCH + mat * 2 + 1)
	if p2.a > 0.5:
		c = c.lerp(Color(p2.r, p2.g, p2.b, c.a), smoothstep(0.38, 0.14, m2) * 0.45)
	var k := 1.0 + (m2 - 0.5) * pb.g
	return Color(c.r * k, c.g * k, c.b * k, 1.0)


## The bed of layered rock at a point (lk_bed in region_look.gdshaderinc, without its dirt lines and weather).
func _bed_at(s: int, x: float, y: float, z: float, band: float, cnt: int) -> Color:
	var bd := _pc(s, C_BEDS)
	var lie := y + bd.r * (x * 0.83 + z * 0.56) + (VLB._vnoise(x / 46.0, z / 46.0, 931) - 0.5) * bd.g * 2.0
	var b := lie / maxf(band, 0.25)
	b += bd.b * (VLB._vnoise(b * 0.41, 1.7, 933) - 0.5) * 2.0
	return _pc(s, C_STRATA + posmod(int(floor(b)), cnt))


## Where snow drifts and where the wind keeps the ground bare, 0..1: lk_drift in region_look.gdshaderinc, number for number.
## The snow of a land (data `snow`): [its line y, how soft the line is, least and most of the ground it covers]. In a frozen world
## the line comes down; the land Belorgard wears keeps more of it. No snow: a line at INF.
static func snow_of(snow: Dictionary, is_worn: bool, mean_c: float, deep_winter: bool) -> PackedFloat64Array:
	if snow.is_empty():
		return PackedFloat64Array([INF, 1.0, 0.0, 0.0])
	var line := float(snow.get("line_y", 9999.0)) - maxf(FROZEN_C - mean_c, 0.0) * SNOW_DROP_M
	var least := float(snow.get("least", 0.0))
	var most := float(snow.get("most", 1.0))
	if is_worn and (least > 0.0 or deep_winter):      # a land that is white on its heights alone is green in the valley
		# Deep winter covers the wood's floor as well: `most` counts as much as `least`, for in a frozen world the snowline lies under the valley.
		least = maxf(least, WHITE_SNOW if deep_winter else WORN_SNOW)
		most = maxf(most, WHITE_SNOW if deep_winter else 0.0)
	return PackedFloat64Array([line, maxf(float(snow.get("soft_m", 1.0)), 0.5), least, most])


## No snow of `fall` (snow_of) lies lower than this: under its line it still lies in drifts where `least` is enough for the deepest.
static func lowest_snow(fall: PackedFloat64Array) -> float:
	return -INF if fall[0] < INF and fall[2] * 1.3 - 0.15 - DRIFT_LEAST > -0.05 else fall[0] - fall[1]


## How deep such a snow lies at a height, 0..1: on level, open, untrodden ground (_snow_much, and lk_snow_much in the shader).
static func snow_much(fall: PackedFloat64Array, y: float) -> float:
	if fall[0] == INF:
		return 0.0
	return lerpf(fall[2], fall[3], smoothstep(fall[0] - fall[1], fall[0] + fall[1], y))


## How much of the ground snow so deep covers at a place, 0..1 (lk_snow_edge in the shader). Where lands meet, their depths are added
## by their shares of the place, and one edge is drawn through the sum.
static func snow_edge(much: float, x: float, z: float) -> float:
	return smoothstep(-0.05, 0.05, much * 1.3 - 0.15 - drift_at(x, z)) * smoothstep(0.0, 0.05, much)


const SNOW_ON := ["meadow", "lush", "dry", "verge", "forest", "moss", "rock", "scree", "gravel", "sand"]
const DRIFT_LEAST := -0.02             # drift_at's lowest: 0.5 less its three waves


static func drift_at(x: float, z: float) -> float:
	return 0.5 + 0.22 * sin(x * 0.115 + 2.1 * sin(z * 0.047 + 0.6)) + 0.19 * sin(z * 0.141 + 1.8 * sin(x * 0.063 + 2.0)) \
		+ 0.11 * sin((x + z) * 0.33 + 1.3 * sin(x * 0.21 - z * 0.17))


## How much of the snow feet and wheels wear away, by material (lk_slot in region_look.gdshaderinc).
const TRODDEN := {F.Mat.VERGE: 0.3, F.Mat.YARD: 0.35, F.Mat.DIRT: 0.5, F.Mat.RUT: 0.75}


## How deep land s's snow lies on a top cell of `ms`, 0..1.
func _snow_much(s: int, y: float, ms: int) -> float:
	var mat := ms / 4
	var told := F.Mat.VERGE * 4 if mat in [F.Mat.DIRT, F.Mat.RUT, F.Mat.SOIL, F.Mat.STUBBLE, F.Mat.YARD] else ms
	var now := _pc(s, C_WEATHER)
	var own := _pc(s, C_PARAM_B).a
	if _pc(s, told).a <= 1.5 or (own <= 0.5 and not (now.a > 0.5 and now.r > 0.04)):
		return 0.0
	var pa := _pc(s, C_PARAM_A)
	var how := _pc(s, C_SNOW_HOW)
	var high := smoothstep(pa.r - pa.g, pa.r + pa.g, y)
	var much := lerpf(how.r, how.g, high)
	if now.a > 0.5:
		var stays := own > 1.5 or _pc(s, C_SKIN).a > 0.3      # lk_snow_stays
		much = maxf(much if stays else how.g * high, how.g * snow_laid(now.r, y, pa.r))
	return much * (1.0 - float(TRODDEN.get(mat, 0.0)))


## How far the weather's snow `r` covers the ground at height y, 0..1 (lk_snow_laid in the shader): the heights under the land's own
## line `line` get theirs first and lose it last.
static func snow_laid(r: float, y: float, line: float) -> float:
	return pow(clamp((r - 0.03 + 0.3 * smoothstep(line - 160.0, line, y) * smoothstep(0.0, 0.15, r)) / 0.72, 0.0, 1.0), 0.7)


## How much snow lies on a top cell of `ms` (material * 4 + shade) at a point, 0..1, as the ground draws it: for whoever
## leaves a print in it, and for the trees (look_snow in the shader). Level ground: a steep bank holds less.
## Main thread or a worker; a few texel reads.
func snow_at(x: float, y: float, z: float, ms: int) -> float:
	var g := Vector2((x - map_origin.x) / map_cell - 0.5, (z - map_origin.y) / map_cell - 0.5)
	var i0 := int(floor(g.x))
	var j0 := int(floor(g.y))
	var fx := g.x - float(i0)
	var fz := g.y - float(j0)
	var out := 0.0
	for c4 in 4:
		var tx := _texel(i0 + (c4 & 1), j0 + (c4 >> 1))
		var wgt := (fx if (c4 & 1) else 1.0 - fx) * (fz if (c4 >> 1) else 1.0 - fz)
		if worn == "" and float(tx[3]) > 0.0:
			out += wgt * float(tx[3]) * _snow_much(slot_ids.size(), y, ms)      # Belorgard's own
		wgt *= 1.0 - float(tx[3])
		for side in 2:
			var share := wgt * (float(tx[2]) if side == 1 else 1.0 - float(tx[2]))
			if share > 0.0:
				out += share * _snow_much(int(tx[side]), y, ms)
	return snow_edge(out, x, z)


## How far slack water at height y is drawn frozen there, 0..1: lk_ice in region_look.gdshaderinc, the lands blended as they are drawn.
func shore_ice(x: float, y: float, z: float) -> float:
	var g := Vector2((x - map_origin.x) / map_cell - 0.5, (z - map_origin.y) / map_cell - 0.5)
	var i0 := int(floor(g.x))
	var j0 := int(floor(g.y))
	var out := 0.0
	for c4 in 4:
		var tx := _texel(i0 + (c4 & 1), j0 + (c4 >> 1))
		var wgt := ((g.x - float(i0)) if (c4 & 1) else 1.0 - g.x + float(i0)) * ((g.y - float(j0)) if (c4 >> 1) else 1.0 - g.y + float(j0)) * (1.0 - float(tx[3]))
		for side in 2:
			var share := wgt * (float(tx[2]) if side == 1 else 1.0 - float(tx[2]))
			if share > 0.0:
				var cold := _pc(int(tx[side]), C_PARAM_B).a
				out += share * (1.0 if cold > 1.5 else cold * (1.0 - smoothstep(45.0, 110.0, _pc(int(tx[side]), C_PARAM_A).r - y)))
	return clampf(out, 0.0, 1.0)


## The mottle at a point, 0..1: a warped swell `scale` across with a finer octave, so patches have ragged, organic
## edges rather than round blobs. Mirrors lk_mottle in region_look.gdshaderinc (not bit-equal: different hash).
static func mottle_at(x: float, z: float, scale: float) -> float:
	var sc := maxf(scale, 0.5)
	var wx := (VLB._vnoise(x / (sc * 1.7) + 5.1, z / (sc * 1.7) - 2.3, 925) - 0.5) * 1.2
	var wz := (VLB._vnoise(x / (sc * 1.7) - 7.7, z / (sc * 1.7) + 4.4, 927) - 0.5) * 1.2
	return VLB._vnoise(x / sc + 0.3 + wx, z / sc - 0.7 + wz, 917) * 0.65 + VLB._vnoise(x / (sc * 0.37), z / (sc * 0.37), 929) * 0.35


## The colour the region path draws for a top cell (no AO): material `ms`, world point. Not GPU-bit-equal (the
## shader's grain hash differs), but the same blend and palette.
func ground_colour(x: float, y: float, z: float, ms: int, grain := true, mottle := true) -> Color:
	var def_row := slot_ids.size()
	var base := _pc(def_row, ms)
	var g := Vector2((x - map_origin.x) / map_cell - 0.5, (z - map_origin.y) / map_cell - 0.5)
	var i0 := int(floor(g.x))
	var j0 := int(floor(g.y))
	var fx := g.x - float(i0)
	var fz := g.y - float(j0)
	var gn := VLB._vnoise(x / float(blend.get("shader_grain_m", 1.5)), z / float(blend.get("shader_grain_m", 1.5)), 921) * 0.7 \
		+ VLB._hash2(int(floor(x * 2.0)), int(floor(z * 2.0)), 923) * 0.3
	var dith := float(blend.get("shader_dither", 0.55)) if grain else 0.0
	var out := Color(0, 0, 0)
	var much := 0.0
	var snow := Color(0, 0, 0, 0)
	for c4 in 4:
		var tx := _texel(i0 + (c4 & 1), j0 + (c4 >> 1))
		var wgt := (fx if (c4 & 1) else 1.0 - fx) * (fz if (c4 >> 1) else 1.0 - fz)
		var t: float = tx[2]
		var home := wgt * float(tx[3]) * _snow_much(def_row, y, ms) if worn == "" and float(tx[3]) > 0.0 else 0.0
		if home > 0.0:
			much += home
			snow += _pc(def_row, C_SNOW) * home
		for side in 2:
			var share := wgt * (t if side == 1 else 1.0 - t) * (1.0 - float(tx[3]))
			var deep := share * _snow_much(int(tx[side]), y, ms) if share > 0.0 else 0.0
			if deep > 0.0:
				much += deep
				snow += _pc(int(tx[side]), C_SNOW) * deep
		var td := clampf(t + (gn - 0.5) * dith * minf(1.0, 4.0 * t * (1.0 - t) * 2.0), 0.0, 1.0)
		td = smoothstep(0.25, 0.75, td)
		var ca := _slot_top(int(tx[0]), ms, x, y, z, mottle)
		var cb := _slot_top(int(tx[1]), ms, x, y, z, mottle)
		var c := ca.lerp(cb, td).lerp(base, float(tx[3]))
		out += c * wgt
	if much > 0.0:
		out = out.lerp(snow / much * (0.94 + 0.06 * float(3 - ms % 4) / 3.0), snow_edge(much, x, z))
	out.a = 1.0
	return out


## The far ground's colour at a point: `c` (the far cell's colour by height band, woods, roads, water) tinted to
## the blended biomes' turf (low bands) or rock (high bands) and snow, at distance.
func far_tint(c: Color, x: float, z: float, y: float, rocky: bool) -> Color:
	var w := design.biome_weights(x, z) if is_instance_valid(design) else PackedFloat32Array([1.0])
	var def_row := slot_ids.size()
	var ms := (F.Mat.ROCK * 4 + 1) if rocky else (F.Mat.MEADOW * 4 + 1)
	var ref := _pc(def_row, ms)
	var tgt := Color(0, 0, 0)
	var tot := 0.0
	var white := 0.0
	for s in mini(w.size(), slot_ids.size()):
		if w[s] <= 0.0:
			continue
		var t := _pc(s, ms)
		var pa := _pc(s, C_PARAM_A)
		var pb := _pc(s, C_PARAM_B)
		if pb.a > 0.5:
			var how := _pc(s, C_SNOW_HOW)
			var sn := clampf(lerpf(how.r, how.g, smoothstep(pa.r - pa.g, pa.r + pa.g, y)) * 1.3 - 0.15, 0.0, 1.0)
			t = t.lerp(_pc(s, C_SNOW), sn)
			white += sn * w[s]
		tgt += Color(t.r, t.g, t.b) * w[s]
		tot += w[s]
	if tot <= 0.0:
		return c
	tgt /= tot
	var k := float(blend.get("far_ring_mix", 0.85)) * (1.0 - belorgard_weight(x, z))
	var tinted := Color(c.r * tgt.r / maxf(ref.r, 0.0001), c.g * tgt.g / maxf(ref.g, 0.0001), c.b * tgt.b / maxf(ref.b, 0.0001), c.a)
	# The land's own colour at the cell's lightness: by ratios alone a snowfield over green bands came out lavender.
	var lit := clampf((c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722) / maxf(ref.r * 0.2126 + ref.g * 0.7152 + ref.b * 0.0722, 0.0001), 0.35, 1.5)
	var own := Color(minf(tgt.r * lit, 1.0), minf(tgt.g * lit, 1.0), minf(tgt.b * lit, 1.0), c.a)
	var peaks := float(wear.get("peaks_y", 0.0))
	if peaks > 0.0 and white <= 0.0:       # bare rock to near the top, and snow on the highest heads alone
		var bare := clampf(lit * 0.55, 0.38, 0.72)       # sunlit rock, no chalk: at full lightness it was as white as the snow
		var own_rock := String(wear.get("peak_rock", ""))
		if own_rock != "" and rocky:
			var pr := Color(own_rock).srgb_to_linear()
			tgt = Color(tgt.r, tgt.g, tgt.b).lerp(pr, 0.85)
		var rock := Color(minf(tgt.r * bare, 1.0), minf(tgt.g * bare, 1.0), minf(tgt.b * bare, 1.0), c.a)
		return c.lerp(rock.lerp(c, smoothstep(peaks - 8.0, peaks + 14.0, y)), k)
	return c.lerp(tinted.lerp(own, lerpf(0.8, 1.0, clampf(white / tot, 0.0, 1.0))), k)


# ------------------------------------------------------------------ viewer queries (per viewer, pure)

## Biome weights at a point as {id: weight}, summing to 1 (the design's lattice; no clump noise).
func weights_at(pos: Vector3) -> Dictionary:
	if not is_instance_valid(design):
		return {worn: 1.0}
	var w := design.biome_weights(pos.x, pos.z)
	var out := {}
	var tot := 0.0
	for s in mini(w.size(), slot_ids.size()):
		tot += w[s]
	for s in mini(w.size(), slot_ids.size()):
		if w[s] > 0.001:
			out[String(slot_ids[s])] = w[s] / maxf(tot, 0.000001)
	return out


## The dominant biome at a point.
func biome_at(pos: Vector3) -> String:
	var best := ""
	var bw := -1.0
	var ws := weights_at(pos)
	for id: String in ws:
		if float(ws[id]) > bw:
			bw = float(ws[id])
			best = id
	return best


static func _mix_hex(pairs: Array) -> String:
	var c := Color(0, 0, 0)
	var tot := 0.0
	for p: Array in pairs:
		c += Color(String(p[0])).srgb_to_linear() * float(p[1])
		tot += float(p[1])
	if tot <= 0.0:
		return ""
	c /= tot
	c.a = 1.0
	return "#" + c.linear_to_srgb().to_html(false)


## Sky, light and fog for a viewer at `pos`, blended by the biome weights there.
func atmosphere_at(pos: Vector3) -> Dictionary:
	var ws := weights_at(pos)
	var bl: Dictionary = looks.get("biomes", {})
	var open := belorgard_ground(pos.x, pos.z) if worn != "" else 0.0
	var sky: Array = []
	var light: Array = []
	var fogc: Array = []
	var dens := 0.0
	for id: String in ws:
		var wv := float(ws[id])
		var at: Dictionary = (bl.get(id, {}) as Dictionary).get("atmosphere", {})
		var reg_w: Dictionary = (registry.get(id, {}) as Dictionary).get("weather", {})
		sky.append([String(at.get("sky_tint", reg_w.get("sky_tint", "#9cc8ee"))), wv])
		light.append([String(at.get("light_tint", reg_w.get("light_tint", "#fff2d8"))), wv])
		fogc.append([String(at.get("fog_color", "#c8d8e4")), wv])
		var thick := float(at.get("fog_density", 0.0008))
		dens += lerpf(thick, minf(thick, OPEN_FOG + maxf(thick - OPEN_FOG, 0.0) * 0.25), open) * wv
	var fog := _mix_hex(fogc)
	if open > 0.0 and wear.has("mist"):          # [colour, share]: the basin's own mist where the wood's would lie on its fields
		var mist: Array = wear["mist"]
		fog = "#" + Color(fog).lerp(Color(String(mist[0])), open).to_html(false)
		dens *= lerpf(1.0, float(mist[1]), open)
	return {"biome": biome_at(pos), "weights": ws, "sky_tint": _mix_hex(sky), "light_tint": _mix_hex(light),
		"fog_color": fog, "fog_density": dens}


## Weather front odds (Weather.FRONTS names) at a point: the registry's fronts blended by weight, plus specials.
func weather_odds_at(pos: Vector3) -> Dictionary:
	var ws := weights_at(pos)
	var fronts := {}
	var specials: Array = []
	for id: String in ws:
		var wv := float(ws[id])
		var wd: Dictionary = (registry.get(id, {}) as Dictionary).get("weather", {})
		var fr: Dictionary = wd.get("fronts", {})
		var tot := 0.0
		for f: String in fr:
			tot += float(fr[f])
		for f: String in fr:
			fronts[f] = float(fronts.get(f, 0.0)) + float(fr[f]) / maxf(tot, 0.000001) * wv
		for sp: Variant in wd.get("specials", []):
			specials.append({"id": String((sp as Dictionary).get("id", "")), "weight": float((sp as Dictionary).get("weight", 0.0)) * wv, "biome": id})
	return {"fronts": fronts, "specials": specials}


## Ambient sound tags at a point: each tag with the weight of the biomes that carry it (day, night, music, mood).
func ambience_at(pos: Vector3) -> Dictionary:
	var ws := weights_at(pos)
	var out := {"biome": biome_at(pos), "day": {}, "night": {}, "music": {}, "tags": {}}
	for id: String in ws:
		var am: Dictionary = (registry.get(id, {}) as Dictionary).get("ambience", {})
		for key: String in ["day", "night", "music", "tags"]:
			var d: Dictionary = out[key]
			for tag: Variant in am.get(key, []):
				d[String(tag)] = float(d.get(String(tag), 0.0)) + float(ws[id])
	return out


## Fauna at a point: critters, game and birds of the biomes there, each with its biome weight.
func fauna_at(pos: Vector3) -> Dictionary:
	var ws := weights_at(pos)
	var out := {"critters": {}, "game": {}, "birds": {}}
	for id: String in ws:
		var fa: Dictionary = (registry.get(id, {}) as Dictionary).get("fauna", {})
		for key: String in ["critters", "game", "birds"]:
			var d: Dictionary = out[key]
			for sp: Variant in fa.get(key, []):
				d[String(sp)] = float(d.get(String(sp), 0.0)) + float(ws[id])
	return out


## A weather snapshot (WeatherClimateSim.get_snapshot) for the viewer at `pos`: the biome tints blended there and the
## biome's fog as `biome_fog_density` / `biome_fog_color` (AtmosphereRig reads them; absent = no change).
func tint_snapshot(snap: Dictionary, pos: Vector3) -> Dictionary:
	var at := atmosphere_at(pos)
	var out := snap.duplicate()
	if String(at["sky_tint"]) != "":
		out["sky_tint"] = at["sky_tint"]
		out["light_tint"] = at["light_tint"]
		out["biome_fog_color"] = at["fog_color"]
		out["biome_fog_density"] = at["fog_density"]
	out["region_biome"] = at["biome"]
	return out


## Changes when the look at `pos` has changed enough to re-apply the atmosphere (dominant biome, or a tenth of blend).
func viewer_key(pos: Vector3) -> String:
	var ws := weights_at(pos)
	var keys: Array = ws.keys()
	keys.sort()
	var parts: PackedStringArray = []
	for id: String in keys:
		var q := int(round(float(ws[id]) * 10.0))
		if q > 0:
			parts.append("%s:%d" % [id, q])
	return ",".join(parts)
