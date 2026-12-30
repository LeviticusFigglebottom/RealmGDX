class_name TownHearing
extends RefCounted
## Cloud CT part "hearing" (docs/cloud/ct/FIRST_SEAT.md): a village or a town that is a realm's capital today must be met as the seat of that realm the
## first time he walks in. Three things, in the order he meets them:
##   told    once, as he comes onto its ground: whose seat it is, who rules, and when they hear people (ValleyFirstHour.tell)
##   seen    from ten to two the ruler stands before the court's own door (TownCourt.house), two neighbours who quarrel and some who listen in a half
##           ring before them: real people of the place, called there as to its custom (SettlementCrowd.keep_customs, TownCharacter's call)
##   asked   the key: he is nobody's cousin here, so who is right? One of three answers, once in `every` days; both remember it, the keepers speak of it,
##           and from the same card he goes on to the court's page
## Which realm and who rules is read live: where the capital goes, the hearing goes. No draws: who quarrels and about what follows the seed, the place and the day it
## was begun. Kept in TownLifeLog.part(slot, "hearing"): told {sid: day}, said {sid: {day, case, side, a, b, ..}}, heard {case id: how often}. MULTIPLAYER_READY.

const _ThemeData = preload("res://themes/theme_data.gd")
const SUB := "towns/hearing.json"
const PART := "hearing"
const NOTICE := "realm_seat"
const POLL_S := 1.0
const SEATS_S := 12.0                   # how often the Chronicle is asked who has a capital here
const STEP_M := 1.7                     # the ruler before their door
const REACH_M := 4.2

static var planted := ""                # tests only: "deaf": nobody tells him; "alone": nobody comes; "anything": a quarrel need not be true of the place

var _seats: Dictionary = {}             # sid -> {realm, house, door, face, rec, hall}
var _seats_t := 0.0
var _of := 0
var _t := 0.0
var _stand: StandIns = null
var _cloth: Dictionary = {}             # sid -> the realm's banner beside the ruler (RealmArms)
var _pair: Dictionary = {}              # sid -> [a, b]: the two who quarrel before the door now, of those who came
var last := {}                          # what was last told or said (tests)


static func doc() -> Dictionary:
	return _ThemeData.int_table(SUB)


static func word(key: String, v: Dictionary = {}) -> String:
	return TownModel.fill(String((doc()["words"] as Dictionary)[key]), v)


static func of(tl: TownLife) -> TownHearing:
	return tl.handlers.get(PART, null) as TownHearing


# ------------------------------------------------------------------ pure: whose quarrel, and about what

## The people who come: [a, b, listeners ..] as rows of the cast: grown, of different houses, who keep no house of business and no watch, the
## nearest to `at` first. Fewer than two: nobody is heard.
static func people(cast: Dictionary, buildings: Array, businesses: Array, at: Vector2, crowd: int) -> Array:
	var busy := {}
	for b: Dictionary in businesses:
		for s: Variant in b.get("staff", []):
			busy[String((s as Dictionary).get("name", ""))] = true
		busy[String(b.get("keeper", ""))] = true
	var far := {}
	for h: Dictionary in buildings:
		far[String(h["id"])] = (h.get("door", h["pos"]) as Vector2).distance_to(at)
	var rows: Array = []
	for r: Dictionary in cast.get("residents", []):
		if String(r.get("age_band", "")) in ["adult", "elder"] and not r.has("watch") and not r.has("visitor") and not busy.has(String(r["name"])) and far.has(String(r.get("home", ""))):
			rows.append([int(float(far[r["home"]]) * 10.0), String(r["id"]), r])
	rows.sort()
	var out: Array = []
	for x: Array in rows:                      # two of two houses first
		if out.size() < 2 and not out.any(func(o: Dictionary) -> bool: return o["home"] == x[2]["home"]):
			out.append(x[2])
	if out.size() < 2:
		return []
	for x2: Array in rows:
		if out.size() < 2 + crowd and not out.has(x2[2]):
			out.append(x2[2])
	return out


