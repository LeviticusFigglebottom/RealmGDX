class_name InnSeed
extends RefCounted
## Builds the M2 hand-seeded world (people/data/inn_cast.json) into a PersonStore: the settlement and its places,
## nine inn regulars (traits, quirks, roles, jobs, seats), their relationship edges, a few past Events with who
## knows them (Info rows with hops / confidence / distortion / source) and one boiling Situation.
## Returns the store at the start tick (18:00 on day 120) with schedules already chosen for the evening.

const E := preload("res://people/people_enums.gd")
const D := preload("res://people/people_data.gd")
const Store := preload("res://people/person_store.gd")


static func build(seed: int = 0x5EED, knob_overrides: Dictionary = {}, cast_path: String = "inn_cast.json") -> Object:
	var zzt := Time.get_ticks_usec()
	var s: Object = Store.new(seed, knob_overrides)
	zzt = LoadTrace.zz(zzt, "inn_seed.gd build:15")
	var c: Dictionary = D.local(cast_path)
	zzt = LoadTrace.zz(zzt, "inn_seed.gd build:16")
	var st: Dictionary = c.start
	zzt = LoadTrace.zz(zzt, "inn_seed.gd build:17")
	var start_tick := int(st.day) * 1440 + int(st.hour) * 60 + int(st.get("minute", 0))
	zzt = LoadTrace.zz(zzt, "inn_seed.gd build:18")
	s.set_tick(start_tick)
	zzt = LoadTrace.zz(zzt, "inn_seed.gd build:19")
	var se: Dictionary = c.settlement
	zzt = LoadTrace.zz(zzt, "inn_seed.gd build:20")
	s.settlement_id = s.add_place(E.T_SETTLEMENT, &"settlement", se.name, 0, StringName(se.key))
	zzt = LoadTrace.zz(zzt, "inn_seed.gd build:21")
	s.settlement_info = se.duplicate(true)
	zzt = LoadTrace.zz(zzt, "inn_seed.gd build:22")
	var pk := {}
	zzt = LoadTrace.zz(zzt, "inn_seed.gd build:23")
	for p: Dictionary in c.places:
		var type: int = E.T_BUILDING if p.type == "building" else E.T_SITE
		pk[p.key] = s.add_place(type, StringName(p.role), p.name, s.settlement_id, StringName(p.key))
	zzt = LoadTrace.zz(zzt, "inn_seed.gd build:26")
	s.venue = pk.get("inn", 0)
	zzt = LoadTrace.zz(zzt, "inn_seed.gd build:27")
	var ids := {}
	zzt = LoadTrace.zz(zzt, "inn_seed.gd build:28")
	for p: Dictionary in c.people:
		var spec := p.duplicate(true)
		spec.home = pk.get(p.get("home", "inn"), s.venue)
		spec.location = s.venue
		ids[p.key] = s.add_person(spec)
	zzt = LoadTrace.zz(zzt, "inn_seed.gd build:33")
	for r: Array in c.relationships:
		var b := 0
		for bn in r[4]:
			for bit: int in E.BOND_NAMES:
				if E.BOND_NAMES[bit] == StringName(bn):
					b |= bit
		s.set_rel(ids[r[0]], ids[r[1]], int(r[2]), int(r[3]), b)
	zzt = LoadTrace.zz(zzt, "inn_seed.gd build:40")
	var ek := {}
	zzt = LoadTrace.zz(zzt, "inn_seed.gd build:41")
	for ev: Dictionary in c.events:
		var actors: Array = []
		for a: Array in ev.get("actors", []):
			actors.append([ids[a[0]], int(a[1])])
		var causes: Array = [0, 0]
		var cl: Array = ev.get("causes", [])
		if cl.size() > 0:
			causes[0] = ek.get(cl[0], 0)
		var kind := StringName(ev.kind)
		var dk := 0
		var flags := 0
		if kind == &"Deed":
			dk = E.deed_kind(StringName(ev.deed))
			flags |= E.E_DEED | (E.E_SECRET if ev.get("secret", false) else E.E_WITNESSED)
		var at := start_tick - int(ev.get("ago", 0))
		var id: int = s.emit_event(kind, actors, pk.get(ev.get("place", ""), 0), int(float(ev.get("magnitude", 1.0)) * 65536.0),
			StringName(ev.get("subkind", "")), causes, [0, 0], flags, E.O_CHRONICLE, dk, at)
		if ev.has("victim_name"):
			s.names[id] = {"name": ev.victim_name, "first": ev.victim_name}
		ek[ev.key] = id
		for h: Array in ev.get("holders", []):
			var src := 0
			if h.size() > 4:
				src = ids[h[4]]
			s.add_info(ids[h[0]], id, int(h[1]), int(h[2]), int(h[3]), src, 200, at + 60 * int(h[1]))
	zzt = LoadTrace.zz(zzt, "inn_seed.gd build:66")
	for si: Dictionary in c.get("situations", []):
		var w: Array = []
		for k in si.wanting:
			w.append(ids[k])
		var sb: Array = []
		for k in si.subjects:
			sb.append(ids[k])
		var cz: Array = [ek.get(si.causes[0], 0) if (si.causes as Array).size() > 0 else 0, 0]
		s.open_situation(StringName(si.kind), w, sb, pk.get(si.place, 0), int(float(si.urgency) * 65536.0),
			start_tick + int(si.due_in), int(float(si.stakes) * 65536.0), cz, &"", int(si.get("ladder", 0)))
	zzt = LoadTrace.zz(zzt, "inn_seed.gd build:76")
	s.persons.keys()   # (keep ids stable)
	# Choose the first evening activities (the 18:00 pass) without advancing time.
	zzt = LoadTrace.zz(zzt, "inn_seed.gd build:78")
	var Sim := preload("res://people/people_sim.gd")
	zzt = LoadTrace.zz(zzt, "inn_seed.gd build:79")
	Sim.hourly(s)
	zzt = LoadTrace.zz(zzt, "inn_seed.gd build:80")
	s._flush_events()
	zzt = LoadTrace.zz(zzt, "inn_seed.gd build:81")
	return s
