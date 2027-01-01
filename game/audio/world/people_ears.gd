class_name PeopleEars
extends RefCounted
## What PeopleVoice has to know of the people and is not a fact of the listener's own place (SoundFacts): who stands and
## walks near him, whose hands work, which town has a bell, what host is on the road, what has befallen. Read from the
## live valley (duck typed, looks up, never makes) a few times a second. A test fills these fields by hand.
##
## `folk` holds the agents themselves (ValleyResidents.Agent, SettlementCrowd.Agent: both have pos, speed_now, t, anim,
## phase, eid), so that a step or a blow can follow the drawn body from frame to frame.

const FOLK_M := 60.0
const FOLK_MAX := 90

var folk: Array = []                  # the agents within FOLK_M that are out of doors, nearest first
var folk_n := 0                       # how many are out of doors within the near and
var folk_wide := 0                    # the wide ring (PeopleVoice sets the rings)
var folk_at := Vector3.ZERO           # their middle
var doors: Array = []                 # [{id, pos, in: bool}] who just went in (true) or came out
var works: Array = []                 # [{id, kind, pos, n}] work buildings and wells near him, n people at it
var inn := {}                         # {pos, n} the nearest inn and who sits in it
var council := {}                     # {pos} while the council sits
var towns: Array = []                 # [{id, pos, tier, culture, size, bell: Vector3}] that can be heard
var hosts: Array = []                 # [{id, pos, dist, culture, hostile}] armies on the road, by where they are
var battle := {}                      # {pos, n, culture} two lines fighting
var camp := {}                        # {pos, culture} the besiegers
var crises: Array = []                # the start town's: siege, fire, war ...
var feast := ""
var curfew := false
var sites: Array = []                 # the matter sites (ValleyMatterSite: region, watch) whose fires and breakages are heard
var load := {"weight": "common", "gear": ""}
var near_m := 26.0
var wide_m := 55.0
var inn_zones: Array = []
var _in: Dictionary = {}              # agent id -> was indoors
var _bell: Dictionary = {}            # town id -> [size, Vector3]
var temple := {}                      # {pos, culture} the nearest house of prayer
var _temple: Dictionary = {}          # town id -> Vector3 (INF: it has none)
var _slow := 0


## `every` fourth call also reads what changes slowly (towns, hosts, events).
func read(lv: Node, f: SoundFacts, cfg: Dictionary) -> void:
	var cr: Dictionary = cfg.get("crowd", {})
	inn_zones = (cr.get("inn", {}) as Dictionary).get("zones", [])
	near_m = float(cr.get("near_m", near_m))
	wide_m = float(cr.get("wide_m", wide_m))
	doors.clear()
	if f.place == SoundFacts.DUNGEON:
		folk.clear()
		works.clear()
		towns.clear()
		temple = {}
		hosts.clear()
		inn = {}
		council = {}
		battle = {}
		camp = {}
		folk_n = 0
		folk_wide = 0
		return
	var ai := _obj(lv, &"ai_director")
	var crowd := SettlementTalk.crowd_of(lv)
	_read_folk(_obj(ai, &"residents"), crowd, f)
	if _slow % 4 == 0:
		_read_load(lv, f.slot, cfg.get("steps", {}))
		_read_towns(lv, crowd, f, cfg)
	if _slow % 8 == 2:
		_read_events(lv, f, cfg)
	if _slow % 20 == 6:
		_read_hosts(lv, f, cfg)
	_slow += 1


static func _obj(o: Object, key: StringName) -> Object:
	var v: Variant = o.get(key) if o != null and is_instance_valid(o) else null
	return v as Object if v is Object and is_instance_valid(v) else null


