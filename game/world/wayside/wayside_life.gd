class_name WaysideLife
extends RefCounted
## Cloud U parts 2 and 3: the ValleyLife provider "wayside". Life beside the road and wild animals crossing it, in the
## walked valley (and on the region's roads where RoadTraffic has them).
##
##   sites      the roadside vignettes the world grammar placed (WorldGrammar.get_vignette_anchors: the props already
##              stand there) and open sites along every road outside the town (WaysideModel.sites_for).
##   scenes     who is there now (WaysideModel.scenes): the valley clock's day and hour, the season, the home realm at
##              war, a fair day, the Chronicle's deaths, executions and history near the town. Recomputed when the
##              hour block, the day or the facts change. People are real crowd rigs (AiDirector.rigs, the residents' and
##              road traffic's factory) posed with ResidentPoses (kneel, hoe, mow, stoke, hammer, run_play...), built
##              only when the valley draws and only within density.draw_m; headless they are counted, not built.
##   interact   "[E] Rest at the camp", "[E] Ask the woodcutter", "[E] Watch the hanging", "[E] Read the grave marker"...
##              opens the shared interaction card; a choice passes time (the living clock and the sky), heals within
##              bounds, pays, tells (the "rumours" provider's tell, duck-typed, else the kind's own line), records a
##              rumour and a journal line. A hanging seen is reported once to rumours.hear_event.
##   animals    every animals.check_m walked outside the town one check (WaysideAnimals.due); a sighting is a herd
##              placed ahead on the road that walks across it (WildlifeHerds.add_crossing) and then grazes, watches
##              and flees like every herd there. Riders and carts of RoadTraffic (and part 1's parties) near a crossing
##              herd are a noise it bolts from. "[E] Watch the deer" names the season's sight and, where Y's hunting
##              grounds keep that beast, where to hunt it (ValleyPlaces does the hunting: nothing here kills).
##   contract   features_near(lv, pos, r) and animals_near(lv, pos, r) (docs/cloud/u/PLAN.md).
## Per player slot (lv.local_slot); saved state in the session's WaysideLog. No raw RNG: RealmRng only.

const _JourneyKnobs := preload("res://core/journey_knobs.gd")

const PROVIDER := "wayside"
const ID_PREFIX := "wayside:"
const ANIMAL_PREFIX := "wayside_animal:"
const TELEPORT_M := 20.0
const NEST_DOC := "surfacing/wild_nests.json"
## The scene list is looked at this often (s); bodies are posed at most this often (s).
const THINK_S := 0.5
const POSE_S := 0.1

var last_outcome: Dictionary = {}
var toast_log: Array[String] = []
var recomputes := 0

var _sites: Array = []
var _roads: Dictionary = {}
var _junctions: Array = []
var _others: Array = []         # the country's other settlements, Vector3(x, z, radius)
var _grounds_of: Array = []     # the plan (ValleyPlaces.plan_list) whose grounds the sites keep clear of
var _for_world := 0
var _res: Dictionary = {}
var _res_key := ""
var _facts: Dictionary = {}
var _facts_key := ""
var _bodies: Dictionary = {}      # scene id -> {root: Node3D, rigs: Array, anims: Array, req: int}
var _think := 0.0
var _pose_acc := 0.0
var _t := 0.0
var _card: InteractionCardPresenter = null
var _open: Dictionary = {}
var _last_pos: Dictionary = {}    # slot -> Vector3
var _next_check: Dictionary = {}  # slot -> walked_m of the next animal check
var _crossings: Dictionary = {}   # slot -> Array of {herd, species, born, pos, draw, seen}
var _lv_ref: WeakRef = null
var _style: RigStyle = null


# ------------------------------------------------------------------ the world under the player

