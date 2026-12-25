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
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(NODE_NAME) as ValleyWeRoads if p_host != null else null
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd of:36")
	if n != null:
		return n
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd of:38")
	n = ValleyWeRoads.new()
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd of:39")
	n.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd of:40")
	n.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd of:41")
	p_host.add_child(n)
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd of:42")
	return n


func _session() -> ValleySession:
	var zzt := Time.get_ticks_usec()
	return host.get(&"session") as ValleySession if host != null and is_instance_valid(host) else null


func _process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_accum += dt
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _process:51")
	if _accum < TICK_S:
		return
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _process:53")
	_accum = 0.0
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _process:54")
	tick()


func tick() -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd tick:59")
	if s == null or s.weather_sim == null or not bool(host.get(&"_ready_done")):
		return
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd tick:61")
	_drought(s)
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd tick:62")
	tell_chronicle(s)
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd tick:63")
	_tell_season(s)
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd tick:64")
	var slot := int(host.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd tick:65")
	var a := host.get(&"player_actor") as RigActor
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd tick:66")
	var under := bool(host.get(&"_in_dungeon"))
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd tick:67")
	var firm := true
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd tick:68")
	if a != null and is_instance_valid(a):
		firm = under or _roofed(a)
		var paved := firm or _paved(a.global_position)
		var held := 1.0 - WeatherActs.pace_him(s, WeatherActs.FOOT, paved)
		a.ground_pace = 1.0 if firm else (1.0 - held * (1.0 - ValleyPlaces.felt(host, slot, "footing"))) * ValleyOpenSky.gale_of(host, a.velocity)
		if a.carrier == null:
			ValleyOpenSky.felt(host, 1.0 if firm else WeOpenSky.gale_pace(host, a.velocity))
		_say(s, slot, a, firm or paved)
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd tick:76")
	var foes := host.get(&"combat_encounters") as ValleyCombatEncounters
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd tick:77")
	if foes != null and is_instance_valid(foes):
		var share := 1.0 if under else WeatherActs.pace_him(s, WeatherActs.FOOT)
		for f: Dictionary in foes._fighters:
			var fa: Variant = f.get("actor")
			if fa is RigActor and is_instance_valid(fa):
				(fa as RigActor).ground_pace = share if a == null or a.ground_pace < 1.0 else 1.0     # nobody fights on a better footing than he
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd tick:83")
	var mounts := ValleyMounts.of(host) if host.has_node(ValleyMounts.NODE_NAME) else null
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd tick:84")
	if mounts != null:
		for hv: Variant in (mounts.bodies.get(slot, {}) as Dictionary).values():
			var hb := hv as HorseBody
			if hb != null and is_instance_valid(hb):
				hb.ground_pace = 1.0 if under else WeatherActs.pace_him(s, WeatherActs.MOUNT, _paved(hb.global_position)) * ValleyOpenSky.gale_of(host, hb.velocity())
				if a != null and is_instance_valid(a) and a.carrier == hb:
					ValleyOpenSky.felt(host, 1.0 if under else WeOpenSky.gale_pace(host, hb.velocity()))
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd tick:91")
	var ai := host.get(&"ai_director") as AiDirector
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd tick:92")
	if ai != null and is_instance_valid(ai):
		if ai.traffic != null and is_instance_valid(ai.traffic):
			ai.traffic.pace_foot = WeatherActs.pace(s, WeatherActs.FOOT)
			ai.traffic.pace_cart = WeatherActs.pace(s, WeatherActs.HAUL)
		if ai.roadside_travellers != null and is_instance_valid(ai.roadside_travellers):
			ai.roadside_travellers.pace = WeatherActs.pace(s, WeatherActs.FOOT)


## How warm the slot is dressed, read once a second (what he wears changes by his own hand).
static func insulation_of(p_host: Node, slot: int) -> float:
	var zzt := Time.get_ticks_usec()
	var we := p_host.get_node_or_null(NODE_NAME) as ValleyWeRoads if p_host != null else null
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd insulation_of:103")
	if we == null:
		return 0.15
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd insulation_of:105")
	var now := Time.get_ticks_msec()
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd insulation_of:106")
	if now - int(we._warm_at.get(slot, -10000)) >= 1000:
		we._warm_at[slot] = now
		we._warm[slot] = minf(ValleyWeSeasons.insulation(p_host.get(&"session"), slot) + ValleyPlaces.felt(p_host, slot, "warmth"), 0.95)      # cloud Y: a warm stone's day
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd insulation_of:109")
	return float(we._warm[slot])


## A journey was opened in the same valley: its season is no turn of the year, and the Chronicle is told anew.
func on_loaded() -> void:
	var zzt := Time.get_ticks_usec()
	_season = ""
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd on_loaded:115")
	_dry_hour = -1
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd on_loaded:116")
	_dry_town = 0
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd on_loaded:117")
	told = {}
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd on_loaded:118")
	_told_id = 0


## Once an hour of the clock: whether the history has a drought on the country round the active town. The sky keeps to it
## (WeatherClimateSim.set_dry_spell) from then on, so the failed harvest the Chronicle reckons is the one he sees.
func _drought(s: ValleySession) -> void:
	var zzt := Time.get_ticks_usec()
	@warning_ignore("integer_division")
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _drought:125")
	var hour := s.weather_sim.current_tick / 60
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _drought:126")
	if hour == _dry_hour or s.chronicle == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _drought:128")
	var first := _dry_hour < 0
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _drought:129")
	_dry_hour = hour
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _drought:130")
	var dry := drought_at(s.chronicle, s.active_settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _drought:131")
	var came := _dry_town != 0 and _dry_town != s.active_settlement_id
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _drought:132")
	_dry_town = s.active_settlement_id
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _drought:133")
	if dry == s.weather_sim.dry_spell:
		return
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _drought:135")
	s.weather_sim.set_dry_spell(dry)
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _drought:136")
	var key := drought_word(dry, first, came)
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _drought:137")
	if key != "":
		last_word = ValleyRoadTravel.word(key)
		ValleyRoadTravel.of(host)._toast(last_word)


## What is told when the sky over him turns dry or wet again: nothing when it is he who came to another town's country,
## for no drought began or broke (people there speak of theirs), nor when a journey opens after one is over.
static func drought_word(dry: bool, first: bool, came: bool) -> String:
	var zzt := Time.get_ticks_usec()
	if came or first and not dry:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd drought_word:147")
	return "drought_here" if dry else "drought_over"


static func drought_at(ch: Object, sid: int) -> bool:
	var zzt := Time.get_ticks_usec()
	for row: Dictionary in ch.call(&"get_settlements"):       # signal_fit: ok the native Chronicle
		if int(row.get("id", 0)) == sid:
			return bool(row.get("drought", false))
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd drought_at:154")
	return false


## A new season is told when it turns, and a feast on its morning.
func _tell_season(s: ValleySession) -> void:
	var zzt := Time.get_ticks_usec()
	var se := ValleyWeSeasons.season(s)
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _tell_season:160")
	if se != _season:
		if _season != "":
			last_word = ValleyWeSeasons.told(s)
			ValleyRoadTravel.of(host)._toast(last_word)
		_season = se
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _tell_season:165")
	@warning_ignore("integer_division")
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _tell_season:166")
	var day := ValleyOrientation.visible_minute(host) / 1440
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _tell_season:167")
	if day == _feast_day or posmod(ValleyOrientation.visible_minute(host), 1440) < 420:
		return
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _tell_season:169")
	_feast_day = day
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _tell_season:170")
	var f := ValleyWeSeasons.feast(host)
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _tell_season:171")
	if f != "":
		last_word = ValleyRoadTravel.word("feast_day", {"feast": f})
		ValleyRoadTravel.of(host)._toast(last_word)


## Laid stone, a plank deck, a floor: only a share of the mud and snow lies on it.
func _paved(p: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	var w := host.get(&"world") as ValleyWorld
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _paved:179")
	return ValleyGround.surface_at(w, p + Vector3(0.0, 0.05, 0.0)) in [int(VoxelPalette.Surface.STONE), int(VoxelPalette.Surface.WOOD)]


## Whether something keeps the weather off him. A tree's crown (SoundFacts.CROWNS) is no roof: snow and rain come through it, the
## ground under it is mud, and lightning likes it; only its shade counts (`crowns`).
func _roofed(a: RigActor, crowns := false) -> bool:
	var zzt := Time.get_ticks_usec()
	if not a.is_inside_tree():
		return false
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _roofed:187")
	var from := a.global_position + Vector3(0.0, RigActor.HEIGHT + 0.1, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _roofed:188")
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0.0, ROOF_M, 0.0), 1, [a.get_rid()])
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _roofed:189")
	for _i in 8:
		var hit := a.get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			return false
		if crowns or planted_crowns or not (hit["collider"] is Node) or not String((hit["collider"] as Node).name).begins_with(SoundFacts.CROWNS):
			return true
		q.exclude = q.exclude + [hit["rid"]]
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _roofed:196")
	return false


## On whose feet he goes over the ground: FOOT, MOUNT, or &"" for nobody's: he stands, he swims, a boat has him, or a load holds him where he is
## (ValleyWorld's pin is a carrier too, and no horse).
static func goes_by(carrier: Node, speed: float, in_water: bool) -> StringName:
	var zzt := Time.get_ticks_usec()
	if carrier is HorseBody:
		return WeatherActs.MOUNT
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd goes_by:204")
	return &"" if carrier != null or in_water or speed < 0.6 else WeatherActs.FOOT


## One word when he first steps into it, and again only when it is something else or another day.
func _say(s: ValleySession, slot: int, a: RigActor, firm: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var in_water := bool(s.swim.state_of(slot).get("in_water", false)) if s.swim != null else false
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _say:210")
	var who := goes_by(a.carrier, Vector2(a.velocity.x, a.velocity.z).length(), in_water)
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _say:211")
	if firm or who == &"":
		return
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _say:213")
	var why := WeatherActs.pace_why(s, who)
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _say:214")
	if why == &"":
		return
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _say:216")
	@warning_ignore("integer_division")
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _say:217")
	var key := "%s %d" % [why, s.weather_sim.current_tick / 1440 / 3]
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _say:218")
	if String(said_day.get(slot, "")) == key:
		return
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _say:220")
	said_day[slot] = key
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _say:221")
	last_word = ValleyRoadTravel.word("ground_%s_%s" % [why, who])
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd _say:222")
	ValleyRoadTravel.of(host)._toast(last_word)


# ------------------------------------------------------------------ the Chronicle hears of it

## What lies on the roads here as the Chronicle takes it: {known, pass, why, haul_loss, host_loss}. A caravan keeps partly to
## made roads and has the day to do its way in: it loses WeatherActs' `caravan.share` of what a cart loses.
static func road_weather(from: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ws := WeatherActs.sim_of(from)
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd road_weather:231")
	if ws == null or WeatherActs.strength(ws) <= 0.0:
		return {"known": false, "pass": 0, "why": "weather", "haul_loss": 0.0, "host_loss": 0.0}
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd road_weather:233")
	var c: Dictionary = WeatherActs.rules().get("caravan", {})
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd road_weather:234")
	var cart := (1.0 - WeatherActs.pace(ws, WeatherActs.HAUL)) * float(c.get("share", 0.5))
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd road_weather:235")
	var why := String(WeatherActs.pace_why(ws, WeatherActs.HAUL))
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd road_weather:236")
	if WeatherActs.state(ws) in ["storm", "blizzard"]:
		cart += float(c.get("storm", 0.15)) * WeatherActs.strength(ws)
		why = "storm"
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd road_weather:239")
	return {"known": true, "pass": ["open", "hard", "shut"].find(String(WeatherActs.pass_state(ws))),
		"why": why if why != "" else "weather", "haul_loss": snappedf(clampf(cart, 0.0, 0.9), 0.05),
		"host_loss": snappedf(1.0 - WeatherActs.pace(ws, WeatherActs.HOST), 0.05)}


func tell_chronicle(s: ValleySession) -> void:
	var zzt := Time.get_ticks_usec()
	var ch: Object = s.chronicle
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd tell_chronicle:246")
	if ch == null or not ch.has_method(&"set_road_weather"):
		return
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd tell_chronicle:248")
	var now := road_weather(s)
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd tell_chronicle:249")
	if _told_id == ch.get_instance_id() and now == told:
		return
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd tell_chronicle:251")
	if _told_id != ch.get_instance_id():             # a journey just opened: what its save knows already is not told twice
		_told_id = ch.get_instance_id()
		var was: Dictionary = ch.call(&"get_road_weather")      # signal_fit: ok the native Chronicle
		was.erase("since")
		if _same(was, now):
			told = now
			return
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd tell_chronicle:258")
	if bool(ch.call(&"set_road_weather", now["known"], now["pass"], now["why"], now["haul_loss"], now["host_loss"])):
		told = now


static func _same(a: Dictionary, b: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return bool(a.get("known", false)) == bool(b["known"]) and int(a.get("pass", 0)) == int(b["pass"]) and String(a.get("why", "")) == String(b["why"]) \
		and is_equal_approx(float(a.get("haul_loss", 0.0)), float(b["haul_loss"])) and is_equal_approx(float(a.get("host_loss", 0.0)), float(b["host_loss"]))


# ------------------------------------------------------------------ a trip in this weather

## Whether the straight way between two towns goes over a mountain (the Chronicle's own map).
static func high(ch: Object, a: int, b: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return ch != null and ch.has_method(&"road_over_mountain") and bool(ch.call(&"road_over_mountain", a, b))


## The way from town `a` to town `b` now: {state: open | hard | shut, round: the town it goes round by (0: none), km}.
## `km_of`: (a, b) -> kilometres. A shut pass sends him round by a town that both ends reach on low roads, if there is one
## and it is no more than `pass.round_most` times the way; else the way is shut.
static func way(s: ValleySession, a: int, b: int, km_of: Callable) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var km := float(km_of.call(a, b))
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd way:279")
	var st := WeatherActs.pass_state(s)
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd way:280")
	if st == &"open" or not high(s.chronicle, a, b):
		return {"state": &"open", "round": 0, "km": km}
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd way:282")
	if st == &"hard":
		return {"state": &"hard", "round": 0, "km": km}
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd way:284")
	var best := 0
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd way:285")
	var best_km := km * float((WeatherActs.rules().get("pass", {}) as Dictionary).get("round_most", 3.0))
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd way:286")
	if s.valley_map != null:
		for h: Dictionary in s.valley_map.hamlets:
			var v := int(h.get("settlement_id", 0))
			if v == 0 or v == a or v == b or high(s.chronicle, a, v) or high(s.chronicle, v, b):
				continue
			var k := float(km_of.call(a, v)) + float(km_of.call(v, b))
			if k < best_km:
				best_km = k
				best = v
	zzt = LoadTrace.zz(zzt, "valley_we_roads.gd way:295")
	return {"state": &"open", "round": best, "km": best_km} if best != 0 else {"state": &"shut", "round": 0, "km": km}
