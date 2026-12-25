class_name RegionFauna
extends RefCounted
## The visible life of the paged region (docs/cloud/l/FAUNA.md): which animals, birds and insects live in each 48 m
## cell of the country and where, as a pure function of (seed, cell). Region on only; Belorgard's square keeps its own
## wildlife (ai/wildlife_herds.gd).
##
## Per cell and class (ground, flock, motes) one seeded draw says whether the cell holds a group of that class (the
## class's `cell_chance` x the blended biome density); then one kind is drawn for each phase of the day (day, dusk,
## night) from the kinds active in that phase, weighted by the blend at the cell's centre: the registry fauna names
## of every biome there (RegionBiomeLook.fauna_at, mapped through `names`) plus each biome's `add`, times its weight,
## so borders mix. A kind's group (where its members stand, fly or drift) depends only on (seed, cell, class, kind),
## so a herd seen at day and dusk is the same herd. Weather does not move anything: a group has its own draw `u` and
## shows while `u` is under its class's share for the weather (data `weather`).
##
## Ground members never stand in water, on a road, on a site pad or inside a site's or POI's footprint, in a hamlet,
## in Belorgard or off the playable valley (`place_ok`). Data: data/themes/fantasy/lands/fauna.json. Every draw is
## RealmRng (STREAM_MON_SPAWN, entity = FAUNA_ENT + cell). Pure: any thread (the view plans cells on a worker).

const DATA_REL := "themes/fantasy/lands/fauna.json"
const CLASSES := ["ground", "flock", "motes"]
const PHASES := ["day", "dusk", "night"]
const STREAM := RealmRng.STREAM_MON_SPAWN
const FAUNA_ENT := 0x5FA0 << 32        # cell entity ids: apart from WildlifeHerds' cell ids (< 2^16)
const CARRION_ENT := 0x5FA1 << 32
const FLOOR_STEP_M := 12.0

var rules := {}
var design: RegionDesign = null
var look: RegionBiomeLook = null
var seed_val := 1
var cell_m := 48.0
var kinds := {}
var classes := {}
var _names := {}
var _biomes := {}
var _keep := {}
var _area := Rect2()
var _bel := Rect2()
var _hamlets: Array = []               # [Vector2 centre, radius]
var _carrion := {}                     # cell key -> [group]
var _kind_keys := {}                   # kind -> small int (the draws' key)
var _time := {}


static func load_rules() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = load_rules_q105()
	ValleyLife.QE("region_fauna.load_rules", _qt)
	return _qr


static func load_rules_q105() -> Dictionary:
	var raw: Variant = DataRoot.load_json(DATA_REL)
	return raw as Dictionary if raw is Dictionary else {}


func setup(p_design: RegionDesign, p_look: RegionBiomeLook, p_seed: int, p_rules: Dictionary = {}) -> void:
	var _qt := ValleyLife.QB()
	setup_q105(p_design, p_look, p_seed, p_rules)
	ValleyLife.QE("region_fauna.setup", _qt)


func setup_q105(p_design: RegionDesign, p_look: RegionBiomeLook, p_seed: int, p_rules: Dictionary = {}) -> void:
	design = p_design
	look = p_look
	seed_val = p_seed
	rules = p_rules if not p_rules.is_empty() else load_rules()
	cell_m = float(rules.get("cell_m", 48.0))
	kinds = rules.get("kinds", {}) as Dictionary
	classes = rules.get("classes", {}) as Dictionary
	_names = rules.get("names", {}) as Dictionary
	_biomes = rules.get("biomes", {}) as Dictionary
	_keep = rules.get("keep", {}) as Dictionary
	_time = rules.get("time", {}) as Dictionary
	var ks: Array = kinds.keys()
	ks.sort()
	for i in ks.size():
		_kind_keys[String(ks[i])] = i + 1
	var h := design.half - float(_keep.get("page_inset_m", 4.0))
	_area = Rect2(-h, -h, h * 2.0, h * 2.0)
	_bel = ValleyLandscapeBuilder.WORLD_BOUNDS.grow(float(_keep.get("belorgard_m", 8.0)))
	for hm: Dictionary in design.hamlets:
		_hamlets.append([hm["pos"] as Vector2, float(hm.get("radius_m", 30.0)) + float(_keep.get("hamlet_m", 20.0))])
	_plan_carrion()


