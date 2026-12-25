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
const RUMOUR_LINES := 2

var host: Node = null
## settlement record id -> {store, dialogue, player, lines: Array[String], said: {index: true}}
var books: Dictionary = {}
var heard: Dictionary = {}         # rows of SettlementVoice he has heard in any town since this journey was opened
var _cur := ""
var _last_choice := ""
## A crowd handed in directly (tests); else the host's AiDirector's.
var crowd_override: SettlementCrowd = null


## Talk to the resident in front (tools; the interact key reaches them through LivingValley's pick, kind "settlement_talk"):
## false at once when no settlement is alive.
static func interact(valley: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = interact_q129(valley)
	ValleyLife.QE("settlement_talk.interact", _qt)
	return _qr


static func interact_q129(valley: Node) -> bool:
	var sc := crowd_of(valley)
	if sc == null or sc.drawn_agents().is_empty():
		return false
	return of(valley).interact_from_player()


static func crowd_of(valley: Node) -> SettlementCrowd:
	var _qt := ValleyLife.QB()
	var _qr: SettlementCrowd = crowd_of_q129(valley)
	ValleyLife.QE("settlement_talk.crowd_of", _qt)
	return _qr


static func crowd_of_q129(valley: Node) -> SettlementCrowd:
	if valley == null or not is_instance_valid(valley):
		return null
	var ai: Variant = valley.get(&"ai_director")
	if not (ai is Object and is_instance_valid(ai)):
		return null
	return (ai as Object).get(&"settlements") as SettlementCrowd


static func of(valley: Node) -> SettlementTalk:
	var _qt := ValleyLife.QB()
	var _qr: SettlementTalk = of_q129(valley)
	ValleyLife.QE("settlement_talk.of", _qt)
	return _qr


static func of_q129(valley: Node) -> SettlementTalk:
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
	var _qt := ValleyLife.QB()
	var _qr: SettlementCrowd = crowd_q129()
	ValleyLife.QE("settlement_talk.crowd", _qt)
	return _qr


func crowd_q129() -> SettlementCrowd:
	if crowd_override != null and is_instance_valid(crowd_override):
		return crowd_override
	return crowd_of(host)


# ------------------------------------------------------------------ the settlement's people

## The PersonStore and talk of a live settlement, built on first talk there.
func book(tw: SettlementCrowd.Town) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = book_q129(tw)
	ValleyLife.QE("settlement_talk.book", _qt)
	return _qr


func book_q129(tw: SettlementCrowd.Town) -> Dictionary:
	var sid := String(tw.rec["id"])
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
	var pid := int(st.call(&"player_join", player_slot, "the wayfarer", {"location": st.get(&"venue")}))
	st.call(&"advance_ticks", 0)
	var all_recs: Array = []
	for t2: SettlementCrowd.Town in sc.towns:
		all_recs.append(t2.rec)
	var b := {"store": st, "dialogue": svc, "player": pid, "lines": SettlementPeople.talk(tw.rec, all_recs, sc.seed_val), "said": {}}
	books[sid] = b
	return b


func _book() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _book_q129()
	ValleyLife.QE("settlement_talk._book", _qt)
	return _qr


func _book_q129() -> Dictionary:
	var sc := crowd()
	if sc == null or _cur == "":
		return {}
	for tw: SettlementCrowd.Town in sc.towns:
		if String(tw.rec["id"]) == _cur:
			return book(tw) if (tw.live or books.has(_cur)) else {}
	return {}


func _store() -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _store_q129()
	ValleyLife.QE("settlement_talk._store", _qt)
	return _qr


func _store_q129() -> Object:
	return _book().get("store", null) as Object


func _service() -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _service_q129()
	ValleyLife.QE("settlement_talk._service", _qt)
	return _qr


func _service_q129() -> Object:
	var svc := _book().get("dialogue", null) as Object
	var we := WeWeatherLife.on(host)
	if svc != null and we != null:
		(svc.get(&"overrides") as Dictionary)["weather"] = we.talk_weather()     # small talk is about this sky (cloud WE)
	return svc


func _player_person() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _player_person_q129()
	ValleyLife.QE("settlement_talk._player_person", _qt)
	return _qr


func _player_person_q129() -> int:
	return int(_book().get("player", 0))


## Drawn residents of the live settlements (indoor ones are not there to talk to).
func _candidates() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _candidates_q129()
	ValleyLife.QE("settlement_talk._candidates", _qt)
	return _qr


func _candidates_q129() -> Array:
	var out: Array = []
	var sc := crowd()
	if sc == null:
		return out
	for a: SettlementCrowd.Agent in sc.drawn_agents():
		out.append({"key": a.key, "name": a.name, "pos": a.pos, "role": String(a.r.get("role", "")), "age": a.age})
	return out


func _person_for(cand: Dictionary) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _person_for_q129(cand)
	ValleyLife.QE("settlement_talk._person_for", _qt)
	return _qr


func _person_for_q129(cand: Dictionary) -> int:
	var sc := crowd()
	var tw := sc.town_of(String(cand.key)) if sc != null else null
	if tw == null:
		return 0
	_cur = String(tw.rec["id"])
	var st := _store()
	return int(st.call(&"person_by_key", StringName(String(cand.key)))) if st != null else 0


## Opens a talk with a drawn resident by key (tests, captures): the same path as the interact key.
func talk_to_key(key: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = talk_to_key_q129(key)
	ValleyLife.QE("settlement_talk.talk_to_key", _qt)
	return _qr


func talk_to_key_q129(key: String) -> Dictionary:
	var id := _person_for({"key": key})
	if id == 0:
		return {}
	talking_key = key
	return talk_to(id)


func choose(choice: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = choose_q129(choice)
	ValleyLife.QE("settlement_talk.choose", _qt)
	return _qr


func choose_q129(choice: String) -> Dictionary:
	_last_choice = choice
	var out := super.choose(choice)
	_last_choice = ""
	return out


## The settlement's own lines on top of the service's: one as the talk opens, RUMOUR_LINES under "Rumours?".
func _decorate(resp_in: Dictionary, opening: bool) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _decorate_q129(resp_in, opening)
	ValleyLife.QE("settlement_talk._decorate", _qt)
	return _qr


func _decorate_q129(resp_in: Dictionary, opening: bool) -> Dictionary:
	var resp := ValleyCarters.far_decorate(host, player_slot, _here_sid(), resp_in)   # cloud MQ: grain he has brought them
	var npc := int(resp.get("npc", 0))
	var b := _book()
	if npc == 0 or b.is_empty() or bool(resp.get("closed", false)):
		return resp
	resp = ValleyHamlets.decorate(host, player_slot, _cur, talking_key, resp, opening)   # cloud MQ: what is going on here
	resp = WeWeatherLife.talk_row(host, resp)          # cloud WE: they can be asked what the weather will do
	var want := 1 if opening else (RUMOUR_LINES if _last_choice == "topic:rumours" else 0)
	var pool: Array = b["lines"]
	if want == 0 or pool.is_empty():
		return resp
	var said: Dictionary = b["said"]
	var lines: Array = resp.get("lines", [])
	var guest := TownCity.guest_line(host, crowd(), crowd().agent(talking_key)) if opening and crowd() != null else ""      # lane N: in from a village for the market
	if guest != "":
		lines.append({"who": npc, "text": guest, "kind": "place", "place": _cur})
		resp["lines"] = lines
		return resp
	var ag := crowd().agent(talking_key) if crowd() != null else null
	var child := ag != null and ag.age == "child"
	if opening and ag != null:
		lines = _greeting(npc, ag, b, lines)
		resp["lines"] = lines
	if opening and child:                 # prices, harvests and proclamations are their elders' talk
		lines = lines.filter(func(l: Dictionary) -> bool: return String(l.get("kind", "")) != "town")
		resp["lines"] = lines
	elif opening:
		lines.append_array(_trouble(npc))
		lines.append_array(_news(npc, b))
	if opening:
		var ll := ValleyLawLife.of(host) if host is LivingValley else null
		var saw := ll.towns_of(host).what_saw(talking_key) if ll != null else ""      # cloud X roles: he says what he saw you do
		if saw != "":
			lines.append({"who": npc, "text": saw, "kind": "witness", "place": _cur, "feel": "stern"})
	if opening and ag != null:
		var own := _voice(ag, b)
		if own != "":
			lines.append({"who": npc, "text": own, "kind": "place", "place": _cur})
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


## What this one says of their own accord (SettlementVoice): their house, calling and age, the town's matter, a place to go to.
## What was said is kept for the day, in the town's book. "" where the theme has no voices.
func _voice(a: SettlementCrowd.Agent, b: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _voice_q129(a, b)
	ValleyLife.QE("settlement_talk._voice", _qt)
	return _qr


func _voice_q129(a: SettlementCrowd.Agent, b: Dictionary) -> String:
	var v := _today(a, b)
	return String(SettlementVoice.pick(v["facts"], a.r, _now(), int(v["day"]), v["said"], crowd().seed_val, heard).get("text", ""))


func _now() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _now_q129()
	ValleyLife.QE("settlement_talk._now", _qt)
	return _qr


func _now_q129() -> Dictionary:
	var sc := crowd()
	return {"hour": sc.clock.minute_f() / 60.0 if sc.clock != null else 12.0, "wet": sc.sky_asks != &""}


func _tick() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _tick_q129()
	ValleyLife.QE("settlement_talk._tick", _qt)
	return _qr


func _tick_q129() -> int:
	return TownMemory.tick_of(host.get(&"session") as Object) if host != null and is_instance_valid(host) and host.get(&"session") is Object else 0


## What the place has to talk of today and what of it has been said: {day, said, facts}.
func _today(a: SettlementCrowd.Agent, b: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _today_q129(a, b)
	ValleyLife.QE("settlement_talk._today", _qt)
	return _qr


func _today_q129(a: SettlementCrowd.Agent, b: Dictionary) -> Dictionary:
	var sc := crowd()
	var sess: Variant = host.get(&"session") if host != null and is_instance_valid(host) else null
	var ch: Variant = (sess as Object).get(&"chronicle") if sess is Object else null
	@warning_ignore("integer_division")
	var day := _tick() / 1440
	if int((b.get("voice", {}) as Dictionary).get("day", -1)) != day:
		var recs: Array = []
		for t: SettlementCrowd.Town in sc.towns:
			recs.append(t.rec)
		var key := "s%d" % int(a.town.rec.get("settlement_id", 0))
		var life := ValleyLife.of(host) if host is LivingValley else null
		var tl := life.provider("townlife") as TownLife if life != null else null
		var shops: Array = tl.businesses(host).filter(func(q: Dictionary) -> bool: return String(q["sid"]) == key) if tl != null else []
		var vp := life.provider("places") as ValleyPlaces if life != null else null
		b["voice"] = {"day": day, "said": SettlementVoice.next_day((b.get("voice", {}) as Dictionary).get("said", {})), "facts": SettlementVoice.town_facts(a.town.rec, a.town.cast, recs, shops,
			vp.titled(vp.country_list) if vp != null else [], tl.crises_at(host, key) if tl != null else [],
			SettlementVoice.past_of(ch as Object if ch is Object else null, int(a.town.rec.get("settlement_id", 0))))}
	return b["voice"]


## The first word: what this one remembers of him (TownMemory), else the usual greeting, or another where the place has heard that one today.
func _greeting(npc: int, a: SettlementCrowd.Agent, b: Dictionary, lines: Array) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _greeting_q129(npc, a, b, lines)
	ValleyLife.QE("settlement_talk._greeting", _qt)
	return _qr


func _greeting_q129(npc: int, a: SettlementCrowd.Agent, b: Dictionary, lines: Array) -> Array:
	var sess: Variant = host.get(&"session") if host != null and is_instance_valid(host) else null
	var sid := int(a.town.rec.get("settlement_id", 0))
	var v := _today(a, b)
	var said: Dictionary = v["said"]
	var day := int(v["day"])
	var out := lines.duplicate()
	var greeted := not out.is_empty() and String((out[0] as Dictionary).get("kind", "")) == "greet"
	var mem := TownMemory.of(sess as Object) if sess is Object else null
	for row: Dictionary in (mem.to_tell(player_slot, sid, a.name, _tick()) if mem != null else []):
		var text := SettlementVoice.recall(v["facts"], a.r, row, day, said, crowd().seed_val)
		if text != "":
			mem.tell(player_slot, sid, a.name, row, _tick())
			if greeted:
				out.pop_front()
			out.push_front({"who": npc, "text": text, "kind": "remember", "place": _cur, "feel": "stern" if String(row["kind"]) == "caught" else "pleased"})
			greeted = false
			break
	if greeted:
		var usual := String((out[0] as Dictionary)["text"])
		if said.has("t:" + usual):
			var other := SettlementVoice.greet(v["facts"], a.r, _now(), day, said, crowd().seed_val)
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
	var _qt := ValleyLife.QB()
	var _qr: int = _here_sid_q129()
	ValleyLife.QE("settlement_talk._here_sid", _qt)
	return _qr


func _here_sid_q129() -> int:
	var sc := crowd()
	if sc != null:
		for t: SettlementCrowd.Town in sc.towns:
			if String(t.rec["id"]) == _cur:
				return int(t.rec.get("settlement_id", 0))
	return 0


## Cloud Y (G128): what is wrong in the town he has just come into, from the first person he talks to there.
func _trouble(npc: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _trouble_q129(npc)
	ValleyLife.QE("settlement_talk._trouble", _qt)
	return _qr


func _trouble_q129(npc: int) -> Array:
	var out: Array = []
	var sc := crowd()
	for t: SettlementCrowd.Town in (sc.towns if sc != null else []):
		if String(t.rec["id"]) == _cur:
			for line: String in PlaceTroubles.talk_lines(host, player_slot, int(t.rec.get("settlement_id", 0))):
				out.append({"who": npc, "text": line, "kind": "news", "place": _cur, "feel": "sad"})
	return out


func _scene_choice(choice: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _scene_choice_q129(choice)
	ValleyLife.QE("settlement_talk._scene_choice", _qt)
	return _qr


func _scene_choice_q129(choice: String) -> Dictionary:
	if choice == WeWeatherLife.ASK_ID:
		var a := crowd().agent(talking_key) if crowd() != null else null
		return WeWeatherLife.talk_choice(self, host, a != null and a.age == WeWeatherLife.ELDER)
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
	var _qt := ValleyLife.QB()
	var _qr: Array = _news_q129(npc, b)
	ValleyLife.QE("settlement_talk._news", _qt)
	return _qr


func _news_q129(npc: int, b: Dictionary) -> Array:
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
	if not b.has("news_said"):
		b["news_said"] = {}
	DelveLive.seed_rumours(sess as Object, player_slot, int(tw.rec.get("settlement_id", 0)))   # cloud DB: how dangerous its dungeon is
	for line: String in SettlementReasons.news_for(sess as Object, player_slot, int(tw.rec.get("settlement_id", 0))):
		if not (b["news_said"] as Dictionary).has(line):
			(b["news_said"] as Dictionary)[line] = true
			out.append({"who": npc, "text": line, "kind": "news", "place": _cur, "feel": "pleased"})
			break
	return out


func _modal_changed(_open: bool) -> void:
	var _qt := ValleyLife.QB()
	_modal_changed_q129(_open)
	ValleyLife.QE("settlement_talk._modal_changed", _qt)


func _modal_changed_q129(_open: bool) -> void:
	if host != null and is_instance_valid(host) and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func interact_from_player() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = interact_from_player_q129()
	ValleyLife.QE("settlement_talk.interact_from_player", _qt)
	return _qr


func interact_from_player_q129() -> bool:
	var pa: Variant = host.get(&"player_actor") if host != null else null
	if pa == null or not is_instance_valid(pa):
		return false
	var p: Node3D = pa
	var yaw := float(p.get(&"face_yaw"))
	return try_interact(p.global_position, Vector3(sin(yaw), 0.0, cos(yaw)))


func host_node() -> Node:
	var _qt := ValleyLife.QB()
	var _qr: Node = host_node_q129()
	ValleyLife.QE("settlement_talk.host_node", _qt)
	return _qr


func host_node_q129() -> Node:
	return host


func _resident_key(npc: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _resident_key_q129(npc)
	ValleyLife.QE("settlement_talk._resident_key", _qt)
	return _qr


func _resident_key_q129(npc: int) -> String:
	var st := _store()
	if st == null:
		return ""
	return String((st.get(&"extra") as Dictionary).get(npc, {}).get("key", ""))


func _player_body() -> Node3D:
	var _qt := ValleyLife.QB()
	var _qr: Node3D = _player_body_q129()
	ValleyLife.QE("settlement_talk._player_body", _qt)
	return _qr


func _player_body_q129() -> Node3D:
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

func _sun() -> DirectionalLight3D:
	var _qt := ValleyLife.QB()
	var _qr: DirectionalLight3D = _sun_q129()
	ValleyLife.QE("settlement_talk._sun", _qt)
	return _qr


func _sun_q129() -> DirectionalLight3D:
	var air: Variant = host.get("atmosphere_rig") if host != null else null
	return air.get("sun_light") as DirectionalLight3D if air is Node else null


func _speaker() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _speaker_q129()
	ValleyLife.QE("settlement_talk._speaker", _qt)
	return _qr


func _speaker_q129() -> Dictionary:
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
		"turn": SettlementCrowd.HEAD_YAW_MAX, "others": others, "skip": [] as Array[RID]}


func _speaker_rig(npc: int) -> VoxelRig:
	var _qt := ValleyLife.QB()
	var _qr: VoxelRig = _speaker_rig_q129(npc)
	ValleyLife.QE("settlement_talk._speaker_rig", _qt)
	return _qr


func _speaker_rig_q129(npc: int) -> VoxelRig:
	var sc := crowd()
	var a := sc.agent(_resident_key(npc)) if sc != null else null
	return a.rig as VoxelRig if a != null and a.rig != null and is_instance_valid(a.rig) else null


func _speaker_looks(yaw: float) -> void:
	var _qt := ValleyLife.QB()
	_speaker_looks_q129(yaw)
	ValleyLife.QE("settlement_talk._speaker_looks", _qt)


func _speaker_looks_q129(yaw: float) -> void:
	var sc := crowd()
	var a := sc.agent(talking_key) if (sc != null and talking_key != "") else null
	if a != null:
		a.talk_look = yaw


func _hold_begin() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _hold_begin_q129()
	ValleyLife.QE("settlement_talk._hold_begin", _qt)
	return _qr


func _hold_begin_q129() -> bool:
	var sc := crowd()
	return sc != null and sc.hold(held_key, true)


func _hold_tick(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_hold_tick_q129(dt)
	ValleyLife.QE("settlement_talk._hold_tick", _qt)


func _hold_tick_q129(dt: float) -> void:
	var sc := crowd()
	var a := sc.agent(held_key) if sc != null else null
	var p := _player_body()
	if a == null or p == null:
		return
	var want := ResidentTalk.yaw_toward(a.pos, p.global_position)
	a.yaw = wrapf(ValleyResidents._turn(a.yaw, want, FACE_TURN_RAD_S * dt), -PI, PI)


func _hold_end() -> void:
	var _qt := ValleyLife.QB()
	_hold_end_q129()
	ValleyLife.QE("settlement_talk._hold_end", _qt)


func _hold_end_q129() -> void:
	var sc := crowd()
	if sc != null and is_instance_valid(sc):
		sc.hold(held_key, false)
