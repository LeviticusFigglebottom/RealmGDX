class_name SettlementTalk
extends ResidentTalk
## Talk with the people of an outlying settlement (docs/slice/b1/SETTLEMENTS.md section 12). The interact key in front
## of a drawn SettlementCrowd resident opens the same S09 DialoguePanel as Belorgard and the hamlet, on a PersonStore
## of that settlement built the way the hamlet builds its own (HamletPeople.build over the cast's residents, a
## DialogueService on it). Cast names are kept (they come from the culture's name rules already), households are kin,
## a Chronicle notable keeps their Chronicle person id (`extra[id].chronicle_person`). On top of the service's lines the
## settlement's own talk (SettlementPeople.talk: the place, its trade, its nearest neighbours) is said: one line when a
## conversation opens, two more under "Rumours?".
##
## Region off there is no SettlementCrowd, and `interact(valley)` returns false before anything is made.
## One controller per local slot, a child of the valley: `SettlementTalk.of(valley)`.

const NODE_NAME := "SettlementTalk"
const SvcT := preload("res://dialogue/dialogue_service.gd")
const E := preload("res://people/people_enums.gd")
const PlayerWords := preload("res://ui/kit/player_words.gd")
const RUMOUR_LINES := 2
const WAYFARER := "the wayfarer"

var host: Node = null
## settlement record id -> {store, dialogue, player, lines: Array[String], said: {index: true}}
var books: Dictionary = {}
var heard: Dictionary = {}         # rows of SettlementVoice he has heard in any town since this journey was opened
var _cur := ""
var _loads := 0
static var planted := ""           # tests only: "stranger": nobody knows him, as it was; "deaf": the day's matters are those of its first talk
var _last_choice := ""
## A crowd handed in directly (tests); else the host's AiDirector's.
var crowd_override: SettlementCrowd = null


## Talk to the resident in front (tools; the interact key reaches them through LivingValley's pick, kind "settlement_talk"):
## false at once when no settlement is alive.
static func interact(valley: Node) -> bool:
	var sc := crowd_of(valley)
	if sc == null or sc.drawn_agents().is_empty():
		return false
	return of(valley).interact_from_player()


static func crowd_of(valley: Node) -> SettlementCrowd:
	if valley == null or not is_instance_valid(valley):
		return null
	var ai: Variant = valley.get(&"ai_director")
	if not (ai is Object and is_instance_valid(ai)):
		return null
	return (ai as Object).get(&"settlements") as SettlementCrowd


static func of(valley: Node) -> SettlementTalk:
	var n := valley.get_node_or_null(NODE_NAME)
	if n is SettlementTalk:
		return n as SettlementTalk
	var t := SettlementTalk.new()
	t.name = NODE_NAME
	t.host = valley
	valley.add_child(t)
	t.mount(int(valley.get(&"local_slot")), valley.get(&"input_binder") as InputBinder, valley.get(&"hud_orchestrator") as Node, "hearthfolk")
	return t


func crowd() -> SettlementCrowd:
	if crowd_override != null and is_instance_valid(crowd_override):
		return crowd_override
	return crowd_of(host)


# ------------------------------------------------------------------ the settlement's people

