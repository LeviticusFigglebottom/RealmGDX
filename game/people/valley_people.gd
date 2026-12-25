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
	var zzt := Time.get_ticks_usec()
	var s: Object = Store.new(seed, knob_overrides)
	zzt = LoadTrace.zz(zzt, "valley_people.gd build:24")
	var c: Dictionary = themed_cast(D.local(CAST))
	zzt = LoadTrace.zz(zzt, "valley_people.gd build:25")
	s.set_tick(start_tick)
	zzt = LoadTrace.zz(zzt, "valley_people.gd build:26")
	var se: Dictionary = c.settlement
	zzt = LoadTrace.zz(zzt, "valley_people.gd build:27")
	s.settlement_id = s.add_place(E.T_SETTLEMENT, &"settlement", se.name, 0, StringName(se.key))
	zzt = LoadTrace.zz(zzt, "valley_people.gd build:28")
	s.settlement_info = se.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_people.gd build:29")
	var pk := {}
	zzt = LoadTrace.zz(zzt, "valley_people.gd build:30")
	for p: Dictionary in c.places:
		var type: int = E.T_BUILDING if str(p.type) == "building" else E.T_SITE
		pk[p.key] = s.add_place(type, StringName(p.role), p.name, s.settlement_id, StringName(p.key))
	zzt = LoadTrace.zz(zzt, "valley_people.gd build:33")
	s.venue = pk.get("inn", 0)
	zzt = LoadTrace.zz(zzt, "valley_people.gd build:34")
	var ids := {}
	zzt = LoadTrace.zz(zzt, "valley_people.gd build:35")
	for p: Dictionary in c.people:
		var spec := p.duplicate(true)
		spec.home = pk.get(p.get("home", "inn"), s.venue)
		spec.location = spec.home if bool(p.get("outlaw", false)) else s.venue
		if bool(p.get("outlaw", false)):
			spec.flags = E.P_ALIVE | E.P_NOTABLE | E.P_PERMANENT | E.P_OUTLAW
		ids[p.key] = s.add_person(spec)
	zzt = LoadTrace.zz(zzt, "valley_people.gd build:42")
	for r: Array in c.relationships:
		var b := 0
		for bn in r[4]:
			for bit: int in E.BOND_NAMES:
				if StringName(E.BOND_NAMES[bit]) == StringName(bn):
					b |= bit
		s.set_rel(ids[r[0]], ids[r[1]], int(r[2]), int(r[3]), b)
	zzt = LoadTrace.zz(zzt, "valley_people.gd build:49")
	var ek := {}
	zzt = LoadTrace.zz(zzt, "valley_people.gd build:50")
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
	zzt = LoadTrace.zz(zzt, "valley_people.gd build:64")
	Sim.hourly(s)
	zzt = LoadTrace.zz(zzt, "valley_people.gd build:65")
	s._flush_events()
	zzt = LoadTrace.zz(zzt, "valley_people.gd build:66")
	return s


## The cast as the active theme names it (B5; generic): the theme's `people/names.json` `cast` renames people (name,
## first) and places (name) by key; keys it leaves out, and every theme without the file, keep the cast as it is.
static func themed_cast(cast: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sub := "people/names.json"
	zzt = LoadTrace.zz(zzt, "valley_people.gd themed_cast:73")
	if not FileAccess.file_exists(DataRoot.path(ThemeData.resolve_rel(sub))):
		return cast
	zzt = LoadTrace.zz(zzt, "valley_people.gd themed_cast:75")
	var ren: Dictionary = ThemeData.table(sub).get("cast", {})
	zzt = LoadTrace.zz(zzt, "valley_people.gd themed_cast:76")
	if ren.is_empty():
		return cast
	zzt = LoadTrace.zz(zzt, "valley_people.gd themed_cast:78")
	var c := cast.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_people.gd themed_cast:79")
	var pr: Dictionary = ren.get("people", {})
	zzt = LoadTrace.zz(zzt, "valley_people.gd themed_cast:80")
	for p: Dictionary in c.get("people", []):
		var r: Variant = pr.get(String(p.get("key", "")))
		if r is Dictionary:
			p["name"] = String((r as Dictionary).get("name", p.get("name", "")))
			p["first"] = String((r as Dictionary).get("first", p.get("first", "")))
	zzt = LoadTrace.zz(zzt, "valley_people.gd themed_cast:85")
	var pl: Dictionary = ren.get("places", {})
	zzt = LoadTrace.zz(zzt, "valley_people.gd themed_cast:86")
	for q: Dictionary in c.get("places", []):
		if pl.has(String(q.get("key", ""))):
			q["name"] = String(pl[String(q["key"])])
	zzt = LoadTrace.zz(zzt, "valley_people.gd themed_cast:89")
	return c


## A trader's stall is manned only while they stand at it (first look, round ten): browsing the square, drinking at the
## Flagon or walking home they are not keeping a stall, and nobody keeps one at night.
const MANNED_ACTIVITIES := ["stall_front", "closing_stall"]


## Observer rows from the drawn residents (the scene): {id, key, pos (eye), facing, awake, activity, phase}. Indoor
## and away residents are not there to see anything.
static func observers_from_residents(store: Object, residents: Object) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_people.gd observers_from_residents:101")
	if residents == null or not is_instance_valid(residents):
		return out
	zzt = LoadTrace.zz(zzt, "valley_people.gd observers_from_residents:103")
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
	zzt = LoadTrace.zz(zzt, "valley_people.gd observers_from_residents:116")
	return out


## The same from the schedule alone (headless): each resident stands at their activity's anchor and faces its face
## anchor (or their zone's middle). `places` is a BelorgardPlaces set up with no world (flat ground, y = 0).
static func observers_from_schedule(store: Object, table: Object, places: Object, minute: int,
		market_day: bool = false) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_people.gd observers_from_schedule:124")
	var taken: Dictionary = {}          # "zone:anchor" -> how many already stand there (the next takes the next point)
	zzt = LoadTrace.zz(zzt, "valley_people.gd observers_from_schedule:125")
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
	zzt = LoadTrace.zz(zzt, "valley_people.gd observers_from_schedule:154")
	return out


## True when an observer row stands at their stall, keeping it.
static func is_manning(o: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return String(o.get("activity", "")) in MANNED_ACTIVITIES and String(o.get("phase", "at")) == "at"


## The Person working a market stall nearest to `at` (a stall theft's victim is its keeper), from observer rows built
## by either `observers_*`; 0 when nobody keeps a stall within `reach` metres. A row that says what its person is doing
## counts only when they stand at their stall (MANNED_ACTIVITIES, phase "at"); hand-made rows without it still count.
static func stall_keeper_near(store: Object, observers: Array, at: Vector3, reach: float = 8.0) -> int:
	var zzt := Time.get_ticks_usec()
	var best := 0
	zzt = LoadTrace.zz(zzt, "valley_people.gd stall_keeper_near:167")
	var best_d := reach
	zzt = LoadTrace.zz(zzt, "valley_people.gd stall_keeper_near:168")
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
	zzt = LoadTrace.zz(zzt, "valley_people.gd stall_keeper_near:183")
	return best
