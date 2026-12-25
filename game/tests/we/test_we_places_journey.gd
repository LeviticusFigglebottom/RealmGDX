extends "res://tests/wild/test_place_bodies_stand.gd"
## Cloud WE: the weather at a place in the living country (PoiSky, docs/cloud/we/places.md), from New Journey with the country on, in
## autumn with short seasons. One of the country's places wears the windmill where the country has none, and that is written; he is set
## down 30 m off and walks up with his own keys.
##   WJ1  in a storm: the sails run down and stand, the miller has gone in, the card tells it, and the work is refused with its reason,
##        at the thing itself and by E; nothing is written down as done
##   WJ2  the storm goes by: the miller is back, the sails turn, the same act by the same key is done
##   WJ3  F5 in autumn, on into winter: ice hangs from the mill, another body than before, and the card says so
##   WJ4  F9: autumn again and the mill as it stood, voxel for voxel; F5 and F9 in the winter keep the ice
##   WJ5  he can walk up in the frost and stand at the thing
##   WJ6  (fault) with weather.consequences 0 the storm shuts nothing: WJ1 would fail
##   WJ7  no SCRIPT ERROR, never through the floor
## Run: godot --headless --path game --script res://tests/we/test_we_places_journey.gd    (some minutes)

const KIND := "windmill"
var _id := ""
var _wear := {}


func _pl(v: LivingValley) -> ValleyPlaces:
	return ValleyLife.of(v).provider("places") as ValleyPlaces


func _sails(pl: ValleyPlaces) -> float:
	for q: Dictionary in pl.bodies._up[_id]["parts"] if pl.bodies.is_up(_id) else []:
		if String((q["p"] as Dictionary).get("motion", "")) == "wind":
			return float(q.get("speed", 0.0))
	return -1.0


func _until(p: Variant, ok: Callable, n := 1500) -> bool:
	for _i in n:
		if ok.call():
			return true
		await p.frames(1)
	return false


func _card(p: Variant, at: Vector3) -> String:
	await _come(p, at)
	await p.key("E")
	await p.frames(6)
	var seen: Array = []                      # every word of the card, as it stands on the screen
	p._collect_text((p.v as LivingValley).hud_orchestrator.interaction_card, seen)
	await p.close_all()
	return " | ".join(PackedStringArray(seen.map(func(t: Variant) -> String: return str(t))))


## The act at its thing by his keys: [prompt, words that came of it, was it written down].
func _help(p: Variant, at: Vector3) -> Array:
	var pl := _pl(p.v)
	var hs := pl.bodies.hooks_of(_id, "act:help")
	if hs.is_empty():
		return ["", "no thing to do it at", false]
	var gone := await _beside(p, hs[0]["pos"], 0.7)
	if gone > 1.2:
		await p.walk_keys(at, 1.0, 15.0, true)
		await _beside(p, hs[0]["pos"], 0.7)
	var pr: String = p.hud_prompt()
	(pl.store(p.v).place(_id) as Dictionary).erase(ValleyPlaces.DID + "help")
	await p.key("E")
	await p.frames(6)
	var out := [pr, String(pl.last_outcome.get("text", "")), (pl.store(p.v).place(_id) as Dictionary).has(ValleyPlaces.DID + "help")]
	await p.close_all()
	return out


func _dig(pl: ValleyPlaces) -> String:
	return String(pl.bodies.made_of(_id).get("vdigest", "")) if pl.bodies.is_up(_id) else ""


## Waits until what stands is what its sky asks for.
func _settled(p: Variant) -> bool:
	return await _until(p, func() -> bool:
		var pl := _pl(p.v)
		return pl.bodies.is_up(_id) and not pl.bodies._busy.has(_id) and int(pl.bodies._up[_id]["sig"]) == PoiBodyStand._sig(pl.bodies.spec_for(_id)) and not pl.bodies._ground_moved(pl.bodies.rows[_id]), 3000)


func _load(p: Variant) -> void:
	await p.key("F9")
	await p.frames(60)
	var v: LivingValley = p.v
	await _until(p, func() -> bool: return v._ready_done and not v.world.is_held(v.player_actor), 3000)
	_pl(v).ensure_plan(v)
	_dress(_pl(v), v, _wear)
	await _settled(p)


