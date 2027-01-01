class_name ValleyShelter
extends RefCounted
## Cloud WE: a roof as a reason to stop (docs/cloud/we/shelter.md); a ValleyLife provider. WeShelter says what keeps the weather off; this one
## knows where he stands and does what follows from it:
##   ON HIM    under any roof he stays dry, behind a wall the gale does not chill him, in a room the air is milder (`env`, asked by LivingValley's
##             and ValleyNeeds' own ticks); out in a cold gale the wind goes through his coat
##   HOURS     waiting (ValleyRest's card) says how he would sit; hours in foul weather without a roof leave him wet and cold and his horse stiff,
##             under one he dries; one more choice waits until it has gone by, by the forecast that will bring it
##   FIRE      wet or cold he can make a small fire, where the wet does not fall on it
##   A SIGN    in foul weather a roof he can see is told, once
##   COMPANY   somebody else may have come in out of it already: they stand there before he comes and are gone after it
## Who comes hangs on the seed, the place and the turn of the weather; the turn in which they came is kept with the place (WildPlacesStore,
## `shelters`), so a load finds the same person still there. Nothing else is saved.

const NAME := "shelter"
const READ_S := 0.25
const SLOW_S := 1.0
const FIRE_S := 90.0
const FIRE_WARM_M := 3.0
const ID := "shelter:"
const KEPT := "shelters"
const HORSE_NEAR_M := 40.0

var now: Dictionary = WeShelter.OPEN        # WeShelter.here where he stands
var box := AABB()                           # the room round him, for the drawn rain to stay out of
var company := {}                           # place id -> {turn, who, at, yaw, up}
var said: Array[String] = []                # tests
var last_wait := {}                         # tests: what the last hours did
var planted := ""                           # tests: "open" = no roof keeps anything off, as it was; "always" = company in every weather; "any_horse" = the one for sale counts as his, as it was

var _at := Vector3.INF
var _age := INF
var _slow := 0.0
var _fire: Node3D = null
var _fire_left := 0.0
var _people: StandIns = null
var _card: InteractionCardPresenter = null
var _with := ""
var _told := {}                             # "place turn" -> true
var _fresh := 0.0                           # so long after a load whoever shelters by him is found where they stood


static func of(host: Object) -> ValleyShelter:
	var vl := ValleyLife.of(host as Node) if host is Node and is_instance_valid(host) else null
	return vl.provider(NAME) as ValleyShelter if vl != null else null


static func words() -> Dictionary:
	return WeWeatherLife.doc().get("shelter", {})


static func word(key: String, args: Dictionary = {}) -> String:
	return String(words().get(key, "")).format(args)


# ------------------------------------------------------------------ on him

## Where the local player stands, read anew when he has moved or a quarter second is over.
func read(host: Node) -> Dictionary:
	var a := host.get(&"player_actor") as RigActor
	if a == null or not is_instance_valid(a) or not a.is_inside_tree() or bool(host.get(&"_in_dungeon")) or planted == "open":
		now = WeShelter.OPEN
		return now
	if _age < READ_S and a.global_position.distance_to(_at) < 0.5:
		return now
	_age = 0.0
	_at = a.global_position
	now = WeShelter.here(a.get_world_3d().direct_space_state, _at, WeatherActs.wind_ms(host), [a.get_rid()])
	return now


## The body's surroundings (`env` of NeedsSim) as a roof, a wall or the open wind leave them. His own house has rules of its own (lane N).
static func env(host: Node, slot: int, e: Dictionary) -> Dictionary:
	var o := of(host)
	if o == null or slot != int(host.get(&"local_slot")) or bool(host.get(&"_in_dungeon")) or ValleyHouseInside.sheltered(host):
		return e
	var h := o.read(host)
	var gale := float(WeatherActs.loads(host)[&"gale"])
	e["rain"] = 0.0 if bool(h["roof"]) else float(e.get("rain", 0.0)) * ValleyPlaces.felt(host, slot, "dry")      # cloud W: a cloak that sheds it
	if h["kind"] == &"room":
		var air := float(e.get("ambient_temp_c", 12.0))
		e["ambient_temp_c"] = maxf(air, minf(air + WeShelter.num("room_c", 6.0), WeShelter.num("room_most_c", 13.0)))
	if not bool(h["lee"]) and gale > 0.0:
		e["wind_chill"] = WeShelter.num("wind_chill", 1.2) * gale * WeatherActs.bears(host, &"gale") * minf(1.0, WeatherActs.strength(host))
	if o.fire_warms():
		e["near_hearth"] = true
		e["hearth_strength"] = maxf(float(e.get("hearth_strength", 0.0)), 1.0)
	return e