## The PersonStore and talk of a live settlement, built on first talk there.
func book(tw: SettlementCrowd.Town) -> Dictionary:
	var sid := String(tw.rec["id"])
	var sess: Variant = host.get(&"session") if host != null and is_instance_valid(host) else null
	var loads := TownMemory.of(sess as Object).loads if sess is Object else 0
	if loads != _loads:                    # F9 in the same valley: whom he spoke with, and what was said, in the time he left behind never was
		_loads = loads
		books.clear()
	if books.has(sid):
		return books[sid]
	var sc := crowd()
	var seed := sc.seed_val * 7919 + 0x5E77 + (RealmRng.hash_string(sid) & 0xFFFF)
	var hh_index := {}
	var residents: Array = []
	for r: Dictionary in tw.cast["residents"]:
		var hh := String(r["household"])
		if not hh_index.has(hh):
			hh_index[hh] = hh_index.size()
		# Every cast resident already has their name from the culture's rules: kept as written (is_notable).
		residents.append({"resident_id": String(r["id"]), "name": String(r["name"]), "sex": String(r.get("sex", "m")),
			"age_band": String(r.get("age_band", "adult")), "role": String(r.get("role", "commoner")),
			"household_id": int(hh_index[hh]), "is_notable": true})
	var place := String(tw.rec.get("name", ""))
	if place == "":
		place = String(SettlementPeople._data(SettlementPeople.TALK_REL).get("unnamed_place", "this place"))
	var site := {"wealth_tier": int(tw.rec.get("wealth", 1)), "biome": String(tw.rec.get("biome", "temperate_meadow"))}
	var st: Object = HamletPeople.build(seed, 0, residents, site, place, String(tw.rec.get("culture", "hearthfolk")))
	# Households are kin (HamletPeople bonds only the households of generated names), notables keep their Chronicle id.
	var kin := 0
	for bit: int in E.BOND_NAMES:
		if E.BOND_NAMES[bit] == &"kin":
			kin = bit
	var by_hh := {}
	for r: Dictionary in tw.cast["residents"]:
		var id := int(st.call(&"person_by_key", StringName(String(r["id"]))))
		if id == 0:
			continue
		if int(r.get("person", 0)) != 0:
			((st.get(&"extra") as Dictionary)[id] as Dictionary)["chronicle_person"] = int(r["person"])
		var hh := String(r["household"])
		if not by_hh.has(hh):
			by_hh[hh] = []
		(by_hh[hh] as Array).append(id)
	var hks := by_hh.keys()
	hks.sort()
	for hk: String in hks:
		for x: int in by_hh[hk]:
			for y: int in by_hh[hk]:
				if x != y:
					st.call(&"set_rel", x, y, 400, 80, kin)
	var svc: Object = SvcT.new(st)
	var pid := int(st.call(&"player_join", player_slot, WAYFARER, {"location": st.get(&"venue")}))
	st.call(&"advance_ticks", 0)
	var all_recs: Array = []
	for t2: SettlementCrowd.Town in sc.towns:
		all_recs.append(t2.rec)
	var b := {"store": st, "dialogue": svc, "player": pid, "lines": SettlementPeople.talk(tw.rec, all_recs, sc.seed_val) + ValleySchools.hamlet_lines(host, tw.rec), "said": {}}
	books[sid] = b
	return b


func _book() -> Dictionary:
	var sc := crowd()
	if sc == null or _cur == "":
		return {}
	for tw: SettlementCrowd.Town in sc.towns:
		if String(tw.rec["id"]) == _cur:
			return book(tw) if (tw.live or books.has(_cur)) else {}
	return {}


func _store() -> Object:
	return _book().get("store", null) as Object


func _place_id() -> String:
	return _cur


## The place's own talk has something he has not heard yet (the pool of _decorate).
func menu_ctx() -> Dictionary:
	var b := _book()
	return super.menu_ctx().merged({"more_news": (b.get("said", {}) as Dictionary).size() < (b.get("lines", []) as Array).size() or ValleyRumours.has_tale(self)})


func _asleep(key: String) -> bool:
	var a := crowd().agent(key) if crowd() != null else null
	return a != null and a.place_kind == "home" and a.phase == &"indoors" and TalkWords.is_late({"now": _journey_now()})


func _at_work(key: String) -> bool:
	var a := crowd().agent(key) if crowd() != null else null
	return a != null and (a.place_kind == "work" or (a.stall >= 0 and a.place_kind == "centre"))


func _place_rec() -> Dictionary:
	var sc := crowd()
	for t: SettlementCrowd.Town in (sc.towns if sc != null else []):
		if String(t.rec["id"]) == _cur:
			return t.rec
	return {}


func _service() -> Object:
	var svc := _book().get("dialogue", null) as Object
	var we := WeWeatherLife.on(host)
	if svc != null and we != null:
		(svc.get(&"overrides") as Dictionary)["weather"] = we.talk_weather()     # small talk is about this sky (cloud WE)
	return svc


func _player_person() -> int:
	return int(_book().get("player", 0))


## Drawn residents of the live settlements (indoor ones are not there to talk to).
func _candidates() -> Array:
	var out: Array = []
	var sc := crowd()
	if sc == null:
		return out
	for a: SettlementCrowd.Agent in sc.drawn_agents():
		out.append({"key": a.key, "name": a.name, "pos": a.pos, "role": String(a.r.get("role", "")), "age": a.age})
	return out


func _person_for(cand: Dictionary) -> int:
	var sc := crowd()
	var tw := sc.town_of(String(cand.key)) if sc != null else null
	if tw == null:
		return 0
	_cur = String(tw.rec["id"])
	var st := _store()
	var id := int(st.call(&"person_by_key", StringName(String(cand.key)))) if st != null else 0
	return id if id != 0 or st == null else _born_since(st, tw, String(cand.key))