# ------------------------------------------------------------------ time and weather

## "day", "dusk" or "night" at an hour (0..24) of the valley clock.
func phase_at(hour: float) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = phase_at_q105(hour)
	ValleyLife.QE("region_fauna.phase_at", _qt)
	return _qr


func phase_at_q105(hour: float) -> String:
	var h := fposmod(hour, 24.0)
	for w: Variant in (_time.get("dusk", []) as Array):
		var span := w as Array
		if h >= float(span[0]) and h < float(span[1]):
			return "dusk"
	if h >= float(_time.get("day_from", 5.5)) and h < float(_time.get("day_to", 20.5)):
		return "day"
	return "night"


## The share of a class's groups shown in a weather state (WeatherClimateSim.WEATHER_STATES names).
func weather_share(cls: String, weather: String, kind := "") -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = weather_share_q105(cls, weather, kind)
	ValleyLife.QE("region_fauna.weather_share", _qt)
	return _qr


func weather_share_q105(cls: String, weather: String, kind := "") -> float:
	var wt: Dictionary = rules.get("weather", {}) as Dictionary
	var share := float((wt.get(cls, {}) as Dictionary).get(weather, 1.0))
	if kind != "" and bool((kinds.get(kind, {}) as Dictionary).get("wind", false)):
		share = maxf(share, float((wt.get("wind_motes", {}) as Dictionary).get(weather, 0.0)))
	return share


