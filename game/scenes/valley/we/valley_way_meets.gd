class_name ValleyWayMeets
extends RefCounted
## Cloud WE: the road between two places in the weather (docs/cloud/we/between.md); a ValleyLife provider. It has no meetings of its own: it offers
## the rows of data/surfacing/road_weather.json to the road's own director (WildEncounters) when the sky, the ground and a spot ahead allow them,
## and does what those rows ask for that a road meeting did not know yet:
##   offer    encounter_hooks: a kind and where it stands: under a tree by the road, at a bridge, on the road itself
##   heard    in fog a bell and a sheep are heard long before anybody is seen
##   over     the weather that made them stand there is over: whoever he has not spoken with goes on
##   after    a night under cover, a soaking, a fire's warmth; and who knows him again (RoadWeather.bind)
## Nothing is saved here: the meeting that waits, what came today and the names are WildEncounterLog's.

const PROVIDER := "way_meets"
const BELL := &"pl_bell_far"
const SHEEP := &"sheep_baa"

static var off := false                 # tests only: the road as it was

var sky := {}                           # what is so out there, as last read
var _over := -1.0                       # the minute at which the weather of who stands there was over
var _over_id := 0
var _ring := 0.0
var heard := 0
var _fire: Node3D = null
var _fire_id := 0


static func of(host: Node) -> ValleyWayMeets:
	return ValleyLife.of(host).provider(PROVIDER) as ValleyWayMeets


static func _slot_record(lv: Node) -> Dictionary:
	return WildEncounterLog.of(lv.get(&"session")).slot(int(lv.get(&"local_slot")))


static func _day(lv: Node) -> int:
	return floori(WildEncounters.now_min(lv) / 1440.0)


static func _wild(lv: Node) -> WildEncounters:
	return ValleyLife.of(lv).provider(WildEncounters.PROVIDER) as WildEncounters


## What the weather and the hour make of the road now: the words the rows' `sky` is written in.
static func sky_of(lv: Node) -> Dictionary:
	var s := lv.get(&"session") as ValleySession
	if WeatherActs.strength(s) <= 0.0:
		return {}
	var st := WeatherActs.state(s)
	var h := DayLight.sun_hour(WildEncounters.hour_of(lv))             # by the sun, not by the bell: it is dark at five in midwinter
	var hours := RoadWeather.span("fire_hours")
	var fire := WeShelter.fire_burns(st, WeatherActs.strength(s)) and WeatherActs.shelter(s) == &""
	return {"rain": st == "rain", "storm": st == "storm", "fog": st == "fog", "mud": WeatherActs.mire01(s) > 0.0 and WeatherActs.snow01(s) < WeatherActs.SNOW_FELT,
		"river": WeatherActs.river_state(s) != &"low", "cold": fire and float(WeatherActs.loads(s)[&"cold"]) > 0.0,
		"night": fire and (h >= hours.x or h < hours.y), "ice": s.weather_sim.ground_ice_bps > 0, "fair": WeatherActs.shelter(s) == &"" and st != "fog"}


# ------------------------------------------------------------------ the offer

func encounter_hooks(lv: Node, pos: Vector3) -> Array:
	var out: Array = []
	if off or not WildEncounters.is_country(lv):
		return out
	sky = sky_of(lv)
	if sky.is_empty():
		return out
	var st := _slot_record(lv)
	var day := _day(lv)
	var wild := _wild(lv)
	var place := wild.place_info(lv, pos)
	if not bool(place["on_road"]) or bool(place["in_town"]):
		return out
	for k: String in RoadWeather.fitting(sky):
		if not RoadWeather.may_come(st, k, day):
			continue
		var at := _spot(lv, wild, place, k)
		if at.is_finite():
			out.append(_hook(lv, k, at, {"name": _name(lv, int(st["seq"])), "scene": RoadWeather.times(st, k)}, 0))
	var b := RoadWeather.again(st, day) if bool(sky["fair"]) else {}
	if not b.is_empty():
		var k2 := RoadWeather.THANKS if String(b["how"]) == RoadWeather.HELPED else RoadWeather.GRUDGE
		if RoadWeather.may_come(st, k2, day):
			out.append(_hook(lv, k2, Vector3.INF, {"name": String(b["name"]), "deed": RoadWeather.deed_words(b)}, int(b["id"])))
	return out