func _run() -> void:
	var p := QP.new(self, "we_places")
	var booted: bool = await p.boot(true, "old_empire", 5, {"time.start_season": "autumn", "time.days_per_season": 30, "travel.encounter_rate": 0.0})
	var v: LivingValley = p.v if booted else null
	if v == null or v.world == null or v.world.region == null:
		_gate("WJ0", false, "New Journey boots with the country on")
		_end(p)
		return
	var pl := _pl(v)
	pl.ensure_plan(v)
	var own: Array = pl.country_list.filter(func(r: Dictionary) -> bool: return String(r["poi"]) == KIND)
	if own.is_empty():
		var on := String(PoiBody.row(KIND).get("ground", "level"))      # every kind has a body by now: the place of one that stands on such ground as a mill does
		own = pl.country_list.filter(func(r: Dictionary) -> bool: return not String(r["poi"]).contains(":") and String(PoiBody.row(String(r["poi"])).get("ground", "level")) == on and PoiBody.half_of(String(r["poi"])).x >= PoiBody.half_of(KIND).x)
		if own.is_empty():
			own = pl.country_list.filter(func(r: Dictionary) -> bool: return not String(r["poi"]).contains(":") and String(r["poi"]) in ["hermit_cottage", "shepherd_hut", "hunting_lodge", "beehive_garden", "witch_hut", "wishing_well", "wayshrine"])
		print("  no %s in this country; the place of the %s wears it" % [KIND, own[0]["poi"]])
		_wear[String(own[0]["id"])] = KIND
	_id = String(own[0]["id"])
	_dress(pl, v, _wear)
	var falls := v.world.respawns
	var at: Vector3 = pl.plan_row(_id)["pos"]
	var noon := posmod(10 * 60 - posmod(p.tick(), 1440), 1440)
	ValleyOrientation.pass_minutes(v, noon)
	await _stand_near(p, at, float((pl.bodies.rows[_id]["lie"] as Dictionary)["yaw"]), 30.0)
	_gate("WJ0", await _settled(p), "the mill stands", _dig(pl))
	await _storm(p, at)
	await _seasons(p, at)
	_gate("WJ7", p.trap.count == 0 and v.world.respawns == falls, "no SCRIPT ERROR; never through the floor", "%d %s" % [p.trap.count, str(p.trap.lines.slice(0, 4))])
	_end(p)


func _storm(p: Variant, at: Vector3) -> void:
	var v: LivingValley = p.v
	var pl := _pl(v)
	v.set_live_weather("storm")
	var stood := await _until(p, func() -> bool: return _sails(pl) == 0.0 and pl.bodies.people_of(_id).is_empty())
	_gate("WJ1", stood, "in a storm the sails stand and the miller has gone in", "%.2f, %s" % [_sails(pl), pl.bodies.people_of(_id)])
	var card := await _card(p, at)
	var why := String(PoiSky.row(KIND)["shut"]["storm"]["help"])
	var told := String(PoiSky.row(KIND)["say"]["storm"])
	_gate("WJ1", card.contains(told.left(40)) and card.contains(why.left(40)), "the card says how it is, and why there is no work", card.left(700))
	var got := await _help(p, at)
	_gate("WJ1", String(got[0]) != "" and String(got[1]) == why and not bool(got[2]), "at the thing itself E tells him the reason, and nothing is done", str(got))
	v.session.weather_sim.knob_consequences = 0.0
	v.session.weather_sim.advance_ticks(0)
	PoiSky._kept_for = ""
	_gate("WJ6", PoiSky.shut(KIND, "help", pl.sky_of_place(v, pl.plan_row(_id))) == "", "(fault) with the weather harmless the storm shuts nothing")
	v.session.weather_sim.knob_consequences = 1.0
	PoiSky._kept_for = ""
	v.set_live_weather("clear")
	var back := await _until(p, func() -> bool: return _sails(pl) > 0.05 and not pl.bodies.people_of(_id).is_empty())
	_gate("WJ2", back, "the storm gone by, the sails turn and the miller is back", "%.2f, %s" % [_sails(pl), pl.bodies.people_of(_id)])
	got = await _help(p, at)
	_gate("WJ2", bool(got[2]) and String(got[1]) != why, "and the same key does the work", str(got))
	v.set_live_weather("auto")


var _white := ""


## The body a spec grows on even ground: the ground under the real one is read to the centimetre and comes in finer once its page is built.
static func _grown(spec: Dictionary) -> String:
	return String(PoiBody.make(spec, false)["vdigest"])