## Lane N: a child of the player's (ValleyHousehold) came to the place after its people had been laid out: it is one of them from now on.
func _born_since(st: Object, tw: SettlementCrowd.Town, key: String) -> int:
	for r: Dictionary in tw.cast["residents"]:
		if String(r["id"]) == key and r.has("of_him"):
			var id := int(st.call(&"add_person", {"key": key, "name": String(r["name"]), "first": String(r["name"]).get_slice(" ", 0), "role": "role.laborer", "age_band": String(r["age_band"]),
				"sex": String(r["sex"]), "wealth": 0, "home": st.get(&"venue"), "location": st.get(&"venue")}))
			st.call(&"advance_ticks", 0)
			return id
	return 0


## Opens a talk with a drawn resident by key (tests, captures): the same path as the interact key.
func talk_to_key(key: String) -> Dictionary:
	var id := _person_for({"key": key})
	if id == 0:
		return {}
	talking_key = key
	return talk_to(id)


## Whoever has had to do with him (TownMemory: a round, a talk, a deed, a trade, before a load as well) does not greet a stranger, on the same
## day either: the people's own memory of whom they have spoken with is told of it before the first word is chosen (greet.again, no "new face").
func talk_to(npc: int) -> Dictionary:
	_acquaint(npc)
	return super.talk_to(npc)


func _acquaint(npc: int) -> void:
	var svc := _service()
	var st := _store()
	var sess: Variant = host.get(&"session") if host != null and is_instance_valid(host) else null
	var a := crowd().agent(talking_key if talking_key != "" else _resident_key(npc)) if crowd() != null and st != null else null
	if svc == null or a == null or not (sess is Object) or planted == "stranger":
		return
	if host is LivingValley and ValleyFamily.of(host).spouse_key(player_slot) == a.key:      # lane N: his wife, her husband
		st.call(&"set_rel", npc, _player_person(), 700, 200, E.B_SPOUSE)
	# By name only those who asked it over a drink, a lesson or a bed; to everybody else he is the wayfarer.
	var hero := PlayerWords.hero_name(player_slot).get_slice(" ", 0)
	var named := hero != "" and not PlayerWords.is_internal(hero) and TownMemory.of(sess as Object).has_name(player_slot, _here_sid(), a.name)
	(st.get(&"names") as Dictionary)[_player_person()].merge({"name": hero if named else WAYFARER, "first": hero if named else WAYFARER}, true)
	var mem: DialogueMemory = svc.call(&"memory", _player_person())
	var at := TownMemory.of(sess as Object).knows(player_slot, _here_sid(), a.name)
	if at < 0 or mem.last_talk.has(npc):
		return
	@warning_ignore("integer_division")
	var days := clampi(_tick() / 1440 - at / 1440, 0, 900)
	mem.mark_talk(npc, int(st.call(&"day_of", int(st.get(&"tick")))) - days)


func choose(choice: String) -> Dictionary:
	_last_choice = choice
	var out := super.choose(choice)
	_last_choice = ""
	return out


