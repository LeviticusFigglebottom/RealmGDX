class_name HouseDoors
extends RefCounted
## Lane N (docs/cloud/n/reach/house_doors.md): how the leaf of every house's door stands, for whoever builds and turns it (ROOMS), and who is
## going through it. A town house stood wide open and lit at eleven at night.
##
##   HouseDoors.of(lv).near(pos)     the one call, each frame: {id -> row} of the houses about `pos`
##   HouseDoors.of(lv).leaf(id)      one house: {id, leaf, why, yields, passing: [{key, way, at}], door, out, w, h}; {} for no house of ours
##   HouseDoors.of(lv).day(id)       its whole day: 24 rows {leaf, why, goes_in: [names], goes_out: [names]}
##   HouseDoors.rule(facts)          the rule alone, pure
##
## `id`: a house of Belorgard by its site (HomeVisits.homes, ValleyHomes' three), a house of the country by its building id.
## `leaf`: "open" (it stands open), "latch" (shut, gives way to anybody), "bar" (shut, gives way to its own people only).
## `yields`: whether it gives way to the player of this screen: not barred, his own house, or he is inside: nobody is shut in, and nobody out of his own bed.
## `passing`: its people who are going in or coming out at this moment (way "in" | "out", at: where they are): the leaf is opened before them and shut
## after them, whatever `leaf` says. Every one of them has a key.
## It asks those who know already: the hours of a business TownLife, a home's people HomeVisits.answers, his own houses
## ValleyHomes. So the door never says another thing than the card at it. Rules: data/world/house_doors.json. Nothing is saved, no dice.

const DATA_REL := "world/house_doors.json"
const META := &"house_doors"
const OPEN := "open"
const LATCH := "latch"
const BAR := "bar"
const FRESH_MIN := 5               # a row holds so many minutes of the clock, and never over the turn of an hour
const ASKS := 3                    # so many old rows are asked anew in one call of `near`; the others keep their word a frame longer

## Planted faults for the tests: "wide" (every door stands open, as it was), "locked_out" (nobody is seen going through, and his own door does not know him).
static var planted := ""

var _lv: WeakRef = null
var _plan_of := 0                  # the country `_country` was read from
var _country: Dictionary = {}      # building id -> {h (HomeVisits' house), c: Vector2}
var _biz: Dictionary = {}          # building id -> its business
var _biz_of := ""
var _kept: Dictionary = {}         # id -> [row, the clock's minute it was asked in]
var _asks := 0                     # rows `near` may still ask anew in this call


static func of(lv: Node) -> HouseDoors:
	if lv.has_meta(META):
		return lv.get_meta(META) as HouseDoors
	var d := HouseDoors.new()
	d._lv = weakref(lv)
	lv.set_meta(META, d)
	return d


static func rules() -> Dictionary:
	return SettlementPeople._data(DATA_REL)


# ------------------------------------------------------------------ the rule

## `f`: {empty, his ("" | "mine" | "held"), biz (its kind, "" for none), trade_open, shut_why, home_open (somebody would answer), home_why, day, wet, winter}.
static func rule(f: Dictionary) -> Dictionary:
	if planted == "wide":
		return {"leaf": OPEN, "why": "planted"}
	match String(f.get("his", "")):
		"held":
			return {"leaf": BAR, "why": "held"}
		"mine":
			return {"leaf": LATCH, "why": "mine"}
	if bool(f.get("empty", false)):
		return {"leaf": BAR, "why": "empty"}
	var kind := String(f.get("biz", ""))
	if kind == "":
		return {"leaf": LATCH if bool(f.get("home_open", false)) else BAR, "why": String(f.get("home_why", ""))}
	if not bool(f.get("trade_open", false)):
		var w := String(f.get("shut_why", ""))
		return {"leaf": BAR, "why": w if w != "" else "shut"}
	var so: Dictionary = rules()["stand_open"]
	if not (so["kinds"] as Array).has(kind) or not bool(f.get("day", true)):
		return {"leaf": LATCH, "why": "trade"}
	if bool(f.get("wet", false)):
		return {"leaf": LATCH, "why": "weather"}
	if bool(f.get("winter", false)) and not (so["hot"] as Array).has(kind):
		return {"leaf": LATCH, "why": "cold"}
	return {"leaf": OPEN, "why": "trade"}


# ------------------------------------------------------------------ the houses

