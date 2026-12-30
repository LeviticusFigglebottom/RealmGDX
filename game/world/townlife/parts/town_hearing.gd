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
## was begun. Kept in TownLifeLog.part(slot, "hearing"): told {sid: day}, said {sid: {day, case, side, a, b}}. MULTIPLAYER_READY.

const _ThemeData = preload("res://themes/theme_data.gd")
const SUB := "towns/hearing.json"
const PART := "hearing"
const NOTICE := "realm_seat"
const POLL_S := 1.0
const SEATS_S := 12.0                   # how often the Chronicle is asked who has a capital here
const STEP_M := 1.7                     # the ruler before their door
const REACH_M := 4.2

static var planted := ""                # tests only: "deaf": nobody tells him; "alone": nobody comes; "everywhere": every place is a seat

var _seats: Dictionary = {}             # sid -> {realm, house, door, face, rec, hall}
var _seats_t := 0.0
var _of := 0
var _t := 0.0
var _stand: StandIns = null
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


## The quarrel of the place for one who had his last say on `last_day` (-1: never): another one each time.
static func case_of(sid: String, seed_v: int, last_day: int, had: String) -> Dictionary:
	var all: Array = doc()["cases"]
	var i := posmod(int(RealmRng.hash_string("hearing|%d|%s|%d" % [seed_v, sid, last_day]) & 0x7fffffff), all.size())
	return all[i] if String(all[i]["id"]) != had else all[(i + 1) % all.size()]


## What he is told as he walks in: `f` {town, houses, realm, ruler, hall}, the hour, whether anybody is heard today.
static func arrival(f: Dictionary, hour: float, held: bool) -> String:
	var d := doc()
	var out := word("arrive", f)
	if String(f["ruler"]) == "":
		return out + " " + word("empty", f)
	var key := "tomorrow" if not held or hour >= float(d["until"]) else "now" if hour >= float(d["hour"]) else "later"
	return out + " " + word(key, f.merged({"from": TownSights.number(int(d["hour"]))}))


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
			if "s%d" % int(rec.get("settlement_id", 0)) != sid or rec.has("of") or not (String(rec.get("tier", "")) in SeatPlan.SMALL):
				continue
			for h: Dictionary in rec["buildings"]:
				if String(h["id"]) == String(b["building_id"]):
					var door: Vector2 = h["door"]
					_seats[sid] = {"realm": r, "biz": b, "door": door, "face": (door - (h["pos"] as Vector2)).normalized(), "rec": rec, "hall": String(b["name"])}
	return _seats


func facts(tl: TownLife, lv: Node, sid: String) -> Dictionary:
	var e: Dictionary = seats(tl, lv)[sid]
	return {"town": String(tl.town_of(lv, sid).get("name", "")), "houses": TownSights.number((e["rec"]["buildings"] as Array).size()), "realm": String(e["realm"]["name"]),
		"ruler": String(e["realm"].get("leader_name", "")), "hall": String(e["hall"])}


func held(tl: TownLife, lv: Node, sid: String) -> bool:
	var now := tl.crises_at(lv, sid)
	return planted != "alone" and String(seats(tl, lv)[sid]["realm"].get("leader_name", "")) != "" and not (doc()["off"] as Array).any(func(c: Variant) -> bool: return now.has(String(c)))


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
		var row := [int(doc()["hour"]), int(doc()["until"]), "rite", String(me._seats[sid]["biz"]["building_id"])]
		var his: Array = out.get_or_add(String(those[i]["id"]), [])
		if i < 2:
			his.append(row)
		else:
			his.push_front(row)
	return out


func open_now(tl: TownLife, lv: Node, sid: String) -> bool:
	var h := TownLife.hour_of(lv)
	return h >= float(doc()["hour"]) and h < float(doc()["until"]) and held(tl, lv, sid) and _those(tl, lv, sid).size() >= 2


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
		if far <= float(rec.get("radius", 60.0)) and planted != "deaf":
			_tell(t, lv, sid)


func _tell(tl: TownLife, lv: Node, sid: String) -> void:
	var told: Dictionary = TownLifeLog.of(lv.get(&"session")).part(TownLife._slot(lv), PART).get_or_add("told", {})
	if told.has(sid):
		return
	var text := arrival(facts(tl, lv, sid), TownLife.hour_of(lv), held(tl, lv, sid))
	var fh := lv.get_node_or_null(ValleyFirstHour.NODE_NAME) as ValleyFirstHour
	if fh != null and not fh.may_show(text, NOTICE):          # it waits here for its turn: if he goes, it is told the next time
		return
	told[sid] = TownLife.today(lv)
	last = {"did": "told", "sid": sid, "text": text}
	ValleyFirstHour.tell(lv, text, NOTICE, 7.0)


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
		return
	var at := _ruler_at(sid)
	var face: Vector2 = _seats[sid]["face"]
	var y := float(_seats[sid]["rec"].get("ground_y", 0.0))
	var look: Dictionary = doc()["look"]
	_stand.person(id, {"role": StringName(String(look["role"])), "wealth": StringName(String(look["wealth"])), "culture": StringName(String(tl.town_of(lv, sid).get("culture", _seats[sid]["rec"].get("culture", "")))),
		"person_seed": absi(int(_seats[sid]["realm"].get("leader", 1))) % 1000003}, StandIns.low_ground(lv.get(&"world") as Object, Vector3(at.x, y, at.y)), atan2(face.x, face.y))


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