## The box the drawn rain stays out of: his own house's, else the roofed place he stands in.
static func rain_box(host: Node) -> AABB:
	var b := ValleyHouseInside.roof_box(host)
	if b.size != Vector3.ZERO:
		return b
	var o := of(host)
	var by_foot := o.box if o != null else AABB()
	# The taproom is known whole: felt for from where one stands, the benches and guests hid half of it, and a streak of rain hung by the bar.
	var hall := FlagonDoor.of(host).hall_box()
	var me := host.get(&"player_actor") as Node3D
	if hall.size != Vector3.ZERO and (by_foot.size == Vector3.ZERO or (is_instance_valid(me) and hall.grow(0.5).has_point(me.global_position))):
		return hall
	return by_foot


func _box(a: RigActor) -> AABB:
	if not bool(now["roof"]):
		return AABB()
	var space := a.get_world_3d().direct_space_state
	var p := a.global_position
	var from := p + Vector3(0.0, WeShelter.CHEST_M, 0.0)
	var lo := Vector3(p.x, p.y - 0.5, p.z)
	var hi := Vector3(p.x, p.y + 3.5, p.z)
	for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + d * 6.0, 1, [a.get_rid()]))
		var far := 6.0 if hit.is_empty() else from.distance_to(hit["position"])
		var r := 0.0
		while r + 0.75 <= far and WeShelter.over(space, p + d * (r + 0.75), [a.get_rid()]):
			r += 0.75
		var end := p + d * minf(far, r + 0.35)
		lo = Vector3(minf(lo.x, end.x), lo.y, minf(lo.z, end.z))
		hi = Vector3(maxf(hi.x, end.x), hi.y, maxf(hi.z, end.z))
	return AABB(lo, hi - lo)


# ------------------------------------------------------------------ hours

## Is it weather one looks for a roof in: &"wet" or &"hard" as people do (WeatherActs.shelter), &"cold" in hard frost or a gale, &"" not?
static func asks(host: Node) -> StringName:
	var by := WeatherActs.shelter(host)
	if by != &"":
		return by
	var l := WeatherActs.loads(host)
	var from := float((WeatherActs.rules().get("hard", {}) as Dictionary).get("from", 0.5))
	return &"cold" if float(l[&"cold"]) >= from or float(l[&"gale"]) >= from else &""


## Hours (game minutes) until it has gone by, -1 when it holds past `most`.
static func fair_in(host: Variant, most: int) -> int:
	if WeatherActs.shelter(host) == &"":
		return 0
	var h := WeatherActs.fair_in_h(host, ceili(float(most) / 60.0))
	var m := ceili(h * 60.0) + 5
	return m if h >= 0.0 and m <= most else -1


func _horse(host: Node) -> HorseBody:
	var a := host.get(&"player_actor") as RigActor
	var vm := ValleyMounts.of(host) if host.has_node(ValleyMounts.NODE_NAME) else null
	if vm == null or a == null:
		return null
	if planted == "any_horse":
		return vm.body(int(host.get(&"local_slot")))
	return vm.his_near(int(host.get(&"local_slot")), a.global_position, HORSE_NEAR_M)


func horse_dry(hb: HorseBody) -> bool:
	return hb.mode == &"stabled" or planted != "open" and WeShelter.over(hb.get_world_3d().direct_space_state, hb.global_position + Vector3(0.0, 0.6, 0.0))


## In a town there are doors to knock at: no fire of his own between the houses. Home's town is its houses and not its whole valley (the
## country's towns are asked by their own edge): no roof was told between the fields of home, and no fire allowed there.
const HOME_TOWN_M := 85.0

