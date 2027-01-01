class_name WeWeatherLife
extends RefCounted
## Cloud WE, part SIGHT (docs/cloud/we/sight.md): what the weather does to eyes, people and beasts of the walked valley.
## AiDirector owns one and ticks it; it looks at the sky every READ_S and everybody asks it, so nothing asks per person
## or per frame. Every number is WeatherActs', every word data/themes/<theme>/realm/weather_words.json's.
##
##   SIGHT    eyes() / scent(): the share of their sight those who look at the player keep now (people; beasts by the
##            better of eyes and nose). A torch or lantern in his hand undoes the dark. Read by the witnesses
##            (ValleyDeedsPresenter.observers), the watch's pursuit, the crag's men, wolves, stags, lairs, herds, places.
##   PEOPLE   when the weather turns, or a front is so near that it is time to go (WeFront.asks), ResidentScheduleTable.sky_turned moves people (town_acts "weather_wet" and
##            "weather_hard"), each a few minutes apart; children are called in, two keepers cover their stalls and go,
##            the others trade on under the awning; hens, dogs and cats go under a wall; lamps burn in a gloom.
##   SIGNS    before a change people remark on it in passing, the old more than others; asked in a talk, anyone answers.
##
## Nothing here is saved: after a load the sky says the same again.

const WORDS_REL := "realm/weather_words.json"
const READ_S := 0.25
const COVER_S := 2.0
const LEAP_S := 1.0                  # so long after the clock leapt (a night slept) a turn of the weather is an old one
const CALL_FOR_S := 25.0             # real seconds in which a call may still be made after a turn of the weather
const SIGN_H := 8                    # a change this near is remarked on
const STALLS_FROM_H := 7.5
const STALLS_TO_H := 18.0
const CHILD := "child"
const ELDER := "elder"
const ASK_ID := "weather:ask"
const Ctx := preload("res://dialogue/dialogue_context.gd")

static var _doc: Dictionary = {}

var director: AiDirector = null
var weather := "clear"
var shelter: StringName = &""
var early := false                   # they go in before it is here: they have seen it come
var planted_blind := false           # tests: nobody sees it come
var foul_ahead := false              # rain or worse within SIGN_H hours: the birds fly low
var said: Array[String] = []         # what was shown to the player here (tests)

var _t := 0.0
var _cover_t := 0.0
var _leapt := 0.0
var _clock_at := INF
var _eyes := 1.0
var _eyes_lit := 1.0
var _scent := 1.0
var _lit := false
var _why: StringName = &""
var _why_lit: StringName = &""
var _told := {}                      # "why:kind" -> day: once a day each
var _calls: Array = []               # [{lines, who: Callable-free kind, left}]
var _covers: Node3D = null
var hamlet: HamletSky = null         # washing, shutters: the houses' own answer


static func doc() -> Dictionary:
	if _doc.is_empty():
		var d: Variant = ThemeData.load_json(WORDS_REL)
		_doc = d as Dictionary if d is Dictionary else {}
	return _doc


static func word(key: String) -> String:
	return String((doc().get("words", {}) as Dictionary).get(key, ""))


## The one of `valley` (a LivingValley with its AiDirector up), or null.
static func on(valley: Object) -> WeWeatherLife:
	var d: Variant = valley.get(&"ai_director") if valley != null and is_instance_valid(valley) else null
	return (d as AiDirector).weather_life if d is AiDirector and is_instance_valid(d) else null


## The town's lit room `p` is in ("" out of doors): the Flagon's hall and the council's.
static func room_of(valley: Object, p: Vector3) -> String:
	if planted_fog_within or not valley is Node or not is_instance_valid(valley):
		return ""
	var w: Variant = valley.get(&"world")
	if not w is Node or not is_instance_valid(w):
		return ""
	var land: Variant = (w as Node).get(&"landscape")
	if land is Object and is_instance_valid(land) and (land as Object).has_method(&"in_tavern") and bool((land as Object).call(&"in_tavern", p)):
		return "hall"
	var council := CouncilRoom.of(w as Node)
	return "council" if council != null and council.holds(p) else ""


static var planted_fog_within := false      # tests only (test_killing_in_the_hall KH10): the fog goes through the walls


func bind(p_director: AiDirector) -> void:
	director = p_director
	hamlet = HamletSky.new()
	hamlet.name = "HamletSky"
	director.add_child(hamlet)
	read(true)


