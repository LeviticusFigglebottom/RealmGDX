class_name HungryNight
extends RefCounted
## Cloud PR (PLAY_3DAYS, "the dark between them is hungry"): the ValleyLife provider "hungry_night". In a world whose rules let
## the dead walk (monsters.undead) or the wild press hardest (monsters.pressure), the roads after dark are not empty.
## Words and numbers: data/surfacing/hungry_night.json. The rules decide, never a preset's name; elsewhere this does nothing.
##
## One night, for him who walks outside the lamps between 20:30 and 05:00:
##   told     once in a journey, at the lamps or on the road, before anything ever comes (never on that evening without it);
##   a sign   some way into the dark they stand on the road ahead of him, set down out of his sight; it is heard and said;
##   it comes real bodies (NightPack, a WildBestiary), fought with the same hands as any lair;
##   ways out a torch or a lantern lit (E, or its key on the quick bar): they circle its light and in the end go; the town's
##            lamps; any door; his legs. Or he puts them down.
## Elsewhere, cloud WE: the wood by night (the data's `wood`; kinds with `in`: wood). At most one thing a night, in some nights none, only
## under trees: heard first, then seen beside the road. Who keeps to the road is mostly let by; who leaves it is hunted; a light, a fire,
## a good horse, lamps and doors end it as they end the other.
##
## The most of a night is `night_max`, metres of walking apart. While the road's own encounter waits, or a fight goes on, they
## hold off; while they are out nobody else is met.
##
## State: WildEncounterLog's slot, key "night" (plain ints and texts), so it is saved with the road's own and nothing is
## kept here that a load has to undo: a slot whose record is another object than last tick was loaded, and what stood on the
## road is set down again from the record (never drawn anew).
##   {told (minute or -1), night (index of the evening), walked_mm, next_mm, n (met tonight), out (said tonight),
##    lit {base, item, until}, left {item, min}, live {kind, seed, centre, rows, born, near, held, id}}

const Pack := preload("res://world/wild/night/night_pack.gd")
const JK := preload("res://core/journey_knobs.gd")
const DOC := "surfacing/hungry_night.json"
const STREAM := RealmRng.STREAM_TRV_ENCOUNTER
const SALT := 0x4E495445        # "NITE"
const BURNS_ON := 0x7fffffff         # a lantern: until he puts it out
const LIGHT_ID := "hungry_night:light"
const VISITOR := "hungry_night_%d"
const PACK_R := 2.2                  # how far round their middle they are set down

static var _doc: Dictionary = {}

var met: Array = []              # tests and probes: {kind, how it ended, minute}
var _packs: Dictionary = {}      # slot -> NightPack
var _seen: Dictionary = {}       # slot -> the record he had last tick (a load brings another)
var _last: Dictionary = {}       # slot -> Vector3
var wood_on := true              # tests: false = the woods by night as they were, with nothing in them
var _wait := 0.0
var _host: WildMonsters = null   # the valley without its country has no WildMonsters: an empty one of our own


static func doc() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = doc_q147()
	ValleyLife.QE("hungry_night.doc", _qt)
	return _qr


static func doc_q147() -> Dictionary:
	if _doc.is_empty():
		var d: Variant = DataRoot.load_json(DOC)
		_doc = d if d is Dictionary else {}
	return _doc


