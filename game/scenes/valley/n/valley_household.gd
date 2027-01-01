class_name ValleyHousehold
extends Node
## Lane N, the household (docs/cloud/n/reach/household.md): who comes to his wedding and what they say of it, his children in the flesh, the hours
## of husband or wife and child, an illness and a death. One node beside ValleyFamily, which ticks it; in Belorgard and in a village of the
## country alike. Whoever is of a town walks as its people do: this node only says where the family's day has them (ResidentScheduleTable.bidden,
## SettlementCrowd.bid) and puts the children among them (ValleyResidents.take_in, SettlementCrowd.take_in).
##
## Nothing here has a save section of its own. What must be kept rides in the family's records (FamilyHeirPetsSim, TRVL livelihoods_json), as the
## wedding day does: spouse.{guests, treat, wed_min, told, talk_day, supper_day, ill, ill_last}, child.{sex, bond, play_day}, suitor.late.
## Every draw is RealmRng by world, person and day. Rules without a scene: HouseholdDay.

const NODE_NAME := "ValleyHousehold"
const E := preload("res://people/people_enums.gd")
const TICK_S := 0.5
const SAY_S := 3.2

## Tests only: "alone" (nobody comes to the wedding), "unborn" (a child is a row in the book, as it was), "no_hours" (the family has no hours of
## its own and does not count the days he is away), "behind" (in a village's house nobody stands in the room), "undying" (whoever is due to die gets up), "blabs" (the page tells what he has not heard).
static var planted := ""

static var _by_session := {}         # a journey's session -> the node that keeps its household (household() has only the session)

var host: Node = null
var fam: ValleyFamily = null
var last_line := ""
var _accum := 0.0
var _say: Array = []                 # [[seconds from now, line]] still to be heard
var _town_bid := 0                   # the settlement last told of the family's day
var _town_kids := 0
var _mine: Array = []                # the keys this node has given to the table's `bidden`
var _yard: StandIns = null
var _cradles := ""


static func of(p_host: Node) -> ValleyHousehold:
	var n := p_host.get_node_or_null(NODE_NAME)
	if n is ValleyHousehold:
		return n
	var h := ValleyHousehold.new()
	h.name = NODE_NAME
	h.host = p_host
	h.fam = ValleyFamily.of(p_host)
	p_host.add_child(h)
	var s: Variant = p_host.get(&"session")
	if s is Object:
		_by_session[(s as Object).get_instance_id()] = weakref(h)
	return h


static func find(p_host: Node) -> ValleyHousehold:
	return p_host.get_node_or_null(NODE_NAME) as ValleyHousehold if p_host != null and is_instance_valid(p_host) else null


func _word(key: String, args := {}) -> String:
	return HouseholdDay.word(key, args)


func _live(slot: int) -> Dictionary:
	return fam._live_state(slot)


func spouse(slot: int) -> Dictionary:
	return _live(slot).get("spouse", {})


func hour() -> int:
	return fam.minute_of_day() / 60


# ------------------------------------------------------------------ the tick

func tick(slot: int, dt: float) -> void:
	for s: Array in _say:
		s[0] = float(s[0]) - dt
	while not _say.is_empty() and float(_say[0][0]) <= 0.0:
		last_line = String((_say.pop_front() as Array)[1])
		fam._toast(last_line)
	_accum += dt
	if _accum < TICK_S:
		return
	_accum = 0.0
	_someone_died(slot)
	_word_comes(slot)
	_keep_children(slot)
	_keep_hours(slot)
	_draw_cradles(slot)


## The days from `from` (seen already) to `to`: a child missed him a little, an illness begins, goes on, ends.
func days(slot: int, from: int, to: int) -> void:
	for c: Dictionary in _live(slot).get("children", []):
		c["bond"] = clampi(int(c.get("bond", HouseholdDay.num("day", "bond_start"))) + (to - from) * int(HouseholdDay.num("day", "bond_day")), 0, 100)
	for d in range(maxi(from + 1, to - 60), to + 1):
		var sp := spouse(slot)
		if sp.is_empty():
			return
		var ill: Dictionary = sp.get("ill", {})
		if not ill.is_empty():
			if d >= int(ill["since"]) + int(ill["days"]):
				_illness_ends(slot)
			continue
		if HouseholdDay.falls_ill(fam._seed(), int(sp["npc_id"]), sp, _band(int(sp["npc_id"])), d, "plague" in _crises(slot)):
			fall_ill(slot, d)


func _band(npc: int) -> String:
	var st := fam._store()
	return "elder" if st != null and String((st.call(&"person", npc) as Dictionary).get("age_band", "adult")) == "elder" else "adult"


# ------------------------------------------------------------------ where they live

## The town of `sid`, null for the home town or none.
func _town(sid: int) -> SettlementCrowd.Town:
	var sc := SettlementTalk.crowd_of(host)
	for tw: SettlementCrowd.Town in (sc.towns if sc != null and sid != 0 else []):
		if int(tw.rec.get("settlement_id", 0)) == sid:
			return tw
	return null


## Whoever is, or last was, father or mother of the house beside him: {key, sid (0: Belorgard)}, {} for nobody.
func parent(slot: int) -> Dictionary:
	var st := fam.state(slot)
	var sp: Dictionary = st.get("spouse", {})
	if not sp.is_empty():
		return {"key": String(sp.get("key", "")), "sid": int(sp.get("town", 0))}
	var l := late(slot)
	if not l.is_empty():
		return {"key": String(l["key"]), "sid": int(l["sid"])}
	var hist: Array = st.get("lineage_history", [])
	var before := int((hist[-1] as Dictionary).get("spouse_id", 0)) if not hist.is_empty() else 0
	if before == 0:
		return {}
	return {"key": fam._npc_key(before), "sid": int(fam._suitor(slot, before).get("town", 0))}


## The house the children grow up in: {sid, building} in the country, {sid: 0, lot} at home, {} when there is none.
func house(slot: int) -> Dictionary:
	var p := parent(slot)
	if p.is_empty():
		return {}
	if int(p["sid"]) == 0:
		return {"sid": 0, "lot": fam.home_lot(slot)}
	var tw := _town(int(p["sid"]))
	if tw == null:
		return {}
	var w := fam._home_node() as ValleyWeave
	var bought := w.bought_home(slot) if w != null else {}
	if bought.has("sid") and int(bought["sid"]) == int(p["sid"]):
		return {"sid": int(p["sid"]), "building": String((bought["building"] as Dictionary)["id"])}
	for r: Dictionary in tw.cast["residents"]:
		if String(r["id"]) == String(p["key"]):
			return {"sid": int(p["sid"]), "building": String(r["home"])}
	return {}


func _crises(slot: int) -> Array:
	var p := parent(slot)
	var b := fam.betrothed(slot)
	return _crises_of(int(b.get("town", 0)) if not b.is_empty() else int(p.get("sid", 0)))


func _crises_of(sid: int) -> Array:
	if sid == 0:
		var st := fam._store()
		return Array(st.get(&"town_reasons")) if st != null else []
	var life := ValleyLife.of(host)
	var tl := life.provider("townlife") as TownLife if life != null else null
	return tl.crises_at(host, "s%d" % sid) if tl != null else []


# ------------------------------------------------------------------ the hours