## The settlement's own lines on top of the service's: one as the talk opens, RUMOUR_LINES under "Rumours?", fewer by each tale of a
## place that stands there already (ValleyRumours): three pieces to an answer, not four.
func _decorate(resp_in: Dictionary, opening: bool) -> Dictionary:
	var resp := ValleyCarters.far_decorate(host, player_slot, _here_sid(), resp_in)   # cloud MQ: grain he has brought them
	var npc := int(resp.get("npc", 0))
	var b := _book()
	if npc == 0 or b.is_empty() or bool(resp.get("closed", false)):
		return resp
	var held: Dictionary = b.get_or_add("held", {})
	if opening and held.has(npc):                      # what a matter kept back the last time they spoke
		resp["lines"] = (resp.get("lines", []) as Array) + (held[npc] as Array)
		held.erase(npc)
	var opened: Array = (resp.get("lines", []) as Array).duplicate()
	var before := opened.size()
	resp = ValleyHamlets.decorate(host, player_slot, _cur, talking_key, resp, opening)   # cloud MQ: what is going on here
	resp = WeWeatherLife.talk_row(host, resp)          # cloud WE: they can be asked what the weather will do
	resp = ValleySchools.decorate(self, resp)          # cloud SK: whoever teaches can be asked to
	resp = ValleyRumours.talk_decorate(self, resp, npc)      # cloud U: who keeps an inn or trades sells a map of the roads that meet here
	if host is LivingValley:                           # lane N: "Court ...", from the second talk on; "Our family"
		resp = ValleyFamily.of(host).decorate_country(self, resp, not bool(_service().call(&"is_first_meeting", _player_person(), npc)), opening)
	if opening and bool(resp.get("grave", false)):     # (the matter's own book says so, and has seen to the greeting: ValleyHamlets.decorate)
		b["said"]["grave:" + talking_key] = TownLife.today(host)
		_keep_back(held, npc, opened, resp["lines"])
		_note_met()
		return resp
	if opening:
		if ValleyHamlets.grave_for(host, talking_key):      # cloud MQ: the matter keeps the day through a save and a load, this book does not
			b["said"]["grave:" + talking_key] = TownLife.today(host)
		var alone := grave_only(resp.get("lines", []), before, b["said"], talking_key, TownLife.today(host))
		if not alone.is_empty():
			_keep_back(held, npc, opened, alone["lines"])
			resp["lines"] = alone["lines"]
			resp["grave"] = true                       # (nothing after this adds a word either: ResidentTalk._show)
			_note_met()
			return resp
	var had := (resp.get("lines", []) as Array).size()
	var who := crowd().agent(talking_key) if crowd() != null else null
	if who != null and who.age != "child" and host is LivingValley:      # cloud PR: somebody of a risen town is called before the bench
		resp = TownTrial.talk(host, resp, talking_key, who.name, _here_sid(), who.town.rec["pos"], opening)
		if (resp.get("lines", []) as Array).size() > had:
			_note_met()
			return resp
	resp = TownSavedFor.ask_row(host, resp, talking_key)      # cloud W: who owns a thing worth having is asked where one gets it
	if opening:
		resp = ValleyRumours.was_there(self, resp, npc)      # cloud U: who told him of a place hears from him how it was
	var want := 1 if opening else (maxi(0, RUMOUR_LINES - (resp.get("lines", []) as Array).filter(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == "rumour").size()) if _last_choice == "topic:rumours" else 0)
	var pool: Array = b["lines"]
	if want == 0 or pool.is_empty():
		return resp
	var said: Dictionary = b["said"]
	var lines: Array = resp.get("lines", [])
	var guest := TownCity.guest_line(host, crowd(), crowd().agent(talking_key)) if opening and crowd() != null else ""      # lane N: in from a village for the market
	if guest != "" and _what_saw() == "":      # cloud X: who came in for the market and saw him steal has more to say than where he is from
		lines.append({"who": npc, "text": guest, "kind": "place", "place": _cur})
		resp["lines"] = lines
		return resp
	var ag := crowd().agent(talking_key) if crowd() != null else null
	var child := ag != null and ag.age == "child"
	var risen := TownRiot.talk_line(host, ag) if opening else ""      # cloud PR: a hungry town stands before its granary, here or near by
	if risen != "":
		lines.append({"who": npc, "text": risen, "kind": "place", "place": _cur, "fresh": true})
		resp["lines"] = lines
		return resp
	if opening and ag != null:
		lines = _greeting(npc, ag, b, lines)
		resp["lines"] = lines
	if opening and ag != null and not child:
		resp = PlaceWord.say(host, resp, _here_sid(), true)      # cloud Y: what he did at a place near by is spoken of
		lines = resp.get("lines", lines)
	if opening and child:                 # prices, harvests and proclamations are their elders' talk
		lines = lines.filter(func(l: Dictionary) -> bool: return String(l.get("kind", "")) != "town")
		resp["lines"] = lines
	elif opening:
		lines.append_array(_trouble(npc))
		lines.append_array(_news(npc, b))
	if opening:
		var saw := _what_saw()      # cloud X roles: he says what he saw you do
		if saw != "":
			lines.append({"who": npc, "text": saw, "kind": "witness", "place": _cur, "feel": "stern"})
	if opening and ag != null:
		var own := TownSavedFor.speaks(host, talking_key)      # cloud W: once, in the place of their small word
		var book: Dictionary = _today(ag, b)["said"]
		var of_matter := int(book.get("matter", 0))
		if own == "":
			own = _voice(ag, b)
		if own != "":
			lines.append({"who": npc, "text": own, "kind": "place", "place": _cur, "fresh": int(book.get("matter", 0)) > of_matter, "voice": true, "kid": child})
			resp["lines"] = lines
			return resp
	var start := RealmRng.draw_int_range(crowd().seed_val, AiData.key_id(talking_key), RealmRng.STREAM_CNT_TEXT, said.size(), 0, 0, pool.size() - 1)
	for k in pool.size():
		if want <= 0:
			break
		var i := (start + k) % pool.size()
		if said.has(i) and said.size() < pool.size():
			continue
		said[i] = true
		lines.append({"who": npc, "text": String(pool[i]), "kind": "rumour" if not opening else "place", "place": _cur})
		want -= 1
	resp["lines"] = lines
	return resp