func near(pos: Vector3, within_m := -1.0) -> Dictionary:
	var lv := _lv.get_ref() as Node
	var out := {}
	if lv == null:
		return out
	var m := within_m if within_m > 0.0 else float(rules()["near_m"])
	_asks = ASKS
	var hv := _visits(lv)
	var hs := hv.homes(lv) if hv != null else {}
	for site: String in hs:
		if (hs[site]["door"] as Vector3).distance_squared_to(pos) < m * m:
			out[site] = _leaf(lv, site, false)
	_read_country(lv)
	for bid: String in _country:
		if (_country[bid]["c"] as Vector2).distance_squared_to(Vector2(pos.x, pos.z)) < m * m:
			var r := _leaf(lv, bid, false)
			if not r.is_empty():
				out[bid] = r
	return out


func leaf(id: String) -> Dictionary:
	var lv := _lv.get_ref() as Node
	return _leaf(lv, id, true) if lv != null else {}


func _leaf(lv: Node, id: String, at_once: bool) -> Dictionary:
	var now := floori(TownLife.now_min(lv))
	var was: Array = _kept.get(id, [])
	var old := was.is_empty() or now < int(was[1]) or now - int(was[1]) >= FRESH_MIN or now / 60 != int(was[1]) / 60
	if old and not was.is_empty() and not at_once:
		old = _asks > 0
		_asks -= int(old)
	if old:
		var at := _door(lv, id)
		was = [at if at.is_empty() else at.merged({"id": id}).merged(rule(_facts(lv, id, -1))), now]
		_kept[id] = was
	var r: Dictionary = (was[0] as Dictionary).duplicate()
	if r.is_empty():
		return r
	r["passing"] = _passing(lv, id, r)
	r["yields"] = String(r["leaf"]) != BAR or (planted != "locked_out" and (_his(lv, id) == "mine" or _inside(lv, r)))
	return r


## The day of house `id` by the clock: what its door does in each hour, and who of its people goes in and comes out in it.
func day(id: String) -> Array:
	var lv := _lv.get_ref() as Node
	var out: Array = []
	if lv == null or _door(lv, id).is_empty():
		return out
	var people := _people(lv, id)
	for h in 24:
		var r := rule(_facts(lv, id, h))
		var goes_in: Array[String] = []
		var goes_out: Array[String] = []
		for p: Dictionary in people:
			var was: bool = p["in"][posmod(h - 1, 24)]
			var now_in: bool = p["in"][h]
			if was != now_in:
				(goes_in if now_in else goes_out).append(String(p["name"]))
		out.append(r.merged({"goes_in": goes_in, "goes_out": goes_out}))
	return out


# ------------------------------------------------------------------ what is known of a house

static func _visits(lv: Node) -> HomeVisits:
	return ValleyLife.of(lv).provider("home_visits") as HomeVisits


static func _life(lv: Node) -> TownLife:
	return ValleyLife.of(lv).provider("townlife") as TownLife


func _read_country(lv: Node) -> void:
	var w := lv.get(&"world") as ValleyWorld
	var d: RegionDesign = w.region.design if w != null and w.region != null else null
	var nid := d.get_instance_id() if d != null else 0
	if nid == _plan_of:
		return
	_plan_of = nid
	_country.clear()
	_kept.clear()
	if d == null:
		return
	for rec: Dictionary in d.settlement_recs:
		var empty := SettlementPeople.vacant_homes(rec)
		for b: Dictionary in rec["buildings"]:
			_country[String(b["id"])] = {"rec": rec, "b": b, "c": b["pos"], "empty": empty.has(String(b["id"]))}


func _business(lv: Node, id: String) -> Dictionary:
	if not _country.has(id):
		return _visits(lv).business_of(lv, id)
	var tl := _life(lv)
	var towns := tl.towns(lv)
	var key := "%s %d %d" % [tl._towns_key, towns.size(), tl.region_plans]
	if key != _biz_of:
		_biz_of = key
		_biz.clear()
		for t: Dictionary in towns:
			for z: Dictionary in t["businesses"]:
				if not _biz.has(String(z["building_id"])):
					_biz[String(z["building_id"])] = z
	return _biz.get(id, {})


