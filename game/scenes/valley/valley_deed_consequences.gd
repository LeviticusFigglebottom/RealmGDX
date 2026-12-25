class_name ValleyDeedConsequences
extends RefCounted
## What a deed did to the world, in the Chronicle's own numbers (cloud lane M part 4, docs/cloud/m/DEEDS.md;
## GAME_PLAN §1 P1/P3, §4.2 Worldline). Read-only over the live Chronicle and the session; no RNG, no player
## singletons, nothing here moves the sim.
##
##   snapshot(session, sid)                    grain price (index, coppers), stock, the shortage line, food security,
##                                             open situations, the map's badges, the event count
##   note(session, slot, kind, sid, before, people_event)
##                                             after the Chronicle applied the deed: the consequence record on the
##                                             slot's newest ValleySession.deed_history entry (saved with it)
##   effects_now(session, d)                   that record plus today's numbers, per surface, for the Worldline page
##   talk_line(session, slot, knows)           one resident's line on the newest deed of `slot` here, with numbers
##   shortage(session, sid)                    the open shortage as the granary card shows it (measures to lift it)
##
## Units: the Chronicle counts grain in units (the market's stock shows units / 50); a measure given to the granary
## is `ValleyDeeds.UNITS_PER_MEASURE` units (valley_deeds.gd deliver_grain). A shortage lifts when the stock reaches
## `LIFT_DAYS` days of the town's demand (chronicle/src/players.cpp DEED_DELIVER_GOODS: stock * 30 >= demand * 8).

const OldDeeds := preload("res://people/old_deeds.gd")
const UNITS_PER_MEASURE := 400
const LIFT_DAYS := 8
const DAYS_PER_MONTH := 30

const BADGE_WORDS := {
	"FAMINE": "famine",
	"GRANARY BURNED": "granary burnt",
	"GRAIN RELIEVED": "grain relief",
	"SHORTAGE": "shortage",
	"RAID THREAT": "raid threat",
	"CARAVAN MISSING": "caravan missing",
	"RAIDERS CLEARED": "raiders cleared",
}


## The settlement a slot's deed lands in (ValleySession.perform_deed's own rule).
static func deed_settlement(session: Object, slot: int, opts: Dictionary = {}) -> int:
	var sid := int(opts.get("settlement_id", session.slot_locations.get(slot, session.active_settlement_id)))
	return sid if sid != 0 else int(session.active_settlement_id)


static func _grain_row(session: Object, sid: int) -> Dictionary:
	for r: Dictionary in session.price_board(sid).get("goods", []):
		if String(r.get("theme_id", "")) == "grain":
			return r
	return {}


static func _settlement_row(session: Object, sid: int) -> Dictionary:
	for s in session.chronicle.call(&"get_settlements"):
		if s is Dictionary and int((s as Dictionary).get("id", 0)) == sid:
			return s
	return {}


static func snapshot(session: Object, sid: int) -> Dictionary:
	if session == null or session.chronicle == null:
		return {}
	var g := _grain_row(session, sid)
	var srow := _settlement_row(session, sid)
	var view: Object = session.chronicle.call(&"view")
	var kinds: Array[String] = []
	var shortage_days := -1
	for s in view.call(&"get_active_situations", sid):
		if s is Dictionary:
			var k := String((s as Dictionary).get("kind_token", ""))
			kinds.append(k)
			if k == "shortage":
				shortage_days = maxi(0, int((s as Dictionary).get("days_remaining", 0)))
	kinds.sort()
	var stock := float(g.get("stock", 0.0))
	var demand := float(g.get("demand", 0.0))
	var per_day := demand / float(DAYS_PER_MONTH) if demand > 0.0 else 0.0
	var badges: Array = (session.valley_map.summary_for_settlement(sid).get("alert_badges", []) as Array).duplicate()
	return {
		"settlement_id": sid,
		"tick": int(session.chronicle.call(&"get_tick")),
		"event_count": int(session.chronicle.call(&"event_count")),
		"grain_cp": int(g.get("shop_buy_cp", 0)),
		"grain_index": snappedf(float(g.get("index_ratio", 1.0)), 0.01),
		"grain_band": String(g.get("band", "fair")),
		"stock": roundi(stock),
		"demand": roundi(demand),
		"days_of_grain": snappedf(stock / per_day, 0.1) if per_day > 0.0 else -1.0,
		"food_pct": roundi(float(srow.get("food_security", 1.0)) * 100.0),
		"famine": bool(srow.get("famine", false)),
		"situations": kinds,
		"shortage": kinds.has("shortage"),
		"shortage_days": shortage_days,
		"threat": kinds.has("threat"),
		"badges": badges,
	}


## The open shortage at `sid` as the granary card shows it: {open, days_of_grain, lift_days, measures, grain_cp,
## days_left}. `measures` is how many measures given to the granary would lift it now.
static func shortage(session: Object, sid: int) -> Dictionary:
	var s := snapshot(session, sid)
	if s.is_empty() or not bool(s.shortage):
		return {"open": false}
	var need := float(s.demand) * float(LIFT_DAYS) / float(DAYS_PER_MONTH)
	var missing := maxf(0.0, need - float(s.stock))
	return {
		"open": true,
		"days_of_grain": float(s.days_of_grain),
		"lift_days": LIFT_DAYS,
		"measures": int(ceil(missing / float(UNITS_PER_MEASURE))),
		"grain_cp": int(s.grain_cp),
		"days_left": int(s.shortage_days),
	}


