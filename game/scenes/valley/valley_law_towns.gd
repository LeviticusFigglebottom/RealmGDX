class_name ValleyLawTowns
extends RefCounted
## Cloud X roles (docs/cloud/x/roles.md): the law in any town of the country, found by role and town (TownDuties), never by
## a fixed place. There is one law (ValleyLaw), one sheet and one store of who knows what (ValleyDeeds' PersonStore); this
## brings the people of the town the player stands in to it:
##   - who sees: the town's own residents out of doors (SettlementCrowd), as observer rows for the one CrimeWitness;
##   - who is written down: only whoever saw a deed, was robbed, keeps the watch or sits in the court is entered in the store
##     (`enrol`), as a visitor of another settlement (PersonStore.is_visitor), GUESTS_MAX at most, who knew least the longest
##     ago let go first;
##   - where: a deed's event lies at its town's place in the store, which is what "done in" on the sheet reads;
##   - the watch, the lock-up, the court and the alley: the duty rows `watch`, `gaol`, `court`, `fence`.
## Held by ValleyLawLife, one per valley, for its local slot. Saves nothing of its own.

const PLACE_KEY := "town:"          # a country town's place in the store: "town:<settlement id>"
const EDGE_M := 45.0                # this far past its last house the town is still the town
const SEE_M := 60.0                 # nobody farther is asked whether they saw
const GUESTS_MAX := 48
const SELLER_NEAR_M := 6.0          # a seller this near his stall minds it
const PEN_R := 2.1                  # the free round a lock-up needs

## Tests only (test_life_law_country, the planted fault): the town's people see nothing.
static var planted_blind := false

var _lv: WeakRef = null
var _ids: Dictionary = {}           # resident key -> Person id
var _ids_of := 0                    # the store `_ids` belongs to
var _ids_n := -1
var _here: Dictionary = {}          # see here()
var _here_ms := -1000


func _init(lv: Node) -> void:
	_lv = weakref(lv)


func _valley() -> Node:
	var _qt := ValleyLife.QB()
	var _qr: Node = _valley_q80()
	ValleyLife.QE("valley_law_towns._valley", _qt)
	return _qr


func _valley_q80() -> Node:
	return _lv.get_ref() as Node


func _crowd() -> SettlementCrowd:
	var _qt := ValleyLife.QB()
	var _qr: SettlementCrowd = _crowd_q80()
	ValleyLife.QE("valley_law_towns._crowd", _qt)
	return _qr


func _crowd_q80() -> SettlementCrowd:
	return SettlementTalk.crowd_of(_valley())


func _townlife() -> TownLife:
	var _qt := ValleyLife.QB()
	var _qr: TownLife = _townlife_q80()
	ValleyLife.QE("valley_law_towns._townlife", _qt)
	return _qr


func _townlife_q80() -> TownLife:
	var vl := ValleyLife.of(_valley())
	return vl.provider("townlife") as TownLife if vl != null else null


# ------------------------------------------------------------------ which town

## The country town with settlement id `sid` (null: none).
func town(sid: int) -> SettlementCrowd.Town:
	var _qt := ValleyLife.QB()
	var _qr: SettlementCrowd.Town = town_q80(sid)
	ValleyLife.QE("valley_law_towns.town", _qt)
	return _qr


func town_q80(sid: int) -> SettlementCrowd.Town:
	var sc := _crowd()
	if sc == null or sid == 0:
		return null
	for tw: SettlementCrowd.Town in sc.towns:
		if int(tw.rec.get("settlement_id", 0)) == sid:
			return tw
	return null


## Where the local player stands: {sid, name}; sid 0 and "" in the home valley and out in the open.
func here() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = here_q80()
	ValleyLife.QE("valley_law_towns.here", _qt)
	return _qr


func here_q80() -> Dictionary:
	var now := Time.get_ticks_msec()
	if now - _here_ms < 250 and not _here.is_empty():
		return _here
	_here_ms = now
	_here = {"sid": 0, "name": ""}
	var lv := _valley()
	var sc := _crowd()
	var body: Variant = lv.get(&"player_actor") if lv != null else null
	if sc == null or not (body is Node3D) or not is_instance_valid(body):
		return _here
	var p := (body as Node3D).global_position
	for tw: SettlementCrowd.Town in sc.towns:
		var sid := int(tw.rec.get("settlement_id", 0))
		if sid != 0 and Vector2(p.x, p.z).distance_to(tw.rec["pos"]) <= float(tw.rec.get("radius", 60.0)) + EDGE_M:
			_here = {"sid": sid, "name": SettlementServices.place_name(tw.rec)}
			break
	return _here