func _read_folk(res: Object, crowd: SettlementCrowd, f: SoundFacts) -> void:
	var rows: Array = []
	var inside: Dictionary = {}                        # where they sit indoors at an inn
	if res != null:
		for a: ValleyResidents.Agent in res.get(&"agents"):
			if a.phase == ValleyResidents.PH_AWAY:
				continue
			_one(a, a.phase == ValleyResidents.PH_INDOORS, a.pos, f, rows)
			if a.phase == ValleyResidents.PH_AT and a.zone in inn_zones:
				_seat(inside, "home", a.pos)
	if crowd != null:
		for tw: SettlementCrowd.Town in crowd.towns:
			if not tw.live or f.town_near <= 0.0:
				continue
			for a: SettlementCrowd.Agent in tw.agents:
				var p := Vector3(a.pos2.x, a.pos.y if a.drawn else f.pos.y, a.pos2.y)
				var hid := a.phase == SettlementCrowd.PH_INDOORS and not a.held
				_one(a, hid, p, f, rows)
				if hid and a.place_kind == "inn":
					_seat(inside, String(tw.rec.get("id", "")), p)
	rows.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	folk.clear()
	folk_n = 0
	folk_wide = 0
	var mid := Vector3.ZERO
	for r: Array in rows:
		if folk.size() < FOLK_MAX:
			folk.append(r[1])
		if r[3]:                                       # (who sits at the inn is the inn's murmur, not the street's)
			continue
		if float(r[0]) <= near_m:
			folk_n += 1
		if float(r[0]) <= wide_m:
			folk_wide += 1
			mid += r[2]
	folk_at = mid / float(folk_wide) if folk_wide > 0 else f.pos
	inn = {}
	for k: String in inside:
		var row: Dictionary = inside[k]
		if inn.is_empty() or f.pos.distance_squared_to(row["pos"]) < f.pos.distance_squared_to(inn["pos"]):
			inn = row


static func _seat(inside: Dictionary, k: String, p: Vector3) -> void:
	if not inside.has(k):
		inside[k] = {"pos": p, "n": 0}
	inside[k]["n"] = int(inside[k]["n"]) + 1


func _one(a: Object, hid: bool, p: Vector3, f: SoundFacts, rows: Array) -> void:
	var d := Vector2(p.x - f.pos.x, p.z - f.pos.z).length()
	var id := int(a.get(&"eid"))
	if d > FOLK_M:
		_in.erase(id)
		return
	if _in.has(id) and bool(_in[id]) != hid:
		doors.append({"id": id, "pos": p, "in": hid})
	_in[id] = hid
	if not hid:
		rows.append([d, a, p, String(a.get(&"zone")) in inn_zones if a.get(&"zone") != null else false])


## What he carries and wears: heavy in mail, plate or under a load, light with next to nothing.
func _read_load(lv: Node, slot: int, st: Dictionary) -> void:
	var vg := _obj(lv, &"valley_gear")
	var gear := _obj(vg, &"gear")
	if gear == null:
		return
	var worn := ""
	for z: String in ["torso:over", "torso:mid"]:
		var it := gear.call(&"worn", z) as ItemModel
		if it != null and GearCatalog.kind(it) == &"armour":
			var row := GearCatalog.armour_row(GearCatalog.armour_base(it))
			var con := String((it.craft_profile.get("stats", {}) as Dictionary).get("construction", (row.get("constructions", [""]) as Array)[0]))
			worn = "plate" if con == "con.plate" else ("mail" if con in ["con.mail", "con.scale"] else "leather")
			break
	var led: Object = vg.call(&"ledger")
	var kg := float((led.call(&"slot_state", slot) as Dictionary).get("encumbrance_kg", 0.0)) if led != null else 0.0
	var heavy := worn in ["plate", "mail"] or kg >= float(st.get("heavy_kg", 28.0))
	load = {"weight": "heavy" if heavy else ("light" if kg < float(st.get("light_kg", 3.0)) and worn == "" else "common"),
		"gear": worn if worn != "" else ("pack" if kg >= float(st.get("heavy_kg", 28.0)) * 0.7 else "")}