func _what_saw() -> String:
	var ll := ValleyLawLife.of(host) if host is LivingValley else null
	return ll.towns_of(host).what_saw(talking_key) if ll != null else ""


## What a matter has laid on somebody is said alone (QA AUDIT_11 row 1: a confession, and in the same breath the grain price and a new bell):
## no greeting before it, no news, trouble or gossip after it, and none for the rest of that day, when he is only greeted. `lines` with those the
## matter added from `before` on; `said` the day's book of the place. {} where no matter has spoken with him today: {lines}.
## The day after they have a word of their own again: what weighs on them is known, and they are not dumb for it.
static func grave_only(lines: Array, before: int, said: Dictionary, key: String, day := 0) -> Dictionary:
	var own := lines.slice(before).filter(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == "deed")
	if not own.is_empty():
		said["grave:" + key] = day
		return {"lines": own}
	if int(said.get("grave:" + key, -1)) == day:
		return {"lines": lines.filter(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == "greet").slice(0, 1)}
	return {}


## Of the lines `opened` a talk began with those which are told once only and were not said now (`say`): his own deed as they saw it, a ruler's
## fate. They wait for the first talk after the matter. What the speaker wants of him ("hook") is asked anew at every talk and needs no keeping.
static func told_once(opened: Array, say: Array) -> Array:
	return opened.filter(func(l: Dictionary) -> bool: return (String(l.get("kind", "")) == "deed" or l.has("fate")) and not say.has(l))


static func _keep_back(held: Dictionary, npc: int, opened: Array, say: Array) -> void:
	var later := told_once(opened, say)
	if not later.is_empty():
		held[npc] = later


## Whoever laid a matter on him has met him, though no greeting was said: tomorrow he is no stranger to them (`_greeting` notes the others).
func _note_met() -> void:
	var a := crowd().agent(talking_key) if crowd() != null else null
	var sess: Variant = host.get(&"session") if host != null and is_instance_valid(host) else null
	if a != null and sess is Object:
		TownMemory.note(sess as Object, player_slot, _here_sid(), a.name, "met")


## What this one says of their own accord (SettlementVoice): their house, calling and age, the town's matter, a place to go to.
## What was said is kept for the day, in the town's book. "" where the theme has no voices.
func _voice(a: SettlementCrowd.Agent, b: Dictionary) -> String:
	var v := _today(a, b)
	var p := SettlementVoice.pick(v["facts"], a.r, _now(), int(v["day"]), v["said"], crowd().seed_val, heard)
	return TalkWords.with_subject(p, a.age == "child", int(v["day"]) + AiData.key_id(a.name)) if not p.is_empty() else ""


func _now() -> Dictionary:
	var sc := crowd()
	return {"hour": sc.clock.minute_f() / 60.0 if sc.clock != null else 12.0, "wet": sc.sky_asks != &""}


func _tick() -> int:
	return TownMemory.tick_of(host.get(&"session") as Object) if host != null and is_instance_valid(host) and host.get(&"session") is Object else 0


