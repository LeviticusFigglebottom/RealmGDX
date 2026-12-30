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
const SLAIN := "slain_at_the_flagon"      # on his Person here (saved with the people): the full names of those he killed there


static func _who(store: Object, id: int) -> Dictionary:
	if store == null or id == 0 or not (store.get("persons") as Dictionary).has(id):
		return {}
	var ex: Dictionary = (store.get("extra") as Dictionary).get(id, {})
	return {"key": String(ex.get("key", "")), "name": String(store.call(&"display_name", id)), "job": String(ex.get("job", ""))}


## The inn's deeds by `person` (slot `slot`) from `deed_log` index `since` on, in a form the valley can read.
static func export_from_inn(bubble: Object, slot: int, person: int, since: int) -> Array:
	var out: Array = []
	if bubble == null:
		return out
	var store: Object = bubble.get("store")
	var dl: Array = bubble.get("deed_log") as Array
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
	return out


## Belorgard's Person for an inn person ({key, name, job}): the same name; 0 when they do not live in Belorgard.
static func valley_person(store: Object, who: Dictionary) -> int:
	if store == null or who.is_empty():
		return 0
	var nm := String(who.get("name", ""))
	var ids: Array = (store.get("persons") as Dictionary).keys()
	ids.sort()
	for id: Variant in ids:
		if bool(store.call(&"is_player", int(id))):
			continue
		if nm != "" and String(store.call(&"display_name", int(id))) == nm:
			return int(id)
	return 0


static func keeper(store: Object) -> int:
	var ids: Array = (store.get("persons") as Dictionary).keys()
	ids.sort()
	for id: Variant in ids:
		if String((store.get("extra") as Dictionary).get(int(id), {}).get("job", "")) == KEEPER_JOB and not bool(store.call(&"is_player", int(id))):
			return int(id)
	return 0


## Whom the players have killed in the Flagon: their seats there stay empty (InnJourneyPurse), also when the room is built
## anew after a load. Most of them do not live in Belorgard, so the town's own dead (TownLives) do not know of them.
static func slain(store: Object) -> Array:
	var out: Array = []
	for id: Variant in (store.get("persons") as Dictionary):
		if bool(store.call(&"is_player", int(id))):
			out.append_array((store.get("extra") as Dictionary).get(id, {}).get(SLAIN, []) as Array)
	return out


## Until 29 December whoever fire or shock brought down in the Flagon was booked as killed, though matter never kills there and they got
## up again. A loaded journey that holds such a killing: the living one wins. The deed is the wounding it was, the charge of murder for
## it falls, and they are back at their post, also when the town has buried them since. Not when a blade has killed them as well, nor
## when an heir already has the post. The matter's killings are known by their act (subkind); a blow by hand has none. Returns the keys.
static func living_wins(session: Object) -> Array:
	var out: Array = []
	var vd: ValleyDeeds = session.get("deeds") as ValleyDeeds if session != null else null
	if vd == null or not is_instance_valid(vd.store):
		return out
	var store: Object = vd.store
	var kill := E.deed_kind(&"Kill")
	var inn := int(store.call(&"place_by_key", INN_PLACE_KEY))
	var events: Dictionary = store.get("events")
	var false_ones := {}          # event -> victim
	var truly := {}               # victims of a real one
	for id: Variant in events:
		var ev: Dictionary = events[id]
		if int(ev.get("deed_kind", 0)) != kill:
			continue
		var agent := 0
		var victim := 0
		for a: Array in ev["actors"]:
			if int(a[1]) == E.R_AGENT:
				agent = int(a[0])
			elif int(a[1]) == E.R_VICTIM:
				victim = int(a[0])
		if int(ev["place"]) == inn and inn != 0 and bool(store.call(&"is_player", agent)) and String(store.call(&"token", int(ev["subkind"]))) != "":
			false_ones[int(id)] = victim
		else:
			truly[victim] = true
	var law := ValleyLaw.of(session)
	for id: int in false_ones:
		events[id]["deed_kind"] = E.deed_kind(&"Wound")
		store.call(&"_touch", "events", id)
		for rec: Dictionary in vd.log:
			if int(rec.get("event", 0)) == id:
				rec["kind"] = "Wound"  # l10n: ok (kinds of deeds, as the Chronicle files them)
		if law != null:
			for slot: Variant in vd.slots:
				law.forgive(int(slot), id)
		var victim := int(false_ones[id])
		if victim != 0 and not truly.has(victim) and TownLives.never_died(store, victim):
			out.append(String((store.get("extra") as Dictionary)[victim].get("key", "")))
	return out


## Records the inn's deeds (export_from_inn) in Belorgard's people for `slot`. Returns {ok, recorded: [...]}.
static func apply_to_valley(session: Object, slot: int, deeds_in: Array) -> Dictionary:
	if session == null or session.get("deeds") == null or deeds_in.is_empty():
		return {"ok": deeds_in.is_empty(), "recorded": []}
	var vd: ValleyDeeds = session.get("deeds") as ValleyDeeds
	var store: Object = vd.ensure()
	var agent := vd.join_slot(slot)
	var place := int(store.call(&"place_by_key", INN_PLACE_KEY))
	if place == 0:
		place = int(store.get("venue"))
	var keep := keeper(store)
	var recorded: Array = []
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
		var ev_id := int(vd.call(&"_last_deed_event", agent, E.deed_kind(StringName(kind))))
		var rec := {"ok": true, "slot": slot, "kind": kind, "subkind": String(d.get("subkind", "")), "agent": agent,
			"victim": victim, "witnesses": wit.duplicate(), "event": ev_id, "identified": true, "identified_by": wit.duplicate(),
			"place": place, "tick": int(store.get("tick")), "from": "inn",
			"inn_victim": String((d.get("victim", {}) as Dictionary).get("name", ""))}
		vd.remember(rec)
		if kind == "Kill" and String(rec["inn_victim"]) != "":
			var ex: Dictionary = (store.get("extra") as Dictionary)[agent]
			var slain: Array = ex.get(SLAIN, [])
			if not (rec["inn_victim"] in slain):
				slain.append(rec["inn_victim"])
			ex[SLAIN] = slain
			store.call(&"_touch", "extra", agent)
		# B1: forward witnessed inn crimes into Belorgard's ValleyLaw so bounties and watch warrants follow the player out the door.
		var law := ValleyLaw.of(session)
		if law != null:
			law.on_deed(slot, rec, [])
			law.raise_hue(slot)
		recorded.append(rec)
	return {"ok": true, "recorded": recorded}