## Whether a group shows at this phase and weather.
func group_shows(g: Dictionary, phase: String, weather: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = group_shows_q105(g, phase, weather)
	ValleyLife.QE("region_fauna.group_shows", _qt)
	return _qr


func group_shows_q105(g: Dictionary, phase: String, weather: String) -> bool:
	if not (g["phases"] as Array).has(phase):
		return false
	return float(g["u"]) < weather_share(String(g["cls"]), weather, String(g["kind"]))


# ------------------------------------------------------------------ the blend

## The kinds a point can hold: {"ground": {kind: weight}, "flock": {...}, "motes": {...}, "density": d}.
func mix_at(p: Vector2) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = mix_at_q105(p)
	ValleyLife.QE("region_fauna.mix_at", _qt)
	return _qr


func mix_at_q105(p: Vector2) -> Dictionary:
	var out := {"ground": {}, "flock": {}, "motes": {}, "density": 0.0}
	if not is_instance_valid(look):
		return out
	var pos := Vector3(p.x, 0.0, p.y)
	var fa := look.fauna_at(pos)
	for key: String in fa:
		var d: Dictionary = fa[key]
		for nm: String in d:
			var kind := String(_names.get(nm, ""))
			if kind == "" or not kinds.has(kind):
				continue
			var cls := String((kinds[kind] as Dictionary).get("class", ""))
			if out.has(cls):
				var c: Dictionary = out[cls]
				c[kind] = float(c.get(kind, 0.0)) + float(d[nm])
	var ws := look.weights_at(pos)
	var dens := 0.0
	for id: String in ws:
		var wv := float(ws[id])
		var b: Dictionary = _biomes.get(id, {}) as Dictionary
		dens += float(b.get("density", 1.0)) * wv
		var add: Dictionary = b.get("add", {}) as Dictionary
		for kind: String in add:
			if not kinds.has(kind):
				continue
			var cls := String((kinds[kind] as Dictionary).get("class", ""))
			if out.has(cls):
				var c: Dictionary = out[cls]
				c[kind] = float(c.get(kind, 0.0)) + float(add[kind]) * wv
	out["density"] = dens
	return out


## Region on, the existing WildlifeHerds asks whether one of its species belongs at a point of the country (data
## `wildlife`: its species -> the kinds that stand for it). An unlisted species is always allowed.
func wildlife_allows(species: String, p: Vector2) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = wildlife_allows_q105(species, p)
	ValleyLife.QE("region_fauna.wildlife_allows", _qt)
	return _qr


func wildlife_allows_q105(species: String, p: Vector2) -> bool:
	var wl: Dictionary = rules.get("wildlife", {}) as Dictionary
	if not wl.has(species):
		return true
	var mix := mix_at(p)
	for kind: Variant in (wl[species] as Array):
		var cls := String((kinds.get(String(kind), {}) as Dictionary).get("class", ""))
		if cls != "" and float((mix[cls] as Dictionary).get(String(kind), 0.0)) > float(rules.get("wildlife_min_weight", 0.15)):
			return true
	return false


# ------------------------------------------------------------------ where things may be

## Whether a ground animal may stand at `p` (see the header). `sites` narrows the site list (cell_plan passes the
## sites near its cell); null = every site.
func place_ok(p: Vector2, sites: Variant = null) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = place_ok_q105(p, sites)
	ValleyLife.QE("region_fauna.place_ok", _qt)
	return _qr


func place_ok_q105(p: Vector2, sites: Variant = null) -> bool:
	if not _area.has_point(p) or _bel.has_point(p):
		return false
	for hm: Array in _hamlets:
		if p.distance_to(hm[0] as Vector2) < float(hm[1]):
			return false
	var water_m := float(_keep.get("water_m", 4.0))
	if (design._query_river_info(p.x, p.y) as Vector2).x < water_m:
		return false
	if design.water_at(p.x, p.y) > design.sample_height(p.x, p.y) - 0.1:
		return false
	if (design._query_road_info(p.x, p.y) as Vector2).x < float(_keep.get("road_m", 3.5)):
		return false
	if not design._pads_at(p.x, p.y).is_empty():
		return false
	var site_m := float(_keep.get("site_m", 6.0))
	for st: Dictionary in (sites as Array if sites is Array else design.sites):
		for rc: Rect2 in st["keep_rects"]:
			if rc.grow(site_m).has_point(p):
				return false
		for kc: Vector3 in st["keep_clear"]:
			if p.distance_to(Vector2(kc.x, kc.y)) < kc.z + site_m:
				return false
	var rise := float(_keep.get("max_rise_m", 1.4))
	var h0 := design.sample_height(p.x - 0.6, p.y)
	var h1 := design.sample_height(p.x + 0.6, p.y)
	var h2 := design.sample_height(p.x, p.y - 0.6)
	var h3 := design.sample_height(p.x, p.y + 0.6)
	return absf(h1 - h0) <= rise and absf(h3 - h2) <= rise


## A bird or a mote anchor: inside the valley, out of Belorgard and hamlets, not over a site.
func air_ok(p: Vector2, sites: Variant = null) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = air_ok_q105(p, sites)
	ValleyLife.QE("region_fauna.air_ok", _qt)
	return _qr


func air_ok_q105(p: Vector2, sites: Variant = null) -> bool:
	if not _area.has_point(p) or _bel.has_point(p):
		return false
	for hm: Array in _hamlets:
		if p.distance_to(hm[0] as Vector2) < float(hm[1]):
			return false
	for st: Dictionary in (sites as Array if sites is Array else design.sites):
		for rc: Rect2 in st["keep_rects"]:
			if rc.has_point(p):
				return false
	return true


func _sites_near(r: Rect2) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _sites_near_q105(r)
	ValleyLife.QE("region_fauna._sites_near", _qt)
	return _qr


func _sites_near_q105(r: Rect2) -> Array:
	var out: Array = []
	var g := r.grow(float(_keep.get("site_m", 6.0)) + 2.0)
	for st: Dictionary in design.sites:
		var hit := false
		for rc: Rect2 in st["keep_rects"]:
			if g.intersects(rc):
				hit = true
		for kc: Vector3 in st["keep_clear"]:
			if g.grow(kc.z).has_point(Vector2(kc.x, kc.y)):
				hit = true
		if hit:
			out.append(st)
	return out


# ------------------------------------------------------------------ cells

func cell_at(x: float, z: float) -> Vector2i:
	var _qt := ValleyLife.QB()
	var _qr: Vector2i = cell_at_q105(x, z)
	ValleyLife.QE("region_fauna.cell_at", _qt)
	return _qr


func cell_at_q105(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x / cell_m), floori(z / cell_m))