func _keep_hours(slot: int) -> void:
	var away := AwayTown.is_away(host)
	var wed := fam.betrothed(slot)
	var sp := spouse(slot)
	var sid := int(wed.get("town", 0)) if not wed.is_empty() else int(parent(slot).get("sid", 0))
	var sc := SettlementTalk.crowd_of(host)
	if sc != null:
		if _town_bid != 0 and _town_bid != sid:
			sc.bid(_town_bid, {})
		_town_bid = sid
		if sid != 0:
			sc.bid(sid, _country_day(slot, sid, wed, sp))
	var r := fam._residents()
	if r == null or away:
		return
	var want := {} if sid != 0 else _home_day(slot, wed, sp)
	for k: String in _mine:
		if not want.has(k):
			r.table.bidden.erase(k)
	r.table.bidden.merge(want, true)
	_mine = want.keys()


## Whether the vows are for this morning and the neighbours come to them.
func _gathers(slot: int, wed: Dictionary) -> bool:
	return not wed.is_empty() and planted != "alone" and fam.day() > int(wed.get("betrothed_day", 0)) \
		and fam.day() - int(wed["betrothed_day"]) <= int(HouseholdDay.num("wedding", "days"))


func shut(sid: int) -> bool:
	return _crises_of(sid).any(func(c: Variant) -> bool: return String(c) in (HouseholdDay.sec("wedding")["shut"] as Array))


func _feast_hours(sp: Dictionary) -> Array:
	if int(sp.get("wed_day", -1)) != fam.day() or not sp.has("wed_min"):
		return []
	var h := int(sp["wed_min"]) / 60
	return [h, mini(h + 1 + int(HouseholdDay.num("wedding", "feast_h")), 23)]


func _ill_day(sp: Dictionary) -> bool:
	return not (sp.get("ill", {}) as Dictionary).is_empty()


## The family's day in a village: rows for SettlementCrowd.bid.
func _country_day(slot: int, sid: int, wed: Dictionary, sp: Dictionary) -> Dictionary:
	var out := {}
	var w := HouseholdDay.sec("wedding")
	var tw := _town(sid)
	if tw == null:
		return out
	if _gathers(slot, wed):
		for k: String in ([] if shut(sid) else guests(slot)) + [String(wed["key"])]:
			out[k] = [[int(w["from"]), int(w["until"]), "wedding", ""]]
		return out
	var h := house(slot)
	if h.is_empty() or planted == "no_hours":
		return out
	var home := String(h["building"])
	var feast := _feast_hours(sp)
	if not feast.is_empty():
		var inn := _inn_of(tw.rec)
		for k: String in sp.get("guests", []):
			if inn != "":
				out[k] = [[int(feast[0]), int(feast[1]), "inn", inn]]
		out[String(sp["key"])] = [[int(feast[0]), int(feast[1]), "inn", inn]] if inn != "" else [[int(feast[0]), 24, "home", home]]
	elif not sp.is_empty():
		var sup: Array = HouseholdDay.sec("day")["supper"]
		out[String(sp["key"])] = [[int(sup[0]), int(sup[1]), "home", home]]
		if _ill_day(sp):
			var dh: Array = HouseholdDay.sec("illness")["door_hours"]
			out[String(sp["key"])] = [[0, 24, "home", home], [int(dh[0]), int(dh[1]), "step", home]]
	var work := ""
	for r: Dictionary in tw.cast["residents"]:
		if not r.has("of_him") and String(r["id"]) == String(parent(slot).get("key", "")):
			work = String(r["work"])
	for c: Dictionary in _live(slot).get("children", []):
		var pieces := (tw.rec.get("centre_pieces", []) as Array).map(func(p: Dictionary) -> String: return String(p["type"]))
		if stage(c) != "cradle":
			out[child_key(slot, c)] = HouseholdDay.country_hours(stage(c), home, work, pieces, (tw.rec.get("fields", []) as Array).size())
	return out


static func _inn_of(rec: Dictionary) -> String:
	for b: Dictionary in rec.get("buildings", []):
		if String(b.get("role", "")) == "inn":
			return String(b["id"])
	return ""


## The same in Belorgard, for this minute: {store key: {zone, activity}}. A child has its own row of the table (HouseholdDay.town_row).
func _home_day(slot: int, wed: Dictionary, sp: Dictionary) -> Dictionary:
	var out := {}
	var h := hour()
	var w := HouseholdDay.sec("wedding")
	if _gathers(slot, wed):
		_wedding_zone()
		if h >= int(w["from"]) and h < int(w["until"]):
			for k: String in ([] if shut(0) else guests(slot)) + [String(wed["key"])]:
				out[k] = {"zone": "wedding", "activity": "wedding_guest"}
		return out
	if sp.is_empty() or planted == "no_hours":
		return out
	var feast := _feast_hours(sp)
	if not feast.is_empty():
		if h >= int(feast[0]) and h < int(feast[1]):
			for k: String in (sp.get("guests", []) as Array) + [String(sp["key"])]:
				out[k] = {"zone": "inn_tables", "activity": "seated_drinking"}
		return out
	var sup: Array = HouseholdDay.sec("day")["supper"]
	var dh: Array = HouseholdDay.sec("illness")["door_hours"]
	if _ill_day(sp):
		var up := h >= int(dh[0]) and h < int(dh[1])
		# (who lives at the Flagon sits in its hall for those hours: on the stool outside, its door has the key)
		out[String(sp["key"])] = {"zone": "inn_tables", "activity": "bench_sitting"} if up and fam.home_lot(slot) == String(ValleyFamily.sec("home").get("default_lot", "")) \
			else {"zone": "homes", "activity": "seated_home_door" if up else "at_home"}
	elif h >= int(sup[0]) and h < int(sup[1]):
		out[String(sp["key"])] = {"zone": "homes", "activity": "at_home"}
	return out


## The places round the pair on the green: BelorgardPlaces has them while there is a wedding.
func _wedding_zone() -> void:
	var r := fam._residents()
	if r == null or r.places == null or r.places.zones.has("wedding"):
		return
	var c := Vector2(fam.green_pos.x, fam.green_pos.z)
	var ring: Array = []
	for i in 14:
		var at := deg_to_rad(-100.0 + 200.0 * float((i * 3) % 7) / 6.0) if i < 7 else deg_to_rad(-90.0 + 180.0 * float((i * 3) % 7) / 6.0)
		ring.append(c + Vector2(sin(at), cos(at)) * (float(HouseholdDay.num("wedding", "ring_m")) + (0.0 if i < 7 else 1.2)))
	r.places.zones["wedding"] = {"origin": c, "yaw": 0.0, "anchors": {"guest": ring, "pair": ring.map(func(_p: Vector2) -> Vector2: return c)}, "tables": []}


# ------------------------------------------------------------------ the wedding

var _guests := {}                    # "slot:key:day" -> [keys], so that nobody is asked twice who comes


