class_name ValleyHuntingLaw
extends RefCounted
## The kept hunting in the walked valley (cloud WE, docs/cloud/we/poaching.md; ledger row A06): a ValleyLife provider. Some of the
## valley's hunting grounds (ValleyPlaces) are kept for somebody: a kill there without a licence is a Poach deed on the
## town's own law (ValleyDeeds.record, ValleyLaw: the watch, the bounty and the court are theirs) once somebody saw it or
## it is found out.
##   he can know     the post at the ground, the words on the key and on the hunt's card before the shot, the forester, the clerk
##   seen            by the forester on his round (morning and evening, a person who walks there and can be spoken to) or anybody
##                   near, as far as light and weather let anyone see (WeatherActs.sight)
##   found out       what is left of the deer is found on the forester's next round, unless rain or snow covers it; from
##                   then on a stall asks a seller of game for his licence (the row says so before he presses it)
##   ways            a licence (the clerk), a bribe before or after (the forester), the hooded man, or hunger: in a shortage
##                   the townsfolk look away, the stalls do not ask, and the court hears it as grounds
## State per slot: WildPlacesStore's slot (LAIR), key "hunting", whole numbers. Numbers data/ai/hunting_law.json; words the theme's.

const FILE := "hunting_law"
const WORDS := "realm/hunting.json"
const TICK_S := 0.5
const POST_PROP := "hunting_post"
const E := preload("res://people/people_enums.gd")

var _acc := 0.0
var _card: InteractionCardPresenter = null
var _kind := ""
var _dead: Dictionary = {}           # stag id -> true: this fall was looked at
var _carcass: Dictionary = {}        # {pos, until}: a deer the player shot, not dressed yet (seconds of play, not saved)
var _warned := false
var _bodies: StandIns = null
var _body_key := ""
var last_line := ""
var last_deed: Dictionary = {}       # tests
var hungry_force := -1               # tests: -1 the town's own state; 0 fed; 1 hungry


static func of(lv: Node) -> ValleyHuntingLaw:
	var _qt := ValleyLife.QB()
	var _qr: ValleyHuntingLaw = of_q77(lv)
	ValleyLife.QE("valley_hunting_law.of", _qt)
	return _qr


static func of_q77(lv: Node) -> ValleyHuntingLaw:
	var vl := ValleyLife.of(lv)
	return vl.provider("hunting") as ValleyHuntingLaw if vl != null else null


static func doc() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = doc_q77()
	ValleyLife.QE("valley_hunting_law.doc", _qt)
	return _qr


static func doc_q77() -> Dictionary:
	return AiData.load_doc(FILE)


static func num(key: String, fallback := 0) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = num_q77(key, fallback)
	ValleyLife.QE("valley_hunting_law.num", _qt)
	return _qr


static func num_q77(key: String, fallback := 0) -> int:
	return int(doc().get(key, fallback))


static func places(lv: Node) -> ValleyPlaces:
	var _qt := ValleyLife.QB()
	var _qr: ValleyPlaces = places_q77(lv)
	ValleyLife.QE("valley_hunting_law.places", _qt)
	return _qr


static func places_q77(lv: Node) -> ValleyPlaces:
	return ValleyLife.of(lv).provider("places") as ValleyPlaces