static func _in_town(host: Node) -> bool:
	var w := host.get(&"world") as ValleyWorld
	var a := host.get(&"player_actor") as Node3D
	if w == null or a == null:
		return true
	var at := w.hamlet_containing(a.global_position)
	if at < 0:
		return false
	var home := w.region != null and at == w.built_hamlet_idx and ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(Vector2(a.global_position.x, a.global_position.z))
	return not home or Vector2(a.global_position.x, a.global_position.z).length() < HOME_TOWN_M


## What ValleyRest's card says of where he sits, and the choices that come of it: {body, facts, choices}, {} in fair weather with nothing to dry.
func card_rows(host: Node, visible_now: int) -> Dictionary:
	if bool(host.get(&"_in_dungeon")) or WeatherActs.strength(host) <= 0.0:
		return {}
	_age = INF
	var h := read(host)
	var by := asks(host)
	var st := _needs_state(host)
	var bad := float(st.get("wetness", 0.0)) >= 25.0 or float(st.get("cold", 0.0)) >= 25.0
	if by == &"" and not bad:
		return {}
	var out := {"body": "", "facts": [], "choices": []}
	var kind := String(h["kind"]) if String(h["kind"]) != "" else "open"
	(out["facts"] as Array).append({"k": word("fact_roof"), "v": word("roof_" + kind)})
	if by != &"":
		var hb := _horse(host)
		out["body"] = word("body_dry" if bool(h["roof"]) else ("body_lee" if bool(h["lee"]) and by == &"cold" else ("body_open" if hb == null or horse_dry(hb) else "body_open_horse")))
		if hb != null:
			(out["facts"] as Array).append({"k": word("fact_horse"), "v": word("horse_dry" if horse_dry(hb) else "horse_out")})
		var m := fair_in(host, ValleyRest.MAX_WAIT_MIN)
		if m > 0:
			(out["choices"] as Array).append({"id": "wait_fair", "text": word("wait_fair", {"until": ValleyRest.clock_text(visible_now + m)}), "enabled": true, "minutes": m})
	if bad and not _in_town(host) and not fire_warms():
		var no := fire_refusal(host)
		(out["choices"] as Array).append({"id": "shelter_fire", "text": word("fire"), "enabled": no == "", "hint": no})
	return out


static func _needs_state(host: Node) -> Dictionary:
	var s := host.get(&"session") as ValleySession
	return s.needs.state_of(int(host.get(&"local_slot"))) if s != null and s.needs != null and s.needs.mode != NeedsSim.MODE_OFF else {}


## Why a fire of his would not burn where he stands ("" it would): the wet falls on it, or the wind has it.
func fire_refusal(host: Node) -> String:
	var h := read(host)
	if not bool(h["roof"]) and not WeShelter.fire_burns(WeatherActs.state(host), WeatherActs.strength(host)):
		return word("no_fire_wet")
	if not bool(h["lee"]) and float(WeatherActs.loads(host)[&"gale"]) >= WeShelter.num("fire_gale", 0.4):
		return word("no_fire_wind")
	return ""


func fire_warms() -> bool:
	return _fire != null and is_instance_valid(_fire) and _fire_left > 0.0 and _at.is_finite() and _fire.global_position.distance_to(_at) < FIRE_WARM_M


## Half an hour by a small fire: dry and warm, as at any hearth (NeedsSim.warm_and_dry).
func make_fire(host: Node) -> Dictionary:
	var no := fire_refusal(host)
	if no != "":
		_say(host, no)
		return {"ok": false, "id": "shelter_fire", "error": no}
	var a := host.get(&"player_actor") as RigActor
	var fwd := Vector3(sin(a.face_yaw), 0.0, cos(a.face_yaw))
	_light(host, a.global_position + fwd * 1.1)
	var s := host.get(&"session") as ValleySession
	var res := ValleyOrientation.pass_then(host, 30, ValleyOrientation.WAIT_TITLE, word("fire_line"), func() -> void:
		s.needs.warm_and_dry(int(host.get(&"local_slot")))
		_say(host, word("fire_done")))
	res["id"] = "shelter_fire"
	return res


func _light(host: Node, at: Vector3) -> void:
	_put_out()
	_fire = small_fire(host, at)
	_fire_left = FIRE_S