static func cell_key(c: Vector2i) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = cell_key_q105(c)
	ValleyLife.QE("region_fauna.cell_key", _qt)
	return _qr


static func cell_key_q105(c: Vector2i) -> int:
	return ((c.x + 4096) << 13) | (c.y + 4096)


func cell_centre(c: Vector2i) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = cell_centre_q105(c)
	ValleyLife.QE("region_fauna.cell_centre", _qt)
	return _qr


func cell_centre_q105(c: Vector2i) -> Vector2:
	return Vector2((float(c.x) + 0.5) * cell_m, (float(c.y) + 0.5) * cell_m)


## Every group of a cell: [{id, cls, kind, phases, c, y, u, dir, m: [member]}]. Pure in (seed, cell).
## A ground member: {p: Vector2, yaw, s, ph}; a bird: {ph, r, alt, s, sp, lat}; a mote: {o: Vector2, alt, ph, s, col}.
func cell_plan(c: Vector2i) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = cell_plan_q105(c)
	ValleyLife.QE("region_fauna.cell_plan", _qt)
	return _qr


func cell_plan_q105(c: Vector2i) -> Array:
	var out: Array = []
	var key := cell_key(c)
	var ent := FAUNA_ENT | key
	var rect := Rect2(Vector2(c) * cell_m, Vector2(cell_m, cell_m))
	var centre := rect.get_center()
	if _area.grow(cell_m).has_point(centre) and not _bel.encloses(rect):
		var mix := mix_at(centre)
		var near := _sites_near(rect.grow(12.0))
		for ci in CLASSES.size():
			var cls: String = CLASSES[ci]
			var chance := float((classes.get(cls, {}) as Dictionary).get("cell_chance", 0.0)) * float(mix["density"])
			if RealmRng.draw_f01(seed_val, ent, STREAM, ci * 64) >= chance:
				continue
			var picks := {}                # kind -> [phases]
			for pi in PHASES.size():
				var ph: String = PHASES[pi]
				var names: Array = []
				var ws: Array = []
				var cand: Dictionary = mix[cls]
				var ck: Array = cand.keys()
				ck.sort()
				for k: String in ck:
					if ((kinds[k] as Dictionary).get("when", ["day"]) as Array).has(ph) and float(cand[k]) > 0.0:
						names.append(k)
						ws.append(float(cand[k]))
				if names.is_empty():
					continue
				var i := RealmRng.pick_weighted_index(ws, seed_val, ent, STREAM, ci * 64 + 1 + pi)
				var kind := String(names[clampi(i, 0, names.size() - 1)])
				if not picks.has(kind):
					picks[kind] = []
				(picks[kind] as Array).append(ph)
			var pk: Array = picks.keys()
			pk.sort()
			for kind: String in pk:
				var g := _group(cls, ci, kind, rect, ent, key, near)
				if not g.is_empty():
					g["phases"] = picks[kind]
					out.append(g)
	for g2: Dictionary in (_carrion.get(key, []) as Array):
		out.append(g2)
	return out


func _group(cls: String, ci: int, kind: String, rect: Rect2, ent: int, key: int, near: Array) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _group_q105(cls, ci, kind, rect, ent, key, near)
	ValleyLife.QE("region_fauna._group", _qt)
	return _qr


