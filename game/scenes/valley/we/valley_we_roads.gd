class_name ValleyWeRoads
extends Node
## The weather on the roads (cloud WE; WeatherActs is the one source, docs/cloud/we/roads.md). Made by LivingValley beside
## ValleyRoadTravel. It
##   - puts the ground's pace under the feet of whoever walks the valley (the player, his horse, those he fights or walks
##     with, the carts and the travellers of the road), with one word when the way first turns bad;
##   - tells the Chronicle the weather that lies here (Chronicle.set_road_weather, SIM_CONTRACT §20.18), so the caravans and
##     hosts near by meet the sky the player sees, and the news says what it was;
##   - answers what a trip costs in this weather, and which way it can go when a pass is shut (`way`).
## Nothing here is saved: all of it is read off the saved ground of the weather and the Chronicle's own save.

const NODE_NAME := "ValleyWeRoads"
const TICK_S := 0.25
## From this much lying snow a foot and a hoof are heard in it.
const SNOW_FELT := 0.2
const MUD_FELT := 0.15
const ROOF_M := 9.0

var planted_crowns := false         # tests: true = a crown is a roof, as it was
var host: Node = null
var told := {}                    # what the Chronicle was last told
var said_day := {}                # slot -> the day and the reason last spoken of
var thaw_day := {}                # slot -> the days in which the thaw was last spoken of
var last_word := ""
var _accum := TICK_S
var _told_id := 0
var _season := ""
var _feast_day := -1
var _dry_hour := -1                 # the hour the Chronicle was last asked for a drought
var _dry_town := 0                  # the town it was asked of
var _warm := {}                   # slot -> insulation
var _warm_at := {}


static func of(p_host: Node) -> ValleyWeRoads:
	var n := p_host.get_node_or_null(NODE_NAME) as ValleyWeRoads if p_host != null else null
	if n != null:
		return n
	n = ValleyWeRoads.new()
	n.name = NODE_NAME
	n.host = p_host
	p_host.add_child(n)
	return n


func _session() -> ValleySession:
	return host.get(&"session") as ValleySession if host != null and is_instance_valid(host) else null


func _process(dt: float) -> void:
	_accum += dt
	if _accum < TICK_S:
		return
	_accum = 0.0
	tick()


func tick() -> void:
	var s := _session()
	if s == null or s.weather_sim == null or not bool(host.get(&"_ready_done")):
		return
	_drought(s)
	tell_chronicle(s)
	_tell_season(s)
	var slot := int(host.get(&"local_slot"))
	var a := host.get(&"player_actor") as RigActor
	var under := bool(host.get(&"_in_dungeon"))
	var firm := true
	if a != null and is_instance_valid(a):
		firm = under or _roofed(a)
		var paved := firm or _paved(a.global_position)
		var held := 1.0 - WeatherActs.pace_him(s, WeatherActs.FOOT, paved)
		a.ground_pace = 1.0 if firm else (1.0 - held * (1.0 - ValleyPlaces.felt(host, slot, "footing"))) * ValleyOpenSky.gale_of(host, a.velocity)
		if a.carrier == null:
			ValleyOpenSky.felt(host, 1.0 if firm else WeOpenSky.gale_pace(host, a.velocity))
		_say(s, slot, a, firm or paved)
	var foes := host.get(&"combat_encounters") as ValleyCombatEncounters
	if foes != null and is_instance_valid(foes):
		var share := 1.0 if under else WeatherActs.pace_him(s, WeatherActs.FOOT)
		for f: Dictionary in foes._fighters:
			var fa: Variant = f.get("actor")
			if fa is RigActor and is_instance_valid(fa):
				(fa as RigActor).ground_pace = share if a == null or a.ground_pace < 1.0 else 1.0     # nobody fights on a better footing than he
	var mounts := ValleyMounts.of(host) if host.has_node(ValleyMounts.NODE_NAME) else null
	if mounts != null:
		for hv: Variant in (mounts.bodies.get(slot, {}) as Dictionary).values():
			var hb := hv as HorseBody
			if hb != null and is_instance_valid(hb):
				hb.ground_pace = 1.0 if under else WeatherActs.pace_him(s, WeatherActs.MOUNT, _paved(hb.global_position)) * ValleyOpenSky.gale_of(host, hb.velocity())
				if a != null and is_instance_valid(a) and a.carrier == hb:
					ValleyOpenSky.felt(host, 1.0 if under else WeOpenSky.gale_pace(host, hb.velocity()))
	var ai := host.get(&"ai_director") as AiDirector
	if ai != null and is_instance_valid(ai):
		if ai.traffic != null and is_instance_valid(ai.traffic):
			ai.traffic.pace_foot = WeatherActs.pace(s, WeatherActs.FOOT)
			ai.traffic.pace_cart = WeatherActs.pace(s, WeatherActs.HAUL)
		if ai.roadside_travellers != null and is_instance_valid(ai.roadside_travellers):
			ai.roadside_travellers.pace = WeatherActs.pace(s, WeatherActs.FOOT)