## Where the road keeps quiet for a town ahead or for words just gone, may one of these stand there all the same? The roads between two places are so
## short that those two holds leave hardly a stretch of them; and these are few (`per_day`).
static func may_break_in(lv: Node) -> bool:
	if off or not WildEncounters.is_country(lv) or int(RoadWeather.num("per_day")) < 1:
		return false
	var q := ValleyLife.of(lv).quiet
	if q.since_words() < RoadWeather.num("words_s") or q.near_ahead(RoadWeather.num("town_ahead_m")):
		return false
	var st := _slot_record(lv)
	var day := _day(lv)
	return RoadWeather.fitting(sky_of(lv)).any(func(k: String) -> bool: return RoadWeather.may_come(st, k, day))


static func _hook(_lv: Node, kind: String, at: Vector3, facts: Dictionary, bond: int) -> Dictionary:
	var h := {"kind": kind, "weight": RoadWeather.num("weight"), "source": PROVIDER, "ref": str(bond), "facts": facts}
	if at.is_finite():
		h["at"] = at
	return h


static func _name(lv: Node, n: int) -> String:
	return String(RoadParties.names_of(WildEncounters._seed(lv.get(&"session")), 7000 + n, 1)[0])


## Where `kind` would stand before him: beside a tree, at a bridge, or on the road (Vector3.INF: nowhere here).
func _spot(lv: Node, wild: WildEncounters, place: Dictionary, kind: String) -> Vector3:
	var w := lv.get(&"world") as ValleyWorld
	match kind:
		"sky_oak", "sky_storm_oak":
			return _by_tree(lv, wild, place, w)
		"sky_river":
			return _by_bridge(lv, w, place, false)
		"sky_ice":
			return _by_bridge(lv, w, place, true)
		"sky_cart":
			var on := _ahead(lv, wild, place)
			if not on.is_finite() or _paved(w, on):
				return Vector3.INF
		"sky_fire":
			for side: float in [4.5, -4.5, 6.0, -6.0]:
				var by := _beside(lv, wild, place, side)
				if by.is_finite() and _clear(w, by):
					return by
			return Vector3.INF
	return _ahead(lv, wild, place)


## How much farther ahead than for a walker, by his pace: a rider wants the time to see them and draw rein.
static func _farther(lv: Node) -> float:
	var a := lv.get(&"player_actor") as RigActor
	var hb := a.carrier as HorseBody if a != null and is_instance_valid(a) else null
	return hb.speed * RoadWeather.num("notice_s") if hb != null else 0.0


## On the road before him, where WildEncounters would set somebody down, or farther for a rider.
static func _ahead(lv: Node, wild: WildEncounters, place: Dictionary) -> Vector3:
	var more := _farther(lv)
	var r: Dictionary = wild.roads(lv).get(String(place["road"]), {})
	if more < 1.0 or r.is_empty():
		return wild.place_ahead(lv, place)
	var s := float(place["s"]) + float(place.get("s_dir", 1.0)) * (RoadWeather.span("ahead_m").x + more)
	if s < float(r["s0"]) + 2.0 or s > float(r["s1"]) - 2.0:
		return Vector3.INF                               # the road ends before that
	var q := WildEncounters._road_xz(r, s)
	return Vector3(q.x, WildEncounters._ground(lv, q.x, q.y, 0.0), q.y)


## Laid ways are never mud (the lead, 25 December).
static func _paved(w: ValleyWorld, at: Vector3) -> bool:
	return ValleyWeRoads.paved_at(w, at)


## Is there room for somebody to sit at `at` with a fire before them: no stone, trunk or wall in it.
static func _clear(w: ValleyWorld, at: Vector3) -> bool:
	if w == null or not w.is_inside_tree():
		return true
	var ball := SphereShape3D.new()
	ball.radius = 1.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.transform.origin = at + Vector3(0.0, 2.0, 0.0)              # over the ground itself: what stands higher than half a metre
	q.collision_mask = 1
	return w.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## `side` metres off the road, where one would stand on it.