## What the place has to talk of today and what of it has been said: {day, said, facts}.
func _today(a: SettlementCrowd.Agent, b: Dictionary) -> Dictionary:
	var sc := crowd()
	var sess: Variant = host.get(&"session") if host != null and is_instance_valid(host) else null
	var ch: Variant = (sess as Object).get(&"chronicle") if sess is Object else null
	@warning_ignore("integer_division")
	var day := _tick() / 1440
	var sid_now := "s%d" % int(a.town.rec.get("settlement_id", 0))
	var life_now := ValleyLife.of(host) if host is LivingValley else null
	var tl_now := life_now.provider("townlife") as TownLife if life_now != null else null
	# What befalls the place is spoken of the same day, not from the next one on: the day's facts are read again when its troubles are others.
	# A fire of today or yesterday is a matter still when the last of it is out: whoever lives near has carried water.
	var troubles: Array = (tl_now.crises_at(host, sid_now) if tl_now != null else []).duplicate()
	var past := SettlementVoice.past_of(ch as Object if ch is Object else null, int(a.town.rec.get("settlement_id", 0)))
	if int(past.get("fire", SettlementVoice.FRESH_DAYS)) < SettlementVoice.FRESH_DAYS and not troubles.has("fire"):
		troubles.append("fire")
	var stamp := "%d|%s|%s" % [day, troubles, a.town.day.get("fire_at", "")]
	if planted == "deaf":
		stamp = str(day)
	if String((b.get("voice", {}) as Dictionary).get("stamp", "")) != stamp:
		var same := int((b.get("voice", {}) as Dictionary).get("day", -1)) == day
		var recs: Array = []
		for t: SettlementCrowd.Town in sc.towns:
			recs.append(t.rec)
		var key := "s%d" % int(a.town.rec.get("settlement_id", 0))
		var life := ValleyLife.of(host) if host is LivingValley else null
		var tl := life.provider("townlife") as TownLife if life != null else null
		var shops: Array = tl.businesses(host).filter(func(q: Dictionary) -> bool: return String(q["sid"]) == key) if tl != null else []
		var vp := life.provider("places") as ValleyPlaces if life != null else null
		var said_then: Dictionary = (b.get("voice", {}) as Dictionary).get("said", {})
		b["voice"] = {"day": day, "stamp": stamp, "said": said_then if same else SettlementVoice.next_day(said_then), "facts": SettlementVoice.town_facts(a.town.rec, a.town.cast, recs, shops,
			vp.titled(vp.country_list) if vp != null else [], troubles, past,
			TownPride.voices(tl.town_of(host, key), TownIdentity.neighbours(tl.town_of(host, key), tl.towns(host), 2)) if tl != null else [])}
		SettlementVoice.burnt(b["voice"]["facts"], a.town.cast, String(a.town.day.get("fire_at", "")))
		if same:
			b["voice"]["facts"]["fresh"] = true         # it has just come over them: every other one speaks of it, whatever was said before
			(b["voice"]["said"] as Dictionary)["matter"] = 0
			(b["voice"]["said"] as Dictionary)["asked"] = 0
	return b["voice"]


## The first word: what this one remembers of him (TownMemory), else the usual greeting, or another where the place has heard that one today.
func _greeting(npc: int, a: SettlementCrowd.Agent, b: Dictionary, lines: Array) -> Array:
	var sess: Variant = host.get(&"session") if host != null and is_instance_valid(host) else null
	var sid := int(a.town.rec.get("settlement_id", 0))
	var v := _today(a, b)
	var said: Dictionary = v["said"]
	var day := int(v["day"])
	var out := lines.duplicate()
	var greeted := not out.is_empty() and String((out[0] as Dictionary).get("kind", "")) == "greet"
	var mem := TownMemory.of(sess as Object) if sess is Object else null
	var you := PlayerWords.hero_name(player_slot).get_slice(" ", 0) if mem != null and mem.has_name(player_slot, sid, a.name) else ""
	if PlayerWords.is_internal(you):
		you = ""
	var known := mem != null and planted != "stranger" and mem.knows(player_slot, sid, a.name) >= 0
	for row: Dictionary in (mem.to_tell(player_slot, sid, a.name, _tick()) if mem != null else []):
		if planted == "stranger" and int(row["days"]) == 0:
			continue
		var text := SettlementVoice.recall(v["facts"], a.r, row, day, said, crowd().seed_val, you)
		if text != "":
			mem.tell(player_slot, sid, a.name, row, _tick())
			if greeted:
				out.pop_front()
			out.push_front({"who": npc, "text": text, "kind": "remember", "place": _cur, "feel": {"caught": "stern", "robbed": "stern", "loss": "weary", "afar": "curious", "afar_blood": "stern", "blood": "stern", "slain": "weary", "beast": "weary", "afar_beast": "curious"}.get(String(row["kind"]), "pleased")})
			greeted = false
			break
	if greeted:
		var usual := String((out[0] as Dictionary)["text"])
		if said.has("t:" + usual):
			var other := SettlementVoice.greet(v["facts"], a.r, _now(), day, said, crowd().seed_val, known)
			if other != "":
				out[0] = (out[0] as Dictionary).merged({"text": other}, true)
			else:
				out.pop_front()             # they come to the point
		said["t:" + usual] = true
	if mem != null:
		TownMemory.note(sess as Object, player_slot, sid, a.name, "met")
	return out