func _read_towns(lv: Node, crowd: SettlementCrowd, f: SoundFacts, cfg: Dictionary) -> void:
	towns.clear()
	works.clear()
	temple = {}
	var rite: Dictionary = (cfg.get("own", {}) as Dictionary).get("rite", {})
	var b: Dictionary = cfg.get("bells", {})
	var reach := float(((cfg.get("classes", {}) as Dictionary).get("bell", {}) as Dictionary).get("reach", 1200.0))
	var world := _obj(lv, &"world")
	if world != null and world.has_method(&"get_landmarks"):
		if not _bell.has("home"):
			var lm: Dictionary = world.call(&"get_landmarks")
			for k: String in b.get("home", []):
				if lm.get(k) is Vector3:
					_bell["home"] = [String(b.get("home_size", "small")), lm[k]]
					break
			_temple["home"] = Vector3.INF
			for k: String in rite.get("home", []):
				if lm.get(k) is Vector3:
					_temple["home"] = (lm[k] as Vector3) + Vector3.UP * float(rite.get("height_m", 2.2))
					break
		if _bell.has("home"):
			var s: Object = _obj(lv, &"session")
			towns.append({"id": "home", "pos": _bell["home"][1], "tier": "village", "size": _bell["home"][0], "bell": _bell["home"][1],
				"culture": String(s.call(&"settlement_culture")) if s != null and s.has_method(&"settlement_culture") else ""})
			_nearest_temple(_temple.get("home", Vector3.INF), String(towns[-1]["culture"]), f)
	var w: Dictionary = cfg.get("works", {})
	var near := float(w.get("near_m", 40.0))
	var res := _obj(_obj(lv, &"ai_director"), &"residents")
	if res != null:                                    # who works indoors in the start town: nobody sees his hands
		var ind: Dictionary = w.get("indoors", {})
		for a: ValleyResidents.Agent in res.get(&"agents"):
			if ind.has(a.activity) and a.phase == ValleyResidents.PH_INDOORS and a.pos.distance_to(f.pos) <= near:
				works.append({"id": a.key, "kind": String(ind[a.activity]), "pos": a.pos + Vector3.UP, "n": 1})
	if crowd == null:
		return
	for tw: SettlementCrowd.Town in crowd.towns:
		var at: Vector2 = tw.rec.get("pos", Vector2.INF)
		if not at.is_finite() or at.distance_to(Vector2(f.pos.x, f.pos.z)) > reach:
			continue
		var id := String(tw.rec.get("id", tw.idx))
		if not _bell.has(id):
			_bell[id] = _belfry(tw.rec, b, f.pos.y)
			_temple[id] = _house_of(tw.rec, rite.get("houses", []), f.pos.y, float(rite.get("height_m", 2.2)))
		towns.append({"id": id, "pos": Vector3(at.x, f.pos.y, at.y), "tier": String(tw.rec.get("tier", "hamlet")), "size": _bell[id][0], "bell": _bell[id][1], "culture": String(tw.rec.get("culture", ""))})
		if tw.live:
			_read_works(tw, f, w, near)
			_nearest_temple(_temple[id], String(tw.rec.get("culture", "")), f)


func _nearest_temple(at: Vector3, culture: String, f: SoundFacts) -> void:
	if at.is_finite() and (temple.is_empty() or f.pos.distance_squared_to(at) < f.pos.distance_squared_to(temple["pos"])):
		temple = {"pos": at, "culture": culture}


## Where the best of `kinds` (first is best) stands in a settlement's record, `height` over its floor; INF without one.
static func _house_of(rec: Dictionary, kinds: Array, y: float, height: float) -> Vector3:
	var best := kinds.size()
	var at := Vector3.INF
	for h: Dictionary in rec.get("buildings", []):
		var i := kinds.find(String(h.get("type", "")))
		if i >= 0 and i < best:
			best = i
			var p: Vector2 = h["pos"]
			at = Vector3(p.x, float(h.get("y", y)) + height, p.y)
	return at