func _valley() -> Node:
	return director.valley if director != null and is_instance_valid(director) and director.valley != null and is_instance_valid(director.valley) else null


## The slot this screen plays; 0 for a host that has no such field (a bare probe).
static func _slot(v: Object) -> int:
	var n: Variant = v.get(&"local_slot") if is_instance_valid(v) else null
	return int(n) if n is int else 0


## The valley's minute, absolute (a bare host without a journey: the hour of the day).
func _absolute(v: Node) -> int:
	return ValleyOrientation.visible_minute(v) if v != null and v.get(&"session") is ValleySession else int(_minute())


func _minute() -> float:
	return director.clock.minute_f() if director != null and director.clock != null else 720.0


# ------------------------------------------------------------------ the look at the sky

func tick(dt: float) -> void:
	_t += dt
	_cover_t += dt
	_leapt = maxf(0.0, _leapt - dt)
	if _clock_leapt():
		_leapt = LEAP_S
		_t = READ_S                  # before the people are put where the new hour has them
	if hamlet != null:
		hamlet.tick(dt)
	if _t < READ_S:
		return
	var step := _t
	_t = 0.0
	read()
	_tell_hidden()
	_call_out(step)
	if _cover_t >= COVER_S:
		_cover_t = 0.0
		_cover_stalls()


## Whether the clock went farther since the last frame than a frame can (its own flag stays up until the residents take it).
func _clock_leapt() -> bool:
	if director == null or director.clock == null:
		return false
	var at := director.clock.day() * 1440.0 + director.clock.minute_f()
	var was := _clock_at
	_clock_at = at
	return is_finite(was) and absf(at - was) > 45.0


## Looks at the sky now. `first`: the town stands as this weather has it, nobody walks for it.
func read(first := false) -> void:
	var v := _valley()
	var m := _minute()
	_lit = WeHandLight.burning(v) or ValleyStealth.stands_lit(v)      # cloud X: a fire or a lantern beside him shows him as well
	_eyes = WeatherActs.sight(v, m, WeatherActs.PERSON, _lit)
	_eyes_lit = WeatherActs.sight(v)
	var slot: Variant = v.get(&"local_slot") if v != null else null      # (a probe's bare host has no slot, a director without a valley no host)
	_scent = WeatherActs.beast_finds(v, m, _lit) * ValleyPlaces.felt(v, int(slot) if slot is int else 0, "calm")      # cloud Y: a blessing of the wild
	_why = WeatherActs.sight_why(v, -1.0 if _lit else m)
	_why_lit = WeatherActs.sight_why(v)
	weather = WeatherActs.state(v)
	foul_ahead = (WeatherActs.rules().get("shelter", {}) as Dictionary).has(String(WeatherActs.coming(v, SIGN_H).get("state", "")))
	var r := director.residents if director != null else null
	if r != null:
		r.gloomy = WeatherActs.gloom(v)
	for y: YardAnimals in (director._yards() if director != null else []):
		y.sheltering = shelter != &""
	var at := _absolute(v)
	var now := WeFront.asks(v, at) if not planted_blind else WeatherActs.shelter(v)      # what is here, or stands over the land and is here before one is home
	early = now != WeatherActs.shelter(v)
	if director != null and director.settlements != null and is_instance_valid(director.settlements):
		director.settlements.sky(crowd_asks(now), m, first or _leapt > 0.0)      # the people of the other settlements go by the same sky
	_send_beasts(WeFront.asks(v, at, true) if not planted_blind else now, first or _leapt > 0.0)
	if now == shelter and not first:
		return
	var was := shelter
	shelter = now
	if hamlet != null:                       # (none before bind: a bare reader)
		hamlet.turn(now, first or _leapt > 0.0)
	if _leapt > 0.0:
		for y2: YardAnimals in (director._yards() if director != null else []):
			y2.settle_under()
	if director != null and director.table != null:
		director.table.sky_turned([] if now == &"" else ["weather_" + String(now)], int(m), first or _leapt > 0.0)
	if first or director == null:
		return
	if _leapt > 0.0:                         # it turned while he slept: they have long gone in or come out
		_calls.clear()
		if r != null and not director.clock.jumped():
			r.settle()
		return
	_calls.clear()
	if now == &"":
		_calls.append({"lines": doc().get("passed", []), "who": "any", "left": CALL_FOR_S * 2.0})
	elif was != &"hard":
		_calls.append({"lines": (doc().get("calls", {}) as Dictionary).get(("before_" if early else "") + String(now), []), "who": "mother", "left": CALL_FOR_S})
		_calls.append({"lines": (doc().get("hamlet_sky", {}) as Dictionary).get("washing_before" if early else "washing", []), "who": "any", "left": CALL_FOR_S})
		if now == &"hard":
			_calls.append({"lines": doc().get("goods", []), "who": "keeper", "left": CALL_FOR_S})