## A few sticks that burn at `at`: his own, or somebody's by the road (ValleyWayMeets).
static func small_fire(host: Node, at: Vector3, size := 0.8, lift := 0.05) -> Node3D:
	var fire := Node3D.new()
	fire.name = "SmallFire"
	host.add_child(fire)
	fire.global_position = at
	var f := VoxelFlame.new()
	f.size = size
	f.position = Vector3(0.0, lift, 0.0)
	fire.add_child(f)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.3)      # firelight, the same amber as the valley's other fires
	l.light_energy = 1.8
	l.omni_range = 6.0
	l.position = Vector3(0.0, 0.65 + lift, 0.0)
	fire.add_child(l)
	return fire


func _put_out() -> void:
	if _fire != null and is_instance_valid(_fire):
		_fire.queue_free()
	_fire = null
	_fire_left = 0.0


## Before the clock moves on by `minutes`: how he and his horse sit now, and how much of that time the weather is foul.
func before_hours(host: Node, minutes: int) -> Dictionary:
	if WeatherActs.strength(host) <= 0.0 or _needs_state(host).is_empty():
		return {}
	_age = INF
	var h := read(host).duplicate()
	var by := asks(host)
	var clears := fair_in(host, minutes)
	var hb := _horse(host)
	var s := host.get(&"session") as ValleySession
	return {"here": h, "asks": by, "foul": 0 if by == &"" else (clears if clears > 0 else minutes), "minutes": minutes, "damp": WeatherActs.damp01(host) * ValleyPlaces.felt(host, int(host.get(&"local_slot")), "dry"),
		"air": WeatherActs.air_c(host), "gale": float(WeatherActs.loads(host)[&"gale"]) * WeatherActs.bears(host, &"gale"), "horse": hb, "horse_dry": hb == null or horse_dry(hb),
		"insulation": ValleyWeRoads.insulation_of(host, int(host.get(&"local_slot"))), "wet": float(s.needs.state_of(int(host.get(&"local_slot")))["wetness"])}


## ... and what those hours did. Never more than NeedsSim.chill allows, never harm; it was on the card before he chose.
func after_hours(host: Node, b: Dictionary) -> void:
	last_wait = b
	if b.is_empty() or int(b["minutes"]) < 30:
		return
	var s := host.get(&"session") as ValleySession
	var slot := int(host.get(&"local_slot"))
	var h: Dictionary = b["here"]
	var foul := int(b["foul"])
	var dry_h := float(int(b["minutes"]) - (0 if bool(h["roof"]) else foul)) / 60.0
	var wet := float(b["wet"])
	if foul >= 30 and not bool(h["roof"]):
		var falls := float(b["damp"]) * 100.0
		wet = maxf(wet, falls)
		s.needs.chill(slot, NeedsSim.chill_level(wet, float(b["air"]), 0.0 if bool(h["lee"]) else WeShelter.num("wind_chill", 1.2) * float(b["gale"]), float(b["insulation"])))
	wet *= pow(0.5, dry_h / maxf(0.1, WeShelter.num("dries_h", 1.0)))
	s.needs.soak(slot, wet)
	var hv: Variant = b["horse"]
	if foul >= 60 and is_instance_valid(hv) and not bool(b["horse_dry"]):
		var hb := hv as HorseBody
		hb.stamina = minf(hb.stamina, WeShelter.num("horse_stiff", 0.4) * MountData.rf("stamina_max", 100.0))
		_say(host, word("horse_stiff"))


# ------------------------------------------------------------------ the valley's tick

func on_loaded(_lv: Node) -> void:
	_put_out()
	for id: String in company.keys():
		_gone(id)
	_told.clear()
	_fresh = 10.0
	_age = INF
	box = AABB()