# ------------------------------------------------------------------ its people in the one store

func _seed() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _seed_q80()
	ValleyLife.QE("valley_law_towns._seed", _qt)
	return _qr


func _seed_q80() -> int:
	var sc := _crowd()
	return sc.seed_val * 7919 + 0x7A11 if sc != null else 1


## The Person ids of residents already entered, by key.
func _known(store: Object) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _known_q80(store)
	ValleyLife.QE("valley_law_towns._known", _qt)
	return _qr


func _known_q80(store: Object) -> Dictionary:
	var ex: Dictionary = store.get(&"extra")
	if _ids_of != store.get_instance_id() or _ids_n != ex.size():
		_ids.clear()
		_ids_of = store.get_instance_id()
		_ids_n = ex.size()
		for id: int in ex:
			if bool(store.call(&"is_visitor", id)):
				_ids[String((ex[id] as Dictionary).get("key", ""))] = id
	return _ids


## The store's place of town `tw`, made on first need.
func place_of(store: Object, tw: SettlementCrowd.Town) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = place_of_q80(store, tw)
	ValleyLife.QE("valley_law_towns.place_of", _qt)
	return _qr


func place_of_q80(store: Object, tw: SettlementCrowd.Town) -> int:
	var key := StringName(PLACE_KEY + str(int(tw.rec["settlement_id"])))
	var id := int(store.call(&"place_by_key", key))
	return id if id != 0 else int(store.call(&"add_place", ValleyDeeds.E.T_SETTLEMENT, &"settlement", SettlementServices.place_name(tw.rec), 0, key))


## Resident `r` of `tw` (a row of its cast) as a Person of the store, entered on first need. `role` "" takes his own trade.
func enrol(store: Object, tw: SettlementCrowd.Town, r: Dictionary, role := "") -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = enrol_q80(store, tw, r, role)
	ValleyLife.QE("valley_law_towns.enrol", _qt)
	return _qr


func enrol_q80(store: Object, tw: SettlementCrowd.Town, r: Dictionary, role := "") -> int:
	var key := String(r["id"])
	var known := _known(store)
	if known.has(key):
		return int(known[key])
	_make_room(store)
	var eid := AiData.key_id(key)
	var traits: Array = []
	for i in 8:
		traits.append(RealmRng.draw_int_range(_seed(), eid, RealmRng.STREAM_GEN_TRAITS, i, 0, -45, 65))
	if role == "":
		role = "role.guard" if is_watch(tw, r) else HamletPeople._role(String(r.get("role", "commoner")))
	var place := place_of(store, tw)
	var nm := String(r["name"])
	var id := int(store.call(&"add_person", {"key": key, "name": nm, "first": nm.get_slice(" ", 0), "sex": String(r.get("sex", "m")),
		"age_band": String(r.get("age_band", "adult")), "role": role, "job": String(r.get("role", "")), "traits": traits,
		"wealth": 10 + 25 * clampi(int(tw.rec.get("wealth", 1)), 0, 3), "home": place, "location": place}))
	((store.get(&"persons") as Dictionary)[id] as Dictionary)["residence"] = place
	known[key] = id
	_ids_n = (store.get(&"extra") as Dictionary).size()
	return id


## Before one more is entered: past GUESTS_MAX whoever holds no warrant and knows of no open charge goes, the longest
## without news first.
func _make_room(store: Object) -> void:
	var _qt := ValleyLife.QB()
	_make_room_q80(store)
	ValleyLife.QE("valley_law_towns._make_room", _qt)


