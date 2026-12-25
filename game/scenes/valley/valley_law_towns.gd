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
	var zzt := Time.get_ticks_usec()
	_lv = weakref(lv)


func _valley() -> Node:
	var zzt := Time.get_ticks_usec()
	return _lv.get_ref() as Node


func _crowd() -> SettlementCrowd:
	var zzt := Time.get_ticks_usec()
	return SettlementTalk.crowd_of(_valley())


func _townlife() -> TownLife:
	var zzt := Time.get_ticks_usec()
	var vl := ValleyLife.of(_valley())
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd _townlife:46")
	return vl.provider("townlife") as TownLife if vl != null else null


# ------------------------------------------------------------------ which town

## The country town with settlement id `sid` (null: none).
func town(sid: int) -> SettlementCrowd.Town:
	var zzt := Time.get_ticks_usec()
	var sc := _crowd()
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd town:54")
	if sc == null or sid == 0:
		return null
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd town:56")
	for tw: SettlementCrowd.Town in sc.towns:
		if int(tw.rec.get("settlement_id", 0)) == sid:
			return tw
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd town:59")
	return null


## Where the local player stands: {sid, name}; sid 0 and "" in the home valley and out in the open.
func here() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var now := Time.get_ticks_msec()
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd here:65")
	if now - _here_ms < 250 and not _here.is_empty():
		return _here
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd here:67")
	_here_ms = now
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd here:68")
	_here = {"sid": 0, "name": ""}
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd here:69")
	var lv := _valley()
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd here:70")
	var sc := _crowd()
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd here:71")
	var body: Variant = lv.get(&"player_actor") if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd here:72")
	if sc == null or not (body is Node3D) or not is_instance_valid(body):
		return _here
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd here:74")
	var p := (body as Node3D).global_position
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd here:75")
	for tw: SettlementCrowd.Town in sc.towns:
		var sid := int(tw.rec.get("settlement_id", 0))
		if sid != 0 and Vector2(p.x, p.z).distance_to(tw.rec["pos"]) <= float(tw.rec.get("radius", 60.0)) + EDGE_M:
			_here = {"sid": sid, "name": SettlementServices.place_name(tw.rec)}
			break
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd here:80")
	return _here


# ------------------------------------------------------------------ its people in the one store

func _seed() -> int:
	var zzt := Time.get_ticks_usec()
	var sc := _crowd()
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd _seed:87")
	return sc.seed_val * 7919 + 0x7A11 if sc != null else 1