## The Chronicle's id of the settlement whose people he talks with (0: none).
func _here_sid() -> int:
	var sc := crowd()
	if sc != null:
		for t: SettlementCrowd.Town in sc.towns:
			if String(t.rec["id"]) == _cur:
				return int(t.rec.get("settlement_id", 0))
	return 0


## Cloud Y (G128): what is wrong in the town he has just come into, from the first person he talks to there.
func _trouble(npc: int) -> Array:
	var out: Array = []
	var sc := crowd()
	for t: SettlementCrowd.Town in (sc.towns if sc != null else []):
		if String(t.rec["id"]) == _cur:
			for line: String in PlaceTroubles.talk_lines(host, player_slot, int(t.rec.get("settlement_id", 0))):
				out.append({"who": npc, "text": line, "kind": "news", "place": _cur, "feel": "sad", "fresh": true, "trouble": true})
	return out


func _scene_choice(choice: String) -> Dictionary:
	if choice == WeWeatherLife.ASK_ID:
		var a := crowd().agent(talking_key) if crowd() != null else null
		return WeWeatherLife.talk_choice(self, host, a != null and a.age == WeWeatherLife.ELDER)
	if choice == ValleySchools.ASK:                    # cloud SK
		return ValleySchools.talk_choice(self)
	if choice == "topic:rumours" or choice.begins_with("rumours:"):      # cloud U: a place near by, with its way and a mark on his map
		return ValleyRumours.talk_choice(self, choice)
	if choice.begins_with("family:"):                  # lane N
		return ValleyFamily.of(host).talk_choice(self, choice) if host is LivingValley else {}
	if choice.begins_with(TownTrial.PREFIX):         # cloud PR
		return TownTrial.say(host, talking, choice, last_response)
	if choice.begins_with(TownSavedFor.PREFIX):      # cloud W
		return last_response.duplicate(true).merged({"lines": TownSavedFor.told(host, talking_key).map(func(t: String) -> Dictionary: return {"who": talking, "text": t, "kind": "topic"})}, true)
	var hm := ValleyHamlets.answer(host, player_slot, _cur, talking_key, choice, last_response)   # cloud MQ
	if not hm.is_empty():
		return hm
	if choice != ValleyCarters.BROUGHT:
		return {}
	var said := ValleyCarters.far_give(host, player_slot, _here_sid())
	var out: Dictionary = last_response.duplicate(true)
	out["lines"] = [{"who": talking, "text": said, "kind": "deed", "feel": "pleased"}]
	out["menu"] = (out.get("menu", []) as Array).filter(func(r: Dictionary) -> bool: return String(r.get("id", "")) != ValleyCarters.BROUGHT)
	return out


## Section 14: the work done here is heard here. The first resident talked to after a quest, contract, caravan or deed
## of this settlement closed says it (SettlementReasons.news_for: the board's proclamations, the slot's rumours).
func _news(npc: int, b: Dictionary) -> Array:
	var out: Array = []
	var sess: Variant = host.get(&"session") if host != null and is_instance_valid(host) else null
	var sc := crowd()
	var tw: SettlementCrowd.Town = null
	if sc != null:
		for t: SettlementCrowd.Town in sc.towns:
			if String(t.rec["id"]) == _cur:
				tw = t
	if not (sess is Object) or tw == null:
		return out
	var eng := StoryEngine.of(sess as Object)                          # cloud PR: how his town's own matter ended, heard here once
	var here := int(tw.rec.get("settlement_id", 0))
	var far := eng.abroad_line(player_slot, str(here)) if eng != null and here != int((sess as Object).get(&"active_settlement_id")) else ""
	if far != "":
		out.append({"who": npc, "text": far, "kind": "news", "place": _cur, "feel": "pleased"})
		return out
	if not b.has("news_said"):
		b["news_said"] = {}
	DelveLive.seed_rumours(sess as Object, player_slot, int(tw.rec.get("settlement_id", 0)))   # cloud DB: how dangerous its dungeon is
	for line: String in SettlementReasons.news_for(sess as Object, player_slot, int(tw.rec.get("settlement_id", 0))):
		if not (b["news_said"] as Dictionary).has(line):
			(b["news_said"] as Dictionary)[line] = true
			out.append({"who": npc, "text": line, "kind": "news", "place": _cur, "feel": "pleased"})
			return out
	var laws := RealmLawBook.of(sess as Object)      # cloud X: one law a person, as it touches them, and each told once
	var say := laws.folk_say(int(tw.rec.get("settlement_id", 0)), talking_key) if laws != null else {}
	if not say.is_empty() and not (b["news_said"] as Dictionary).has(say["id"]):
		(b["news_said"] as Dictionary)[say["id"]] = true
		out.append({"who": npc, "text": String(say["text"]), "kind": "news", "place": _cur})
	return out