## Records what the deed did on the slot's newest deed_history entry of `kind` (perform_deed appended it). Returns
## the consequence record.
static func note(session: Object, slot: int, kind: String, sid: int, before: Dictionary, people_event: int = 0) -> Dictionary:
	if session == null or before.is_empty():
		return {}
	var after := snapshot(session, sid)
	var view: Object = session.chronicle.call(&"view")
	var wl := 0
	for ev_v in session.chronicle.call(&"events_since", int(before.event_count), 0.0, false):
		if ev_v is Dictionary and bool(view.call(&"worldline", int((ev_v as Dictionary).get("id", 0)))):
			wl += 1
	var rec := {"before": before, "after": after, "worldline": wl, "people_event": people_event}
	for i in range(session.deed_history.size() - 1, -1, -1):
		var d: Dictionary = session.deed_history[i]
		if int(d.get("player_slot", -1)) == slot and String(d.get("deed", "")) == kind:
			d["worldline_count"] = maxi(int(d.get("worldline_count", 0)), wl)
			d["consequences"] = rec
			break
	return rec


static func _badge_text(badges: Array) -> String:
	var words: PackedStringArray = []
	for b in badges:
		words.append(String(BADGE_WORDS.get(String(b), String(b).to_lower())))
	return ", ".join(words)


static func _cp(n: int) -> String:
	return VoiceWords.money(n)