## Does the place of truths `t` (truths) have what the quarrel is about?
static func fits(c: Dictionary, t: Dictionary) -> bool:
	var needs: Dictionary = c.get("needs", {})
	for k: String in needs:
		match k:
			"near_m":
				if float(t.get("apart_m", INF)) > float(needs[k]):
					return false
			"kinds":
				if not (needs[k] as Array).any(func(x: String) -> bool: return (t.get("kinds", []) as Array).has(x)):
					return false
			"lacks":
				if not t.has("kinds") or (t["kinds"] as Array).has(needs[k]):
					return false
			"niches":
				if not (needs[k] as Array).has(String(t.get("niche", ""))):
					return false
			"water":
				if not bool(t.get("water", false)):
					return false
			"foe", "ware", "custom":
				if String(t.get(k, "")) == "":
					return false
			_:
				return false
	return true


## The quarrel of the place for one who had his last say on `last_day` (-1: never): one that is true there (`t`), of those he heard least in this
## journey (`heard`: id -> how often), one in `hard_in` without a good answer. {} where nothing fits.
static func case_of(sid: String, seed_v: int, last_day: int, t: Dictionary, heard: Dictionary) -> Dictionary:
	var h := int(RealmRng.hash_string("hearing|%d|%s|%d" % [seed_v, sid, last_day]) & 0x7fffffff)
	var fit: Array = (doc()["cases"] as Array).filter(func(c: Dictionary) -> bool: return planted == "anything" or fits(c, t))
	@warning_ignore("integer_division")
	var hard := (h / 64) % int(doc()["hard_in"]) == 0
	var of_kind := fit.filter(func(c: Dictionary) -> bool: return bool(c.get("hard", false)) == hard)
	if of_kind.is_empty():
		of_kind = fit
	var least := 1 << 30
	for c: Dictionary in of_kind:
		least = mini(least, int(heard.get(String(c["id"]), 0)))
	var fresh := of_kind.filter(func(c: Dictionary) -> bool: return int(heard.get(String(c["id"]), 0)) == least)
	return fresh[h % fresh.size()] if not fresh.is_empty() else {}


## The words of a governor's hearing stand beside the ruler's as gov_...: the same rite, in somebody else's name.
static func _key(f: Dictionary, key: String) -> String:
	if bool(f.get("acting", false)) and (doc()["words"] as Dictionary).has("acting_" + key):
		return "acting_" + key
	return "gov_" + key if bool(f.get("gov", false)) and (doc()["words"] as Dictionary).has("gov_" + key) else key


## What he is told as he walks in: `f` {town, houses, realm, ruler, hall}, the hour, whether anybody is heard today.
static func arrival(f: Dictionary, hour: float, held: bool) -> String:
	var d := doc()
	var out := word(_key(f, "arrive"), f)
	if String(f["ruler"]) == "":
		return out + " " + word(_key(f, "empty"), f)
	var key := "tomorrow" if not held or hour >= float(d["until"]) else "now" if hour >= float(d["hour"]) else "later"
	return out + " " + word(key, f.merged({"from": TownSights.number(int(d["hour"]))}))


## The same names with the first names beside them: nobody says a neighbour's whole name three times.
static func with_first(v: Dictionary) -> Dictionary:
	var out := v.duplicate()
	for k: String in ["a", "b", "ruler"]:
		out[k + "1"] = String(v.get(k, "")).get_slice(" ", 0)
	return out


# ------------------------------------------------------------------ which places are seats today