## What a body was grown from then and now, where the two are not alike.
func _unlike(a: Dictionary, b: Dictionary) -> String:
	var out: Array[String] = []
	for k: String in a:
		if str(a[k]) != str(b.get(k)):
			out.append("%s: %s, now %s" % [k, a[k], b.get(k)])
	return "; ".join(PackedStringArray(out))


func _seasons(p: Variant, at: Vector3) -> void:
	var v: LivingValley = p.v
	var noon := posmod(12 * 60 - posmod(p.tick(), 1440), 1440)
	ValleyOrientation.pass_minutes(v, noon + 1440 * 10)        # what he did there is no longer seen
	await p.frames(30)
	v.apply_live_weather_to_scene()                            # the sky's own look comes every two seconds
	await _settled(p)
	var pl := _pl(v)
	await p.frames(300)                                        # until the land he stands in has settled over him
	v.apply_live_weather_to_scene()
	await p.key("F5")
	await p.frames(20)
	await _settled(p)
	var autumn := _dig(pl)
	var sky0 := pl.sky_of_place(v, pl.plan_row(_id))
	var spec0 := pl.bodies.spec_for(_id)
	print("  F5 under %s, %s" % [v.session.weather_sim.surface_land(), pl.sky_of_place(v, pl.plan_row(_id))])
	var sky := sky0
	var days := 0
	while days < 60 and not (bool(sky["frost"]) and String(sky["season"]) == "winter" and not bool(sky["storm"])):
		ValleyOrientation.pass_minutes(v, 1440)
		days += 1
		await p.frames(3)
		v.apply_live_weather_to_scene()
		sky = pl.sky_of_place(v, pl.plan_row(_id))
	await _settled(p)
	var white := _dig(pl)
	_white = _grown(pl.bodies.spec_for(_id))
	_gate("WJ3", String(sky0["season"]) != "winter" and not bool(sky0["frost"]) and bool(sky["frost"]) and white != autumn, "from autumn into winter: ice hangs from the mill", "%d days on: %s; it was %s" % [days, sky, sky0])
	var card := await _card(p, at)
	var led := PoiSky.leads(KIND, pl.sky_of_place(v, pl.plan_row(_id)))
	_gate("WJ3", led != "" and card.contains(String(PoiSky.row(KIND)["say"][led]).left(40)), "and the card says so", "%s: %s" % [led, card.left(400)])
	var hs := pl.bodies.hooks_of(_id, "act:buy")
	var short := await _beside(p, hs[0]["pos"], 0.8) if not hs.is_empty() else 99.0
	_gate("WJ5", short <= 1.4, "he walks up in the frost and stands at the thing", "%.1f m short" % short)
	white = _dig(pl)
	var sig := PoiSky.sig(KIND, pl.sky_of_place(v, pl.plan_row(_id)))
	await _load(p)
	pl = _pl(v)
	_gate("WJ4", _grown(spec0) == _grown(pl.bodies.spec_for(_id)) and _grown(spec0) != _white, "F9 over the change of season: the autumn's mill, voxel for voxel", _unlike(spec0, pl.bodies.spec_for(_id)))
	_gate("WJ4", str(pl.sky_of_place(v, pl.plan_row(_id))) == str(sky0), "under the autumn's sky", "%s, it was %s; over him %s" % [pl.sky_of_place(v, pl.plan_row(_id)), sky0, v.session.weather_sim.surface_land()])
	ValleyOrientation.pass_minutes(v, 1440 * days)
	v.apply_live_weather_to_scene()
	await _settled(p)
	var again := PoiSky.sig(KIND, pl.sky_of_place(v, pl.plan_row(_id)))
	var there := _dig(pl)
	await p.key("F5")
	await p.frames(20)
	await _load(p)
	pl = _pl(v)
	_gate("WJ4", _dig(pl) == there and PoiSky.sig(KIND, pl.sky_of_place(v, pl.plan_row(_id))) == again, "F5 and F9 in the winter: the ice hangs as it hung", "%s, before %s" % [again, sig])


func _end(p: Variant) -> void:
	print("WE PLACES JOURNEY: %d/%d passed" % [checks - fails, checks])
	if p != null and p.v != null:
		await p.finish()
	quit(1 if fails > 0 else 0)