## {door, out, w, h}: its doorway in the world.
func _door(lv: Node, id: String) -> Dictionary:
	_read_country(lv)
	if _country.has(id):
		var h := _visits(lv)._house(lv, (lv.get(&"world") as ValleyWorld).region.design, _country[id]["rec"], _country[id]["b"])
		var dr: Dictionary = h["door"]
		if not _stands(_country[id]["b"]):
			return {}
		return {"door": dr["door"], "out": dr["out_dir"], "w": float(dr["width"]), "h": float(dr["height"]), "kind": String(dr["kind"])}
	var w := lv.get(&"world") as ValleyWorld
	var hs := _visits(lv).homes(lv)
	var v: Dictionary = hs[id] if hs.has(id) else (w.home_inside(id) if w != null and _own_row(lv, id).size() > 0 else {})
	return {} if v.is_empty() else {"door": v["door"], "out": v["out"], "w": float(v["w"]), "h": float(v["h"]), "kind": "house"}


static func _stands(b: Dictionary) -> bool:
	return SettlementPeople._stands(b)


## The row of ValleyHomes for a house that can be bought, {} for any other.
func _own_row(lv: Node, id: String) -> Dictionary:
	var homes := ValleyHomes.of(lv.get(&"session") as Object)
	if homes == null:
		return {}
	if _country.has(id):
		return homes.house(ValleyHomesCountry.site_of(int((_country[id]["rec"] as Dictionary).get("settlement_id", 0)), id))
	return homes.house(id)


func _his(lv: Node, id: String) -> String:
	var h := _own_row(lv, id)
	if h.is_empty():
		return ""
	var homes := ValleyHomes.of(lv.get(&"session") as Object)
	var slot := int(lv.get(&"local_slot"))
	if homes.owner_of(int(h["bid"])) != slot:
		return ""
	return "mine" if homes.door_open_for(slot, int(h["bid"])) else "held"


## What `rule` asks, at hour `hour` of today; -1: now, by the people themselves.
func _facts(lv: Node, id: String, hour: int) -> Dictionary:
	var at := TownLife.hour_of(lv) if hour < 0 else float(hour)
	var f := {"his": _his(lv, id), "empty": not _own_row(lv, id).is_empty(), "day": not HomeVisits.is_night(at), "wet": hour < 0 and _wet(lv)}
	var b := _business(lv, id)
	if not b.is_empty():
		var tl := _life(lv)
		var rh := tl.rhythm_at(lv, String(b["sid"]))
		f["biz"] = String(b["kind"])
		f["trade_open"] = TownModel.is_open(b, at, tl.crises_at(lv, String(b["sid"])), rh)
		f["shut_why"] = tl.shut_why(lv, b) if hour < 0 else ""
		f["winter"] = String(rh.get("season", "")) == "winter"
		return f
	if _country.has(id):
		var h := _visits(lv)._house(lv, (lv.get(&"world") as ValleyWorld).region.design, _country[id]["rec"], _country[id]["b"])
		var op := _visits(lv).answers(lv, h) if hour < 0 else SettlementDoors.open_for(h["door"], TownCity.household_today(lv, h["rec"], id, _visits(lv)._cast(lv, h)), hour)
		f["home_open"] = bool(op["open"])
		f["home_why"] = String(op["why"])
		return f
	var in_it := _visits(lv).household(lv, id).map(func(p: Dictionary) -> Array: return [p["zone"], p["asleep"]])
	if hour >= 0:
		in_it = _people(lv, id).map(func(p: Dictionary) -> Array: return ["homes" if bool(p["in"][hour]) else "out", at < 6.0 or at >= 22.0])
	var st := HomeVisits.state_of(in_it, HomeVisits.is_night(at))
	f["home_open"] = bool(f["day"])      # by day a neighbour's door is on the latch though nobody is in, as its card has it
	f["home_why"] = {"home": "someone_home" if bool(f["day"]) else "night", "out": "nobody_home", "asleep": "night", "resting": "resting"}[st]
	return f