## Who comes: kin of the bride or groom, whoever has met him and does not mind him, then neighbours by draw.
func guests(slot: int) -> Array:
	var wed := fam.betrothed(slot)
	if wed.is_empty() or planted == "alone":
		return []
	var id := "%d:%s:%d" % [slot, wed["key"], int(wed["betrothed_day"])]
	if _guests.has(id):
		return _guests[id]
	var rows: Array = []             # [rank, key]
	var w := HouseholdDay.sec("wedding")
	var sid := int(wed.get("town", 0))
	var store := fam._store()
	var pid := fam._player_person(slot)
	if sid != 0:
		var tw := _town(sid)
		var mem := TownMemory.of(fam._session())
		var hh := ""
		for r: Dictionary in tw.cast["residents"]:
			if String(r["id"]) == String(wed["key"]):
				hh = String(r["household"])
		for r2: Dictionary in tw.cast["residents"]:
			var k := String(r2["id"])
			if k == String(wed["key"]) or r2.has("visitor") or r2.has("watch") or String(r2.get("role", "")) == "innkeep" or _called_away(tw, k, w) or (String(r2.get("age_band", "")) == "child" and String(r2["household"]) != hh):
				continue
			var draw := HouseholdDay.draw(fam._seed(), k, int(wed["betrothed_day"]), 1, 0, 999)
			rows.append([(3000 if String(r2["household"]) == hh else 0) + (1500 if mem != null and mem.knows(slot, sid, String(r2["name"])) >= 0 else 0) + draw, k])
	else:
		var res := fam._residents()
		if res == null or store == null:
			return []
		for a: ValleyResidents.Agent in res.agents:
			var role := String(a.person.get("role", ""))
			if a.key == String(wed["key"]) or a.key in (w["never"] as Array) or role in (w["never_roles"] as Array) or a.key.begins_with("family_"):
				continue
			var p := fam._session().deeds.person_by_key(a.key)
			var op := int(store.call(&"opinion", p, pid)) if p != 0 else 0
			if op < int(w["shy_pm"]) or not TownLives.plan(store.get(&"lives"), a.key, fam.day(), 600).is_empty():
				continue
			var kin := p != 0 and (int(store.call(&"bonds", p, int(wed["npc_id"]))) & E.B_KIN) != 0
			rows.append([(3000 if kin else 0) + op * 2 + (int(store.call(&"opinion", p, int(wed["npc_id"]))) if p != 0 else 0) + HouseholdDay.draw(fam._seed(), a.key, int(wed["betrothed_day"]), 1, 0, 300), a.key])
	_guests[id] = HouseholdDay.pick_guests(rows, int(w["least"]), int(w["most"]))
	return _guests[id]


## Tests only: whoever a matter keeps elsewhere that morning is asked all the same, as it was.
static var planted_called := false


## Whether a matter of the town (SettlementCrowd.call_out) has them elsewhere in the wedding's hours: it goes before a wedding, so they are not
## asked, and somebody comes who can.
func _called_away(tw: SettlementCrowd.Town, key: String, w: Dictionary) -> bool:
	return not planted_called and (tw.called.get(key, []) as Array).any(func(c: Array) -> bool: return int(c[0]) < int(w["until"]) and int(c[1]) > int(w["from"]))


func _name_of(sid: int, key: String) -> String:
	if sid == 0:
		var r := fam._residents()
		var a := r.agent(key) if r != null else null
		return a.speaker if a != null else ""
	var tw := _town(sid)
	for r2: Dictionary in (tw.cast["residents"] if tw != null else []):
		if String(r2["id"]) == key:
			return String(r2["name"])
	return ""


## The guests who stand there now, by name.
func here(slot: int) -> Array:
	var wp := fam.wedding_place(slot)
	var out: Array = []
	var sc := SettlementTalk.crowd_of(host)
	for k: String in guests(slot):
		var at := Vector3.INF
		if int(wp["id"]) == 0:
			var r := fam._residents()
			var a := r.agent(k) if r != null else null
			at = a.pos if a != null and a.phase != ValleyResidents.PH_INDOORS else at
		else:
			var a2 := sc.agent(k) if sc != null else null
			at = a2.pos if a2 != null and a2.phase != SettlementCrowd.PH_INDOORS else at
		if at.is_finite() and Vector2(at.x - (wp["pos"] as Vector3).x, at.z - (wp["pos"] as Vector3).z).length() < 9.0:
			out.append(_name_of(int(wp["id"]), k))
	return out


## The wedding card's words: who has come.
func wedding_body(slot: int) -> String:
	var b := fam.betrothed(slot)
	var a := {"spouse": String(b.get("name", ""))}
	if shut(int(b.get("town", 0))):
		return _word("wedding_shut", a)
	var who := here(slot)
	if who.is_empty():
		return _word("wedding_late" if fam.day() - int(b.get("betrothed_day", 0)) > int(HouseholdDay.num("wedding", "days")) or hour() >= int(HouseholdDay.num("wedding", "until")) else "wedding_nobody", a)
	a["names"] = HouseholdDay.listed(who.slice(0, 3))
	a["n"] = who.size() - 3
	return _word("wedding_here_more" if who.size() > 3 else "wedding_here", a)


func treat_row(slot: int) -> Dictionary:
	var cost := int(HouseholdDay.num("wedding", "treat_cp"))
	var can := fam.coin(slot) >= cost
	return {"id": "vows_treat", "text": _word("vows_treat", {"cost": VoiceWords.money(cost)}), "hint": "" if can else _word("vows_treat_poor"), "enabled": fam.wedding_open(slot) and can}


## Just wed (ValleyFamily.hold_wedding): `who` stood there (their keys), and whether the ale is on him.
func wedded(slot: int, who: Array, treat: bool, sid: int) -> void:
	var sp := spouse(slot)
	sp["guests"] = who
	sp["treat"] = treat
	sp["wed_min"] = fam.minute_of_day()
	sp["told"] = {}
	sp["talk_day"] = fam.day()
	var names := who.map(func(k: String) -> String: return _name_of(sid, k))
	var lines: Array = (HouseholdDay.doc()["guest"] as Dictionary)["vows"]
	var first := HouseholdDay.draw(fam._seed(), String(sp["key"]), fam.day(), 2, 0, lines.size() - 1)
	for i in mini(3, names.size()):
		var text := HouseholdDay.fill(String(lines[(first + i) % lines.size()]), {"who": names[i], "spouse": HouseholdDay.first(String(sp["name"])), "you": HouseholdDay.first(String(fam.state(slot).get("full_name", "")))})
		fam.remarks.append({"who": names[i], "text": text, "kind": "wedding"})
		_say.append([SAY_S * float(i + 1), text])
	var inn := _inn_name(sid)
	if not who.is_empty() and inn != "":
		if treat:
			fam._pay(slot, int(HouseholdDay.num("wedding", "treat_cp")))
			_warm(slot, sid, who, int(HouseholdDay.num("wedding", "treat_pm")))
		_say.append([SAY_S * 4.0, _word("toast_treat" if treat else "toast_feast", {"inn": inn})])


func _inn_name(sid: int) -> String:
	if sid == 0:
		return fam.word("home_inn") if fam.word("home_inn") != "" else String(ValleyFamily.sec("home").get("label", ""))
	var life := ValleyLife.of(host)
	var tl := life.provider("townlife") as TownLife if life != null else null
	for b: Dictionary in (tl.businesses(host) if tl != null else []):
		if String(b["sid"]) == "s%d" % sid and String(b["kind"]) in ["inn", "tavern"]:
			return String(b["name"])
	return ""


## They think better of him: in Belorgard in the one store, in a village as the place's own memory of a round stood.
func _warm(slot: int, sid: int, who: Array, pm: int) -> void:
	var store := fam._store()
	for k: String in who:
		if sid == 0:
			var p := fam._session().deeds.person_by_key(k)
			if p != 0 and store != null:
				store.call(&"nudge_rel", p, fam._player_person(slot), pm, 10, 0)
		else:
			TownMemory.note(fam._session(), slot, sid, _name_of(sid, k), "drank")


# ------------------------------------------------------------------ the children

static func child_key(slot: int, c: Dictionary) -> String:
	return "family_%d_%s" % [slot, String(c.get("heir_id", ""))]


func stage(c: Dictionary) -> String:
	return HouseholdDay.stage(fam.day() - int(c.get("born_day", 0)))


