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
	var zzt := Time.get_ticks_usec()
	var vl := ValleyLife.of(host as Node) if host is Node and is_instance_valid(host) else null
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd of:49")
	return vl.provider(NAME) as ValleyOpenSky if vl != null else null


## NeedsSim's heat_load for the player now.
static func load_of(host: Object) -> float:
	var zzt := Time.get_ticks_usec()
	var o := of(host)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd load_of:55")
	return o.heat_load if o != null else 0.0


## The air (C) as his thirst has it.
static func thirst_c(host: Object, air: float) -> float:
	var zzt := Time.get_ticks_usec()
	var o := of(host)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd thirst_c:61")
	return WeOpenSky.thirst_c(air, o.shade, o.heat_load) if o != null else air


## The share of his pace a gale leaves somebody going `way` (1.0 where the country is off).
static func gale_of(host: Object, way: Vector3) -> float:
	var zzt := Time.get_ticks_usec()
	if _design(host) == null:
		return 1.0
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd gale_of:68")
	return WeOpenSky.gale_pace(host, way)


## What the gale leaves of HIS pace now (the sign goes by it): on his own feet or by the horse under him, not by one that
## stands in the stable.
static func felt(host: Object, share: float) -> void:
	var zzt := Time.get_ticks_usec()
	var o := of(host) if _design(host) != null else null
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd felt:75")
	if o != null:
		o._against = share


static func _design(host: Object) -> RegionDesign:
	var zzt := Time.get_ticks_usec()
	var w: Variant = host.get(&"world") if host != null and is_instance_valid(host) else null
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _design:81")
	var r: Variant = (w as Object).get(&"region") if w is Object and is_instance_valid(w) else null
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _design:82")
	return (r as Object).get(&"design") as RegionDesign if r is Object and is_instance_valid(r) else null