func seats(tl: TownLife, lv: Node) -> Dictionary:
	var s: Object = lv.get(&"session")
	if _of == s.get_instance_id() and _seats_t > 0.0:
		return _seats
	_of = s.get_instance_id()
	_seats_t = SEATS_S
	_seats = {}
	for b: Dictionary in tl.businesses(lv):
		var sid := String(b["sid"])
		if sid == TownLife.VALLEY_SID or _seats.has(sid) or not (String(b["kind"]) in (TownCourt.doc()["at"] as Array)):
			continue
		var r := TownCourt.court_of(tl, lv, b)
		if r.is_empty():
			continue
		for rec: Dictionary in TownCourt._records(lv):
			if "s%d" % int(rec.get("settlement_id", 0)) != sid or rec.has("of") or not (r.has("gov") or String(rec.get("tier", "")) in SeatPlan.SMALL):
				continue
			for h: Dictionary in rec["buildings"]:
				if String(h["id"]) == String(b["building_id"]):
					var door: Vector2 = h["door"]
					_seats[sid] = {"realm": r, "biz": b, "door": door, "face": (door - (h["pos"] as Vector2)).normalized(), "rec": rec, "hall": String(b["name"])}
	return _seats


func facts(tl: TownLife, lv: Node, sid: String) -> Dictionary:
	var e: Dictionary = seats(tl, lv)[sid]
	return {"town": String(tl.town_of(lv, sid).get("name", "")), "houses": TownSights.number((e["rec"]["buildings"] as Array).size()), "realm": String(e["realm"]["name"]),
		"ruler": String(TownCourt.sits(e["realm"])["name"]), "lord": String(e["realm"].get("leader_name", "")), "gov": (e["realm"] as Dictionary).has("gov"), "acting": bool((e["realm"].get("gov", {}) as Dictionary).get("acting", false)), "hall": String(e["hall"])}


func held(tl: TownLife, lv: Node, sid: String) -> bool:
	var now := tl.crises_at(lv, sid)
	return planted != "alone" and String(TownCourt.sits(seats(tl, lv)[sid]["realm"])["name"]) != "" and not (doc()["off"] as Array).any(func(c: Variant) -> bool: return now.has(String(c)))


func _those(tl: TownLife, lv: Node, sid: String) -> Array:
	var e: Dictionary = seats(tl, lv)[sid]
	if not e.has("people"):
		var crowd := SettlementTalk.crowd_of(lv)
		var cast := {}
		for tw: SettlementCrowd.Town in (crowd.towns if crowd != null else []):
			if String(tw.rec["id"]) == String(e["rec"]["id"]):
				cast = tw.cast
		if cast.is_empty():
			return []
		e["people"] = people(cast, e["rec"]["buildings"], tl.businesses(lv).filter(func(b: Dictionary) -> bool: return String(b["sid"]) == sid), e["door"], int(doc()["crowd"]))
	return e["people"]


## Their hours, for TownCharacter to call them with the place's custom: `with`, those of the custom, and those of the hearing beside them.
static func hours(tl: TownLife, lv: Node, sid: String, with: Dictionary) -> Dictionary:
	var me := of(tl)
	if me == null or not me.seats(tl, lv).has(sid) or not me.held(tl, lv, sid):
		return with
	var out := with.duplicate(true)
	var those := me._those(tl, lv, sid)
	for i in those.size():                       # of two rows for one hour the later holds: the two who quarrel stay, a listener goes to the custom
		var row := [int(doc()["called"]), int(doc()["until"]), "rite", String(me._seats[sid]["biz"]["building_id"])]
		var his: Array = out.get_or_add(String(those[i]["id"]), [])
		if i < 2:
			his.append(row)
		else:
			his.push_front(row)
	return out


func open_now(tl: TownLife, lv: Node, sid: String) -> bool:
	var h := TownLife.hour_of(lv)
	return h >= float(doc()["hour"]) and h < float(doc()["until"]) and held(tl, lv, sid) and _those(tl, lv, sid).size() >= 2