## What a settlement tells its hours with: [how great it is ("" for none), where]. A bell needs a house that carries it; what
## another people has for a bell may stand in the middle of the place (people.json, bells.tongues, stands).
static func _belfry(rec: Dictionary, b: Dictionary, y: float) -> Array:
	var size := String((b.get("size_by_tier", {}) as Dictionary).get(String(rec.get("tier", "hamlet")), "small"))
	var at := _house_of(rec, b.get("houses", []), y, float(b.get("height_m", 11.0)))
	var tongue: Variant = (b.get("tongues", {}) as Dictionary).get(String(rec.get("culture", "")), {})
	if tongue is Dictionary and (tongue as Dictionary).get("stands", true) == false:
		var mid: Vector2 = rec.get("pos", Vector2.ZERO)
		at = Vector3(mid.x, y + 2.0, mid.y)
	return [size if at.is_finite() else "", at if at.is_finite() else Vector3.ZERO]


func _read_works(tw: SettlementCrowd.Town, f: SoundFacts, w: Dictionary, near: float) -> void:
	var here := Vector2(f.pos.x, f.pos.z)
	var at_work: Dictionary = {}
	for a: SettlementCrowd.Agent in tw.agents:
		if a.place_kind == "work" and a.phase == SettlementCrowd.PH_AT:
			var bid := String(a.r.get("work", ""))
			at_work[bid] = int(at_work.get(bid, 0)) + 1
	for h: Dictionary in tw.rec.get("buildings", []):
		var t := String(h.get("type", ""))
		var p: Vector2 = h.get("pos", Vector2.INF)
		if w.has(t) and at_work.has(String(h.get("id", ""))) and p.distance_to(here) <= near:
			works.append({"id": String(h["id"]), "kind": t, "pos": Vector3(p.x, float(h.get("y", f.pos.y)) + 1.2, p.y), "n": int(at_work[String(h["id"])])})
	for pc: Dictionary in (tw.rec.get("centre_pieces", tw.rec.get("pieces", [])) as Array):
		var t2 := String(pc.get("type", ""))
		var p2: Vector2 = pc.get("pos", Vector2.INF)
		if not w.has(t2) or p2.distance_to(here) > near:
			continue
		var n := 0
		for a: Variant in folk:
			var ap: Vector3 = (a as Object).get(&"pos")
			if Vector2(ap.x, ap.z).distance_to(p2) < 3.5:
				n += 1
		if n > 0:
			works.append({"id": "%s:%.0f:%.0f" % [t2, p2.x, p2.y], "kind": t2, "pos": Vector3(p2.x, f.pos.y + 0.8, p2.y), "n": n})


func _read_events(lv: Node, f: SoundFacts, cfg: Dictionary) -> void:
	crises.clear()
	feast = ""
	curfew = false
	council = {}
	var s := _obj(lv, &"session")
	var life: ValleyLife = lv.get_meta(ValleyLife.META) as ValleyLife if lv.has_meta(ValleyLife.META) else null
	var tl: Object = life.provider("townlife") if life != null else null
	if tl != null:
		crises = (tl.call(&"crises_at", lv, TownLife.VALLEY_SID) as Array).duplicate()
		var rh := tl.call(&"rhythm_at", lv, TownLife.VALLEY_SID) as Dictionary
		feast = String(rh.get("feast", ""))
		curfew = bool(rh.get("curfew", false))
	var sp := _obj(lv, &"_spells")
	sites = (sp.get(&"sites") as Array).duplicate() if sp != null else []
	for st: Variant in sites:
		var watch := _obj(st as Object, &"watch")
		if watch != null and f.town == "home" and not (watch.get(&"fires") as Dictionary).is_empty() and not crises.has("burning"):
			crises.append("burning")
	var gs := _obj(s, &"game_session")
	var co: ValleyCouncil = gs.call(&"get_subsystem", ValleyCouncil.SUB_NAME) as ValleyCouncil if gs != null else null
	if co != null and life != null:
		var hall := life.provider("factions")
		var at: Vector3 = hall.call(&"hall_pos", lv) if hall != null and hall.has_method(&"hall_pos") else Vector3.INF
		if at.is_finite() and co.sits_in_days() == 0:
			council = {"pos": at}
	camp = {}
	var sg := lv.get_node_or_null(^"ValleySiege")
	if sg != null and f.siege:
		var st2: Object = sg.call(&"state")
		camp = {"pos": sg.call(&"camp_pos"), "culture": String(CultureDress.resolve_id(int((st2.get(&"siege") as Dictionary).get("besieger_realm", 0))))}
	battle = {}
	var vb := lv.get_node_or_null(^"ValleyBattle")
	if vb != null and bool(vb.call(&"is_active")):
		var b: Dictionary = vb.get(&"battle")
		var left: Array = b.get("left", b.get("n", [0, 0]))
		battle = {"pos": b.get("center", f.pos), "n": int(left[0]) + int(left[1]), "culture": String(vb.call(&"_culture_for", int(b.get("their_realm", 0))))}


