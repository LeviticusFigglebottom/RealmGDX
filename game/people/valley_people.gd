class_name ValleyPeople
extends RefCounted
## Belorgard's people as a PersonStore (WS5: deeds, crime and quests in the valley). The same store, sim passes,
## CrimeWitness, DeedJudge, rumours and watch that the inn uses (people/inn_seed.gd), seeded from
## people/data/valley_cast.json and started on the live Chronicle clock so "the next day" is the valley's next day.
##
## Residents are drawn by ValleyResidents (game/ai); each drawn resident's key is its Person's key here
## (`store.person_by_key`). `observers_*` turn either the drawn agents (the scene) or the schedule table (headless
## tests) into CrimeWitness observer rows.

const E := preload("res://people/people_enums.gd")
const D := preload("res://people/people_data.gd")
const Store := preload("res://people/person_store.gd")
const Sim := preload("res://people/people_sim.gd")

const CAST := "valley_cast.json"
const EYE_M := 1.55
const SEATED_EYE_M := 1.1


## A PersonStore for Belorgard at `start_tick` (a Chronicle tick: 1 tick = 1 minute). Deterministic per seed.
static func build(seed: int, start_tick: int, knob_overrides: Dictionary = {}) -> Object:
	var s: Object = Store.new(seed, knob_overrides)
	var c: Dictionary = HomeCast.cast_doc(themed_cast(D.local(CAST)), seed, true)
	s.set_tick(start_tick)
	var se: Dictionary = c.settlement
	s.settlement_id = s.add_place(E.T_SETTLEMENT, &"settlement", se.name, 0, StringName(se.key))
	s.settlement_info = se.duplicate(true)
	var pk := {}
	for p: Dictionary in c.places:
		var type: int = E.T_BUILDING if str(p.type) == "building" else E.T_SITE
		pk[p.key] = s.add_place(type, StringName(p.role), p.name, s.settlement_id, StringName(p.key))
	s.venue = pk.get("inn", 0)
	var ids := {}
	for p: Dictionary in c.people:
		var spec := p.duplicate(true)
		spec.home = pk.get(p.get("home", "inn"), s.venue)
		spec.location = spec.home if bool(p.get("outlaw", false)) else s.venue
		if bool(p.get("outlaw", false)):
			spec.flags = E.P_ALIVE | E.P_NOTABLE | E.P_PERMANENT | E.P_OUTLAW
		ids[p.key] = s.add_person(spec)
	for r: Array in c.relationships:
		var b := 0
		for bn in r[4]:
			for bit: int in E.BOND_NAMES:
				if StringName(E.BOND_NAMES[bit]) == StringName(bn):
					b |= bit
		s.set_rel(ids[r[0]], ids[r[1]], int(r[2]), int(r[3]), b)
	var ek := {}
	for ev: Dictionary in c.events:
		var actors: Array = []
		for a: Array in ev.get("actors", []):
			actors.append([ids[a[0]], int(a[1])])
		var at := start_tick - int(ev.get("ago", 0))
		var id: int = s.emit_event(StringName(ev.kind), actors, pk.get(ev.get("place", ""), 0),
			int(float(ev.get("magnitude", 1.0)) * 65536.0), StringName(ev.get("subkind", "")), [0, 0], [0, 0], 0,
			E.O_CHRONICLE, 0, at)
		ek[ev.key] = id
		for h: Array in ev.get("holders", []):
			var src := 0
			if h.size() > 4:
				src = ids[h[4]]
			s.add_info(ids[h[0]], id, int(h[1]), int(h[2]), int(h[3]), src, 200, at + 60 * int(h[1]))
	Sim.hourly(s)
	s._flush_events()
	return s