func _case(lv: Node, sid: String) -> Dictionary:
	var s := _said(lv, sid)
	return case_of(sid, TownLife._seed(lv.get(&"session")), int(s.get("day", -1)), String(s.get("case", "")))


func _names(tl: TownLife, lv: Node, sid: String) -> Dictionary:
	var two := _those(tl, lv, sid)
	return facts(tl, lv, sid).merged({"a": String(two[0]["name"]), "b": String(two[1]["name"])})


func _page(tl: TownLife, lv: Node, sid: String, first: String) -> void:
	if not seats(tl, lv).has(sid) or not open_now(tl, lv, sid):
		tl.put_down()
		return
	var v := _names(tl, lv, sid)
	var rows: Array = []
	var body := first
	if first == "" and _asks(lv, sid):
		var c := _case(lv, sid)
		body = TownModel.fill(String(c["body"]), v) + "\n\n" + word("ask", v)
		for k: String in ["say_a", "say_b", "neither"]:
			rows.append({"id": PART + ":" + k, "text": TownModel.fill(String(c[k]), v), "enabled": true, "hint": word("hint")})
	elif first == "":
		body = word("done", v)
	rows.append({"id": PART + ":court", "text": word("court"), "enabled": true, "hint": word("court_hint")})
	rows.append({"id": "leave", "text": word("leave"), "enabled": true, "hint": ""})
	tl.open_part_page(lv, {"bid": PART + ":" + sid, "sid": sid, "kind": "", "name": "", "keeper": ""}, PART,
		{"title": v["ruler"], "subtitle": word("subtitle", v), "body": body, "facts": [], "choices": rows, "show_hints": true})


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
	if not (k in ["say_a", "say_b", "neither"]) or not _asks(lv, sid) or not open_now(t, lv, sid):
		return {"ok": false, "text": ""}
	var c := _case(lv, sid)
	var v := _names(t, lv, sid)
	var side := String({"say_a": "a", "say_b": "b", "neither": "none"}[k])
	(TownLifeLog.of(lv.get(&"session")).part(TownLife._slot(lv), PART).get_or_add("said", {}) as Dictionary)[sid] = {"day": TownLife.today(lv), "case": String(c["id"]), "side": side, "a": v["a"], "b": v["b"], "ruler": v["ruler"]}
	var st := t.state_of(lv, hall)
	t._pass_time(lv, 15)
	t.apply_effects(lv, hall, st, [{"fame": 3 if side == "none" else 2}, {"friend": 3}])
	TownLifeLog.of(lv.get(&"session")).set_biz(TownLife._slot(lv), String(hall["bid"]), st)
	_remember(lv, sid, side)
	var text := TownModel.fill(String(c[side]), v)
	last = {"did": "said", "sid": sid, "side": side, "text": text}
	_page(t, lv, sid, text)
	return {"ok": true, "text": text}


## Both think of him what they have cause to, where they are people of the store already or are made so by it.
func _remember(lv: Node, sid: String, side: String) -> void:
	var d: ValleyDeeds = lv.get(&"session").get(&"deeds") as ValleyDeeds
	if d == null or d.store == null:
		return
	var two: Array = _seats[sid].get("people", [])
	var me := d.person_of(TownLife._slot(lv))
	for i in mini(2, two.size()):
		var them := d.person_by_key(String(two[i]["id"]))
		if them != 0:
			d.store.nudge_rel(them, me, 15 if side == "none" else 60 if side == "ab"[i] else -45)


# ------------------------------------------------------------------ what is said of it afterwards

func about_more(_tl: Object, lv: Node, sid: String) -> Array:
	var s := _said(lv, sid)
	if s.is_empty() or TownLife.today(lv) == int(s["day"]) or TownLife.today(lv) - int(s["day"]) > int(doc()["told_days"]):
		return []
	for c: Dictionary in doc()["cases"]:
		if String(c["id"]) == String(s["case"]):
			return [TownModel.fill(String(c["after_" + String(s["side"])]), s)]
	return []