## How warm the slot is dressed, read once a second (what he wears changes by his own hand).
static func insulation_of(p_host: Node, slot: int) -> float:
	var we := p_host.get_node_or_null(NODE_NAME) as ValleyWeRoads if p_host != null else null
	if we == null:
		return 0.15
	var now := (p_host as LivingValley).play_ms() if p_host is LivingValley else Time.get_ticks_msec()
	if now - int(we._warm_at.get(slot, -10000)) >= 1000:
		we._warm_at[slot] = now
		we._warm[slot] = minf(ValleyWeSeasons.insulation(p_host.get(&"session"), slot) + ValleyPlaces.felt(p_host, slot, "warmth"), 0.95)      # cloud Y: a warm stone's day
	return float(we._warm[slot])


## A journey was opened in the same valley: its season is no turn of the year, and the Chronicle is told anew.
func on_loaded() -> void:
	thaw_day = {}
	_warm_at = {}
	_season = ""
	_dry_hour = -1
	_dry_town = 0
	told = {}
	_told_id = 0


## Once an hour of the clock: whether the history has a drought on the country round the active town. The sky keeps to it
## (WeatherClimateSim.set_dry_spell) from then on, so the failed harvest the Chronicle reckons is the one he sees.
func _drought(s: ValleySession) -> void:
	@warning_ignore("integer_division")
	var hour := s.weather_sim.current_tick / 60
	if hour == _dry_hour or s.chronicle == null:
		return
	var first := _dry_hour < 0
	_dry_hour = hour
	var dry := drought_at(s.chronicle, s.active_settlement_id)
	var came := _dry_town != 0 and _dry_town != s.active_settlement_id
	_dry_town = s.active_settlement_id
	if dry == s.weather_sim.dry_spell:
		return
	s.weather_sim.set_dry_spell(dry)
	var key := drought_word(dry, first, came)
	if key != "":
		last_word = ValleyRoadTravel.word(key)
		ValleyRoadTravel.of(host)._toast(last_word)


## What is told when the sky over him turns dry or wet again: nothing when it is he who came to another town's country,
## for no drought began or broke (people there speak of theirs), nor when a journey opens after one is over.
static func drought_word(dry: bool, first: bool, came: bool) -> String:
	if came or first and not dry:
		return ""
	return "drought_here" if dry else "drought_over"


static func drought_at(ch: Object, sid: int) -> bool:
	for row: Dictionary in ch.call(&"get_settlements"):       # signal_fit: ok the native Chronicle
		if int(row.get("id", 0)) == sid:
			return bool(row.get("drought", false))
	return false


## A new season is told when it turns, and a feast on its morning.
func _tell_season(s: ValleySession) -> void:
	var se := ValleyWeSeasons.season(s)
	if se != _season:
		if _season != "":
			last_word = ValleyWeSeasons.told(s)
			ValleyRoadTravel.of(host)._toast(last_word)
		_season = se
	@warning_ignore("integer_division")
	var day := ValleyOrientation.visible_minute(host) / 1440
	if day == _feast_day or posmod(ValleyOrientation.visible_minute(host), 1440) < 420:
		return
	_feast_day = day
	var f := ValleyWeSeasons.feast(host)
	if f != "":
		last_word = ValleyRoadTravel.word("feast_day", {"feast": f})
		ValleyRoadTravel.of(host)._toast(last_word)