func _modal_changed(_open: bool) -> void:
	if host != null and is_instance_valid(host) and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func interact_from_player() -> bool:
	var pa: Variant = host.get(&"player_actor") if host != null else null
	if pa == null or not is_instance_valid(pa):
		return false
	var p: Node3D = pa
	var yaw := float(p.get(&"face_yaw"))
	return try_interact(p.global_position, Vector3(sin(yaw), 0.0, cos(yaw)))


func host_node() -> Node:
	return host


func _resident_key(npc: int) -> String:
	var st := _store()
	if st == null:
		return ""
	return String((st.get(&"extra") as Dictionary).get(npc, {}).get("key", ""))


func _player_body() -> Node3D:
	if host == null or not is_instance_valid(host):
		return null
	var w: Variant = host.get(&"world")
	if w != null and is_instance_valid(w):
		var ps: Variant = (w as Object).get(&"players")
		if ps is Array:
			for p_v: Variant in (ps as Array):
				if p_v is RigActor and is_instance_valid(p_v) and (p_v as RigActor).slot == player_slot:
					return p_v as Node3D
	var pa: Variant = host.get(&"player_actor")
	return pa as Node3D if (pa != null and is_instance_valid(pa)) else null


# ------------------------------------------------------------------ the portrait and talk-face

func _suns() -> Array:
	var air: Variant = host.get("atmosphere_rig") if host != null else null
	return [air.get("sun_light"), air.get("fill_light")] if air is Node else []


func _speaker() -> Dictionary:
	var sc := crowd()
	var me := _player_body()
	var a := sc.agent(talking_key) if sc != null else null
	if me == null or a == null or a.rig == null or not a.drawn or not a.rig.visible:
		return {}
	var others: Array = []
	for o: SettlementCrowd.Agent in sc.drawn_agents():
		if o.key != talking_key and o.rig != null and o.pos.distance_to(a.pos) < 5.0:
			others.append(TalkLens.face_of(o.rig))
	return {"face": TalkLens.face_of(a.rig), "yaw": ResidentTalk.yaw_toward(a.pos, me.global_position),
		"turn": SettlementCrowd.HEAD_YAW_MAX if sc.sits(a) else PI, "others": others, "skip": [] as Array[RID]}


func _speaker_rig(npc: int) -> VoxelRig:
	var sc := crowd()
	var a := sc.agent(_resident_key(npc)) if sc != null else null
	return a.rig as VoxelRig if a != null and a.rig != null and is_instance_valid(a.rig) else null


func _speaker_looks(yaw: float) -> void:
	var sc := crowd()
	var a := sc.agent(talking_key) if (sc != null and talking_key != "") else null
	if a != null:
		a.talk_look = yaw


func _head_of(key: String) -> Vector3:
	var a := crowd().agent(key) if crowd() != null else null
	return a.pos + Vector3.UP * 1.95 if a != null else Vector3.INF


func _hold_begin() -> bool:
	var sc := crowd()
	return sc != null and sc.hold(held_key, true)


func _hold_tick(dt: float) -> void:
	var sc := crowd()
	var a := sc.agent(held_key) if sc != null else null
	var p := _player_body()
	if a == null or p == null:
		return
	if _stood == Vector3.INF:
		_stood = a.pos
	elif Vector2(a.pos.x - _stood.x, a.pos.z - _stood.z).length() > AWAY_M:      # led off by others, who hold them now: not ours to let go
		held_key = ""
		called_away(talking_key, "other")
		return
	if sc.sits(a):
		return                       # the head comes round, the bench does not
	var want := _stand_yaw(a.pos, p.global_position)
	a.yaw = wrapf(ValleyResidents._turn(a.yaw, want, FACE_TURN_RAD_S * dt), -PI, PI)


func _hold_end() -> void:
	var sc := crowd()
	if sc != null and is_instance_valid(sc):
		sc.hold(held_key, false)
