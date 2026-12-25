class_name ValleyOpenSky
extends RefCounted
## Cloud WE: the open country's sky on whoever walks or rides it (docs/cloud/we/sky.md); a ValleyLife provider, only with
## the country on (REALM_REGION=1). WeOpenSky says how hard; this one knows where he stands, tells him and does it.
##   HEAT      the sun gathers in him by the hour, his work and his clothes (NeedsSim `heat`); shade, water, dawn and dusk
##             take it off. He gets his wind back slower, his horse spends hers faster. It never harms.
##   LIGHTNING in a storm it seeks what stands highest: on an open height, or under a lone tree, the air hums first and the
##             horse shies; going down, or crouching clear of trees, sends the bolt into the hill beside him. It hurts and
##             staggers and always leaves him standing. The bolts' minutes are the seed's: a load brings the same one.
##   GALE      against a full gale he and his horse go slower (ValleyWeRoads takes it into their pace).
##   SIGNS     the name and weather of the land he comes into, once; what stands over the land ahead (WeLandCap draws
##             it); what is coming, as the land shows it: all read off the sim that will bring it.
## Nothing here is saved but the heat, which is NeedsSim's.

const NAME := "open_sky"
const READ_S := 0.25
const SLOW_S := 1.0
const QUIET_S := 9.0                 # so long after one sign the next waits: they are read, not rattled off
const LATE_MIN := 20                 # a bolt whose minute the clock leapt over by more than this fell while he slept

var _land_snow := WeLandSnow.new()
var said: Array[String] = []         # what he was told (tests)
var heat_load := 0.0
var shade := false
var stand := {}                      # WeOpenSky.standing where he is
var trees := PackedFloat32Array()    # how far each tree within 20 m stands
var danger: StringName = &""
var pending := {}                    # the bolt that is coming: {at, warned, left, spot}
var strikes: Array[Dictionary] = []  # {at, hit, where} of this sitting (tests)
var ahead := {}                      # {land, m, at, state} of the land he goes toward, when its weather can be seen
var cap: WeLandCap = null

var _acc := 0.0
var _slow := SLOW_S
var _quiet := 0.0
var planted_over := false          # tests: true = the sky speaks over everybody, as it did
var _done := -1                      # the last bolt that fell
var _told := {}                      # sign -> when it was told (a day, or a turn of the weather)
var _land := ""
var _against := 1.0
var _over := {}                      # land -> its weather in this turn (to reckon it runs days of its weather)
var _over_turn := -1


# ------------------------------------------------------------------ what others ask

static func of(host: Object) -> ValleyOpenSky:
	var _qt := ValleyLife.QB()
	var _qr: ValleyOpenSky = of_q95(host)
	ValleyLife.QE("valley_open_sky.of", _qt)
	return _qr


static func of_q95(host: Object) -> ValleyOpenSky:
	var vl := ValleyLife.of(host as Node) if host is Node and is_instance_valid(host) else null
	return vl.provider(NAME) as ValleyOpenSky if vl != null else null


## NeedsSim's heat_load for the player now.
static func load_of(host: Object) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = load_of_q95(host)
	ValleyLife.QE("valley_open_sky.load_of", _qt)
	return _qr


static func load_of_q95(host: Object) -> float:
	var o := of(host)
	return o.heat_load if o != null else 0.0