## Laid stone, a plank deck, a floor: only a share of the mud and snow lies on it.
func _paved(p: Vector3) -> bool:
	var w := host.get(&"world") as ValleyWorld
	return ValleyGround.surface_at(w, p + Vector3(0.0, 0.05, 0.0)) in [int(VoxelPalette.Surface.STONE), int(VoxelPalette.Surface.WOOD)]


## Whether something keeps the weather off him. A tree's crown (SoundFacts.CROWNS) is no roof: snow and rain come through it, the
## ground under it is mud, and lightning likes it; only its shade counts (`crowns`).
func _roofed(a: RigActor, crowns := false) -> bool:
	if not a.is_inside_tree():
		return false
	if not crowns and not planted_crowns:
		return WeShelter.over(a.get_world_3d().direct_space_state, a.global_position, [a.get_rid()])      # the one rule of what a roof is
	var from := a.global_position + Vector3(0.0, RigActor.HEIGHT + 0.1, 0.0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0.0, ROOF_M, 0.0), 1, [a.get_rid()])
	for _i in 8:
		var hit := a.get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return false
		if crowns or planted_crowns or not SoundFacts._is_crown(hit["collider"]):
			return true
		q.exclude = q.exclude + [hit["rid"]]
	return false


## On whose feet he goes over the ground: FOOT, MOUNT, or &"" for nobody's: he stands, he swims, a boat has him, or a load holds him where he is
## (ValleyWorld's pin is a carrier too, and no horse).
static func goes_by(carrier: Node, speed: float, in_water: bool) -> StringName:
	if carrier is HorseBody:
		return WeatherActs.MOUNT
	return &"" if carrier != null or in_water or speed < 0.6 else WeatherActs.FOOT


## One word when he first steps into it, and again only when it is something else or another day.
func _say(s: ValleySession, slot: int, a: RigActor, firm: bool) -> void:
	var in_water := bool(s.swim.state_of(slot).get("in_water", false)) if s.swim != null else false
	var who := goes_by(a.carrier, Vector2(a.velocity.x, a.velocity.z).length(), in_water)
	if firm or who == &"":
		return
	var why := WeatherActs.pace_why(s, who)
	if why == &"":
		return
	@warning_ignore("integer_division")
	var days := s.weather_sim.current_tick / 1440 / 3
	var key := "%s %d" % [why, days]
	if why == &"snow" and WeatherActs.thaws(s):        # once for the thaw as well; when it freezes again at night nothing is new
		said_day[slot] = key
		if int(thaw_day.get(slot, -1)) == days:
			return
		thaw_day[slot] = days
		why = &"thaw"
	elif String(said_day.get(slot, "")) == key:
		return
	else:
		said_day[slot] = key
	last_word = ValleyRoadTravel.word("ground_%s_%s" % [why, who])
	ValleyRoadTravel.of(host)._toast(last_word)


# ------------------------------------------------------------------ the Chronicle hears of it

## What lies on the roads here as the Chronicle takes it: {known, pass, why, haul_loss, host_loss}. A caravan keeps partly to
## made roads and has the day to do its way in: it loses WeatherActs' `caravan.share` of what a cart loses.
static func road_weather(from: Variant) -> Dictionary:
	var ws := WeatherActs.sim_of(from)
	if ws == null or WeatherActs.strength(ws) <= 0.0:
		return {"known": false, "pass": 0, "why": "weather", "haul_loss": 0.0, "host_loss": 0.0}
	var c: Dictionary = WeatherActs.rules().get("caravan", {})
	var cart := (1.0 - WeatherActs.pace(ws, WeatherActs.HAUL)) * float(c.get("share", 0.5))
	var why := String(WeatherActs.pace_why(ws, WeatherActs.HAUL))
	if WeatherActs.state(ws) in ["storm", "blizzard"]:
		cart += float(c.get("storm", 0.15)) * WeatherActs.strength(ws)
		why = "storm"
	return {"known": true, "pass": ["open", "hard", "shut"].find(String(WeatherActs.pass_state(ws))),
		"why": why if why != "" else "weather", "haul_loss": snappedf(clampf(cart, 0.0, 0.9), 0.05),
		"host_loss": snappedf(1.0 - WeatherActs.pace(ws, WeatherActs.HOST), 0.05)}