## The wild herds under the trees, the wayfarers of the country's roads at the verge: hard weather alone moves them.
func _send_beasts(now: StringName, at_once: bool) -> void:
	if director == null:
		return
	var hard := now == &"hard"
	var wl := director.wildlife
	if wl != null and is_instance_valid(wl) and wl.sheltering != hard:
		if not wl.trees_fn.is_valid():
			wl.trees_fn = _tree_near
		wl.sheltered_at_once = at_once
		wl.sheltering = hard
	if director.roadside_travellers != null and is_instance_valid(director.roadside_travellers):
		director.roadside_travellers.waits = hard


## The foot of the tree nearest `at` within `reach` metres, Vector2.INF for none.
func _tree_near(at: Vector2, reach: float) -> Vector2:
	var w: Variant = director.world if director != null else null
	return ValleyOpenSky.tree_near(w as ValleyWorld, at, reach) if w is ValleyWorld else Vector2.INF


## What the sky asks of the settlements' people: rain besides keeps everybody from the well.
func crowd_asks(now := shelter) -> StringName:
	return &"pour" if now == &"wet" and WeatherActs.rain01(_valley()) > 0.0 else now


## The share of their sight people keep when they look at the player now. `by_light`: what they look at is lit.
func eyes(by_light := false) -> float:
	return _eyes_lit if by_light else _eyes


## How well a beast finds him now (the better of eyes and nose).
func scent() -> float:
	return _scent


## What shortens sight most now, in a word ("fog", "dark"); "" when nothing does.
func air(by_light := false) -> String:
	return String((doc().get("air", {}) as Dictionary).get(String(_why_lit if by_light else _why), ""))


# ------------------------------------------------------------------ what the player is told

func _toast(text: String) -> void:
	said.append(text)
	if said.size() > 32:
		said.pop_front()
	var v := _valley()
	var hud: Variant = v.get(&"hud") if v != null else null
	if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)


## A foe near by would have noticed him on a clear day: told once a day for each cause and kind.
func _tell_hidden() -> void:
	var ce := director.combat as ValleyCombatEncounters if director != null and is_instance_valid(director.combat) else null
	if ce == null or ce.weather_hid.is_empty():
		return
	var key := "hid_beast" if String(ce.weather_hid["kind"]) == "wolf" else "hid_person"
	ce.weather_hid = {}
	var a := air()
	var id := "%s:%s" % [_why, key]
	if a == "" or int(_told.get(id, -1)) == director.clock.day():
		return
	_told[id] = director.clock.day()
	_toast(word(key).format([a]))


## After a deed: whom the weather or the dark kept from seeing it ("" when nobody).
func hid_line(ids: Array, store: Object, by_light := false) -> String:
	var a := air(by_light)
	if ids.is_empty() or a == "" or store == null:
		return ""
	var names := String(store.call(&"first_name", int(ids[0])))
	if ids.size() == 2:
		names += " and " + String(store.call(&"first_name", int(ids[1])))
	elif ids.size() > 2:
		names += " and " + VoiceWords.count(ids.size() - 1, "other")
	return word("hid_from").format([a, names])


## Before a deed: added to its hint when the weather or the dark covers it, or the light in his hand gives him away.
static func cover_hint(valley: Object, by_light := false) -> String:
	var we := on(valley)
	if we == null:
		return ""
	var c: Dictionary = doc().get("cover", {})
	var why := we._why_lit if by_light else we._why
	if why != &"":
		return String(c.get(String(why), ""))
	return String(c.get("lit", "")) if we._lit and not by_light and WeatherActs.dark01(we._minute()) > 0.5 else ""


# ------------------------------------------------------------------ rough time, in words