## Who of those that were called stands before the door now, the nearest neighbours first.
func present(tl: TownLife, lv: Node, sid: String) -> Array:
	var those := _those(tl, lv, sid)
	var crowd := SettlementTalk.crowd_of(lv)
	var out: Array = []
	for tw: SettlementCrowd.Town in (crowd.towns if crowd != null else []):
		if String(tw.rec["id"]) != String(_seats[sid]["rec"]["id"]):
			continue
		for x: Dictionary in those:
			var a: SettlementCrowd.Agent = tw.by_key.get(String(x["id"]), null)
			if a != null and a.phase == SettlementCrowd.PH_AT and a.place_kind == "rite" and a.pos2.distance_to(_seats[sid]["door"]) < 6.0:
				out.append(x)
	return out


## The two who quarrel, of those who came: a neighbour whom the bread queue or a hedge kept is not waited for. They stay the two while both stand there.
## [] while there are no two of two houses.
func two(tl: TownLife, lv: Node, sid: String) -> Array:
	var here := present(tl, lv, sid)
	var ids := here.map(func(x: Dictionary) -> String: return String(x["id"]))
	var was: Array = _pair.get(sid, [])
	if was.size() == 2 and was.all(func(x: Dictionary) -> bool: return ids.has(String(x["id"]))):
		return was
	_pair[sid] = first_two(here)
	return _pair[sid]


static func first_two(here: Array) -> Array:
	for x: Dictionary in here:
		if String(x["home"]) != String(here[0]["home"]):
			return [here[0], x]
	return []


func _ruler_at(sid: String) -> Vector2:
	return (_seats[sid]["door"] as Vector2) + (_seats[sid]["face"] as Vector2) * STEP_M


# ------------------------------------------------------------------ on the frame

func tick(tl: Object, lv: Node, dt: float) -> void:
	_t -= dt
	_seats_t -= dt
	if _t > 0.0 or bool(lv.get(&"_in_dungeon")) or SettlementServices.design_of(lv) == null:
		return
	_t = POLL_S
	var t := tl as TownLife
	var a: Variant = lv.get(&"player_actor")
	if not (a is Node3D) or not is_instance_valid(a) or not (a as Node3D).is_inside_tree():
		return
	var p := Vector2((a as Node3D).global_position.x, (a as Node3D).global_position.z)
	for sid: String in seats(t, lv):
		var rec: Dictionary = _seats[sid]["rec"]
		var far := p.distance_to(rec["pos"])
		_show(t, lv, sid, far < 160.0 and open_now(t, lv, sid))
		var way_in := (rec.get("arrival", rec["pos"]) as Vector2).distance_to(rec["pos"])      # a town built as a cross is entered beyond its radius
		if far <= maxf(float(rec.get("radius", 60.0)), way_in) + 2.0 and planted != "deaf":
			_tell(t, lv, sid)


func _tell(tl: TownLife, lv: Node, sid: String) -> void:
	var told: Dictionary = TownLifeLog.of(lv.get(&"session")).part(TownLife._slot(lv), PART).get_or_add("told", {})
	if told.has(sid) or not ThemeTown.offers("notice:" + NOTICE):
		return
	var text := arrival(facts(tl, lv, sid), TownLife.hour_of(lv), held(tl, lv, sid))
	var fh := lv.get_node_or_null(ValleyFirstHour.NODE_NAME) as ValleyFirstHour
	if fh != null and not _may_tell(fh, text):                # it waits here for its turn: if he goes, it is told the next time
		return
	told[sid] = TownLife.today(lv)
	var sf: Variant = lv.get(&"session").get(&"surfaces")
	if sf is Object:                                         # the journal calls the place by the court's own name (TownCourt.title_of), as the map does
		(sf as Object).call(&"submit", TownLife._slot(lv), &"add_journal", {"kind": &"town", "title": TownCourt.title_of(_seats[sid]["realm"]), "body": text})
		(sf as Object).call(&"flush")
	last = {"did": "told", "sid": sid, "text": text}
	if fh != null:
		fh._show(text, NOTICE, 7.0)                          # it has had its turn above; offered again it would only be queued
	else:
		ValleyFirstHour.tell(lv, text, NOTICE, 7.0)