## More people of the town for a store that stands already (data/ai/flagon_house.json): persons and what they are to each other,
## each once. Whoever has died, or whose post an heir has, is in the town's lives and is not made again. Returns how many came.
static func add_house(s: Object, doc: Dictionary) -> int:
	doc = HomeCast.cast_doc(doc, int(s.seed), false)
	var base: Dictionary = (s.lives as Dictionary).get("base", {})
	var fresh: Array = []
	for p: Dictionary in doc.get("people", []):
		if int(s.person_by_key(StringName(String(p["key"])))) != 0 or base.has(String(p["key"])):
			continue
		var spec := p.duplicate(true)
		spec.home = int(s.place_by_key(StringName(String(p.get("home", "inn")))))
		spec.location = s.venue
		s.add_person(spec)
		fresh.append(String(p["key"]))
	for r: Array in doc.get("relationships", []):
		var from := int(s.person_by_key(StringName(String(r[0]))))
		var to := int(s.person_by_key(StringName(String(r[1]))))
		if from == 0 or to == 0 or not (String(r[0]) in fresh or String(r[1]) in fresh):
			continue
		var b := 0
		for bn: String in r[4]:
			for bit: int in E.BOND_NAMES:
				if StringName(E.BOND_NAMES[bit]) == StringName(bn):
					b |= bit
		s.set_rel(from, to, int(r[2]), int(r[3]), b)
	for ev: Dictionary in (doc.get("events", []) if not fresh.is_empty() else []):
		var actors: Array = []
		for a: Array in ev["actors"]:
			actors.append([int(s.person_by_key(StringName(String(a[0])))), int(a[1])])
		if actors.any(func(a: Array) -> bool: return int(a[0]) == 0):
			continue
		var at := int(s.tick) - int(ev["ago"])
		# An old matter of the house is made up among them: the watch of the town does not go out for it. (Told of it by night, all four
		# guards went after Brannoc on the same tick and never came back from it, and no crime of the player's was answered.)
		var id: int = s.emit_event(&"Deed", actors, int(s.place_by_key(StringName(String(ev["place"])))), int(float(ev["magnitude"]) * 65536.0),
			StringName(String(ev["subkind"])), [0, 0], [0, E.DF_SETTLED], E.E_DEED | (E.E_SECRET if bool(ev.get("secret", false)) else E.E_WITNESSED),
			E.O_CHRONICLE, E.deed_kind(StringName(String(ev["deed"]))), at)
		for h: Array in ev["holders"]:
			var who := int(s.person_by_key(StringName(String(h[0]))))
			if who != 0:
				s.add_info(who, id, int(h[1]), int(h[2]), int(h[3]), 0, 200, at)
	return fresh.size()


## The cast as the active theme names it (B5; generic): the theme's `people/names.json` `cast` renames people (name,
## first) and places (name) by key; keys it leaves out, and every theme without the file, keep the cast as it is.
static func themed_cast(cast: Dictionary) -> Dictionary:
	var sub := "people/names.json"
	if not FileAccess.file_exists(DataRoot.path(ThemeData.resolve_rel(sub))):
		return cast
	var ren: Dictionary = ThemeData.table(sub).get("cast", {})
	if ren.is_empty():
		return cast
	var c := cast.duplicate(true)
	var pr: Dictionary = ren.get("people", {})
	for p: Dictionary in c.get("people", []):
		var r: Variant = pr.get(String(p.get("key", "")))
		if r is Dictionary:
			p["name"] = String((r as Dictionary).get("name", p.get("name", "")))
			p["first"] = String((r as Dictionary).get("first", p.get("first", "")))
	var pl: Dictionary = ren.get("places", {})
	for q: Dictionary in c.get("places", []):
		if pl.has(String(q.get("key", ""))):
			q["name"] = String(pl[String(q["key"])])
	return c


## A trader's stall is manned only while they stand at it (first look, round ten): browsing the square, drinking at the
## Flagon or walking home they are not keeping a stall, and nobody keeps one at night.
const MANNED_ACTIVITIES := ["stall_front", "closing_stall"]


## Observer rows from the drawn residents (the scene): {id, key, pos (eye), facing, awake, activity, phase}. Indoor
## and away residents are not there to see anything.
static func observers_from_residents(store: Object, residents: Object) -> Array:
	var out: Array = []
	if residents == null or not is_instance_valid(residents):
		return out
	for a: Object in residents.get(&"agents"):
		var phase := StringName(a.get(&"phase"))
		if phase == &"indoors" or phase == &"away":
			continue
		var id: int = store.person_by_key(StringName(String(a.get(&"key"))))
		if id == 0:
			continue
		var yaw := float(a.get(&"yaw"))
		var seated := bool(a.get(&"seated"))
		out.append({"id": id, "key": String(a.get(&"key")),
			"pos": (a.get(&"pos") as Vector3) + Vector3(0.0, SEATED_EYE_M if seated else EYE_M, 0.0),
			"facing": Vector3(sin(yaw), 0.0, cos(yaw)), "awake": true,
			"activity": String(a.get(&"activity")), "phase": String(phase)})
	return out