func on_valley_tick(lv: Node, dt: float) -> void:
	_age += dt
	_fresh = maxf(0.0, _fresh - dt)
	if _fire != null:
		_fire_left -= dt
		if _fire_left <= 0.0:
			_put_out()
	_slow += dt
	if _slow < SLOW_S:
		return
	_slow = 0.0
	var a := lv.get(&"player_actor") as RigActor
	if a == null or not is_instance_valid(a) or not a.is_inside_tree() or bool(lv.get(&"_in_dungeon")):
		return
	read(lv)
	if StandIns.shown():
		_keep_box(lv, a)
	var pl := ValleyLife.of(lv).provider("places") as ValleyPlaces
	if pl == null or pl.bodies == null or not is_instance_valid(pl.bodies):
		return
	_tend_company(lv, pl, a.global_position)
	_look_for_a_roof(lv, pl, a)


func _keep_box(lv: Node, a: RigActor) -> void:
	var b := _box(a) if WeatherActs.shelter(lv) != &"" else AABB()
	if (b.size == Vector3.ZERO) != (box.size == Vector3.ZERO) or b.get_center().distance_to(box.get_center()) > 1.5:
		box = b
		if lv.has_method(&"apply_live_weather_to_scene"):
			lv.call(&"apply_live_weather_to_scene")


# ------------------------------------------------------------------ roofs of the places round him

## The dry spots of a place as it stands: [{pos (world), bits}], the best walled first.
static func dry_spots(stand: PoiBodyStand, id: String) -> Array:
	var out: Array = []
	if not stand.is_up(id):
		return out
	var x := stand.node_of(id).global_transform
	for r: Dictionary in stand.made_of(id).get("cover", []):
		out.append({"pos": x * (r["pos"] as Vector3), "bits": int(r["bits"])})
		if r.has("way"):
			out[-1]["way"] = x * (r["way"] as PackedVector3Array)
	return out