## Whose seat he walks into is THE notice of this arrival, not news beside it: it may be the second of the two an arrival shows (first_hour.json
## `arrival_doc`: one paced, one of his own act), never a third. Where more has come already (his own acts always speak), it waits for a quiet window.
## In the journey's first hour it waits as everything does.
func _may_tell(fh: ValleyFirstHour, text: String) -> bool:
	if fh.may_show(text, NOTICE):
		return true
	var quiet := fh.shown.is_empty() or fh.now_min() - int(fh.shown[-1]) >= int(fh._r("window_min", 10))
	return fh.played_min() >= int(fh._r("first_hour_min", 60)) and fh.arriving() and (fh.shown_since_arrival < 2 or quiet)


## The ruler before their door, while people are heard.
func _show(tl: TownLife, lv: Node, sid: String, on: bool) -> void:
	if not is_instance_valid(_stand):
		if not on:
			return
		_stand = StandIns.make(lv, "RulerAtTheDoor")
	var id := "ruler:" + sid
	if on == _stand.has_person(id):
		return
	if not on:
		_stand.drop_person(id)
		if is_instance_valid(_cloth.get(sid)):
			(_cloth[sid] as Node).queue_free()
		_cloth.erase(sid)
		return
	var at := _ruler_at(sid)
	var face: Vector2 = _seats[sid]["face"]
	var y := float(_seats[sid]["rec"].get("ground_y", 0.0))
	var look: Dictionary = doc()["gov_look" if (_seats[sid]["realm"] as Dictionary).has("gov") else "look"]
	_stand.person(id, {"role": StringName(String(look["role"])), "wealth": StringName(String(look["wealth"])), "culture": StringName(String(tl.town_of(lv, sid).get("culture", _seats[sid]["rec"].get("culture", "")))),
		"person_seed": absi(int(TownCourt.sits(_seats[sid]["realm"])["id"])) % 1000003}, StandIns.low_ground(lv.get(&"world") as Object, Vector3(at.x, y, at.y)), atan2(face.x, face.y))
	var arms := ValleyLife.of(lv).provider("realm_arms") as RealmArms
	if arms != null:
		var by := at + Vector2(-face.y, face.x) * 1.9 - face * 0.6
		var n := arms.standard(lv.get(&"session").get(&"chronicle"), _seats[sid]["realm"])
		n.name = "Seat_" + sid
		n.transform = Transform3D(Basis(Vector3.UP, atan2(face.x, face.y)), StandIns.low_ground(lv.get(&"world") as Object, Vector3(by.x, y, by.y)))
		_stand.add_child(n)
		_cloth[sid] = n


# ------------------------------------------------------------------ the key

func _said(lv: Node, sid: String) -> Dictionary:
	return (TownLifeLog.of(lv.get(&"session")).part(TownLife._slot(lv), PART).get("said", {}) as Dictionary).get(sid, {})


func _asks(lv: Node, sid: String) -> bool:
	var s := _said(lv, sid)
	return s.is_empty() or TownLife.today(lv) - int(s["day"]) >= int(doc()["every"])


func part_candidates(tl: Object, lv: Node, pos: Vector3) -> Array:
	var at := Vector2(pos.x, pos.z)
	for sid: String in seats(tl as TownLife, lv):
		var c := _ruler_at(sid)
		if at.distance_to(c) <= REACH_M and open_now(tl as TownLife, lv, sid):
			return [{"id": sid, "pos": Vector3(c.x, pos.y, c.y), "reach": REACH_M if _asks(lv, sid) else 2.0, "bias_deg": 40.0 if _asks(lv, sid) else 0.0}]
	return []


func part_prompt(tl: Object, lv: Node, id: String) -> String:
	return word("prompt", facts(tl as TownLife, lv, id)) if seats(tl as TownLife, lv).has(id) else ""