func _child(slot: int, key: String) -> Dictionary:
	for c: Dictionary in _live(slot).get("children", []):
		if child_key(slot, c) == key:
			return c
	return {}


## Each child past the cradle walks among the people of the town the family lives in; nobody else's child of an earlier load does.
func _keep_children(slot: int) -> void:
	var h := house(slot)
	var sid := int(h.get("sid", 0))
	var kids: Array = []
	if not h.is_empty() and planted != "unborn":
		for c: Dictionary in _live(slot).get("children", []):
			if not c.has("sex"):
				c["sex"] = "f" if HouseholdDay.draw(fam._seed(), child_key(slot, c), int(c.get("born_day", 0)), 3, 0, 1) == 0 else "m"
			if stage(c) != "cradle":
				kids.append(c)
			_age_person(c)
	var sc := SettlementTalk.crowd_of(host)
	if sc != null:
		if _town_kids != 0 and _town_kids != sid:
			sc.take_in(_town_kids, [])
		_town_kids = sid
		if sid != 0:
			sc.take_in(sid, _country_rows(slot, sid, String(h.get("building", "")), kids))
	var r := fam._residents()
	if r == null or r.places == null or AwayTown.is_away(host):
		return
	var want := {}
	for c: Dictionary in ([] if sid != 0 else kids):
		var key := child_key(slot, c)
		want[key] = true
		var row := HouseholdDay.town_row(key, "%s %s" % [c["given_name"], c["surname"]], String(c["sex"]), stage(c), String(h["lot"]), String(parent(slot).get("key", "")), c["traits"] if c.get("traits") is Dictionary else {})
		var a := r.agent(key)
		if a == null:
			a = r.take_in(row)
		elif String(a.person.get("stage", "")) != stage(c):
			(r.table._rows[key] as Dictionary).merge(row, true)
			var older := a.age != String((row["look"] as Dictionary)["age_band"])
			a.person["look"] = row["look"]
			if older:
				r.grown(a)
		if a != null:
			a.person["stage"] = stage(c)
			a.person["home"] = String(h["lot"])
			_size(a.rig, stage(c))
	for a2: ValleyResidents.Agent in r.agents.duplicate():
		if a2.key.begins_with("family_%d_heir" % slot) and not want.has(a2.key):
			r.let_go(a2.key)


static func _size(rig: Node3D, st: String) -> void:
	if rig != null and is_instance_valid(rig):
		rig.scale = Vector3.ONE * (float(HouseholdDay.num("stages", "small_scale")) if st == "small" else 1.0)


func _country_rows(slot: int, sid: int, building: String, kids: Array) -> Array:
	var tw := _town(sid)
	if tw == null or building == "":
		return []
	var hh := ""
	for r: Dictionary in tw.cast["residents"]:
		if String(r["id"]) == String(parent(slot).get("key", "")):
			hh = String(r["household"])
	var out: Array = []
	for c: Dictionary in kids:
		out.append(HouseholdDay.cast_row(child_key(slot, c), "%s %s" % [c["given_name"], c["surname"]], String(c["sex"]), stage(c), fam.day() - int(c["born_day"]), building, hh, String(tw.rec.get("culture", "hearthfolk"))))
		var a: SettlementCrowd.Agent = tw.by_key.get(child_key(slot, c))
		if a != null:
			_size(a.rig, stage(c))
	return out


## The child's Person grows with it.
func _age_person(c: Dictionary) -> void:
	var store := fam._store()
	var id := int(c.get("person", 0))
	if store == null or id == 0:
		return
	var ex: Dictionary = (store.get(&"extra") as Dictionary).get(id, {})
	var band := StringName(HouseholdDay.band(stage(c)))
	if not ex.is_empty() and StringName(String(ex.get("age_band", ""))) != band:
		ex["age_band"] = band
		store.call(&"_touch", "persons", id)


## Whether child `c` is under the family's roof now (ValleyHouseInside shows them in the hall then, and only then).
func child_in(slot: int, c: Dictionary) -> bool:
	if stage(c) == "cradle":
		return true
	var r := fam._residents()
	var a := r.agent(child_key(slot, c)) if r != null else null
	return a != null and a.phase == ValleyResidents.PH_INDOORS


## Where the cradle of `c` stands by day; INF while it is in the house.
func cradle_at(slot: int, c: Dictionary, i := 0) -> Vector3:
	var out: Array = HouseholdDay.sec("day")["cradle_out"]
	var h := house(slot)
	if h.is_empty() or stage(c) != "cradle" or hour() < int(out[0]) or hour() >= int(out[1]) or planted == "unborn":
		return Vector3.INF
	if int(h["sid"]) == 0:
		var r := fam._residents()
		if r == null or r.places == null or AwayTown.is_away(host) or not r.places.homes.has(String(h["lot"])):
			return Vector3.INF
		var hm := r.places.home(String(h["lot"]))
		return r.places.ground((hm["door"] as Vector2) + (hm["out"] as Vector2) * 1.0 + (hm["side"] as Vector2) * (2.4 + i))
	var tw := _town(int(h["sid"]))
	if tw == null or not tw.live or not tw.pieces.has(String(h["building"])):
		return Vector3.INF
	var b: Dictionary = tw.pieces[String(h["building"])]
	var door: Vector2 = b["door"]
	var o := (door - Vector2(b["pos"])).normalized()
	var at := door + o * 1.3 + Vector2(-o.y, o.x) * -(1.9 + i)
	return fam._ground(Vector3(at.x, 0.0, at.y))


func cradles(slot: int) -> Array:
	var out: Array = []
	for c: Dictionary in _live(slot).get("children", []):
		var at := cradle_at(slot, c, out.size())
		if at.is_finite():
			out.append([String(c["heir_id"]), at])
	return out


func _draw_cradles(slot: int) -> void:
	if not StandIns.shown():
		return
	var cs := cradles(slot)
	if str(cs) == _cradles:
		return
	_cradles = str(cs)
	if _yard == null or not is_instance_valid(_yard):
		_yard = StandIns.make(host, "HouseholdYard")
	_yard.clear()
	for c: Array in cs:
		_yard.prop("cradle", c[1], 0.0, true)


func look_in(slot: int, heir_id: String) -> void:
	for c: Dictionary in _live(slot).get("children", []):
		if String(c["heir_id"]) == heir_id:
			_bond(c, "play_day", int(HouseholdDay.num("day", "bond_play")))
			last_line = _line("child", "cradle", heir_id, {"child": String(c["given_name"])})
			fam._toast(last_line)


## `by` more fond of him, once a day by `mark`. False when it was so today already.
func _bond(c: Dictionary, mark: String, by: int) -> bool:
	if int(c.get(mark, -1)) == fam.day():
		return false
	c[mark] = fam.day()
	c["bond"] = clampi(int(c.get("bond", HouseholdDay.num("day", "bond_start"))) + by, 0, 100)
	return true


# ------------------------------------------------------------------ what they say

var _last := {}                      # pool -> the line said last, so that it is not said twice running


func _line(group: String, pool: String, who: String, args := {}) -> String:
	var ls: Array = (HouseholdDay.doc()[group] as Dictionary)[pool] if group != "condole" else HouseholdDay.doc()["condole"]
	var i := HouseholdDay.draw(fam._seed(), who + pool, fam.day(), hour(), 0, ls.size() - 1)
	if String(_last.get(group + pool, "")) == String(ls[i]):
		i = (i + 1) % ls.size()
	_last[group + pool] = String(ls[i])
	return HouseholdDay.fill(String(ls[i]), args)


