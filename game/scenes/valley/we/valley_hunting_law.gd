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
	var zzt := Time.get_ticks_usec()
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd of:37")
	return vl.provider("hunting") as ValleyHuntingLaw if vl != null else null


static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return AiData.load_doc(FILE)


static func num(key: String, fallback := 0) -> int:
	var zzt := Time.get_ticks_usec()
	return int(doc().get(key, fallback))


static func places(lv: Node) -> ValleyPlaces:
	var zzt := Time.get_ticks_usec()
	return ValleyLife.of(lv).provider("places") as ValleyPlaces


static func _slot(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return int(lv.get(&"local_slot"))


static func _law(lv: Node) -> ValleyLaw:
	var zzt := Time.get_ticks_usec()
	return ValleyLaw.of(lv.get(&"session") as Object)


static func _deeds(lv: Node) -> ValleyDeeds:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _deeds:62")
	return s.get(&"deeds") as ValleyDeeds if s != null else null


## The slot's own page of it: {licence_until, bribed_until (days), ev, kill_tick, found, asked_until (day), hungry: {ev: 1}}.
func page(lv: Node, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var pl := places(lv)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd page:68")
	var st := pl.store(lv) if pl != null else null
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd page:69")
	if st == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd page:71")
	var s := st.slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd page:72")
	if not (s.get("hunting") is Dictionary):
		s["hunting"] = {}
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd page:74")
	return s["hunting"]


func _name_of(lv: Node, key: String) -> String:
	var zzt := Time.get_ticks_usec()
	var d := _deeds(lv)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _name_of:79")
	var id := d.person_by_key(key) if d != null else 0
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _name_of:80")
	return String(d.store.display_name(id)) if id != 0 else ""


func word(lv: Node, key: String, more: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	var t := ThemeData.table(WORDS)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd word:85")
	var v := {"holder": _name_of(lv, String(doc().get("holder", ""))), "clerk": _name_of(lv, String(doc().get("clerk", ""))),
		"forester": String((t.get("forester", {}) as Dictionary).get("name", ""))}
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd word:87")
	v.merge(more, true)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd word:88")
	return String((t.get("lines", {}) as Dictionary).get(key, "")).format(v)


static func _days_words(n: int) -> String:
	var zzt := Time.get_ticks_usec()
	return VoiceWords.count(n, "day", "days")


func _say(lv: Node, line: String) -> void:
	var zzt := Time.get_ticks_usec()
	if line == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _say:98")
	last_line = line
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _say:99")
	var hud: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _say:100")
	if hud != null and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", line, 6.0)


# ------------------------------------------------------------------ the law of it

static func kept(ground: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return (doc().get("grounds", {}) as Dictionary).has(ground)


## The kept ground `pos` lies on ("" none).
func ground_at(lv: Node, pos: Vector3) -> String:
	var zzt := Time.get_ticks_usec()
	var pl := places(lv)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd ground_at:113")
	for n: Dictionary in (pl.nest_list if pl != null else []):
		var id := String(n["id"])
		if kept(id) and _flat(n["pos"], pos) <= float((doc()["grounds"][id] as Dictionary).get("m", 60.0)):
			return id
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd ground_at:117")
	return ""


func _ground_pos(lv: Node, id: String) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var pl := places(lv)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _ground_pos:122")
	for n: Dictionary in (pl.nest_list if pl != null else []):
		if String(n["id"]) == id:
			return n["pos"]
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _ground_pos:125")
	return Vector3.INF


static func _flat(a: Vector3, b: Vector3) -> float:
	var zzt := Time.get_ticks_usec()
	return Vector2(a.x - b.x, a.z - b.z).length()


func licence_days(lv: Node, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var crown := RealmLawBook.of(lv.get(&"session"))          # the realm's own hunter's leave (cloud U laws) holds on kept ground too
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd licence_days:134")
	return maxi(crown.days_left(slot, "hunt_until") if crown != null else 0, int(page(lv, slot).get("licence_until", -1)) - ValleyPlaces.today(lv))


func bribed(lv: Node, slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return int(page(lv, slot).get("bribed_until", -1)) >= ValleyPlaces.today(lv)      # whole days: that day itself counts


## A shortage of bread in the town: the same one its people talk of (ValleyDeedConsequences.shortage).
func hungry(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	if hungry_force >= 0:
		return hungry_force == 1
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd hungry:145")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd hungry:146")
	return s != null and bool(ValleyDeedConsequences.shortage(s, int(s.get(&"active_settlement_id"))).get("open", false))


## Whether a seller of game is asked for his licence now: an unlicensed kill of his was found, lately, and the town is fed.
func asked(lv: Node, slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return licence_days(lv, slot) <= 0 and int(page(lv, slot).get("asked_until", -1)) > ValleyPlaces.today(lv) and not hungry(lv)


# ------------------------------------------------------------------ the forester

static func on_round(hour: float) -> bool:
	var zzt := Time.get_ticks_usec()
	for w: Variant in ((doc().get("forester", {}) as Dictionary).get("hours", []) as Array):
		if hour >= float((w as Array)[0]) and hour < float((w as Array)[1]):
			return true
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_round:160")
	return false


## Where he stands at `hour` of `day` (another post each hour), or INF when he is not on his round.
func forester_at(lv: Node, ground: String, day: int, hour: float) -> Vector3:
	var zzt := Time.get_ticks_usec()
	if not on_round(hour):
		return Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd forester_at:167")
	var c := _ground_pos(lv, ground)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd forester_at:168")
	var posts: Array = (doc()["forester"] as Dictionary)["posts"]
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd forester_at:169")
	var p: Array = posts[posmod(day * 5 + int(hour), posts.size())]
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd forester_at:170")
	var at := Vector3(c.x + float(p[0]), 0.0, c.z + float(p[1]))
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd forester_at:171")
	var w: Variant = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd forester_at:172")
	at.y = float((w as Object).call(&"ground_y_at", at.x, at.z)) if w != null and is_instance_valid(w) else c.y
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd forester_at:173")
	return at


## He is one of the town's people (he can remember, tell and be named), made when first needed.
func forester_person(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var d := _deeds(lv)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd forester_person:179")
	if d == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd forester_person:181")
	var key := String((doc()["forester"] as Dictionary)["key"])
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd forester_person:182")
	var id := d.person_by_key(key)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd forester_person:183")
	if id != 0:
		return id
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd forester_person:185")
	var who: Dictionary = ThemeData.table(WORDS).get("forester", {})
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd forester_person:186")
	var st: Object = d.store
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd forester_person:187")
	id = st.call(&"add_person", {"key": key, "name": String(who.get("name", "")), "first": String(who.get("first", "")), "role": "role.laborer",
		"traits": [20, 0, 40, 10, 0, 0, 55, 0], "quirks": [], "age_band": "adult", "sex": "m", "wealth": 20, "job": "forester",
		"home": st.get(&"venue"), "location": st.get(&"venue")})
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd forester_person:190")
	st.call(&"advance_ticks", 0)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd forester_person:191")
	return id


## Everybody who sees what is done at `at`: the forester at his post (unless he was paid to be elsewhere) and whoever of
## the town is about, each only as far as the light and the weather let him, with a clear line. Observer rows.
func eyes(lv: Node, slot: int, ground: String, at: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd eyes:198")
	var pr: Object = lv.call(&"_deeds_presenter")
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd eyes:199")
	var hour := ValleyPlaces.hour(lv)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd eyes:200")
	var reach := float((doc()["forester"] as Dictionary)["see_m"]) * WeatherActs.sight(lv, hour * 60.0)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd eyes:201")
	var chest := at + Vector3(0.0, 1.0, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd eyes:202")
	var rows: Array = pr.call(&"observers")
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd eyes:203")
	var f := forester_at(lv, ground, ValleyPlaces.today(lv), hour)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd eyes:204")
	if f != Vector3.INF and not bribed(lv, slot):
		var c := _ground_pos(lv, ground)
		rows.append({"id": forester_person(lv), "key": String((doc()["forester"] as Dictionary)["key"]), "pos": f + Vector3(0.0, 1.6, 0.0),
			"facing": Vector3(c.x - f.x, 0.0, c.z - f.z).normalized(), "awake": true})
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd eyes:208")
	for o: Dictionary in rows:
		var p: Vector3 = o["pos"]
		if p.distance_to(chest) <= reach and bool(pr.call(&"_los", p, chest)):
			out.append(o)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd eyes:212")
	return out


# ------------------------------------------------------------------ a kill

## A beast fell to the player on kept ground `ground` at `at`. {licensed} or the deed: {seen, event, hungry}.
func on_kill(lv: Node, slot: int, ground: String, at: Vector3) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if licence_days(lv, slot) > 0:
		_say(lv, word(lv, "licensed"))
		return {"licensed": true}
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_kill:222")
	var d := _deeds(lv)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_kill:223")
	var pg := page(lv, slot)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_kill:224")
	var saw := eyes(lv, slot, ground, at)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_kill:225")
	var hunger := hungry(lv)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_kill:226")
	var fid := forester_person(lv)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_kill:227")
	var turned := false
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_kill:228")
	if hunger:
		var n := saw.size()
		saw = saw.filter(func(o: Dictionary) -> bool: return int(o["id"]) == fid)
		turned = n > saw.size()
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_kill:232")
	var rec := d.record(slot, &"Poach", {"victim_key": String(doc().get("holder", "")), "pos": at, "observers": saw, "mode": "omniscient", "subkind": "deer",
		"magnitude": float(doc().get("magnitude", 0.9)), "place_key": "crag", "flags": E.DF_UNSEEN_BY_VICTIM})
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_kill:234")
	var ev := int(rec.get("event", 0))
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_kill:235")
	pg["ev"] = ev
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_kill:236")
	pg["kill_tick"] = _law(lv).now_tick()
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_kill:237")
	pg["found"] = 0
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_kill:238")
	if hunger:
		if not (pg.get("hungry") is Dictionary):
			pg["hungry"] = {}
		(pg["hungry"] as Dictionary)[str(ev)] = 1
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_kill:242")
	var seen := not (rec.get("witnesses", []) as Array).is_empty()
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_kill:243")
	if seen:
		pg["found"] = 1
		pg["asked_until"] = ValleyPlaces.today(lv) + num("asked_days", 6)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_kill:246")
	_say(lv, word(lv, "seen" if seen else ("looked_away" if turned else "unseen")))
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_kill:247")
	ValleyHorseDealings._journal(lv, word(lv, "journal"), word(lv, "journal_body"))
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_kill:248")
	last_deed = rec
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_kill:249")
	return {"licensed": false, "seen": seen, "event": ev, "hungry": hunger, "looked_away": turned}


## What is left of an unseen kill is found on the forester's next round, unless the rain or the snow has covered it by then.
func _look_for_carcass(lv: Node, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var pg := page(lv, slot)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _look_for_carcass:255")
	if int(pg.get("ev", 0)) == 0 or int(pg.get("found", 1)) != 0:
		return
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _look_for_carcass:257")
	var age := _law(lv).now_tick() - int(pg.get("kill_tick", 0))
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _look_for_carcass:258")
	if age < num("find_min", 240) or (not on_round(ValleyPlaces.hour(lv)) and age < 1440):
		return
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _look_for_carcass:260")
	pg["found"] = 1
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _look_for_carcass:261")
	if WeatherActs.rain01(lv) > 0.3 or WeatherActs.snow01(lv) > 0.3:
		return
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _look_for_carcass:263")
	pg["asked_until"] = ValleyPlaces.today(lv) + num("asked_days", 6)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _look_for_carcass:264")
	var line := word(lv, "found")
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _look_for_carcass:265")
	places(lv)._rumour(lv, "we_carcass:%d" % int(pg["ev"]), line)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _look_for_carcass:266")
	_say(lv, line)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _look_for_carcass:267")
	ValleyHorseDealings._journal(lv, word(lv, "journal"), line)


## Somebody of the town knows now who took it (a stallholder shown game with no licence): the law takes it from there.
func _found_out(lv: Node, slot: int, by: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var d := _deeds(lv)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _found_out:273")
	var ev := int(page(lv, slot).get("ev", 0))
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _found_out:274")
	if ev == 0 or not d.store.events.has(ev) or _law(lv).is_answered(slot, ev):
		return false
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _found_out:276")
	return bool(d.store.add_info(by, ev, 0, 255, 0, 0, 230))


# ------------------------------------------------------------------ licence, bribe, sale, court

func buy_licence(lv: Node, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var lw := _law(lv)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd buy_licence:283")
	var cp := num("licence_cp", 60)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd buy_licence:284")
	if licence_days(lv, slot) > 0:
		return {"ok": false, "line": word(lv, "licence_have")}
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd buy_licence:286")
	if lw.purse(slot) < cp:
		return {"ok": false, "line": word(lv, "licence_short", {"n": VoiceWords.money(cp)})}
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd buy_licence:288")
	lw.pay(slot, -cp)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd buy_licence:289")
	page(lv, slot)["licence_until"] = ValleyPlaces.today(lv) + num("licence_days", 30)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd buy_licence:290")
	return {"ok": true, "paid": cp, "line": word(lv, "licence_a")}


## The clerk's row in talk (ValleyTalk).
func decorate_talk(lv: Node, slot: int, key: String, resp: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if key != String(doc().get("clerk", "")) or bool(resp.get("closed", false)) or licence_days(lv, slot) > 0:
		return resp
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd decorate_talk:297")
	var m: Array = (resp.get("menu", []) as Array).duplicate()
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd decorate_talk:298")
	for r: Variant in m:
		if String((r as Dictionary).get("id", "")) == "hunt:licence":
			return resp
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd decorate_talk:301")
	m.insert(0, {"id": "hunt:licence", "label": word(lv, "licence", {"n": VoiceWords.money(num("licence_cp", 60))})})
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd decorate_talk:302")
	resp["menu"] = m
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd decorate_talk:303")
	return resp


## An open charge of the slot's for poaching (its event), 0 for none.
func charge(lv: Node, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	for ch: Dictionary in _law(lv).open_charges(slot):
		if String(ch.kind) == "Poach":
			return int(ch.ev)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd charge:311")
	var pg := page(lv, slot)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd charge:312")
	var ev := int(pg.get("ev", 0))
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd charge:313")
	return ev if ev != 0 and not _law(lv).is_answered(slot, ev) and not (_deeds(lv).store.info_row(forester_person(lv), ev) as Dictionary).is_empty() else 0


func pay_forester(lv: Node, slot: int, what: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var lw := _law(lv)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd pay_forester:318")
	var cp := num("hush_cp" if what == "hush" else "bribe_cp", 25)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd pay_forester:319")
	if lw.purse(slot) < cp:
		return {"ok": false, "line": word(lv, "short")}
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd pay_forester:321")
	var ev := charge(lv, slot)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd pay_forester:322")
	if what == "hush":
		if ev == 0:
			return {"ok": false, "line": ""}
		lw.forgive(slot, ev)
		page(lv, slot)["asked_until"] = -1
	else:
		page(lv, slot)["bribed_until"] = ValleyPlaces.today(lv) + num("bribe_days", 3)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd pay_forester:329")
	lw.pay(slot, -cp)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd pay_forester:330")
	return {"ok": true, "paid": cp, "line": word(lv, what + "_a")}


func _game_count(lv: Node, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var led := _law(lv).ledger(slot)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _game_count:335")
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _game_count:336")
	for g: Variant in (doc().get("game_goods", []) as Array):
		n += led.goods_count(slot, String(g)) if led != null else 0
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _game_count:338")
	return n


## The stall's row for game ([] when he carries none). It says beforehand whether he will be asked for a licence.
func stall_rows(lv: Node, slot: int, keeper: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var n := _game_count(lv, slot)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd stall_rows:344")
	if n <= 0:
		return []
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd stall_rows:346")
	var nm := String(_deeds(lv).store.first_name(keeper))
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd stall_rows:347")
	var hint := "sell_ok" if licence_days(lv, slot) > 0 else ("sell_hungry" if hungry(lv) else ("sell_risk" if asked(lv, slot) else "sell_plain"))
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd stall_rows:348")
	return [{"id": "we_game", "text": word(lv, "sell", {"n": VoiceWords.money(n * num("meat_cp", 6))}), "enabled": true, "hint": word(lv, hint, {"keeper": nm})}]


func sell_game(lv: Node, slot: int, keeper: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sf: ValleySurfaces = (lv.get(&"session") as Object).get(&"surfaces") as ValleySurfaces
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd sell_game:353")
	var nm := String(_deeds(lv).store.first_name(keeper))
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd sell_game:354")
	var each := num("meat_cp", 6)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd sell_game:355")
	var n := mini(_game_count(lv, slot), int(sf.market.merchant_coin) / maxi(1, each))
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd sell_game:356")
	if n <= 0:
		return {"ok": false, "line": word(lv, "sold_nothing", {"keeper": nm})}
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd sell_game:358")
	_take_game(lv, slot, n)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd sell_game:359")
	sf.market.merchant_coin = int(sf.market.merchant_coin) - n * each
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd sell_game:360")
	_law(lv).pay(slot, n * each)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd sell_game:361")
	var told := asked(lv, slot) and _found_out(lv, slot, keeper)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd sell_game:362")
	return {"ok": true, "n": n, "paid": n * each, "found_out": told, "line": word(lv, "sold_asked" if told else "sold", {"keeper": nm, "n": VoiceWords.money(n * each)})}


func _take_game(lv: Node, slot: int, n: int) -> void:
	var zzt := Time.get_ticks_usec()
	var led := _law(lv).ledger(slot)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _take_game:367")
	var left := n
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _take_game:368")
	for g: Variant in (doc().get("game_goods", []) as Array):
		for r: Dictionary in led.take_goods(slot, String(g), left):
			left -= int(r["count"])


## The hooded man's row: half a stall's price, and he asks nothing.
func quiet_rows(lv: Node, slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var n := _game_count(lv, slot)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd quiet_rows:376")
	return [{"id": "we_game", "text": word(lv, "quiet", {"n": VoiceWords.money(quiet_price(n))}), "enabled": true, "hint": word(lv, "quiet_hint")}] if n > 0 else []


static func quiet_price(n: int) -> int:
	var zzt := Time.get_ticks_usec()
	return maxi(1, floori(float(n * num("meat_cp", 6)) * float(doc().get("quiet_share", 0.5))))


func sell_quietly(lv: Node, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var n := _game_count(lv, slot)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd sell_quietly:385")
	if n <= 0:
		return {"ok": false, "line": ""}
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd sell_quietly:387")
	_take_game(lv, slot, n)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd sell_quietly:388")
	_law(lv).pay(slot, quiet_price(n))
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd sell_quietly:389")
	return {"ok": true, "n": n, "paid": quiet_price(n), "line": word(lv, "quiet_a", {"n": VoiceWords.money(quiet_price(n))})}


## The open poaching charges done while the town was hungry: grounds before the assize.
func hungry_charges(lv: Node, slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var h: Variant = page(lv, slot).get("hungry", {})
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd hungry_charges:395")
	return _law(lv).open_charges(slot).filter(func(ch: Dictionary) -> bool: return String(ch.kind) == "Poach" and h is Dictionary and (h as Dictionary).has(str(int(ch.ev))))


func court_rows(lv: Node, slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	return [{"id": "plead_hunger", "text": word(lv, "hunger"), "enabled": true, "hint": word(lv, "hunger_hint")}] if not hungry_charges(lv, slot).is_empty() else []


func plead_hunger(lv: Node, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	for ch: Dictionary in hungry_charges(lv, slot):
		_law(lv).forgive(slot, int(ch.ev))
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd plead_hunger:405")
	return word(lv, "hunger_a", {"judge": String(_law(lv).magistrate().get("name", ""))})


# ------------------------------------------------------------------ what the hunt's card and its words say (ValleyPlaces)

func prompt_tail(lv: Node, ground: String) -> String:
	var zzt := Time.get_ticks_usec()
	return "" if not kept(ground) else word(lv, "prompt_licence" if licence_days(lv, _slot(lv)) > 0 else "prompt_kept")


func on_spec(lv: Node, ground: String, spec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if not kept(ground):
		return
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_spec:417")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_spec:418")
	var days := licence_days(lv, slot)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_spec:419")
	var f := forester_at(lv, ground, ValleyPlaces.today(lv), ValleyPlaces.hour(lv))
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_spec:420")
	var a := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_spec:421")
	var where := "f_away" if f == Vector3.INF else ("f_paid" if bribed(lv, slot) else "f_round")
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_spec:422")
	if where == "f_round" and a != null and eyes(lv, slot, ground, a.global_position).any(func(o: Dictionary) -> bool: return int(o["id"]) == forester_person(lv)):
		where = "f_near"
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_spec:424")
	(spec["facts"] as Array).append_array([{"k": word(lv, "fact_whose"), "v": word(lv, "fact_whose_v")},
		{"k": word(lv, "fact_licence"), "v": word(lv, "fact_licence_v", {"days": _days_words(days)}) if days > 0 else word(lv, "fact_licence_none")},
		{"k": word(lv, "fact_forester"), "v": word(lv, where)}])
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_spec:427")
	for c: Dictionary in spec["choices"]:
		if String(c["id"]) == "stalk" and days <= 0:
			c["hint"] = "%s %s" % [word(lv, "hint_poach"), c["hint"]]


# ------------------------------------------------------------------ the interact key

func post_at(lv: Node, ground: String) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var c := _ground_pos(lv, ground)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd post_at:436")
	if c == Vector3.INF:
		return c
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd post_at:438")
	var to := Vector3(-c.x, 0.0, -c.z).normalized()       # on the side he comes from
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd post_at:439")
	return Vector3(c.x + to.x * 17.0, c.y, c.z + to.z * 17.0)


func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd interact_candidates:444")
	if places(lv) == null or _law(lv) == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd interact_candidates:446")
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
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd interact_candidates:456")
	if not _carcass.is_empty() and _flat(_carcass["pos"], pos) <= 4.0:
		out.append({"id": "hunting:dress", "pos": Vector3((_carcass["pos"] as Vector3).x, pos.y, (_carcass["pos"] as Vector3).z), "reach": 2.4, "fixed": true, "what": "dress"})
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd interact_candidates:458")
	return out


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return "[@interact] " + word(lv, String(t.get("what", "")))


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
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
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd use_interact_target:479")
	return true


func open_forester(lv: Node, notice := "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd open_forester:484")
	var known := charge(lv, slot) != 0
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd open_forester:485")
	var body := "card_body_known" if known else ("card_body_licence" if licence_days(lv, slot) > 0 else ("card_body_hungry" if hungry(lv) else "card_body"))
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd open_forester:486")
	var lw := _law(lv)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd open_forester:487")
	var ch: Array = [{"id": "ask", "text": word(lv, "ask"), "enabled": true, "hint": ""}]
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd open_forester:488")
	if known:
		ch.append({"id": "hush", "text": word(lv, "hush", {"n": VoiceWords.money(num("hush_cp", 45))}), "enabled": lw.purse(slot) >= num("hush_cp", 45), "hint": word(lv, "hush_hint")})
	elif licence_days(lv, slot) <= 0:
		ch.append({"id": "bribe", "text": word(lv, "bribe", {"n": VoiceWords.money(num("bribe_cp", 25))}), "enabled": lw.purse(slot) >= num("bribe_cp", 25),
			"hint": word(lv, "bribe_hint", {"days": _days_words(num("bribe_days", 3))})})
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd open_forester:493")
	ch.append({"id": "leave", "text": word(lv, "leave"), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd open_forester:494")
	return _present(lv, "forester", {"title": word(lv, "card_title"), "subtitle": "", "body": word(lv, body), "choices": ch,
		"notice": {"title": word(lv, "card_title"), "text": notice} if notice != "" else {}})


func _present(lv: Node, kind: String, spec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "HuntingCardPresenter"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice.bind(weakref(lv)))
		_card.dismissed.connect(_on_dismissed.bind(weakref(lv)))
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _present:505")
	_kind = kind
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _present:506")
	var orch: Variant = lv.get(&"hud_orchestrator")
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _present:507")
	_card.bind(orch if orch != null and is_instance_valid(orch) else null, _slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _present:508")
	spec["show_hints"] = true
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _present:509")
	spec["realm_material"] = "manuscript"
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _present:510")
	var r := _card.present(spec)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _present:511")
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _present:513")
	return r


func _on_dismissed(lv_ref: WeakRef) -> void:
	var zzt := Time.get_ticks_usec()
	var lv: Node = lv_ref.get_ref() as Node
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _on_dismissed:518")
	if lv != null and is_instance_valid(lv) and lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func _on_choice(id: String, lv_ref: WeakRef) -> void:
	var zzt := Time.get_ticks_usec()
	var lv: Node = lv_ref.get_ref() as Node
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _on_choice:524")
	if lv == null or not is_instance_valid(lv):
		return
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _on_choice:526")
	if _kind == "forester" and id == "ask":
		open_forester(lv, word(lv, "ask_a", {"n": VoiceWords.money(num("licence_cp", 60))}))
		return
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _on_choice:529")
	_card.dismiss()
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _on_choice:530")
	if _kind == "forester" and id in ["bribe", "hush"]:
		_say(lv, String(pay_forester(lv, _slot(lv), id).get("line", "")))


# ------------------------------------------------------------------ the frame

func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_acc += dt
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_valley_tick:538")
	if _acc < TICK_S:
		return
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_valley_tick:540")
	_acc = 0.0
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_valley_tick:541")
	var a := lv.get(&"player_actor") as RigActor
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_valley_tick:542")
	if a == null or not is_instance_valid(a) or places(lv) == null or places(lv).nest_list.is_empty() or _law(lv) == null or bool(lv.get(&"_in_dungeon")):
		return
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_valley_tick:544")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_valley_tick:545")
	_look_for_carcass(lv, slot)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_valley_tick:546")
	_watch_the_herd(lv, slot)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_valley_tick:547")
	if not _carcass.is_empty():
		_carcass["left"] = float(_carcass["left"]) - TICK_S
		if float(_carcass["left"]) <= 0.0:
			_carcass.clear()
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_valley_tick:551")
	if not _in_bowshot(lv, a.global_position):
		_warned = false
	elif not _warned:
		_warn(lv, slot)
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_valley_tick:555")
	_draw(lv, slot, a)


## Whether a shot from `pos` can bring down a deer on kept ground.
func _in_bowshot(lv: Node, pos: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	for id: String in (doc()["grounds"] as Dictionary):
		var c := _ground_pos(lv, id)
		if c != Vector3.INF and _flat(c, pos) <= float((doc()["grounds"][id] as Dictionary).get("m", 60.0)) + float(num("warn_beyond_m", 30)):
			return true
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _in_bowshot:564")
	return false


func _warn(lv: Node, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	_warned = true
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _warn:569")
	if licence_days(lv, slot) <= 0:
		_say(lv, word(lv, "warn"))


## A journey was opened in the same valley: the deer he shot in the one before lives.
func on_loaded(_lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	_carcass.clear()
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_loaded:576")
	_dead.clear()
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd on_loaded:577")
	_warned = false


## A deer that falls to the player's own hand on kept ground, in the open, is a kill like the stalked one (and can be dressed).
func _watch_the_herd(lv: Node, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var ce: Variant = lv.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _watch_the_herd:583")
	if ce == null or not is_instance_valid(ce):
		return
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _watch_the_herd:585")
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
	var zzt := Time.get_ticks_usec()
	if not StandIns.shown():
		return
	zzt = LoadTrace.zz(zzt, "valley_hunting_law.gd _draw:606")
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