func _make_room_q80(store: Object) -> void:
	var known := _known(store)
	if known.size() < GUESTS_MAX:
		return
	var law := ValleyLaw.of(_valley().get(&"session"))
	var open := {}
	for ch: Dictionary in law.open_charges(int(_valley().get(&"local_slot"))):
		open[int(ch.ev)] = true
	var may_go: Array = []
	for key: String in known:
		var id := int(known[key])
		var last := 0
		var keep := (store.get(&"goals") as Dictionary).has(id)
		for row: Dictionary in ((store.get(&"info") as Dictionary).get(id, []) as Array):
			last = maxi(last, int(row.learned))
			keep = keep or open.has(int(row.event))
		if not keep:
			may_go.append([last, id, key])
	may_go.sort()
	for g: Array in may_go.slice(0, maxi(1, known.size() - GUESTS_MAX + 1)):
		store.call(&"remove_person", int(g[1]))
		known.erase(String(g[2]))
	_ids_n = (store.get(&"extra") as Dictionary).size()


## Observer rows of the town's people out of doors near the player (ValleyPeople.observers_from_residents' shape). Whoever is
## not in the store yet has an id below 0 and `enrol`, which ValleyDeeds.record calls for those who saw.
func observers(store: Object) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = observers_q80(store)
	ValleyLife.QE("valley_law_towns.observers", _qt)
	return _qr


func observers_q80(store: Object) -> Array:
	var out: Array = []
	var sid := int(here().sid)
	var tw := town(sid)
	if tw == null or not tw.live or planted_blind:
		return out
	var known := _known(store)
	var at := (_valley().get(&"player_actor") as Node3D).global_position
	for a: SettlementCrowd.Agent in tw.agents:
		if (a.phase == SettlementCrowd.PH_INDOORS and not a.held) or a.age == "child" or a.pos2.distance_to(Vector2(at.x, at.z)) > SEE_M:
			continue
		var feet := a.pos if a.drawn else Vector3(a.pos2.x, _crowd().ground_y(a.pos2.x, a.pos2.y, at.y), a.pos2.y)
		var id := int(known.get(a.key, 0))
		var row := {"id": id if id != 0 else -(a.eid & 0x7FFFFFFFFFFF) - 1, "key": a.key, "pos": feet + Vector3(0.0, ValleyPeople.EYE_M, 0.0),
			"facing": Vector3(sin(a.yaw), 0.0, cos(a.yaw)), "awake": true, "activity": a.place_kind, "phase": String(a.phase)}
		if id == 0:
			row["enrol"] = enrol.bind(store, tw, a.r)
			row["watch"] = is_watch(tw, a.r)
		out.append(row)
	return out


# ------------------------------------------------------------------ who keeps which duty