## What whoever is of the family, or was at the wedding, or knew the dead, says as a talk with `key` opens: {lines: [text], alone, greet}. `alone`:
## nothing else is said. {} for everybody else.
func opening(slot: int, key: String, child_age: bool) -> Dictionary:
	var c := _child(slot, key)
	if not c.is_empty():
		var pool := stage(c)
		var l := late(slot)
		if not l.is_empty() and fam.day() - int(l["day"]) <= int(HouseholdDay.num("death", "told_days")) and pool != "small":
			pool = "mourn"
		elif int(c.get("bond", 30)) < 15 and pool != "small":
			pool = "shy"
		if c.has("passed"):
			return {"lines": [_line("heirs", "cold", key)], "alone": true}      # passed over for the road (FamilyHeirs)
		return {"lines": [_line("child", pool, key, {"child": String(c["given_name"])})], "alone": true}
	var sp := spouse(slot)
	if not sp.is_empty() and String(sp.get("key", "")) == key:
		return {"lines": _spouse_says(slot, sp), "greet": true}
	if child_age:
		return {}
	var l2 := late(slot)
	if not l2.is_empty() and fam.day() - int(l2["day"]) <= int(HouseholdDay.num("death", "told_days")) and int(parent(slot).get("sid", 0)) == _sid_of(key):
		var told: Dictionary = l2.get_or_add("told", {})
		if not told.has(key):
			told[key] = true
			return {"lines": [_line("condole", "", key, {"late": HouseholdDay.first(String(l2["name"]))})], "greet": true}
		return {}
	if not sp.is_empty() and key in (sp.get("guests", []) as Array) and fam.day() - int(sp.get("wed_day", -99)) <= int(HouseholdDay.num("wedding", "talk_days")):
		var said: Dictionary = sp.get_or_add("told", {})
		if said.has(key):
			return {}
		said[key] = true
		return {"lines": [_guest_says(slot, sp, key, said.size())]}
	return {}


func _sid_of(key: String) -> int:
	var tw := fam.town_of(key)
	return int(tw.rec.get("settlement_id", 0)) if tw != null else 0


## One of the wedding's guests, of this pair: kin as kin, then the ale, the presents, then the rest, no line twice among them.
func _guest_says(slot: int, sp: Dictionary, key: String, n: int) -> String:
	var g: Dictionary = HouseholdDay.doc()["guest"]
	var ls: Array = (g["talk"] as Array).duplicate()
	if bool(sp.get("treat", false)):
		ls = (g["treat"] as Array) + ls
	if int(fam._suitor(slot, int(sp["npc_id"])).get("gifts_given", 0)) > 0:
		ls = [(g["gift"] as Array)[0]] + ls + [(g["gift"] as Array)[1]]
	var kin := false
	var tw := fam.town_of(key)
	if tw != null:
		var hh := {}
		for r: Dictionary in tw.cast["residents"]:
			hh[String(r["id"])] = String(r["household"])
		kin = hh.get(key) == hh.get(String(sp["key"]))
	else:
		var p := fam._session().deeds.person_by_key(key)
		kin = p != 0 and (int(fam._store().call(&"bonds", p, int(sp["npc_id"]))) & E.B_KIN) != 0
	var text := String((g["kin"] as Array)[n % (g["kin"] as Array).size()]) if kin else String(ls[(n - 1) % ls.size()])
	return HouseholdDay.fill(text, {"spouse": HouseholdDay.first(String(sp["name"]))})


## How long he has been away is counted from the last talk or meal with them.
func _spouse_says(slot: int, sp: Dictionary) -> Array:
	var gap := fam.day() - int(sp.get("talk_day", fam.day()))
	sp["talk_day"] = fam.day()
	var key := String(sp["key"])
	if _ill_day(sp):
		return [_line("spouse", "ill", key)]
	if planted != "no_hours" and gap >= int(HouseholdDay.num("day", "away_days")):
		var long := gap >= int(HouseholdDay.num("day", "away_cold"))
		if long:
			sp["approval"] = maxi(mini(int(sp.get("approval", 80)), int(HouseholdDay.num("day", "cold_floor"))), int(sp.get("approval", 80)) - gap * int(HouseholdDay.num("day", "cold_step")))
		return [_line("spouse", "away_long" if long else "away", key, {"days": str(gap)})]
	if int(sp.get("wed_day", -9)) == fam.day():
		return [_line("spouse", "wed", key)]
	if int(sp.get("approval", 80)) < int(HouseholdDay.num("day", "cool_under")):
		return [_line("spouse", "cool", key)]
	for c: Dictionary in _live(slot).get("children", []):
		if fam.day() - int(c.get("born_day", -9)) <= 1:
			return [_line("spouse", "child_new", key, {"child": String(c["given_name"])})]
	return [_line("spouse", HouseholdDay.part_of_day(hour()), key)]


## "Our family": where each child is.
func where_line(slot: int) -> String:
	var out := PackedStringArray()
	var words: Dictionary = (HouseholdDay.doc()["words"] as Dictionary)["where_child"]
	var h := house(slot)
	for c: Dictionary in _live(slot).get("children", []):
		var st := stage(c)
		var inside := child_in(slot, c)
		if int(h.get("sid", 0)) != 0 and st != "cradle":
			inside = bool(SettlementTalk.crowd_of(host).whereabouts(int(h["sid"]), child_key(slot, c)).get("indoors", false))
		out.append(HouseholdDay.fill(String(words["cradle" if st == "cradle" else "in" if inside else st]), {"child": String(c["given_name"])}))
	return " ".join(out)


## The rows of the talk with husband or wife, or with a child; [] with anybody else.
func rows(slot: int, key: String) -> Array:
	var c := _child(slot, key)
	if not c.is_empty():
		var a := {"child": String(c["given_name"])}
		var st := stage(c)
		if c.has("passed"):
			return [{"id": "family:share", "label": FamilyHeirs.word("share_row", a.merged({"share": VoiceWords.money(int((c["passed"] as Dictionary)["cp"]))}))}]
		return [{"id": "family:play", "label": _word("play_row_" + (st if st in ["small", "child"] else "youth"), a)}, {"id": "family:asked", "label": _word("ask_row", a)}]
	var sp := spouse(slot)
	if sp.is_empty() or String(sp.get("key", "")) != key:
		return []
	if _ill_day(sp):
		return [{"id": "family:sit", "label": _word("sit_row", {"spouse": HouseholdDay.first(String(sp["name"]))})},
			{"id": "family:healer", "label": _word("healer_row", {"cost": VoiceWords.money(int(HouseholdDay.num("illness", "healer_cp")))})}]
	var at: Array = HouseholdDay.sec("day")["supper_talk"]
	return [{"id": "family:supper", "label": _word("supper_row")}] if hour() >= int(at[0]) and hour() < int(at[1]) and int(sp.get("wed_day", -1)) != fam.day() else []