## The people of house `id`: [{key, name, in: 24 bools (under its roof in that hour)}], by their day as it is today.
func _people(lv: Node, id: String) -> Array:
	var out: Array = []
	if _country.has(id):
		var h := _visits(lv)._house(lv, (lv.get(&"world") as ValleyWorld).region.design, _country[id]["rec"], _country[id]["b"])
		for r: Dictionary in TownCity.household_today(lv, h["rec"], id, _visits(lv)._cast(lv, h)).get("residents", []):
			if String(r.get("home", "")) != id and String(r.get("work", "")) != id:
				continue
			var hrs: Array = []
			for hh in 24:
				var p := SettlementDoors.place_at(r, hh)
				hrs.append(p[1] == id and p[0] in ["home", "inside", "inn"])      # theme-lint: ok (the schedule's place kinds)
			out.append({"key": String(r["id"]), "name": String(r["name"]), "in": hrs})
		return out
	var res := _visits(lv)._residents(lv)
	for a: ValleyResidents.Agent in res.agents if res != null else []:
		if String(a.person.get("home", "")) != id:
			continue
		var hrs2: Array = []
		for h2 in 24:
			var act: Dictionary = res.places.activities.get(String(res.table.at_person(a.person, h2 * 60 + 30, res.clock.is_market_day()).get("activity", "")), {})
			hrs2.append(bool(act.get("indoors", false)))
		out.append({"key": a.key, "name": String(a.person.get("speaker", a.person.get("name", ""))), "in": hrs2})
	return out


func _wet(lv: Node) -> bool:
	var crowd := SettlementTalk.crowd_of(lv)
	if crowd != null:
		return crowd.sky_asks != &""
	var res := _visits(lv)._residents(lv)
	return res != null and res.table.sky_hard()


# ------------------------------------------------------------------ who goes through

func _passing(lv: Node, id: String, r: Dictionary) -> Array:
	var out: Array = []
	if planted == "locked_out":
		return out
	var door := Vector2((r["door"] as Vector3).x, (r["door"] as Vector3).z)
	var od := Vector2((r["out"] as Vector3).x, (r["out"] as Vector3).z)
	if _country.has(id):
		var crowd := SettlementTalk.crowd_of(lv)
		for a: SettlementCrowd.Agent in crowd.drawn_agents() if crowd != null else []:
			if a.walk == null or not _at_door(a.pos2, door, od):
				continue
			var from: int = a.walk_key >> 10 if a.walk_key >= 0 else -1      # -1: he was turned on his way, and whose house it is must do
			if a.walk_to >= 0 and a.walk_to < a.spots.size() and _goes_in(a.spots[a.walk_to], id):
				out.append({"key": a.key, "way": "in", "at": a.pos})
			elif _goes_in(a.spots[from], id) if from >= 0 and from < a.spots.size() else String(a.r.get("home", "")) == id or String(a.r.get("work", "")) == id:
				out.append({"key": a.key, "way": "out", "at": a.pos})
		return out
	var res := _visits(lv)._residents(lv)
	for a2: ValleyResidents.Agent in res.agents if res != null else []:
		if a2.phase != ValleyResidents.PH_WALK or String(a2.person.get("home", "")) != id or not _at_door(Vector2(a2.pos.x, a2.pos.z), door, od):
			continue
		out.append({"key": a2.key, "way": "in" if a2.final_phase == ValleyResidents.PH_INDOORS else "out", "at": a2.pos})
	return out


static func _goes_in(s: Dictionary, id: String) -> bool:
	return bool(s["indoors"]) and String(s["anchor"]) == "b:" + id


static func _at_door(p: Vector2, door: Vector2, out: Vector2) -> bool:
	var c: Dictionary = rules()["pass"]
	var d := p - door
	return absf(d.dot(out)) <= float(c["near_m"]) and absf(d.cross(out)) <= float(c["side_m"])


## Whether the player stands behind this door, within its house.
func _inside(lv: Node, r: Dictionary) -> bool:
	var pc := lv.get(&"player_actor") as Node3D
	if pc == null or not is_instance_valid(pc):
		return false
	var id := String(r["id"])
	var p := pc.global_position
	if not _country.has(id):
		var hs := _visits(lv).homes(lv)
		if hs.has(id):
			return HomeVisits.within(hs[id], p)
		var fr := (ValleyLife.of(lv).provider("property") as ValleyHomesLife).room.frame(lv, id)
		return ValleyHouseRoom.in_house(fr, p)
	var b: Dictionary = _country[id]["b"]
	var half: Vector2 = b["half"]
	if (p - (r["door"] as Vector3)).dot(r["out"] as Vector3) > 0.1 or absf(p.y - (r["door"] as Vector3).y) > 9.0:
		return false
	var x := SettlementPlanner.in_world(b, Vector2(1, 0))
	var z := SettlementPlanner.in_world(b, Vector2(0, 1))
	var d := Vector2(p.x, p.z) - (b["pos"] as Vector2)
	return absf(d.dot(x)) <= maxf(half.x, half.y) + 0.5 and absf(d.dot(z)) <= maxf(half.x, half.y) + 0.5