static func pacing(key: String, dflt: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = pacing_q147(key, dflt)
	ValleyLife.QE("hungry_night.pacing", _qt)
	return _qr


static func pacing_q147(key: String, dflt: float) -> float:
	return float((doc().get("pacing", {}) as Dictionary).get(key, dflt))


## One idea of dark: 20:30 to 05:00.
static func is_dark(hour: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_dark_q147(hour)
	ValleyLife.QE("hungry_night.is_dark", _qt)
	return _qr


static func is_dark_q147(hour: float) -> bool:
	var d: Dictionary = doc().get("dark", {})
	return hour >= float(d.get("from_h", 20.5)) or hour < float(d.get("to_h", 5.0))


## What walks at night under these rules: the kinds of the data whose need is met, sorted.
static func kinds_for(ov: Dictionary, wood := false) -> Array[String]:
	var _qt := ValleyLife.QB()
	var _qr: Array[String] = kinds_for_q147(ov, wood)
	ValleyLife.QE("hungry_night.kinds_for", _qt)
	return _qr


static func kinds_for_q147(ov: Dictionary, wood := false) -> Array[String]:
	var out: Array[String] = []
	if float(ov.get("monsters.night_bonus", 1.0)) <= 0.0:
		return out
	var lv := TownWorld.levels(ov)
	var set_v: Variant = ov.get("monsters.species_set")
	for k: String in (doc().get("kinds", {}) as Dictionary):
		var row: Dictionary = doc()["kinds"][k]
		if String(row.get("in", "")) != ("wood" if wood else ""):
			continue
		var fits := true
		for n: String in row.get("need", {}):
			fits = fits and int(lv.get(n, 0)) >= int(row["need"][n])
		if set_v is Array and not (set_v as Array).has(String((WildEncounterDirector.species_doc().get(String(row["species"]), {}) as Dictionary).get("family", ""))):
			fits = false
		if fits:
			out.append(k)
	out.sort()
	return out


## What is awake in the woods of a land where the night is not hungry: its own kinds, or those that belong to no land.
static func wood_kinds(ov: Dictionary, biome := "") -> Array[String]:
	var _qt := ValleyLife.QB()
	var _qr: Array[String] = wood_kinds_q147(ov, biome)
	ValleyLife.QE("hungry_night.wood_kinds", _qt)
	return _qr


static func wood_kinds_q147(ov: Dictionary, biome := "") -> Array[String]:
	if not kinds_for(ov).is_empty():
		return []
	var all := kinds_for(ov, true)
	if biome == "":
		return all
	return all.filter(func(k: String) -> bool:
		var lands: Array = doc()["kinds"][k].get("lands", [])
		return biome in lands or lands.is_empty() and not biome in ["witchwood", "blighted_land", "necropolis_plain"])


static func wood(key: String, dflt: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = wood_q147(key, dflt)
	ValleyLife.QE("hungry_night.wood", _qt)
	return _qr


static func wood_q147(key: String, dflt: float) -> float:
	return float((doc().get("wood", {}) as Dictionary).get(key, dflt))


static func of(lv: Node) -> HungryNight:
	var _qt := ValleyLife.QB()
	var _qr: HungryNight = of_q147(lv)
	ValleyLife.QE("hungry_night.of", _qt)
	return _qr


static func of_q147(lv: Node) -> HungryNight:
	var vl := ValleyLife.of(lv)
	return vl.provider("hungry_night") as HungryNight if vl != null else null


## The night's record of the slot; made on first use, only in a world that has such nights.
static func record(session: Object, slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = record_q147(session, slot)
	ValleyLife.QE("hungry_night.record", _qt)
	return _qr


static func record_q147(session: Object, slot: int) -> Dictionary:
	var st := WildEncounterLog.of(session).slot(slot)
	if not (st.get("night") is Dictionary) or (st["night"] as Dictionary).is_empty():
		st["night"] = {"told": -1, "night": -1, "walked_mm": 0, "next_mm": 0, "n": 0, "out": false}
	return st["night"]


# ------------------------------------------------------------------ ValleyLife provider

func interact_candidates(lv: Node, pos: Vector3, fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q147(lv, pos, fwd)
	ValleyLife.QE("hungry_night.interact_candidates", _qt)
	return _qr


func interact_candidates_q147(lv: Node, pos: Vector3, fwd: Vector3) -> Array:
	var slot := WildEncounters._slot(lv)
	if not _packs.has(slot) or WeHandLight.burning(lv) or _light_item(lv) == null:
		return []
	return [{"id": LIGHT_ID, "pos": pos + Vector3(fwd.x, 0.0, fwd.z).normalized() * 0.8, "reach": 2.0, "fixed": true, "bias_deg": 40.0, "in_fight": true}]


func interact_prompt(lv: Node, _t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q147(lv, _t)
	ValleyLife.QE("hungry_night.interact_prompt", _qt)
	return _qr


func interact_prompt_q147(lv: Node, _t: Dictionary) -> String:
	var it := _light_item(lv)
	return _w("prompt").replace("{light}", GearCatalog.title(it).to_lower()) if it != null else ""


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q147(lv, t)
	ValleyLife.QE("hungry_night.use_interact_target", _qt)
	return _qr


func use_interact_target_q147(lv: Node, t: Dictionary) -> bool:
	var it := _light_item(lv)
	if String(t.get("id", "")) != LIGHT_ID or it == null:
		return false
	(lv.get(&"valley_gear") as ValleyGear).use(it.item_id)      # the same as its key on the quick bar
	return true


func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q147(lv, dt)
	ValleyLife.QE("hungry_night.on_valley_tick", _qt)


func on_valley_tick_q147(lv: Node, dt: float) -> void:
	_wait -= dt
	if _wait > 0.0:
		return
	_wait = pacing("tick_s", 0.25)
	var s: Object = lv.get(&"session")
	var pa := lv.get(&"player_actor") as RigActor
	if s == null or pa == null or not is_instance_valid(pa):
		return
	var slot := WildEncounters._slot(lv)
	var ov := JK.overrides_of(s)
	var kinds := kinds_for(ov)
	var st := WildEncounterLog.of(s).slot(slot)
	var pos := pa.global_position
	var quiet := kinds.is_empty()             # no hungry night here, but the wood's own
	if quiet and not (st.get("night") is Dictionary) and (not wood_on or not is_dark(WildEncounters.hour_of(lv)) or in_the_lamps(lv, pos)):
		_drop(lv, slot)
		return
	var n := record(s, slot)
	var now := roundi(WildEncounters.now_min(lv))
	var loaded := not is_same(_seen.get(slot), n)
	if loaded:                 # a journey begun or loaded: what stands here is of another one
		_drop(lv, slot)
		_seen[slot] = n
		_last.erase(slot)
		if n.get("live") is Dictionary:
			_set_down_again(lv, slot, n)
	_tick_light(lv, slot, n, now, loaded)
	var dark := is_dark(WildEncounters.hour_of(lv))
	var safe := in_the_lamps(lv, pos)
	var prev: Vector3 = _last.get(slot, pos)
	_last[slot] = pos
	var step := Vector2(pos.x - prev.x, pos.z - prev.z).length()
	if n.get("live") is Dictionary:
		_tick_live(lv, slot, n, pa, now, dark, safe)
		return
	if quiet:
		_tick_wood(lv, slot, n, pa, ov, now, dark, safe, step)
		return
	_tell(lv, n, now, dark, safe)
	if not dark or safe or int(n["told"]) < 0:
		return
	var night := floori(float(now - 720) / 1440.0)       # one evening and the morning after it
	if int(n["night"]) != night:
		n.merge({"night": night, "walked_mm": 0, "n": 0, "out": false}, true)
		n["next_mm"] = _gap(s, slot, n, ov)
	if not bool(n["out"]):
		n["out"] = true
		if now - int(n["told"]) > 60:
			WildEncounters._toast_to(lv, _w("out"))
	if step < WildEncounters.TELEPORT_M:
		n["walked_mm"] = int(n["walked_mm"]) + roundi(step * 1000.0)
	if int(n["n"]) >= int(pacing("night_max", 3)) or int(n["walked_mm"]) < int(n["next_mm"]) or now - int(n["told"]) < int(pacing("told_min", 18)):
		return
	if _busy(lv, slot, pa):
		return
	_bring(lv, slot, n, kinds, pos, now)


# ------------------------------------------------------------------ the wood by night (cloud WE)

func _tick_wood(lv: Node, slot: int, n: Dictionary, pa: RigActor, ov: Dictionary, now: int, dark: bool, safe: bool, step: float) -> void:
	var _qt := ValleyLife.QB()
	_tick_wood_q147(lv, slot, n, pa, ov, now, dark, safe, step)
	ValleyLife.QE("hungry_night._tick_wood", _qt)


func _tick_wood_q147(lv: Node, slot: int, n: Dictionary, pa: RigActor, ov: Dictionary, now: int, dark: bool, safe: bool, step: float) -> void:
	if not wood_on or not dark or safe:
		return
	if int(n["told"]) < 0:
		n["told"] = now
		WildEncounters._toast_to(lv, _w("told_wood_wet" if WeatherActs.damp01(lv) >= WeHandLight.DROWN else "told_wood"), 9.0)
		return
	var s: Object = lv.get(&"session")
	var night := floori(float(now - 720) / 1440.0)
	if int(n["night"]) != night:
		n.merge({"night": night, "walked_mm": 0, "n": 0, "out": false}, true)
		n["next_mm"] = _gap(s, slot, n, ov)
	var pos := pa.global_position
	if int(n["n"]) >= int(wood("night_max", 1)) or quiet_night(s, slot, night) or step <= 0.0 or step >= WildEncounters.TELEPORT_M or woods_at(lv, pos) < wood("woods_from", 0.35):
		return
	n["walked_mm"] = int(n["walked_mm"]) + roundi(step * 1000.0 * (1.0 if _off_road_m(lv, pos) <= wood("road_m", 9.0) else wood("off_road", 3.0)))
	if int(n["walked_mm"]) < int(n["next_mm"]) or now - int(n["told"]) < int(pacing("told_min", 18)) or _busy(lv, slot, pa):
		return
	var kinds := wood_kinds(ov, WildEncounters.biome_at(lv, pos.x, pos.z))
	if not kinds.is_empty():
		_bring(lv, slot, n, kinds, pos, now)


## Some nights are only dark (the seed's and the evening's own).
static func quiet_night(s: Object, slot: int, night: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = quiet_night_q147(s, slot, night)
	ValleyLife.QE("hungry_night.quiet_night", _qt)
	return _qr


static func quiet_night_q147(s: Object, slot: int, night: int) -> bool:
	return RealmRng.draw_int_range(WildEncounters._seed(s), SALT ^ slot, STREAM, night, 40, 0, 9999) < int(wood("quiet_bp", 2000.0))


## How wooded it is at `p`, 0..1: the country's plan, or the old valley's own ground.
static func woods_at(lv: Node, p: Vector3) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = woods_at_q147(lv, p)
	ValleyLife.QE("hungry_night.woods_at", _qt)
	return _qr


static func woods_at_q147(lv: Node, p: Vector3) -> float:
	var dz := WildEncounters.design_of(lv)
	if dz != null:
		return float(dz.call(&"woods", p.x, p.z))
	var w := lv.get(&"world") as ValleyWorld
	return float(w.landscape.sample_biome(p.x, p.z).get("forest_weight", 0.0)) if w != null and w.landscape != null else 0.0


## Metres from `p` to the middle of the nearest road (INF: none near).
func _off_road_m(lv: Node, p: Vector3) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _off_road_m_q147(lv, p)
	ValleyLife.QE("hungry_night._off_road_m", _qt)
	return _qr


func _off_road_m_q147(lv: Node, p: Vector3) -> float:
	var at := (ValleyLife.of(lv).provider("wild") as WildEncounters).place_info(lv, p)
	return float(at["dist"]) if bool(at.get("on_road", false)) else INF


## Beside his road ahead, where the trees are thickest; off it, ahead of him.
func _wood_spots(lv: Node, pos: Vector3, road: Dictionary, here: Dictionary, sgn: float, ahead: Vector2, ms: Array) -> Array[Vector2]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Vector2] = _wood_spots_q147(lv, pos, road, here, sgn, ahead, ms)
	ValleyLife.QE("hungry_night._wood_spots", _qt)
	return _qr


func _wood_spots_q147(lv: Node, pos: Vector3, road: Dictionary, here: Dictionary, sgn: float, ahead: Vector2, ms: Array) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if not road.is_empty():
		var side: Array[Vector2] = []
		for m: Variant in ms:
			var to := float(here["s"]) + sgn * float(m)
			if to <= float(road["s0"]) + 2.0 or to >= float(road["s1"]) - 2.0:
				continue
			var a := WildEncounters._road_xz(road, to)
			var d := (WildEncounters._road_xz(road, to + 1.0) - a).normalized()
			for off: Variant in (doc()["wood"] as Dictionary)["watch_off_m"]:
				for k: float in [1.0, -1.0]:
					side.append(a + Vector2(-d.y, d.x) * k * float(off))
		side.sort_custom(func(a: Vector2, b: Vector2) -> bool: return woods_at(lv, Vector3(a.x, 0, a.y)) > woods_at(lv, Vector3(b.x, 0, b.y)))
		out.append_array(side)
	for i in 12:
		out.append(Vector2(pos.x, pos.z) + ahead.rotated(PI * float((i + 1) / 2) / 6.0 * (1.0 if i % 2 == 0 else -1.0)) * float(ms[0]))
	return out.filter(func(q: Vector2) -> bool: return woods_at(lv, Vector3(q.x, 0, q.y)) >= wood("woods_from", 0.35) * 0.7)


## A burning light in his hand of a kind that holds these, or a fire he stands at.
func _held_off(lv: Node, slot: int, n: Dictionary, kind: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _held_off_q147(lv, slot, n, kind)
	ValleyLife.QE("hungry_night._held_off", _qt)
	return _qr


func _held_off_q147(lv: Node, slot: int, n: Dictionary, kind: String) -> bool:
	var by: Array = doc()["kinds"][kind]["held_by"]
	if _is_lit(lv, slot) and String(n["lit"]["base"]) in by:
		return true
	return "fire" in by and bool(lv.get(&"_last_near_hearth"))


# ------------------------------------------------------------------ the road and the lamps

## Safe: the town's lamps (WildEncounters.town_at), or any place that is not the open country.
static func in_the_lamps(lv: Node, pos: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = in_the_lamps_q147(lv, pos)
	ValleyLife.QE("hungry_night.in_the_lamps", _qt)
	return _qr


static func in_the_lamps_q147(lv: Node, pos: Vector3) -> bool:
	return bool(lv.get(&"_in_dungeon")) or bool(WildEncounters.town_at(lv, pos)["in_town"])


## Something else has him: a card or a page, a fight, the road's own encounter near him, or he is down.
static func _busy(lv: Node, slot: int, pa: RigActor) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _busy_q147(lv, slot, pa)
	ValleyLife.QE("hungry_night._busy", _qt)
	return _qr


static func _busy_q147(lv: Node, slot: int, pa: RigActor) -> bool:
	if pa.is_down() or (lv.has_method(&"_is_any_modal_open") and bool(lv.call(&"_is_any_modal_open"))):
		return true
	var ce: Variant = lv.get(&"combat_encounters")
	if ce is Object and is_instance_valid(ce) and bool((ce as Object).call(&"is_player_in_combat", slot)):
		return true
	if not WildEncounters.road_party_of(lv, slot).is_empty():
		return true
	var wild := ValleyLife.of(lv).provider("wild") as WildEncounters
	var e: Dictionary = wild.live_of(slot) if wild != null else {}
	return String(e.get("state", "")) == "fighting" or (String(e.get("state", "")) == "waiting" and (e["pos"] as Vector3).distance_to(pa.global_position) < 45.0)


func _tell(lv: Node, n: Dictionary, now: int, dark: bool, safe: bool) -> void:
	var _qt := ValleyLife.QB()
	_tell_q147(lv, n, now, dark, safe)
	ValleyLife.QE("hungry_night._tell", _qt)


func _tell_q147(lv: Node, n: Dictionary, now: int, dark: bool, safe: bool) -> void:
	if int(n["told"]) >= 0:
		return
	var h := WildEncounters.hour_of(lv)
	if not dark and h < pacing("tell_from_h", 19.5) or bool(lv.get(&"_in_dungeon")):
		return
	n["told"] = now
	WildEncounters._toast_to(lv, _w(("told" if safe else "told_outside") + ("_wet" if WeatherActs.damp01(lv) >= WeHandLight.DROWN else "")), 9.0)


## Metres of dark road until the next of them (drawn from the seed, the night and how many it has been).
static func _gap(s: Object, slot: int, n: Dictionary, ov: Dictionary) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _gap_q147(s, slot, n, ov)
	ValleyLife.QE("hungry_night._gap", _qt)
	return _qr


static func _gap_q147(s: Object, slot: int, n: Dictionary, ov: Dictionary) -> int:
	var band: Array = (doc().get("wood" if kinds_for(ov).is_empty() else "pacing", {}) as Dictionary).get("first_m" if int(n["n"]) == 0 else "again_m", [60, 140])
	var m := RealmRng.draw_int_range(WildEncounters._seed(s), SALT ^ slot, STREAM, int(n["night"]), 10 + int(n["n"]), int(band[0]), int(band[1]))
	return int(n["walked_mm"]) + roundi(float(m) * 1000.0 / clampf(float(ov.get("monsters.night_bonus", 1.0)), 0.25, 3.0))


## Where they are set down: on his road ahead, or somewhere round him, on ground they can stand on, outside every town, and
## not where he is looking unless it is too far to see by night. INF when there is no such place now.
func _place(lv: Node, pos: Vector3, in_wood := false) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _place_q147(lv, pos, in_wood)
	ValleyLife.QE("hungry_night._place", _qt)
	return _qr


func _place_q147(lv: Node, pos: Vector3, in_wood := false) -> Vector3:
	var w := lv.get(&"world") as ValleyWorld
	var pa := lv.get(&"player_actor") as RigActor
	if w == null:
		return Vector3.INF
	var at: Array[Vector2] = []
	var wild := ValleyLife.of(lv).provider("wild") as WildEncounters
	var ahead := Vector2(sin(pa.face_yaw), cos(pa.face_yaw))
	var ms: Array = (doc().get("pacing", {}) as Dictionary).get("place_m", [62, 72, 56])
	var here := wild.place_info(lv, pos)
	var road: Dictionary = wild.roads(lv).get(String(here.get("road", "")), {})
	var sgn := 1.0
	if in_wood:
		var a := lv.get(&"player_actor") as RigActor          # in the saddle he looks where he likes: his way is his speed's
		if Vector2(a.velocity.x, a.velocity.z).length() > 1.0:
			ahead = Vector2(a.velocity.x, a.velocity.z).normalized()
		sgn = 1.0 if (here["dir"] as Vector2).dot(ahead) >= 0.0 else -1.0
		at = _wood_spots(lv, pos, road, here, sgn, ahead, ms)
	elif not road.is_empty():
		var along := here["dir"] as Vector2
		sgn = 1.0 if along.dot(ahead) >= 0.0 else -1.0
		for m: Variant in ms:
			var to := float(here["s"]) + sgn * float(m)
			if to > float(road["s0"]) + 2.0 and to < float(road["s1"]) - 2.0:
				at.append(WildEncounters._road_xz(road, to))
	for i in 0 if in_wood else 12:                       # off the road, nearest to straight ahead first
		at.append(Vector2(pos.x, pos.z) + ahead.rotated(PI * float((i + 1) / 2) / 6.0 * (1.0 if i % 2 == 0 else -1.0)) * float(ms[0]))
	for q: Vector2 in at:
		var p := Vector3(q.x, w.ground_y_at(q.x, q.y), q.y)
		var d := q.distance_to(Vector2(pos.x, pos.z))
		if d < 34.0 or in_the_lamps(lv, p) or not w.is_walkable(p) or absf(p.y - pos.y) > 14.0:
			continue
		if range(8).any(func(i: int) -> bool: return in_the_lamps(lv, p + Vector3(cos(TAU * i / 8.0), 0.0, sin(TAU * i / 8.0)) * (PACK_R + 2.0))):
			continue                                     # they stand round this spot: none of them in the light at a town's edge
		if d < pacing("sight_m", 54.0) and ahead.dot((q - Vector2(pos.x, pos.z)).normalized()) > 0.2:
			continue
		return p
	return Vector3.INF


# ------------------------------------------------------------------ they come

func _bring(lv: Node, slot: int, n: Dictionary, kinds: Array[String], pos: Vector3, now: int) -> void:
	var _qt := ValleyLife.QB()
	_bring_q147(lv, slot, n, kinds, pos, now)
	ValleyLife.QE("hungry_night._bring", _qt)


func _bring_q147(lv: Node, slot: int, n: Dictionary, kinds: Array[String], pos: Vector3, now: int) -> void:
	var in_wood := String(doc()["kinds"][kinds[0]].get("in", "")) == "wood"
	var at := _place(lv, pos, in_wood)
	if not at.is_finite():
		return
	var s: Object = lv.get(&"session")
	var seed := WildEncounters._seed(s)
	var key := int(n["night"]) * 8 + int(n["n"])
	var ws: Array = kinds.map(func(k: String) -> float: return float(doc()["kinds"][k].get("weight", 1.0)))
	var kind := kinds[RealmRng.pick_weighted(ws, seed, SALT ^ slot, STREAM, key, 1)]
	var row: Dictionary = doc()["kinds"][kind]
	var c := RealmRng.draw_int_range(seed, SALT ^ slot, STREAM, key, 2, int(row["count"][0]), int(row["count"][1]))
	var st := WildEncounterLog.of(s).slot(slot)
	var id := int(st["seq"])
	st["seq"] = id + 1
	var bodies: Array = []
	for i in c:
		var a := TAU * float(i) / float(c) + float(key)
		bodies.append({"at": _mm(_foot(lv, at + Vector3(cos(a), 0.0, sin(a)) * PACK_R))})
	n["live"] = {"kind": kind, "id": id, "seed": absi(seed * 31 + key * 7 + slot) & 0x7fffffff, "centre": _mm((at + pos) * 0.5), "born": now, "held": 0, "near": false, "rows": bodies,
		"road": String((ValleyLife.of(lv).provider("wild") as WildEncounters).place_info(lv, pos).get("road", ""))}
	if in_wood:                                          # whether it goes for him who keeps to the road is settled now, and saved
		var bp := int(wood("winter_bp" if WeatherActs.sim_of(s) != null and WeatherActs.sim_of(s).season == "winter" else "strike_bp", 3000.0))
		n["live"]["bold"] = RealmRng.draw_int_range(seed, SALT ^ slot, STREAM, key, 5, 0, 9999) < bp
	n["n"] = int(n["n"]) + 1
	var b := _raise(lv, slot, n["live"])
	if b == null:
		n.erase("live")
		return
	b.seek = pos
	WildEncounters._toast_to(lv, _kw(kind, "sign"), 6.0)
	_cry(lv, String(row["species"]), at)


func _set_down_again(lv: Node, slot: int, n: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_set_down_again_q147(lv, slot, n)
	ValleyLife.QE("hungry_night._set_down_again", _qt)


func _set_down_again_q147(lv: Node, slot: int, n: Dictionary) -> void:
	var b := _raise(lv, slot, n["live"])
	if b == null:
		n.erase("live")
	else:
		b.restore_rows(n["live"]["rows"])


## The bodies of a record, on the world's ground, among the lairs the hero fights (WildMonsters.visitors).
func _raise(lv: Node, slot: int, live: Dictionary) -> Pack:
	var _qt := ValleyLife.QB()
	var _qr: Pack = _raise_q147(lv, slot, live)
	ValleyLife.QE("hungry_night._raise", _qt)
	return _qr


func _raise_q147(lv: Node, slot: int, live: Dictionary) -> Pack:
	var row: Dictionary = (doc().get("kinds", {}) as Dictionary).get(String(live.get("kind", "")), {})
	var wm := _wilds(lv)
	if row.is_empty() or wm == null:
		return null
	var bodies: Array = []
	for r: Dictionary in live["rows"]:
		var p := _foot(lv, _at(r["at"])) if r.has("at") else _at(live["centre"])
		bodies.append({"species": String(row["species"]), "pos": p, "yaw": 0.0, "leads": false})
	var b := Pack.new()
	b.species = String(row["species"])
	b.wake_m = pacing("wake_m", 24.0)
	b.stand_off_m = pacing("stand_off_m", 7.5)
	wm.add_child(b)
	b.setup_wild(wm.world, "night_%d_%d" % [slot, int(live["id"])], bodies, _foot(lv, _at(live["centre"])), int(live["seed"]), wm.visuals, wm._data())
	for rec: Dictionary in b.occupants:
		rec["leash_m"] = pacing("leash_m", 46.0)
		b.come_mps = maxf(1.6, float(rec.pace) * DungeonBestiary.AI_WALK_MPS * 0.6)
	wm.visitors[VISITOR % slot] = b
	_packs[slot] = b
	return b


func _tick_live(lv: Node, slot: int, n: Dictionary, pa: RigActor, now: int, dark: bool, safe: bool) -> void:
	var _qt := ValleyLife.QB()
	_tick_live_q147(lv, slot, n, pa, now, dark, safe)
	ValleyLife.QE("hungry_night._tick_live", _qt)


func _tick_live_q147(lv: Node, slot: int, n: Dictionary, pa: RigActor, now: int, dark: bool, safe: bool) -> void:
	var live: Dictionary = n["live"]
	var b := _packs.get(slot) as Pack
	if b == null or not is_instance_valid(b):            # the valley was built anew under them (a trip): they are behind him
		_packs.erase(slot)
		_over(lv, slot, n, "fled", now, false)
		return
	var kind := String(live["kind"])
	WildEncounterLog.of(lv.get(&"session")).hold(slot, 6.0)      # one thing at a time on the road
	var rows := b.rows()
	for i in rows.size():                                # the fallen keep no place; the record is what a save holds
		live["rows"][i] = rows[i]
	var pos := pa.global_position
	var gap := b.nearest_m(pos)
	if live.has("end"):                                  # it is over: they go off, and are gone out of his sight
		b.leaving = true
		b.seek = pos
		if gap > pacing("gone_m", 42.0) or now - int(live["end"]) > 45 or b.alive_count() == 0:
			_drop(lv, slot)
			n.erase("live")
		return
	if b.alive_count() == 0:
		_over(lv, slot, n, "fought", now)
		return
	if pa.is_down():
		_over(lv, slot, n, "beaten", now)
		return
	if gap < 30.0:
		live["near"] = true
	if safe:
		_over(lv, slot, n, "home", now)
		return
	if not dark:
		_over(lv, slot, n, "dawn", now)
		return
	if gap > pacing("lose_m", 62.0) and (bool(live["near"]) or now - int(live["born"]) > 30):
		_over(lv, slot, n, "fled", now)
		return
	var lit := _held_off(lv, slot, n, kind)
	var watch := false
	if live.has("bold") and not lit:                     # the wood's own keep beside the road while he keeps to it
		if not bool(live["bold"]) and _off_road_m(lv, pos) > wood("road_m", 9.0) and gap < 50.0:
			live["bold"] = true
		watch = not bool(live["bold"])
	if live.has("bold"):
		if gap < 32.0 and not live.has("seen"):
			live["seen"] = now
			WildEncounters._toast_to(lv, _kw(kind, "watch"), 5.0)
		if live.has("seen") and watch and gap > 34.0:
			_over(lv, slot, n, "passed", now)
			return
		b.stand_off_m = wood("stand_m", 13.0) if watch else pacing("stand_off_m", 7.5)
	if lit and not b.held and gap < 26.0:
		WildEncounters._toast_to(lv, _kw(kind, "held"), 5.0)
	b.held = lit or watch
	b.seek = pos
	if b.held and gap < (14.0 if lit else 20.0):
		if int(live["held"]) == 0:
			live["held"] = now
		elif now - int(live["held"]) > int(pacing("bored_min", 40)):
			_over(lv, slot, n, "bored", now)


## How it ended: the words, the journal, the town's talk and the watch's count (as any meeting on the road), and the next.
func _over(lv: Node, slot: int, n: Dictionary, how: String, now: int, told := true) -> void:
	var _qt := ValleyLife.QB()
	_over_q147(lv, slot, n, how, now, told)
	ValleyLife.QE("hungry_night._over", _qt)


func _over_q147(lv: Node, slot: int, n: Dictionary, how: String, now: int, told := true) -> void:
	var s: Object = lv.get(&"session")
	var live: Dictionary = n["live"]
	var kind := String(live["kind"])
	n["next_mm"] = _gap(s, slot, n, JK.overrides_of(s))
	met.append({"kind": kind, "how": how, "min": now, "near": bool(live["near"])})
	if told and (bool(live["near"]) or how in ["fought", "beaten"]):
		var wild := ValleyLife.of(lv).provider("wild") as WildEncounters
		var text := _kw(kind, how)
		if how != "beaten":                              # what became of him who fell is told when he wakes
			WildEncounters._toast_to(lv, text, 5.0)
		var rn := (WildEncounterDirector.doc().get("road_names", {}) as Dictionary)
		var e := {"id": int(live["id"]), "kind": "hungry_night", "road": String(live.get("road", "")), "hook": {}, "ground": {},
			"cast": {"species": String(doc()["kinds"][kind]["species"]), "count": (live["rows"] as Array).size()},
			"vars": {"road": String(rn.get(String(live.get("road", "")), rn.get("", "the road")))}}
		var rum := WildEncounterDirector.fill(_kw(kind, "rumour_fought" if how == "fought" else "rumour_seen"), e["vars"])
		wild._trace(lv, slot, e, how, {"fought": "fought", "beaten": "beaten"}.get(how, "fled"), rum, 0, text)
	if _packs.has(slot):
		live["end"] = now
	else:
		n.erase("live")


## Their bodies go (a load, another journey, the end of it).
func _drop(lv: Node, slot: int) -> void:
	var _qt := ValleyLife.QB()
	_drop_q147(lv, slot)
	ValleyLife.QE("hungry_night._drop", _qt)


func _drop_q147(lv: Node, slot: int) -> void:
	var b: Variant = _packs.get(slot)
	_packs.erase(slot)
	var w := lv.get(&"world") as ValleyWorld if lv != null else null
	var wm := w.wild_monsters if w != null else null
	if wm != null and is_instance_valid(wm):
		wm.visitors.erase(VISITOR % slot)
	if b != null and is_instance_valid(b):
		(b as Pack).prepare_for_teardown()
		(b as Pack).get_parent().remove_child(b as Pack)
		(b as Pack).free()


## The monsters of the open country, whose bodies the hero's hands, his lock and the combat frame already know.
func _wilds(lv: Node) -> WildMonsters:
	var _qt := ValleyLife.QB()
	var _qr: WildMonsters = _wilds_q147(lv)
	ValleyLife.QE("hungry_night._wilds", _qt)
	return _qr


func _wilds_q147(lv: Node) -> WildMonsters:
	var w := lv.get(&"world") as ValleyWorld
	if w == null or not is_instance_valid(w):
		return null
	if w.wild_monsters == null or not is_instance_valid(w.wild_monsters):
		_host = WildMonsters.new()                       # Belorgard's own valley has none: this one holds only the night's
		_host.name = "NightHost"
		w.add_child(_host)
		var ce: Variant = lv.get(&"combat_encounters")
		_host.setup(w, {"world_seed": WildEncounters._seed(lv.get(&"session")), "visuals": ce is Object and is_instance_valid(ce) and bool((ce as Object).get(&"visuals_built"))})
		w.wild_monsters = _host
	return w.wild_monsters


# ------------------------------------------------------------------ a light in the hand

static func _is_lit(lv: Node, slot: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _is_lit_q147(lv, slot)
	ValleyLife.QE("hungry_night._is_lit", _qt)
	return _qr


static func _is_lit_q147(lv: Node, slot: int) -> bool:
	var lit: Variant = record(lv.get(&"session"), slot).get("lit")
	return lit is Dictionary


## What he would light: of all he carries the one that is not used up, the lantern before a torch,
## and nothing that the rain would put out at once.
static func _light_item(lv: Node) -> ItemModel:
	var _qt := ValleyLife.QB()
	var _qr: ItemModel = _light_item_q147(lv)
	ValleyLife.QE("hungry_night._light_item", _qt)
	return _qr


static func _light_item_q147(lv: Node) -> ItemModel:
	var vg: Variant = lv.get(&"valley_gear")
	if not (vg is ValleyGear) or not is_instance_valid(vg) or (vg as ValleyGear).gear == null or not (vg as ValleyGear).gear.active():
		return null
	var g := (vg as ValleyGear).gear
	var best: ItemModel = null
	for it: ItemModel in g.ledger.list_items(g.slot):
		if GearCatalog.use_of(it) == "light" and not WeHandLight.drowns(lv, it) and not g.ledger.is_away(g.slot, it.item_id):
			if best == null or int(_light_row(it.base_id.trim_prefix("kit.")).get("burns_min", 0)) == 0:
				best = it
	return best


## The light in his hand is WeHandLight's, one for the whole game: its key, its look, the rain that drowns it. Kept here, with
## the night's record and so in the save: which thing burns and until when. A torch is used up; what is left of one that was
## put out is left when it is lit again; a light that burned when he saved burns when he comes back.
func _tick_light(lv: Node, slot: int, n: Dictionary, now: int, loaded: bool) -> void:
	var _qt := ValleyLife.QB()
	_tick_light_q147(lv, slot, n, now, loaded)
	ValleyLife.QE("hungry_night._tick_light", _qt)


func _tick_light_q147(lv: Node, slot: int, n: Dictionary, now: int, loaded: bool) -> void:
	var vg := lv.get(&"valley_gear") as ValleyGear
	if vg == null or not is_instance_valid(vg) or vg.gear == null or not vg.gear.active():
		return
	var g := vg.gear
	if loaded and n.get("lit") is Dictionary:
		var it := g.item(int(n["lit"]["item"]))
		if it != null and WeHandLight.of(lv).lit != it.item_id:
			WeHandLight.of(lv).toggle(it)
	var on := WeHandLight.of(lv).lit if WeHandLight.burning(lv) else 0
	var was: Dictionary = n["lit"] if n.get("lit") is Dictionary else {}
	if not was.is_empty() and int(was["item"]) != on:
		n.erase("lit")
		if int(was["until"]) > now and g.item(int(was["item"])) != null:
			n["left"] = {"item": int(was["item"]), "min": int(was["until"]) - now}
	if on != 0 and not (n.get("lit") is Dictionary):
		var base := g.item(on).base_id.trim_prefix("kit.") if g.item(on) != null else ""
		var burns := int(_light_row(base).get("burns_min", 0)) if not kinds_for(JK.overrides_of(lv.get(&"session"))).is_empty() else 0
		if n.get("left") is Dictionary and int(n["left"]["item"]) == on:
			burns = int(n["left"]["min"])
		n["lit"] = {"base": base, "item": on, "until": now + burns if burns > 0 else BURNS_ON}
		n.erase("left")
	if n.get("lit") is Dictionary and now >= int(n["lit"]["until"]):
		var out := String(_light_row(String(n["lit"]["base"])).get("out", ""))
		WeHandLight.of(lv).put_out()
		if g.submit.is_valid():
			g.submit.call(&"consume_item", {"item_id": on})
		else:
			g.ledger.remove_item(g.slot, on)
		g.changed.emit(g.slot)
		n.erase("lit")
		WildEncounters._toast_to(lv, out)


static func _light_row(base: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _light_row_q147(base)
	ValleyLife.QE("hungry_night._light_row", _qt)
	return _qr


static func _light_row_q147(base: String) -> Dictionary:
	return (doc().get("lights", {}) as Dictionary).get(base, {})


# ------------------------------------------------------------------ small things

static func _w(key: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _w_q147(key)
	ValleyLife.QE("hungry_night._w", _qt)
	return _qr


static func _w_q147(key: String) -> String:
	return String((doc().get("words", {}) as Dictionary).get(key, ""))


static func _kw(kind: String, key: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _kw_q147(kind, key)
	ValleyLife.QE("hungry_night._kw", _qt)
	return _qr


static func _kw_q147(kind: String, key: String) -> String:
	return String((((doc().get("kinds", {}) as Dictionary).get(kind, {}) as Dictionary).get("words", {}) as Dictionary).get(key, ""))


static func _mm(p: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _mm_q147(p)
	ValleyLife.QE("hungry_night._mm", _qt)
	return _qr


static func _mm_q147(p: Vector3) -> Array:
	return [roundi(p.x * 1000.0), roundi(p.y * 1000.0), roundi(p.z * 1000.0)]


static func _at(a: Array) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _at_q147(a)
	ValleyLife.QE("hungry_night._at", _qt)
	return _qr


static func _at_q147(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2])) / 1000.0


static func _foot(lv: Node, p: Vector3) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _foot_q147(lv, p)
	ValleyLife.QE("hungry_night._foot", _qt)
	return _qr


static func _foot_q147(lv: Node, p: Vector3) -> Vector3:
	return Vector3(p.x, WildEncounters._ground(lv, p.x, p.z, p.y), p.z)


static func _cry(lv: Node, species: String, at: Vector3) -> void:
	var _qt := ValleyLife.QB()
	_cry_q147(lv, species, at)
	ValleyLife.QE("hungry_night._cry", _qt)


static func _cry_q147(lv: Node, species: String, at: Vector3) -> void:
	var ad: Variant = lv.get(&"ai_director")
	if ad is Object and is_instance_valid(ad) and (ad as Object).get(&"voices") is CreatureVoices:
		((ad as Object).get(&"voices") as CreatureVoices).cry(species, "notice", at)