static func _beside(lv: Node, wild: WildEncounters, place: Dictionary, side: float) -> Vector3:
	var at := _ahead(lv, wild, place)
	if not at.is_finite():
		return at
	var d: Vector2 = place["dir"]
	var q := Vector2(at.x, at.z) + Vector2(-d.y, d.x) * side
	return Vector3(q.x, WildEncounters._ground(lv, q.x, q.y, at.y), q.y)


static func _by_tree(lv: Node, wild: WildEncounters, place: Dictionary, w: ValleyWorld) -> Vector3:
	var r: Dictionary = wild.roads(lv).get(String(place["road"]), {})
	if r.is_empty():
		return Vector3.INF
	var ahead := RoadWeather.span("ahead_m")
	var more := _farther(lv)
	var m := ahead.x + more
	while m <= ahead.y + more:
		var q := WildEncounters._road_xz(r, clampf(float(place["s"]) + float(place.get("s_dir", 1.0)) * m, float(r["s0"]) + 2.0, float(r["s1"]) - 2.0))
		var tree := ValleyOpenSky.tree_near(w, q, RoadWeather.num("tree_m"))
		if tree.is_finite():
			var p := tree + (q - tree).normalized() * 1.1             # on the road's side of the trunk
			return Vector3(p.x, WildEncounters._ground(lv, p.x, p.y, 0.0), p.y)
		m += 6.0
	return Vector3.INF


## The near end of a bridge before him, a step off the way. `iced`: only where ice lies along its bank.
static func _by_bridge(lv: Node, w: ValleyWorld, place: Dictionary, iced: bool) -> Vector3:
	if w == null or w.region == null or w.region.design == null:
		return Vector3.INF
	var me := Vector2((place["pos"] as Vector3).x, (place["pos"] as Vector3).z)
	var going: Vector2 = (place["dir"] as Vector2) * float(place.get("s_dir", 1.0))
	for b: Dictionary in w.region.design.bridges:
		var mid: Vector2 = b["pos"]
		var to := mid - me
		if to.length() > RoadWeather.num("bridge_m") + float(b["half_len"]) or to.dot(going) <= 0.0:
			continue
		var d: Vector2 = b["dir"]
		var end := mid - d * signf(to.dot(d)) * (float(b["half_len"]) + 3.0)
		if end.distance_to(me) < WildEncounters.MIN_AHEAD_M:
			continue
		if iced and not _ice_by(lv, mid, d, float(b["half_len"])):
			continue
		var p := end + Vector2(-d.y, d.x) * (float(b["half_width"]) + 1.2)
		return Vector3(p.x, WildEncounters._ground(lv, p.x, p.y, 0.0), p.y)
	return Vector3.INF


static func _ice_by(lv: Node, mid: Vector2, d: Vector2, half: float) -> bool:
	var ice := ValleyWeIce.of(lv)
	if ice == null:
		return false
	var side := Vector2(-d.y, d.x)
	for off_m: float in [4.0, -4.0, 8.0, -8.0]:
		var t := -half
		while t <= half:
			var q := mid + d * t + side * off_m
			if ice.kind_at(Vector3(q.x, 0.0, q.y)) != "":
				return true
			t += 1.0
	return false


# ------------------------------------------------------------------ while they stand there

func on_valley_tick(lv: Node, dt: float) -> void:
	var a := lv.get(&"player_actor") as RigActor
	if a == null or not is_instance_valid(a):
		return
	var e := _wild(lv).live_of(int(lv.get(&"local_slot")))
	var own := not e.is_empty() and String(e["state"]) == "waiting" and RoadWeather.is_own(String(e["kind"]))
	_tend_fire(lv, e, own or not e.is_empty() and _fire_id == int(e["id"]))
	if not own:
		_over = -1.0
		return
	var m := (e["pos"] as Vector3).distance_to(a.global_position)
	if String(e["kind"]) == "sky_fog":
		_ring_bell(lv, e, m, dt)
	_let_go(lv, e, m)


