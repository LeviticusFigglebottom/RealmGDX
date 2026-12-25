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
	var zzt := Time.get_ticks_usec()
	if _doc.is_empty():
		var d: Variant = DataRoot.load_json(DOC)
		_doc = d if d is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "hungry_night.gd doc:51")
	return _doc


static func pacing(key: String, dflt: float) -> float:
	var zzt := Time.get_ticks_usec()
	return float((doc().get("pacing", {}) as Dictionary).get(key, dflt))


## One idea of dark: 20:30 to 05:00.
static func is_dark(hour: float) -> bool:
	var zzt := Time.get_ticks_usec()
	var d: Dictionary = doc().get("dark", {})
	zzt = LoadTrace.zz(zzt, "hungry_night.gd is_dark:61")
	return hour >= float(d.get("from_h", 20.5)) or hour < float(d.get("to_h", 5.0))


## What walks at night under these rules: the kinds of the data whose need is met, sorted.
static func kinds_for(ov: Dictionary, wood := false) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "hungry_night.gd kinds_for:67")
	if float(ov.get("monsters.night_bonus", 1.0)) <= 0.0:
		return out
	zzt = LoadTrace.zz(zzt, "hungry_night.gd kinds_for:69")
	var lv := TownWorld.levels(ov)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd kinds_for:70")
	var set_v: Variant = ov.get("monsters.species_set")
	zzt = LoadTrace.zz(zzt, "hungry_night.gd kinds_for:71")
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
	zzt = LoadTrace.zz(zzt, "hungry_night.gd kinds_for:82")
	out.sort()
	zzt = LoadTrace.zz(zzt, "hungry_night.gd kinds_for:83")
	return out


## What is awake in the woods of a land where the night is not hungry: its own kinds, or those that belong to no land.
static func wood_kinds(ov: Dictionary, biome := "") -> Array[String]:
	var zzt := Time.get_ticks_usec()
	if not kinds_for(ov).is_empty():
		return []
	zzt = LoadTrace.zz(zzt, "hungry_night.gd wood_kinds:90")
	var all := kinds_for(ov, true)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd wood_kinds:91")
	if biome == "":
		return all
	zzt = LoadTrace.zz(zzt, "hungry_night.gd wood_kinds:93")
	return all.filter(func(k: String) -> bool:
		var lands: Array = doc()["kinds"][k].get("lands", [])
		return biome in lands or lands.is_empty() and not biome in ["witchwood", "blighted_land", "necropolis_plain"])


static func wood(key: String, dflt: float) -> float:
	var zzt := Time.get_ticks_usec()
	return float((doc().get("wood", {}) as Dictionary).get(key, dflt))


static func of(lv: Node) -> HungryNight:
	var zzt := Time.get_ticks_usec()
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd of:104")
	return vl.provider("hungry_night") as HungryNight if vl != null else null