## The air (C) as his thirst has it.
static func thirst_c(host: Object, air: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = thirst_c_q95(host, air)
	ValleyLife.QE("valley_open_sky.thirst_c", _qt)
	return _qr


static func thirst_c_q95(host: Object, air: float) -> float:
	var o := of(host)
	return WeOpenSky.thirst_c(air, o.shade, o.heat_load) if o != null else air


## The share of his pace a gale leaves somebody going `way` (1.0 where the country is off).
static func gale_of(host: Object, way: Vector3) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = gale_of_q95(host, way)
	ValleyLife.QE("valley_open_sky.gale_of", _qt)
	return _qr


static func gale_of_q95(host: Object, way: Vector3) -> float:
	if _design(host) == null:
		return 1.0
	return WeOpenSky.gale_pace(host, way)


## What the gale leaves of HIS pace now (the sign goes by it): on his own feet or by the horse under him, not by one that
## stands in the stable.
static func felt(host: Object, share: float) -> void:
	var _qt := ValleyLife.QB()
	felt_q95(host, share)
	ValleyLife.QE("valley_open_sky.felt", _qt)


static func felt_q95(host: Object, share: float) -> void:
	var o := of(host) if _design(host) != null else null
	if o != null:
		o._against = share


static func _design(host: Object) -> RegionDesign:
	var _qt := ValleyLife.QB()
	var _qr: RegionDesign = _design_q95(host)
	ValleyLife.QE("valley_open_sky._design", _qt)
	return _qr


static func _design_q95(host: Object) -> RegionDesign:
	var w: Variant = host.get(&"world") if host != null and is_instance_valid(host) else null
	var r: Variant = (w as Object).get(&"region") if w is Object and is_instance_valid(w) else null
	return (r as Object).get(&"design") as RegionDesign if r is Object and is_instance_valid(r) else null


static func word(key: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = word_q95(key)
	ValleyLife.QE("valley_open_sky.word", _qt)
	return _qr


static func word_q95(key: String) -> String:
	return String((WeWeatherLife.doc().get("country", {}) as Dictionary).get(key, ""))


static func _row(key: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _row_q95(key)
	ValleyLife.QE("valley_open_sky._row", _qt)
	return _qr


static func _row_q95(key: String) -> Dictionary:
	return (WeWeatherLife.doc().get("country", {}) as Dictionary).get(key, {})


## A land's own name, as said in a sentence ("the highland moor").
static func land_name(ws: WeatherClimateSim, bid: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = land_name_q95(ws, bid)
	ValleyLife.QE("valley_open_sky.land_name", _qt)
	return _qr


static func land_name_q95(ws: WeatherClimateSim, bid: String) -> String:
	return String(ws.get_biome_meta(bid).get("name", bid.replace("_", " "))).to_lower()


## What a traveller says who is asked about the weather: what truly comes here, and what lies over the land ahead of him
## or, when it is the same there, nothing more.
static func traveller_says(host: Object, who: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = traveller_says_q95(host, who)
	ValleyLife.QE("valley_open_sky.traveller_says", _qt)
	return _qr


static func traveller_says_q95(host: Object, who: int) -> String:
	var we := WeWeatherLife.on(host)
	if we == null:
		return ""
	var out := we.answer(who)
	var o := of(host)
	if o != null and not o.ahead.is_empty():
		out += " " + word("says_ahead").format([land_name(WeatherActs.sim_of(host), String(o.ahead["land"])), String(_row("sky").get(String(o.ahead["state"]), ""))])
	var pl := ValleyLife.of(host as Node).provider("places") as ValleyPlaces if host is Node else null
	var a := (host as Node).get(&"player_actor") as Node3D if host is Node else null
	if pl != null and a != null and is_instance_valid(a):          # and whether the felt tents have moved since he saw them
		var camp := pl.camp_heard(host as Node, a.global_position)
		if camp != "":
			out += " " + camp
	return out


# ------------------------------------------------------------------ the valley's tick

func on_loaded(_lv: Node) -> void:
	var _qt := ValleyLife.QB()
	on_loaded_q95(_lv)
	ValleyLife.QE("valley_open_sky.on_loaded", _qt)


func on_loaded_q95(_lv: Node) -> void:
	pending = {}
	_done = -1
	_land = ""
	_told.clear()
	_over.clear()
	_quiet = 0.0
	_acc = READ_S
	_slow = SLOW_S


func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q95(lv, dt)
	ValleyLife.QE("valley_open_sky.on_valley_tick", _qt)


func on_valley_tick_q95(lv: Node, dt: float) -> void:
	_quiet = maxf(0.0, _quiet - dt)
	if not pending.is_empty() and bool(pending["warned"]):
		pending["left"] = float(pending["left"]) - dt
	_acc += dt
	_slow += dt
	if _acc < READ_S:
		return
	_acc = 0.0
	var a := lv.get(&"player_actor") as RigActor
	var s := lv.get(&"session") as ValleySession
	var design := _design(lv)
	if design == null or a == null or not is_instance_valid(a) or not a.is_inside_tree() or s == null or s.weather_sim == null:
		_rest(a)
		return
	if bool(lv.get(&"_in_dungeon")):
		_rest(a)
		return
	var w := lv.get(&"world") as ValleyWorld
	if w.region != null and w.region.look != null:             # what lies on the lands, to whoever draws them
		_land_snow.tend(w.region.look, s.weather_sim, w.region.look.slot_ids.find(s.home_biome()), READ_S)
	if w.is_held(a):                                           # set down, and the ground still coming: where he is is said first
		_quiet = maxf(_quiet, 1.0)
	var open := w.hamlet_containing(a.global_position) < 0
	if _slow >= SLOW_S:
		_slow = 0.0
		_look_round(lv, w, a)
		_heat(lv, s, a)
		_signs(lv, s, w, a, design, open)
	_storm(lv, s, w, a, open)


func _rest(a: RigActor) -> void:
	var _qt := ValleyLife.QB()
	_rest_q95(a)
	ValleyLife.QE("valley_open_sky._rest", _qt)


func _rest_q95(a: RigActor) -> void:
	heat_load = 0.0
	pending = {}
	danger = &""
	if a != null and is_instance_valid(a):
		a.heat_wind = 1.0


func _hour(lv: Node) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _hour_q95(lv)
	ValleyLife.QE("valley_open_sky._hour", _qt)
	return _qr


func _hour_q95(lv: Node) -> float:
	return float(posmod(ValleyOrientation.visible_minute(lv), 1440)) / 60.0


## The trees by him, the ground round him, and whether anything stands between him and the sun.
func _look_round(lv: Node, w: ValleyWorld, a: RigActor) -> void:
	var _qt := ValleyLife.QB()
	_look_round_q95(lv, w, a)
	ValleyLife.QE("valley_open_sky._look_round", _qt)


func _look_round_q95(lv: Node, w: ValleyWorld, a: RigActor) -> void:
	var p := a.global_position
	trees = trees_near(w, p, 20.0)
	stand = WeOpenSky.standing(Callable(w, &"terrain_y_at"), p)
	shade = ValleyWeRoads.of(lv)._roofed(a, true) or WeOpenSky.ground_shades(Callable(w, &"terrain_y_at"), p, _hour(lv))
	for d in trees:
		shade = shade or d <= 3.5


## How far (m) each tree within `reach` stands, nearest first.
static func trees_near(w: ValleyWorld, p: Vector3, reach: float) -> PackedFloat32Array:
	var _qt := ValleyLife.QB()
	var _qr: PackedFloat32Array = trees_near_q95(w, p, reach)
	ValleyLife.QE("valley_open_sky.trees_near", _qt)
	return _qr


static func trees_near_q95(w: ValleyWorld, p: Vector3, reach: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var v := w.overworld as VoxelOverworld if w != null and is_instance_valid(w.overworld) else null
	if v == null:
		return out
	var cell := VoxelOverworld.SHADOW_CELL_M
	for nm: String in v._tree_hash:
		var cells: Dictionary = v._tree_hash[nm]
		for cz in range(floori((p.z - reach) / cell), floori((p.z + reach) / cell) + 1):
			for cx in range(floori((p.x - reach) / cell), floori((p.x + reach) / cell) + 1):
				for tx: Transform3D in cells.get(Vector2i(cx, cz), []):
					var d := Vector2(tx.origin.x - p.x, tx.origin.z - p.z).length()
					if d <= reach:
						out.append(d)
	out.sort()
	return out


func _hud_say(lv: Node, text: String) -> void:
	var _qt := ValleyLife.QB()
	_hud_say_q95(lv, text)
	ValleyLife.QE("valley_open_sky._hud_say", _qt)


func _hud_say_q95(lv: Node, text: String) -> void:
	if text == "":
		return
	said.append(text)
	if said.size() > 48:
		said.pop_front()
	var h: Variant = lv.get(&"hud")
	if h is Object and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", text)


## Whether something else is up to be read: the place he has just left or reached, a found thing, whatever was said to him. The sky
## can wait for it: its word comes when that one is gone, and is not lost.
func _others_speak(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _others_speak_q95(lv)
	ValleyLife.QE("valley_open_sky._others_speak", _qt)
	return _qr


func _others_speak_q95(lv: Node) -> bool:
	if planted_over:
		return false
	var h: Variant = lv.get(&"hud")
	return h is ValleyHUD and is_instance_valid(h) and ((h as ValleyHUD)._status_toast_timer > 0.0 or (h as ValleyHUD)._location_timer > 0.0)


## A sign, once for each `when` (a day, a turn of the weather); none on the heels of another, nor over anybody else's word. True when it was told.
func _sign(lv: Node, key: String, when: int, text: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _sign_q95(lv, key, when, text)
	ValleyLife.QE("valley_open_sky._sign", _qt)
	return _qr


func _sign_q95(lv: Node, key: String, when: int, text: String) -> bool:
	if text == "" or _quiet > 0.0 or int(_told.get(key, -1)) == when or _others_speak(lv):
		return false
	_told[key] = when
	_quiet = QUIET_S
	_hud_say(lv, text)
	return true


# ------------------------------------------------------------------ heat

func _heat(lv: Node, s: ValleySession, a: RigActor) -> void:
	var _qt := ValleyLife.QB()
	_heat_q95(lv, s, a)
	ValleyLife.QE("valley_open_sky._heat", _qt)


func _heat_q95(lv: Node, s: ValleySession, a: RigActor) -> void:
	var slot := int(lv.get(&"local_slot"))
	var hb := a.carrier as HorseBody
	var way := hb.velocity() if hb != null else a.velocity
	var work := &"idle"
	if hb != null:
		work = &"walk" if hb.speed > 1.0 else &"idle"
	elif a.fsm != null and a.fsm.is_attack() or a.sprint and Vector2(way.x, way.z).length() > 2.0:
		work = &"hard"
	elif Vector2(way.x, way.z).length() > 0.4:
		work = &"walk"
	var hour := _hour(lv)
	var water := bool(s.swim.state_of(slot).get("in_water", false)) if s.swim != null else false
	var off := s.needs.mode == NeedsSim.MODE_OFF
	heat_load = 0.0 if off else WeOpenSky.heat_load(s, {"hour": hour, "shade": shade, "water": water, "work": work,
		"insulation": ValleyWeRoads.insulation_of(lv, slot)})
	var heat := float(s.needs.state_of(slot).get("heat", 0.0))
	a.heat_wind = 1.0 if off else WeOpenSky.wind_kept(heat)
	if hb != null:
		hb.air_drain = 1.0 if off else WeOpenSky.horse_drain(s, hour, shade, hb.water_depth > 0.2)
	@warning_ignore("integer_division")
	var day := ValleyOrientation.visible_minute(lv) / 1440
	var h := WeOpenSky.rules("heat")
	if heat >= float(h.get("heavy", 70.0)):
		_sign(lv, "heat_heavy", day, word("heat_heavy_ride" if hb != null else "heat_heavy"))
	elif heat >= float(h.get("felt", 35.0)) and heat_load * 100.0 >= heat:
		_sign(lv, "heat_felt", day, word("heat_felt"))


## The word beside his bars while the heat is on him ("" when it is not).
static func hud_word(needs_state: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = hud_word_q95(needs_state)
	ValleyLife.QE("valley_open_sky.hud_word", _qt)
	return _qr


static func hud_word_q95(needs_state: Dictionary) -> String:
	var heat := float(needs_state.get("heat", 0.0))
	var h := WeOpenSky.rules("heat")
	if heat < float(h.get("felt", 35.0)):
		return ""
	return word("hud_heavy" if heat >= float(h.get("heavy", 70.0)) else "hud_hot")


# ------------------------------------------------------------------ lightning

func _storm(lv: Node, s: ValleySession, w: ValleyWorld, a: RigActor, open: bool) -> void:
	var _qt := ValleyLife.QB()
	_storm_q95(lv, s, w, a, open)
	ValleyLife.QE("valley_open_sky._storm", _qt)


func _storm_q95(lv: Node, s: ValleySession, w: ValleyWorld, a: RigActor, open: bool) -> void:
	var chance := WeOpenSky.strike_chance(s)
	var now := ValleyOrientation.visible_minute(lv)
	if chance <= 0.0:
		pending = {}
		danger = &""
		return
	var hb := a.carrier as HorseBody
	danger = &"" if not open or a.is_down() or ValleyWeRoads.of(lv)._roofed(a) \
		else WeOpenSky.danger(stand, trees, a.crouched, hb != null)
	if not pending.is_empty() and absi(int(pending["at"]) - now) > LATE_MIN:
		pending = {}                                    # the clock leapt: that one fell while he slept
	if pending.is_empty():
		var lead := int(WeOpenSky.rules("storm").get("warn_min", 8))
		for m: int in [now, now + lead]:
			var at := WeOpenSky.strike_at(s.world_seed, m, chance)
			if at >= now and at - now <= lead and at != _done:
				pending = {"at": at, "warned": false, "left": 0.0, "spot": a.global_position}
				break
	if pending.is_empty():
		return
	var warned := bool(pending["warned"])
	if danger != &"":
		pending["spot"] = a.global_position
		if not warned:
			pending["warned"] = true
			pending["left"] = float(WeOpenSky.rules("storm").get("warn_s", 6.0))
			_warn(lv, a, hb)
		elif not bool(pending.get("in", true)):         # he went back up: he hears it again, and has a moment
			pending["left"] = maxf(float(pending["left"]), 3.0)
			_warn(lv, a, hb)
		pending["in"] = true
	elif warned and bool(pending.get("in", true)):
		pending["in"] = false
		_hud_say(lv, word("hum_gone"))
	if now >= int(pending["at"]) and (danger == &"" or float(pending["left"]) <= 0.0):
		_fall(lv, w, a, hb)


func _warn(lv: Node, a: RigActor, hb: HorseBody) -> void:
	var _qt := ValleyLife.QB()
	_warn_q95(lv, a, hb)
	ValleyLife.QE("valley_open_sky._warn", _qt)


func _warn_q95(lv: Node, a: RigActor, hb: HorseBody) -> void:
	_hud_say(lv, word(("hum_tree" if danger == &"tree" else "hum") + ("_ride" if hb != null else "")))
	var ab: Variant = lv.get(&"audio_bridge")
	if ab is WorldAudioBridge and is_instance_valid(ab):
		(ab as WorldAudioBridge).play_layer(&"matter_electric_arc", a.global_position + Vector3(0.0, 2.2, 0.0), int(lv.get(&"local_slot")), 1.7, -10.0)
	if hb != null:
		_shy(hb, true)


## The horse shies: a swerve from where it comes from and, at the hum, her own cry.
func _shy(hb: HorseBody, cry: bool) -> void:
	var _qt := ValleyLife.QB()
	_shy_q95(hb, cry)
	ValleyLife.QE("valley_open_sky._shy", _qt)


func _shy_q95(hb: HorseBody, cry: bool) -> void:
	hb.shy(1.0 if (int(pending.get("at", 0)) & 1) == 0 else -1.0)
	var voice := hb.get_node_or_null(^"Voice") as HorseVoice
	if cry and voice != null:
		voice.alarm()


func _fall(lv: Node, w: ValleyWorld, a: RigActor, hb: HorseBody) -> void:
	var _qt := ValleyLife.QB()
	_fall_q95(lv, w, a, hb)
	ValleyLife.QE("valley_open_sky._fall", _qt)


func _fall_q95(lv: Node, w: ValleyWorld, a: RigActor, hb: HorseBody) -> void:
	var at := int(pending["at"])
	var hit := danger != &""
	var spot: Vector3 = a.global_position if hit else _beside(w, a.global_position, pending["spot"], bool(pending["warned"]), at)
	if not hit:
		spot.y = w.terrain_y_at(spot.x, spot.z)
	ValleyWeatherFire.of(lv)._bolt(spot + Vector3(0.0, 1.8 if hit else 0.3, 0.0))
	if hb != null:
		_shy(hb, false)
	_done = at
	var dmg := 0.0
	if hit:
		dmg = WeOpenSky.strike_harm(a.vitals.hp, a.vitals.max_hp)
		var push := a.global_transform.basis.z * -1.0
		a.receive_hit({"attacker": null, "attacker_id": 0, "target": a, "target_id": a.actor_id, "zone": &"torso", "bone": &"", "point": spot + Vector3(0.0, 1.4, 0.0),
			"from": spot + Vector3(0.0, 40.0, 0.0), "dir": Vector3.DOWN, "push": push, "swing": &"overhead", "heavy": true, "family": &"", "kind": &"shove", "style": &"simple",
			"stance": &"", "from_back": false, "damage": dmg, "dtype": "shock", "knock": 0.6, "poise": 30.0})
		_hud_say(lv, word("struck"))
	elif bool(pending["warned"]):
		_hud_say(lv, word("missed"))
	strikes.append({"at": at, "hit": hit, "where": spot, "harm": dmg})
	pending = {}


## Where the bolt goes that does not find him: the height he left when he is well off it, else the highest ground about.
func _beside(w: ValleyWorld, me: Vector3, left: Vector3, warned: bool, at: int) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _beside_q95(w, me, left, warned, at)
	ValleyLife.QE("valley_open_sky._beside", _qt)
	return _qr


func _beside_q95(w: ValleyWorld, me: Vector3, left: Vector3, warned: bool, at: int) -> Vector3:
	var near: Array = WeOpenSky.rules("storm").get("near_m", [18.0, 60.0])
	if warned and Vector2(left.x - me.x, left.z - me.z).length() >= float(near[0]) * 0.6:
		return left
	var best := me + Vector3(float(near[0]), 0.0, 0.0)
	var top := -INF
	for r: float in [float(near[0]), (float(near[0]) + float(near[1])) * 0.5, float(near[1])]:
		for i in 12:
			var ang := TAU * (float(i) + float(at % 7) / 7.0) / 12.0
			var p := me + Vector3(sin(ang), 0.0, cos(ang)) * r
			var y := w.terrain_y_at(p.x, p.z)
			if y > top and w.hamlet_containing(p) < 0:
				top = y
				best = p
	return best


# ------------------------------------------------------------------ signs

@warning_ignore("integer_division")
func _signs(lv: Node, s: ValleySession, _w: ValleyWorld, a: RigActor, design: RegionDesign, open: bool) -> void:
	var _qt := ValleyLife.QB()
	_signs_q95(lv, s, _w, a, design, open)
	ValleyLife.QE("valley_open_sky._signs", _qt)


func _signs_q95(lv: Node, s: ValleySession, _w: ValleyWorld, a: RigActor, design: RegionDesign, open: bool) -> void:
	var ws := s.weather_sim
	var now := ValleyOrientation.visible_minute(lv)
	if _against < 0.88:                              # between the houses too: it slows him there as well
		@warning_ignore("integer_division")
		_sign(lv, "gale", now / 360, word("gale_ride" if a.carrier is HorseBody else "gale"))
	if WeatherActs.strength(ws) <= 0.0 or not open:
		_show_cap(lv, {})
		return
	var day := now / 1440
	var turn := now / 360
	var hour := float(posmod(now, 1440)) / 60.0
	# The land he has come into, once a day for each.
	var p := a.global_position
	var ground := design.biome_at(p.x, p.z)
	var land := ws.surface_land()
	if land != _land and land == ground:             # (its weather follows him over the border some seconds late)
		var st := WeatherActs.state(ws)
		if int(_told.get("land:" + land, -1)) == day or _sign(lv, "land:" + land, day, word("enter").format([String(ws.get_biome_meta(land).get("name", land)), String(_row("sky").get(st, st))])):
			_land = land
	# What stands over the land he goes toward.
	var hb := a.carrier as HorseBody
	var way := hb.velocity() if hb != null else a.velocity
	if Vector2(way.x, way.z).length() < 0.5:
		way = hb.forward() if hb != null else Vector3(sin(a.face_yaw), 0.0, cos(a.face_yaw))
	var next := WeOpenSky.land_ahead(Callable(design, &"biome_at"), p, way, ground)
	var over := ""
	if not next.is_empty():
		var key := "%s %s" % [next["land"], WeatherActs.state(ws)]
		@warning_ignore("integer_division")
		var ws_turn := ws.current_tick / 360
		if _over_turn != ws_turn:
			_over_turn = ws_turn
			_over.clear()
		if not _over.has(key):
			_over[key] = WeOpenSky.seen_over(ws, String(next["land"]))
		over = String(_over[key])
	ahead = {}
	if over != "":
		ahead = next
		ahead["state"] = over
		_sign(lv, "ahead:%s:%s" % [ahead["land"], over], turn, String(_row("ahead").get(over, "")).format([land_name(ws, String(ahead["land"]))]))
	_show_cap(lv, ahead)
	# What is coming here, as the land shows it.
	var c := WeatherActs.coming(ws, int(WeOpenSky.rules("signs").get("coming_h", 6)))
	if not c.is_empty():
		_sign(lv, "coming:" + String(c["state"]), (now + roundi(float(c["in_hours"]) * 60.0)) / 60,
			String(_row("coming").get(String(c["state"]), "")).format([WeWeatherLife.when_word(float(posmod(now, 1440)), float(c["in_hours"]))]))
	elif hour >= 17.0 and WeOpenSky.mist_ahead(ws):
		_sign(lv, "mist", day, word("mist_evening"))
	elif hour >= 5.0 and hour < 10.0 and noon_heat(ws) >= float((WeatherActs.rules().get("hard", {}) as Dictionary).get("heat_c", [27.0, 38.0])[0]) + 3.0:
		_sign(lv, "heat_morning", day, word("heat_morning"))


## The warmth (C) the middle of this day has in this land under this sky.
static func noon_heat(ws: WeatherClimateSim) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = noon_heat_q95(ws)
	ValleyLife.QE("valley_open_sky.noon_heat", _qt)
	return _qr


static func noon_heat_q95(ws: WeatherClimateSim) -> float:
	var t := float(ws.get_biome_seasonal_profile(ws.surface_land(), ws.season_index)["mean_day_temp_dc"]) / 10.0
	return maxf(t, 36.0) if ws.weather_state == "heatwave" else t


## The cloud, mist or dark line over the land ahead, drawn far off (none headless).
func _show_cap(lv: Node, row: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_show_cap_q95(lv, row)
	ValleyLife.QE("valley_open_sky._show_cap", _qt)


func _show_cap_q95(lv: Node, row: Dictionary) -> void:
	if row.is_empty():
		if cap != null and is_instance_valid(cap):
			cap.put(Vector3.ZERO, "")
		return
	if cap == null or not is_instance_valid(cap):
		cap = WeLandCap.new()
		cap.name = "WeLandCap"
		lv.add_child(cap)
	var at: Vector3 = row["at"]
	var design := _design(lv)
	at.y = design.sample_height(at.x, at.z) if design != null else 0.0
	cap.put(at, String(row["state"]))
