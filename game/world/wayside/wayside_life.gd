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
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_q142(lv)
	ValleyLife.QE("wayside_life._slot", _qt)
	return _qr


static func _slot_q142(lv: Node) -> int:
	return int(lv.get(&"local_slot")) if lv != null else 0


static func _session(lv: Node) -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _session_q142(lv)
	ValleyLife.QE("wayside_life._session", _qt)
	return _qr


static func _session_q142(lv: Node) -> Object:
	return lv.get(&"session") if lv != null else null


static func _seed(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _seed_q142(lv)
	ValleyLife.QE("wayside_life._seed", _qt)
	return _qr


static func _seed_q142(lv: Node) -> int:
	var s := _session(lv)
	return int(s.get(&"world_seed")) if s != null else 1


static func day_of(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = day_of_q142(lv)
	ValleyLife.QE("wayside_life.day_of", _qt)
	return _qr


static func day_of_q142(lv: Node) -> int:
	var ad: Variant = lv.get(&"ai_director")
	if ad is Object and ad != null and is_instance_valid(ad):
		var clk: Variant = (ad as Object).get(&"clock")
		if clk is ValleyClock:
			return (clk as ValleyClock).day()
	return int(WildEncounters.now_min(lv) / 1440.0)


static func knob_of(lv: Node, key: String, d: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = knob_of_q142(lv, key, d)
	ValleyLife.QE("wayside_life.knob_of", _qt)
	return _qr


static func knob_of_q142(lv: Node, key: String, d: float) -> float:
	var ov: Dictionary = _JourneyKnobs.overrides_of(_session(lv))
	return float(ov.get(key, d))


func roads(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = roads_q142(lv)
	ValleyLife.QE("wayside_life.roads", _qt)
	return _qr


func roads_q142(lv: Node) -> Dictionary:
	_ensure_sites(lv)
	return _roads


func sites(lv: Node) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = sites_q142(lv)
	ValleyLife.QE("wayside_life.sites", _qt)
	return _qr


func sites_q142(lv: Node) -> Array:
	_ensure_sites(lv)
	return _sites


func _ensure_sites(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_ensure_sites_q142(lv)
	ValleyLife.QE("wayside_life._ensure_sites", _qt)


func _ensure_sites_q142(lv: Node) -> void:
	var w: Object = lv.get(&"world")
	var wid := w.get_instance_id() if w != null else 0
	var pl := _places(lv)
	var plan: Array = pl.plan_list if pl != null else []
	if wid == _for_world and not _roads.is_empty() and is_same(plan, _grounds_of):
		return
	_grounds_of = plan
	_for_world = wid
	_roads.clear()
	_sites.clear()
	_res_key = ""
	var d := WaysideModel.doc()
	var wr: Dictionary = {}
	var vl := ValleyLife.of(lv)
	var wp: Object = vl.provider("wild") if vl != null else null
	if wp != null and wp.has_method(&"roads"):
		wr = wp.call(&"roads", lv)
		_junctions = wp.call(&"junctions", lv)
	else:
		var wild := WildEncounters.new()
		wr = wild.roads(lv)
		_junctions = wild.junctions(lv)
	var rb: Dictionary = WildEncounterDirector.doc().get("road_biomes", {})
	var s := _session(lv)
	var hb := String(s.call(&"active_hamlet_biome")) if s != null and s.has_method(&"active_hamlet_biome") else "temperate_meadow"
	for id: String in wr.keys():
		var r: Dictionary = wr[id]
		_roads[id] = {"pts": r["pts"], "cum": r["cum"], "s0": float(r.get("s0", 0.0)), "s1": float(r.get("s1", 0.0)),
			"klass": String(r.get("klass", "")), "biome": String(rb.get(id, hb))}
	var anchors: Array = []
	var ls: Object = w.get(&"landscape") if w != null else null
	var site_plan: Variant = ls.get(&"site_plan") if ls != null else null
	var grammar: Variant = (site_plan as Object).get(&"grammar") if site_plan is Object else null
	if grammar is Object and (grammar as Object).has_method(&"get_vignette_anchors"):
		anchors = (grammar as Object).call(&"get_vignette_anchors")
	var water := Callable()
	if ls != null and ls.has_method(&"_query_river_info"):
		water = func(x: float, z: float) -> float: return float((ls.call(&"_query_river_info", x, z) as Vector2).x)
	_others = _other_towns(w)
	_sites = WaysideModel.sites_for(d, _roads, anchors, water, _junctions, Vector2.ZERO, _others, grounds_of(pl))


static func _places(lv: Node) -> ValleyPlaces:
	var _qt := ValleyLife.QB()
	var _qr: ValleyPlaces = _places_q142(lv)
	ValleyLife.QE("wayside_life._places", _qt)
	return _qr


static func _places_q142(lv: Node) -> ValleyPlaces:
	var vl := ValleyLife.of(lv)
	return vl.provider("places") as ValleyPlaces if vl != null else null


## Every wild place's own ground as the road's scenes see it, Vector3(x, z, radius).
static func grounds_of(pl: ValleyPlaces) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = grounds_of_q142(pl)
	ValleyLife.QE("wayside_life.grounds_of", _qt)
	return _qr


static func grounds_of_q142(pl: ValleyPlaces) -> Array:
	var out: Array = []
	if pl != null:
		for p: Dictionary in pl.plan_list:
			out.append(ground_of(p, pl.reach_of(String(p["id"]))))
	return out


## One place's ground: as far as its own prompt reaches (or its body stands) and a scene's prompt beyond that, so the two never
## offer themselves to the same man at the same spot.
static func ground_of(p: Dictionary, reach_m: float) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = ground_of_q142(p, reach_m)
	ValleyLife.QE("wayside_life.ground_of", _qt)
	return _qr


static func ground_of_q142(p: Dictionary, reach_m: float) -> Vector3:
	var at: Vector3 = p["pos"]
	return Vector3(at.x, at.z, maxf(reach_m, float(p.get("radius", 0.0))) + scene_reach_m())


## How far from its spot a scene by the road is offered.
static func scene_reach_m() -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = scene_reach_m_q142()
	ValleyLife.QE("wayside_life.scene_reach_m", _qt)
	return _qr


static func scene_reach_m_q142() -> float:
	return float(WaysideModel.dens(WaysideModel.doc()).get("reach_m", 4.5)) + 2.5


## The country's settlements besides the walked one, Vector3(x, z, radius); [] with the country off.
static func _other_towns(w: Object) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _other_towns_q142(w)
	ValleyLife.QE("wayside_life._other_towns", _qt)
	return _qr


static func _other_towns_q142(w: Object) -> Array:
	var reg: Variant = w.get(&"region") if w != null else null
	var design: Variant = (reg as Object).get(&"design") if reg is Object and is_instance_valid(reg) else null
	var out: Array = []
	if design is Object:
		for rec: Dictionary in ((design as Object).get(&"settlement_recs") as Array):
			var c: Vector2 = rec["pos"]
			out.append(Vector3(c.x, c.y, float(rec.get("radius", 54.0))))
	return out


## The facts the scenes are drawn from: the day, the hour block, the season, war, a fair, deaths, executions, traces.
func world_facts(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = world_facts_q142(lv)
	ValleyLife.QE("wayside_life.world_facts", _qt)
	return _qr


func world_facts_q142(lv: Node) -> Dictionary:
	var d := WaysideModel.doc()
	var day := day_of(lv)
	var hour := WildEncounters.hour_of(lv)
	var key := "%d" % day
	if _facts_key != key:
		_facts_key = key
		_facts = _read_facts(lv, d, day)
	var f := _facts.duplicate()
	f["hour"] = hour
	f["sky_asks"] = String(WeatherActs.shelter(_session(lv)))      # cloud WE: "", "wet" or "hard"
	f["knob"] = WaysideModel.clamp_knob(d, knob_of(lv, String(WaysideModel.dens(d).get("knob_key", "travel.wayside_life")), 1.0))
	if lv.has_meta(&"wayside_facts"):         # a test or the dev overlay pins facts (war, fair, season)
		f.merge(lv.get_meta(&"wayside_facts") as Dictionary, true)
	return f


func _read_facts(lv: Node, d: Dictionary, day: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _read_facts_q142(lv, d, day)
	ValleyLife.QE("wayside_life._read_facts", _qt)
	return _qr


func _read_facts_q142(lv: Node, d: Dictionary, day: int) -> Dictionary:
	var s := _session(lv)
	var slot := _slot(lv)
	var read := WildWorldRead.read(s, slot, {"on_road": true}, {"hour": 12.0, "now_min": float(day) * 1440.0}, {}, WildEncounterDirector.doc())
	var facts: Dictionary = read["facts"]
	var ctx: Dictionary = read["ctx"]
	var season := String(ctx.get("season", "summer"))
	var war := float(facts.get("war", 0.0)) * maxf(0.5, float(facts.get("armies_near", 0.0)))
	var uq: Dictionary = d.get("uniques", {})
	var fair := posmod(day, maxi(1, int(uq.get("fair_every_days", 10)))) == int(uq.get("fair_offset", 3)) \
		and season in (uq.get("fair_seasons", []) as Array) and war <= 0.0
	var ch: Object = s.get(&"chronicle") if s != null else null
	var deaths: Array = []
	var condemned: Array = []
	var traces: Array = []
	var tick := int(ch.call(&"get_tick")) if ch != null and ch.has_method(&"get_tick") else 0
	var sid := int(s.get(&"active_settlement_id")) if s != null else 0
	# The valley's own people: deaths and executions in Belorgard's PersonStore.
	var dl: Object = s.get(&"deeds") if s != null else null
	var store: Object = dl.get(&"store") if dl != null else null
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
	if condemned.is_empty() and float(facts.get("bandit_lairs_near", 0.0)) > 0.0:
		var every := maxi(1, int(uq.get("hanging_every_days", 12)))
		if posmod(day + _seed(lv), every) == 0:
			var names: Array = uq.get("outlaw_names", ["an outlaw"])
			condemned.append({"name": String(names[posmod(day / every + _seed(lv), names.size())]), "crime": String(uq.get("outlaw_crime", ""))})
	# History near the town (the Chronicle's positioned events and sites).
	if ch != null and ch.has_method(&"get_poi_events"):
		var home: Dictionary = {"id": sid}
		for st_v: Variant in ch.call(&"get_settlements"):
			if st_v is Dictionary and int((st_v as Dictionary).get("id", -1)) == sid:
				home = {"id": sid, "x": int((st_v as Dictionary).get("x", 0)), "z": int((st_v as Dictionary).get("z", 0))}
		var year := int(ch.call(&"get_year")) if ch.has_method(&"get_year") else tick / 518400
		traces = WaysideModel.traces_from(d, ch.call(&"get_poi_events"), ch.call(&"get_sites"), home, year)
	return {"seed": _seed(lv), "day": day, "season": season, "war": clampf(war, 0.0, 1.0), "fair": fair,
		"deaths": deaths, "condemned": condemned, "traces": traces, "road_names": WildEncounterDirector.doc().get("road_names", {})}


## The scenes now (recomputed when the hour block, the day or the facts change).
func scenes_now(lv: Node) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = scenes_now_q142(lv)
	ValleyLife.QE("wayside_life.scenes_now", _qt)
	return _qr


func scenes_now_q142(lv: Node) -> Array:
	_ensure_sites(lv)
	var d := WaysideModel.doc()
	var f := world_facts(lv)
	var block := int(floor(float(f["hour"]) / maxf(1.0, float(WaysideModel.dens(d).get("block_h", 2)))))
	var key := "%d|%d|%s|%.2f|%s|%.2f|%d|%d|%s|%s" % [int(f["day"]), block, String(f["season"]), float(f["war"]), str(f["fair"]), float(f["knob"]),
		(f["deaths"] as Array).size(), (f["condemned"] as Array).size(), str(lv.get_meta(&"wayside_facts", {})), String(f["sky_asks"])]
	if key != _res_key:
		_res_key = key
		_res = WaysideModel.scenes(d, _sites, _roads, f)
		recomputes += 1
	return _res.get("scenes", [])


func scene_by_id(lv: Node, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = scene_by_id_q142(lv, id)
	ValleyLife.QE("wayside_life.scene_by_id", _qt)
	return _qr


func scene_by_id_q142(lv: Node, id: String) -> Dictionary:
	for sc: Dictionary in scenes_now(lv):
		if String(sc["id"]) == id:
			return sc
	return {}


func _ground_v3(lv: Node, p: Vector2) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _ground_v3_q142(lv, p)
	ValleyLife.QE("wayside_life._ground_v3", _qt)
	return _qr


func _ground_v3_q142(lv: Node, p: Vector2) -> Vector3:
	return Vector3(p.x, WildEncounters._ground(lv, p.x, p.y, 0.0), p.y)


# ------------------------------------------------------------------ the contract (PLAN.md)

## Scenes within `radius_m` of `pos`: [{id, kind, trace_kind, pos: Vector3, people, road}].
func features_near(lv: Node, pos: Vector3, radius_m: float) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = features_near_q142(lv, pos, radius_m)
	ValleyLife.QE("wayside_life.features_near", _qt)
	return _qr


func features_near_q142(lv: Node, pos: Vector3, radius_m: float) -> Array:
	var out: Array = []
	for sc: Dictionary in scenes_now(lv):
		var p: Vector2 = sc["pos"]
		if p.distance_to(Vector2(pos.x, pos.z)) <= radius_m:
			out.append({"id": String(sc["id"]), "kind": String(sc["kind"]), "trace_kind": String(sc["trace_kind"]),
				"pos": _ground_v3(lv, p), "people": int(sc["people"]), "road": String(sc["road"])})
	return out


## Wild animals within `radius_m` of `pos`, by herd: [{id, species, pos: Vector3, count, state, crossing}].
func animals_near(lv: Node, pos: Vector3, radius_m: float) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = animals_near_q142(lv, pos, radius_m)
	ValleyLife.QE("wayside_life.animals_near", _qt)
	return _qr


func animals_near_q142(lv: Node, pos: Vector3, radius_m: float) -> Array:
	var wl := _wildlife(lv)
	if wl == null:
		return []
	var herds: Dictionary = {}
	var p2 := Vector2(pos.x, pos.z)
	for a: WildlifeHerds.Animal in wl.animals:
		if a.pos.distance_to(p2) > radius_m:
			continue
		if not herds.has(a.herd):
			herds[a.herd] = {"id": "herd:%d" % a.herd, "kind": a.species, "species": a.species, "pos": Vector3(a.pos.x, a.y, a.pos.y), "count": 0,
				"state": ["graze", "wary", "flee"][clampi(a.state, 0, 2)], "crossing": a.cell == -1}
		herds[a.herd]["count"] = int(herds[a.herd]["count"]) + 1
	var out: Array = herds.values()
	out.sort_custom(func(u: Dictionary, v: Dictionary) -> bool: return String(u["id"]) < String(v["id"]))
	return out


static func _wildlife(lv: Node) -> WildlifeHerds:
	var _qt := ValleyLife.QB()
	var _qr: WildlifeHerds = _wildlife_q142(lv)
	ValleyLife.QE("wayside_life._wildlife", _qt)
	return _qr


static func _wildlife_q142(lv: Node) -> WildlifeHerds:
	var ad: Variant = lv.get(&"ai_director")
	if ad is Object and ad != null and is_instance_valid(ad):
		var wl: Variant = (ad as Object).get(&"wildlife")
		if wl is WildlifeHerds and is_instance_valid(wl):
			return wl as WildlifeHerds
	return null


# ------------------------------------------------------------------ ValleyLife provider

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q142(lv, pos, _fwd)
	ValleyLife.QE("wayside_life.interact_candidates", _qt)
	return _qr


func interact_candidates_q142(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var d := WaysideModel.doc()
	var dd := WaysideModel.dens(d)
	var out: Array = []
	var p2 := Vector2(pos.x, pos.z)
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
	for c: Dictionary in _crossings.get(_slot(lv), []):
		var cp := _herd_centre(lv, int(c["herd"]))
		if cp == Vector3.INF:
			continue
		out.append({"id": ANIMAL_PREFIX + str(int(c["herd"])), "pos": Vector3(cp.x, pos.y, cp.z),
			"reach": float(WaysideAnimals.adoc(d).get("watch_reach_m", 30.0)), "fixed": false})
	return out


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q142(lv, t)
	ValleyLife.QE("wayside_life.interact_prompt", _qt)
	return _qr


func interact_prompt_q142(lv: Node, t: Dictionary) -> String:
	var id := String(t.get("id", ""))
	var d := WaysideModel.doc()
	if id.begins_with(ANIMAL_PREFIX):
		var c := _crossing_of(lv, int(id.trim_prefix(ANIMAL_PREFIX)))
		if c.is_empty():
			return ""
		return WaysideModel.fill(d, String((WaysideAnimals.adoc(d).get("words", {}) as Dictionary).get("prompt", "")), {"name": String((c["draw"] as Dictionary)["name"])})
	var sc := scene_by_id(lv, id)
	if sc.is_empty():
		return ""
	if String(sc["kind"]) == "trace":
		return String((_trace_doc(String(sc["trace_kind"]))).get("prompt", ""))
	return String(((d.get("kinds", {}) as Dictionary).get(String(sc["kind"]), {}) as Dictionary).get("prompt", ""))


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q142(lv, t)
	ValleyLife.QE("wayside_life.use_interact_target", _qt)
	return _qr


func use_interact_target_q142(lv: Node, t: Dictionary) -> bool:
	var id := String(t.get("id", ""))
	if id.begins_with(ANIMAL_PREFIX):
		return not watch_animals(lv, int(id.trim_prefix(ANIMAL_PREFIX))).is_empty()
	var sc := scene_by_id(lv, id)
	if sc.is_empty():
		return false
	open_card(lv, sc)
	return true


func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q142(lv, dt)
	ValleyLife.QE("wayside_life.on_valley_tick", _qt)


func on_valley_tick_q142(lv: Node, dt: float) -> void:
	_lv_ref = weakref(lv)
	var pa: Variant = lv.get(&"player_actor")
	if _session(lv) == null or not (pa is Node3D) or not is_instance_valid(pa):
		return
	_t += dt
	var pos: Vector3 = (pa as Node3D).global_position
	_tick_animals(lv, pos, dt)
	_think -= dt
	if _think <= 0.0:
		_think = THINK_S
		_announce(lv, pos)
		_sync_bodies(lv, pos)
	_pose_acc += dt
	if _pose_acc >= POSE_S:
		_pose_bodies(_pose_acc)
		_pose_acc = 0.0


# ------------------------------------------------------------------ the card

static func _looks() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _looks_q142()
	ValleyLife.QE("wayside_life._looks", _qt)
	return _qr


static func _looks_q142() -> Dictionary:
	return WaysideModel.doc().get("looks", {}) as Dictionary


static func _trace_doc(tk: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _trace_doc_q142(tk)
	ValleyLife.QE("wayside_life._trace_doc", _qt)
	return _qr


static func _trace_doc_q142(tk: String) -> Dictionary:
	return ((WaysideModel.doc().get("traces", {}) as Dictionary).get("kinds", {}) as Dictionary).get(tk, {})


func _vars(lv: Node, sc: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _vars_q142(lv, sc)
	ValleyLife.QE("wayside_life._vars", _qt)
	return _qr


func _vars_q142(lv: Node, sc: Dictionary) -> Dictionary:
	var v: Dictionary = (sc["vars"] as Dictionary).duplicate()
	var rn: Dictionary = WildEncounterDirector.doc().get("road_names", {})
	v["road"] = String(rn.get(String(sc["road"]), rn.get("", "")))
	return v


func open_card(lv: Node, sc: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_card_q142(lv, sc)
	ValleyLife.QE("wayside_life.open_card", _qt)
	return _qr


func open_card_q142(lv: Node, sc: Dictionary) -> Dictionary:
	var d := WaysideModel.doc()
	var slot := _slot(lv)
	var w: Dictionary = d.get("words", {})
	var v := _vars(lv, sc)
	var title := ""
	var body := ""
	var choice_ids: Array = []
	var kind := String(sc["kind"])
	var f := world_facts(lv)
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
	var cd: Dictionary = d.get("choices", {})
	var choices: Array = []
	for c_v: Variant in choice_ids:
		var c := String(c_v)
		var cs: Dictionary = cd.get(c, {})
		choices.append({"id": c, "text": String(cs.get("label", c)), "hint": String(cs.get("hint", "")), "enabled": true})
	var hour := float(f["hour"])
	var facts: Array = [
		{"k": String(w.get("fact_where", "")), "v": String(v.get("road", ""))},
		{"k": String(w.get("fact_hour", "")), "v": "%02d:%02d" % [int(hour), int(fmod(hour, 1.0) * 60.0)]},
		{"k": String(w.get("fact_season", "")), "v": String((w.get("seasons", {}) as Dictionary).get(String(f["season"]), ""))},
	]
	if int(sc["people"]) > 0:
		facts.append({"k": String(w.get("fact_people", "")), "v": str(int(sc["people"]))})
	_open = {"id": String(sc["id"]), "slot": slot}
	var lg := WaysideLog.of(_session(lv))
	var seen: Dictionary = lg.slot(slot)["seen"]
	if not seen.has(String(sc["id"])):
		seen[String(sc["id"])] = int(f["day"])
		_journal(lv, title + ": " + body)
	_ensure_card(lv, slot)
	return _card.present({"title": title, "subtitle": String(v.get("road", "")), "body": body, "facts": facts, "choices": choices,
		"show_hints": true, "realm_material": "manuscript"})


func _ensure_card(lv: Node, slot: int) -> void:
	var _qt := ValleyLife.QB()
	_ensure_card_q142(lv, slot)
	ValleyLife.QE("wayside_life._ensure_card", _qt)


func _ensure_card_q142(lv: Node, slot: int) -> void:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "WaysideCard"
		lv.add_child(_card)
		_card.choice_selected.connect(func(id: String) -> void: choose(lv, id))
	_card.bind(lv.get(&"hud_orchestrator"), slot)


func is_card_open() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_card_open_q142()
	ValleyLife.QE("wayside_life.is_card_open", _qt)
	return _qr


func is_card_open_q142() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


## The player's answer to the open scene. Returns {ok, choice, text, minutes, heal, pay, line}.
func choose(lv: Node, choice_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = choose_q142(lv, choice_id)
	ValleyLife.QE("wayside_life.choose", _qt)
	return _qr


func choose_q142(lv: Node, choice_id: String) -> Dictionary:
	var sc := scene_by_id(lv, String(_open.get("id", "")))
	if sc.is_empty():
		return {"ok": false, "error": "nothing open"}
	var kind := String(sc["kind"])
	var allowed: Array = ["leave"] if kind == "trace" else ((WaysideModel.doc().get("kinds", {}) as Dictionary).get(kind, {}) as Dictionary).get("choices", [])
	if not (choice_id in allowed):
		return {"ok": false, "error": "no such choice"}
	if _card != null and is_instance_valid(_card) and _card.is_open():
		_card.dismiss()
	var out := resolve(lv, sc, choice_id)
	last_outcome = out
	if String(out.get("text", "")) != "":
		_toast(lv, String(out["text"]))
	return out


func resolve(lv: Node, sc: Dictionary, choice_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = resolve_q142(lv, sc, choice_id)
	ValleyLife.QE("wayside_life.resolve", _qt)
	return _qr


func resolve_q142(lv: Node, sc: Dictionary, choice_id: String) -> Dictionary:
	var d := WaysideModel.doc()
	var w: Dictionary = d.get("words", {})
	var cs: Dictionary = (d.get("choices", {}) as Dictionary).get(choice_id, {})
	var slot := _slot(lv)
	var lg := WaysideLog.of(_session(lv))
	var day := day_of(lv)
	var v := _vars(lv, sc)
	var out := {"ok": true, "choice": choice_id, "kind": String(sc["kind"]), "scene": String(sc["id"]), "text": "", "minutes": 0, "heal": 0.0, "pay": 0, "line": ""}
	var key := "%s|%s" % [choice_id, String(sc["site"])]
	if bool(cs.get("once_a_day", false)) and lg.used_today(slot, key, day):
		out["ok"] = false
		out["text"] = String(w.get("helped_already" if choice_id == "help" else "rested_already", ""))
		return out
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
	if bool(cs.get("once_a_day", false)):
		lg.mark_used(slot, key, day)
	if String(cs.get("bless", "")) != "":     # cloud CT: the day's blessing, one a day at whichever shrine (TownBlessing)
		out["blessing"] = TownBlessing.pray(lv, String(cs["bless"]))
		out["text"] = (String(out["text"]) + " " + String((out["blessing"] as Dictionary)["text"])).strip_edges()
	var mins := int(cs.get("minutes", 0))
	if mins > 0:
		out["minutes"] = pass_minutes(lv, mins)
	var heal := float(cs.get("heal", 0.0))
	if heal > 0.0:
		out["heal"] = _heal(lv, heal)
	lg.add(slot, "log", {"kind": String(sc["kind"]), "scene": String(sc["id"]), "choice": choice_id, "day": day, "text": String(out["text"])})
	return out


## What someone at the scene says: the "rumours" provider's tell when there is one, else the role's own line.
func tell(lv: Node, sc: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = tell_q142(lv, sc)
	ValleyLife.QE("wayside_life.tell", _qt)
	return _qr


func tell_q142(lv: Node, sc: Dictionary) -> String:
	var d := WaysideModel.doc()
	var spec: Dictionary = (d.get("kinds", {}) as Dictionary).get(String(sc["kind"]), {})
	var vl := ValleyLife.of(lv)
	var rp: Object = vl.provider("rumours") if vl != null else null
	if rp != null and rp.has_method(&"tell"):
		var f := world_facts(lv)
		var teller := {"kind": String(spec.get("teller", "traveller")), "id": "%s:%d" % [String(sc["id"]), int(f["day"])],
			"pos": _ground_v3(lv, sc["pos"]), "name": "", "from_place": "", "to_place": ""}
		var r: Variant = rp.call(&"tell", lv, teller)
		if r is Dictionary and String((r as Dictionary).get("line", "")) != "":
			return String((r as Dictionary)["line"])
	var w: Dictionary = d.get("words", {})
	var lines: Array = (w.get("lines", {}) as Dictionary).get(String(spec.get("role", "")), [])
	if lines.is_empty():
		return String(w.get("line_default", ""))
	return String(lines[posmod(day_of(lv) + RealmRng.hash_string(String(sc["id"])) % 97, lines.size())])


## Runs the living clock on by `minutes` (the sky follows), as a night's rest does. Returns the minutes passed.
func pass_minutes(lv: Node, minutes: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = pass_minutes_q142(lv, minutes)
	ValleyLife.QE("wayside_life.pass_minutes", _qt)
	return _qr


func pass_minutes_q142(lv: Node, minutes: int) -> int:
	var s := _session(lv)
	var ch: Object = s.get(&"chronicle") if s != null else null
	if ch == null or minutes <= 0:
		return 0
	return int(ValleyOrientation.pass_minutes(lv, minutes).get("advanced_min", 0))


func _heal(lv: Node, share: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _heal_q142(lv, share)
	ValleyLife.QE("wayside_life._heal", _qt)
	return _qr


func _heal_q142(lv: Node, share: float) -> float:
	var actor := lv.get(&"player_actor") as RigActor
	if actor == null or not is_instance_valid(actor) or actor.vitals == null:
		return 0.0
	var vt := actor.vitals
	var before := vt.hp
	vt.hp = clampf(vt.hp + share * vt.max_hp, 1.0, vt.max_hp)
	return vt.hp - before


func _pay(lv: Node, cp: int) -> void:
	var _qt := ValleyLife.QB()
	_pay_q142(lv, cp)
	ValleyLife.QE("wayside_life._pay", _qt)


func _pay_q142(lv: Node, cp: int) -> void:
	var s := _session(lv)
	var sf: Object = s.get(&"surfaces") if s != null else null
	if cp == 0 or sf == null or not bool(sf.call(&"has_player", _slot(lv))):
		return
	sf.call(&"credit_coin", _slot(lv), cp)  # theme-lint: ok (existing one-purse API name)
	var mirror: Variant = s.get(&"purse")  # theme-lint: ok (existing one-purse API name)
	if mirror is Object and mirror != null:
		(mirror as Object).call(&"reconcile", _slot(lv))


func _journal(lv: Node, text: String) -> void:
	var _qt := ValleyLife.QB()
	_journal_q142(lv, text)
	ValleyLife.QE("wayside_life._journal", _qt)


func _journal_q142(lv: Node, text: String) -> void:
	var s := _session(lv)
	var sf: Object = s.get(&"surfaces") if s != null else null
	if sf == null or not bool(sf.call(&"has_player", _slot(lv))):
		return
	sf.call(&"submit", _slot(lv), &"add_journal", {"kind": &"road", "title": String((WaysideModel.doc().get("words", {}) as Dictionary).get("journal_title", "")), "body": text})
	sf.call(&"flush")


func _rumour(lv: Node, rid: String, text: String) -> void:
	var _qt := ValleyLife.QB()
	_rumour_q142(lv, rid, text)
	ValleyLife.QE("wayside_life._rumour", _qt)


func _rumour_q142(lv: Node, rid: String, text: String) -> void:
	var s := _session(lv)
	var ql: Object = s.get(&"quest_log") if s != null else null
	if ql != null and ql.has_method(&"record_rumor") and text != "":
		ql.call(&"record_rumor", _slot(lv), {"rumor_id": rid, "settlement_id": int(s.get(&"active_settlement_id")), "tick": WildEncounters._tick(s), "text": text})


## Something the player saw that others will talk of: the rumour list, and the "rumours" provider's hear_event once.
func _hear(lv: Node, sc: Dictionary, what: String) -> void:
	var _qt := ValleyLife.QB()
	_hear_q142(lv, sc, what)
	ValleyLife.QE("wayside_life._hear", _qt)


func _hear_q142(lv: Node, sc: Dictionary, what: String) -> void:
	var lg := WaysideLog.of(_session(lv))
	var heard: Array = lg.slot(_slot(lv))["heard"]
	var hid := "%s|%d" % [String(sc["id"]), day_of(lv)]
	if hid in heard:
		return
	heard.append(hid)
	if heard.size() > 64:
		lg.slot(_slot(lv))["heard"] = heard.slice(heard.size() - 64)
	var d := WaysideModel.doc()
	var w: Dictionary = d.get("words", {})
	var v := _vars(lv, sc)
	var key := "rumour_" + String(sc["kind"])
	var text := WaysideModel.fill(d, String(w.get(key, "")), v)
	if text != "":
		_rumour(lv, "wayside:%s" % hid, text)
	var vl := ValleyLife.of(lv)
	var rp: Object = vl.provider("rumours") if vl != null else null
	if rp != null and rp.has_method(&"hear_event"):
		rp.call(&"hear_event", lv, {"kind": String(sc["kind"]), "what": what, "pos": _ground_v3(lv, sc["pos"]), "text": text,
			"id": hid, "tick": WildEncounters._tick(_session(lv)), "source": PROVIDER})


func _toast(lv: Node, text: String) -> void:
	var _qt := ValleyLife.QB()
	_toast_q142(lv, text)
	ValleyLife.QE("wayside_life._toast", _qt)


func _toast_q142(lv: Node, text: String) -> void:
	if text == "":
		return
	toast_log.append(text)
	if toast_log.size() > 24:
		toast_log.remove_at(0)
	var hud: Variant = lv.get(&"hud")
	if hud is Object and hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)


## A fair, a funeral or a hanging within sight is announced once a day (toast); a hanging seen is heard of.
func _announce(lv: Node, pos: Vector3) -> void:
	var _qt := ValleyLife.QB()
	_announce_q142(lv, pos)
	ValleyLife.QE("wayside_life._announce", _qt)


func _announce_q142(lv: Node, pos: Vector3) -> void:
	var d := WaysideModel.doc()
	var w: Dictionary = d.get("words", {})
	var p2 := Vector2(pos.x, pos.z)
	var lg := WaysideLog.of(_session(lv))
	var seen: Dictionary = lg.slot(_slot(lv))["seen"]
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
	var _qt := ValleyLife.QB()
	var _qr: bool = _visuals_q142(lv)
	ValleyLife.QE("wayside_life._visuals", _qt)
	return _qr


func _visuals_q142(lv: Node) -> bool:
	var ad: Variant = lv.get(&"ai_director")
	return ad is Object and ad != null and is_instance_valid(ad) and bool((ad as Object).get(&"visuals")) and (ad as Object).get(&"rigs") != null


func _sync_bodies(lv: Node, pos: Vector3) -> void:
	var _qt := ValleyLife.QB()
	_sync_bodies_q142(lv, pos)
	ValleyLife.QE("wayside_life._sync_bodies", _qt)


func _sync_bodies_q142(lv: Node, pos: Vector3) -> void:
	var d := WaysideModel.doc()
	var dd := WaysideModel.dens(d)
	var p2 := Vector2(pos.x, pos.z)
	var want: Dictionary = {}
	var vis := _visuals(lv)
	for sc: Dictionary in scenes_now(lv):
		if (sc["pos"] as Vector2).distance_to(p2) <= float(dd.get("draw_m", 95.0)):
			want[String(sc["id"])] = sc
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
	if not vis:
		return
	var ad: Object = lv.get(&"ai_director")
	var rigs: CrowdRigFactory = ad.get(&"rigs")
	for id: String in want.keys():
		if not _bodies.has(id):
			_bodies[id] = _make_body(lv, want[id])
		_fill_body(lv, _bodies[id], want[id], rigs)


func _make_body(lv: Node, sc: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _make_body_q142(lv, sc)
	ValleyLife.QE("wayside_life._make_body", _qt)
	return _qr


func _make_body_q142(lv: Node, sc: Dictionary) -> Dictionary:
	var root := Node3D.new()
	root.name = "Wayside_" + String(sc["site"]).replace(":", "_")
	lv.add_child(root)
	root.global_position = _ground_v3(lv, sc["pos"])
	var d := WaysideModel.doc()
	if String(sc["kind"]) == "trace":
		_trace_marker(root, String(sc["trace_kind"]))
	if String(sc["kind"]) == "charcoal" or bool(sc["fire"]) or String(sc["trace_kind"]) == "burned_camp":
		_smoke(root, String(sc["kind"]) == "charcoal")
	if bool(sc["fire"]):
		var fire := OmniLight3D.new()
		var fl: Array = _looks().get("fire_light", [1, 1, 1])
		fire.light_color = Color(float(fl[0]), float(fl[1]), float(fl[2]))
		fire.light_energy = 1.6
		fire.omni_range = 7.0
		fire.position = Vector3(0, 0.5, 0)
		root.add_child(fire)
	return {"root": root, "rigs": [], "anims": [], "looks": [], "key": _res_key, "doc": d.get("version", 1)}


## A column of smoke (a charcoal clamp's thick and slow, a camp fire's thin): one CPUParticles3D, a few quads.
func _smoke(root: Node3D, thick: bool) -> void:
	var _qt := ValleyLife.QB()
	_smoke_q142(root, thick)
	ValleyLife.QE("wayside_life._smoke", _qt)


func _smoke_q142(root: Node3D, thick: bool) -> void:
	var sm: Dictionary = _looks().get("smoke", {})
	var p := CPUParticles3D.new()
	p.name = "Smoke"
	p.amount = int(sm.get("amount_thick", 24)) if thick else int(sm.get("amount", 10))
	p.lifetime = float(sm.get("lifetime_s", 6.0))
	p.direction = Vector3.UP
	p.spread = 12.0
	p.gravity = Vector3(0.25, 0.35, 0.0)
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.6
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.8 if thick else 1.0
	var qm := QuadMesh.new()
	qm.size = Vector2(0.8, 0.8)
	var mat := StandardMaterial3D.new()
	var cv: Array = sm.get("colour", [0.5, 0.5, 0.5, 0.35])
	mat.albedo_color = Color(float(cv[0]), float(cv[1]), float(cv[2]), float(cv[3]))
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.material = mat
	p.mesh = qm
	p.position = Vector3(0, 0.6, 0)
	root.add_child(p)


func _trace_marker(root: Node3D, tk: String) -> void:
	var _qt := ValleyLife.QB()
	_trace_marker_q142(root, tk)
	ValleyLife.QE("wayside_life._trace_marker", _qt)


func _trace_marker_q142(root: Node3D, tk: String) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	match tk:
		"battle", "plague":
			bm.size = Vector3(1.0, 0.35, 2.0)
		"abandoned_field":
			bm.size = Vector3(4.0, 0.1, 3.0)
		_:
			bm.size = Vector3(2.2, 0.25, 2.2)
	var cv: Array = (_looks().get("markers", {}) as Dictionary).get(tk, _looks().get("marker_default", [0.2, 0.2, 0.2]))
	var col := Color(float(cv[0]), float(cv[1]), float(cv[2]))
	mi.mesh = bm
	mi.position = Vector3(0, bm.size.y * 0.5, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mi.material_override = mat
	root.add_child(mi)


func _fill_body(lv: Node, b: Dictionary, sc: Dictionary, rigs: CrowdRigFactory) -> void:
	var _qt := ValleyLife.QB()
	_fill_body_q142(lv, b, sc, rigs)
	ValleyLife.QE("wayside_life._fill_body", _qt)


func _fill_body_q142(lv: Node, b: Dictionary, sc: Dictionary, rigs: CrowdRigFactory) -> void:
	var cast: Array = sc["cast"]
	var rs: Array = b["rigs"]
	if rs.size() >= cast.size():
		return
	var culture := StringName(String((lv.get(&"world") as Object).get(&"culture_id"))) if lv.get(&"world") != null else &"hearthfolk"
	var mat := RigBake.material()
	var rr: Dictionary = _looks().get("rig_roles", {})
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
	var _qt := ValleyLife.QB()
	_pose_bodies_q142(dt)
	ValleyLife.QE("wayside_life._pose_bodies", _qt)


func _pose_bodies_q142(dt: float) -> void:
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
	var _qt := ValleyLife.QB()
	_free_body_q142(b)
	ValleyLife.QE("wayside_life._free_body", _qt)


func _free_body_q142(b: Dictionary) -> void:
	var root: Variant = b.get("root", null)
	if root is Node and is_instance_valid(root):
		(root as Node).queue_free()


func body_count() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = body_count_q142()
	ValleyLife.QE("wayside_life.body_count", _qt)
	return _qr


func body_count_q142() -> int:
	var n := 0
	for b: Dictionary in _bodies.values():
		n += (b["rigs"] as Array).size()
	return n


# ------------------------------------------------------------------ animals (part 3)

func _tick_animals(lv: Node, pos: Vector3, dt: float) -> void:
	var _qt := ValleyLife.QB()
	_tick_animals_q142(lv, pos, dt)
	ValleyLife.QE("wayside_life._tick_animals", _qt)


func _tick_animals_q142(lv: Node, pos: Vector3, dt: float) -> void:
	var d := WaysideModel.doc()
	var a := WaysideAnimals.adoc(d)
	var slot := _slot(lv)
	var lg := WaysideLog.of(_session(lv))
	var st := lg.slot(slot)
	var prev: Vector3 = _last_pos.get(slot, Vector3.INF)
	_last_pos[slot] = pos
	var in_town := Vector2(pos.x, pos.z).length() < float(a.get("town_clear_m", 85.0)) or WaysideModel.in_other_town(Vector2(pos.x, pos.z), _others)
	if prev.is_finite() and not in_town:
		var step := Vector2(pos.x - prev.x, pos.z - prev.z).length()
		if step < TELEPORT_M:
			st["walked_m"] = float(st["walked_m"]) + step
	_tick_crossings(lv, slot, pos, dt)
	if in_town:
		return
	var walked := float(st["walked_m"])
	var cm := float(a.get("check_m", 20.0))
	if not _next_check.has(slot):
		_next_check[slot] = walked + cm
	if walked < float(_next_check[slot]):
		return
	_next_check[slot] = walked + cm
	check_animals(lv, pos)


## One animal check at `pos`; places a crossing when one is due. Returns {due, reason, draw}.
func check_animals(lv: Node, pos: Vector3, force := false) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = check_animals_q142(lv, pos, force)
	ValleyLife.QE("wayside_life.check_animals", _qt)
	return _qr


func check_animals_q142(lv: Node, pos: Vector3, force := false) -> Dictionary:
	var d := WaysideModel.doc()
	var a := WaysideAnimals.adoc(d)
	var slot := _slot(lv)
	var lg := WaysideLog.of(_session(lv))
	var st := lg.slot(slot)
	var live: Array = _crossings.get(slot, [])
	var f := world_facts(lv)
	var knob := WaysideAnimals.clamp_knob(d, knob_of(lv, String(a.get("knob_key", "travel.wildlife")), 1.0))
	var nr := WaysideModel.nearest_road(roads(lv), Vector2(pos.x, pos.z))
	var biome := String((_roads.get(String(nr["road"]), {}) as Dictionary).get("biome", "temperate_meadow"))
	var act := WaysideAnimals.activity(d, biome, float(f["hour"]), String(f["season"]))
	var du := WaysideAnimals.due(d, {"walked_m": st["walked_m"], "last_m": st["last_m"], "checks": st["checks"]}, knob, act, _seed(lv), slot)
	st["checks"] = int(st["checks"]) + 1
	if force and knob > 0.0:
		du = {"due": true, "reason": "forced"}
	if not bool(du["due"]) or live.size() >= int(a.get("max_live", 2)) or float(nr["dist"]) > 30.0:
		return {"due": false, "reason": String(du.get("reason", "")) if bool(du["due"]) == false else "bounded"}
	var dr := WaysideAnimals.draw(d, biome, float(f["hour"]), String(f["season"]), _seed(lv), slot, int(st["seq"]))
	if dr.is_empty():
		return {"due": false, "reason": "no_species"}
	st["seq"] = int(st["seq"]) + 1
	st["last_m"] = st["walked_m"]
	var herd := _place_crossing(lv, slot, pos, String(nr["road"]), float(nr["s"]), dr)
	if herd < 0:
		return {"due": false, "reason": "no_body"}
	lg.add(slot, "sightings", {"species": String(dr["species"]), "count": int(dr["count"]), "day": int(f["day"]), "hour": float(f["hour"]), "road": String(nr["road"])})
	return {"due": true, "reason": String(du["reason"]), "draw": dr, "herd": herd}


func _place_crossing(lv: Node, slot: int, pos: Vector3, road: String, s: float, dr: Dictionary) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _place_crossing_q142(lv, slot, pos, road, s, dr)
	ValleyLife.QE("wayside_life._place_crossing", _qt)
	return _qr


func _place_crossing_q142(lv: Node, slot: int, pos: Vector3, road: String, s: float, dr: Dictionary) -> int:
	var wl := _wildlife(lv)
	if wl == null or not _roads.has(road):
		return -1
	var d := WaysideModel.doc()
	var a := WaysideAnimals.adoc(d)
	var r: Dictionary = _roads[road]
	var pa: Node3D = lv.get(&"player_actor")
	var fy := float(pa.get(&"face_yaw")) if pa != null and (&"face_yaw" in pa) else 0.0
	var fwd := Vector2(sin(fy), cos(fy))
	var dir := WaysideModel.road_dir(r, s)
	var sgn := 1.0 if dir.dot(fwd) >= 0.0 else -1.0
	var ts := clampf(s + sgn * float(dr["ahead"]), float(r["s0"]), float(r["s1"]))
	if absf(ts - s) < 12.0:
		ts = clampf(s - sgn * float(dr["ahead"]), float(r["s0"]), float(r["s1"]))
	var c := WaysideModel.road_xz(r, ts)
	var rd := WaysideModel.road_dir(r, ts)
	var side := Vector2(-rd.y, rd.x) * float(dr["side"]) * float(a.get("side_m", 16.0)) * 0.5
	var herd := wl.add_crossing(String(dr["body"]), int(dr["count"]), c + side, c - side, float(dr["speed"]))
	if herd < 0:
		return -1
	if not _crossings.has(slot):
		_crossings[slot] = []
	(_crossings[slot] as Array).append({"herd": herd, "species": String(dr["species"]), "born": _t, "pos": Vector3(c.x, pos.y, c.y), "draw": dr})
	return herd


func _tick_crossings(lv: Node, slot: int, pos: Vector3, _dt: float) -> void:
	var _qt := ValleyLife.QB()
	_tick_crossings_q142(lv, slot, pos, _dt)
	ValleyLife.QE("wayside_life._tick_crossings", _qt)


func _tick_crossings_q142(lv: Node, slot: int, pos: Vector3, _dt: float) -> void:
	var live: Array = _crossings.get(slot, [])
	if live.is_empty():
		return
	var a := WaysideAnimals.adoc(WaysideModel.doc())
	var wl := _wildlife(lv)
	var keep: Array = []
	var scare := float(a.get("riders_scare_m", 14.0))
	var noisy := _riders(lv)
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
	_crossings[slot] = keep


## Riders, carts and parties on the road (RoadTraffic's roster, part 1's roadlife parties): what a crossing herd bolts from.
func _riders(lv: Node) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _riders_q142(lv)
	ValleyLife.QE("wayside_life._riders", _qt)
	return _qr


func _riders_q142(lv: Node) -> Array:
	var out: Array = []
	var ad: Variant = lv.get(&"ai_director")
	var tr: Variant = (ad as Object).get(&"traffic") if ad is Object and ad != null and is_instance_valid(ad) else null
	if tr is Object and tr != null and is_instance_valid(tr) and (tr as Object).has_method(&"roster"):
		for g: Variant in (tr as Object).call(&"roster"):
			if g is Dictionary and bool((g as Dictionary).get("moving", false)):
				out.append((g as Dictionary)["pos"])
	var vl := ValleyLife.of(lv)
	var rl: Object = vl.provider("roadlife") if vl != null else null
	var pa: Variant = lv.get(&"player_actor")
	if rl != null and rl.has_method(&"parties_near") and pa is Node3D:
		for p: Variant in rl.call(&"parties_near", lv, (pa as Node3D).global_position, 120.0):
			if p is Dictionary and (p as Dictionary).get("pos") is Vector3:
				out.append((p as Dictionary)["pos"])
	return out


func _herd_centre(lv: Node, herd: int) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _herd_centre_q142(lv, herd)
	ValleyLife.QE("wayside_life._herd_centre", _qt)
	return _qr


func _herd_centre_q142(lv: Node, herd: int) -> Vector3:
	var wl := _wildlife(lv)
	if wl == null:
		return Vector3.INF
	var ms: Array = wl.herd_members(herd)
	if ms.is_empty():
		return Vector3.INF
	var c := Vector3.ZERO
	for m: Dictionary in ms:
		c += m["pos"] as Vector3
	return c / float(ms.size())


func _crossing_of(lv: Node, herd: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _crossing_of_q142(lv, herd)
	ValleyLife.QE("wayside_life._crossing_of", _qt)
	return _qr


func _crossing_of_q142(lv: Node, herd: int) -> Dictionary:
	for c: Dictionary in _crossings.get(_slot(lv), []):
		if int(c["herd"]) == herd:
			return c
	return {}


func crossings_of(slot: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = crossings_of_q142(slot)
	ValleyLife.QE("wayside_life.crossings_of", _qt)
	return _qr


func crossings_of_q142(slot: int) -> Array:
	return (_crossings.get(slot, []) as Array).duplicate()


## "[E] Watch the deer": the season's sight, and where Y's hunting grounds keep that beast. Returns {text, hunt}.
func watch_animals(lv: Node, herd: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = watch_animals_q142(lv, herd)
	ValleyLife.QE("wayside_life.watch_animals", _qt)
	return _qr


func watch_animals_q142(lv: Node, herd: int) -> Dictionary:
	var c := _crossing_of(lv, herd)
	if c.is_empty():
		return {}
	var d := WaysideModel.doc()
	var aw: Dictionary = WaysideAnimals.adoc(d).get("words", {})
	var dr: Dictionary = c["draw"]
	var text := String(dr["line"])
	var hunt := _hunt_hint(lv, String(dr["species"]), aw)
	if hunt != "":
		text += " " + hunt
	_toast(lv, text)
	var lg := WaysideLog.of(_session(lv))
	lg.add(_slot(lv), "log", {"kind": "animals", "scene": "herd:%d" % herd, "choice": "watch", "day": day_of(lv), "text": text})
	last_outcome = {"ok": true, "choice": "watch", "kind": "animals", "species": String(dr["species"]), "text": text, "hunt": hunt}
	return last_outcome


func _hunt_hint(lv: Node, species: String, aw: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _hunt_hint_q142(lv, species, aw)
	ValleyLife.QE("wayside_life._hunt_hint", _qt)
	return _qr


func _hunt_hint_q142(lv: Node, species: String, aw: Dictionary) -> String:
	var map := {"deer": "red_deer", "rabbit": "rabbit"}
	if not map.has(species):
		return ""
	var nd: Variant = DataRoot.load_json(NEST_DOC)
	if not (nd is Dictionary):
		return ""
	var pa: Node3D = lv.get(&"player_actor")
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
	return ""