func part_open(tl: Object, lv: Node, id: String) -> void:
	_page(tl as TownLife, lv, id, "")


## What is true of the place and of the two who quarrel: {kinds, niche, water, foe, ware, custom, apart_m}.
func truths(tl: TownLife, lv: Node, sid: String) -> Dictionary:
	var e: Dictionary = seats(tl, lv)[sid]
	var rec: Dictionary = e["rec"]
	if not e.has("true"):
		var out := {"kinds": tl.businesses(lv).filter(func(b: Dictionary) -> bool: return String(b["sid"]) == sid).map(func(b: Dictionary) -> String: return String(b["kind"]))}
		var ch: TownCharacter = TownCharacter.of(tl)
		var c: Dictionary = ch.all(tl, lv).get(sid, {}) if ch != null else {}
		out["niche"] = String(c.get("niche", ""))
		out["custom"] = String(PlaceCharacter.custom_row(String(c.get("custom", ""))).get("clause", ""))
		var wares: Array = TownNiches.niche(out["niche"]).get("wares", []) if String(out["niche"]) != "" else []
		out["ware"] = String(wares[0]) if not wares.is_empty() and not (doc()["not_wares"] as Array).has(out["niche"]) else ""
		var near := TownIdentity.neighbours(tl.town_of(lv, sid), tl.towns(lv), 1)
		out["foe"] = String((near[0] as Dictionary).get("name", "")) if not near.is_empty() else ""
		out["water"] = VillageShape.water_m(SettlementServices.design_of(lv), rec["pos"]) < float(rec.get("radius", 60.0)) + 30.0
		e["true"] = out
	var t: Dictionary = (e["true"] as Dictionary).duplicate()
	var ab: Array = _pair.get(sid, [])
	if ab.size() == 2:
		var at := {}
		for h: Dictionary in rec["buildings"]:
			at[String(h["id"])] = h["pos"]
		if at.has(String(ab[0]["home"])) and at.has(String(ab[1]["home"])):
			t["apart_m"] = (at[String(ab[0]["home"])] as Vector2).distance_to(at[String(ab[1]["home"])])
	return t


func _heard(lv: Node) -> Dictionary:
	return TownLifeLog.of(lv.get(&"session")).part(TownLife._slot(lv), PART).get_or_add("heard", {})


func _case(tl: TownLife, lv: Node, sid: String) -> Dictionary:
	return case_of(sid, TownLife._seed(lv.get(&"session")), int(_said(lv, sid).get("day", -1)), truths(tl, lv, sid), _heard(lv))


func _names(tl: TownLife, lv: Node, sid: String) -> Dictionary:
	var ab: Array = _pair.get(sid, [])
	if ab.size() < 2:                            # nobody quarrels yet: two of those who are still on their way
		var here := present(tl, lv, sid)
		ab = _those(tl, lv, sid).filter(func(x: Dictionary) -> bool: return not here.has(x))
	if ab.size() < 2:
		ab = _those(tl, lv, sid)
	var t := truths(tl, lv, sid)
	return with_first(facts(tl, lv, sid).merged({"foe": t["foe"], "ware": t["ware"], "custom": t["custom"]}).merged({"a": String(ab[0]["name"]), "b": String(ab[1]["name"])}))


func _page(tl: TownLife, lv: Node, sid: String, first: String) -> void:
	if not seats(tl, lv).has(sid) or not open_now(tl, lv, sid):
		tl.put_down()
		return
	var quarrel := two(tl, lv, sid).size() == 2
	var v := _names(tl, lv, sid)
	var rows: Array = []
	var body := first
	if first == "" and _asks(lv, sid) and not quarrel:
		body = word("waits", v)
	elif first == "" and _asks(lv, sid):
		var c := _case(tl, lv, sid)
		body = TownModel.fill(String(c["body"]), v) + "\n\n" + word("ask", v)
		for k: String in ["say_a", "say_b", "neither"]:
			rows.append({"id": PART + ":" + k, "text": TownModel.fill(String(c[k]), v), "enabled": true, "hint": word("hint")})
	elif first == "":
		body = word("done", v)
	rows.append({"id": PART + ":court", "text": word("court"), "enabled": true, "hint": word("court_hint")})
	rows.append({"id": "leave", "text": word("leave"), "enabled": true, "hint": ""})
	tl.open_part_page(lv, {"bid": PART + ":" + sid, "sid": sid, "kind": "", "name": "", "keeper": ""}, PART,
		{"title": v["ruler"], "subtitle": word(_key(v, "subtitle"), v), "body": body, "facts": [], "choices": rows, "show_hints": true})