static func when_word(minute: float, in_hours: float) -> String:
	var w: Dictionary = doc().get("when", {})
	var key := "soon"
	if in_hours > 1.5:
		var h := fposmod(minute / 60.0 + in_hours, 24.0)
		key = "night" if h < 5.0 or h >= 21.0 else ("morning" if h < 10.0 else ("noon" if h < 13.0 else ("afternoon" if h < 17.0 else "evening")))
	return String(w.get(key, key))


static func hours_word(in_hours: float) -> String:
	var w: Dictionary = doc().get("hours", {})
	var names: Array = w.get("names", [])
	var n := roundi(in_hours)
	return String(w.get("one", "")) if in_hours <= 1.5 else String(w.get("some", "{0}")).format([String(names[n]) if n < names.size() else str(n)])


# ------------------------------------------------------------------ signs in passing

## What `a` remarks of the weather that is coming, in at most `room` characters ("" when there is nothing to say or it
## was said today). The old always, others one time in three.
func sign_line(key: String, room: int) -> String:
	var ill := ValleySickness.cough_line(director, key, room)
	if ill != "":
		return ill
	var r := director.residents if director != null else null
	var a := r.agent(key) if r != null else null
	if a == null or director.gate == null or a.age == CHILD:
		return ""
	var c := coming_said(_valley(), SIGN_H)
	var rows: Dictionary = (doc().get("signs", {}) as Dictionary).get(String(c.get("state", "")), {})
	if rows.is_empty():
		return ""
	var old := a.age == ELDER
	if not old and RealmRng.draw_int_range(director.world_seed, a.eid, RealmRng.STREAM_CNT_TEXT, int(_minute()), int(a.t) & 0xFFFF, 0, 2) != 0:
		return ""
	var when := when_word(_minute(), float(c["in_hours"]))
	var pool: Array = []
	for l: Variant in ((rows.get("old", []) as Array) if old else []) + (rows.get("any", []) as Array):
		var t := String(l).replace("{when}", when)
		if t.length() <= room:
			pool.append(t)
	if pool.is_empty():
		return ""
	return String(director.gate.line_memory().pick(director.gate.memory_slot, "ambient", pool, {"speaker": a.eid, "quiet_when_spent": true}).get("text", ""))


## WeatherActs.coming as people name it: rain that will fall half ice is "sleet" to them, and they say it before anything else.
static func coming_said(from: Variant, hours: int) -> Dictionary:
	var sl := WeatherActs.sleet_in_h(from, hours)
	return {"state": "sleet", "in_hours": sl} if sl > 0.0 else WeatherActs.coming(from, hours)


## The answer to "What will the weather do?": what truly comes, with the rough hour. `old`: with a knee of their own.
func answer(npc: int, old := false) -> String:
	var v := _valley()
	var c := coming_said(v, 12)
	var pick := npc + (director.clock.day() if director != null and director.clock != null else 0)
	var pool: Array = ((doc().get("holds", {}) as Dictionary).get("sleet" if WeatherActs.sleet(v) and WeatherActs.state(v) == "rain" else WeatherActs.state(v), []) if c.is_empty() \
		else (doc().get("answers", {}) as Dictionary).get(String(c["state"]), [])) as Array
	if pool.is_empty():
		return ""
	# What he has heard from somebody else today is not said again while there is another way to say it.
	var lm := LineMemory.of(v.get(&"session")) if v != null else null
	var t := String(lm.pick(_slot(v), "weather", pool, {"speaker": npc}).get("text", "")) if lm != null else ""
	if t == "":
		t = String(pool[posmod(pick, pool.size())])
	if not c.is_empty():
		t = t.replace("{when}", when_word(_minute(), float(c["in_hours"]))).replace("{hours}", hours_word(float(c["in_hours"])))
	if v != null and v.get(&"world") is ValleyWorld and (v.get(&"world") as ValleyWorld).region != null:
		t += String((doc().get("river", {}) as Dictionary).get(String(WeatherActs.river_state(v)), ""))
	var knee: Array = doc().get("knee", [])
	var ws := WeatherActs.sim_of(v)
	var dry: Array = doc().get("drought", [])
	if ws != null and ws.dry_spell and not dry.is_empty() and not (String(c.get("state", "")) in ["rain", "storm", "sleet"]):
		return String(dry[posmod(pick, dry.size())]) + t
	return (String(knee[posmod(pick, knee.size())]) if old and not knee.is_empty() else "") + t