## A bell and now and then the flock, louder as he comes nearer: heard before anybody is seen.
func _ring_bell(lv: Node, e: Dictionary, m: float, dt: float) -> void:
	_ring -= dt
	if _ring > 0.0 or m > RoadWeather.num("hear_m") or bool(e.get("seen", false)):
		return
	_ring = RoadWeather.num("hear_every_s")
	var bank := lv.get(&"sound_bank") as SoundBank
	if bank == null:
		return
	heard += 1
	bank.play_3d(BELL if heard % 3 != 0 else SHEEP, (e["pos"] as Vector3) + Vector3.UP, SoundBank.BUS_SFX, heard, int(lv.get(&"local_slot")), 1.15, 0.0, RoadWeather.num("hear_m") * 1.2)


## The rain is over, the fog has lifted: whoever stood there for it goes on, if he has not spoken with them and does not stand by them.
func _let_go(lv: Node, e: Dictionary, m: float) -> void:
	var asks: Array = WildEncounterDirector.doc()["kinds"][String(e["kind"])]["sky"]
	var now := WildEncounters.now_min(lv)
	if _over_id != int(e["id"]):
		_over_id = int(e["id"])
		_over = -1.0
	sky = sky_of(lv)
	if asks.has("again") or asks.any(func(k: String) -> bool: return bool(sky.get(k, false))):
		_over = -1.0
		return
	if _over < 0.0:
		_over = now
	if now - _over >= RoadWeather.num("over_min") and m > WildEncounters.MIN_AHEAD_M and not bool(e.get("seen", false)):
		_wild(lv).pass_by(lv)


## The fire they sit at (drawn only where people are).
func _tend_fire(lv: Node, e: Dictionary, wanted: bool) -> void:
	var on := wanted and StandIns.shown() and String(e["kind"]) == "sky_fire"
	if _fire != null and (not on or _fire_id != int(e["id"])):
		if is_instance_valid(_fire):
			_fire.queue_free()
		_fire = null
		_fire_id = 0
	if on and _fire == null:
		_fire_id = int(e["id"])
		var face := float(e.get("face", 0.0))
		var at := (e["pos"] as Vector3) + Vector3(sin(face), 0.0, cos(face)) * 1.3
		_fire = ValleyShelter.small_fire(lv, Vector3(at.x, WildEncounters._ground(lv, at.x, at.z, at.y), at.z))


# ------------------------------------------------------------------ after

func on_encounter_outcome(lv: Node, hook: Dictionary, choice: String, out: Dictionary) -> void:
	var st := _slot_record(lv)
	var ref := int(String(hook.get("ref", "0")))
	var kind := String(hook["kind"])
	if choice == "passed":
		return
	var eff: Dictionary = out.get("eff", {})
	var s := lv.get(&"session") as ValleySession
	var slot := int(lv.get(&"local_slot"))
	if String(eff.get("dry", "")) == "soak":
		s.needs.soak(slot, 90.0)
	if bool(eff.get("warm", false)):
		s.needs.warm_and_dry(slot)
	if bool(eff.get("settles", false)):
		RoadWeather.settle(st, ref)
	var e := _wild(lv).live_of(slot)
	if String(eff.get("bond", "")) != "" and not e.is_empty() and String(e["kind"]) == kind:
		RoadWeather.bind(st, e, String(eff["bond"]), _day(lv))
	if String(eff.get("echo", "")) != "" and not e.is_empty():
		WildEvening.set_echo(st, WildEncounterDirector.fill(String(eff["echo"]), e["vars"]))


## WildEncounters set `kind` down: it counts for today, and who came again is not looked for twice in a day.
func on_encounter_placed(lv: Node, hook: Dictionary) -> void:
	var st := _slot_record(lv)
	RoadWeather.placed(st, String(hook["kind"]), _day(lv))
	var b := RoadWeather.bond(st, int(String(hook.get("ref", "0"))))
	if not b.is_empty():
		b["last"] = _day(lv)