## Those a barking dog at `dog` has out of bed: the `most` nearest residents who are at home within `reach` metres of it,
## at the window or the door, looking to where it barks (YardAnimals.barking_near). They see and tell like anybody.
static func observers_woken(store: Object, residents: Object, dog: Vector2, reach: float, most: int) -> Array:
	var rows: Array = []
	if dog == Vector2.INF or residents == null or not is_instance_valid(residents):
		return rows
	for a: Object in residents.get(&"agents"):
		if StringName(a.get(&"phase")) != &"indoors":
			continue
		var p := a.get(&"pos") as Vector3
		var d := Vector2(p.x, p.z).distance_to(dog)
		var id: int = store.person_by_key(StringName(String(a.get(&"key")))) if d <= reach else 0
		if id == 0:
			continue
		var look := Vector3(dog.x - p.x, 0.0, dog.y - p.z)
		rows.append({"id": id, "key": String(a.get(&"key")), "pos": p + Vector3(0.0, EYE_M, 0.0), "facing": look.normalized() if d > 0.05 else Vector3.FORWARD,
			"awake": true, "activity": "woken", "phase": "woken", "d": d})
	rows.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.d < y.d or (x.d == y.d and int(x.id) < int(y.id)))
	return rows.slice(0, most)


## The same from the schedule alone (headless): each resident stands at their activity's anchor and faces its face
## anchor (or their zone's middle). `places` is a BelorgardPlaces set up with no world (flat ground, y = 0).
static func observers_from_schedule(store: Object, table: Object, places: Object, minute: int,
		market_day: bool = false) -> Array:
	var out: Array = []
	var taken: Dictionary = {}          # "zone:anchor" -> how many already stand there (the next takes the next point)
	for p: Dictionary in table.get(&"people"):
		var id: int = store.person_by_key(StringName(String(p["key"])))
		if id == 0:
			continue
		var plan: Dictionary = table.call(&"at_person", p, minute, market_day)
		var zone := String(plan.get("zone", ""))
		var act: Dictionary = (places.get(&"activities") as Dictionary).get(String(plan.get("activity", "")), {})
		if zone == "" or bool(act.get("indoors", false)) or bool(act.get("away", false)):
			continue
		var at2: Vector2 = places.call(&"zone_origin", zone)
		if bool(act.get("patrol", false)):
			var posts: PackedVector2Array = places.call(&"loop_posts", String(plan.get("loop", p.get("patrol_loop", "A"))))
			if not posts.is_empty():
				at2 = posts[0]
		var idx := 0
		if act.has("anchor"):
			var tk := "%s:%s" % [zone, String(act["anchor"])]
			idx = int(taken.get(tk, 0))
			taken[tk] = idx + 1
			if not bool(act.get("patrol", false)):
				at2 = places.call(&"anchor", zone, String(act["anchor"]), idx)
		var look2: Vector2 = places.call(&"zone_origin", zone)
		if act.has("face"):
			look2 = places.call(&"anchor", zone, String(act["face"]), idx)
		var fdir := Vector3(look2.x - at2.x, 0.0, look2.y - at2.y)
		var seated := bool(act.get("seated", false))
		out.append({"id": id, "key": String(p["key"]), "pos": Vector3(at2.x, SEATED_EYE_M if seated else EYE_M, at2.y),
			"facing": fdir.normalized() if fdir.length() > 0.05 else Vector3.FORWARD, "awake": true,
			"activity": String(plan.get("activity", "")), "phase": "at"})
	return out


## True when an observer row stands at their stall, keeping it.
static func is_manning(o: Dictionary) -> bool:
	return String(o.get("activity", "")) in MANNED_ACTIVITIES and String(o.get("phase", "at")) == "at"


## The Person working a market stall nearest to `at` (a stall theft's victim is its keeper), from observer rows built
## by either `observers_*`; 0 when nobody keeps a stall within `reach` metres. A row that says what its person is doing
## counts only when they stand at their stall (MANNED_ACTIVITIES, phase "at"); hand-made rows without it still count.
static func stall_keeper_near(store: Object, observers: Array, at: Vector3, reach: float = 8.0) -> int:
	var best := 0
	var best_d := reach
	for o: Dictionary in observers:
		var id := int(o.id)
		var ex: Dictionary = store.extra.get(id, {})
		if o.has("activity"):
			# Audit 1 item 5 (cloud W): whoever stands behind the counter keeps it (Harl the carter keeps his stall
			# when he is not on the road; the baker hers at noon), whatever the Chronicle calls their trade.
			if not is_manning(o):
				continue
		elif not (String(ex.get("job", "")) in ["merchant", "weaver", "broker", "caravaner"]):
			continue
		var p: Vector3 = o.pos
		var d := Vector2(p.x - at.x, p.z - at.z).length()
		if d < best_d or (is_equal_approx(d, best_d) and id < best):
			best_d = d
			best = id
	return best