## `resp` with the row "What will the weather do?" beside small talk: Belorgard's talk and the other settlements' alike.
static func talk_row(host: Object, resp: Dictionary) -> Dictionary:
	var menu: Array = (resp.get("menu", []) as Array).duplicate()
	var at := -1
	for i in menu.size():
		if String((menu[i] as Dictionary).get("id", "")) == "topic:smalltalk":
			at = i + 1
	if at < 0 or on(host) == null or WeatherActs.sim_of(host) == null:
		return resp
	menu.insert(at, {"id": ASK_ID, "label": String(doc().get("ask", ""))})
	resp["menu"] = menu
	return resp


## The one `talk` is with (ResidentTalk) says what truly comes; the talk goes on. `old`: with a knee of their own.
static func talk_choice(talk: ResidentTalk, host: Object, old: bool) -> Dictionary:
	var we := on(host)
	var svc := talk._service()
	if we == null or svc == null:
		return {}
	var npc := talk.talking
	var pid := talk._player_person()
	var c: Dictionary = Ctx.build(talk._store(), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	var lines: Array = [{"who": npc, "text": we.answer(npc, old), "kind": "topic"}]
	if String((c.get("speaker", {}) as Dictionary).get("age_band", "")) != CHILD:      # how their people live this season, or this sky
		var own := WePeopleSeasons.line(host, WePeopleSeasons.people_of(talk, host), npc, LineMemory.of(host.get(&"session") as Object), _slot(host))
		if own != "":
			lines.append({"who": npc, "text": own, "kind": "topic"})
	return {"npc": npc, "player": pid, "speaker": String(talk._store().call(&"display_name", npc)),
		"closed": false, "outcome": "", "lines": lines,
		"menu": svc.call(&"_menu", pid, npc, c, sess)}


## The weather as the dialogue's grammar names it (smalltalk.weather).
func talk_weather() -> String:
	match WeatherActs.state(_valley()):
		"overcast": return "cloudy"
		"heatwave": return "heat"
		"blizzard": return "snow"
		"sandstorm": return "wind"
		"rain": return "sleet" if WeatherActs.sleet(_valley()) else "rain"
	return WeatherActs.state(_valley())


# ------------------------------------------------------------------ the turn of the weather, called out

func _call_out(step: float) -> void:
	if _calls.is_empty() or director.residents == null or director.gate == null:
		return
	var l := director._listener()
	if l.is_empty():
		return
	for c: Dictionary in _calls.duplicate():
		c["left"] = float(c["left"]) - step
		if float(c["left"]) <= 0.0 or _call(c, l):
			_calls.erase(c)


func _call(c: Dictionary, l: Dictionary) -> bool:
	var lines: Array = c["lines"]
	var who := String(c["who"])
	if lines.is_empty():
		return true
	var best: ValleyResidents.Agent = null
	var bd := director.gate.caption_radius_m
	var child_out := false
	for a: ValleyResidents.Agent in director.residents.agents:
		if a.phase != ValleyResidents.PH_AT and a.phase != ValleyResidents.PH_WALK:
			continue
		if a.age == CHILD:
			child_out = true
			continue
		if (a.activity == "stall_front") != (who == "keeper"):
			continue
		var d := a.pos.distance_to(l["pos"] as Vector3)
		if d < bd:
			bd = d
			best = a
	if best == null or (who == "mother" and not child_out):
		return false
	var line := String(lines[posmod(best.eid + director.clock.day(), lines.size())])
	return director.gate.say(best.speaker, line, {"speaker_pos": best.pos, "listener_pos": l["pos"], "listener_forward": l["fwd"],
		"priority": AmbientBarkGate.PRIORITY_BARK, "head_node": best.rig if best.drawn and best.rig != null else null,
		"head_height": best.rig.height if best.rig != null else 1.7})


# ------------------------------------------------------------------ the stalls

## A shut stall while its keeper is in out of the weather: who is gone, when he is back, and who still trades. "" when
## the weather has sent no keeper in.
func shut_stall_line() -> String:
	if shelter != &"hard":
		return ValleySickness.shut_stall_line(director)
	if director == null or director.table == null or director.residents == null:
		return ""
	var gone: Array = []
	var still: Array = []
	var m := int(_minute())
	for a: ValleyResidents.Agent in director.residents.agents:
		var plan := director.table.at_person(a.person, m, director.clock.is_market_day())
		if String(plan.get("source", "")) == "town:weather_hard" and String(plan.get("was", "")) == "stall_front":
			gone.append(a.speaker.get_slice(" ", 0))
		elif a.activity == "stall_front":
			still.append(a.speaker.get_slice(" ", 0))
	if gone.is_empty():
		return ""
	var h := WeFront.fair_in_h(_valley())
	var at := float(m) / 60.0 + h
	var w: Dictionary = doc().get("when", {})
	var back := String(w.get("morning", "")) if h < 0.0 or at >= STALLS_TO_H else when_word(float(m), h)
	var out := word("stall_covered").format([" and ".join(PackedStringArray(gone)) + (" has" if gone.size() == 1 else " have"), back])
	return out + (word("stall_still").format([" and ".join(PackedStringArray(still.slice(0, 2)))]) if not still.is_empty() else "")


## A cloth over the counter of each stall nobody keeps while the weather is hard, or a plague keeps the keepers in.
func _cover_stalls() -> void:
	var r := director.residents if director != null else null
	var h := _minute() / 60.0
	var ill := ValleySickness.on(_valley())
	var want := (shelter == &"hard" or ill != null and ill.plague) and h >= STALLS_FROM_H and h < STALLS_TO_H and r != null and r.places != null
	if not want:
		if _covers != null and is_instance_valid(_covers):
			_covers.queue_free()
		_covers = null
		return
	var n := r.places.anchor_count("market", "stall_vendor")
	if _covers == null or not is_instance_valid(_covers):
		_covers = Node3D.new()
		_covers.name = "WeStallCovers"
		director.add_child(_covers)
		var mesh := cover_mesh()
		for i in n:
			var vendor := r.places.anchor("market", "stall_vendor", i)
			var front := r.places.anchor("market", "stall_front", i)
			var out := (front - vendor).normalized()
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.visibility_range_end = 90.0
			mi.position = r.places.ground(vendor + out * 0.75)
			mi.rotation.y = atan2(out.x, out.y)
			_covers.add_child(mi)
	for i in _covers.get_child_count():
		(_covers.get_child(i) as Node3D).visible = not r.keeps_slot("market", "stall_vendor", i)


## Stalls with a cloth over them now (tests).
func covered() -> int:
	return _covers.get_children().filter(func(c: Node) -> bool: return (c as Node3D).visible).size() if _covers != null and is_instance_valid(_covers) else 0


## The cloth: a canvas laid over goods and counter, hanging down before, tied at the corners. In the stall's own frame (its counter
## at the origin, the customer at +z), a sixteenth of a metre a voxel.
static func cover_mesh() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color("#8d8468")
	cloth.roughness = 1.0
	var cord := StandardMaterial3D.new()
	cord.albedo_color = Color("#4c3f2c")
	cord.roughness = 1.0
	var sheet: Array = [[Vector3(0, 21.5, -0.5), Vector3(56, 1, 12)], [Vector3(0, 16, 6), Vector3(56, 11, 1)], [Vector3(0, 17, -7), Vector3(56, 9, 1)],
		[Vector3(-28.5, 16.5, -0.5), Vector3(1, 10, 12)], [Vector3(28.5, 16.5, -0.5), Vector3(1, 10, 12)],
		[Vector3(-14, 22.5, -1), Vector3(11, 1, 8)], [Vector3(9, 22.5, 0), Vector3(13, 1, 7)]]
	var ties: Array = [[Vector3(-20, 16.5, 6.8), Vector3(0.6, 12, 0.6)], [Vector3(20, 16.5, 6.8), Vector3(0.6, 12, 0.6)], [Vector3(0, 11.5, 6.8), Vector3(57, 0.6, 0.6)]]
	for part: Array in [[cloth, sheet], [cord, ties]]:
		var st := SurfaceTool.new()
		for b: Array in part[1]:
			var box := BoxMesh.new()
			box.size = (b[1] as Vector3) / 16.0
			st.append_from(box, 0, Transform3D(Basis.IDENTITY, (b[0] as Vector3) / 16.0))
		st.set_material(part[0] as Material)
		st.commit(mesh)
	return mesh
