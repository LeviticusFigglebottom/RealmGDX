class_name InnDeedsBridge
extends RefCounted
## Lane ws7b: the player's deeds in the Sunken Flagon (the inn scene's own PersonStore, inn_cast) reach Belorgard's
## people (WS5's `session.deeds.store`, valley_cast) when the player walks back out through the door.
##
## People are matched the way WS2's ValleyOpening matches the tie partner on both sides: the same person by name
## (Marta Quillfeather, Old Wendel Marsh, Harl Tenpenny, Sister Odile Vane live in both casts); an inn regular who
## does not live in Belorgard (Tobble, Pip, Mags, Brannoc, Rusk) has no valley Person and is left out.
## The deed is recorded once in Belorgard's store as a Deed at the Flagon (place `inn`), witnessed by the matched
## witnesses. The Flagon's keeper (Belorgard's innkeeper) hears of anything done in her taproom before witnesses:
## when the inn deed had any witness, she holds it too. From there Belorgard's own sim carries it: the nightly
## mingling and the Flagon's rumours tell it on with a named source (a second-hand line the next day), and a
## witnessed crime gets the watch's warrant. A deed nobody saw stays a secret on both sides.
## Coin already crossed in the journey purse (JourneyPurse), so the valley's copy of a theft carries no coin.
## Per player slot; no singletons; no RNG.

const E := preload("res://people/people_enums.gd")
const Witness := preload("res://people/crime_witness.gd")
const INN_PLACE_KEY := &"inn"
const KEEPER_JOB := "innkeeper"


static func _who(store: Object, id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if store == null or id == 0 or not (store.get("persons") as Dictionary).has(id):
		return {}
	zzt = LoadTrace.zz(zzt, "inn_deeds_bridge.gd _who:26")
	var ex: Dictionary = (store.get("extra") as Dictionary).get(id, {})
	zzt = LoadTrace.zz(zzt, "inn_deeds_bridge.gd _who:27")
	return {"key": String(ex.get("key", "")), "name": String(store.call(&"display_name", id)), "job": String(ex.get("job", ""))}


## The inn's deeds by `person` (slot `slot`) from `deed_log` index `since` on, in a form the valley can read.
static func export_from_inn(bubble: Object, slot: int, person: int, since: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "inn_deeds_bridge.gd export_from_inn:33")
	if bubble == null:
		return out
	zzt = LoadTrace.zz(zzt, "inn_deeds_bridge.gd export_from_inn:35")
	var store: Object = bubble.get("store")
	zzt = LoadTrace.zz(zzt, "inn_deeds_bridge.gd export_from_inn:36")
	var dl: Array = bubble.get("deed_log") as Array
	zzt = LoadTrace.zz(zzt, "inn_deeds_bridge.gd export_from_inn:37")
	for i in range(maxi(0, since), dl.size()):
		var d: Dictionary = dl[i]
		if int(d.get("agent", 0)) != person or int(d.get("slot", slot)) != slot:
			continue
		var wit: Array = []
		for w: Variant in d.get("witnesses", []):
			var who := _who(store, int(w))
			if not who.is_empty():
				wit.append(who)
		var targets: Array = d.get("targets", [])
		var payload: Array = d.get("payload", [0, 0])
		out.append({
			"kind": String(d.get("kind_name", "")),
			"subkind": String(d.get("subkind", "")),
			"magnitude": float(d.get("magnitude", 1.0)),
			"coin": int(payload[0]) if payload.size() > 0 else 0,
			"flags": int(payload[1]) if payload.size() > 1 else 0,
			"victim": _who(store, int(targets[0])) if not targets.is_empty() else {},
			"witnesses": wit,
			"tick": int(d.get("tick", 0)),
		})
	zzt = LoadTrace.zz(zzt, "inn_deeds_bridge.gd export_from_inn:58")
	return out


## Belorgard's Person for an inn person ({key, name, job}): the same name; 0 when they do not live in Belorgard.
static func valley_person(store: Object, who: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	if store == null or who.is_empty():
		return 0
	zzt = LoadTrace.zz(zzt, "inn_deeds_bridge.gd valley_person:65")
	var nm := String(who.get("name", ""))
	zzt = LoadTrace.zz(zzt, "inn_deeds_bridge.gd valley_person:66")
	var ids: Array = (store.get("persons") as Dictionary).keys()
	zzt = LoadTrace.zz(zzt, "inn_deeds_bridge.gd valley_person:67")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "inn_deeds_bridge.gd valley_person:68")
	for id: Variant in ids:
		if bool(store.call(&"is_player", int(id))):
			continue
		if nm != "" and String(store.call(&"display_name", int(id))) == nm:
			return int(id)
	zzt = LoadTrace.zz(zzt, "inn_deeds_bridge.gd valley_person:73")
	return 0


static func keeper(store: Object) -> int:
	var zzt := Time.get_ticks_usec()
	var ids: Array = (store.get("persons") as Dictionary).keys()
	zzt = LoadTrace.zz(zzt, "inn_deeds_bridge.gd keeper:78")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "inn_deeds_bridge.gd keeper:79")
	for id: Variant in ids:
		if String((store.get("extra") as Dictionary).get(int(id), {}).get("job", "")) == KEEPER_JOB and not bool(store.call(&"is_player", int(id))):
			return int(id)
	zzt = LoadTrace.zz(zzt, "inn_deeds_bridge.gd keeper:82")
	return 0