## One of those rows was chosen: what is said, "" when it is none of them.
func choose(slot: int, key: String, what: String) -> String:
	var c := _child(slot, key)
	var sp := spouse(slot)
	var night := HouseholdDay.sec("day")
	match what:
		"share":
			return FamilyHeirs.settle(fam, slot, c)
		"play":
			if c.is_empty():
				return ""
			if not _bond(c, "play_day", int(night["bond_play"])):
				return _word("played_done")
			ValleyOrientation.pass_minutes(host, int(night["play_min"]))
			return _line("child", "play_" + (stage(c) if stage(c) in ["small", "child"] else "youth"), key, {"child": String(c["given_name"])})
		"asked":
			return _line("child", "told_" + (stage(c) if stage(c) in ["small", "child"] else "youth"), key) if not c.is_empty() else ""
		"supper":
			if int(sp.get("supper_day", -1)) == fam.day():
				return _word("supper_done")
			sp["supper_day"] = fam.day()
			sp["approval"] = mini(100, int(sp.get("approval", 80)) + int(night["supper_warms"]))
			var at_table := ""
			for k: Dictionary in _live(slot).get("children", []):
				_bond(k, "supper_day", int(night["bond_supper"]))
				if stage(k) in ["small", "child", "youth"]:
					at_table = String(k["given_name"])
			ValleyOrientation.pass_minutes(host, int(night["supper_min"]))
			ValleyNeeds.of(host).eat_meal(slot)
			return _line("spouse", "ate" if at_table == "" else "ate_kids", key, {"child": at_table, "spouse": HouseholdDay.first(String(sp["name"]))})
		"sit":
			var ill: Dictionary = sp.get("ill", {})
			if ill.is_empty():
				return ""
			if int(ill.get("sat", -1)) == fam.day():
				return _word("sat_today")
			ill["sat"] = fam.day()
			ill["care"] = int(ill.get("care", 0)) + 1
			ValleyOrientation.pass_minutes(host, int(HouseholdDay.num("illness", "sit_min")))
			return _line("spouse", "sat", key)
		"healer":
			var ill2: Dictionary = sp.get("ill", {})
			var cost := int(HouseholdDay.num("illness", "healer_cp"))
			if ill2.is_empty():
				return ""
			if bool(ill2.get("healer", false)):
				return _word("healer_been")
			if fam.coin(slot) < cost:
				return _word("healer_poor")
			fam._pay(slot, cost)
			ill2["healer"] = true
			return _word("healer_came")
	return ""


# ------------------------------------------------------------------ an illness, a death

func fall_ill(slot: int, d := -1) -> void:
	var sp := spouse(slot)
	if sp.is_empty() or _ill_day(sp):
		return
	var band := _band(int(sp["npc_id"]))
	sp["ill"] = {"since": d if d >= 0 else fam.day(), "days": int((HouseholdDay.sec("illness")["days"] as Dictionary)[band]), "care": 0,
		"kind": "fever" if "plague" in _crises(slot) else ("age" if band == "elder" else "lungs")}


## Whether what happens at home today comes to his ears by itself: he is in the town, or not far from it.
func _near(slot: int, sid: int) -> bool:
	var a := fam._actor(slot)
	if a == null:
		return false
	var at := Vector2(fam.green_pos.x, fam.green_pos.z)
	if sid != 0:
		var tw := _town(sid)
		if tw == null:
			return false
		at = tw.rec["pos"]
	elif AwayTown.is_away(host):
		return false
	return at.distance_to(Vector2(a.global_position.x, a.global_position.z)) <= HouseholdDay.num("word", "near_m")


## He hears of an illness or a death when he is near, else some days late, by whoever passes. Until then nothing says it: no notice, no purse, no page.
func _word_comes(slot: int) -> void:
	var late_days := int(HouseholdDay.num("word", "days"))
	var sp := spouse(slot)
	var ill: Dictionary = sp.get("ill", {})
	if not ill.is_empty() and not bool(ill.get("told", false)):
		var by := _near(slot, int(sp.get("town", 0)))
		if by or fam.day() - int(ill["since"]) >= late_days:
			ill["told"] = true
			var a := {"spouse": String(sp["name"])}
			fam._toast(_word("toast_ill" if by else "toast_ill_far", a))
			fam._notice(slot, "event.Illness", _word("notice_ill", a))
	var l := late(slot)
	if not l.is_empty() and not bool(l.get("told_him", false)) and (_near(slot, int(l["sid"])) or fam.day() - int(l["day"]) >= late_days):
		_tell_death(slot, l)


func _illness_ends(slot: int) -> void:
	var sp := spouse(slot)
	var ill: Dictionary = sp["ill"]
	sp.erase("ill")
	sp["ill_last"] = fam.day()
	if planted == "undying" or not HouseholdDay.dies(fam._seed(), int(sp["npc_id"]), ill, _band(int(sp["npc_id"]))):
		if bool(ill.get("told", false)):
			fam._toast(_word("toast_well", {"spouse": String(sp["name"])}))
		return
	die(slot, String(ill["kind"]))


## The one he was last widowed of and still mourns or remembers: suitor.late, {} for none.
func late(slot: int) -> Dictionary:
	var out := {}
	for s: Dictionary in (_live(slot).get("suitors", {}) as Dictionary).values():
		if s.has("late") and (out.is_empty() or int((s["late"] as Dictionary)["day"]) > int(out["day"])):
			out = s["late"]
	return out


func mourning(slot: int) -> bool:
	var l := late(slot)
	return not l.is_empty() and fam.day() - int(l["day"]) < int(HouseholdDay.num("death", "mourn_days"))


func die(slot: int, why: String) -> void:
	var sp := spouse(slot)
	var npc := int(sp["npc_id"])
	var store := fam._store()
	var d := fam.day()
	if int(sp.get("town", 0)) == 0:
		# Belorgard buries its own (TownLives): the post stands empty and is filled, the burial is tomorrow at noon with whoever was near, the grave stays.
		var cause: String = {"lungs": "sickness", "fever": "plague"}.get(why, why)
		TownLives._die(store.get(&"lives"), store, fam._session().deeds.store_seed, String(sp["key"]), d, cause)
		var r := fam._residents()
		var a := r.agent(String(sp["key"])) if r != null else null
		if a != null:                                  # behind the door at once: the empty post is no walk home
			_widow(slot, why)
			r.places.release_seat(a.key)
			a.seated = false
			a.seat_id = ""
			a.phase = ValleyResidents.PH_INDOORS
			a.pos = r.places.ground(r.places.home(String(a.person.get("home", "")))["door"] as Vector2)
			return
	else:
		var p: Dictionary = (store.get(&"persons") as Dictionary)[npc]
		p["flags"] = int(p["flags"]) & ~E.P_ALIVE
		p["death_tick"] = d * 1440
		store.call(&"_touch", "persons", npc)
	_widow(slot, why)


## Somebody else had the killing of them (a blade, the war, the town's own toll): he is widowed all the same.
func _someone_died(slot: int) -> void:
	var sp := spouse(slot)
	var store := fam._store()
	if sp.is_empty() or store == null:
		return
	var p: Dictionary = (store.get(&"persons") as Dictionary).get(int(sp["npc_id"]), {})
	if not p.is_empty() and (int(p["flags"]) & E.P_ALIVE) == 0:
		_widow(slot, "blade", int(p.get("death_tick", 0)) / 1440 if int(p.get("death_tick", 0)) > 0 else -1)