static func word(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((WeWeatherLife.doc().get("country", {}) as Dictionary).get(key, ""))


static func _row(key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (WeWeatherLife.doc().get("country", {}) as Dictionary).get(key, {})


## A land's own name, as said in a sentence ("the highland moor").
static func land_name(ws: WeatherClimateSim, bid: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String(ws.get_biome_meta(bid).get("name", bid.replace("_", " "))).to_lower()


## What a traveller says who is asked about the weather: what truly comes here, and what lies over the land ahead of him
## or, when it is the same there, nothing more.
static func traveller_says(host: Object, who: int) -> String:
	var zzt := Time.get_ticks_usec()
	var we := WeWeatherLife.on(host)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd traveller_says:102")
	if we == null:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd traveller_says:104")
	var out := we.answer(who)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd traveller_says:105")
	var o := of(host)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd traveller_says:106")
	if o != null and not o.ahead.is_empty():
		out += " " + word("says_ahead").format([land_name(WeatherActs.sim_of(host), String(o.ahead["land"])), String(_row("sky").get(String(o.ahead["state"]), ""))])
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd traveller_says:108")
	var pl := ValleyLife.of(host as Node).provider("places") as ValleyPlaces if host is Node else null
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd traveller_says:109")
	var a := (host as Node).get(&"player_actor") as Node3D if host is Node else null
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd traveller_says:110")
	if pl != null and a != null and is_instance_valid(a):          # and whether the felt tents have moved since he saw them
		var camp := pl.camp_heard(host as Node, a.global_position)
		if camp != "":
			out += " " + camp
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd traveller_says:114")
	return out


# ------------------------------------------------------------------ the valley's tick

func on_loaded(_lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	pending = {}
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd on_loaded:121")
	_done = -1
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd on_loaded:122")
	_land = ""
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd on_loaded:123")
	_told.clear()
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd on_loaded:124")
	_over.clear()
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd on_loaded:125")
	_quiet = 0.0
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd on_loaded:126")
	_acc = READ_S
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd on_loaded:127")
	_slow = SLOW_S


func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_quiet = maxf(0.0, _quiet - dt)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd on_valley_tick:132")
	if not pending.is_empty() and bool(pending["warned"]):
		pending["left"] = float(pending["left"]) - dt
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd on_valley_tick:134")
	_acc += dt
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd on_valley_tick:135")
	_slow += dt
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd on_valley_tick:136")
	if _acc < READ_S:
		return
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd on_valley_tick:138")
	_acc = 0.0
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd on_valley_tick:139")
	var a := lv.get(&"player_actor") as RigActor
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd on_valley_tick:140")
	var s := lv.get(&"session") as ValleySession
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd on_valley_tick:141")
	var design := _design(lv)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd on_valley_tick:142")
	if design == null or a == null or not is_instance_valid(a) or not a.is_inside_tree() or s == null or s.weather_sim == null:
		_rest(a)
		return
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd on_valley_tick:145")
	if bool(lv.get(&"_in_dungeon")):
		_rest(a)
		return
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd on_valley_tick:148")
	var w := lv.get(&"world") as ValleyWorld
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd on_valley_tick:149")
	if w.region != null and w.region.look != null:             # what lies on the lands, to whoever draws them
		_land_snow.tend(w.region.look, s.weather_sim, w.region.look.slot_ids.find(s.home_biome()), READ_S)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd on_valley_tick:151")
	if w.is_held(a):                                           # set down, and the ground still coming: where he is is said first
		_quiet = maxf(_quiet, 1.0)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd on_valley_tick:153")
	var open := w.hamlet_containing(a.global_position) < 0
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd on_valley_tick:154")
	if _slow >= SLOW_S:
		_slow = 0.0
		_look_round(lv, w, a)
		_heat(lv, s, a)
		_signs(lv, s, w, a, design, open)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd on_valley_tick:159")
	_storm(lv, s, w, a, open)


func _rest(a: RigActor) -> void:
	var zzt := Time.get_ticks_usec()
	heat_load = 0.0
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _rest:164")
	pending = {}
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _rest:165")
	danger = &""
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _rest:166")
	if a != null and is_instance_valid(a):
		a.heat_wind = 1.0


func _hour(lv: Node) -> float:
	var zzt := Time.get_ticks_usec()
	return float(posmod(ValleyOrientation.visible_minute(lv), 1440)) / 60.0


## The trees by him, the ground round him, and whether anything stands between him and the sun.
func _look_round(lv: Node, w: ValleyWorld, a: RigActor) -> void:
	var zzt := Time.get_ticks_usec()
	var p := a.global_position
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _look_round:177")
	trees = trees_near(w, p, 20.0)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _look_round:178")
	stand = WeOpenSky.standing(Callable(w, &"terrain_y_at"), p)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _look_round:179")
	shade = ValleyWeRoads.of(lv)._roofed(a, true) or WeOpenSky.ground_shades(Callable(w, &"terrain_y_at"), p, _hour(lv))
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _look_round:180")
	for d in trees:
		shade = shade or d <= 3.5


## How far (m) each tree within `reach` stands, nearest first.
static func trees_near(w: ValleyWorld, p: Vector3, reach: float) -> PackedFloat32Array:
	var zzt := Time.get_ticks_usec()
	var out := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd trees_near:187")
	var v := w.overworld as VoxelOverworld if w != null and is_instance_valid(w.overworld) else null
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd trees_near:188")
	if v == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd trees_near:190")
	var cell := VoxelOverworld.SHADOW_CELL_M
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd trees_near:191")
	for nm: String in v._tree_hash:
		var cells: Dictionary = v._tree_hash[nm]
		for cz in range(floori((p.z - reach) / cell), floori((p.z + reach) / cell) + 1):
			for cx in range(floori((p.x - reach) / cell), floori((p.x + reach) / cell) + 1):
				for tx: Transform3D in cells.get(Vector2i(cx, cz), []):
					var d := Vector2(tx.origin.x - p.x, tx.origin.z - p.z).length()
					if d <= reach:
						out.append(d)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd trees_near:199")
	out.sort()
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd trees_near:200")
	return out


func _hud_say(lv: Node, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	if text == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _hud_say:206")
	said.append(text)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _hud_say:207")
	if said.size() > 48:
		said.pop_front()
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _hud_say:209")
	var h: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _hud_say:210")
	if h is Object and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", text)


## Whether something else is up to be read: the place he has just left or reached, a found thing, whatever was said to him. The sky
## can wait for it: its word comes when that one is gone, and is not lost.
func _others_speak(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	if planted_over:
		return false
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _others_speak:219")
	var h: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _others_speak:220")
	return h is ValleyHUD and is_instance_valid(h) and ((h as ValleyHUD)._status_toast_timer > 0.0 or (h as ValleyHUD)._location_timer > 0.0)


## A sign, once for each `when` (a day, a turn of the weather); none on the heels of another, nor over anybody else's word. True when it was told.
func _sign(lv: Node, key: String, when: int, text: String) -> bool:
	var zzt := Time.get_ticks_usec()
	if text == "" or _quiet > 0.0 or int(_told.get(key, -1)) == when or _others_speak(lv):
		return false
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _sign:227")
	_told[key] = when
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _sign:228")
	_quiet = QUIET_S
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _sign:229")
	_hud_say(lv, text)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _sign:230")
	return true


# ------------------------------------------------------------------ heat

func _heat(lv: Node, s: ValleySession, a: RigActor) -> void:
	var zzt := Time.get_ticks_usec()
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _heat:237")
	var hb := a.carrier as HorseBody
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _heat:238")
	var way := hb.velocity() if hb != null else a.velocity
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _heat:239")
	var work := &"idle"
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _heat:240")
	if hb != null:
		work = &"walk" if hb.speed > 1.0 else &"idle"
	elif a.fsm != null and a.fsm.is_attack() or a.sprint and Vector2(way.x, way.z).length() > 2.0:
		work = &"hard"
	elif Vector2(way.x, way.z).length() > 0.4:
		work = &"walk"
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _heat:246")
	var hour := _hour(lv)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _heat:247")
	var water := bool(s.swim.state_of(slot).get("in_water", false)) if s.swim != null else false
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _heat:248")
	var off := s.needs.mode == NeedsSim.MODE_OFF
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _heat:249")
	heat_load = 0.0 if off else WeOpenSky.heat_load(s, {"hour": hour, "shade": shade, "water": water, "work": work,
		"insulation": ValleyWeRoads.insulation_of(lv, slot)})
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _heat:251")
	var heat := float(s.needs.state_of(slot).get("heat", 0.0))
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _heat:252")
	a.heat_wind = 1.0 if off else WeOpenSky.wind_kept(heat)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _heat:253")
	if hb != null:
		hb.air_drain = 1.0 if off else WeOpenSky.horse_drain(s, hour, shade, hb.water_depth > 0.2)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _heat:255")
	@warning_ignore("integer_division")
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _heat:256")
	var day := ValleyOrientation.visible_minute(lv) / 1440
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _heat:257")
	var h := WeOpenSky.rules("heat")
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _heat:258")
	if heat >= float(h.get("heavy", 70.0)):
		_sign(lv, "heat_heavy", day, word("heat_heavy_ride" if hb != null else "heat_heavy"))
	elif heat >= float(h.get("felt", 35.0)) and heat_load * 100.0 >= heat:
		_sign(lv, "heat_felt", day, word("heat_felt"))


## The word beside his bars while the heat is on him ("" when it is not).
static func hud_word(needs_state: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var heat := float(needs_state.get("heat", 0.0))
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd hud_word:267")
	var h := WeOpenSky.rules("heat")
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd hud_word:268")
	if heat < float(h.get("felt", 35.0)):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd hud_word:270")
	return word("hud_heavy" if heat >= float(h.get("heavy", 70.0)) else "hud_hot")


# ------------------------------------------------------------------ lightning

func _storm(lv: Node, s: ValleySession, w: ValleyWorld, a: RigActor, open: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var chance := WeOpenSky.strike_chance(s)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _storm:277")
	var now := ValleyOrientation.visible_minute(lv)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _storm:278")
	if chance <= 0.0:
		pending = {}
		danger = &""
		return
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _storm:282")
	var hb := a.carrier as HorseBody
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _storm:283")
	danger = &"" if not open or a.is_down() or ValleyWeRoads.of(lv)._roofed(a) \
		else WeOpenSky.danger(stand, trees, a.crouched, hb != null)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _storm:285")
	if not pending.is_empty() and absi(int(pending["at"]) - now) > LATE_MIN:
		pending = {}                                    # the clock leapt: that one fell while he slept
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _storm:287")
	if pending.is_empty():
		var lead := int(WeOpenSky.rules("storm").get("warn_min", 8))
		for m: int in [now, now + lead]:
			var at := WeOpenSky.strike_at(s.world_seed, m, chance)
			if at >= now and at - now <= lead and at != _done:
				pending = {"at": at, "warned": false, "left": 0.0, "spot": a.global_position}
				break
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _storm:294")
	if pending.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _storm:296")
	var warned := bool(pending["warned"])
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _storm:297")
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
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _storm:310")
	if now >= int(pending["at"]) and (danger == &"" or float(pending["left"]) <= 0.0):
		_fall(lv, w, a, hb)


func _warn(lv: Node, a: RigActor, hb: HorseBody) -> void:
	var zzt := Time.get_ticks_usec()
	_hud_say(lv, word(("hum_tree" if danger == &"tree" else "hum") + ("_ride" if hb != null else "")))
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _warn:316")
	var ab: Variant = lv.get(&"audio_bridge")
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _warn:317")
	if ab is WorldAudioBridge and is_instance_valid(ab):
		(ab as WorldAudioBridge).play_layer(&"matter_electric_arc", a.global_position + Vector3(0.0, 2.2, 0.0), int(lv.get(&"local_slot")), 1.7, -10.0)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _warn:319")
	if hb != null:
		_shy(hb, true)


## The horse shies: a swerve from where it comes from and, at the hum, her own cry.
func _shy(hb: HorseBody, cry: bool) -> void:
	var zzt := Time.get_ticks_usec()
	hb.shy(1.0 if (int(pending.get("at", 0)) & 1) == 0 else -1.0)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _shy:326")
	var voice := hb.get_node_or_null(^"Voice") as HorseVoice
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _shy:327")
	if cry and voice != null:
		voice.alarm()


func _fall(lv: Node, w: ValleyWorld, a: RigActor, hb: HorseBody) -> void:
	var zzt := Time.get_ticks_usec()
	var at := int(pending["at"])
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _fall:333")
	var hit := danger != &""
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _fall:334")
	var spot: Vector3 = a.global_position if hit else _beside(w, a.global_position, pending["spot"], bool(pending["warned"]), at)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _fall:335")
	if not hit:
		spot.y = w.terrain_y_at(spot.x, spot.z)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _fall:337")
	ValleyWeatherFire.of(lv)._bolt(spot + Vector3(0.0, 1.8 if hit else 0.3, 0.0))
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _fall:338")
	if hb != null:
		_shy(hb, false)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _fall:340")
	_done = at
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _fall:341")
	var dmg := 0.0
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _fall:342")
	if hit:
		dmg = WeOpenSky.strike_harm(a.vitals.hp, a.vitals.max_hp)
		var push := a.global_transform.basis.z * -1.0
		a.receive_hit({"attacker": null, "attacker_id": 0, "target": a, "target_id": a.actor_id, "zone": &"torso", "bone": &"", "point": spot + Vector3(0.0, 1.4, 0.0),
			"from": spot + Vector3(0.0, 40.0, 0.0), "dir": Vector3.DOWN, "push": push, "swing": &"overhead", "heavy": true, "family": &"", "kind": &"shove", "style": &"simple",
			"stance": &"", "from_back": false, "damage": dmg, "dtype": "shock", "knock": 0.6, "poise": 30.0})
		_hud_say(lv, word("struck"))
	elif bool(pending["warned"]):
		_hud_say(lv, word("missed"))
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _fall:351")
	strikes.append({"at": at, "hit": hit, "where": spot, "harm": dmg})
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _fall:352")
	pending = {}


## Where the bolt goes that does not find him: the height he left when he is well off it, else the highest ground about.
func _beside(w: ValleyWorld, me: Vector3, left: Vector3, warned: bool, at: int) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var near: Array = WeOpenSky.rules("storm").get("near_m", [18.0, 60.0])
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _beside:358")
	if warned and Vector2(left.x - me.x, left.z - me.z).length() >= float(near[0]) * 0.6:
		return left
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _beside:360")
	var best := me + Vector3(float(near[0]), 0.0, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _beside:361")
	var top := -INF
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _beside:362")
	for r: float in [float(near[0]), (float(near[0]) + float(near[1])) * 0.5, float(near[1])]:
		for i in 12:
			var ang := TAU * (float(i) + float(at % 7) / 7.0) / 12.0
			var p := me + Vector3(sin(ang), 0.0, cos(ang)) * r
			var y := w.terrain_y_at(p.x, p.z)
			if y > top and w.hamlet_containing(p) < 0:
				top = y
				best = p
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _beside:370")
	return best


# ------------------------------------------------------------------ signs

@warning_ignore("integer_division")
func _signs(lv: Node, s: ValleySession, _w: ValleyWorld, a: RigActor, design: RegionDesign, open: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var ws := s.weather_sim
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _signs:378")
	var now := ValleyOrientation.visible_minute(lv)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _signs:379")
	if _against < 0.88:                              # between the houses too: it slows him there as well
		@warning_ignore("integer_division")
		_sign(lv, "gale", now / 360, word("gale_ride" if a.carrier is HorseBody else "gale"))
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _signs:382")
	if WeatherActs.strength(ws) <= 0.0 or not open:
		_show_cap(lv, {})
		return
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _signs:385")
	var day := now / 1440
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _signs:386")
	var turn := now / 360
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _signs:387")
	var hour := float(posmod(now, 1440)) / 60.0
	# The land he has come into, once a day for each.
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _signs:389")
	var p := a.global_position
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _signs:390")
	var ground := design.biome_at(p.x, p.z)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _signs:391")
	var land := ws.surface_land()
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _signs:392")
	if land != _land and land == ground:             # (its weather follows him over the border some seconds late)
		var st := WeatherActs.state(ws)
		if int(_told.get("land:" + land, -1)) == day or _sign(lv, "land:" + land, day, word("enter").format([String(ws.get_biome_meta(land).get("name", land)), String(_row("sky").get(st, st))])):
			_land = land
	# What stands over the land he goes toward.
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _signs:397")
	var hb := a.carrier as HorseBody
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _signs:398")
	var way := hb.velocity() if hb != null else a.velocity
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _signs:399")
	if Vector2(way.x, way.z).length() < 0.5:
		way = hb.forward() if hb != null else Vector3(sin(a.face_yaw), 0.0, cos(a.face_yaw))
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _signs:401")
	var next := WeOpenSky.land_ahead(Callable(design, &"biome_at"), p, way, ground)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _signs:402")
	var over := ""
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _signs:403")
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
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _signs:413")
	ahead = {}
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _signs:414")
	if over != "":
		ahead = next
		ahead["state"] = over
		_sign(lv, "ahead:%s:%s" % [ahead["land"], over], turn, String(_row("ahead").get(over, "")).format([land_name(ws, String(ahead["land"]))]))
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _signs:418")
	_show_cap(lv, ahead)
	# What is coming here, as the land shows it.
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _signs:420")
	var c := WeatherActs.coming(ws, int(WeOpenSky.rules("signs").get("coming_h", 6)))
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _signs:421")
	if not c.is_empty():
		_sign(lv, "coming:" + String(c["state"]), (now + roundi(float(c["in_hours"]) * 60.0)) / 60,
			String(_row("coming").get(String(c["state"]), "")).format([WeWeatherLife.when_word(float(posmod(now, 1440)), float(c["in_hours"]))]))
	elif hour >= 17.0 and WeOpenSky.mist_ahead(ws):
		_sign(lv, "mist", day, word("mist_evening"))
	elif hour >= 5.0 and hour < 10.0 and noon_heat(ws) >= float((WeatherActs.rules().get("hard", {}) as Dictionary).get("heat_c", [27.0, 38.0])[0]) + 3.0:
		_sign(lv, "heat_morning", day, word("heat_morning"))


## The warmth (C) the middle of this day has in this land under this sky.
static func noon_heat(ws: WeatherClimateSim) -> float:
	var zzt := Time.get_ticks_usec()
	var t := float(ws.get_biome_seasonal_profile(ws.surface_land(), ws.season_index)["mean_day_temp_dc"]) / 10.0
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd noon_heat:433")
	return maxf(t, 36.0) if ws.weather_state == "heatwave" else t


## The cloud, mist or dark line over the land ahead, drawn far off (none headless).
func _show_cap(lv: Node, row: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if row.is_empty():
		if cap != null and is_instance_valid(cap):
			cap.put(Vector3.ZERO, "")
		return
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _show_cap:442")
	if cap == null or not is_instance_valid(cap):
		cap = WeLandCap.new()
		cap.name = "WeLandCap"
		lv.add_child(cap)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _show_cap:446")
	var at: Vector3 = row["at"]
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _show_cap:447")
	var design := _design(lv)
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _show_cap:448")
	at.y = design.sample_height(at.x, at.z) if design != null else 0.0
	zzt = LoadTrace.zz(zzt, "valley_open_sky.gd _show_cap:449")
	cap.put(at, String(row["state"]))