## The Person ids of residents already entered, by key.
func _known(store: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ex: Dictionary = store.get(&"extra")
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd _known:93")
	if _ids_of != store.get_instance_id() or _ids_n != ex.size():
		_ids.clear()
		_ids_of = store.get_instance_id()
		_ids_n = ex.size()
		for id: int in ex:
			if bool(store.call(&"is_visitor", id)):
				_ids[String((ex[id] as Dictionary).get("key", ""))] = id
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd _known:100")
	return _ids


## The store's place of town `tw`, made on first need.
func place_of(store: Object, tw: SettlementCrowd.Town) -> int:
	var zzt := Time.get_ticks_usec()
	var key := StringName(PLACE_KEY + str(int(tw.rec["settlement_id"])))
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd place_of:106")
	var id := int(store.call(&"place_by_key", key))
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd place_of:107")
	return id if id != 0 else int(store.call(&"add_place", ValleyDeeds.E.T_SETTLEMENT, &"settlement", SettlementServices.place_name(tw.rec), 0, key))


## Resident `r` of `tw` (a row of its cast) as a Person of the store, entered on first need. `role` "" takes his own trade.
func enrol(store: Object, tw: SettlementCrowd.Town, r: Dictionary, role := "") -> int:
	var zzt := Time.get_ticks_usec()
	var key := String(r["id"])
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd enrol:113")
	var known := _known(store)
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd enrol:114")
	if known.has(key):
		return int(known[key])
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd enrol:116")
	_make_room(store)
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd enrol:117")
	var eid := AiData.key_id(key)
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd enrol:118")
	var traits: Array = []
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd enrol:119")
	for i in 8:
		traits.append(RealmRng.draw_int_range(_seed(), eid, RealmRng.STREAM_GEN_TRAITS, i, 0, -45, 65))
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd enrol:121")
	if role == "":
		role = "role.guard" if is_watch(tw, r) else HamletPeople._role(String(r.get("role", "commoner")))
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd enrol:123")
	var place := place_of(store, tw)
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd enrol:124")
	var nm := String(r["name"])
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd enrol:125")
	var id := int(store.call(&"add_person", {"key": key, "name": nm, "first": nm.get_slice(" ", 0), "sex": String(r.get("sex", "m")),
		"age_band": String(r.get("age_band", "adult")), "role": role, "job": String(r.get("role", "")), "traits": traits,
		"wealth": 10 + 25 * clampi(int(tw.rec.get("wealth", 1)), 0, 3), "home": place, "location": place}))
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd enrol:128")
	((store.get(&"persons") as Dictionary)[id] as Dictionary)["residence"] = place
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd enrol:129")
	known[key] = id
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd enrol:130")
	_ids_n = (store.get(&"extra") as Dictionary).size()
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd enrol:131")
	return id


## Before one more is entered: past GUESTS_MAX whoever holds no warrant and knows of no open charge goes, the longest
## without news first.
func _make_room(store: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var known := _known(store)
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd _make_room:138")
	if known.size() < GUESTS_MAX:
		return
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd _make_room:140")
	var law := ValleyLaw.of(_valley().get(&"session"))
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd _make_room:141")
	var open := {}
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd _make_room:142")
	for ch: Dictionary in law.open_charges(int(_valley().get(&"local_slot"))):
		open[int(ch.ev)] = true
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd _make_room:144")
	var may_go: Array = []
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd _make_room:145")
	for key: String in known:
		var id := int(known[key])
		var last := 0
		var keep := (store.get(&"goals") as Dictionary).has(id)
		for row: Dictionary in ((store.get(&"info") as Dictionary).get(id, []) as Array):
			last = maxi(last, int(row.learned))
			keep = keep or open.has(int(row.event))
		if not keep:
			may_go.append([last, id, key])
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd _make_room:154")
	may_go.sort()
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd _make_room:155")
	for g: Array in may_go.slice(0, maxi(1, known.size() - GUESTS_MAX + 1)):
		store.call(&"remove_person", int(g[1]))
		known.erase(String(g[2]))
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd _make_room:158")
	_ids_n = (store.get(&"extra") as Dictionary).size()


## Observer rows of the town's people out of doors near the player (ValleyPeople.observers_from_residents' shape). Whoever is
## not in the store yet has an id below 0 and `enrol`, which ValleyDeeds.record calls for those who saw.
func observers(store: Object) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd observers:165")
	var sid := int(here().sid)
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd observers:166")
	var tw := town(sid)
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd observers:167")
	if tw == null or not tw.live or planted_blind:
		return out
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd observers:169")
	var known := _known(store)
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd observers:170")
	var at := (_valley().get(&"player_actor") as Node3D).global_position
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd observers:171")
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
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd observers:182")
	return out


# ------------------------------------------------------------------ who keeps which duty

## Where `duty` is done in town `sid` (TownDuties.at).
func duty(sid: int, what: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var tl := _townlife()
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd duty:190")
	return TownDuties.at(tl, _valley(), sid, what) if tl != null else {"ok": false}


## The people who do `what` in `tw`: those who work in its house, else whoever keeps it. A house raised without hands (a tower
## nobody of the town works in): the watch comes from the next house of the duty's list that has some, and the court has
## the keeper its card names, who is never met in the street.
func duty_people(tw: SettlementCrowd.Town, what: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var d := duty(int(tw.rec["settlement_id"]), what)
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd duty_people:198")
	if not bool(d.get("ok", false)):
		return []
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd duty_people:200")
	var all: Array = tw.cast["residents"]
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd duty_people:201")
	var out := all.filter(func(r: Dictionary) -> bool: return String(r.get("work", "")) == String(d["building_id"]) and String(r.get("age_band", "")) != "child")
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd duty_people:202")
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
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd duty_people:213")
	return out


var _watch: Dictionary = {}         # settlement id -> {resident key: true}


func is_watch(tw: SettlementCrowd.Town, r: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var sid := int(tw.rec["settlement_id"])
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd is_watch:221")
	if not _watch.has(sid):
		var ks := {}
		for w: Dictionary in duty_people(tw, "watch"):
			ks[String(w["id"])] = true
		_watch[sid] = ks
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd is_watch:226")
	return (_watch[sid] as Dictionary).has(String(r["id"]))


## The resident behind a business of `tw`: by the keeper's name, among those of its house first ({} when nobody).
static func keeper_of(tw: SettlementCrowd.Town, building_id: String, keeper: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var by_name: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd keeper_of:232")
	for r: Dictionary in tw.cast["residents"]:
		if String(r["name"]).replace("~", "").replace("  ", " ").strip_edges() != keeper.replace("~", "").strip_edges():
			continue
		if String(r.get("work", "")) == building_id or String(r.get("home", "")) == building_id:
			return r
		if by_name.is_empty():
			by_name = r
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd keeper_of:239")
	return by_name


## The watchman of town `sid` who is told of a crime: the one nearest the player, entered in the store. "" without one.
func watch_key(sid: int) -> String:
	var zzt := Time.get_ticks_usec()
	var tw := town(sid)
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd watch_key:245")
	var store: Object = _store()
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd watch_key:246")
	if tw == null or store == null:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd watch_key:248")
	var body: Variant = _valley().get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd watch_key:249")
	var at := Vector2((body as Node3D).global_position.x, (body as Node3D).global_position.z) if body is Node3D else Vector2.ZERO
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd watch_key:250")
	var best: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd watch_key:251")
	var bd := INF
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd watch_key:252")
	for r: Dictionary in duty_people(tw, "watch"):
		var a: SettlementCrowd.Agent = tw.by_key.get(String(r["id"]), null)
		var d := a.pos2.distance_to(at) if a != null else 1.0e6
		if d < bd:
			bd = d
			best = r
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd watch_key:258")
	if best.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd watch_key:260")
	enrol(store, tw, best, "role.guard")
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd watch_key:261")
	return String(best["id"])


## Who hears cases in town `sid`: the keeper of its court (a Person id, 0 without one).
func judge(sid: int) -> int:
	var zzt := Time.get_ticks_usec()
	var tw := town(sid)
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd judge:267")
	var store: Object = _store()
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd judge:268")
	var who := duty_people(tw, "court") if tw != null and store != null else []
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd judge:269")
	return enrol(store, tw, who[0]) if not who.is_empty() else 0


## What resident `key` of the country says of a crime of the player's he saw himself ("" when he saw none, or was paid or
## frightened out of saying it): the newest, in the words of settlement_talk.json `witness`.
func what_saw(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	var store := _store()
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd what_saw:276")
	var id := int(_known(store).get(key, 0)) if store != null else 0
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd what_saw:277")
	if id == 0:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd what_saw:279")
	var law := ValleyLaw.of(_valley().get(&"session"))
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd what_saw:280")
	var slot := int(_valley().get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd what_saw:281")
	var pid: int = (law.deeds() as ValleyDeeds).person_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd what_saw:282")
	var best := 0
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd what_saw:283")
	for row: Dictionary in ((store.get(&"info") as Dictionary).get(id, []) as Array):
		var ev: Dictionary = (store.get(&"events") as Dictionary).get(int(row.event), {})
		if int(row.hops) == 0 and PeopleSim._is_crime_event(ev, store) and PeopleSim._actor(ev, ValleyDeeds.E.R_AGENT) == pid and not PeopleSim.keeps_quiet(store, id, int(row.event)):
			best = maxi(best, int(row.event))
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd what_saw:287")
	if best == 0:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd what_saw:289")
	var words: Dictionary = SettlementPeople._data(SettlementPeople.TALK_REL).get("witness", {})
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd what_saw:290")
	var ev2: Dictionary = (store.get(&"events") as Dictionary)[best]
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd what_saw:291")
	var kind := String(ValleyDeeds.E.DEED_KINDS[int(ev2.deed_kind)]).to_lower()
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd what_saw:292")
	var open := law.open_charges(slot).any(func(ch: Dictionary) -> bool: return int(ch.ev) == best)
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd what_saw:293")
	var lines: Array = words.get(kind if open and words.has(kind) else ("deed" if open else "answered"), [])
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd what_saw:294")
	return String(lines[posmod(id, lines.size())]) if not lines.is_empty() else ""


func _store() -> Object:
	var zzt := Time.get_ticks_usec()
	var d: Variant = (_valley().get(&"session") as Object).get(&"deeds")
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd _store:299")
	return (d as Object).call(&"ensure") if d is Object else null


# ------------------------------------------------------------------ where the law stands

## Town `sid`'s {cell, cell_door, court, fence, drop} on the ground, with the names of the houses they belong to ({cell_house,
## court_house, fence_house}); {} when there is no such town.
func places(sid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var tw := town(sid)
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd places:308")
	if tw == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd places:310")
	var c: Vector2 = tw.rec["pos"]
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd places:311")
	var out := {"sid": sid, "town": SettlementServices.place_name(tw.rec)}
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd places:312")
	var taken: Array = []
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd places:313")
	for n: int in [2, 3]:                 # lane N: the horse market's rail on its day (in Variador the pen stood among the horses)
		taken.append_array(TownHorses.rail_of(tw.rec, n).map(func(h: Dictionary) -> Vector2: return h["pos"]))
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd places:315")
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
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd places:329")
	var pen := Vector2((out["cell"] as Vector3).x, (out["cell"] as Vector3).z)
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd places:330")
	out["cell_door"] = _on_ground(free_spot(tw.rec, pen, [pen], 2.6, 0.7))
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd places:331")
	var ct := duty(sid, "court")
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd places:332")
	out["court"] = ct["pos"] if bool(ct.get("ok", false)) else _on_ground(c)
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd places:333")
	out["court_house"] = String(ct.get("name", ""))
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd places:334")
	var drop := c
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd places:335")
	for p: Dictionary in tw.rec.get("centre_pieces", []):
		if String(p["type"]).ends_with("well"):
			drop = p["pos"]
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd places:338")
	out["drop"] = _on_ground(drop + Vector2(1.6, 0.0))
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd places:339")
	return out


func _on_ground(p: Vector2) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return Vector3(p.x, float((_valley().get(&"world") as Object).call(&"ground_y_at", p.x, p.y)), p.y)


static func _building(tw: SettlementCrowd.Town, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for b: Dictionary in tw.rec["buildings"]:
		if String(b["id"]) == id:
			return b
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd _building:350")
	return {}


## The nearest free round of `r` metres to `from`, at least `least` metres off: clear of every house, the square's pieces,
## `taken` and, where that can be had, of the streets.
static func free_spot(rec: Dictionary, from: Vector2, taken: Array, least := 3.0, r := PEN_R) -> Vector2:
	var zzt := Time.get_ticks_usec()
	var dirs := SettlementPlanner.dodecagon()
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd free_spot:357")
	var in_street := Vector2.INF
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd free_spot:358")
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
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd free_spot:370")
	return in_street if in_street != Vector2.INF else from


static func _clear_of(rec: Dictionary, p: Vector2, r: float) -> bool:
	var zzt := Time.get_ticks_usec()
	for b: Dictionary in rec["buildings"]:
		var half := SettlementPlanner.own_half(b)
		var to := p - Vector2(b["pos"])
		if to.length() > half.length() + r:
			continue
		var ax := SettlementPlanner.in_world(b, Vector2(1, 0))
		var az := SettlementPlanner.in_world(b, Vector2(0, 1))
		if absf(to.dot(ax)) < half.x + r and absf(to.dot(az)) < half.y + r:
			return false
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd _clear_of:383")
	for pc: Dictionary in rec.get("centre_pieces", []):
		if p.distance_to(pc["pos"]) < 2.0 + r:
			return false
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd _clear_of:386")
	return true


## How the keeper of a stall or a shop of the country meets a man whom his own town's watch holds a warrant for
## (ValleyRegard.keeper_manner, the one rule, by his nature): {manner: "refuse" | "dear" | "warn" | "", line}. `who`: his row
## in the cast. The watch, the court and the lock-up serve everybody.
func manner(tw: SettlementCrowd.Town, who: Dictionary, smith := false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = _valley().get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd manner:394")
	var slot := int(_valley().get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd manner:395")
	if tw == null or who.is_empty() or not ValleyLaw.of(s).wanted_here(slot) or is_watch(tw, who):
		return {"manner": "", "line": ""}
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd manner:397")
	var store := _store()
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd manner:398")
	var id := enrol(store, tw, who)
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd manner:399")
	var m := ValleyRegard.keeper_manner(s, slot, store, id)
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd manner:400")
	return {"manner": m, "line": ValleyRegard.keeper_line("smith" if smith and m == "refuse" else m, String(store.call(&"first_name", id))) if m != "" else ""}


func seller_manner(pt: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var tw := town(int((pt["rec"] as Dictionary).get("settlement_id", 0)))
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd seller_manner:405")
	var key := String((pt["stall"] as Dictionary).get("seller", ""))
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd seller_manner:406")
	for r: Dictionary in (tw.cast["residents"] if tw != null else []):
		if String(r["id"]) == key:
			return manner(tw, r)
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd seller_manner:409")
	return {"manner": "", "line": ""}


## The same at a business's card; "" in the home valley, whose own keepers and smith see to it.
func shop_manner(b: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid := String(b["sid"])
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd shop_manner:415")
	var tw := town(sid.trim_prefix("s").to_int()) if sid.begins_with("s") else null
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd shop_manner:416")
	if tw == null or String(b["kind"]) in ["courthouse", "gaol"]:
		return {"manner": "", "line": ""}
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd shop_manner:418")
	return manner(tw, keeper_of(tw, String(b.get("building_id", "")), String(b.get("keeper", ""))), String(b["kind"]) == "smith")


# ------------------------------------------------------------------ the deeds done there

func _presenter() -> ValleyDeedsPresenter:
	var zzt := Time.get_ticks_usec()
	return _valley().call(&"_deeds_presenter") as ValleyDeedsPresenter


## A crime at a business's door card (TownLife's thief acts): `caught`, its keeper cries out and knows the face; else he was
## none the wiser, and it is for the street to have seen it. False when it is no crime.
func business_deed(b: Dictionary, kind: String, caught: bool) -> bool:
	var zzt := Time.get_ticks_usec()
	var tw := town(int(here().sid))
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd business_deed:431")
	var store := _store()
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd business_deed:432")
	var pr := _presenter()
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd business_deed:433")
	if tw == null or store == null or pr == null or not ValleyDeeds.E.DEED_KINDS.has(StringName(kind)):
		return false
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd business_deed:435")
	var k := keeper_of(tw, String(b.get("building_id", "")), String(b.get("keeper", "")))
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd business_deed:436")
	var rec: Dictionary = pr._deeds().record(pr.player_slot, StringName(kind), {"victim": enrol(store, tw, k) if not k.is_empty() else 0,
		"pos": pr._player_pos(), "observers": pr.observers(), "los": pr._los, "magnitude": 0.6, "subkind": "town_" + String(b["kind"]),
		"flags": 0 if caught else ValleyDeeds.E.DF_UNSEEN_BY_VICTIM, "cries": caught})
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd business_deed:439")
	pr._done(rec)
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd business_deed:440")
	return bool(rec.get("ok", false))


## Lifting something from a stall of the country (SettlementServices' card), by the same hand as at Belorgard's stalls: a
## share of what the seller holds and one ware. A seller who is not by his stall sees nothing.
func steal_from_stall(pt: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var tw := town(int((pt["rec"] as Dictionary).get("settlement_id", 0)))
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd steal_from_stall:447")
	var pr := _presenter()
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd steal_from_stall:448")
	var store := _store()
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd steal_from_stall:449")
	var key := String((pt["stall"] as Dictionary).get("seller", ""))
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd steal_from_stall:450")
	var who: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd steal_from_stall:451")
	for r: Dictionary in (tw.cast["residents"] if tw != null else []):
		if String(r["id"]) == key:
			who = r
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd steal_from_stall:454")
	if who.is_empty() or pr == null or store == null:
		return {"ok": false, "error": "nothing worth lifting"}
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd steal_from_stall:456")
	var id := enrol(store, tw, who)
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd steal_from_stall:457")
	var sf: ValleySurfaces = (_valley().get(&"session") as Object).get(&"surfaces")
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd steal_from_stall:458")
	var m := sf.market_of(SettlementServices.market_id(pt["rec"]))
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd steal_from_stall:459")
	((store.get(&"persons") as Dictionary)[id] as Dictionary)["wealth"] = int(m.merchant_coin) * ValleyDeeds.E.FX_ONE
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd steal_from_stall:460")
	var a: SettlementCrowd.Agent = tw.by_key.get(key, null)
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd steal_from_stall:461")
	var at := pr._player_pos()
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd steal_from_stall:462")
	var minds := a != null and a.phase != SettlementCrowd.PH_INDOORS and a.pos2.distance_to(Vector2(at.x, at.z)) <= SELLER_NEAR_M
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd steal_from_stall:463")
	var rec: Dictionary = pr._deeds().steal_from_stall(pr.player_slot, at, pr.observers(), pr._los, -1,
		{"keeper": id, "flags": 0 if minds else ValleyDeeds.E.DF_UNSEEN_BY_VICTIM})
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd steal_from_stall:465")
	if bool(rec.get("ok", false)):
		m.merchant_coin = maxi(0, int(m.merchant_coin) - int(rec.get("coin", 0)))
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd steal_from_stall:467")
	pr._done(rec)
	zzt = LoadTrace.zz(zzt, "valley_law_towns.gd steal_from_stall:468")
	return rec