func _group_q105(cls: String, ci: int, kind: String, rect: Rect2, ent: int, key: int, near: Array) -> Dictionary:
	var kd: Dictionary = kinds[kind]
	var kk := ci * 64 + 8 + int(_kind_keys.get(kind, 0)) * 4096
	var cur := RealmRng.Cursor.new(seed_val, ent, STREAM, kk)
	var spread := float(kd.get("spread_m", 6.0))
	var centre := Vector2.INF
	for t in 4:
		var q := rect.position + Vector2(cur.next_range(0.15, 0.85), cur.next_range(0.15, 0.85)) * cell_m
		if (cls == "ground" and place_ok(q, near)) or (cls != "ground" and air_ok(q, near)):
			centre = q
			break
	if centre == Vector2.INF:
		return {}
	var gr: Array = kd.get("group", [1, 1]) as Array
	var n := cur.next_int_range(int(gr[0]), int(gr[1]))
	var sc: Array = kd.get("scale", [1.0, 1.0]) as Array
	var g := {"id": key * 256 + ci * 64 + int(_kind_keys.get(kind, 0)), "cls": cls, "kind": kind, "c": centre,
		"y": design.sample_height(centre.x, centre.y), "u": cur.next_f01(), "dir": cur.next_range(0.0, TAU), "m": []}
	var mem: Array = g["m"]
	match cls:
		"ground":
			for i in n:
				var a := cur.next_range(0.0, TAU)
				var d := cur.next_range(0.0, spread) if i > 0 else 0.0
				var p := centre + Vector2(cos(a), sin(a)) * d
				var yaw := cur.next_range(0.0, TAU)
				var s := cur.next_range(float(sc[0]), float(sc[1]))
				var ph := cur.next_f01()
				if i > 0 and not place_ok(p, near):
					continue
				mem.append({"p": p, "yaw": yaw, "s": s, "ph": ph})
		"flock":
			var rr: Array = kd.get("radius_m", [10.0, 20.0]) as Array
			var al: Array = kd.get("alt_m", [8.0, 16.0]) as Array
			for i in n:
				mem.append({"ph": cur.next_f01(), "r": cur.next_range(float(rr[0]), float(rr[1])),
					"alt": cur.next_range(float(al[0]), float(al[1])), "s": cur.next_range(float(sc[0]), float(sc[1])),
					"sp": cur.next_range(0.9, 1.1) * float(kd.get("speed", 7.0)), "lat": cur.next_range(-1.0, 1.0)})
			g["floor"] = sky_floor(centre, mem, String(kd.get("path", "circle")) == "cross", float(g["dir"]))
		"motes":
			var al2: Array = kd.get("alt_m", [0.5, 2.0]) as Array
			var cols: Array = kd.get("colours", [kd.get("colour", "#ffffff")]) as Array
			for i in n:
				var a2 := cur.next_range(0.0, TAU)
				var d2 := sqrt(cur.next_f01()) * spread
				mem.append({"o": Vector2(cos(a2), sin(a2)) * d2, "alt": cur.next_range(float(al2[0]), float(al2[1])),
					"ph": cur.next_f01(), "s": cur.next_range(0.75, 1.25), "col": cur.next_int_range(0, cols.size() - 1)})
	if mem.is_empty():
		return {}
	return g


## The ground a flock keeps above (design heights; planned with the cell): a circling flock's highest ground under
## its widest ring (one value); a crossing flock's highest ground across its lane every FLOOR_STEP_M along its path
## (the view's path is 2 x the class's draw_m long, centred on the flock's centre).
func sky_floor(c: Vector2, mem: Array, cross: bool, dir: float) -> PackedFloat32Array:
	var _qt := ValleyLife.QB()
	var _qr: PackedFloat32Array = sky_floor_q105(c, mem, cross, dir)
	ValleyLife.QE("region_fauna.sky_floor", _qt)
	return _qr