## What a box of a MatterRegion is made of: the name there is most of that `known` has a sound for ("" for none). Looks at a
## few hundred cells at the most.
static func stuff_in(region: MatterRegion, from: Vector3i, to: Vector3i, known: Dictionary) -> String:
	if region == null or region.sim == null:
		return ""
	var a := from.min(to).max(Vector3i.ZERO)
	var b := from.max(to).min(region.size - Vector3i.ONE)
	var step := maxi(1, ceili(pow(float((b.x - a.x + 1) * (b.y - a.y + 1) * (b.z - a.z + 1)) / 300.0, 1.0 / 3.0)))
	var n := {}
	for y in range(a.y, b.y + 1, step):
		for z in range(a.z, b.z + 1, step):
			for x in range(a.x, b.x + 1, step):
				var m: int = region.sim.get_cell(Vector3i(x, y, z))
				if m != 0:
					n[m] = int(n.get(m, 0)) + 1
	var ids := n.keys()
	ids.sort_custom(func(p: int, q: int) -> bool: return int(n[p]) > int(n[q]) or (int(n[p]) == int(n[q]) and p < q))
	for m: int in ids:
		var name := String(region.sim.get_material_name(m))
		for part: String in known:
			if name.contains(part):
				return name
	return ""


## Where the town he is in stands: Belorgard's notice board, or in the open country its own middle.
static func _middle_of(s: Object, sid: int) -> Vector3:
	var vm := _obj(s, &"valley_map")
	if vm != null:
		var h: Dictionary = vm.call(&"hamlet_by_settlement", sid)
		if int(h.get("index", 0)) > 0 and h.get("pos_m") is Vector2:
			return Vector3((h["pos_m"] as Vector2).x, 0.0, (h["pos_m"] as Vector2).y)
	return ValleySiege.TOWN_ANCHOR


## The Chronicle's armies near the town he is in: where they are, by their way from it.
func _read_hosts(lv: Node, f: SoundFacts, cfg: Dictionary) -> void:
	hosts.clear()
	var s := _obj(lv, &"session")
	var ch := _obj(s, &"chronicle")
	if ch == null:
		return
	var reach := float((cfg.get("host", {}) as Dictionary).get("horn_m", 2400.0))
	var here := int(s.get(&"active_settlement_id"))
	var town := {}
	for st: Dictionary in ch.call(&"get_settlements"):
		if int(st.get("id", 0)) == here:
			town = st
	if town.is_empty():
		return
	var enemies: Array = []
	for r: Dictionary in ch.call(&"get_realms"):
		if int(r.get("id", 0)) == int(town.get("owner", 0)):
			enemies = Array(r.get("enemies", PackedInt64Array()))
	for p: Dictionary in ch.call(&"get_parties"):
		if String(p.get("kind", "")) != "army" or bool(p.get("in_bubble", false)):
			continue
		var at := Vector3(float(int(p.get("x", 0)) - int(town.get("x", 0))), 0.0, float(int(p.get("z", 0)) - int(town.get("z", 0)))) / RealmBattle.VOX_PER_M
		at += _middle_of(s, here)
		at.y = f.pos.y
		var d := at.distance_to(f.pos)
		if d <= reach and d > 60.0:                # (a host that lies in the town itself is no host on the road)
			hosts.append({"id": int(p.get("id", 0)), "pos": at, "dist": d, "culture": String(CultureDress.resolve_id(int(p.get("owner", 0)))), "hostile": int(p.get("owner", 0)) in enemies})