## Before hours pass in one go (ValleyOrientation): the Chronicle lives them in the weather that lies here as they begin. It was told
## four times a second of play, so that a wait begun sooner after the last had the old weather, and another world came of it.
static func tell_before_hours(p_host: Node) -> void:
	var n := p_host.get_node_or_null(NODE_NAME) as ValleyWeRoads if p_host != null and not planted_tells_late else null
	var s := n._session() if n != null else null
	if s != null and s.weather_sim != null and bool(p_host.get(&"_ready_done")):
		n.tell_chronicle(s)


static var planted_tells_late := false      # test_sleep_frame SF11


func tell_chronicle(s: ValleySession) -> void:
	var ch: Object = s.chronicle
	if ch == null or not ch.has_method(&"set_road_weather"):
		return
	var now := road_weather(s)
	if _told_id == ch.get_instance_id() and now == told:
		return
	if _told_id != ch.get_instance_id():             # a journey just opened: what its save knows already is not told twice
		_told_id = ch.get_instance_id()
		var was: Dictionary = ch.call(&"get_road_weather")      # signal_fit: ok the native Chronicle
		was.erase("since")
		if _same(was, now):
			told = now
			return
	if bool(ch.call(&"set_road_weather", now["known"], now["pass"], now["why"], now["haul_loss"], now["host_loss"])):
		told = now


static func _same(a: Dictionary, b: Dictionary) -> bool:
	return bool(a.get("known", false)) == bool(b["known"]) and int(a.get("pass", 0)) == int(b["pass"]) and String(a.get("why", "")) == String(b["why"]) \
		and is_equal_approx(float(a.get("haul_loss", 0.0)), float(b["haul_loss"])) and is_equal_approx(float(a.get("host_loss", 0.0)), float(b["host_loss"]))


# ------------------------------------------------------------------ a trip in this weather

## Whether the straight way between two towns goes over a mountain (the Chronicle's own map).
static func high(ch: Object, a: int, b: int) -> bool:
	return ch != null and ch.has_method(&"road_over_mountain") and bool(ch.call(&"road_over_mountain", a, b))


## The way from town `a` to town `b` now: {state: open | hard | shut, round: the town it goes round by (0: none), km}.
## `km_of`: (a, b) -> kilometres. A shut pass sends him round by a town that both ends reach on low roads, if there is one
## and it is no more than `pass.round_most` times the way; else the way is shut.
static func way(s: ValleySession, a: int, b: int, km_of: Callable) -> Dictionary:
	var km := float(km_of.call(a, b))
	var st := WeatherActs.pass_state(s)
	if st == &"open" or not high(s.chronicle, a, b):
		return {"state": &"open", "round": 0, "km": km}
	if st == &"hard":
		return {"state": &"hard", "round": 0, "km": km}
	var best := 0
	var best_km := km * float((WeatherActs.rules().get("pass", {}) as Dictionary).get("round_most", 3.0))
	if s.valley_map != null:
		for h: Dictionary in s.valley_map.hamlets:
			var v := int(h.get("settlement_id", 0))
			if v == 0 or v == a or v == b or high(s.chronicle, a, v) or high(s.chronicle, v, b):
				continue
			var k := float(km_of.call(a, v)) + float(km_of.call(v, b))
			if k < best_km:
				best_km = k
				best = v
	return {"state": &"open", "round": best, "km": best_km} if best != 0 else {"state": &"shut", "round": 0, "km": km}
