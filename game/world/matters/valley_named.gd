class_name ValleyNamed
extends RefCounted
## Cloud MQ (SPEC_LEDGER A74): the day after a deed of his, somebody of the town he did not ask names it as he goes by. True: the
## deed is in the people's store with him as its doer and not secret, and the speaker has heard of it (or hears it now, the
## way talk goes round). Once a deed, two a day, never in the first hour's quiet with nothing done. ValleyLife provider
## "named"; what has been named is saved with TownMatters. For lv.local_slot; MULTIPLAYER_READY by slot.

const POLL_S := 0.7
const HEAR_M := 8.0
const PER_DAY := 2
const GAP_S := 40.0
const FRESH_DAYS := 3

static var planted_silent := false          # tests: the town as it was

var _t := 0.0
var _gap := 0.0
var _day := -1
var _today := 0
var log: Array[Dictionary] = []             # {day, event, speaker, line}


## His deeds of an earlier day that nobody has named yet, the newest first: [{event, kind, sub}].
static func open_deeds(s: ValleySession, slot: int) -> Array[Dictionary]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Dictionary] = open_deeds_q109(s, slot)
	ValleyLife.QE("valley_named.open_deeds", _qt)
	return _qr


static func open_deeds_q109(s: ValleySession, slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var st: Object = s.deeds.store if s != null and s.deeds != null else null
	var pid := s.deeds.person_of(slot) if st != null else 0
	if pid == 0:
		return out
	var done: Array = TownMatters.of(s).named.get(str(slot), [])
	var lines: Dictionary = TownMatters.data().get("named", {})
	var today := int(st.get(&"tick")) / StoryEngine.TICKS_PER_DAY
	for id: int in st.call(&"events_since", 0, {"kind": "Deed"}, 4096):
		var ev: Dictionary = st.call(&"event", id)
		var d := int(ev["tick"]) / StoryEngine.TICKS_PER_DAY
		if id in done or d >= today or d < today - FRESH_DAYS or (int(ev["flags"]) & PeopleEnums.E_SECRET) != 0 or (ev["actors"] as Array).is_empty() or int(ev["actors"][0][0]) != pid:
			continue
		var kind := String(PeopleEnums.DEED_KINDS[int(ev["deed_kind"])])
		if lines.has(kind):
			out.push_front({"event": id, "kind": kind, "sub": String(st.call(&"token", int(ev["subkind"])))})
	return out


## What `npc` would say of deed `d`; it fits a caption under their first name.
static func line_for(s: ValleySession, d: Dictionary, npc: int, max_chars := 48) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = line_for_q109(s, d, npc, max_chars)
	ValleyLife.QE("valley_named.line_for", _qt)
	return _qr


static func line_for_q109(s: ValleySession, d: Dictionary, npc: int, max_chars := 48) -> String:
	var lines: Dictionary = TownMatters.data().get("named", {})
	var pool: Array = lines.get("%s:%s" % [d["kind"], d["sub"]], lines.get(String(d["kind"]), []))
	var first := String(s.deeds.store.first_name(npc))
	var fits: Array = pool.filter(func(l: String) -> bool: return ("%s: %s" % [first, l]).length() <= max_chars)
	return String(fits[posmod(int(d["event"]) + npc, fits.size())]) if not fits.is_empty() else ""


func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q109(lv, dt)
	ValleyLife.QE("valley_named.on_valley_tick", _qt)


func on_valley_tick_q109(lv: Node, dt: float) -> void:
	_t -= dt
	_gap = maxf(0.0, _gap - minf(dt, 0.25))
	if _t > 0.0 or planted_silent:
		return
	_t = POLL_S
	var s := lv.get(&"session") as ValleySession
	var ai := lv.get(&"ai_director") as AiDirector
	var body := lv.get(&"player_actor") as Node3D
	if s == null or s.deeds == null or s.deeds.store == null or ai == null or ai.residents == null or body == null or bool(lv.get(&"_in_dungeon")) or _gap > 0.0:
		return
	var slot := int(lv.get(&"local_slot"))
	var day := int(s.deeds.store.tick) / StoryEngine.TICKS_PER_DAY
	if day != _day:
		_day = day
		_today = 0
	if _today >= PER_DAY:
		return
	var deeds := open_deeds(s, slot)
	if deeds.is_empty():
		return
	for a: ValleyResidents.Agent in ai.residents.agents:
		if (a.phase != ValleyResidents.PH_AT and a.phase != ValleyResidents.PH_WALK) or a.age == "child" or ai.residents.external_hold.has(a.eid) or a.pos.distance_to(body.global_position) > HEAR_M:
			continue
		var npc := s.deeds.person_by_key(a.key)
		if npc == 0:
			continue
		var d: Dictionary = deeds[0]
		for x: Dictionary in deeds:                       # what this one has heard of, before what goes round
			if not (s.deeds.store.info_row(npc, int(x["event"])) as Dictionary).is_empty():
				d = x
				break
		var line := line_for(s, d, npc)
		if line == "" or not ai.residents.gate.say(String(s.deeds.store.first_name(npc)), line, {"exchange": true, "speaker_pos": a.pos, "listener_pos": body.global_position,
				"head_node": a.rig if (a.drawn and a.rig != null) else null, "head_height": a.rig.height if a.rig != null else 1.7}):
			continue
		s.deeds.store.add_info(npc, int(d["event"]), 2, 160, 0, 0, 120)
		var t := TownMatters.of(s)
		t.named[str(slot)] = (t.named.get(str(slot), []) as Array) + [int(d["event"])]
		_today += 1
		_gap = GAP_S
		log.append({"day": day, "event": int(d["event"]), "speaker": a.key, "line": line})
		return
