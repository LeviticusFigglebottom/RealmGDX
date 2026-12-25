class_name QuestWorldFacts
extends RefCounted
## A read-only snapshot of the world, in the vocabulary of data/quests/predicates.json, for QuestPredicate,
## QuestSlotFiller and QuestApproachCredit (docs/quests/DYNAMIC_QUESTS.md).
##
## Facts are keyed by (field, target, arg). A fact the snapshot does not hold is `null`, which the predicate
## engine treats as unknown, never as false. Three more tables sit beside the facts:
## - people: person rows for slot filling and template preconditions (id, role, residence, traits by name,
##   quirks, flags, bonds, notable).
## - events: Chronicle events with kind, tag, roles, causes and the player flag (event.exists and approach credit).
## - symbols: named values a data row refers to (goal, expected, owner_of_record, settlement.faith, ...).
##
## `from_chronicle` fills a snapshot from the Chronicle GDExtension (duck-typed, read-only getters only), so a
## quest can be checked on the live session. Tests build snapshots by hand.

const _E = preload("res://people/people_enums.gd")   # contract kind lists (append-only), read only

## SIM_CONTRACT §7.1 trait order, as the Chronicle returns `traits` (same order as NotablesV2Sim.TRAIT_NAMES).
const TRAIT_ORDER: Array[String] = ["bold", "kind", "honest", "greedy", "pious", "ambitious", "loyal", "hot"]
## Chronicle demand is per 30 days (chronicle/src/situations.cpp: stock * 30 >= demand * 8 is "8 days").
const DEMAND_DAYS := 30.0

var tick := 0
var _facts: Dictionary = {}       # "field|target|arg" -> value
var _symbols: Dictionary = {}     # "name|target|arg" or "name" -> value
var people: Dictionary = {}       # person id -> row
var _events: Array[Dictionary] = []
var _events_by_id: Dictionary = {}


static func key(field: String, target: Variant, arg: Variant) -> String:
	var zzt := Time.get_ticks_usec()
	return "%s|%s|%s" % [field, _norm(target), _norm(arg)]


static func _norm(v: Variant) -> String:
	var zzt := Time.get_ticks_usec()
	if typeof(v) == TYPE_NIL or (typeof(v) == TYPE_OBJECT and not is_instance_valid(v)):
		return ""
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd _norm:38")
	if v is float and float(v) == floorf(float(v)):
		return str(int(v))
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd _norm:40")
	return str(v)


func set_fact(field: String, target: Variant, arg: Variant, value: Variant) -> void:
	var zzt := Time.get_ticks_usec()
	_facts[key(field, target, arg)] = value


func get_fact(field: String, target: Variant, arg: Variant) -> Variant:
	var zzt := Time.get_ticks_usec()
	return _facts.get(key(field, target, arg), null)


func has_fact(field: String, target: Variant, arg: Variant) -> bool:
	var zzt := Time.get_ticks_usec()
	return _facts.has(key(field, target, arg))


func fact_count() -> int:
	var zzt := Time.get_ticks_usec()
	return _facts.size()


## A symbol can be general ("harvest_month") or tied to a row's target and arg ("goal" for party 7).
func set_symbol(name: String, value: Variant, target: Variant = null, arg: Variant = null) -> void:
	var zzt := Time.get_ticks_usec()
	if target == null and arg == null:
		_symbols[name] = value
	else:
		_symbols["%s|%s|%s" % [name, _norm(target), _norm(arg)]] = value


func resolve_symbol(name: String, target: Variant = null, arg: Variant = null) -> Variant:
	var zzt := Time.get_ticks_usec()
	var k := "%s|%s|%s" % [name, _norm(target), _norm(arg)]
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd resolve_symbol:69")
	if _symbols.has(k):
		return _symbols[k]
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd resolve_symbol:71")
	var k2 := "%s|%s|" % [name, _norm(target)]
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd resolve_symbol:72")
	if _symbols.has(k2):
		return _symbols[k2]
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd resolve_symbol:74")
	return _symbols.get(name, null)