## Where `duty` is done in town `sid` (TownDuties.at).
func duty(sid: int, what: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = duty_q80(sid, what)
	ValleyLife.QE("valley_law_towns.duty", _qt)
	return _qr


func duty_q80(sid: int, what: String) -> Dictionary:
	var tl := _townlife()
	return TownDuties.at(tl, _valley(), sid, what) if tl != null else {"ok": false}


## The people who do `what` in `tw`: those who work in its house, else whoever keeps it. A house raised without hands (a tower
## nobody of the town works in): the watch comes from the next house of the duty's list that has some, and the court has
## the keeper its card names, who is never met in the street.
func duty_people(tw: SettlementCrowd.Town, what: String) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = duty_people_q80(tw, what)
	ValleyLife.QE("valley_law_towns.duty_people", _qt)
	return _qr


func duty_people_q80(tw: SettlementCrowd.Town, what: String) -> Array:
	var d := duty(int(tw.rec["settlement_id"]), what)
	if not bool(d.get("ok", false)):
		return []
	var all: Array = tw.cast["residents"]
	var out := all.filter(func(r: Dictionary) -> bool: return String(r.get("work", "")) == String(d["building_id"]) and String(r.get("age_band", "")) != "child")
	if out.is_empty():
		var k := keeper_of(tw, String(d["building_id"]), String(d["keeper"]))
		if not k.is_empty():
			return [k]
		if what != "watch":
			return [{"id": "%s_keeper_%s" % [tw.rec["id"], d["building_id"]], "name": String(d["keeper"]), "role": "official"}] if String(d["keeper"]) != "" else []
		var houses := _townlife().businesses(_valley()).filter(func(b: Dictionary) -> bool: return String(b["sid"]) == "s%d" % int(tw.rec["settlement_id"]))
		for kind: String in (TownDuties.row_of(what)["kinds"] as Array):
			for b: Dictionary in houses:
				if String(b["kind"]) == kind and out.is_empty():
					out = all.filter(func(r: Dictionary) -> bool: return String(r.get("work", "")) == String(b.get("building_id", "")) and String(r.get("age_band", "")) != "child")
	return out


var _watch: Dictionary = {}         # settlement id -> {resident key: true}


func is_watch(tw: SettlementCrowd.Town, r: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_watch_q80(tw, r)
	ValleyLife.QE("valley_law_towns.is_watch", _qt)
	return _qr


func is_watch_q80(tw: SettlementCrowd.Town, r: Dictionary) -> bool:
	var sid := int(tw.rec["settlement_id"])
	if not _watch.has(sid):
		var ks := {}
		for w: Dictionary in duty_people(tw, "watch"):
			ks[String(w["id"])] = true
		_watch[sid] = ks
	return (_watch[sid] as Dictionary).has(String(r["id"]))


## The resident behind a business of `tw`: by the keeper's name, among those of its house first ({} when nobody).
static func keeper_of(tw: SettlementCrowd.Town, building_id: String, keeper: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = keeper_of_q80(tw, building_id, keeper)
	ValleyLife.QE("valley_law_towns.keeper_of", _qt)
	return _qr


static func keeper_of_q80(tw: SettlementCrowd.Town, building_id: String, keeper: String) -> Dictionary:
	var by_name: Dictionary = {}
	for r: Dictionary in tw.cast["residents"]:
		if String(r["name"]).replace("~", "").replace("  ", " ").strip_edges() != keeper.replace("~", "").strip_edges():
			continue
		if String(r.get("work", "")) == building_id or String(r.get("home", "")) == building_id:
			return r
		if by_name.is_empty():
			by_name = r
	return by_name


## The watchman of town `sid` who is told of a crime: the one nearest the player, entered in the store. "" without one.
func watch_key(sid: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = watch_key_q80(sid)
	ValleyLife.QE("valley_law_towns.watch_key", _qt)
	return _qr


func watch_key_q80(sid: int) -> String:
	var tw := town(sid)
	var store: Object = _store()
	if tw == null or store == null:
		return ""
	var body: Variant = _valley().get(&"player_actor")
	var at := Vector2((body as Node3D).global_position.x, (body as Node3D).global_position.z) if body is Node3D else Vector2.ZERO
	var best: Dictionary = {}
	var bd := INF
	for r: Dictionary in duty_people(tw, "watch"):
		var a: SettlementCrowd.Agent = tw.by_key.get(String(r["id"]), null)
		var d := a.pos2.distance_to(at) if a != null else 1.0e6
		if d < bd:
			bd = d
			best = r
	if best.is_empty():
		return ""
	enrol(store, tw, best, "role.guard")
	return String(best["id"])


## Who hears cases in town `sid`: the keeper of its court (a Person id, 0 without one).
func judge(sid: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = judge_q80(sid)
	ValleyLife.QE("valley_law_towns.judge", _qt)
	return _qr


func judge_q80(sid: int) -> int:
	var tw := town(sid)
	var store: Object = _store()
	var who := duty_people(tw, "court") if tw != null and store != null else []
	return enrol(store, tw, who[0]) if not who.is_empty() else 0


## What resident `key` of the country says of a crime of the player's he saw himself ("" when he saw none, or was paid or
## frightened out of saying it): the newest, in the words of settlement_talk.json `witness`.
func what_saw(key: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = what_saw_q80(key)
	ValleyLife.QE("valley_law_towns.what_saw", _qt)
	return _qr


func what_saw_q80(key: String) -> String:
	var store := _store()
	var id := int(_known(store).get(key, 0)) if store != null else 0
	if id == 0:
		return ""
	var law := ValleyLaw.of(_valley().get(&"session"))
	var slot := int(_valley().get(&"local_slot"))
	var pid: int = (law.deeds() as ValleyDeeds).person_of(slot)
	var best := 0
	for row: Dictionary in ((store.get(&"info") as Dictionary).get(id, []) as Array):
		var ev: Dictionary = (store.get(&"events") as Dictionary).get(int(row.event), {})
		if int(row.hops) == 0 and PeopleSim._is_crime_event(ev, store) and PeopleSim._actor(ev, ValleyDeeds.E.R_AGENT) == pid and not PeopleSim.keeps_quiet(store, id, int(row.event)):
			best = maxi(best, int(row.event))
	if best == 0:
		return ""
	var words: Dictionary = SettlementPeople._data(SettlementPeople.TALK_REL).get("witness", {})
	var ev2: Dictionary = (store.get(&"events") as Dictionary)[best]
	var kind := String(ValleyDeeds.E.DEED_KINDS[int(ev2.deed_kind)]).to_lower()
	var open := law.open_charges(slot).any(func(ch: Dictionary) -> bool: return int(ch.ev) == best)
	var lines: Array = words.get(kind if open and words.has(kind) else ("deed" if open else "answered"), [])
	return String(lines[posmod(id, lines.size())]) if not lines.is_empty() else ""


func _store() -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _store_q80()
	ValleyLife.QE("valley_law_towns._store", _qt)
	return _qr


func _store_q80() -> Object:
	var d: Variant = (_valley().get(&"session") as Object).get(&"deeds")
	return (d as Object).call(&"ensure") if d is Object else null


# ------------------------------------------------------------------ where the law stands

## Town `sid`'s {cell, cell_door, court, fence, drop} on the ground, with the names of the houses they belong to ({cell_house,
## court_house, fence_house}); {} when there is no such town.
func places(sid: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = places_q80(sid)
	ValleyLife.QE("valley_law_towns.places", _qt)
	return _qr


func places_q80(sid: int) -> Dictionary:
	var tw := town(sid)
	if tw == null:
		return {}
	var c: Vector2 = tw.rec["pos"]
	var out := {"sid": sid, "town": SettlementServices.place_name(tw.rec)}
	var taken: Array = []
	for n: int in [2, 3]:                 # lane N: the horse market's rail on its day (in Variador the pen stood among the horses)
		taken.append_array(TownHorses.rail_of(tw.rec, n).map(func(h: Dictionary) -> Vector2: return h["pos"]))
	for want: Array in [["cell", "gaol"], ["fence", "fence"]]:
		var d := duty(sid, String(want[1]))
		var house := _building(tw, String(d.get("building_id", ""))) if bool(d.get("ok", false)) else {}
		out[want[0] + "_house"] = String(d.get("name", ""))
		var from := c
		var away := Vector2.ZERO
		if not house.is_empty():
			from = house["door"]
			away = (Vector2(house["pos"]) - from).normalized() if String(want[0]) == "fence" else Vector2.ZERO   # behind the house
			if away != Vector2.ZERO:
				from = Vector2(house["pos"]) + away * SettlementPlanner.own_half(house).length()
		var at := free_spot(tw.rec, from, taken)
		taken.append(at)
		out[want[0]] = _on_ground(at)
	var pen := Vector2((out["cell"] as Vector3).x, (out["cell"] as Vector3).z)
	out["cell_door"] = _on_ground(free_spot(tw.rec, pen, [pen], 2.6, 0.7))
	var ct := duty(sid, "court")
	out["court"] = ct["pos"] if bool(ct.get("ok", false)) else _on_ground(c)
	out["court_house"] = String(ct.get("name", ""))
	var drop := c
	for p: Dictionary in tw.rec.get("centre_pieces", []):
		if String(p["type"]).ends_with("well"):
			drop = p["pos"]
	out["drop"] = _on_ground(drop + Vector2(1.6, 0.0))
	return out


func _on_ground(p: Vector2) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _on_ground_q80(p)
	ValleyLife.QE("valley_law_towns._on_ground", _qt)
	return _qr


func _on_ground_q80(p: Vector2) -> Vector3:
	return Vector3(p.x, float((_valley().get(&"world") as Object).call(&"ground_y_at", p.x, p.y)), p.y)


static func _building(tw: SettlementCrowd.Town, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _building_q80(tw, id)
	ValleyLife.QE("valley_law_towns._building", _qt)
	return _qr


static func _building_q80(tw: SettlementCrowd.Town, id: String) -> Dictionary:
	for b: Dictionary in tw.rec["buildings"]:
		if String(b["id"]) == id:
			return b
	return {}


## The nearest free round of `r` metres to `from`, at least `least` metres off: clear of every house, the square's pieces,
## `taken` and, where that can be had, of the streets.
static func free_spot(rec: Dictionary, from: Vector2, taken: Array, least := 3.0, r := PEN_R) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = free_spot_q80(rec, from, taken, least, r)
	ValleyLife.QE("valley_law_towns.free_spot", _qt)
	return _qr


static func free_spot_q80(rec: Dictionary, from: Vector2, taken: Array, least := 3.0, r := PEN_R) -> Vector2:
	var dirs := SettlementPlanner.dodecagon()
	var in_street := Vector2.INF
	for ring in 24:
		var d := least + 1.0 * float(ring)
		for dv: Vector2 in dirs:
			var p := from + dv * d
			if not _clear_of(rec, p, r) or taken.any(func(t: Vector2) -> bool: return t.distance_to(p) < r + 1.9):
				continue
			var street := (rec.get("streets", []) as Array).any(func(st: Dictionary) -> bool:
				return SettlementPlanner.poly_dist(p, st["points"]) < float(st.get("half_width", 1.5)) + r)
			if not street:
				return p
			if in_street == Vector2.INF:
				in_street = p
	return in_street if in_street != Vector2.INF else from


static func _clear_of(rec: Dictionary, p: Vector2, r: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _clear_of_q80(rec, p, r)
	ValleyLife.QE("valley_law_towns._clear_of", _qt)
	return _qr


static func _clear_of_q80(rec: Dictionary, p: Vector2, r: float) -> bool:
	for b: Dictionary in rec["buildings"]:
		var half := SettlementPlanner.own_half(b)
		var to := p - Vector2(b["pos"])
		if to.length() > half.length() + r:
			continue
		var ax := SettlementPlanner.in_world(b, Vector2(1, 0))
		var az := SettlementPlanner.in_world(b, Vector2(0, 1))
		if absf(to.dot(ax)) < half.x + r and absf(to.dot(az)) < half.y + r:
			return false
	for pc: Dictionary in rec.get("centre_pieces", []):
		if p.distance_to(pc["pos"]) < 2.0 + r:
			return false
	return true


## How the keeper of a stall or a shop of the country meets a man whom his own town's watch holds a warrant for
## (ValleyRegard.keeper_manner, the one rule, by his nature): {manner: "refuse" | "dear" | "warn" | "", line}. `who`: his row
## in the cast. The watch, the court and the lock-up serve everybody.
func manner(tw: SettlementCrowd.Town, who: Dictionary, smith := false) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = manner_q80(tw, who, smith)
	ValleyLife.QE("valley_law_towns.manner", _qt)
	return _qr


func manner_q80(tw: SettlementCrowd.Town, who: Dictionary, smith := false) -> Dictionary:
	var s: Object = _valley().get(&"session")
	var slot := int(_valley().get(&"local_slot"))
	if tw == null or who.is_empty() or not ValleyLaw.of(s).wanted_here(slot) or is_watch(tw, who):
		return {"manner": "", "line": ""}
	var store := _store()
	var id := enrol(store, tw, who)
	var m := ValleyRegard.keeper_manner(s, slot, store, id)
	return {"manner": m, "line": ValleyRegard.keeper_line("smith" if smith and m == "refuse" else m, String(store.call(&"first_name", id))) if m != "" else ""}


func seller_manner(pt: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = seller_manner_q80(pt)
	ValleyLife.QE("valley_law_towns.seller_manner", _qt)
	return _qr


func seller_manner_q80(pt: Dictionary) -> Dictionary:
	var tw := town(int((pt["rec"] as Dictionary).get("settlement_id", 0)))
	var key := String((pt["stall"] as Dictionary).get("seller", ""))
	for r: Dictionary in (tw.cast["residents"] if tw != null else []):
		if String(r["id"]) == key:
			return manner(tw, r)
	return {"manner": "", "line": ""}


## The same at a business's card; "" in the home valley, whose own keepers and smith see to it.
func shop_manner(b: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = shop_manner_q80(b)
	ValleyLife.QE("valley_law_towns.shop_manner", _qt)
	return _qr


func shop_manner_q80(b: Dictionary) -> Dictionary:
	var sid := String(b["sid"])
	var tw := town(sid.trim_prefix("s").to_int()) if sid.begins_with("s") else null
	if tw == null or String(b["kind"]) in ["courthouse", "gaol"]:
		return {"manner": "", "line": ""}
	return manner(tw, keeper_of(tw, String(b.get("building_id", "")), String(b.get("keeper", ""))), String(b["kind"]) == "smith")


# ------------------------------------------------------------------ the deeds done there

func _presenter() -> ValleyDeedsPresenter:
	var _qt := ValleyLife.QB()
	var _qr: ValleyDeedsPresenter = _presenter_q80()
	ValleyLife.QE("valley_law_towns._presenter", _qt)
	return _qr


func _presenter_q80() -> ValleyDeedsPresenter:
	return _valley().call(&"_deeds_presenter") as ValleyDeedsPresenter


## A crime at a business's door card (TownLife's thief acts): `caught`, its keeper cries out and knows the face; else he was
## none the wiser, and it is for the street to have seen it. False when it is no crime.
func business_deed(b: Dictionary, kind: String, caught: bool) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = business_deed_q80(b, kind, caught)
	ValleyLife.QE("valley_law_towns.business_deed", _qt)
	return _qr


func business_deed_q80(b: Dictionary, kind: String, caught: bool) -> bool:
	var tw := town(int(here().sid))
	var store := _store()
	var pr := _presenter()
	if tw == null or store == null or pr == null or not ValleyDeeds.E.DEED_KINDS.has(StringName(kind)):
		return false
	var k := keeper_of(tw, String(b.get("building_id", "")), String(b.get("keeper", "")))
	var rec: Dictionary = pr._deeds().record(pr.player_slot, StringName(kind), {"victim": enrol(store, tw, k) if not k.is_empty() else 0,
		"pos": pr._player_pos(), "observers": pr.observers(), "los": pr._los, "magnitude": 0.6, "subkind": "town_" + String(b["kind"]),
		"flags": 0 if caught else ValleyDeeds.E.DF_UNSEEN_BY_VICTIM, "cries": caught})
	pr._done(rec)
	return bool(rec.get("ok", false))


## Lifting something from a stall of the country (SettlementServices' card), by the same hand as at Belorgard's stalls: a
## share of what the seller holds and one ware. A seller who is not by his stall sees nothing.
func steal_from_stall(pt: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = steal_from_stall_q80(pt)
	ValleyLife.QE("valley_law_towns.steal_from_stall", _qt)
	return _qr


func steal_from_stall_q80(pt: Dictionary) -> Dictionary:
	var tw := town(int((pt["rec"] as Dictionary).get("settlement_id", 0)))
	var pr := _presenter()
	var store := _store()
	var key := String((pt["stall"] as Dictionary).get("seller", ""))
	var who: Dictionary = {}
	for r: Dictionary in (tw.cast["residents"] if tw != null else []):
		if String(r["id"]) == key:
			who = r
	if who.is_empty() or pr == null or store == null:
		return {"ok": false, "error": "nothing worth lifting"}
	var id := enrol(store, tw, who)
	var sf: ValleySurfaces = (_valley().get(&"session") as Object).get(&"surfaces")
	var m := sf.market_of(SettlementServices.market_id(pt["rec"]))
	((store.get(&"persons") as Dictionary)[id] as Dictionary)["wealth"] = int(m.merchant_coin) * ValleyDeeds.E.FX_ONE
	var a: SettlementCrowd.Agent = tw.by_key.get(key, null)
	var at := pr._player_pos()
	var minds := a != null and a.phase != SettlementCrowd.PH_INDOORS and a.pos2.distance_to(Vector2(at.x, at.z)) <= SELLER_NEAR_M
	var rec: Dictionary = pr._deeds().steal_from_stall(pr.player_slot, at, pr.observers(), pr._los, -1,
		{"keeper": id, "flags": 0 if minds else ValleyDeeds.E.DF_UNSEEN_BY_VICTIM})
	if bool(rec.get("ok", false)):
		m.merchant_coin = maxi(0, int(m.merchant_coin) - int(rec.get("coin", 0)))
	pr._done(rec)
	return rec