func choose(tl: Object, lv: Node, biz: Dictionary, id: String) -> Dictionary:
	var t := tl as TownLife
	var sid := String(biz["sid"])
	if not seats(t, lv).has(sid):
		t.put_down()
		return {"ok": false, "text": ""}
	var k := id.trim_prefix(PART + ":")
	var hall: Dictionary = _seats[sid]["biz"]
	if k == "court":
		t._talk = hall
		TownCourt.new()._page(t, lv, _seats[sid]["realm"], "")
		return {"ok": true, "text": ""}
	if not (k in ["say_a", "say_b", "neither"]) or not _asks(lv, sid) or not open_now(t, lv, sid) or (_pair.get(sid, []) as Array).size() < 2:
		return {"ok": false, "text": ""}
	var c := _case(t, lv, sid)
	var v := _names(t, lv, sid)
	var side := String({"say_a": "a", "say_b": "b", "neither": "none"}[k])
	(TownLifeLog.of(lv.get(&"session")).part(TownLife._slot(lv), PART).get_or_add("said", {}) as Dictionary)[sid] = {"day": TownLife.today(lv), "case": String(c["id"]), "side": side, "a": v["a"], "b": v["b"], "ruler": v["ruler"],
		"town": v["town"], "foe": v["foe"], "ware": v["ware"]}
	_heard(lv)[String(c["id"])] = int(_heard(lv).get(String(c["id"]), 0)) + 1
	var hard := bool(c.get("hard", false))
	var st := t.state_of(lv, hall)
	t._pass_time(lv, 15)
	t.apply_effects(lv, hall, st, [{"fame": 1 if hard else 3 if side == "none" else 2}, {"friend": 3}])
	TownLifeLog.of(lv.get(&"session")).set_biz(TownLife._slot(lv), String(hall["bid"]), st)
	_remember(lv, sid, side, hard)
	var text := TownModel.fill(String(c[side]), v)
	last = {"did": "said", "sid": sid, "side": side, "text": text}
	_page(t, lv, sid, text)
	return {"ok": true, "text": text}


## Both think of him what they have cause to, where they are people of the store already or are made so by it.
func _remember(lv: Node, sid: String, side: String, hard: bool) -> void:
	var d: ValleyDeeds = lv.get(&"session").get(&"deeds") as ValleyDeeds
	if d == null or d.store == null:
		return
	var ab: Array = _pair.get(sid, [])
	var me := d.person_of(TownLife._slot(lv))
	for i in mini(2, ab.size()):
		var them := d.person_by_key(String(ab[i]["id"]))
		if them != 0:
			d.store.nudge_rel(them, me, (-15 if hard else 15) if side == "none" else (25 if hard else 60) if side == "ab"[i] else -45)


# ------------------------------------------------------------------ what is said of it afterwards

func about_more(_tl: Object, lv: Node, sid: String) -> Array:
	var s := _said(lv, sid)
	if s.is_empty() or TownLife.today(lv) == int(s["day"]) or TownLife.today(lv) - int(s["day"]) > int(doc()["told_days"]):
		return []
	for c: Dictionary in doc()["cases"]:
		if String(c["id"]) == String(s["case"]):
			return [TownModel.fill(String(c["after_" + String(s["side"])]), with_first(s))]
	return []