func _widow(slot: int, why: String, on := -1) -> void:
	var st := _live(slot)
	var sp: Dictionary = st["spouse"]
	var npc := int(sp["npc_id"])
	var store := fam._store()
	var name := String(sp["name"])
	var suitors: Dictionary = st["suitors"]
	var row: Dictionary = suitors.get_or_add(str(npc), {"npc_id": npc, "name": name, "approval": 0, "stage": "married", "gifts_given": 0, "married": true, "key": String(sp["key"])})
	row["late"] = {"day": on if on >= 0 else fam.day(), "key": String(sp["key"]), "sid": int(sp.get("town", 0)), "name": name, "why": why, "wed_day": int(sp.get("wed_day", 0)),
		"talk_day": int(sp.get("talk_day", fam.day())), "gen": int(st.get("generation", 1)), "told": {}}
	st["spouse"] = {}
	deaths += 1
	var pid := fam._player_person(slot)
	if store != null and pid != 0:
		((store.get(&"persons") as Dictionary)[pid] as Dictionary)["spouse"] = 0
		store.call(&"_touch", "persons", pid)
	fam._keep_spouse_home(slot)


## He hears of it: the words, and what is left to him.
func _tell_death(slot: int, l: Dictionary) -> void:
	l["told_him"] = true
	var death := HouseholdDay.sec("death")
	var seed := fam._seed()
	var key := String(l["key"])
	var sid := int(l["sid"])
	var things: Array = HouseholdDay.sec("words")["keepsakes"]
	var thing := String(things[HouseholdDay.draw(seed, key, 0, 5, 0, things.size() - 1)])
	var left := HouseholdDay.draw(seed, key, 0, 6, int((death["savings"] as Array)[0]), int((death["savings"] as Array)[1]))
	var s := fam._session()
	s.surfaces.credit_coin(slot, left)
	s.purse.reconcile(slot)
	fam._family().add_heirloom(slot, "keepsake_%s" % key, thing, int(death["keepsake_cp"]))
	var fresh := fam.day() - int(l["day"]) <= 0
	var a := {"spouse": String(l["name"]), "cause": String((HouseholdDay.sec("words")["cause"] as Dictionary)[String(l["why"])]), "coin": VoiceWords.money(left), "keepsake": thing,
		"town": SettlementServices.place_name(_town(sid).rec) if _town(sid) != null else ""}
	fam._notice(slot, "event.Death", _word(("notice_death" if sid != 0 else "notice_death_home") if fresh else "notice_death_past", a))
	fam._notice(slot, "event.Inheritance", _word("notice_left", a))
	fam._toast(_word("toast_death" if fresh else "toast_death_past", a))
	_say.append([SAY_S * 1.5, _word("notice_left", a)])


## The deaths of this sitting: whoever keeps what `gone_of` said asks again when it has moved.
static var deaths := 0                  # op_lint: static ok, the scene's thread


## Whom of settlement `sid` his family has lost: {resident key: true} (TownCity.lost_of: nobody meets them again).
static func gone_of(lv: Node, sid: int) -> Dictionary:
	var out := {}
	var h := find(lv)
	if h == null or sid == 0:
		return out
	for slot in 4:
		for s: Dictionary in (h.fam.state(slot).get("suitors", {}) as Dictionary).values():
			if int((s.get("late", {}) as Dictionary).get("sid", 0)) == sid:
				out[String(s["late"]["key"])] = true
	return out


## The place mourns them the day after (TownCity.dead_of's rows: VillageDay "sorrow").
static func mourned_in(lv: Node, sid: int) -> Array:
	var out: Array = []
	var h := find(lv)
	for slot in (4 if h != null and sid != 0 else 0):
		var l := h.late(slot)
		if not l.is_empty() and int(l["sid"]) == sid and h.fam.day() - int(l["day"]) in [0, 1]:
			out.append({"event": 0, "text": HouseholdDay.word("dead_line", {"name": String(l["name"]), "cause": String(((HouseholdDay.doc()["words"] as Dictionary)["cause"] as Dictionary)[String(l["why"])])})})
	return out


## Where a village stands together for his dead now, and he has not stood there yet; INF otherwise (Belorgard's graveside is ValleyLivesLife's).
func vigil_at(slot: int) -> Vector3:
	var l := late(slot)
	var hrs: Array = HouseholdDay.sec("death")["burial"]
	if l.is_empty() or int(l["sid"]) == 0 or bool(l.get("stood", false)) or fam.day() != int(l["day"]) + 1 or hour() < int(hrs[0]) or hour() >= int(hrs[1]):
		return Vector3.INF
	var tw := _town(int(l["sid"]))
	if tw == null or not tw.live:
		return Vector3.INF
	var at: Vector2 = tw.rec["pos"]
	var holy := String(tw.ctx.get("mourn", ""))
	if tw.pieces.has(holy):
		at = (tw.pieces[holy] as Dictionary)["door"]
	return fam._ground(Vector3(at.x, 0.0, at.y))


func stand_vigil(slot: int) -> void:
	var l := late(slot)
	l["stood"] = true
	for c: Dictionary in _live(slot).get("children", []):
		_bond(c, "vigil_day", int(HouseholdDay.num("day", "bond_play")))
	ValleyOrientation.pass_minutes(host, 60)
	last_line = _word("vigil_done", {"late": HouseholdDay.first(String(l["name"]))})
	fam._toast(last_line)


# ------------------------------------------------------------------ for the page (INTERFACE's "Household")

## Whom he has: {people: [...], wedding: {} or {tick, place, pos}, away_days}; {} until he has courted somebody. A person: {key, name, rel (suitor | spouse |
## child), age (words), habit: {} or {text, pos, hour}, since_tick, ended_tick (0 while it lasts), ended (words), ill: {} or {since_tick, text, sat_today,
## healer}, burial: {} or {tick, place, pos}}. Pure reading: nothing is made, drawn by lot or written. What he has not been told is not in it: until
## word comes the ill are well and the dead at their work. `habit` is where they would be at this hour by their own custom, whatever has befallen them.
static func household(session: Object, slot: int) -> Dictionary:
	var ref: Variant = _by_session.get(session.get_instance_id()) if session != null and is_instance_valid(session) else null
	var h := (ref as WeakRef).get_ref() as ValleyHousehold if ref is WeakRef else null
	return h._book(slot) if h != null else {}