## The deed's consequences by surface, with the Chronicle's numbers at the deed and today:
## [{surface: prices|talk|map|granary|road|people, text}].
static func effects_now(session: Object, d: Dictionary, slot: int = 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var c: Dictionary = d.get("consequences", {}) if d.get("consequences") is Dictionary else {}
	if c.is_empty() or session == null or session.chronicle == null:
		return out
	var b: Dictionary = c.get("before", {})
	var a: Dictionary = c.get("after", {})
	var sid := int(d.get("settlement_id", a.get("settlement_id", 0)))
	var now := snapshot(session, sid)
	var town: String = session.settlement_name(sid)
	var kind := String(d.get("deed", ""))
	var gb := int(b.get("grain_cp", 0))
	var ga := int(a.get("grain_cp", 0))
	var gn := int(now.get("grain_cp", 0))
	if kind in ["kill_bandit_captain", "clear_lair"] and gb == ga:
		pass  # the captain's death moves no price within a session (safety feeds the caravans): no price line
	elif gb != ga:
		out.append({"surface": "prices", "text": "Grain on %s's board went from %s to %s a measure (%s); today it is %s." % [
			town, _cp(gb), _cp(ga), String(a.get("grain_band", "")), _cp(gn)]})
	else:
		out.append({"surface": "prices", "text": "Grain on %s's board stayed at %s a measure; today it is %s." % [town, _cp(ga), _cp(gn)]})
	match kind:
		"burn_granary":
			if bool(a.get("shortage", false)) and not bool(b.get("shortage", false)):
				out.append({"surface": "people", "text": "A shortage opened in %s: grain for %s days left in store, food %d%%." % [
					town, _days(float(a.get("days_of_grain", 0.0))), int(a.get("food_pct", 0))]})
			out.append({"surface": "granary", "text": "The tithe granary stands burnt out."})
		"deliver_grain":
			var lifted := bool(b.get("shortage", false)) and not bool(a.get("shortage", false))
			if lifted:
				out.append({"surface": "people", "text": "The shortage in %s is lifted: grain for %s days in store (it was %s)." % [
					town, _days(float(a.get("days_of_grain", 0.0))), _days(float(b.get("days_of_grain", 0.0)))]})
			elif bool(a.get("shortage", false)):
				var sh := shortage(session, sid)
				out.append({"surface": "people", "text": "The granary holds grain for %s days (it was %s); %d days lift the shortage%s." % [
					_days(float(a.get("days_of_grain", 0.0))), _days(float(b.get("days_of_grain", 0.0))), LIFT_DAYS,
					(", %s more today" % VoiceWords.count(int(sh.measures), "measure")) if bool(sh.get("open", false)) else ", and it is lifted now"]})
			else:
				out.append({"surface": "people", "text": "The granary holds grain for %s days (it was %s)." % [
					_days(float(a.get("days_of_grain", 0.0))), _days(float(b.get("days_of_grain", 0.0)))]})
			var st: Dictionary = session.get_structure_state(sid)
			if bool(st.get("granary_burned", false)):
				out.append({"surface": "granary", "text": "The burnt granary is patched up enough to hold grain."})
		"kill_bandit_captain":
			if bool(b.get("threat", false)) and not bool(a.get("threat", false)):
				out.append({"surface": "road", "text": "The raid threat on %s is ended; the watch counts the crag road clear." % town})
			else:
				out.append({"surface": "road", "text": "The watch counts the crag road clear of raiders."})
		"clear_lair":
			out.append({"surface": "road", "text": ("Nobody asks for help against the beasts round %s any more." if bool(b.get("threat", false)) and not bool(a.get("threat", false))
				else "The herds of %s go out to grass again.") % town})
	var heard := heard_count(session, slot, int(c.get("people_event", 0)))
	if heard > 0:
		out.append({"surface": "talk", "text": "%d %s in %s %s heard of it." % [heard, "person" if heard == 1 else "people", town, "has" if heard == 1 else "have"]})
	var badges: Array = now.get("badges", [])
	if not badges.is_empty():
		out.append({"surface": "map", "text": "On the map, %s: %s." % [town, _badge_text(badges)]})
	return out


static func _days(v: float) -> String:
	if v < 0.0:
		return "no"
	return ("%d" % roundi(v)) if v >= 10.0 else ("%.1f" % v)


## How many of the town's people hold a memory of the deed (`people_event` in Belorgard's PersonStore).
static func heard_count(session: Object, slot: int, people_event: int) -> int:
	if people_event == 0 or session.get(&"deeds") == null or session.deeds.store == null:
		return 0
	var store: Object = session.deeds.store
	var me: int = session.deeds.person_of(slot)
	var n := 0
	for id in store.persons.keys():
		if int(id) == me or store.is_player(int(id)):
			continue
		if not (store.info_row(int(id), people_event) as Dictionary).is_empty():
			n += 1
	return n


## The newest deed of `slot` at the session's active settlement that has a consequence record, or {}.
static func newest_here(session: Object, slot: int) -> Dictionary:
	if session == null:
		return {}
	for i in range(session.deed_history.size() - 1, -1, -1):
		var d: Dictionary = session.deed_history[i]
		if int(d.get("player_slot", -1)) == slot and int(d.get("settlement_id", 0)) == int(session.active_settlement_id) \
				and d.get("consequences") is Dictionary:
			return d
	return {}


## Does `npc` hold that very deed of `slot`'s, the newest here (`talk_line`'s)? Whoever had only heard of a theft at the stall told
## the player to his face that he had burnt the granary, which nobody had seen (cloud W, 2026-12-23).
static func knows_newest(session: Object, slot: int, npc: int) -> bool:
	var d := newest_here(session, slot)
	if d.is_empty() or session.get(&"deeds") == null or session.deeds.store == null:
		return false
	var ev := int((d.consequences as Dictionary).get("people_event", 0))
	if ev == 0:
		return not (session.deeds.fact_about_player(slot, npc) as Dictionary).is_empty()      # a deed of before this was written down
	return not (session.deeds.store.info_row(npc, ev) as Dictionary).is_empty()


## One resident's line on the newest deed of `slot` here, with today's Chronicle numbers. `knows`: the speaker holds
## a memory of the player's deed (then it is "you"), else the town's talk ("the granary burned"). "" when no deed.
static func talk_line(session: Object, slot: int, knows: bool) -> String:
	var d := newest_here(session, slot)
	if d.is_empty():
		return ""
	var c: Dictionary = d.consequences
	var b: Dictionary = c.get("before", {})
	if int(session.chronicle.call(&"get_tick")) - int(b.get("tick", 0)) >= OldDeeds.OLD_TICKS:
		return ""          # cloud PR: after a year it is no news; OldDeeds.tale tells it
	var a: Dictionary = c.get("after", {})
	var sid := int(d.get("settlement_id", 0))
	var now := snapshot(session, sid)
	var gb := int(b.get("grain_cp", 0))
	var gn := int(now.get("grain_cp", 0))
	match String(d.get("deed", "")):
		"burn_granary":
			var lead := "Since you put the torch to the granary" if knows else "Since the granary burned"
			var tail := ""
			if bool(now.get("shortage", false)):
				tail = " There's grain for %s days in the whole town." % _days(float(now.get("days_of_grain", 0.0)))
			return "%s, a measure of grain is %s. It was %s before.%s" % [lead, _cp(gn), _cp(gb), tail]
		"deliver_grain":
			var lead2 := "The grain you brought" if knows else "The grain someone brought the granary"
			if bool(now.get("shortage", false)):
				var sh := shortage(session, sid)
				return "%s gave us bread for %s days. It's still %s a measure; %s more and the shortage is over." % [
					lead2, _days(float(now.get("days_of_grain", 0.0))), _cp(gn), VoiceWords.count(int(sh.get("measures", 0)), "measure")]
			return "%s ended the shortage. A measure of grain is %s now, and there's bread for %s days." % [
				lead2, _cp(gn), _days(float(now.get("days_of_grain", 0.0)))]
		"kill_bandit_captain":
			var who := "you cut down the crag captain" if knows else "the crag captain was cut down"
			var heard := heard_count(session, int(d.get("player_slot", 0)), int(c.get("people_event", 0)))
			return "Since %s, the watch counts the crag road clear. %d of us have heard the tale." % [who, heard] if heard > 1 \
				else "Since %s, the watch counts the crag road clear." % who
	return ""