## Records the inn's deeds (export_from_inn) in Belorgard's people for `slot`. Returns {ok, recorded: [...]}.
static func apply_to_valley(session: Object, slot: int, deeds_in: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if session == null or session.get("deeds") == null or deeds_in.is_empty():
		return {"ok": deeds_in.is_empty(), "recorded": []}
	zzt = LoadTrace.zz(zzt, "inn_deeds_bridge.gd apply_to_valley:89")
	var vd: ValleyDeeds = session.get("deeds") as ValleyDeeds
	zzt = LoadTrace.zz(zzt, "inn_deeds_bridge.gd apply_to_valley:90")
	var store: Object = vd.ensure()
	zzt = LoadTrace.zz(zzt, "inn_deeds_bridge.gd apply_to_valley:91")
	var agent := vd.join_slot(slot)
	zzt = LoadTrace.zz(zzt, "inn_deeds_bridge.gd apply_to_valley:92")
	var place := int(store.call(&"place_by_key", INN_PLACE_KEY))
	zzt = LoadTrace.zz(zzt, "inn_deeds_bridge.gd apply_to_valley:93")
	if place == 0:
		place = int(store.get("venue"))
	zzt = LoadTrace.zz(zzt, "inn_deeds_bridge.gd apply_to_valley:95")
	var keep := keeper(store)
	zzt = LoadTrace.zz(zzt, "inn_deeds_bridge.gd apply_to_valley:96")
	var recorded: Array = []
	zzt = LoadTrace.zz(zzt, "inn_deeds_bridge.gd apply_to_valley:97")
	for d_v: Variant in deeds_in:
		var d: Dictionary = d_v
		var kind := String(d.get("kind", ""))
		if E.deed_kind(StringName(kind)) < 0:
			continue
		var victim := valley_person(store, d.get("victim", {}) as Dictionary)
		var wit: Array = []
		for w: Variant in d.get("witnesses", []):
			var wid := valley_person(store, w as Dictionary)
			if wid != 0 and wid != agent and wid != victim and not (wid in wit):
				wit.append(wid)
		if not (d.get("witnesses", []) as Array).is_empty() and keep != 0 and keep != victim and not (keep in wit):
			wit.append(keep)
		var dd: Dictionary = Witness.deed(kind, agent, [victim] if victim != 0 else [], place, float(d.get("magnitude", 1.0)),
			wit, 2 if not wit.is_empty() else 1, [0, int(d.get("flags", 0))], slot, String(d.get("subkind", "")), vd.next_seq())
		store.call(&"submit_deed", dd)
		store.call(&"advance_ticks", 0)
		var rec := {"ok": true, "slot": slot, "kind": kind, "subkind": String(d.get("subkind", "")), "agent": agent,
			"victim": victim, "witnesses": wit.duplicate(), "place": place, "tick": int(store.get("tick")), "from": "inn",
			"inn_victim": String((d.get("victim", {}) as Dictionary).get("name", ""))}
		vd.remember(rec)
		recorded.append(rec)
	zzt = LoadTrace.zz(zzt, "inn_deeds_bridge.gd apply_to_valley:119")
	return {"ok": true, "recorded": recorded}