func _book(slot: int) -> Dictionary:
	var f := fam._family()
	var st := f.state_of(slot) if f != null else {}
	var gen := int(st.get("generation", 1))
	var sp: Dictionary = st.get("spouse", {})
	var people: Array = []
	var ch: Object = fam._session().chronicle
	var now := int(ch.call(&"get_tick")) if ch != null else 0
	var today := now / 1440
	var away := 0
	var rows: Array = (st.get("suitors", {}) as Dictionary).values()
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["npc_id"]) < int(b["npc_id"]))
	var firsts: Array = []
	var others: Array = []
	for s: Dictionary in rows:
		var l: Dictionary = s.get("late", {})
		if int(l.get("gen", s.get("gen", 1))) != gen:            # of the one whose road he took up
			continue
		var npc := int(s["npc_id"])
		var key := String(s.get("key", ""))
		var p := {"key": key, "name": String(s["name"]), "rel": "suitor", "age": String((HouseholdDay.sec("page")["age"] as Dictionary)[_band(npc)]), "habit": {},
			"since_tick": int(s.get("since_day", 0)) * 1440, "ended_tick": 0, "ended": "", "ill": {}, "burial": {}}
		var sid := int(s.get("town", 0))
		if not sp.is_empty() and int(sp["npc_id"]) == npc:
			var ill: Dictionary = sp.get("ill", {}) if planted == "blabs" or bool((sp.get("ill", {}) as Dictionary).get("told", false)) else {}
			p["rel"] = "spouse"
			p["since_tick"] = int(sp.get("wed_day", 0)) * 1440
			p["habit"] = _habit(slot, key, sid, now, true, not ill.is_empty())
			away = maxi(0, today - int(sp.get("talk_day", today)))
			if not ill.is_empty():
				p["ill"] = {"since_tick": int(ill["since"]) * 1440, "text": String((HouseholdDay.sec("page")["ill"] as Dictionary)[String(ill["kind"])]),
					"sat_today": int(ill.get("sat", -1)) == today, "healer": bool(ill.get("healer", false))}
			firsts.push_front(p)
		elif not l.is_empty():
			p["rel"] = "spouse"
			p["since_tick"] = int(l.get("wed_day", 0)) * 1440
			if planted == "blabs" or bool(l.get("told_him", false)):
				p["ended_tick"] = int(l["day"]) * 1440
				p["ended"] = HouseholdDay.fill(String(HouseholdDay.sec("page")["died"]), {"cause": String((HouseholdDay.sec("words")["cause"] as Dictionary)[String(l["why"])])})
				p["burial"] = _burial_of(l)
			else:
				p["habit"] = _habit(slot, key, sid, now, true, false)
				away = maxi(0, today - int(l.get("talk_day", today)))
			firsts.append(p)
		else:
			if not sp.is_empty() or rows.any(func(o: Dictionary) -> bool: return o.has("late") and int((o["late"] as Dictionary)["wed_day"]) >= int(s.get("since_day", 0))):
				p["ended_tick"] = int(sp["wed_day"]) * 1440 if not sp.is_empty() else int(late(slot)["wed_day"]) * 1440
				p["ended"] = String(HouseholdDay.sec("page")["other"])
			else:
				p["habit"] = _habit(slot, key, sid, now, false, false)
			others.append(p)
	people = firsts + others
	for c: Dictionary in st.get("children", []):
		people.append({"key": child_key(slot, c), "name": "%s %s" % [c["given_name"], c["surname"]], "rel": "child", "age": String((HouseholdDay.sec("page")["age"] as Dictionary)[stage(c)]),
			"habit": _habit(slot, child_key(slot, c), int(house(slot).get("sid", 0)), now, true, false, c), "since_tick": int(c.get("born_day", 0)) * 1440,
			"ended_tick": 0, "ended": "", "ill": {}, "burial": {}})
	if people.is_empty():
		return {}
	var wed := {}
	var b := fam.betrothed(slot)
	if not b.is_empty():
		var from := int(HouseholdDay.num("wedding", "from"))
		var d := maxi(int(b["betrothed_day"]) + 1, today if now % 1440 < int(HouseholdDay.num("wedding", "until")) * 60 else today + 1)
		var wp := fam.wedding_place(slot)
		wed = {"tick": d * 1440 + from * 60, "place": HouseholdDay.fill(String(HouseholdDay.sec("page")["wedding_home" if int(wp["id"]) == 0 else "wedding_town"]), {"town": String(wp["town"])}),
			"pos": wp["pos"] if (wp["pos"] as Vector3).is_finite() else null}
	return {"people": people, "wedding": wed, "away_days": away}


## Where and when the dead of `l` are laid to rest; it stays, for the grave does.
func _burial_of(l: Dictionary) -> Dictionary:
	var sid := int(l["sid"])
	var hrs: Array = HouseholdDay.sec("death")["burial"]
	if sid != 0:
		var tw := _town(sid)
		if tw == null:
			return {}
		var at: Vector2 = tw.rec["pos"]
		for b: Dictionary in tw.rec.get("buildings", []):
			if String(b["id"]) == String(tw.ctx.get("mourn", "")):
				at = b["door"]
		return {"tick": (int(l["day"]) + 1) * 1440 + int(hrs[0]) * 60, "place": SettlementServices.place_name(tw.rec), "pos": Vector3(at.x, float(tw.rec.get("ground_y", 0.0)), at.y)}
	var r := fam._residents()
	var grave: Variant = null
	for g: Dictionary in (fam._store().get(&"lives") as Dictionary).get("graves", []):
		if String(g["key"]) == String(l["key"]) and String(g["name"]) == String(l["name"]) and r != null and r.places != null:
			grave = r.places.ground(r.places.anchor("burying", "grave", int(g["at"])))
	if grave == null and r != null and r.places != null:
		grave = r.places.ground(r.places.zone_origin("burying"))
	return {"tick": (int(l["day"]) + 1) * 1440 + 12 * 60, "place": String(HouseholdDay.sec("page")["burial_home"]), "pos": grave}


## Where `key` would be at this hour by custom: {text, pos, hour}, {} when it cannot be said. `family`: with the household's own hours.
func _habit(slot: int, key: String, sid: int, now: int, family: bool, ill: bool, c := {}) -> Dictionary:
	var h := (now % 1440) / 60
	var words: Dictionary = HouseholdDay.sec("page")["where"]
	var sup: Array = HouseholdDay.sec("day")["supper"]
	var at_home := ill or (family and h >= int(sup[0]) and h < int(sup[1])) or (not c.is_empty() and stage(c) == "cradle")
	if sid == 0:
		var r := fam._residents()
		if r == null or r.places == null:
			return {}
		var zone := "homes"
		var act := "at_home"
		var lot := fam.home_lot(slot) if family else ""
		var a := r.agent(key)
		if a == null and c.is_empty():
			return {}
		if not family:
			lot = String(a.person.get("home", ""))
		if not at_home and a != null:
			var plan := r.table.at(String(a.person["row_key"]), now % 1440, false, int(a.person.get("shift_min", 0)))
			zone = String(plan["zone"])
			act = String(plan["activity"])
		if zone == "homes":
			var door := r.places.home(lot)["door"] as Vector2
			return {"text": String(words["step" if act in ["home_doors", "seated_home_door"] else "home"]), "pos": r.places.ground(door), "hour": h}
		if zone == "patrol" or not r.places.zones.has(zone):
			return {"text": String(words["round"]), "pos": null, "hour": h}
		return {"text": String(words.get("zone_" + zone, words["about"])), "pos": r.places.ground(r.places.zone_origin(zone)), "hour": h}
	var tw := _town(sid)
	if tw == null:
		return {}
	var res: Array = tw.cast["residents"]
	var plan2: Array = ["home", ""]
	var home := String(house(slot).get("building", "")) if family else ""
	var found := false
	for ri in res.size():
		if String(res[ri]["id"]) == key:
			found = true
			if not family:
				home = String(res[ri]["home"])
			plan2 = (CityDay.hours_of_day(res[ri], ri, tw.ctx, {}) as Array)[h]
	if not c.is_empty() and stage(c) != "cradle":
		var pieces := (tw.rec.get("centre_pieces", []) as Array).map(func(p: Dictionary) -> String: return String(p["type"]))
		for row: Array in HouseholdDay.country_hours(stage(c), home, "", pieces, (tw.rec.get("fields", []) as Array).size()):
			if h >= int(row[0]) and h < int(row[1]):
				plan2 = [row[2], row[3]]
	elif not found and c.is_empty():
		return {}
	var kind := "home" if at_home else String(plan2[0])
	var id := home if kind in ["home", "step"] else String(plan2[1])
	var spot: Vector2 = tw.rec["pos"]
	for b: Dictionary in tw.rec.get("buildings", []):
		if String(b["id"]) == id:
			spot = b["door"]
	if kind == "field" and int(id) < (tw.rec.get("fields", []) as Array).size():
		spot = (tw.rec["fields"][int(id)] as Rect2).get_center()
	return {"text": String(words.get(kind, words["about"])), "pos": Vector3(spot.x, float(tw.rec.get("ground_y", 0.0)), spot.y), "hour": h}