static func _slot(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_q77(lv)
	ValleyLife.QE("valley_hunting_law._slot", _qt)
	return _qr


static func _slot_q77(lv: Node) -> int:
	return int(lv.get(&"local_slot"))


static func _law(lv: Node) -> ValleyLaw:
	var _qt := ValleyLife.QB()
	var _qr: ValleyLaw = _law_q77(lv)
	ValleyLife.QE("valley_hunting_law._law", _qt)
	return _qr


static func _law_q77(lv: Node) -> ValleyLaw:
	return ValleyLaw.of(lv.get(&"session") as Object)


static func _deeds(lv: Node) -> ValleyDeeds:
	var _qt := ValleyLife.QB()
	var _qr: ValleyDeeds = _deeds_q77(lv)
	ValleyLife.QE("valley_hunting_law._deeds", _qt)
	return _qr


static func _deeds_q77(lv: Node) -> ValleyDeeds:
	var s: Object = lv.get(&"session")
	return s.get(&"deeds") as ValleyDeeds if s != null else null


## The slot's own page of it: {licence_until, bribed_until (days), ev, kill_tick, found, asked_until (day), hungry: {ev: 1}}.
func page(lv: Node, slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = page_q77(lv, slot)
	ValleyLife.QE("valley_hunting_law.page", _qt)
	return _qr


func page_q77(lv: Node, slot: int) -> Dictionary:
	var pl := places(lv)
	var st := pl.store(lv) if pl != null else null
	if st == null:
		return {}
	var s := st.slot(slot)
	if not (s.get("hunting") is Dictionary):
		s["hunting"] = {}
	return s["hunting"]


func _name_of(lv: Node, key: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _name_of_q77(lv, key)
	ValleyLife.QE("valley_hunting_law._name_of", _qt)
	return _qr


func _name_of_q77(lv: Node, key: String) -> String:
	var d := _deeds(lv)
	var id := d.person_by_key(key) if d != null else 0
	return String(d.store.display_name(id)) if id != 0 else ""


func word(lv: Node, key: String, more: Dictionary = {}) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = word_q77(lv, key, more)
	ValleyLife.QE("valley_hunting_law.word", _qt)
	return _qr


func word_q77(lv: Node, key: String, more: Dictionary = {}) -> String:
	var t := ThemeData.table(WORDS)
	var v := {"holder": _name_of(lv, String(doc().get("holder", ""))), "clerk": _name_of(lv, String(doc().get("clerk", ""))),
		"forester": String((t.get("forester", {}) as Dictionary).get("name", ""))}
	v.merge(more, true)
	return String((t.get("lines", {}) as Dictionary).get(key, "")).format(v)


static func _days_words(n: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _days_words_q77(n)
	ValleyLife.QE("valley_hunting_law._days_words", _qt)
	return _qr


static func _days_words_q77(n: int) -> String:
	return VoiceWords.count(n, "day", "days")


func _say(lv: Node, line: String) -> void:
	var _qt := ValleyLife.QB()
	_say_q77(lv, line)
	ValleyLife.QE("valley_hunting_law._say", _qt)


func _say_q77(lv: Node, line: String) -> void:
	if line == "":
		return
	last_line = line
	var hud: Variant = lv.get(&"hud")
	if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", line, 6.0)


# ------------------------------------------------------------------ the law of it

static func kept(ground: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = kept_q77(ground)
	ValleyLife.QE("valley_hunting_law.kept", _qt)
	return _qr


static func kept_q77(ground: String) -> bool:
	return (doc().get("grounds", {}) as Dictionary).has(ground)


## The kept ground `pos` lies on ("" none).
func ground_at(lv: Node, pos: Vector3) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = ground_at_q77(lv, pos)
	ValleyLife.QE("valley_hunting_law.ground_at", _qt)
	return _qr


func ground_at_q77(lv: Node, pos: Vector3) -> String:
	var pl := places(lv)
	for n: Dictionary in (pl.nest_list if pl != null else []):
		var id := String(n["id"])
		if kept(id) and _flat(n["pos"], pos) <= float((doc()["grounds"][id] as Dictionary).get("m", 60.0)):
			return id
	return ""


func _ground_pos(lv: Node, id: String) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _ground_pos_q77(lv, id)
	ValleyLife.QE("valley_hunting_law._ground_pos", _qt)
	return _qr


func _ground_pos_q77(lv: Node, id: String) -> Vector3:
	var pl := places(lv)
	for n: Dictionary in (pl.nest_list if pl != null else []):
		if String(n["id"]) == id:
			return n["pos"]
	return Vector3.INF


static func _flat(a: Vector3, b: Vector3) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _flat_q77(a, b)
	ValleyLife.QE("valley_hunting_law._flat", _qt)
	return _qr


static func _flat_q77(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func licence_days(lv: Node, slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = licence_days_q77(lv, slot)
	ValleyLife.QE("valley_hunting_law.licence_days", _qt)
	return _qr


func licence_days_q77(lv: Node, slot: int) -> int:
	var crown := RealmLawBook.of(lv.get(&"session"))          # the realm's own hunter's leave (cloud U laws) holds on kept ground too
	return maxi(crown.days_left(slot, "hunt_until") if crown != null else 0, int(page(lv, slot).get("licence_until", -1)) - ValleyPlaces.today(lv))


func bribed(lv: Node, slot: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = bribed_q77(lv, slot)
	ValleyLife.QE("valley_hunting_law.bribed", _qt)
	return _qr


func bribed_q77(lv: Node, slot: int) -> bool:
	return int(page(lv, slot).get("bribed_until", -1)) >= ValleyPlaces.today(lv)      # whole days: that day itself counts


## A shortage of bread in the town: the same one its people talk of (ValleyDeedConsequences.shortage).
func hungry(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = hungry_q77(lv)
	ValleyLife.QE("valley_hunting_law.hungry", _qt)
	return _qr


func hungry_q77(lv: Node) -> bool:
	if hungry_force >= 0:
		return hungry_force == 1
	var s: Object = lv.get(&"session")
	return s != null and bool(ValleyDeedConsequences.shortage(s, int(s.get(&"active_settlement_id"))).get("open", false))


## Whether a seller of game is asked for his licence now: an unlicensed kill of his was found, lately, and the town is fed.
func asked(lv: Node, slot: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = asked_q77(lv, slot)
	ValleyLife.QE("valley_hunting_law.asked", _qt)
	return _qr


func asked_q77(lv: Node, slot: int) -> bool:
	return licence_days(lv, slot) <= 0 and int(page(lv, slot).get("asked_until", -1)) > ValleyPlaces.today(lv) and not hungry(lv)


# ------------------------------------------------------------------ the forester

static func on_round(hour: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = on_round_q77(hour)
	ValleyLife.QE("valley_hunting_law.on_round", _qt)
	return _qr


static func on_round_q77(hour: float) -> bool:
	for w: Variant in ((doc().get("forester", {}) as Dictionary).get("hours", []) as Array):
		if hour >= float((w as Array)[0]) and hour < float((w as Array)[1]):
			return true
	return false


## Where he stands at `hour` of `day` (another post each hour), or INF when he is not on his round.
func forester_at(lv: Node, ground: String, day: int, hour: float) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = forester_at_q77(lv, ground, day, hour)
	ValleyLife.QE("valley_hunting_law.forester_at", _qt)
	return _qr


func forester_at_q77(lv: Node, ground: String, day: int, hour: float) -> Vector3:
	if not on_round(hour):
		return Vector3.INF
	var c := _ground_pos(lv, ground)
	var posts: Array = (doc()["forester"] as Dictionary)["posts"]
	var p: Array = posts[posmod(day * 5 + int(hour), posts.size())]
	var at := Vector3(c.x + float(p[0]), 0.0, c.z + float(p[1]))
	var w: Variant = lv.get(&"world")
	at.y = float((w as Object).call(&"ground_y_at", at.x, at.z)) if w != null and is_instance_valid(w) else c.y
	return at


## He is one of the town's people (he can remember, tell and be named), made when first needed.
func forester_person(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = forester_person_q77(lv)
	ValleyLife.QE("valley_hunting_law.forester_person", _qt)
	return _qr


func forester_person_q77(lv: Node) -> int:
	var d := _deeds(lv)
	if d == null:
		return 0
	var key := String((doc()["forester"] as Dictionary)["key"])
	var id := d.person_by_key(key)
	if id != 0:
		return id
	var who: Dictionary = ThemeData.table(WORDS).get("forester", {})
	var st: Object = d.store
	id = st.call(&"add_person", {"key": key, "name": String(who.get("name", "")), "first": String(who.get("first", "")), "role": "role.laborer",
		"traits": [20, 0, 40, 10, 0, 0, 55, 0], "quirks": [], "age_band": "adult", "sex": "m", "wealth": 20, "job": "forester",
		"home": st.get(&"venue"), "location": st.get(&"venue")})
	st.call(&"advance_ticks", 0)
	return id


## Everybody who sees what is done at `at`: the forester at his post (unless he was paid to be elsewhere) and whoever of
## the town is about, each only as far as the light and the weather let him, with a clear line. Observer rows.
func eyes(lv: Node, slot: int, ground: String, at: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = eyes_q77(lv, slot, ground, at)
	ValleyLife.QE("valley_hunting_law.eyes", _qt)
	return _qr


func eyes_q77(lv: Node, slot: int, ground: String, at: Vector3) -> Array:
	var out: Array = []
	var pr: Object = lv.call(&"_deeds_presenter")
	var hour := ValleyPlaces.hour(lv)
	var reach := float((doc()["forester"] as Dictionary)["see_m"]) * WeatherActs.sight(lv, hour * 60.0)
	var chest := at + Vector3(0.0, 1.0, 0.0)
	var rows: Array = pr.call(&"observers")
	var f := forester_at(lv, ground, ValleyPlaces.today(lv), hour)
	if f != Vector3.INF and not bribed(lv, slot):
		var c := _ground_pos(lv, ground)
		rows.append({"id": forester_person(lv), "key": String((doc()["forester"] as Dictionary)["key"]), "pos": f + Vector3(0.0, 1.6, 0.0),
			"facing": Vector3(c.x - f.x, 0.0, c.z - f.z).normalized(), "awake": true})
	for o: Dictionary in rows:
		var p: Vector3 = o["pos"]
		if p.distance_to(chest) <= reach and bool(pr.call(&"_los", p, chest)):
			out.append(o)
	return out


# ------------------------------------------------------------------ a kill

## A beast fell to the player on kept ground `ground` at `at`. {licensed} or the deed: {seen, event, hungry}.
func on_kill(lv: Node, slot: int, ground: String, at: Vector3) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = on_kill_q77(lv, slot, ground, at)
	ValleyLife.QE("valley_hunting_law.on_kill", _qt)
	return _qr


func on_kill_q77(lv: Node, slot: int, ground: String, at: Vector3) -> Dictionary:
	if licence_days(lv, slot) > 0:
		_say(lv, word(lv, "licensed"))
		return {"licensed": true}
	var d := _deeds(lv)
	var pg := page(lv, slot)
	var saw := eyes(lv, slot, ground, at)
	var hunger := hungry(lv)
	var fid := forester_person(lv)
	var turned := false
	if hunger:
		var n := saw.size()
		saw = saw.filter(func(o: Dictionary) -> bool: return int(o["id"]) == fid)
		turned = n > saw.size()
	var rec := d.record(slot, &"Poach", {"victim_key": String(doc().get("holder", "")), "pos": at, "observers": saw, "mode": "omniscient", "subkind": "deer",
		"magnitude": float(doc().get("magnitude", 0.9)), "place_key": "crag", "flags": E.DF_UNSEEN_BY_VICTIM})
	var ev := int(rec.get("event", 0))
	pg["ev"] = ev
	pg["kill_tick"] = _law(lv).now_tick()
	pg["found"] = 0
	if hunger:
		if not (pg.get("hungry") is Dictionary):
			pg["hungry"] = {}
		(pg["hungry"] as Dictionary)[str(ev)] = 1
	var seen := not (rec.get("witnesses", []) as Array).is_empty()
	if seen:
		pg["found"] = 1
		pg["asked_until"] = ValleyPlaces.today(lv) + num("asked_days", 6)
	_say(lv, word(lv, "seen" if seen else ("looked_away" if turned else "unseen")))
	ValleyHorseDealings._journal(lv, word(lv, "journal"), word(lv, "journal_body"))
	last_deed = rec
	return {"licensed": false, "seen": seen, "event": ev, "hungry": hunger, "looked_away": turned}


## What is left of an unseen kill is found on the forester's next round, unless the rain or the snow has covered it by then.
func _look_for_carcass(lv: Node, slot: int) -> void:
	var _qt := ValleyLife.QB()
	_look_for_carcass_q77(lv, slot)
	ValleyLife.QE("valley_hunting_law._look_for_carcass", _qt)


func _look_for_carcass_q77(lv: Node, slot: int) -> void:
	var pg := page(lv, slot)
	if int(pg.get("ev", 0)) == 0 or int(pg.get("found", 1)) != 0:
		return
	var age := _law(lv).now_tick() - int(pg.get("kill_tick", 0))
	if age < num("find_min", 240) or (not on_round(ValleyPlaces.hour(lv)) and age < 1440):
		return
	pg["found"] = 1
	if WeatherActs.rain01(lv) > 0.3 or WeatherActs.snow01(lv) > 0.3:
		return
	pg["asked_until"] = ValleyPlaces.today(lv) + num("asked_days", 6)
	var line := word(lv, "found")
	places(lv)._rumour(lv, "we_carcass:%d" % int(pg["ev"]), line)
	_say(lv, line)
	ValleyHorseDealings._journal(lv, word(lv, "journal"), line)


## Somebody of the town knows now who took it (a stallholder shown game with no licence): the law takes it from there.
func _found_out(lv: Node, slot: int, by: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _found_out_q77(lv, slot, by)
	ValleyLife.QE("valley_hunting_law._found_out", _qt)
	return _qr


func _found_out_q77(lv: Node, slot: int, by: int) -> bool:
	var d := _deeds(lv)
	var ev := int(page(lv, slot).get("ev", 0))
	if ev == 0 or not d.store.events.has(ev) or _law(lv).is_answered(slot, ev):
		return false
	return bool(d.store.add_info(by, ev, 0, 255, 0, 0, 230))


# ------------------------------------------------------------------ licence, bribe, sale, court

func buy_licence(lv: Node, slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = buy_licence_q77(lv, slot)
	ValleyLife.QE("valley_hunting_law.buy_licence", _qt)
	return _qr


func buy_licence_q77(lv: Node, slot: int) -> Dictionary:
	var lw := _law(lv)
	var cp := num("licence_cp", 60)
	if licence_days(lv, slot) > 0:
		return {"ok": false, "line": word(lv, "licence_have")}
	if lw.purse(slot) < cp:
		return {"ok": false, "line": word(lv, "licence_short", {"n": VoiceWords.money(cp)})}
	lw.pay(slot, -cp)
	page(lv, slot)["licence_until"] = ValleyPlaces.today(lv) + num("licence_days", 30)
	return {"ok": true, "paid": cp, "line": word(lv, "licence_a")}


## The clerk's row in talk (ValleyTalk).
func decorate_talk(lv: Node, slot: int, key: String, resp: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = decorate_talk_q77(lv, slot, key, resp)
	ValleyLife.QE("valley_hunting_law.decorate_talk", _qt)
	return _qr


func decorate_talk_q77(lv: Node, slot: int, key: String, resp: Dictionary) -> Dictionary:
	if key != String(doc().get("clerk", "")) or bool(resp.get("closed", false)) or licence_days(lv, slot) > 0:
		return resp
	var m: Array = (resp.get("menu", []) as Array).duplicate()
	for r: Variant in m:
		if String((r as Dictionary).get("id", "")) == "hunt:licence":
			return resp
	m.insert(0, {"id": "hunt:licence", "label": word(lv, "licence", {"n": VoiceWords.money(num("licence_cp", 60))})})
	resp["menu"] = m
	return resp


## An open charge of the slot's for poaching (its event), 0 for none.
func charge(lv: Node, slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = charge_q77(lv, slot)
	ValleyLife.QE("valley_hunting_law.charge", _qt)
	return _qr


func charge_q77(lv: Node, slot: int) -> int:
	for ch: Dictionary in _law(lv).open_charges(slot):
		if String(ch.kind) == "Poach":
			return int(ch.ev)
	var pg := page(lv, slot)
	var ev := int(pg.get("ev", 0))
	return ev if ev != 0 and not _law(lv).is_answered(slot, ev) and not (_deeds(lv).store.info_row(forester_person(lv), ev) as Dictionary).is_empty() else 0


func pay_forester(lv: Node, slot: int, what: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = pay_forester_q77(lv, slot, what)
	ValleyLife.QE("valley_hunting_law.pay_forester", _qt)
	return _qr


func pay_forester_q77(lv: Node, slot: int, what: String) -> Dictionary:
	var lw := _law(lv)
	var cp := num("hush_cp" if what == "hush" else "bribe_cp", 25)
	if lw.purse(slot) < cp:
		return {"ok": false, "line": word(lv, "short")}
	var ev := charge(lv, slot)
	if what == "hush":
		if ev == 0:
			return {"ok": false, "line": ""}
		lw.forgive(slot, ev)
		page(lv, slot)["asked_until"] = -1
	else:
		page(lv, slot)["bribed_until"] = ValleyPlaces.today(lv) + num("bribe_days", 3)
	lw.pay(slot, -cp)
	return {"ok": true, "paid": cp, "line": word(lv, what + "_a")}


func _game_count(lv: Node, slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _game_count_q77(lv, slot)
	ValleyLife.QE("valley_hunting_law._game_count", _qt)
	return _qr


func _game_count_q77(lv: Node, slot: int) -> int:
	var led := _law(lv).ledger(slot)
	var n := 0
	for g: Variant in (doc().get("game_goods", []) as Array):
		n += led.goods_count(slot, String(g)) if led != null else 0
	return n


## The stall's row for game ([] when he carries none). It says beforehand whether he will be asked for a licence.
func stall_rows(lv: Node, slot: int, keeper: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = stall_rows_q77(lv, slot, keeper)
	ValleyLife.QE("valley_hunting_law.stall_rows", _qt)
	return _qr


func stall_rows_q77(lv: Node, slot: int, keeper: int) -> Array:
	var n := _game_count(lv, slot)
	if n <= 0:
		return []
	var nm := String(_deeds(lv).store.first_name(keeper))
	var hint := "sell_ok" if licence_days(lv, slot) > 0 else ("sell_hungry" if hungry(lv) else ("sell_risk" if asked(lv, slot) else "sell_plain"))
	return [{"id": "we_game", "text": word(lv, "sell", {"n": VoiceWords.money(n * num("meat_cp", 6))}), "enabled": true, "hint": word(lv, hint, {"keeper": nm})}]


func sell_game(lv: Node, slot: int, keeper: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = sell_game_q77(lv, slot, keeper)
	ValleyLife.QE("valley_hunting_law.sell_game", _qt)
	return _qr


func sell_game_q77(lv: Node, slot: int, keeper: int) -> Dictionary:
	var sf: ValleySurfaces = (lv.get(&"session") as Object).get(&"surfaces") as ValleySurfaces
	var nm := String(_deeds(lv).store.first_name(keeper))
	var each := num("meat_cp", 6)
	var n := mini(_game_count(lv, slot), int(sf.market.merchant_coin) / maxi(1, each))
	if n <= 0:
		return {"ok": false, "line": word(lv, "sold_nothing", {"keeper": nm})}
	_take_game(lv, slot, n)
	sf.market.merchant_coin = int(sf.market.merchant_coin) - n * each
	_law(lv).pay(slot, n * each)
	var told := asked(lv, slot) and _found_out(lv, slot, keeper)
	return {"ok": true, "n": n, "paid": n * each, "found_out": told, "line": word(lv, "sold_asked" if told else "sold", {"keeper": nm, "n": VoiceWords.money(n * each)})}


func _take_game(lv: Node, slot: int, n: int) -> void:
	var _qt := ValleyLife.QB()
	_take_game_q77(lv, slot, n)
	ValleyLife.QE("valley_hunting_law._take_game", _qt)


func _take_game_q77(lv: Node, slot: int, n: int) -> void:
	var led := _law(lv).ledger(slot)
	var left := n
	for g: Variant in (doc().get("game_goods", []) as Array):
		for r: Dictionary in led.take_goods(slot, String(g), left):
			left -= int(r["count"])


## The hooded man's row: half a stall's price, and he asks nothing.
func quiet_rows(lv: Node, slot: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = quiet_rows_q77(lv, slot)
	ValleyLife.QE("valley_hunting_law.quiet_rows", _qt)
	return _qr


func quiet_rows_q77(lv: Node, slot: int) -> Array:
	var n := _game_count(lv, slot)
	return [{"id": "we_game", "text": word(lv, "quiet", {"n": VoiceWords.money(quiet_price(n))}), "enabled": true, "hint": word(lv, "quiet_hint")}] if n > 0 else []


static func quiet_price(n: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = quiet_price_q77(n)
	ValleyLife.QE("valley_hunting_law.quiet_price", _qt)
	return _qr


static func quiet_price_q77(n: int) -> int:
	return maxi(1, floori(float(n * num("meat_cp", 6)) * float(doc().get("quiet_share", 0.5))))


func sell_quietly(lv: Node, slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = sell_quietly_q77(lv, slot)
	ValleyLife.QE("valley_hunting_law.sell_quietly", _qt)
	return _qr


func sell_quietly_q77(lv: Node, slot: int) -> Dictionary:
	var n := _game_count(lv, slot)
	if n <= 0:
		return {"ok": false, "line": ""}
	_take_game(lv, slot, n)
	_law(lv).pay(slot, quiet_price(n))
	return {"ok": true, "n": n, "paid": quiet_price(n), "line": word(lv, "quiet_a", {"n": VoiceWords.money(quiet_price(n))})}


## The open poaching charges done while the town was hungry: grounds before the assize.
func hungry_charges(lv: Node, slot: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = hungry_charges_q77(lv, slot)
	ValleyLife.QE("valley_hunting_law.hungry_charges", _qt)
	return _qr


func hungry_charges_q77(lv: Node, slot: int) -> Array:
	var h: Variant = page(lv, slot).get("hungry", {})
	return _law(lv).open_charges(slot).filter(func(ch: Dictionary) -> bool: return String(ch.kind) == "Poach" and h is Dictionary and (h as Dictionary).has(str(int(ch.ev))))


func court_rows(lv: Node, slot: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = court_rows_q77(lv, slot)
	ValleyLife.QE("valley_hunting_law.court_rows", _qt)
	return _qr


func court_rows_q77(lv: Node, slot: int) -> Array:
	return [{"id": "plead_hunger", "text": word(lv, "hunger"), "enabled": true, "hint": word(lv, "hunger_hint")}] if not hungry_charges(lv, slot).is_empty() else []


func plead_hunger(lv: Node, slot: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = plead_hunger_q77(lv, slot)
	ValleyLife.QE("valley_hunting_law.plead_hunger", _qt)
	return _qr


func plead_hunger_q77(lv: Node, slot: int) -> String:
	for ch: Dictionary in hungry_charges(lv, slot):
		_law(lv).forgive(slot, int(ch.ev))
	return word(lv, "hunger_a", {"judge": String(_law(lv).magistrate().get("name", ""))})


# ------------------------------------------------------------------ what the hunt's card and its words say (ValleyPlaces)

func prompt_tail(lv: Node, ground: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = prompt_tail_q77(lv, ground)
	ValleyLife.QE("valley_hunting_law.prompt_tail", _qt)
	return _qr


func prompt_tail_q77(lv: Node, ground: String) -> String:
	return "" if not kept(ground) else word(lv, "prompt_licence" if licence_days(lv, _slot(lv)) > 0 else "prompt_kept")


func on_spec(lv: Node, ground: String, spec: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	on_spec_q77(lv, ground, spec)
	ValleyLife.QE("valley_hunting_law.on_spec", _qt)


func on_spec_q77(lv: Node, ground: String, spec: Dictionary) -> void:
	if not kept(ground):
		return
	var slot := _slot(lv)
	var days := licence_days(lv, slot)
	var f := forester_at(lv, ground, ValleyPlaces.today(lv), ValleyPlaces.hour(lv))
	var a := lv.get(&"player_actor") as Node3D
	var where := "f_away" if f == Vector3.INF else ("f_paid" if bribed(lv, slot) else "f_round")
	if where == "f_round" and a != null and eyes(lv, slot, ground, a.global_position).any(func(o: Dictionary) -> bool: return int(o["id"]) == forester_person(lv)):
		where = "f_near"
	(spec["facts"] as Array).append_array([{"k": word(lv, "fact_whose"), "v": word(lv, "fact_whose_v")},
		{"k": word(lv, "fact_licence"), "v": word(lv, "fact_licence_v", {"days": _days_words(days)}) if days > 0 else word(lv, "fact_licence_none")},
		{"k": word(lv, "fact_forester"), "v": word(lv, where)}])
	for c: Dictionary in spec["choices"]:
		if String(c["id"]) == "stalk" and days <= 0:
			c["hint"] = "%s %s" % [word(lv, "hint_poach"), c["hint"]]


# ------------------------------------------------------------------ the interact key

func post_at(lv: Node, ground: String) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = post_at_q77(lv, ground)
	ValleyLife.QE("valley_hunting_law.post_at", _qt)
	return _qr


func post_at_q77(lv: Node, ground: String) -> Vector3:
	var c := _ground_pos(lv, ground)
	if c == Vector3.INF:
		return c
	var to := Vector3(-c.x, 0.0, -c.z).normalized()       # on the side he comes from
	return Vector3(c.x + to.x * 17.0, c.y, c.z + to.z * 17.0)


func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q77(lv, pos, _fwd)
	ValleyLife.QE("valley_hunting_law.interact_candidates", _qt)
	return _qr


func interact_candidates_q77(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var out: Array = []
	if places(lv) == null or _law(lv) == null:
		return out
	for g: String in (doc()["grounds"] as Dictionary):
		var c := _ground_pos(lv, g)
		if c == Vector3.INF or _flat(c, pos) > 70.0:
			continue
		var p := post_at(lv, g)
		if _flat(p, pos) <= 5.0:
			out.append({"id": "hunting:post", "pos": Vector3(p.x, pos.y, p.z), "reach": 2.4, "fixed": true, "what": "post"})
		var f := forester_at(lv, g, ValleyPlaces.today(lv), ValleyPlaces.hour(lv))
		if f != Vector3.INF and not bribed(lv, _slot(lv)) and _flat(f, pos) <= 5.0:
			out.append({"id": "hunting:forester", "pos": Vector3(f.x, pos.y, f.z), "reach": 2.8, "fixed": false, "what": "talk"})
	if not _carcass.is_empty() and _flat(_carcass["pos"], pos) <= 4.0:
		out.append({"id": "hunting:dress", "pos": Vector3((_carcass["pos"] as Vector3).x, pos.y, (_carcass["pos"] as Vector3).z), "reach": 2.4, "fixed": true, "what": "dress"})
	return out


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q77(lv, t)
	ValleyLife.QE("valley_hunting_law.interact_prompt", _qt)
	return _qr


func interact_prompt_q77(lv: Node, t: Dictionary) -> String:
	return "[@interact] " + word(lv, String(t.get("what", "")))


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q77(lv, t)
	ValleyLife.QE("valley_hunting_law.use_interact_target", _qt)
	return _qr


func use_interact_target_q77(lv: Node, t: Dictionary) -> bool:
	match String(t.get("what", "")):
		"post":
			_present(lv, "post", {"title": word(lv, "post_title"), "subtitle": "", "body": word(lv, "post_body"),
				"choices": [{"id": "leave", "text": word(lv, "post_leave"), "enabled": true, "hint": ""}]})
		"talk":
			open_forester(lv)
		"dress":
			_carcass.clear()
			var goods: Array = (doc().get("dress", []) as Array).duplicate(true)
			places(lv).give(lv, goods)
			_say(lv, word(lv, "dressed", {"n": VoiceWords.count(int((goods[0] as Dictionary)["count"]), "piece", "pieces")}))
		_:
			return false
	return true


func open_forester(lv: Node, notice := "") -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_forester_q77(lv, notice)
	ValleyLife.QE("valley_hunting_law.open_forester", _qt)
	return _qr


func open_forester_q77(lv: Node, notice := "") -> Dictionary:
	var slot := _slot(lv)
	var known := charge(lv, slot) != 0
	var body := "card_body_known" if known else ("card_body_licence" if licence_days(lv, slot) > 0 else ("card_body_hungry" if hungry(lv) else "card_body"))
	var lw := _law(lv)
	var ch: Array = [{"id": "ask", "text": word(lv, "ask"), "enabled": true, "hint": ""}]
	if known:
		ch.append({"id": "hush", "text": word(lv, "hush", {"n": VoiceWords.money(num("hush_cp", 45))}), "enabled": lw.purse(slot) >= num("hush_cp", 45), "hint": word(lv, "hush_hint")})
	elif licence_days(lv, slot) <= 0:
		ch.append({"id": "bribe", "text": word(lv, "bribe", {"n": VoiceWords.money(num("bribe_cp", 25))}), "enabled": lw.purse(slot) >= num("bribe_cp", 25),
			"hint": word(lv, "bribe_hint", {"days": _days_words(num("bribe_days", 3))})})
	ch.append({"id": "leave", "text": word(lv, "leave"), "enabled": true, "hint": ""})
	return _present(lv, "forester", {"title": word(lv, "card_title"), "subtitle": "", "body": word(lv, body), "choices": ch,
		"notice": {"title": word(lv, "card_title"), "text": notice} if notice != "" else {}})


func _present(lv: Node, kind: String, spec: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _present_q77(lv, kind, spec)
	ValleyLife.QE("valley_hunting_law._present", _qt)
	return _qr


func _present_q77(lv: Node, kind: String, spec: Dictionary) -> Dictionary:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "HuntingCardPresenter"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice.bind(weakref(lv)))
		_card.dismissed.connect(_on_dismissed.bind(weakref(lv)))
	_kind = kind
	var orch: Variant = lv.get(&"hud_orchestrator")
	_card.bind(orch if orch != null and is_instance_valid(orch) else null, _slot(lv))
	spec["show_hints"] = true
	spec["realm_material"] = "manuscript"
	var r := _card.present(spec)
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)
	return r


func _on_dismissed(lv_ref: WeakRef) -> void:
	var _qt := ValleyLife.QB()
	_on_dismissed_q77(lv_ref)
	ValleyLife.QE("valley_hunting_law._on_dismissed", _qt)


func _on_dismissed_q77(lv_ref: WeakRef) -> void:
	var lv: Node = lv_ref.get_ref() as Node
	if lv != null and is_instance_valid(lv) and lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func _on_choice(id: String, lv_ref: WeakRef) -> void:
	var _qt := ValleyLife.QB()
	_on_choice_q77(id, lv_ref)
	ValleyLife.QE("valley_hunting_law._on_choice", _qt)


func _on_choice_q77(id: String, lv_ref: WeakRef) -> void:
	var lv: Node = lv_ref.get_ref() as Node
	if lv == null or not is_instance_valid(lv):
		return
	if _kind == "forester" and id == "ask":
		open_forester(lv, word(lv, "ask_a", {"n": VoiceWords.money(num("licence_cp", 60))}))
		return
	_card.dismiss()
	if _kind == "forester" and id in ["bribe", "hush"]:
		_say(lv, String(pay_forester(lv, _slot(lv), id).get("line", "")))


# ------------------------------------------------------------------ the frame

func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q77(lv, dt)
	ValleyLife.QE("valley_hunting_law.on_valley_tick", _qt)


func on_valley_tick_q77(lv: Node, dt: float) -> void:
	_acc += dt
	if _acc < TICK_S:
		return
	_acc = 0.0
	var a := lv.get(&"player_actor") as RigActor
	if a == null or not is_instance_valid(a) or places(lv) == null or places(lv).nest_list.is_empty() or _law(lv) == null or bool(lv.get(&"_in_dungeon")):
		return
	var slot := _slot(lv)
	_look_for_carcass(lv, slot)
	_watch_the_herd(lv, slot)
	if not _carcass.is_empty():
		_carcass["left"] = float(_carcass["left"]) - TICK_S
		if float(_carcass["left"]) <= 0.0:
			_carcass.clear()
	if not _in_bowshot(lv, a.global_position):
		_warned = false
	elif not _warned:
		_warn(lv, slot)
	_draw(lv, slot, a)


## Whether a shot from `pos` can bring down a deer on kept ground.
func _in_bowshot(lv: Node, pos: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _in_bowshot_q77(lv, pos)
	ValleyLife.QE("valley_hunting_law._in_bowshot", _qt)
	return _qr


func _in_bowshot_q77(lv: Node, pos: Vector3) -> bool:
	for id: String in (doc()["grounds"] as Dictionary):
		var c := _ground_pos(lv, id)
		if c != Vector3.INF and _flat(c, pos) <= float((doc()["grounds"][id] as Dictionary).get("m", 60.0)) + float(num("warn_beyond_m", 30)):
			return true
	return false


func _warn(lv: Node, slot: int) -> void:
	var _qt := ValleyLife.QB()
	_warn_q77(lv, slot)
	ValleyLife.QE("valley_hunting_law._warn", _qt)


func _warn_q77(lv: Node, slot: int) -> void:
	_warned = true
	if licence_days(lv, slot) <= 0:
		_say(lv, word(lv, "warn"))


## A journey was opened in the same valley: the deer he shot in the one before lives.
func on_loaded(_lv: Node) -> void:
	var _qt := ValleyLife.QB()
	on_loaded_q77(_lv)
	ValleyLife.QE("valley_hunting_law.on_loaded", _qt)


func on_loaded_q77(_lv: Node) -> void:
	_carcass.clear()
	_dead.clear()
	_warned = false


## A deer that falls to the player's own hand on kept ground, in the open, is a kill like the stalked one (and can be dressed).
func _watch_the_herd(lv: Node, slot: int) -> void:
	var _qt := ValleyLife.QB()
	_watch_the_herd_q77(lv, slot)
	ValleyLife.QE("valley_hunting_law._watch_the_herd", _qt)


func _watch_the_herd_q77(lv: Node, slot: int) -> void:
	var ce: Variant = lv.get(&"combat_encounters")
	if ce == null or not is_instance_valid(ce):
		return
	for s: Dictionary in ((ce as Object).get(&"_stags") as Array):
		var id := String(s["id"])
		if bool(s.get("alive", true)):
			_dead.erase(id)
			continue
		if _dead.has(id):
			continue
		_dead[id] = true
		if int(s.get("hurt_by_slot", -1)) != slot:
			continue
		_carcass = {"pos": s["pos"], "left": float(s.get("corpse_t", 60.0))}
		var g := ground_at(lv, s["pos"])
		if g != "" and not _warned:
			_warn(lv, slot)                  # shot from farther off than the post can be known: he is told, not charged
		elif g != "":
			on_kill(lv, slot, g, s["pos"])


func _draw(lv: Node, slot: int, a: RigActor) -> void:
	var _qt := ValleyLife.QB()
	_draw_q77(lv, slot, a)
	ValleyLife.QE("valley_hunting_law._draw", _qt)


func _draw_q77(lv: Node, slot: int, a: RigActor) -> void:
	if not StandIns.shown():
		return
	for g: String in (doc()["grounds"] as Dictionary):
		var c := _ground_pos(lv, g)
		if c == Vector3.INF:
			continue
		if _bodies == null or not is_instance_valid(_bodies):
			_bodies = StandIns.make(lv, "HuntingGround")
			_body_key = ""
			var p := StandIns.low_ground(lv.get(&"world"), post_at(lv, g))
			_bodies.prop(POST_PROP, p, StandIns.yaw_to(p, Vector3.ZERO), true)
		var f := forester_at(lv, g, ValleyPlaces.today(lv), ValleyPlaces.hour(lv))
		var key := "" if f == Vector3.INF or bribed(lv, slot) else str(f)
		if key != _body_key and (_body_key == "" or _flat(a.global_position, f) > 12.0 or key == ""):
			_body_key = key
			if key == "":
				_bodies.drop_person("forester")
			else:
				_bodies.person("forester", {"role": &"guard", "wealth": &"common", "sex": &"m"}, f, StandIns.yaw_to(f, c), &"staff", &"staff")