## person row: {id:int, role:String, residence:int, traits:{name:int}, quirks:Array, flags:Array,
## bonds:Array[{kind, to}], notable:bool, alive:bool, age:int}
func add_person(row: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var id := int(row.get("id", 0))
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd add_person:81")
	if id <= 0:
		return
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd add_person:83")
	var r := row.duplicate(true)
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd add_person:84")
	r["id"] = id
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd add_person:85")
	if not r.has("alive"):
		r["alive"] = true
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd add_person:87")
	people[id] = r
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd add_person:88")
	set_fact("person.alive", id, null, bool(r["alive"]))
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd add_person:89")
	if r.has("residence"):
		set_fact("person.at", id, null, int(r["residence"]))
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd add_person:91")
	for flag in r.get("flags", []):
		set_fact("person.flag", id, String(flag), true)


func get_person(id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return people.get(id, {})


## Ascending person ids (QUESTS.md slot filling gathers candidates in ascending EntityId order).
func person_ids() -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var ids: Array[int] = []
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd person_ids:102")
	for k in people.keys():
		ids.append(int(k))
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd person_ids:104")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd person_ids:105")
	return ids


## event: {id:int, tick:int, kind:String (event kind, or "Deed"), tag:String (deed kind name), subkind:String,
## roles:{role: id}, causes:Array[int], player_involved:bool, actor:int, deed:bool}
func add_event(ev: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var e := ev.duplicate(true)
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd add_event:112")
	e["id"] = int(e.get("id", 0))
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd add_event:113")
	_events.append(e)
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd add_event:114")
	_events_by_id[int(e["id"])] = e


func get_event(id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _events_by_id.get(id, {})


func event_count() -> int:
	var zzt := Time.get_ticks_usec()
	return _events.size()


## Counts events matching an event.exists query {kind, tag, roles} at or after `since_tick`.
## `since_tick` defaults to the query's own "since" (the quest's open tick), else 0.
func count_events(query: Variant, since_tick: int = -1) -> Variant:
	var zzt := Time.get_ticks_usec()
	if not (query is Dictionary):
		return null
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd count_events:130")
	var q: Dictionary = query
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd count_events:131")
	var since := since_tick if since_tick >= 0 else int(q.get("since", 0))
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd count_events:132")
	var kind := String(q.get("kind", ""))
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd count_events:133")
	var tag := String(q.get("tag", ""))
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd count_events:134")
	var roles: Dictionary = q.get("roles", {})
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd count_events:135")
	for rv in roles.values():
		if rv is String and String(rv).begins_with("$"):
			return null  # unbound slot: cannot be answered
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd count_events:138")
	var n := 0
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd count_events:139")
	for e: Dictionary in _events:
		if int(e.get("tick", 0)) < since:
			continue
		var names := [String(e.get("kind", "")), String(e.get("tag", "")), String(e.get("subkind", ""))]
		if not kind.is_empty() and not (kind in names):
			continue
		if not tag.is_empty() and not (tag in names.slice(1)):
			continue
		var ok := true
		var eroles: Dictionary = e.get("roles", {})
		for rk in roles.keys():
			if str(eroles.get(rk, "")) != str(roles[rk]):
				ok = false
				break
		if ok:
			n += 1
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd count_events:155")
	return n


func duplicate_snapshot() -> QuestWorldFacts:
	var zzt := Time.get_ticks_usec()
	var out := QuestWorldFacts.new()
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd duplicate_snapshot:160")
	out.tick = tick
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd duplicate_snapshot:161")
	out._facts = _facts.duplicate(true)
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd duplicate_snapshot:162")
	out._symbols = _symbols.duplicate(true)
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd duplicate_snapshot:163")
	out.people = people.duplicate(true)
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd duplicate_snapshot:164")
	for e: Dictionary in _events:
		out.add_event(e)
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd duplicate_snapshot:166")
	return out


## Traits from a Chronicle `traits` array (SIM_CONTRACT §7.1 order) to {name: value}.
static func traits_by_name(raw: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd traits_by_name:172")
	if raw is Dictionary:
		for k in raw.keys():
			out[String(k)] = int(raw[k])
		return out
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd traits_by_name:176")
	if raw is Array or raw is PackedInt32Array or raw is PackedInt64Array:
		for i in mini(raw.size(), TRAIT_ORDER.size()):
			out[TRAIT_ORDER[i]] = int(raw[i])
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd traits_by_name:179")
	return out


# ------------------------------------------------------------------------------------------------
# Chronicle adapter
# ------------------------------------------------------------------------------------------------

## Builds a snapshot from the Chronicle GDExtension using its read-only getters only:
## get_tick, get_settlements, prices, get_notables, get_parties, get_all_situations, events_since.
## Duck-typed so a test fake works. Fields the Chronicle does not expose yet stay unknown
## (see DYNAMIC_QUESTS.md "What the live snapshot covers").
static func from_chronicle(chronicle: Object, options: Dictionary = {}) -> QuestWorldFacts:
	var zzt := Time.get_ticks_usec()
	var f := QuestWorldFacts.new()
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd from_chronicle:192")
	if chronicle == null:
		return f
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd from_chronicle:194")
	if chronicle.has_method("get_tick"):
		f.tick = int(chronicle.get_tick())

	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd from_chronicle:197")
	var good_tags: Array = []       # good index -> Array[String] tags, from the first price board read
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd from_chronicle:198")
	if chronicle.has_method("get_settlements"):
		for s in chronicle.get_settlements():
			if not (s is Dictionary):
				continue
			var sid := int(s.get("id", 0))
			if sid <= 0:
				continue
			if s.has("unrest"):
				f.set_fact("settlement.unrest", sid, null, float(s["unrest"]))
			if s.has("famine"):
				f.set_symbol("famine", bool(s["famine"]), sid)
			if chronicle.has_method("prices"):
				var pb: Variant = chronicle.prices(sid)
				_add_price_facts(f, sid, pb)
				if good_tags.is_empty() and pb is Dictionary:
					for g in (pb as Dictionary).get("goods", []):
						var tl: Array[String] = []
						if g is Dictionary:
							for t in g.get("tags", []):
								tl.append(String(t))
						good_tags.append(tl)

	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd from_chronicle:220")
	if chronicle.has_method("get_notables"):
		for n in chronicle.get_notables(0):
			if not (n is Dictionary):
				continue
			f.add_person({
				"id": int(n.get("id", 0)),
				"role": String(n.get("role", "")),
				"residence": int(n.get("residence", 0)),
				"traits": traits_by_name(n.get("traits", [])),
				"age": int(n.get("age", 0)),
				"notable": true,
				"alive": true,
				"spouse": int(n.get("spouse", 0)),
			})

	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd from_chronicle:235")
	if chronicle.has_method("get_parties"):
		for p in chronicle.get_parties():
			if not (p is Dictionary):
				continue
			var pid := int(p.get("id", 0))
			if pid <= 0:
				continue
			# The Chronicle lists live parties only. Where a party is (party.at) is not exposed as a place yet,
			# so it stays unknown; the party's goal is a symbol for "party.at at goal".
			f.set_fact("party.alive", pid, null, true)
			if int(p.get("goal", 0)) > 0:
				f.set_symbol("goal", int(p["goal"]), pid)
			var cargo: Variant = p.get("cargo", [])
			if (cargo is Array or cargo is PackedFloat32Array) and not good_tags.is_empty():
				var per_tag := {}
				for gi in mini(cargo.size(), good_tags.size()):
					for t in good_tags[gi]:
						per_tag[t] = float(per_tag.get(t, 0.0)) + float(cargo[gi])
				for t in per_tag.keys():
					f.set_fact("party.cargo", pid, String(t), float(per_tag[t]))

	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd from_chronicle:256")
	if chronicle.has_method("get_all_situations"):
		for st in chronicle.get_all_situations(0):
			if st is Dictionary:
				f.set_fact("situation.state", int(st.get("id", 0)), null, String(st.get("state_token", "")))

	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd from_chronicle:261")
	var since := int(options.get("events_since_index", -1))
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd from_chronicle:262")
	if since >= 0 and chronicle.has_method("events_since"):
		var raw: Variant = chronicle.events_since(since, 0, false)
		var evs: Variant = raw.get("events", []) if raw is Dictionary else raw
		if evs is Array:
			for e in evs:
				if e is Dictionary:
					f.add_event(chronicle_event_row(e))
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd from_chronicle:269")
	return f


## Chronicle why_events / events_since row -> the event row this module uses. The Chronicle exposes the
## player flag and the deed kind; it does not expose actor ids yet (DYNAMIC_QUESTS.md, requests).
static func chronicle_event_row(e: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var causes: Array[int] = []
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd chronicle_event_row:276")
	for c in e.get("causes", []):
		if int(c) > 0:
			causes.append(int(c))
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd chronicle_event_row:279")
	var kind_tok := String(e.get("kind_token", ""))
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd chronicle_event_row:280")
	var dk := int(e.get("deed_kind", 0))
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd chronicle_event_row:281")
	var is_deed := dk > 0 or kind_tok.to_lower() == "deed"
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd chronicle_event_row:282")
	return {
		"id": int(e.get("id", 0)),
		"tick": int(e.get("tick", 0)),
		"kind": "Deed" if is_deed else kind_tok,
		"tag": deed_name(dk) if is_deed else "",
		"deed": is_deed,
		"roles": e.get("roles", {}),
		"causes": causes,
		"player_involved": bool(e.get("player_involved", false)),
		"actor": int(e.get("actor", 0)),
		"place": int(e.get("place", 0)),
	}


## PersonStore event (game/people/person_store.gd emit_event: kind/deed_kind as contract indices,
## actors [[id, role]], causes [a, b], flags) -> the event row this module uses. `player_ids` marks
## the players' and companions' person ids, so credit works even without the E_PLAYER_INVOLVED flag.
static func person_store_event_row(ev: Dictionary, player_ids: Array = []) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var kind_i := int(ev.get("kind", 0))
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd person_store_event_row:301")
	var kind := String(_E.EVENT_KINDS[kind_i]) if kind_i >= 0 and kind_i < _E.EVENT_KINDS.size() else ""
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd person_store_event_row:302")
	var dk := int(ev.get("deed_kind", 0))
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd person_store_event_row:303")
	var roles := {}
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd person_store_event_row:304")
	var actor := 0
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd person_store_event_row:305")
	const ROLE_NAMES := ["agent", "victim", "target", "beneficiary", "witness", "instrument"]
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd person_store_event_row:306")
	for a in ev.get("actors", []):
		var pid := int(a[0])
		var role := int(a[1])
		var rname: String = ROLE_NAMES[role] if role >= 0 and role < ROLE_NAMES.size() else str(role)
		if not roles.has(rname):
			roles[rname] = pid
		if role == _E.R_AGENT and actor == 0:
			actor = pid
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd person_store_event_row:314")
	var causes: Array[int] = []
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd person_store_event_row:315")
	for c in ev.get("causes", []):
		if int(c) > 0:
			causes.append(int(c))
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd person_store_event_row:318")
	var flags := int(ev.get("flags", 0))
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd person_store_event_row:319")
	return {
		"id": int(ev.get("id", 0)),
		"tick": int(ev.get("tick", 0)),
		"kind": kind,
		"tag": deed_name(dk) if kind == "Deed" else "",
		"deed": kind == "Deed",
		"roles": roles,
		"causes": causes,
		"player_involved": (flags & _E.E_PLAYER_INVOLVED) != 0 or (actor != 0 and actor in player_ids),
		"actor": actor,
		"place": int(ev.get("place", 0)),
	}


static func deed_name(deed_kind: int) -> String:
	var zzt := Time.get_ticks_usec()
	if deed_kind > 0 and deed_kind < _E.DEED_KINDS.size():
		return String(_E.DEED_KINDS[deed_kind])
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd deed_name:336")
	return ""


## settlement.stock[tag] in days of need = sum(stock) * 30 / sum(demand) over goods with that tag;
## settlement.price_ratio[tag] = mean index_ratio over those goods.
static func _add_price_facts(f: QuestWorldFacts, sid: int, pb: Variant) -> void:
	var zzt := Time.get_ticks_usec()
	if not (pb is Dictionary):
		return
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd _add_price_facts:344")
	var by_tag := {}
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd _add_price_facts:345")
	for g in (pb as Dictionary).get("goods", []):
		if not (g is Dictionary):
			continue
		for t in g.get("tags", []):
			var tag := String(t)
			if not by_tag.has(tag):
				by_tag[tag] = {"stock": 0.0, "demand": 0.0, "ratio": 0.0, "n": 0}
			var acc: Dictionary = by_tag[tag]
			acc["stock"] = float(acc["stock"]) + float(g.get("stock", 0.0))
			acc["demand"] = float(acc["demand"]) + float(g.get("demand", 0.0))
			acc["ratio"] = float(acc["ratio"]) + float(g.get("index_ratio", 1.0))
			acc["n"] = int(acc["n"]) + 1
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd _add_price_facts:357")
	var tags := by_tag.keys()
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd _add_price_facts:358")
	tags.sort()
	zzt = LoadTrace.zz(zzt, "quest_world_facts.gd _add_price_facts:359")
	for tag in tags:
		var acc2: Dictionary = by_tag[tag]
		if float(acc2["demand"]) > 0.0:
			f.set_fact("settlement.stock", sid, String(tag), float(acc2["stock"]) * DEMAND_DAYS / float(acc2["demand"]))
		if int(acc2["n"]) > 0:
			f.set_fact("settlement.price_ratio", sid, String(tag), float(acc2["ratio"]) / float(acc2["n"]))
