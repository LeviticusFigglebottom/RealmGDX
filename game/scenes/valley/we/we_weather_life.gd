class_name WeWeatherLife
extends RefCounted
## Cloud WE, part SIGHT (docs/cloud/we/sight.md): what the weather does to eyes, people and beasts of the walked valley.
## AiDirector owns one and ticks it; it looks at the sky every READ_S and everybody asks it, so nothing asks per person
## or per frame. Every number is WeatherActs', every word data/themes/<theme>/realm/weather_words.json's.
##
##   SIGHT    eyes() / scent(): the share of their sight those who look at the player keep now (people; beasts by the
##            better of eyes and nose). A torch or lantern in his hand undoes the dark. Read by the witnesses
##            (ValleyDeedsPresenter.observers), the watch's pursuit, the crag's men, wolves, stags, lairs, herds, places.
##   PEOPLE   when the weather turns, ResidentScheduleTable.sky_turned moves people (town_acts "weather_wet" and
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


static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _doc.is_empty():
		var d: Variant = ThemeData.load_json(WORDS_REL)
		_doc = d as Dictionary if d is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd doc:57")
	return _doc


static func word(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((doc().get("words", {}) as Dictionary).get(key, ""))


## The one of `valley` (a LivingValley with its AiDirector up), or null.
static func on(valley: Object) -> WeWeatherLife:
	var zzt := Time.get_ticks_usec()
	var d: Variant = valley.get(&"ai_director") if valley != null and is_instance_valid(valley) else null
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd on:67")
	return (d as AiDirector).weather_life if d is AiDirector and is_instance_valid(d) else null


func bind(p_director: AiDirector) -> void:
	var zzt := Time.get_ticks_usec()
	director = p_director
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd bind:72")
	read(true)


func _valley() -> Node:
	var zzt := Time.get_ticks_usec()
	return director.valley if director != null and is_instance_valid(director) and director.valley != null and is_instance_valid(director.valley) else null


func _minute() -> float:
	var zzt := Time.get_ticks_usec()
	return director.clock.minute_f() if director != null and director.clock != null else 720.0


# ------------------------------------------------------------------ the look at the sky

func tick(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_t += dt
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd tick:87")
	_cover_t += dt
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd tick:88")
	_leapt = maxf(0.0, _leapt - dt)
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd tick:89")
	if _clock_leapt():
		_leapt = LEAP_S
		_t = READ_S                  # before the people are put where the new hour has them
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd tick:92")
	if _t < READ_S:
		return
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd tick:94")
	var step := _t
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd tick:95")
	_t = 0.0
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd tick:96")
	read()
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd tick:97")
	_tell_hidden()
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd tick:98")
	_call_out(step)
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd tick:99")
	if _cover_t >= COVER_S:
		_cover_t = 0.0
		_cover_stalls()


## Whether the clock went farther since the last frame than a frame can (its own flag stays up until the residents take it).
func _clock_leapt() -> bool:
	var zzt := Time.get_ticks_usec()
	if director == null or director.clock == null:
		return false
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _clock_leapt:108")
	var at := director.clock.day() * 1440.0 + director.clock.minute_f()
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _clock_leapt:109")
	var was := _clock_at
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _clock_leapt:110")
	_clock_at = at
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _clock_leapt:111")
	return is_finite(was) and absf(at - was) > 45.0


## Looks at the sky now. `first`: the town stands as this weather has it, nobody walks for it.
func read(first := false) -> void:
	var zzt := Time.get_ticks_usec()
	var v := _valley()
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd read:117")
	var m := _minute()
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd read:118")
	_lit = WeHandLight.burning(v) or ValleyStealth.stands_lit(v)      # cloud X: a fire or a lantern beside him shows him as well
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd read:119")
	_eyes = WeatherActs.sight(v, m, WeatherActs.PERSON, _lit)
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd read:120")
	_eyes_lit = WeatherActs.sight(v)
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd read:121")
	var slot: Variant = v.get(&"local_slot") if v != null else null      # (a probe's bare host has no slot, a director without a valley no host)
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd read:122")
	_scent = WeatherActs.beast_finds(v, m, _lit) * ValleyPlaces.felt(v, int(slot) if slot is int else 0, "calm")      # cloud Y: a blessing of the wild
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd read:123")
	_why = WeatherActs.sight_why(v, -1.0 if _lit else m)
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd read:124")
	_why_lit = WeatherActs.sight_why(v)
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd read:125")
	weather = WeatherActs.state(v)
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd read:126")
	foul_ahead = (WeatherActs.rules().get("shelter", {}) as Dictionary).has(String(WeatherActs.coming(v, SIGN_H).get("state", "")))
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd read:127")
	var r := director.residents if director != null else null
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd read:128")
	if r != null:
		r.gloomy = WeatherActs.gloom(v)
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd read:130")
	for y: YardAnimals in (director._yards() if director != null else []):
		y.sheltering = shelter != &""
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd read:132")
	var now := WeatherActs.shelter(v)
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd read:133")
	if director != null and director.settlements != null and is_instance_valid(director.settlements):
		director.settlements.sky(now, m, first or _leapt > 0.0)      # the people of the other settlements go by the same sky
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd read:135")
	if now == shelter and not first:
		return
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd read:137")
	var was := shelter
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd read:138")
	shelter = now
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd read:139")
	if director != null and director.table != null:
		director.table.sky_turned([] if now == &"" else ["weather_" + String(now)], int(m), first or _leapt > 0.0)
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd read:141")
	if first or director == null:
		return
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd read:143")
	if _leapt > 0.0:                         # it turned while he slept: they have long gone in or come out
		_calls.clear()
		if r != null and not director.clock.jumped():
			r.settle()
		return
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd read:148")
	_calls.clear()
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd read:149")
	if now == &"":
		_calls.append({"lines": doc().get("passed", []), "who": "any", "left": CALL_FOR_S * 2.0})
	elif was != &"hard":
		_calls.append({"lines": (doc().get("calls", {}) as Dictionary).get(String(now), []), "who": "mother", "left": CALL_FOR_S})
		if now == &"hard":
			_calls.append({"lines": doc().get("goods", []), "who": "keeper", "left": CALL_FOR_S})


## The share of their sight people keep when they look at the player now. `by_light`: what they look at is lit.
func eyes(by_light := false) -> float:
	var zzt := Time.get_ticks_usec()
	return _eyes_lit if by_light else _eyes


## How well a beast finds him now (the better of eyes and nose).
func scent() -> float:
	var zzt := Time.get_ticks_usec()
	return _scent


## What shortens sight most now, in a word ("fog", "dark"); "" when nothing does.
func air(by_light := false) -> String:
	var zzt := Time.get_ticks_usec()
	return String((doc().get("air", {}) as Dictionary).get(String(_why_lit if by_light else _why), ""))


# ------------------------------------------------------------------ what the player is told

func _toast(text: String) -> void:
	var zzt := Time.get_ticks_usec()
	said.append(text)
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _toast:176")
	if said.size() > 32:
		said.pop_front()
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _toast:178")
	var v := _valley()
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _toast:179")
	var hud: Variant = v.get(&"hud") if v != null else null
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _toast:180")
	if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)


## A foe near by would have noticed him on a clear day: told once a day for each cause and kind.
func _tell_hidden() -> void:
	var zzt := Time.get_ticks_usec()
	var ce := director.combat as ValleyCombatEncounters if director != null and is_instance_valid(director.combat) else null
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _tell_hidden:187")
	if ce == null or ce.weather_hid.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _tell_hidden:189")
	var key := "hid_beast" if String(ce.weather_hid["kind"]) == "wolf" else "hid_person"
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _tell_hidden:190")
	ce.weather_hid = {}
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _tell_hidden:191")
	var a := air()
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _tell_hidden:192")
	var id := "%s:%s" % [_why, key]
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _tell_hidden:193")
	if a == "" or int(_told.get(id, -1)) == director.clock.day():
		return
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _tell_hidden:195")
	_told[id] = director.clock.day()
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _tell_hidden:196")
	_toast(word(key).format([a]))


## After a deed: whom the weather or the dark kept from seeing it ("" when nobody).
func hid_line(ids: Array, store: Object, by_light := false) -> String:
	var zzt := Time.get_ticks_usec()
	var a := air(by_light)
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd hid_line:202")
	if ids.is_empty() or a == "" or store == null:
		return ""
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd hid_line:204")
	var names := String(store.call(&"first_name", int(ids[0])))
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd hid_line:205")
	if ids.size() == 2:
		names += " and " + String(store.call(&"first_name", int(ids[1])))
	elif ids.size() > 2:
		names += " and " + VoiceWords.count(ids.size() - 1, "other")
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd hid_line:209")
	return word("hid_from").format([a, names])


## Before a deed: added to its hint when the weather or the dark covers it, or the light in his hand gives him away.
static func cover_hint(valley: Object, by_light := false) -> String:
	var zzt := Time.get_ticks_usec()
	var we := on(valley)
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd cover_hint:215")
	if we == null:
		return ""
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd cover_hint:217")
	var c: Dictionary = doc().get("cover", {})
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd cover_hint:218")
	var why := we._why_lit if by_light else we._why
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd cover_hint:219")
	if why != &"":
		return String(c.get(String(why), ""))
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd cover_hint:221")
	return String(c.get("lit", "")) if we._lit and not by_light and WeatherActs.dark01(we._minute()) > 0.5 else ""


# ------------------------------------------------------------------ rough time, in words

static func when_word(minute: float, in_hours: float) -> String:
	var zzt := Time.get_ticks_usec()
	var w: Dictionary = doc().get("when", {})
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd when_word:228")
	var key := "soon"
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd when_word:229")
	if in_hours > 1.5:
		var h := fposmod(minute / 60.0 + in_hours, 24.0)
		key = "night" if h < 5.0 or h >= 21.0 else ("morning" if h < 10.0 else ("noon" if h < 13.0 else ("afternoon" if h < 17.0 else "evening")))
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd when_word:232")
	return String(w.get(key, key))


static func hours_word(in_hours: float) -> String:
	var zzt := Time.get_ticks_usec()
	var w: Dictionary = doc().get("hours", {})
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd hours_word:237")
	var names: Array = w.get("names", [])
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd hours_word:238")
	var n := roundi(in_hours)
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd hours_word:239")
	return String(w.get("one", "")) if in_hours <= 1.5 else String(w.get("some", "{0}")).format([String(names[n]) if n < names.size() else str(n)])


# ------------------------------------------------------------------ signs in passing

## What `a` remarks of the weather that is coming, in at most `room` characters ("" when there is nothing to say or it
## was said today). The old always, others one time in three.
func sign_line(key: String, room: int) -> String:
	var zzt := Time.get_ticks_usec()
	var ill := ValleySickness.cough_line(director, key, room)
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd sign_line:248")
	if ill != "":
		return ill
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd sign_line:250")
	var r := director.residents if director != null else null
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd sign_line:251")
	var a := r.agent(key) if r != null else null
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd sign_line:252")
	if a == null or director.gate == null or a.age == CHILD:
		return ""
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd sign_line:254")
	var c := WeatherActs.coming(_valley(), SIGN_H)
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd sign_line:255")
	var rows: Dictionary = (doc().get("signs", {}) as Dictionary).get(String(c.get("state", "")), {})
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd sign_line:256")
	if rows.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd sign_line:258")
	var old := a.age == ELDER
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd sign_line:259")
	if not old and RealmRng.draw_int_range(director.world_seed, a.eid, RealmRng.STREAM_CNT_TEXT, int(_minute()), int(a.t) & 0xFFFF, 0, 2) != 0:
		return ""
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd sign_line:261")
	var when := when_word(_minute(), float(c["in_hours"]))
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd sign_line:262")
	var pool: Array = []
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd sign_line:263")
	for l: Variant in ((rows.get("old", []) as Array) if old else []) + (rows.get("any", []) as Array):
		var t := String(l).replace("{when}", when)
		if t.length() <= room:
			pool.append(t)
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd sign_line:267")
	if pool.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd sign_line:269")
	return String(director.gate.line_memory().pick(director.gate.memory_slot, "ambient", pool, {"speaker": a.eid, "quiet_when_spent": true}).get("text", ""))


## The answer to "What will the weather do?": what truly comes, with the rough hour. `old`: with a knee of their own.
func answer(npc: int, old := false) -> String:
	var zzt := Time.get_ticks_usec()
	var v := _valley()
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd answer:275")
	var c := WeatherActs.coming(v, 12)
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd answer:276")
	var pick := npc + (director.clock.day() if director != null and director.clock != null else 0)
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd answer:277")
	var pool: Array = ((doc().get("holds", {}) as Dictionary).get(WeatherActs.state(v), []) if c.is_empty() \
		else (doc().get("answers", {}) as Dictionary).get(String(c["state"]), [])) as Array
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd answer:279")
	if pool.is_empty():
		return ""
	# What he has heard from somebody else today is not said again while there is another way to say it.
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd answer:282")
	var lm := LineMemory.of(v.get(&"session")) if v != null else null
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd answer:283")
	var t := String(lm.pick(int(v.get(&"local_slot")), "weather", pool, {"speaker": npc}).get("text", "")) if lm != null else ""
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd answer:284")
	if t == "":
		t = String(pool[posmod(pick, pool.size())])
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd answer:286")
	if not c.is_empty():
		t = t.replace("{when}", when_word(_minute(), float(c["in_hours"]))).replace("{hours}", hours_word(float(c["in_hours"])))
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd answer:288")
	if v != null and v.get(&"world") is ValleyWorld and (v.get(&"world") as ValleyWorld).region != null:
		t += String((doc().get("river", {}) as Dictionary).get(String(WeatherActs.river_state(v)), ""))
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd answer:290")
	var knee: Array = doc().get("knee", [])
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd answer:291")
	var ws := WeatherActs.sim_of(v)
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd answer:292")
	var dry: Array = doc().get("drought", [])
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd answer:293")
	if ws != null and ws.dry_spell and not dry.is_empty() and not (String(c.get("state", "")) in ["rain", "storm"]):
		return String(dry[posmod(pick, dry.size())]) + t
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd answer:295")
	return (String(knee[posmod(pick, knee.size())]) if old and not knee.is_empty() else "") + t


## `resp` with the row "What will the weather do?" beside small talk: Belorgard's talk and the other settlements' alike.
static func talk_row(host: Object, resp: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var menu: Array = (resp.get("menu", []) as Array).duplicate()
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd talk_row:301")
	var at := -1
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd talk_row:302")
	for i in menu.size():
		if String((menu[i] as Dictionary).get("id", "")) == "topic:smalltalk":
			at = i + 1
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd talk_row:305")
	if at < 0 or on(host) == null or WeatherActs.sim_of(host) == null:
		return resp
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd talk_row:307")
	menu.insert(at, {"id": ASK_ID, "label": String(doc().get("ask", ""))})
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd talk_row:308")
	resp["menu"] = menu
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd talk_row:309")
	return resp


## The one `talk` is with (ResidentTalk) says what truly comes; the talk goes on. `old`: with a knee of their own.
static func talk_choice(talk: ResidentTalk, host: Object, old: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var we := on(host)
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd talk_choice:315")
	var svc := talk._service()
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd talk_choice:316")
	if we == null or svc == null:
		return {}
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd talk_choice:318")
	var npc := talk.talking
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd talk_choice:319")
	var pid := talk._player_person()
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd talk_choice:320")
	var c: Dictionary = Ctx.build(talk._store(), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd talk_choice:321")
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd talk_choice:322")
	return {"npc": npc, "player": pid, "speaker": String(talk._store().call(&"display_name", npc)),
		"closed": false, "outcome": "", "lines": [{"who": npc, "text": we.answer(npc, old), "kind": "topic"}],
		"menu": svc.call(&"_menu", pid, npc, c, sess)}


## The weather as the dialogue's grammar names it (smalltalk.weather).
func talk_weather() -> String:
	var zzt := Time.get_ticks_usec()
	match WeatherActs.state(_valley()):
		"overcast": return "cloudy"
		"heatwave": return "heat"
		"blizzard": return "snow"
		"sandstorm": return "wind"
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd talk_weather:334")
	return WeatherActs.state(_valley())


# ------------------------------------------------------------------ the turn of the weather, called out

func _call_out(step: float) -> void:
	var zzt := Time.get_ticks_usec()
	if _calls.is_empty() or director.residents == null or director.gate == null:
		return
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _call_out:342")
	var l := director._listener()
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _call_out:343")
	if l.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _call_out:345")
	for c: Dictionary in _calls.duplicate():
		c["left"] = float(c["left"]) - step
		if float(c["left"]) <= 0.0 or _call(c, l):
			_calls.erase(c)


func _call(c: Dictionary, l: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var lines: Array = c["lines"]
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _call:353")
	var who := String(c["who"])
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _call:354")
	if lines.is_empty():
		return true
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _call:356")
	var best: ValleyResidents.Agent = null
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _call:357")
	var bd := director.gate.caption_radius_m
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _call:358")
	var child_out := false
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _call:359")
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
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _call:371")
	if best == null or (who == "mother" and not child_out):
		return false
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _call:373")
	var line := String(lines[posmod(best.eid + director.clock.day(), lines.size())])
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _call:374")
	return director.gate.say(best.speaker, line, {"speaker_pos": best.pos, "listener_pos": l["pos"], "listener_forward": l["fwd"],
		"priority": AmbientBarkGate.PRIORITY_BARK, "head_node": best.rig if best.drawn and best.rig != null else null,
		"head_height": best.rig.height if best.rig != null else 1.7})


# ------------------------------------------------------------------ the stalls

## A shut stall while its keeper is in out of the weather: who is gone, when he is back, and who still trades. "" when
## the weather has sent no keeper in.
func shut_stall_line() -> String:
	var zzt := Time.get_ticks_usec()
	if shelter != &"hard":
		return ValleySickness.shut_stall_line(director)
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd shut_stall_line:386")
	if director == null or director.table == null or director.residents == null:
		return ""
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd shut_stall_line:388")
	var gone: Array = []
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd shut_stall_line:389")
	var still: Array = []
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd shut_stall_line:390")
	var m := int(_minute())
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd shut_stall_line:391")
	for a: ValleyResidents.Agent in director.residents.agents:
		var plan := director.table.at_person(a.person, m, director.clock.is_market_day())
		if String(plan.get("source", "")) == "town:weather_hard" and String(plan.get("was", "")) == "stall_front":
			gone.append(a.speaker.get_slice(" ", 0))
		elif a.activity == "stall_front":
			still.append(a.speaker.get_slice(" ", 0))
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd shut_stall_line:397")
	if gone.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd shut_stall_line:399")
	var h := WeatherActs.fair_in_h(_valley())
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd shut_stall_line:400")
	var at := float(m) / 60.0 + h
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd shut_stall_line:401")
	var w: Dictionary = doc().get("when", {})
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd shut_stall_line:402")
	var back := String(w.get("morning", "")) if h < 0.0 or at >= STALLS_TO_H else when_word(float(m), h)
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd shut_stall_line:403")
	var out := word("stall_covered").format([" and ".join(PackedStringArray(gone)) + (" has" if gone.size() == 1 else " have"), back])
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd shut_stall_line:404")
	return out + (word("stall_still").format([" and ".join(PackedStringArray(still.slice(0, 2)))]) if not still.is_empty() else "")


## A cloth over the counter of each stall nobody keeps while the weather is hard, or a plague keeps the keepers in.
func _cover_stalls() -> void:
	var zzt := Time.get_ticks_usec()
	var r := director.residents if director != null else null
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _cover_stalls:410")
	var h := _minute() / 60.0
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _cover_stalls:411")
	var ill := ValleySickness.on(_valley())
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _cover_stalls:412")
	var want := (shelter == &"hard" or ill != null and ill.plague) and h >= STALLS_FROM_H and h < STALLS_TO_H and r != null and r.places != null
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _cover_stalls:413")
	if not want:
		if _covers != null and is_instance_valid(_covers):
			_covers.queue_free()
		_covers = null
		return
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _cover_stalls:418")
	var n := r.places.anchor_count("market", "stall_vendor")
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _cover_stalls:419")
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
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd _cover_stalls:434")
	for i in _covers.get_child_count():
		(_covers.get_child(i) as Node3D).visible = not r.keeps_slot("market", "stall_vendor", i)


## Stalls with a cloth over them now (tests).
func covered() -> int:
	var zzt := Time.get_ticks_usec()
	return _covers.get_children().filter(func(c: Node) -> bool: return (c as Node3D).visible).size() if _covers != null and is_instance_valid(_covers) else 0


## The cloth: a canvas laid over goods and counter, hanging down before, tied at the corners. In the stall's own frame (its counter
## at the origin, the customer at +z), a sixteenth of a metre a voxel.
static func cover_mesh() -> ArrayMesh:
	var zzt := Time.get_ticks_usec()
	var mesh := ArrayMesh.new()
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd cover_mesh:447")
	var cloth := StandardMaterial3D.new()
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd cover_mesh:448")
	cloth.albedo_color = Color("#8d8468")
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd cover_mesh:449")
	cloth.roughness = 1.0
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd cover_mesh:450")
	var cord := StandardMaterial3D.new()
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd cover_mesh:451")
	cord.albedo_color = Color("#4c3f2c")
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd cover_mesh:452")
	cord.roughness = 1.0
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd cover_mesh:453")
	var sheet: Array = [[Vector3(0, 21.5, -0.5), Vector3(56, 1, 12)], [Vector3(0, 16, 6), Vector3(56, 11, 1)], [Vector3(0, 17, -7), Vector3(56, 9, 1)],
		[Vector3(-28.5, 16.5, -0.5), Vector3(1, 10, 12)], [Vector3(28.5, 16.5, -0.5), Vector3(1, 10, 12)],
		[Vector3(-14, 22.5, -1), Vector3(11, 1, 8)], [Vector3(9, 22.5, 0), Vector3(13, 1, 7)]]
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd cover_mesh:456")
	var ties: Array = [[Vector3(-20, 16.5, 6.8), Vector3(0.6, 12, 0.6)], [Vector3(20, 16.5, 6.8), Vector3(0.6, 12, 0.6)], [Vector3(0, 11.5, 6.8), Vector3(57, 0.6, 0.6)]]
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd cover_mesh:457")
	for part: Array in [[cloth, sheet], [cord, ties]]:
		var st := SurfaceTool.new()
		for b: Array in part[1]:
			var box := BoxMesh.new()
			box.size = (b[1] as Vector3) / 16.0
			st.append_from(box, 0, Transform3D(Basis.IDENTITY, (b[0] as Vector3) / 16.0))
		st.set_material(part[0] as Material)
		st.commit(mesh)
	zzt = LoadTrace.zz(zzt, "we_weather_life.gd cover_mesh:465")
	return mesh