## The night's record of the slot; made on first use, only in a world that has such nights.
static func record(session: Object, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := WildEncounterLog.of(session).slot(slot)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd record:110")
	if not (st.get("night") is Dictionary) or (st["night"] as Dictionary).is_empty():
		st["night"] = {"told": -1, "night": -1, "walked_mm": 0, "next_mm": 0, "n": 0, "out": false}
	zzt = LoadTrace.zz(zzt, "hungry_night.gd record:112")
	return st["night"]


# ------------------------------------------------------------------ ValleyLife provider

func interact_candidates(lv: Node, pos: Vector3, fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var slot := WildEncounters._slot(lv)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd interact_candidates:119")
	if not _packs.has(slot) or WeHandLight.burning(lv) or _light_item(lv) == null:
		return []
	zzt = LoadTrace.zz(zzt, "hungry_night.gd interact_candidates:121")
	return [{"id": LIGHT_ID, "pos": pos + Vector3(fwd.x, 0.0, fwd.z).normalized() * 0.8, "reach": 2.0, "fixed": true, "bias_deg": 40.0, "in_fight": true}]


func interact_prompt(lv: Node, _t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var it := _light_item(lv)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd interact_prompt:126")
	return _w("prompt").replace("{light}", GearCatalog.title(it).to_lower()) if it != null else ""


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var it := _light_item(lv)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd use_interact_target:131")
	if String(t.get("id", "")) != LIGHT_ID or it == null:
		return false
	zzt = LoadTrace.zz(zzt, "hungry_night.gd use_interact_target:133")
	(lv.get(&"valley_gear") as ValleyGear).use(it.item_id)      # the same as its key on the quick bar
	zzt = LoadTrace.zz(zzt, "hungry_night.gd use_interact_target:134")
	return true


func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_wait -= dt
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:139")
	if _wait > 0.0:
		return
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:141")
	_wait = pacing("tick_s", 0.25)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:142")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:143")
	var pa := lv.get(&"player_actor") as RigActor
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:144")
	if s == null or pa == null or not is_instance_valid(pa):
		return
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:146")
	var slot := WildEncounters._slot(lv)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:147")
	var ov := JK.overrides_of(s)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:148")
	var kinds := kinds_for(ov)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:149")
	var st := WildEncounterLog.of(s).slot(slot)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:150")
	var pos := pa.global_position
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:151")
	var quiet := kinds.is_empty()             # no hungry night here, but the wood's own
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:152")
	if quiet and not (st.get("night") is Dictionary) and (not wood_on or not is_dark(WildEncounters.hour_of(lv)) or in_the_lamps(lv, pos)):
		_drop(lv, slot)
		return
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:155")
	var n := record(s, slot)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:156")
	var now := roundi(WildEncounters.now_min(lv))
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:157")
	var loaded := not is_same(_seen.get(slot), n)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:158")
	if loaded:                 # a journey begun or loaded: what stands here is of another one
		_drop(lv, slot)
		_seen[slot] = n
		_last.erase(slot)
		if n.get("live") is Dictionary:
			_set_down_again(lv, slot, n)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:164")
	_tick_light(lv, slot, n, now, loaded)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:165")
	var dark := is_dark(WildEncounters.hour_of(lv))
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:166")
	var safe := in_the_lamps(lv, pos)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:167")
	var prev: Vector3 = _last.get(slot, pos)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:168")
	_last[slot] = pos
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:169")
	var step := Vector2(pos.x - prev.x, pos.z - prev.z).length()
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:170")
	if n.get("live") is Dictionary:
		_tick_live(lv, slot, n, pa, now, dark, safe)
		return
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:173")
	if quiet:
		_tick_wood(lv, slot, n, pa, ov, now, dark, safe, step)
		return
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:176")
	_tell(lv, n, now, dark, safe)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:177")
	if not dark or safe or int(n["told"]) < 0:
		return
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:179")
	var night := floori(float(now - 720) / 1440.0)       # one evening and the morning after it
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:180")
	if int(n["night"]) != night:
		n.merge({"night": night, "walked_mm": 0, "n": 0, "out": false}, true)
		n["next_mm"] = _gap(s, slot, n, ov)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:183")
	if not bool(n["out"]):
		n["out"] = true
		if now - int(n["told"]) > 60:
			WildEncounters._toast_to(lv, _w("out"))
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:187")
	if step < WildEncounters.TELEPORT_M:
		n["walked_mm"] = int(n["walked_mm"]) + roundi(step * 1000.0)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:189")
	if int(n["n"]) >= int(pacing("night_max", 3)) or int(n["walked_mm"]) < int(n["next_mm"]) or now - int(n["told"]) < int(pacing("told_min", 18)):
		return
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:191")
	if _busy(lv, slot, pa):
		return
	zzt = LoadTrace.zz(zzt, "hungry_night.gd on_valley_tick:193")
	_bring(lv, slot, n, kinds, pos, now)


# ------------------------------------------------------------------ the wood by night (cloud WE)

func _tick_wood(lv: Node, slot: int, n: Dictionary, pa: RigActor, ov: Dictionary, now: int, dark: bool, safe: bool, step: float) -> void:
	var zzt := Time.get_ticks_usec()
	if not wood_on or not dark or safe:
		return
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_wood:201")
	if int(n["told"]) < 0:
		n["told"] = now
		WildEncounters._toast_to(lv, _w("told_wood_wet" if WeatherActs.damp01(lv) >= WeHandLight.DROWN else "told_wood"), 9.0)
		return
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_wood:205")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_wood:206")
	var night := floori(float(now - 720) / 1440.0)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_wood:207")
	if int(n["night"]) != night:
		n.merge({"night": night, "walked_mm": 0, "n": 0, "out": false}, true)
		n["next_mm"] = _gap(s, slot, n, ov)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_wood:210")
	var pos := pa.global_position
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_wood:211")
	if int(n["n"]) >= int(wood("night_max", 1)) or quiet_night(s, slot, night) or step <= 0.0 or step >= WildEncounters.TELEPORT_M or woods_at(lv, pos) < wood("woods_from", 0.35):
		return
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_wood:213")
	n["walked_mm"] = int(n["walked_mm"]) + roundi(step * 1000.0 * (1.0 if _off_road_m(lv, pos) <= wood("road_m", 9.0) else wood("off_road", 3.0)))
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_wood:214")
	if int(n["walked_mm"]) < int(n["next_mm"]) or now - int(n["told"]) < int(pacing("told_min", 18)) or _busy(lv, slot, pa):
		return
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_wood:216")
	var kinds := wood_kinds(ov, WildEncounters.biome_at(lv, pos.x, pos.z))
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_wood:217")
	if not kinds.is_empty():
		_bring(lv, slot, n, kinds, pos, now)


## Some nights are only dark (the seed's and the evening's own).
static func quiet_night(s: Object, slot: int, night: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return RealmRng.draw_int_range(WildEncounters._seed(s), SALT ^ slot, STREAM, night, 40, 0, 9999) < int(wood("quiet_bp", 2000.0))


## How wooded it is at `p`, 0..1: the country's plan, or the old valley's own ground.
static func woods_at(lv: Node, p: Vector3) -> float:
	var zzt := Time.get_ticks_usec()
	var dz := WildEncounters.design_of(lv)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd woods_at:229")
	if dz != null:
		return float(dz.call(&"woods", p.x, p.z))
	zzt = LoadTrace.zz(zzt, "hungry_night.gd woods_at:231")
	var w := lv.get(&"world") as ValleyWorld
	zzt = LoadTrace.zz(zzt, "hungry_night.gd woods_at:232")
	return float(w.landscape.sample_biome(p.x, p.z).get("forest_weight", 0.0)) if w != null and w.landscape != null else 0.0


## Metres from `p` to the middle of the nearest road (INF: none near).
func _off_road_m(lv: Node, p: Vector3) -> float:
	var zzt := Time.get_ticks_usec()
	var at := (ValleyLife.of(lv).provider("wild") as WildEncounters).place_info(lv, p)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _off_road_m:238")
	return float(at["dist"]) if bool(at.get("on_road", false)) else INF


## Beside his road ahead, where the trees are thickest; off it, ahead of him.
func _wood_spots(lv: Node, pos: Vector3, road: Dictionary, here: Dictionary, sgn: float, ahead: Vector2, ms: Array) -> Array[Vector2]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Vector2] = []
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _wood_spots:244")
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
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _wood_spots:257")
	for i in 12:
		out.append(Vector2(pos.x, pos.z) + ahead.rotated(PI * float((i + 1) / 2) / 6.0 * (1.0 if i % 2 == 0 else -1.0)) * float(ms[0]))
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _wood_spots:259")
	return out.filter(func(q: Vector2) -> bool: return woods_at(lv, Vector3(q.x, 0, q.y)) >= wood("woods_from", 0.35) * 0.7)


## A burning light in his hand of a kind that holds these, or a fire he stands at.
func _held_off(lv: Node, slot: int, n: Dictionary, kind: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var by: Array = doc()["kinds"][kind]["held_by"]
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _held_off:265")
	if _is_lit(lv, slot) and String(n["lit"]["base"]) in by:
		return true
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _held_off:267")
	return "fire" in by and bool(lv.get(&"_last_near_hearth"))


# ------------------------------------------------------------------ the road and the lamps

## Safe: the town's lamps (WildEncounters.town_at), or any place that is not the open country.
static func in_the_lamps(lv: Node, pos: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	return bool(lv.get(&"_in_dungeon")) or bool(WildEncounters.town_at(lv, pos)["in_town"])


## Something else has him: a card or a page, a fight, the road's own encounter near him, or he is down.
static func _busy(lv: Node, slot: int, pa: RigActor) -> bool:
	var zzt := Time.get_ticks_usec()
	if pa.is_down() or (lv.has_method(&"_is_any_modal_open") and bool(lv.call(&"_is_any_modal_open"))):
		return true
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _busy:281")
	var ce: Variant = lv.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _busy:282")
	if ce is Object and is_instance_valid(ce) and bool((ce as Object).call(&"is_player_in_combat", slot)):
		return true
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _busy:284")
	if not WildEncounters.road_party_of(lv, slot).is_empty():
		return true
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _busy:286")
	var wild := ValleyLife.of(lv).provider("wild") as WildEncounters
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _busy:287")
	var e: Dictionary = wild.live_of(slot) if wild != null else {}
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _busy:288")
	return String(e.get("state", "")) == "fighting" or (String(e.get("state", "")) == "waiting" and (e["pos"] as Vector3).distance_to(pa.global_position) < 45.0)


func _tell(lv: Node, n: Dictionary, now: int, dark: bool, safe: bool) -> void:
	var zzt := Time.get_ticks_usec()
	if int(n["told"]) >= 0:
		return
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tell:294")
	var h := WildEncounters.hour_of(lv)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tell:295")
	if not dark and h < pacing("tell_from_h", 19.5) or bool(lv.get(&"_in_dungeon")):
		return
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tell:297")
	n["told"] = now
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tell:298")
	WildEncounters._toast_to(lv, _w(("told" if safe else "told_outside") + ("_wet" if WeatherActs.damp01(lv) >= WeHandLight.DROWN else "")), 9.0)


## Metres of dark road until the next of them (drawn from the seed, the night and how many it has been).
static func _gap(s: Object, slot: int, n: Dictionary, ov: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var band: Array = (doc().get("wood" if kinds_for(ov).is_empty() else "pacing", {}) as Dictionary).get("first_m" if int(n["n"]) == 0 else "again_m", [60, 140])
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _gap:304")
	var m := RealmRng.draw_int_range(WildEncounters._seed(s), SALT ^ slot, STREAM, int(n["night"]), 10 + int(n["n"]), int(band[0]), int(band[1]))
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _gap:305")
	return int(n["walked_mm"]) + roundi(float(m) * 1000.0 / clampf(float(ov.get("monsters.night_bonus", 1.0)), 0.25, 3.0))


## Where they are set down: on his road ahead, or somewhere round him, on ground they can stand on, outside every town, and
## not where he is looking unless it is too far to see by night. INF when there is no such place now.
func _place(lv: Node, pos: Vector3, in_wood := false) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var w := lv.get(&"world") as ValleyWorld
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _place:312")
	var pa := lv.get(&"player_actor") as RigActor
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _place:313")
	if w == null:
		return Vector3.INF
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _place:315")
	var at: Array[Vector2] = []
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _place:316")
	var wild := ValleyLife.of(lv).provider("wild") as WildEncounters
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _place:317")
	var ahead := Vector2(sin(pa.face_yaw), cos(pa.face_yaw))
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _place:318")
	var ms: Array = (doc().get("pacing", {}) as Dictionary).get("place_m", [62, 72, 56])
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _place:319")
	var here := wild.place_info(lv, pos)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _place:320")
	var road: Dictionary = wild.roads(lv).get(String(here.get("road", "")), {})
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _place:321")
	var sgn := 1.0
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _place:322")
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
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _place:335")
	for i in 0 if in_wood else 12:                       # off the road, nearest to straight ahead first
		at.append(Vector2(pos.x, pos.z) + ahead.rotated(PI * float((i + 1) / 2) / 6.0 * (1.0 if i % 2 == 0 else -1.0)) * float(ms[0]))
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _place:337")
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
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _place:347")
	return Vector3.INF


# ------------------------------------------------------------------ they come

func _bring(lv: Node, slot: int, n: Dictionary, kinds: Array[String], pos: Vector3, now: int) -> void:
	var zzt := Time.get_ticks_usec()
	var in_wood := String(doc()["kinds"][kinds[0]].get("in", "")) == "wood"
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _bring:354")
	var at := _place(lv, pos, in_wood)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _bring:355")
	if not at.is_finite():
		return
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _bring:357")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _bring:358")
	var seed := WildEncounters._seed(s)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _bring:359")
	var key := int(n["night"]) * 8 + int(n["n"])
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _bring:360")
	var ws: Array = kinds.map(func(k: String) -> float: return float(doc()["kinds"][k].get("weight", 1.0)))
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _bring:361")
	var kind := kinds[RealmRng.pick_weighted(ws, seed, SALT ^ slot, STREAM, key, 1)]
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _bring:362")
	var row: Dictionary = doc()["kinds"][kind]
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _bring:363")
	var c := RealmRng.draw_int_range(seed, SALT ^ slot, STREAM, key, 2, int(row["count"][0]), int(row["count"][1]))
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _bring:364")
	var st := WildEncounterLog.of(s).slot(slot)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _bring:365")
	var id := int(st["seq"])
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _bring:366")
	st["seq"] = id + 1
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _bring:367")
	var bodies: Array = []
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _bring:368")
	for i in c:
		var a := TAU * float(i) / float(c) + float(key)
		bodies.append({"at": _mm(_foot(lv, at + Vector3(cos(a), 0.0, sin(a)) * PACK_R))})
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _bring:371")
	n["live"] = {"kind": kind, "id": id, "seed": absi(seed * 31 + key * 7 + slot) & 0x7fffffff, "centre": _mm((at + pos) * 0.5), "born": now, "held": 0, "near": false, "rows": bodies,
		"road": String((ValleyLife.of(lv).provider("wild") as WildEncounters).place_info(lv, pos).get("road", ""))}
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _bring:373")
	if in_wood:                                          # whether it goes for him who keeps to the road is settled now, and saved
		var bp := int(wood("winter_bp" if WeatherActs.sim_of(s) != null and WeatherActs.sim_of(s).season == "winter" else "strike_bp", 3000.0))
		n["live"]["bold"] = RealmRng.draw_int_range(seed, SALT ^ slot, STREAM, key, 5, 0, 9999) < bp
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _bring:376")
	n["n"] = int(n["n"]) + 1
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _bring:377")
	var b := _raise(lv, slot, n["live"])
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _bring:378")
	if b == null:
		n.erase("live")
		return
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _bring:381")
	b.seek = pos
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _bring:382")
	WildEncounters._toast_to(lv, _kw(kind, "sign"), 6.0)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _bring:383")
	_cry(lv, String(row["species"]), at)


func _set_down_again(lv: Node, slot: int, n: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var b := _raise(lv, slot, n["live"])
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _set_down_again:388")
	if b == null:
		n.erase("live")
	else:
		b.restore_rows(n["live"]["rows"])


## The bodies of a record, on the world's ground, among the lairs the hero fights (WildMonsters.visitors).
func _raise(lv: Node, slot: int, live: Dictionary) -> Pack:
	var zzt := Time.get_ticks_usec()
	var row: Dictionary = (doc().get("kinds", {}) as Dictionary).get(String(live.get("kind", "")), {})
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _raise:397")
	var wm := _wilds(lv)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _raise:398")
	if row.is_empty() or wm == null:
		return null
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _raise:400")
	var bodies: Array = []
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _raise:401")
	for r: Dictionary in live["rows"]:
		var p := _foot(lv, _at(r["at"])) if r.has("at") else _at(live["centre"])
		bodies.append({"species": String(row["species"]), "pos": p, "yaw": 0.0, "leads": false})
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _raise:404")
	var b := Pack.new()
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _raise:405")
	b.species = String(row["species"])
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _raise:406")
	b.wake_m = pacing("wake_m", 24.0)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _raise:407")
	b.stand_off_m = pacing("stand_off_m", 7.5)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _raise:408")
	wm.add_child(b)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _raise:409")
	b.setup_wild(wm.world, "night_%d_%d" % [slot, int(live["id"])], bodies, _foot(lv, _at(live["centre"])), int(live["seed"]), wm.visuals, wm._data())
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _raise:410")
	for rec: Dictionary in b.occupants:
		rec["leash_m"] = pacing("leash_m", 46.0)
		b.come_mps = maxf(1.6, float(rec.pace) * DungeonBestiary.AI_WALK_MPS * 0.6)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _raise:413")
	wm.visitors[VISITOR % slot] = b
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _raise:414")
	_packs[slot] = b
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _raise:415")
	return b


func _tick_live(lv: Node, slot: int, n: Dictionary, pa: RigActor, now: int, dark: bool, safe: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var live: Dictionary = n["live"]
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_live:420")
	var b := _packs.get(slot) as Pack
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_live:421")
	if b == null or not is_instance_valid(b):            # the valley was built anew under them (a trip): they are behind him
		_packs.erase(slot)
		_over(lv, slot, n, "fled", now, false)
		return
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_live:425")
	var kind := String(live["kind"])
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_live:426")
	WildEncounterLog.of(lv.get(&"session")).hold(slot, 6.0)      # one thing at a time on the road
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_live:427")
	var rows := b.rows()
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_live:428")
	for i in rows.size():                                # the fallen keep no place; the record is what a save holds
		live["rows"][i] = rows[i]
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_live:430")
	var pos := pa.global_position
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_live:431")
	var gap := b.nearest_m(pos)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_live:432")
	if live.has("end"):                                  # it is over: they go off, and are gone out of his sight
		b.leaving = true
		b.seek = pos
		if gap > pacing("gone_m", 42.0) or now - int(live["end"]) > 45 or b.alive_count() == 0:
			_drop(lv, slot)
			n.erase("live")
		return
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_live:439")
	if b.alive_count() == 0:
		_over(lv, slot, n, "fought", now)
		return
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_live:442")
	if pa.is_down():
		_over(lv, slot, n, "beaten", now)
		return
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_live:445")
	if gap < 30.0:
		live["near"] = true
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_live:447")
	if safe:
		_over(lv, slot, n, "home", now)
		return
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_live:450")
	if not dark:
		_over(lv, slot, n, "dawn", now)
		return
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_live:453")
	if gap > pacing("lose_m", 62.0) and (bool(live["near"]) or now - int(live["born"]) > 30):
		_over(lv, slot, n, "fled", now)
		return
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_live:456")
	var lit := _held_off(lv, slot, n, kind)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_live:457")
	var watch := false
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_live:458")
	if live.has("bold") and not lit:                     # the wood's own keep beside the road while he keeps to it
		if not bool(live["bold"]) and _off_road_m(lv, pos) > wood("road_m", 9.0) and gap < 50.0:
			live["bold"] = true
		watch = not bool(live["bold"])
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_live:462")
	if live.has("bold"):
		if gap < 32.0 and not live.has("seen"):
			live["seen"] = now
			WildEncounters._toast_to(lv, _kw(kind, "watch"), 5.0)
		if live.has("seen") and watch and gap > 34.0:
			_over(lv, slot, n, "passed", now)
			return
		b.stand_off_m = wood("stand_m", 13.0) if watch else pacing("stand_off_m", 7.5)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_live:470")
	if lit and not b.held and gap < 26.0:
		WildEncounters._toast_to(lv, _kw(kind, "held"), 5.0)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_live:472")
	b.held = lit or watch
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_live:473")
	b.seek = pos
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_live:474")
	if b.held and gap < (14.0 if lit else 20.0):
		if int(live["held"]) == 0:
			live["held"] = now
		elif now - int(live["held"]) > int(pacing("bored_min", 40)):
			_over(lv, slot, n, "bored", now)


## How it ended: the words, the journal, the town's talk and the watch's count (as any meeting on the road), and the next.
func _over(lv: Node, slot: int, n: Dictionary, how: String, now: int, told := true) -> void:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _over:484")
	var live: Dictionary = n["live"]
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _over:485")
	var kind := String(live["kind"])
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _over:486")
	n["next_mm"] = _gap(s, slot, n, JK.overrides_of(s))
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _over:487")
	met.append({"kind": kind, "how": how, "min": now, "near": bool(live["near"])})
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _over:488")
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
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _over:499")
	if _packs.has(slot):
		live["end"] = now
	else:
		n.erase("live")


## Their bodies go (a load, another journey, the end of it).
func _drop(lv: Node, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var b: Variant = _packs.get(slot)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _drop:508")
	_packs.erase(slot)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _drop:509")
	var w := lv.get(&"world") as ValleyWorld if lv != null else null
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _drop:510")
	var wm := w.wild_monsters if w != null else null
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _drop:511")
	if wm != null and is_instance_valid(wm):
		wm.visitors.erase(VISITOR % slot)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _drop:513")
	if b != null and is_instance_valid(b):
		(b as Pack).prepare_for_teardown()
		(b as Pack).get_parent().remove_child(b as Pack)
		(b as Pack).free()


## The monsters of the open country, whose bodies the hero's hands, his lock and the combat frame already know.
func _wilds(lv: Node) -> WildMonsters:
	var zzt := Time.get_ticks_usec()
	var w := lv.get(&"world") as ValleyWorld
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _wilds:522")
	if w == null or not is_instance_valid(w):
		return null
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _wilds:524")
	if w.wild_monsters == null or not is_instance_valid(w.wild_monsters):
		_host = WildMonsters.new()                       # Belorgard's own valley has none: this one holds only the night's
		_host.name = "NightHost"
		w.add_child(_host)
		var ce: Variant = lv.get(&"combat_encounters")
		_host.setup(w, {"world_seed": WildEncounters._seed(lv.get(&"session")), "visuals": ce is Object and is_instance_valid(ce) and bool((ce as Object).get(&"visuals_built"))})
		w.wild_monsters = _host
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _wilds:531")
	return w.wild_monsters


# ------------------------------------------------------------------ a light in the hand

static func _is_lit(lv: Node, slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var lit: Variant = record(lv.get(&"session"), slot).get("lit")
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _is_lit:538")
	return lit is Dictionary


## What he would light: of all he carries the one that is not used up, the lantern before a torch,
## and nothing that the rain would put out at once.
static func _light_item(lv: Node) -> ItemModel:
	var zzt := Time.get_ticks_usec()
	var vg: Variant = lv.get(&"valley_gear")
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _light_item:545")
	if not (vg is ValleyGear) or not is_instance_valid(vg) or (vg as ValleyGear).gear == null or not (vg as ValleyGear).gear.active():
		return null
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _light_item:547")
	var g := (vg as ValleyGear).gear
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _light_item:548")
	var best: ItemModel = null
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _light_item:549")
	for it: ItemModel in g.ledger.list_items(g.slot):
		if GearCatalog.use_of(it) == "light" and not WeHandLight.drowns(lv, it) and not g.ledger.is_away(g.slot, it.item_id):
			if best == null or int(_light_row(it.base_id.trim_prefix("kit.")).get("burns_min", 0)) == 0:
				best = it
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _light_item:553")
	return best


## The light in his hand is WeHandLight's, one for the whole game: its key, its look, the rain that drowns it. Kept here, with
## the night's record and so in the save: which thing burns and until when. A torch is used up; what is left of one that was
## put out is left when it is lit again; a light that burned when he saved burns when he comes back.
func _tick_light(lv: Node, slot: int, n: Dictionary, now: int, loaded: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var vg := lv.get(&"valley_gear") as ValleyGear
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_light:561")
	if vg == null or not is_instance_valid(vg) or vg.gear == null or not vg.gear.active():
		return
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_light:563")
	var g := vg.gear
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_light:564")
	if loaded and n.get("lit") is Dictionary:
		var it := g.item(int(n["lit"]["item"]))
		if it != null and WeHandLight.of(lv).lit != it.item_id:
			WeHandLight.of(lv).toggle(it)
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_light:568")
	var on := WeHandLight.of(lv).lit if WeHandLight.burning(lv) else 0
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_light:569")
	var was: Dictionary = n["lit"] if n.get("lit") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_light:570")
	if not was.is_empty() and int(was["item"]) != on:
		n.erase("lit")
		if int(was["until"]) > now and g.item(int(was["item"])) != null:
			n["left"] = {"item": int(was["item"]), "min": int(was["until"]) - now}
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_light:574")
	if on != 0 and not (n.get("lit") is Dictionary):
		var base := g.item(on).base_id.trim_prefix("kit.") if g.item(on) != null else ""
		var burns := int(_light_row(base).get("burns_min", 0)) if not kinds_for(JK.overrides_of(lv.get(&"session"))).is_empty() else 0
		if n.get("left") is Dictionary and int(n["left"]["item"]) == on:
			burns = int(n["left"]["min"])
		n["lit"] = {"base": base, "item": on, "until": now + burns if burns > 0 else BURNS_ON}
		n.erase("left")
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _tick_light:581")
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
	var zzt := Time.get_ticks_usec()
	return (doc().get("lights", {}) as Dictionary).get(base, {})


# ------------------------------------------------------------------ small things

static func _w(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((doc().get("words", {}) as Dictionary).get(key, ""))


static func _kw(kind: String, key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((((doc().get("kinds", {}) as Dictionary).get(kind, {}) as Dictionary).get("words", {}) as Dictionary).get(key, ""))


static func _mm(p: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	return [roundi(p.x * 1000.0), roundi(p.y * 1000.0), roundi(p.z * 1000.0)]


static func _at(a: Array) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return Vector3(float(a[0]), float(a[1]), float(a[2])) / 1000.0


static func _foot(lv: Node, p: Vector3) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return Vector3(p.x, WildEncounters._ground(lv, p.x, p.z, p.y), p.z)


static func _cry(lv: Node, species: String, at: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var ad: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "hungry_night.gd _cry:621")
	if ad is Object and is_instance_valid(ad) and (ad as Object).get(&"voices") is CreatureVoices:
		((ad as Object).get(&"voices") as CreatureVoices).cry(species, "notice", at)