func sky_floor_q105(c: Vector2, mem: Array, cross: bool, dir: float) -> PackedFloat32Array:
	var rmax := 0.0
	for m: Dictionary in mem:
		rmax = maxf(rmax, float(m["r"]))
	var out := PackedFloat32Array()
	if cross:
		var d := Vector2(cos(dir), sin(dir))
		var side := Vector2(-d.y, d.x) * rmax
		var reach := float((classes.get("flock", {}) as Dictionary).get("draw_m", 200.0)) * 2.0
		for k in int(reach / FLOOR_STEP_M) + 1:
			var q := c + d * (float(k) * FLOOR_STEP_M - reach * 0.5)
			out.append(maxf(design.sample_height(q.x, q.y), maxf(design.sample_height(q.x + side.x, q.y + side.y), design.sample_height(q.x - side.x, q.y - side.y))))
	else:
		var top := design.sample_height(c.x, c.y)
		for k in 8:
			var a := float(k) * TAU / 8.0
			top = maxf(top, design.sample_height(c.x + cos(a) * rmax, c.y + sin(a) * rmax))
		out.append(top)
	return out


## Carrion birds over the battlefields and nests of the design (data `carrion`), filed under the cell of each place.
func _plan_carrion() -> void:
	var _qt := ValleyLife.QB()
	_plan_carrion_q105()
	ValleyLife.QE("region_fauna._plan_carrion", _qt)


func _plan_carrion_q105() -> void:
	var cr: Dictionary = rules.get("carrion", {}) as Dictionary
	var want: Array = cr.get("sites", []) as Array
	var kind := String(cr.get("kind", ""))
	if want.is_empty() or not kinds.has(kind):
		return
	var kd: Dictionary = kinds[kind]
	var gr: Array = cr.get("group", [4, 8]) as Array
	var rr: Array = cr.get("radius_m", [16.0, 30.0]) as Array
	var al: Array = cr.get("alt_m", [16.0, 30.0]) as Array
	var sc: Array = kd.get("scale", [1.0, 1.0]) as Array
	for si in design.sites.size():
		var st: Dictionary = design.sites[si]
		if not want.has(String(st.get("kind", ""))):
			continue
		var p: Vector2 = st["pos"]
		var cur := RealmRng.Cursor.new(seed_val, CARRION_ENT | si, STREAM, 0)
		var c := cell_at(p.x, p.y)
		var key := cell_key(c)
		var g := {"id": key * 256 + 255, "cls": "flock", "kind": kind, "c": p, "y": design.sample_height(p.x, p.y),
			"u": cur.next_f01() * 0.1, "dir": 0.0, "m": [], "phases": ["day", "dusk"], "site": String(st.get("id", ""))}
		for i in cur.next_int_range(int(gr[0]), int(gr[1])):
			(g["m"] as Array).append({"ph": cur.next_f01(), "r": cur.next_range(float(rr[0]), float(rr[1])),
				"alt": cur.next_range(float(al[0]), float(al[1])), "s": cur.next_range(float(sc[0]), float(sc[1])),
				"sp": cur.next_range(0.9, 1.1) * float(kd.get("speed", 6.0)), "lat": cur.next_range(-1.0, 1.0)})
		g["floor"] = sky_floor(p, g["m"], false, 0.0)
		if not _carrion.has(key):
			_carrion[key] = []
		(_carrion[key] as Array).append(g)


## A digest of the plans of the cells in `r` (tests): kinds, members and places, rounded to the centimetre.
func digest(r: Rect2) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = digest_q105(r)
	ValleyLife.QE("region_fauna.digest", _qt)
	return _qr


func digest_q105(r: Rect2) -> String:
	var parts: PackedStringArray = []
	var c0 := cell_at(r.position.x, r.position.y)
	var c1 := cell_at(r.end.x, r.end.y)
	for cz in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			for g: Dictionary in cell_plan(Vector2i(cx, cz)):
				var s := "%d:%s:%s:%s:%.2f,%.2f:%.4f" % [int(g["id"]), g["cls"], g["kind"], ",".join(g["phases"]), (g["c"] as Vector2).x, (g["c"] as Vector2).y, float(g["u"])]
				for m: Dictionary in g["m"]:
					s += "|" + str(m.values().map(func(v: Variant) -> String: return ("%.3f,%.3f" % [(v as Vector2).x, (v as Vector2).y]) if v is Vector2 else ("%.4f" % float(v))))
				parts.append(s)
	return "%016x" % hash("\n".join(parts))