static func _slot(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return int(lv.get(&"local_slot")) if lv != null else 0


static func _session(lv: Node) -> Object:
	var zzt := Time.get_ticks_usec()
	return lv.get(&"session") if lv != null else null


static func _seed(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _seed:75")
	return int(s.get(&"world_seed")) if s != null else 1


static func day_of(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var ad: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "wayside_life.gd day_of:80")
	if ad is Object and ad != null and is_instance_valid(ad):
		var clk: Variant = (ad as Object).get(&"clock")
		if clk is ValleyClock:
			return (clk as ValleyClock).day()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd day_of:84")
	return int(WildEncounters.now_min(lv) / 1440.0)


static func knob_of(lv: Node, key: String, d: float) -> float:
	var zzt := Time.get_ticks_usec()
	var ov: Dictionary = _JourneyKnobs.overrides_of(_session(lv))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd knob_of:89")
	return float(ov.get(key, d))


func roads(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_ensure_sites(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd roads:94")
	return _roads


func sites(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	_ensure_sites(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd sites:99")
	return _sites


func _ensure_sites(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var w: Object = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_sites:104")
	var wid := w.get_instance_id() if w != null else 0
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_sites:105")
	var pl := _places(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_sites:106")
	var plan: Array = pl.plan_list if pl != null else []
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_sites:107")
	if wid == _for_world and not _roads.is_empty() and is_same(plan, _grounds_of):
		return
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_sites:109")
	_grounds_of = plan
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_sites:110")
	_for_world = wid
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_sites:111")
	_roads.clear()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_sites:112")
	_sites.clear()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_sites:113")
	_res_key = ""
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_sites:114")
	var d := WaysideModel.doc()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_sites:115")
	var wr: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_sites:116")
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_sites:117")
	var wp: Object = vl.provider("wild") if vl != null else null
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_sites:118")
	if wp != null and wp.has_method(&"roads"):
		wr = wp.call(&"roads", lv)
		_junctions = wp.call(&"junctions", lv)
	else:
		var wild := WildEncounters.new()
		wr = wild.roads(lv)
		_junctions = wild.junctions(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_sites:125")
	var rb: Dictionary = WildEncounterDirector.doc().get("road_biomes", {})
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_sites:126")
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_sites:127")
	var hb := String(s.call(&"active_hamlet_biome")) if s != null and s.has_method(&"active_hamlet_biome") else "temperate_meadow"
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_sites:128")
	for id: String in wr.keys():
		var r: Dictionary = wr[id]
		_roads[id] = {"pts": r["pts"], "cum": r["cum"], "s0": float(r.get("s0", 0.0)), "s1": float(r.get("s1", 0.0)),
			"klass": String(r.get("klass", "")), "biome": String(rb.get(id, hb))}
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_sites:132")
	var anchors: Array = []
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_sites:133")
	var ls: Object = w.get(&"landscape") if w != null else null
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_sites:134")
	var site_plan: Variant = ls.get(&"site_plan") if ls != null else null
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_sites:135")
	var grammar: Variant = (site_plan as Object).get(&"grammar") if site_plan is Object else null
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_sites:136")
	if grammar is Object and (grammar as Object).has_method(&"get_vignette_anchors"):
		anchors = (grammar as Object).call(&"get_vignette_anchors")
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_sites:138")
	var water := Callable()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_sites:139")
	if ls != null and ls.has_method(&"_query_river_info"):
		water = func(x: float, z: float) -> float: return float((ls.call(&"_query_river_info", x, z) as Vector2).x)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_sites:141")
	_others = _other_towns(w)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_sites:142")
	_sites = WaysideModel.sites_for(d, _roads, anchors, water, _junctions, Vector2.ZERO, _others, grounds_of(pl))


static func _places(lv: Node) -> ValleyPlaces:
	var zzt := Time.get_ticks_usec()
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _places:147")
	return vl.provider("places") as ValleyPlaces if vl != null else null


## Every wild place's own ground as the road's scenes see it, Vector3(x, z, radius).
static func grounds_of(pl: ValleyPlaces) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "wayside_life.gd grounds_of:153")
	if pl != null:
		for p: Dictionary in pl.plan_list:
			out.append(ground_of(p, pl.reach_of(String(p["id"]))))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd grounds_of:156")
	return out


## One place's ground: as far as its own prompt reaches (or its body stands) and a scene's prompt beyond that, so the two never
## offer themselves to the same man at the same spot.
static func ground_of(p: Dictionary, reach_m: float) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var at: Vector3 = p["pos"]
	zzt = LoadTrace.zz(zzt, "wayside_life.gd ground_of:163")
	return Vector3(at.x, at.z, maxf(reach_m, float(p.get("radius", 0.0))) + scene_reach_m())


## How far from its spot a scene by the road is offered.
static func scene_reach_m() -> float:
	var zzt := Time.get_ticks_usec()
	return float(WaysideModel.dens(WaysideModel.doc()).get("reach_m", 4.5)) + 2.5


## The country's settlements besides the walked one, Vector3(x, z, radius); [] with the country off.
static func _other_towns(w: Object) -> Array:
	var zzt := Time.get_ticks_usec()
	var reg: Variant = w.get(&"region") if w != null else null
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _other_towns:174")
	var design: Variant = (reg as Object).get(&"design") if reg is Object and is_instance_valid(reg) else null
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _other_towns:175")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _other_towns:176")
	if design is Object:
		for rec: Dictionary in ((design as Object).get(&"settlement_recs") as Array):
			var c: Vector2 = rec["pos"]
			out.append(Vector3(c.x, c.y, float(rec.get("radius", 54.0))))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _other_towns:180")
	return out


## The facts the scenes are drawn from: the day, the hour block, the season, war, a fair, deaths, executions, traces.
func world_facts(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d := WaysideModel.doc()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd world_facts:186")
	var day := day_of(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd world_facts:187")
	var hour := WildEncounters.hour_of(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd world_facts:188")
	var key := "%d" % day
	zzt = LoadTrace.zz(zzt, "wayside_life.gd world_facts:189")
	if _facts_key != key:
		_facts_key = key
		_facts = _read_facts(lv, d, day)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd world_facts:192")
	var f := _facts.duplicate()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd world_facts:193")
	f["hour"] = hour
	zzt = LoadTrace.zz(zzt, "wayside_life.gd world_facts:194")
	f["sky_asks"] = String(WeatherActs.shelter(_session(lv)))      # cloud WE: "", "wet" or "hard"
	zzt = LoadTrace.zz(zzt, "wayside_life.gd world_facts:195")
	f["knob"] = WaysideModel.clamp_knob(d, knob_of(lv, String(WaysideModel.dens(d).get("knob_key", "travel.wayside_life")), 1.0))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd world_facts:196")
	if lv.has_meta(&"wayside_facts"):         # a test or the dev overlay pins facts (war, fair, season)
		f.merge(lv.get_meta(&"wayside_facts") as Dictionary, true)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd world_facts:198")
	return f


func _read_facts(lv: Node, d: Dictionary, day: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _read_facts:203")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _read_facts:204")
	var read := WildWorldRead.read(s, slot, {"on_road": true}, {"hour": 12.0, "now_min": float(day) * 1440.0}, {}, WildEncounterDirector.doc())
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _read_facts:205")
	var facts: Dictionary = read["facts"]
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _read_facts:206")
	var ctx: Dictionary = read["ctx"]
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _read_facts:207")
	var season := String(ctx.get("season", "summer"))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _read_facts:208")
	var war := float(facts.get("war", 0.0)) * maxf(0.5, float(facts.get("armies_near", 0.0)))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _read_facts:209")
	var uq: Dictionary = d.get("uniques", {})
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _read_facts:210")
	var fair := posmod(day, maxi(1, int(uq.get("fair_every_days", 10)))) == int(uq.get("fair_offset", 3)) \
		and season in (uq.get("fair_seasons", []) as Array) and war <= 0.0
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _read_facts:212")
	var ch: Object = s.get(&"chronicle") if s != null else null
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _read_facts:213")
	var deaths: Array = []
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _read_facts:214")
	var condemned: Array = []
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _read_facts:215")
	var traces: Array = []
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _read_facts:216")
	var tick := int(ch.call(&"get_tick")) if ch != null and ch.has_method(&"get_tick") else 0
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _read_facts:217")
	var sid := int(s.get(&"active_settlement_id")) if s != null else 0
	# The valley's own people: deaths and executions in Belorgard's PersonStore.
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _read_facts:219")
	var dl: Object = s.get(&"deeds") if s != null else null
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _read_facts:220")
	var store: Object = dl.get(&"store") if dl != null else null
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _read_facts:221")
	if store != null and store.has_method(&"events_since"):
		var ev_all: Dictionary = store.get(&"events")
		for kind: String in ["Death", "Execution"]:
			var ids: PackedInt64Array = store.call(&"events_since", 0, {"kind": kind}, 4096)
			for i in range(ids.size() - 1, -1, -1):
				var ev: Dictionary = ev_all.get(ids[i], {})
				var age_days := (tick - int(ev.get("tick", 0))) / 1440
				var lim := int(uq.get("funeral_days" if kind == "Death" else "hanging_days", 6))
				if age_days > lim or (ev.get("actors", []) as Array).is_empty():
					continue
				var pid := int(((ev["actors"] as Array)[0] as Array)[0])
				var nm := String(store.call(&"display_name", pid))
				if kind == "Death":
					deaths.append({"name": nm, "how": String(uq.get("dead_how_chronicle", ""))})
				else:
					condemned.append({"name": nm, "crime": WaysideModel.fill(d, String(uq.get("condemned_crime", "")), {"crime": String(ev.get("subkind", "their crimes"))})})
				if deaths.size() + condemned.size() > 6:
					break
	# A highwayman taken on the roads, while outlaws haunt them.
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _read_facts:240")
	if condemned.is_empty() and float(facts.get("bandit_lairs_near", 0.0)) > 0.0:
		var every := maxi(1, int(uq.get("hanging_every_days", 12)))
		if posmod(day + _seed(lv), every) == 0:
			var names: Array = uq.get("outlaw_names", ["an outlaw"])
			condemned.append({"name": String(names[posmod(day / every + _seed(lv), names.size())]), "crime": String(uq.get("outlaw_crime", ""))})
	# History near the town (the Chronicle's positioned events and sites).
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _read_facts:246")
	if ch != null and ch.has_method(&"get_poi_events"):
		var home: Dictionary = {"id": sid}
		for st_v: Variant in ch.call(&"get_settlements"):
			if st_v is Dictionary and int((st_v as Dictionary).get("id", -1)) == sid:
				home = {"id": sid, "x": int((st_v as Dictionary).get("x", 0)), "z": int((st_v as Dictionary).get("z", 0))}
		var year := int(ch.call(&"get_year")) if ch.has_method(&"get_year") else tick / 518400
		traces = WaysideModel.traces_from(d, ch.call(&"get_poi_events"), ch.call(&"get_sites"), home, year)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _read_facts:253")
	return {"seed": _seed(lv), "day": day, "season": season, "war": clampf(war, 0.0, 1.0), "fair": fair,
		"deaths": deaths, "condemned": condemned, "traces": traces, "road_names": WildEncounterDirector.doc().get("road_names", {})}


## The scenes now (recomputed when the hour block, the day or the facts change).
func scenes_now(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	_ensure_sites(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd scenes_now:260")
	var d := WaysideModel.doc()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd scenes_now:261")
	var f := world_facts(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd scenes_now:262")
	var block := int(floor(float(f["hour"]) / maxf(1.0, float(WaysideModel.dens(d).get("block_h", 2)))))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd scenes_now:263")
	var key := "%d|%d|%s|%.2f|%s|%.2f|%d|%d|%s|%s" % [int(f["day"]), block, String(f["season"]), float(f["war"]), str(f["fair"]), float(f["knob"]),
		(f["deaths"] as Array).size(), (f["condemned"] as Array).size(), str(lv.get_meta(&"wayside_facts", {})), String(f["sky_asks"])]
	zzt = LoadTrace.zz(zzt, "wayside_life.gd scenes_now:265")
	if key != _res_key:
		_res_key = key
		_res = WaysideModel.scenes(d, _sites, _roads, f)
		recomputes += 1
	zzt = LoadTrace.zz(zzt, "wayside_life.gd scenes_now:269")
	return _res.get("scenes", [])


func scene_by_id(lv: Node, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for sc: Dictionary in scenes_now(lv):
		if String(sc["id"]) == id:
			return sc
	zzt = LoadTrace.zz(zzt, "wayside_life.gd scene_by_id:276")
	return {}


func _ground_v3(lv: Node, p: Vector2) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return Vector3(p.x, WildEncounters._ground(lv, p.x, p.y, 0.0), p.y)


# ------------------------------------------------------------------ the contract (PLAN.md)

## Scenes within `radius_m` of `pos`: [{id, kind, trace_kind, pos: Vector3, people, road}].
func features_near(lv: Node, pos: Vector3, radius_m: float) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "wayside_life.gd features_near:288")
	for sc: Dictionary in scenes_now(lv):
		var p: Vector2 = sc["pos"]
		if p.distance_to(Vector2(pos.x, pos.z)) <= radius_m:
			out.append({"id": String(sc["id"]), "kind": String(sc["kind"]), "trace_kind": String(sc["trace_kind"]),
				"pos": _ground_v3(lv, p), "people": int(sc["people"]), "road": String(sc["road"])})
	zzt = LoadTrace.zz(zzt, "wayside_life.gd features_near:293")
	return out


## Wild animals within `radius_m` of `pos`, by herd: [{id, species, pos: Vector3, count, state, crossing}].
func animals_near(lv: Node, pos: Vector3, radius_m: float) -> Array:
	var zzt := Time.get_ticks_usec()
	var wl := _wildlife(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd animals_near:299")
	if wl == null:
		return []
	zzt = LoadTrace.zz(zzt, "wayside_life.gd animals_near:301")
	var herds: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "wayside_life.gd animals_near:302")
	var p2 := Vector2(pos.x, pos.z)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd animals_near:303")
	for a: WildlifeHerds.Animal in wl.animals:
		if a.pos.distance_to(p2) > radius_m:
			continue
		if not herds.has(a.herd):
			herds[a.herd] = {"id": "herd:%d" % a.herd, "kind": a.species, "species": a.species, "pos": Vector3(a.pos.x, a.y, a.pos.y), "count": 0,
				"state": ["graze", "wary", "flee"][clampi(a.state, 0, 2)], "crossing": a.cell == -1}
		herds[a.herd]["count"] = int(herds[a.herd]["count"]) + 1
	zzt = LoadTrace.zz(zzt, "wayside_life.gd animals_near:310")
	var out: Array = herds.values()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd animals_near:311")
	out.sort_custom(func(u: Dictionary, v: Dictionary) -> bool: return String(u["id"]) < String(v["id"]))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd animals_near:312")
	return out


static func _wildlife(lv: Node) -> WildlifeHerds:
	var zzt := Time.get_ticks_usec()
	var ad: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _wildlife:317")
	if ad is Object and ad != null and is_instance_valid(ad):
		var wl: Variant = (ad as Object).get(&"wildlife")
		if wl is WildlifeHerds and is_instance_valid(wl):
			return wl as WildlifeHerds
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _wildlife:321")
	return null


# ------------------------------------------------------------------ ValleyLife provider

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var d := WaysideModel.doc()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd interact_candidates:328")
	var dd := WaysideModel.dens(d)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd interact_candidates:329")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "wayside_life.gd interact_candidates:330")
	var p2 := Vector2(pos.x, pos.z)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd interact_candidates:331")
	for sc: Dictionary in scenes_now(lv):
		var sp: Vector2 = sc["pos"]
		var crowd := bool(sc["unique"])
		var reach := float(dd.get("watch_reach_m", 14.0)) if crowd else scene_reach_m()
		if sp.distance_to(p2) > reach + 1.0:
			continue
		var cp := _ground_v3(lv, sp)
		if crowd:
			cp.y = pos.y        # a crowd is watched from where you stand, up or down the slope
		out.append({"id": String(sc["id"]), "pos": cp, "reach": reach, "fixed": true})
	zzt = LoadTrace.zz(zzt, "wayside_life.gd interact_candidates:341")
	for c: Dictionary in _crossings.get(_slot(lv), []):
		var cp := _herd_centre(lv, int(c["herd"]))
		if cp == Vector3.INF:
			continue
		out.append({"id": ANIMAL_PREFIX + str(int(c["herd"])), "pos": Vector3(cp.x, pos.y, cp.z),
			"reach": float(WaysideAnimals.adoc(d).get("watch_reach_m", 30.0)), "fixed": false})
	zzt = LoadTrace.zz(zzt, "wayside_life.gd interact_candidates:347")
	return out


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var id := String(t.get("id", ""))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd interact_prompt:352")
	var d := WaysideModel.doc()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd interact_prompt:353")
	if id.begins_with(ANIMAL_PREFIX):
		var c := _crossing_of(lv, int(id.trim_prefix(ANIMAL_PREFIX)))
		if c.is_empty():
			return ""
		return WaysideModel.fill(d, String((WaysideAnimals.adoc(d).get("words", {}) as Dictionary).get("prompt", "")), {"name": String((c["draw"] as Dictionary)["name"])})
	zzt = LoadTrace.zz(zzt, "wayside_life.gd interact_prompt:358")
	var sc := scene_by_id(lv, id)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd interact_prompt:359")
	if sc.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "wayside_life.gd interact_prompt:361")
	if String(sc["kind"]) == "trace":
		return String((_trace_doc(String(sc["trace_kind"]))).get("prompt", ""))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd interact_prompt:363")
	return String(((d.get("kinds", {}) as Dictionary).get(String(sc["kind"]), {}) as Dictionary).get("prompt", ""))


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var id := String(t.get("id", ""))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd use_interact_target:368")
	if id.begins_with(ANIMAL_PREFIX):
		return not watch_animals(lv, int(id.trim_prefix(ANIMAL_PREFIX))).is_empty()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd use_interact_target:370")
	var sc := scene_by_id(lv, id)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd use_interact_target:371")
	if sc.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "wayside_life.gd use_interact_target:373")
	open_card(lv, sc)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd use_interact_target:374")
	return true


func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_lv_ref = weakref(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd on_valley_tick:379")
	var pa: Variant = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "wayside_life.gd on_valley_tick:380")
	if _session(lv) == null or not (pa is Node3D) or not is_instance_valid(pa):
		return
	zzt = LoadTrace.zz(zzt, "wayside_life.gd on_valley_tick:382")
	_t += dt
	zzt = LoadTrace.zz(zzt, "wayside_life.gd on_valley_tick:383")
	var pos: Vector3 = (pa as Node3D).global_position
	zzt = LoadTrace.zz(zzt, "wayside_life.gd on_valley_tick:384")
	_tick_animals(lv, pos, dt)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd on_valley_tick:385")
	_think -= dt
	zzt = LoadTrace.zz(zzt, "wayside_life.gd on_valley_tick:386")
	if _think <= 0.0:
		_think = THINK_S
		_announce(lv, pos)
		_sync_bodies(lv, pos)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd on_valley_tick:390")
	_pose_acc += dt
	zzt = LoadTrace.zz(zzt, "wayside_life.gd on_valley_tick:391")
	if _pose_acc >= POSE_S:
		_pose_bodies(_pose_acc)
		_pose_acc = 0.0


# ------------------------------------------------------------------ the card

static func _looks() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return WaysideModel.doc().get("looks", {}) as Dictionary


static func _trace_doc(tk: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ((WaysideModel.doc().get("traces", {}) as Dictionary).get("kinds", {}) as Dictionary).get(tk, {})


func _vars(lv: Node, sc: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var v: Dictionary = (sc["vars"] as Dictionary).duplicate()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _vars:408")
	var rn: Dictionary = WildEncounterDirector.doc().get("road_names", {})
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _vars:409")
	v["road"] = String(rn.get(String(sc["road"]), rn.get("", "")))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _vars:410")
	return v


func open_card(lv: Node, sc: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d := WaysideModel.doc()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd open_card:415")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd open_card:416")
	var w: Dictionary = d.get("words", {})
	zzt = LoadTrace.zz(zzt, "wayside_life.gd open_card:417")
	var v := _vars(lv, sc)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd open_card:418")
	var title := ""
	zzt = LoadTrace.zz(zzt, "wayside_life.gd open_card:419")
	var body := ""
	zzt = LoadTrace.zz(zzt, "wayside_life.gd open_card:420")
	var choice_ids: Array = []
	zzt = LoadTrace.zz(zzt, "wayside_life.gd open_card:421")
	var kind := String(sc["kind"])
	zzt = LoadTrace.zz(zzt, "wayside_life.gd open_card:422")
	var f := world_facts(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd open_card:423")
	if kind == "trace":
		var td := _trace_doc(String(sc["trace_kind"]))
		title = String(td.get("title", ""))
		body = WaysideModel.fill(d, String(td.get("body", "")), v)
		choice_ids = ["leave"]
	else:
		var spec: Dictionary = (d.get("kinds", {}) as Dictionary).get(kind, {})
		title = String(spec.get("title", kind))
		var night := WaysideModel.is_night(d, float(f["hour"]))
		var bk := "body_night" if night and spec.has("body_night") else "body_day"
		if spec.has("body_" + String(f["season"])):
			bk = "body_" + String(f["season"])
		body = WaysideModel.fill(d, String(spec.get(bk, spec.get("body_day", ""))), v)
		choice_ids = spec.get("choices", ["leave"])
	zzt = LoadTrace.zz(zzt, "wayside_life.gd open_card:437")
	var cd: Dictionary = d.get("choices", {})
	zzt = LoadTrace.zz(zzt, "wayside_life.gd open_card:438")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "wayside_life.gd open_card:439")
	for c_v: Variant in choice_ids:
		var c := String(c_v)
		var cs: Dictionary = cd.get(c, {})
		choices.append({"id": c, "text": String(cs.get("label", c)), "hint": String(cs.get("hint", "")), "enabled": true})
	zzt = LoadTrace.zz(zzt, "wayside_life.gd open_card:443")
	var hour := float(f["hour"])
	zzt = LoadTrace.zz(zzt, "wayside_life.gd open_card:444")
	var facts: Array = [
		{"k": String(w.get("fact_where", "")), "v": String(v.get("road", ""))},
		{"k": String(w.get("fact_hour", "")), "v": "%02d:%02d" % [int(hour), int(fmod(hour, 1.0) * 60.0)]},
		{"k": String(w.get("fact_season", "")), "v": String((w.get("seasons", {}) as Dictionary).get(String(f["season"]), ""))},
	]
	zzt = LoadTrace.zz(zzt, "wayside_life.gd open_card:449")
	if int(sc["people"]) > 0:
		facts.append({"k": String(w.get("fact_people", "")), "v": str(int(sc["people"]))})
	zzt = LoadTrace.zz(zzt, "wayside_life.gd open_card:451")
	_open = {"id": String(sc["id"]), "slot": slot}
	zzt = LoadTrace.zz(zzt, "wayside_life.gd open_card:452")
	var lg := WaysideLog.of(_session(lv))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd open_card:453")
	var seen: Dictionary = lg.slot(slot)["seen"]
	zzt = LoadTrace.zz(zzt, "wayside_life.gd open_card:454")
	if not seen.has(String(sc["id"])):
		seen[String(sc["id"])] = int(f["day"])
		_journal(lv, title + ": " + body)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd open_card:457")
	_ensure_card(lv, slot)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd open_card:458")
	return _card.present({"title": title, "subtitle": String(v.get("road", "")), "body": body, "facts": facts, "choices": choices,
		"show_hints": true, "realm_material": "manuscript"})


func _ensure_card(lv: Node, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "WaysideCard"
		lv.add_child(_card)
		_card.choice_selected.connect(func(id: String) -> void: choose(lv, id))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _ensure_card:468")
	_card.bind(lv.get(&"hud_orchestrator"), slot)


func is_card_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _card != null and is_instance_valid(_card) and _card.is_open()


## The player's answer to the open scene. Returns {ok, choice, text, minutes, heal, pay, line}.
func choose(lv: Node, choice_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sc := scene_by_id(lv, String(_open.get("id", "")))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd choose:478")
	if sc.is_empty():
		return {"ok": false, "error": "nothing open"}
	zzt = LoadTrace.zz(zzt, "wayside_life.gd choose:480")
	var kind := String(sc["kind"])
	zzt = LoadTrace.zz(zzt, "wayside_life.gd choose:481")
	var allowed: Array = ["leave"] if kind == "trace" else ((WaysideModel.doc().get("kinds", {}) as Dictionary).get(kind, {}) as Dictionary).get("choices", [])
	zzt = LoadTrace.zz(zzt, "wayside_life.gd choose:482")
	if not (choice_id in allowed):
		return {"ok": false, "error": "no such choice"}
	zzt = LoadTrace.zz(zzt, "wayside_life.gd choose:484")
	if _card != null and is_instance_valid(_card) and _card.is_open():
		_card.dismiss()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd choose:486")
	var out := resolve(lv, sc, choice_id)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd choose:487")
	last_outcome = out
	zzt = LoadTrace.zz(zzt, "wayside_life.gd choose:488")
	if String(out.get("text", "")) != "":
		_toast(lv, String(out["text"]))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd choose:490")
	return out


func resolve(lv: Node, sc: Dictionary, choice_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d := WaysideModel.doc()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd resolve:495")
	var w: Dictionary = d.get("words", {})
	zzt = LoadTrace.zz(zzt, "wayside_life.gd resolve:496")
	var cs: Dictionary = (d.get("choices", {}) as Dictionary).get(choice_id, {})
	zzt = LoadTrace.zz(zzt, "wayside_life.gd resolve:497")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd resolve:498")
	var lg := WaysideLog.of(_session(lv))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd resolve:499")
	var day := day_of(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd resolve:500")
	var v := _vars(lv, sc)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd resolve:501")
	var out := {"ok": true, "choice": choice_id, "kind": String(sc["kind"]), "scene": String(sc["id"]), "text": "", "minutes": 0, "heal": 0.0, "pay": 0, "line": ""}
	zzt = LoadTrace.zz(zzt, "wayside_life.gd resolve:502")
	var key := "%s|%s" % [choice_id, String(sc["site"])]
	zzt = LoadTrace.zz(zzt, "wayside_life.gd resolve:503")
	if bool(cs.get("once_a_day", false)) and lg.used_today(slot, key, day):
		out["ok"] = false
		out["text"] = String(w.get("helped_already" if choice_id == "help" else "rested_already", ""))
		return out
	zzt = LoadTrace.zz(zzt, "wayside_life.gd resolve:507")
	match choice_id:
		"rest", "pray", "drink":
			out["text"] = String(w.get({"rest": "rested", "pray": "prayed", "drink": "drank"}[choice_id], ""))
		"help":
			out["pay"] = int(cs.get("pay", 0))
			_pay(lv, int(out["pay"]))
			out["text"] = WaysideModel.fill(d, String(w.get("helped", "")), {"pay": out["pay"]})
		"browse":
			out["text"] = String(w.get("browsed", ""))
		"respect":
			out["text"] = WaysideModel.fill(d, String(w.get("respected", "")), v)
		"watch":
			out["text"] = WaysideModel.fill(d, String(w.get("watched", "")), v)
			_hear(lv, sc, "hanging_watched")
		"turn_away":
			out["text"] = String(w.get("turned_away", ""))
		"talk", "ask":
			out["line"] = tell(lv, sc)
			out["text"] = out["line"]
		"leave":
			pass
	zzt = LoadTrace.zz(zzt, "wayside_life.gd resolve:528")
	if bool(cs.get("once_a_day", false)):
		lg.mark_used(slot, key, day)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd resolve:530")
	if String(cs.get("bless", "")) != "":     # cloud CT: the day's blessing, one a day at whichever shrine (TownBlessing)
		out["blessing"] = TownBlessing.pray(lv, String(cs["bless"]))
		out["text"] = (String(out["text"]) + " " + String((out["blessing"] as Dictionary)["text"])).strip_edges()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd resolve:533")
	var mins := int(cs.get("minutes", 0))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd resolve:534")
	if mins > 0:
		out["minutes"] = pass_minutes(lv, mins)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd resolve:536")
	var heal := float(cs.get("heal", 0.0))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd resolve:537")
	if heal > 0.0:
		out["heal"] = _heal(lv, heal)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd resolve:539")
	lg.add(slot, "log", {"kind": String(sc["kind"]), "scene": String(sc["id"]), "choice": choice_id, "day": day, "text": String(out["text"])})
	zzt = LoadTrace.zz(zzt, "wayside_life.gd resolve:540")
	return out


## What someone at the scene says: the "rumours" provider's tell when there is one, else the role's own line.
func tell(lv: Node, sc: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var d := WaysideModel.doc()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd tell:546")
	var spec: Dictionary = (d.get("kinds", {}) as Dictionary).get(String(sc["kind"]), {})
	zzt = LoadTrace.zz(zzt, "wayside_life.gd tell:547")
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd tell:548")
	var rp: Object = vl.provider("rumours") if vl != null else null
	zzt = LoadTrace.zz(zzt, "wayside_life.gd tell:549")
	if rp != null and rp.has_method(&"tell"):
		var f := world_facts(lv)
		var teller := {"kind": String(spec.get("teller", "traveller")), "id": "%s:%d" % [String(sc["id"]), int(f["day"])],
			"pos": _ground_v3(lv, sc["pos"]), "name": "", "from_place": "", "to_place": ""}
		var r: Variant = rp.call(&"tell", lv, teller)
		if r is Dictionary and String((r as Dictionary).get("line", "")) != "":
			return String((r as Dictionary)["line"])
	zzt = LoadTrace.zz(zzt, "wayside_life.gd tell:556")
	var w: Dictionary = d.get("words", {})
	zzt = LoadTrace.zz(zzt, "wayside_life.gd tell:557")
	var lines: Array = (w.get("lines", {}) as Dictionary).get(String(spec.get("role", "")), [])
	zzt = LoadTrace.zz(zzt, "wayside_life.gd tell:558")
	if lines.is_empty():
		return String(w.get("line_default", ""))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd tell:560")
	return String(lines[posmod(day_of(lv) + RealmRng.hash_string(String(sc["id"])) % 97, lines.size())])


## Runs the living clock on by `minutes` (the sky follows), as a night's rest does. Returns the minutes passed.
func pass_minutes(lv: Node, minutes: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd pass_minutes:566")
	var ch: Object = s.get(&"chronicle") if s != null else null
	zzt = LoadTrace.zz(zzt, "wayside_life.gd pass_minutes:567")
	if ch == null or minutes <= 0:
		return 0
	zzt = LoadTrace.zz(zzt, "wayside_life.gd pass_minutes:569")
	return int(ValleyOrientation.pass_minutes(lv, minutes).get("advanced_min", 0))


func _heal(lv: Node, share: float) -> float:
	var zzt := Time.get_ticks_usec()
	var actor := lv.get(&"player_actor") as RigActor
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _heal:574")
	if actor == null or not is_instance_valid(actor) or actor.vitals == null:
		return 0.0
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _heal:576")
	var vt := actor.vitals
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _heal:577")
	var before := vt.hp
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _heal:578")
	vt.hp = clampf(vt.hp + share * vt.max_hp, 1.0, vt.max_hp)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _heal:579")
	return vt.hp - before


func _pay(lv: Node, cp: int) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _pay:584")
	var sf: Object = s.get(&"surfaces") if s != null else null
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _pay:585")
	if cp == 0 or sf == null or not bool(sf.call(&"has_player", _slot(lv))):
		return
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _pay:587")
	sf.call(&"credit_coin", _slot(lv), cp)  # theme-lint: ok (existing one-purse API name)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _pay:588")
	var mirror: Variant = s.get(&"purse")  # theme-lint: ok (existing one-purse API name)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _pay:589")
	if mirror is Object and mirror != null:
		(mirror as Object).call(&"reconcile", _slot(lv))


func _journal(lv: Node, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _journal:595")
	var sf: Object = s.get(&"surfaces") if s != null else null
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _journal:596")
	if sf == null or not bool(sf.call(&"has_player", _slot(lv))):
		return
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _journal:598")
	sf.call(&"submit", _slot(lv), &"add_journal", {"kind": &"road", "title": String((WaysideModel.doc().get("words", {}) as Dictionary).get("journal_title", "")), "body": text})
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _journal:599")
	sf.call(&"flush")


func _rumour(lv: Node, rid: String, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _rumour:604")
	var ql: Object = s.get(&"quest_log") if s != null else null
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _rumour:605")
	if ql != null and ql.has_method(&"record_rumor") and text != "":
		ql.call(&"record_rumor", _slot(lv), {"rumor_id": rid, "settlement_id": int(s.get(&"active_settlement_id")), "tick": WildEncounters._tick(s), "text": text})


## Something the player saw that others will talk of: the rumour list, and the "rumours" provider's hear_event once.
func _hear(lv: Node, sc: Dictionary, what: String) -> void:
	var zzt := Time.get_ticks_usec()
	var lg := WaysideLog.of(_session(lv))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _hear:612")
	var heard: Array = lg.slot(_slot(lv))["heard"]
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _hear:613")
	var hid := "%s|%d" % [String(sc["id"]), day_of(lv)]
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _hear:614")
	if hid in heard:
		return
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _hear:616")
	heard.append(hid)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _hear:617")
	if heard.size() > 64:
		lg.slot(_slot(lv))["heard"] = heard.slice(heard.size() - 64)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _hear:619")
	var d := WaysideModel.doc()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _hear:620")
	var w: Dictionary = d.get("words", {})
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _hear:621")
	var v := _vars(lv, sc)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _hear:622")
	var key := "rumour_" + String(sc["kind"])
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _hear:623")
	var text := WaysideModel.fill(d, String(w.get(key, "")), v)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _hear:624")
	if text != "":
		_rumour(lv, "wayside:%s" % hid, text)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _hear:626")
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _hear:627")
	var rp: Object = vl.provider("rumours") if vl != null else null
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _hear:628")
	if rp != null and rp.has_method(&"hear_event"):
		rp.call(&"hear_event", lv, {"kind": String(sc["kind"]), "what": what, "pos": _ground_v3(lv, sc["pos"]), "text": text,
			"id": hid, "tick": WildEncounters._tick(_session(lv)), "source": PROVIDER})


func _toast(lv: Node, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	if text == "":
		return
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _toast:636")
	toast_log.append(text)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _toast:637")
	if toast_log.size() > 24:
		toast_log.remove_at(0)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _toast:639")
	var hud: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _toast:640")
	if hud is Object and hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)


## A fair, a funeral or a hanging within sight is announced once a day (toast); a hanging seen is heard of.
func _announce(lv: Node, pos: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var d := WaysideModel.doc()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _announce:647")
	var w: Dictionary = d.get("words", {})
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _announce:648")
	var p2 := Vector2(pos.x, pos.z)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _announce:649")
	var lg := WaysideLog.of(_session(lv))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _announce:650")
	var seen: Dictionary = lg.slot(_slot(lv))["seen"]
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _announce:651")
	for sc: Dictionary in scenes_now(lv):
		if not bool(sc["unique"]) or (sc["pos"] as Vector2).distance_to(p2) > 45.0:
			continue
		var key := "near|%s|%d" % [String(sc["id"]), day_of(lv)]
		if seen.has(key):
			continue
		seen[key] = day_of(lv)
		var kind := String(sc["kind"])
		_toast(lv, WaysideModel.fill(d, String(w.get("toast_" + kind, "")), _vars(lv, sc)))
		if kind == "hanging" or kind == "funeral":
			_hear(lv, sc, kind + "_seen")
			WorldSound.tell(lv, "death", pos)      # cloud AU: the bell tolls


# ------------------------------------------------------------------ bodies (only when the valley draws)

func _visuals(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var ad: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _visuals:669")
	return ad is Object and ad != null and is_instance_valid(ad) and bool((ad as Object).get(&"visuals")) and (ad as Object).get(&"rigs") != null


func _sync_bodies(lv: Node, pos: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var d := WaysideModel.doc()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _sync_bodies:674")
	var dd := WaysideModel.dens(d)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _sync_bodies:675")
	var p2 := Vector2(pos.x, pos.z)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _sync_bodies:676")
	var want: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _sync_bodies:677")
	var vis := _visuals(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _sync_bodies:678")
	for sc: Dictionary in scenes_now(lv):
		if (sc["pos"] as Vector2).distance_to(p2) <= float(dd.get("draw_m", 95.0)):
			want[String(sc["id"])] = sc
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _sync_bodies:681")
	for id: String in _bodies.keys():
		var b: Dictionary = _bodies[id]
		var sc_v: Variant = want.get(id, null)
		var far := true
		if sc_v != null:
			far = false
		else:
			var root: Node3D = b["root"]
			far = root == null or not is_instance_valid(root) or Vector2(root.global_position.x, root.global_position.z).distance_to(p2) > float(dd.get("hide_m", 115.0)) \
				or _res_key != String(b["key"])
		if far:
			_free_body(b)
			_bodies.erase(id)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _sync_bodies:694")
	if not vis:
		return
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _sync_bodies:696")
	var ad: Object = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _sync_bodies:697")
	var rigs: CrowdRigFactory = ad.get(&"rigs")
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _sync_bodies:698")
	for id: String in want.keys():
		if not _bodies.has(id):
			_bodies[id] = _make_body(lv, want[id])
		_fill_body(lv, _bodies[id], want[id], rigs)


func _make_body(lv: Node, sc: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var root := Node3D.new()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _make_body:706")
	root.name = "Wayside_" + String(sc["site"]).replace(":", "_")
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _make_body:707")
	lv.add_child(root)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _make_body:708")
	root.global_position = _ground_v3(lv, sc["pos"])
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _make_body:709")
	var d := WaysideModel.doc()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _make_body:710")
	if String(sc["kind"]) == "trace":
		_trace_marker(root, String(sc["trace_kind"]))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _make_body:712")
	if String(sc["kind"]) == "charcoal" or bool(sc["fire"]) or String(sc["trace_kind"]) == "burned_camp":
		_smoke(root, String(sc["kind"]) == "charcoal")
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _make_body:714")
	if bool(sc["fire"]):
		var fire := OmniLight3D.new()
		var fl: Array = _looks().get("fire_light", [1, 1, 1])
		fire.light_color = Color(float(fl[0]), float(fl[1]), float(fl[2]))
		fire.light_energy = 1.6
		fire.omni_range = 7.0
		fire.position = Vector3(0, 0.5, 0)
		root.add_child(fire)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _make_body:722")
	return {"root": root, "rigs": [], "anims": [], "looks": [], "key": _res_key, "doc": d.get("version", 1)}


## A column of smoke (a charcoal clamp's thick and slow, a camp fire's thin): one CPUParticles3D, a few quads.
func _smoke(root: Node3D, thick: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var sm: Dictionary = _looks().get("smoke", {})
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _smoke:728")
	var p := CPUParticles3D.new()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _smoke:729")
	p.name = "Smoke"
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _smoke:730")
	p.amount = int(sm.get("amount_thick", 24)) if thick else int(sm.get("amount", 10))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _smoke:731")
	p.lifetime = float(sm.get("lifetime_s", 6.0))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _smoke:732")
	p.direction = Vector3.UP
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _smoke:733")
	p.spread = 12.0
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _smoke:734")
	p.gravity = Vector3(0.25, 0.35, 0.0)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _smoke:735")
	p.initial_velocity_min = 0.3
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _smoke:736")
	p.initial_velocity_max = 0.6
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _smoke:737")
	p.scale_amount_min = 0.6
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _smoke:738")
	p.scale_amount_max = 1.8 if thick else 1.0
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _smoke:739")
	var qm := QuadMesh.new()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _smoke:740")
	qm.size = Vector2(0.8, 0.8)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _smoke:741")
	var mat := StandardMaterial3D.new()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _smoke:742")
	var cv: Array = sm.get("colour", [0.5, 0.5, 0.5, 0.35])
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _smoke:743")
	mat.albedo_color = Color(float(cv[0]), float(cv[1]), float(cv[2]), float(cv[3]))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _smoke:744")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _smoke:745")
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _smoke:746")
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _smoke:747")
	qm.material = mat
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _smoke:748")
	p.mesh = qm
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _smoke:749")
	p.position = Vector3(0, 0.6, 0)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _smoke:750")
	root.add_child(p)


func _trace_marker(root: Node3D, tk: String) -> void:
	var zzt := Time.get_ticks_usec()
	var mi := MeshInstance3D.new()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _trace_marker:755")
	var bm := BoxMesh.new()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _trace_marker:756")
	match tk:
		"battle", "plague":
			bm.size = Vector3(1.0, 0.35, 2.0)
		"abandoned_field":
			bm.size = Vector3(4.0, 0.1, 3.0)
		_:
			bm.size = Vector3(2.2, 0.25, 2.2)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _trace_marker:763")
	var cv: Array = (_looks().get("markers", {}) as Dictionary).get(tk, _looks().get("marker_default", [0.2, 0.2, 0.2]))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _trace_marker:764")
	var col := Color(float(cv[0]), float(cv[1]), float(cv[2]))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _trace_marker:765")
	mi.mesh = bm
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _trace_marker:766")
	mi.position = Vector3(0, bm.size.y * 0.5, 0)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _trace_marker:767")
	var mat := StandardMaterial3D.new()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _trace_marker:768")
	mat.albedo_color = col
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _trace_marker:769")
	mi.material_override = mat
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _trace_marker:770")
	root.add_child(mi)


func _fill_body(lv: Node, b: Dictionary, sc: Dictionary, rigs: CrowdRigFactory) -> void:
	var zzt := Time.get_ticks_usec()
	var cast: Array = sc["cast"]
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _fill_body:775")
	var rs: Array = b["rigs"]
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _fill_body:776")
	if rs.size() >= cast.size():
		return
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _fill_body:778")
	var culture := StringName(String((lv.get(&"world") as Object).get(&"culture_id"))) if lv.get(&"world") != null else &"hearthfolk"
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _fill_body:779")
	var mat := RigBake.material()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _fill_body:780")
	var rr: Dictionary = _looks().get("rig_roles", {})
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _fill_body:781")
	for i in range(rs.size(), cast.size()):
		var c: Dictionary = cast[i]
		var rid := "wayside:%s:%d" % [String(sc["id"]), i]
		var pid := RealmRng.hash_string(rid) & 0xffffff
		rigs.request(rid, {person_seed = _seed(lv) * 6151 + pid, lineage_seed = pid + 1, culture = culture,
			role = StringName(String(rr.get(String(c["role"]), rr.get("default", "")))),
			wealth = &"common", sex = &"m" if (pid & 1) == 0 else &"f", age_band = &"child" if bool(c["child"]) else &"adult"},
			{culture = culture, wealth = &"common", variety = 1.0, gore = "off"})
		var got := rigs.take(rid, mat, null)
		if got.is_empty():
			return
		var rig := got["rig"] as CrowdRig
		if rig == null:
			return
		var root: Node3D = b["root"]
		root.add_child(rig)
		var off: Vector2 = c["off"]
		rig.position = Vector3(off.x, WildEncounters._ground(lv, root.global_position.x + off.x, root.global_position.z + off.y, root.global_position.y) - root.global_position.y, off.y)
		rig.rotation.y = float(c["yaw"])
		rs.append(rig)
		if _style == null:
			_style = ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
		(b["anims"] as Array).append(RigAnimator.new(_style).fit(rig))
		(b["looks"] as Array).append(got["look"])


func _pose_bodies(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	for id: String in _bodies.keys():
		var b: Dictionary = _bodies[id]
		var sc := {} if _lv_ref == null or _lv_ref.get_ref() == null else scene_by_id(_lv_ref.get_ref() as Node, id)
		if sc.is_empty():
			continue
		var cast: Array = sc["cast"]
		var rs: Array = b["rigs"]
		for i in rs.size():
			var rig: CrowdRig = rs[i]
			if rig == null or not is_instance_valid(rig) or i >= cast.size():
				continue
			var anim: RigAnimator = b["anims"][i]
			var pose := anim.evaluate(dt)
			pose = NpcAssembler.apply_posture(pose, b["looks"][i], false, 7.0)
			ResidentPoses.apply(pose, StringName(String((cast[i] as Dictionary)["pose"])), _t + float(i) * 1.7, rig.leg_drop_m)
			rig.set_pose(pose)


func _free_body(b: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var root: Variant = b.get("root", null)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _free_body:828")
	if root is Node and is_instance_valid(root):
		(root as Node).queue_free()


func body_count() -> int:
	var zzt := Time.get_ticks_usec()
	var n := 0
	zzt = LoadTrace.zz(zzt, "wayside_life.gd body_count:834")
	for b: Dictionary in _bodies.values():
		n += (b["rigs"] as Array).size()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd body_count:836")
	return n


# ------------------------------------------------------------------ animals (part 3)

func _tick_animals(lv: Node, pos: Vector3, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var d := WaysideModel.doc()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _tick_animals:843")
	var a := WaysideAnimals.adoc(d)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _tick_animals:844")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _tick_animals:845")
	var lg := WaysideLog.of(_session(lv))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _tick_animals:846")
	var st := lg.slot(slot)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _tick_animals:847")
	var prev: Vector3 = _last_pos.get(slot, Vector3.INF)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _tick_animals:848")
	_last_pos[slot] = pos
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _tick_animals:849")
	var in_town := Vector2(pos.x, pos.z).length() < float(a.get("town_clear_m", 85.0)) or WaysideModel.in_other_town(Vector2(pos.x, pos.z), _others)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _tick_animals:850")
	if prev.is_finite() and not in_town:
		var step := Vector2(pos.x - prev.x, pos.z - prev.z).length()
		if step < TELEPORT_M:
			st["walked_m"] = float(st["walked_m"]) + step
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _tick_animals:854")
	_tick_crossings(lv, slot, pos, dt)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _tick_animals:855")
	if in_town:
		return
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _tick_animals:857")
	var walked := float(st["walked_m"])
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _tick_animals:858")
	var cm := float(a.get("check_m", 20.0))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _tick_animals:859")
	if not _next_check.has(slot):
		_next_check[slot] = walked + cm
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _tick_animals:861")
	if walked < float(_next_check[slot]):
		return
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _tick_animals:863")
	_next_check[slot] = walked + cm
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _tick_animals:864")
	check_animals(lv, pos)


## One animal check at `pos`; places a crossing when one is due. Returns {due, reason, draw}.
func check_animals(lv: Node, pos: Vector3, force := false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d := WaysideModel.doc()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd check_animals:870")
	var a := WaysideAnimals.adoc(d)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd check_animals:871")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd check_animals:872")
	var lg := WaysideLog.of(_session(lv))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd check_animals:873")
	var st := lg.slot(slot)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd check_animals:874")
	var live: Array = _crossings.get(slot, [])
	zzt = LoadTrace.zz(zzt, "wayside_life.gd check_animals:875")
	var f := world_facts(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd check_animals:876")
	var knob := WaysideAnimals.clamp_knob(d, knob_of(lv, String(a.get("knob_key", "travel.wildlife")), 1.0))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd check_animals:877")
	var nr := WaysideModel.nearest_road(roads(lv), Vector2(pos.x, pos.z))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd check_animals:878")
	var biome := String((_roads.get(String(nr["road"]), {}) as Dictionary).get("biome", "temperate_meadow"))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd check_animals:879")
	var act := WaysideAnimals.activity(d, biome, float(f["hour"]), String(f["season"]))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd check_animals:880")
	var du := WaysideAnimals.due(d, {"walked_m": st["walked_m"], "last_m": st["last_m"], "checks": st["checks"]}, knob, act, _seed(lv), slot)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd check_animals:881")
	st["checks"] = int(st["checks"]) + 1
	zzt = LoadTrace.zz(zzt, "wayside_life.gd check_animals:882")
	if force and knob > 0.0:
		du = {"due": true, "reason": "forced"}
	zzt = LoadTrace.zz(zzt, "wayside_life.gd check_animals:884")
	if not bool(du["due"]) or live.size() >= int(a.get("max_live", 2)) or float(nr["dist"]) > 30.0:
		return {"due": false, "reason": String(du.get("reason", "")) if bool(du["due"]) == false else "bounded"}
	zzt = LoadTrace.zz(zzt, "wayside_life.gd check_animals:886")
	var dr := WaysideAnimals.draw(d, biome, float(f["hour"]), String(f["season"]), _seed(lv), slot, int(st["seq"]))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd check_animals:887")
	if dr.is_empty():
		return {"due": false, "reason": "no_species"}
	zzt = LoadTrace.zz(zzt, "wayside_life.gd check_animals:889")
	st["seq"] = int(st["seq"]) + 1
	zzt = LoadTrace.zz(zzt, "wayside_life.gd check_animals:890")
	st["last_m"] = st["walked_m"]
	zzt = LoadTrace.zz(zzt, "wayside_life.gd check_animals:891")
	var herd := _place_crossing(lv, slot, pos, String(nr["road"]), float(nr["s"]), dr)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd check_animals:892")
	if herd < 0:
		return {"due": false, "reason": "no_body"}
	zzt = LoadTrace.zz(zzt, "wayside_life.gd check_animals:894")
	lg.add(slot, "sightings", {"species": String(dr["species"]), "count": int(dr["count"]), "day": int(f["day"]), "hour": float(f["hour"]), "road": String(nr["road"])})
	zzt = LoadTrace.zz(zzt, "wayside_life.gd check_animals:895")
	return {"due": true, "reason": String(du["reason"]), "draw": dr, "herd": herd}


func _place_crossing(lv: Node, slot: int, pos: Vector3, road: String, s: float, dr: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var wl := _wildlife(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _place_crossing:900")
	if wl == null or not _roads.has(road):
		return -1
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _place_crossing:902")
	var d := WaysideModel.doc()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _place_crossing:903")
	var a := WaysideAnimals.adoc(d)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _place_crossing:904")
	var r: Dictionary = _roads[road]
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _place_crossing:905")
	var pa: Node3D = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _place_crossing:906")
	var fy := float(pa.get(&"face_yaw")) if pa != null and (&"face_yaw" in pa) else 0.0
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _place_crossing:907")
	var fwd := Vector2(sin(fy), cos(fy))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _place_crossing:908")
	var dir := WaysideModel.road_dir(r, s)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _place_crossing:909")
	var sgn := 1.0 if dir.dot(fwd) >= 0.0 else -1.0
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _place_crossing:910")
	var ts := clampf(s + sgn * float(dr["ahead"]), float(r["s0"]), float(r["s1"]))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _place_crossing:911")
	if absf(ts - s) < 12.0:
		ts = clampf(s - sgn * float(dr["ahead"]), float(r["s0"]), float(r["s1"]))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _place_crossing:913")
	var c := WaysideModel.road_xz(r, ts)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _place_crossing:914")
	var rd := WaysideModel.road_dir(r, ts)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _place_crossing:915")
	var side := Vector2(-rd.y, rd.x) * float(dr["side"]) * float(a.get("side_m", 16.0)) * 0.5
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _place_crossing:916")
	var herd := wl.add_crossing(String(dr["body"]), int(dr["count"]), c + side, c - side, float(dr["speed"]))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _place_crossing:917")
	if herd < 0:
		return -1
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _place_crossing:919")
	if not _crossings.has(slot):
		_crossings[slot] = []
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _place_crossing:921")
	(_crossings[slot] as Array).append({"herd": herd, "species": String(dr["species"]), "born": _t, "pos": Vector3(c.x, pos.y, c.y), "draw": dr})
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _place_crossing:922")
	return herd


func _tick_crossings(lv: Node, slot: int, pos: Vector3, _dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var live: Array = _crossings.get(slot, [])
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _tick_crossings:927")
	if live.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _tick_crossings:929")
	var a := WaysideAnimals.adoc(WaysideModel.doc())
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _tick_crossings:930")
	var wl := _wildlife(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _tick_crossings:931")
	var keep: Array = []
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _tick_crossings:932")
	var scare := float(a.get("riders_scare_m", 14.0))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _tick_crossings:933")
	var noisy := _riders(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _tick_crossings:934")
	for c: Dictionary in live:
		var cp := _herd_centre(lv, int(c["herd"]))
		var gone := cp == Vector3.INF or _t - float(c["born"]) > float(a.get("lifetime_s", 120.0)) \
			or Vector2(cp.x - pos.x, cp.z - pos.z).length() > float(a.get("leave_m", 110.0))
		if gone:
			if wl != null:
				wl.remove_herd(int(c["herd"]))
			continue
		for np: Vector3 in noisy:
			if Vector2(np.x - cp.x, np.z - cp.z).length() < scare and wl != null:
				wl.notify_noise(np, scare)
		keep.append(c)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _tick_crossings:946")
	_crossings[slot] = keep


## Riders, carts and parties on the road (RoadTraffic's roster, part 1's roadlife parties): what a crossing herd bolts from.
func _riders(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _riders:952")
	var ad: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _riders:953")
	var tr: Variant = (ad as Object).get(&"traffic") if ad is Object and ad != null and is_instance_valid(ad) else null
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _riders:954")
	if tr is Object and tr != null and is_instance_valid(tr) and (tr as Object).has_method(&"roster"):
		for g: Variant in (tr as Object).call(&"roster"):
			if g is Dictionary and bool((g as Dictionary).get("moving", false)):
				out.append((g as Dictionary)["pos"])
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _riders:958")
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _riders:959")
	var rl: Object = vl.provider("roadlife") if vl != null else null
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _riders:960")
	var pa: Variant = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _riders:961")
	if rl != null and rl.has_method(&"parties_near") and pa is Node3D:
		for p: Variant in rl.call(&"parties_near", lv, (pa as Node3D).global_position, 120.0):
			if p is Dictionary and (p as Dictionary).get("pos") is Vector3:
				out.append((p as Dictionary)["pos"])
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _riders:965")
	return out


func _herd_centre(lv: Node, herd: int) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var wl := _wildlife(lv)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _herd_centre:970")
	if wl == null:
		return Vector3.INF
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _herd_centre:972")
	var ms: Array = wl.herd_members(herd)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _herd_centre:973")
	if ms.is_empty():
		return Vector3.INF
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _herd_centre:975")
	var c := Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _herd_centre:976")
	for m: Dictionary in ms:
		c += m["pos"] as Vector3
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _herd_centre:978")
	return c / float(ms.size())


func _crossing_of(lv: Node, herd: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for c: Dictionary in _crossings.get(_slot(lv), []):
		if int(c["herd"]) == herd:
			return c
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _crossing_of:985")
	return {}


func crossings_of(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	return (_crossings.get(slot, []) as Array).duplicate()


## "[E] Watch the deer": the season's sight, and where Y's hunting grounds keep that beast. Returns {text, hunt}.
func watch_animals(lv: Node, herd: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := _crossing_of(lv, herd)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd watch_animals:995")
	if c.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "wayside_life.gd watch_animals:997")
	var d := WaysideModel.doc()
	zzt = LoadTrace.zz(zzt, "wayside_life.gd watch_animals:998")
	var aw: Dictionary = WaysideAnimals.adoc(d).get("words", {})
	zzt = LoadTrace.zz(zzt, "wayside_life.gd watch_animals:999")
	var dr: Dictionary = c["draw"]
	zzt = LoadTrace.zz(zzt, "wayside_life.gd watch_animals:1000")
	var text := String(dr["line"])
	zzt = LoadTrace.zz(zzt, "wayside_life.gd watch_animals:1001")
	var hunt := _hunt_hint(lv, String(dr["species"]), aw)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd watch_animals:1002")
	if hunt != "":
		text += " " + hunt
	zzt = LoadTrace.zz(zzt, "wayside_life.gd watch_animals:1004")
	_toast(lv, text)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd watch_animals:1005")
	var lg := WaysideLog.of(_session(lv))
	zzt = LoadTrace.zz(zzt, "wayside_life.gd watch_animals:1006")
	lg.add(_slot(lv), "log", {"kind": "animals", "scene": "herd:%d" % herd, "choice": "watch", "day": day_of(lv), "text": text})
	zzt = LoadTrace.zz(zzt, "wayside_life.gd watch_animals:1007")
	last_outcome = {"ok": true, "choice": "watch", "kind": "animals", "species": String(dr["species"]), "text": text, "hunt": hunt}
	zzt = LoadTrace.zz(zzt, "wayside_life.gd watch_animals:1008")
	return last_outcome


func _hunt_hint(lv: Node, species: String, aw: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var map := {"deer": "red_deer", "rabbit": "rabbit"}
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _hunt_hint:1013")
	if not map.has(species):
		return ""
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _hunt_hint:1015")
	var nd: Variant = DataRoot.load_json(NEST_DOC)
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _hunt_hint:1016")
	if not (nd is Dictionary):
		return ""
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _hunt_hint:1018")
	var pa: Node3D = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _hunt_hint:1019")
	for g: Variant in (nd as Dictionary).get("grounds", []):
		var gd: Dictionary = g
		if String(gd.get("animal", "")) != String(map[species]):
			continue
		var xz: Array = gd.get("xz", [0, 0])
		var to := Vector2(float(xz[0]) - pa.global_position.x, float(xz[1]) - pa.global_position.z)
		var dirs: Array = aw.get("dirs", [])
		# North is -z in the valley (the map's up).
		var ang := fposmod(atan2(to.x, -to.y), TAU)
		var di := String(dirs[roundi(ang / (TAU / 8.0)) % 8]) if dirs.size() == 8 else ""
		return WaysideModel.fill(WaysideModel.doc(), String(aw.get("hunt_hint", "")), {"ground": String((gd.get("words", {}) as Dictionary).get("name", "")), "dir": di})
	zzt = LoadTrace.zz(zzt, "wayside_life.gd _hunt_hint:1030")
	return ""