static func _off(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Where nobody is asked in: something lives there that bites (a den, ValleyPlaces' nests), or the data says so.
static func _asked_in(pl: ValleyPlaces, id: String) -> bool:
	return pl.nest_by_id(id).is_empty() and String(pl.bodies.rows[id]["kind"]) not in (WeShelter.rules().get("not_asked_in", []) as Array)


func _look_for_a_roof(lv: Node, pl: ValleyPlaces, a: RigActor) -> void:
	var by := asks(lv)
	if by == &"" or by == &"wet" and WeatherActs.rain01(lv) <= 0.0 or bool(now["roof"]) or _in_town(lv):
		return
	var turn := _turn(lv)
	var sky := ValleyLife.of(lv).provider(ValleyOpenSky.NAME) as ValleyOpenSky
	var reach := WeShelter.num("seen_m", 160.0) * WeatherActs.sight(lv, -1.0)
	for id: String in pl.bodies.rows:
		if _told.has("%s %d" % [id, turn]) or _off(pl.bodies.rows[id]["pos"], a.global_position) > reach or not _asked_in(pl, id):
			continue
		var dry := dry_spots(pl.bodies, id)
		if dry.is_empty():
			continue
		var at: Vector3 = dry[0]["pos"]
		if not bool(pl.sees(lv, at, reach, PoiBody.tall_m(String(pl.bodies.rows[id]["kind"]))).get("seen", false)):
			continue
		var room := WeShelter.count(int(dry[0]["bits"])) >= WeShelter.ROOM_WALLS
		var title := String((pl.wp.places.get(String(pl.bodies.rows[id]["kind"]), {}) as Dictionary).get("title", "")) if pl.is_discovered(lv, id) else ""
		var text := word("sign_room" if room else "sign_roof", {"dir": pl._dir_word(a.global_position, at), "m": roundi(_off(at, a.global_position) / 10.0) * 10})
		if title != "":
			text += " " + word("sign_name", {"title": title})
		if sky == null or sky._sign(lv, "roof:" + id, turn, text):
			_told["%s %d" % [id, turn]] = true
			said.append(text)
			if sky == null:
				_say(lv, text)
		return


static func _turn(lv: Node) -> int:
	@warning_ignore("integer_division")
	return ValleyOrientation.visible_minute(lv) / 360


# ------------------------------------------------------------------ company

## Who else came in out of it, by the seed, the place and the turn of the weather. They come and go only where he does not see it.
func _tend_company(lv: Node, pl: ValleyPlaces, me: Vector3) -> void:
	var by := WeatherActs.shelter(lv) if planted != "always" else &"hard"
	var turn := _turn(lv)
	for id: String in company.keys():
		var c: Dictionary = company[id]
		var far := _off(c["at"], me) > WeShelter.num("unseen_m", 30.0)
		if not pl.bodies.is_up(id) or far and (by == &"" or not _comes(lv, id, turn)):
			_gone(id)
			(pl.store(lv).places.get(id, {}) as Dictionary).erase(KEPT)
	if by == &"":
		return
	for id: String in pl.bodies.rows:
		if company.has(id) or not pl.bodies.is_up(id):
			continue
		var d := _off(pl.bodies.rows[id]["pos"], me)
		if d > PoiBodyStand.PEOPLE_M or d < WeShelter.num("unseen_m", 30.0) and _fresh <= 0.0 or not _asked_in(pl, id) or not _comes(lv, id, turn) and _kept(lv, pl, id, turn) < 0:
			continue
		if not pl.bodies.is_settled(id):              # its walls may still move: whoever sat down now would be found two metres off after a load
			_fresh = maxf(_fresh, 3.0) if _fresh > 0.0 else 0.0
			continue
		var spot := _seat(pl, id)
		if spot.is_empty():
			continue
		var came := _kept(lv, pl, id, turn)
		if came < 0:
			came = turn - 1 if _since_before(lv, id, turn) else turn
			pl.store(lv).place(id)[KEPT] = came
		var who := _who(lv, id, came)
		company[id] = {"turn": came, "who": who, "at": spot["pos"], "yaw": spot["yaw"]}
		if _people == null or not is_instance_valid(_people):
			_people = StandIns.make(lv, "ShelterPeople")
		_people.person(id, {"role": StringName(String(who.get("role", "commoner")))}, spot["pos"], float(spot["yaw"]), StringName(String(who.get("does", "idle_look"))))


## The turn in which whoever is at `id` came, as the save has it; -1 nobody, or so long ago that they have gone on.
static func _kept(lv: Node, pl: ValleyPlaces, id: String, turn: int) -> int:
	var at := int((pl.store(lv).places.get(id, {}) as Dictionary).get(KEPT, -1))
	return at if at >= 0 and turn - at >= 0 and turn - at <= 2 else -1


func _gone(id: String) -> void:
	if _people != null and is_instance_valid(_people):
		_people.drop_person(id)
	company.erase(id)


static func _draw(lv: Node, id: String, turn: int, salt: int) -> int:
	var s := lv.get(&"session") as ValleySession
	return posmod(hash([s.world_seed if s != null else 0, id, turn, salt]), 1000)


## Does somebody shelter at `id` in this turn (six hours)? They stay through the next while it goes on.
func _comes(lv: Node, id: String, turn: int) -> bool:
	if planted == "always":
		return true
	return _since_before(lv, id, turn) or float(_draw(lv, id, turn, 1)) < WeShelter.num("company", 0.4) * 1000.0


## ... somebody who came in the turn before and has not gone on yet?
static func _since_before(lv: Node, id: String, turn: int) -> bool:
	return float(_draw(lv, id, turn - 1, 1)) < WeShelter.num("company", 0.4) * 500.0


static func _who(lv: Node, id: String, turn: int) -> Dictionary:
	var list: Array = words().get("people", [])
	return list[_draw(lv, id, turn, 2) % list.size()] if not list.is_empty() else {}


## A dry spot for somebody to stand: off the door and off the things of the place, so that he still gets to them. In a place with a room it is in
## the room, closer to its things when it must be: nobody stands out under the eaves beside an open door.
const SEAT_OFF_M: Array[float] = [1.3, 1.0, 0.7]

static func _seat(pl: ValleyPlaces, id: String) -> Dictionary:
	var dry := dry_spots(pl.bodies, id)
	var rooms := dry.filter(func(r: Dictionary) -> bool: return WeShelter.count(int(r["bits"])) >= WeShelter.ROOM_WALLS)
	var things := pl.bodies.hooks_of(id).filter(func(h: Dictionary) -> bool: return String(h["kind"]) not in ["smoke", "steam", "inside"])
	for off: float in SEAT_OFF_M:
		for r: Dictionary in rooms:
			if _free(r["pos"], things, off):
				return _seated(pl, id, r)
	for r: Dictionary in dry:
		if _free(r["pos"], things, SEAT_OFF_M[0]):
			return _seated(pl, id, r)
	return {}


static func _free(p: Vector3, things: Array, off: float) -> bool:
	return things.all(func(h: Dictionary) -> bool: return (h["pos"] as Vector3).distance_to(p) >= off)


static func _seated(pl: ValleyPlaces, id: String, r: Dictionary) -> Dictionary:
	var out := _off_wall(int(r["bits"]))
	return {"pos": r["pos"], "yaw": atan2(out.x, out.y) + pl.bodies.node_of(id).global_rotation.y}


## The way (x, z) in which there are no walls: they look out at the weather.
static func _off_wall(bits: int) -> Vector2:
	var v := Vector2.ZERO
	for i in 8:
		if bits & (1 << i) == 0:
			v += Vector2(WeShelter.DIRS[i]).normalized()
	return v if v.length() > 0.1 else Vector2(0.0, 1.0)


# ------------------------------------------------------------------ the key

func interact_candidates(_lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var out: Array = []
	for id: String in company:
		var at: Vector3 = company[id]["at"]
		if at.distance_to(pos) < 3.0:
			out.append({"id": ID + id, "pos": at, "reach": 2.2, "fixed": false})
	return out


func interact_prompt(_lv: Node, t: Dictionary) -> String:
	var id := String(t["id"]).trim_prefix(ID)
	return word("prompt", {"who": String((company[id]["who"] as Dictionary).get("name", ""))}) if company.has(id) else ""


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var id := String(t["id"]).trim_prefix(ID)
	if not company.has(id):
		return false
	_with = id
	_present(lv, _line(lv, id, "greets"))
	return true


func _line(lv: Node, id: String, key: String) -> String:
	var who: Dictionary = company[id]["who"]
	var pool: Array = who.get(key, [])
	return String(pool[_draw(lv, id, int(company[id]["turn"]), 5) % pool.size()]) if not pool.is_empty() else ""


func _present(lv: Node, body: String) -> void:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "ShelterCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice.bind(weakref(lv)))
		_card.dismissed.connect(_on_dismissed.bind(weakref(lv)))
	var orch: Variant = lv.get(&"hud_orchestrator")
	_card.bind(orch if orch != null and is_instance_valid(orch) else null, int(lv.get(&"local_slot")))
	var who: Dictionary = company[_with]["who"]
	_card.present({"title": String(who.get("title", "")), "subtitle": word("company_sub"), "body": "\"%s\"" % body, "facts": [], "choices": [
		{"id": "weather", "text": word("ask_weather"), "enabled": true}, {"id": "road", "text": word("ask_road"), "enabled": true}, {"id": "leave", "text": word("ask_leave"), "enabled": true}]})
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func _on_choice(choice: String, ref: WeakRef) -> void:
	var lv := ref.get_ref() as Node
	if lv == null or not company.has(_with):
		return
	var text := answer(lv, _with, choice)
	if text == "":
		_card.dismiss()
		return
	said.append(text)
	_present(lv, text)


## What they say: the weather as it will truly be (ValleyOpenSky.traveller_says, which knows the land and the road ahead), and where they come from.
func answer(lv: Node, id: String, choice: String) -> String:
	match choice:
		"weather":
			var m := fair_in(lv, ValleyRest.MAX_WAIT_MIN)
			var how := word("says_by", {"when": WeWeatherLife.when_word(float(posmod(ValleyOrientation.visible_minute(lv), 1440)), float(m) / 60.0)}) if m > 0 else (word("says_holds") if m < 0 else word("says_over"))
			return how
		"road":
			var told := ValleyOpenSky.traveller_says(lv, hash(id))
			return (_line(lv, id, "came") + " " + told).strip_edges()
	return ""


func _on_dismissed(ref: WeakRef) -> void:
	var lv := ref.get_ref() as Node
	if lv != null and lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func _say(host: Node, text: String) -> void:
	if text == "":
		return
	said.append(text)
	if said.size() > 48:
		said.pop_front()
	var h: Variant = host.get(&"hud")
	if h is Object and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", text)
