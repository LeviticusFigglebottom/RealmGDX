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

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const OldDeeds := preload("res://people/old_deeds.gd")
const UNITS_PER_MEASURE := 400
const LIFT_DAYS := 8
const DAYS_PER_MONTH := 30
const LOAD_DAYS := 20          # so long a cart that never came in is talked of, once its price has come back

const BADGE_WORDS := {
	"FAMINE": "famine",
	"GRANARY BURNED": "valley.deed_consequences.granary_burnt",
	"GRAIN RELIEVED": "valley.deed_consequences.grain_relief",
	"SHORTAGE": "shortage",
	"RAID THREAT": "valley.deed_consequences.raid_threat",
	"CARAVAN MISSING": "valley.deed_consequences.caravan_missing",
	"RAIDERS CLEARED": "valley.deed_consequences.raiders_cleared",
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


## Cloud W: the same snapshot, and what the cart `caravan` carries most of, with its price in `sid` before anybody fell on it.
static func with_load(session: Object, sid: int, caravan: int) -> Dictionary:
	var out := snapshot(session, sid)
	if out.is_empty() or caravan == 0:
		return out
	for c: Dictionary in session.chronicle.call(&"view").call(&"get_active_caravans"):
		if int(c.get("id", 0)) == caravan:
			out["load"] = ValleyEconomyNews._main_good(c.get("cargo_manifest", {}))
			out["load_cp"] = price_cp(session, sid, String(out["load"]))
	return out


static func price_cp(session: Object, sid: int, good: String) -> int:
	for r: Dictionary in session.price_board(sid).get("goods", []):
		if String(r.get("theme_id", "")) == good:
			return int(r.get("shop_buy_cp", 0))
	return 0


static func _badge_text(badges: Array) -> String:
	var words: PackedStringArray = []
	for b in badges:
		words.append(ScreenWords.w(BADGE_WORDS.get(String(b), String(b).to_lower())))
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
		out.append({"surface": "prices", "text": ScreenWords.w("valley.deed_consequences.grain_on_s_board_went_from_to_a", {"town": town, "cp": _cp(gb), "cp2": _cp(ga), "grain_band": String(a.get("grain_band", "")), "cp3": _cp(gn)})})
	else:
		out.append({"surface": "prices", "text": ScreenWords.w("valley.deed_consequences.grain_on_s_board_stayed_at_a", {"town": town, "cp": _cp(ga), "cp2": _cp(gn)})})
	match kind:
		"burn_granary":
			if bool(a.get("shortage", false)) and not bool(b.get("shortage", false)):
				out.append({"surface": "people", "text": ScreenWords.w("valley.deed_consequences.a_shortage_opened_in_grain_for", {"town": town, "days_of_grain": _days(float(a.get("days_of_grain", 0.0))), "food_pct": int(a.get("food_pct", 0))})})
			out.append({"surface": "granary", "text": ScreenWords.w("valley.deed_consequences.the_tithe_granary_stands_burnt")})
		"deliver_grain":
			var lifted := bool(b.get("shortage", false)) and not bool(a.get("shortage", false))
			if lifted:
				out.append({"surface": "people", "text": ScreenWords.w("valley.deed_consequences.the_shortage_in_is_lifted_grain", {"town": town, "days_of_grain": _days(float(a.get("days_of_grain", 0.0))), "days_of_grain2": _days(float(b.get("days_of_grain", 0.0)))})})
			elif bool(a.get("shortage", false)):
				var sh := shortage(session, sid)
				out.append({"surface": "people", "text": ScreenWords.w("valley.deed_consequences.the_granary_holds_grain_for", {"days_of_grain": _days(float(a.get("days_of_grain", 0.0))), "days_of_grain2": _days(float(b.get("days_of_grain", 0.0))), "lift_days": int(LIFT_DAYS), "open": (ScreenWords.w("valley.deed_consequences.more_today", {"count": VoiceWords.count(int(sh.measures), "measure")})) if bool(sh.get("open", false)) else ScreenWords.w("valley.deed_consequences.and_it_is_lifted_now")})})
			else:
				out.append({"surface": "people", "text": ScreenWords.w("valley.deed_consequences.the_granary_holds_grain_for_2", {"days_of_grain": _days(float(a.get("days_of_grain", 0.0))), "days_of_grain2": _days(float(b.get("days_of_grain", 0.0)))})})
			var st: Dictionary = session.get_structure_state(sid)
			if bool(st.get("granary_burned", false)):
				out.append({"surface": "granary", "text": ScreenWords.w("valley.deed_consequences.the_burnt_granary_is_patched_up")})
		"kill_bandit_captain":
			if bool(b.get("threat", false)) and not bool(a.get("threat", false)):
				out.append({"surface": "road", "text": ScreenWords.w("valley.deed_consequences.the_raid_threat_on_is_ended_the", {"town": town})})
			else:
				out.append({"surface": "road", "text": ScreenWords.w("valley.deed_consequences.the_watch_counts_the_crag_road")})
		"clear_lair":
			out.append({"surface": "road", "text": ScreenWords.w("valley.deed_consequences.nobody_asks_for_help_against_the", {"town": town}) if bool(b.get("threat", false)) and not bool(a.get("threat", false))
				else ScreenWords.w("valley.deed_consequences.the_herds_go_out_to_grass_again", {"town": town})})
	var heard := heard_count(session, slot, int(c.get("people_event", 0)))
	if heard > 0:
		out.append({"surface": "talk", "text": ScreenWords.w("valley.deed_consequences.in_heard_of_it", {"heard": int(heard), "heard2": "person" if heard == 1 else "people", "town": town, "heard3": "has" if heard == 1 else "have"})})
	var badges: Array = now.get("badges", [])
	if not badges.is_empty():
		out.append({"surface": "map", "text": ScreenWords.w("valley.deed_consequences.on_the_map", {"town": town, "badge_text": _badge_text(badges)})})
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
			var lead := ScreenWords.w("valley.deed_consequences.since_you_put_the_torch_to_the") if knows else ScreenWords.w("valley.deed_consequences.since_the_granary_burned")
			var tail := ""
			if bool(now.get("shortage", false)):
				tail = ScreenWords.w("valley.deed_consequences.theres_grain_for_days_in_the", {"days_of_grain": _days(float(now.get("days_of_grain", 0.0)))})
			return ScreenWords.w("valley.deed_consequences.a_measure_of_grain_is_it_was", {"lead": lead, "cp": _cp(gn), "cp2": _cp(gb), "tail": tail})
		"deliver_grain":
			var lead2 := ScreenWords.w("valley.deed_consequences.the_grain_you_brought") if knows else ScreenWords.w("valley.deed_consequences.the_grain_someone_brought_the")
			if bool(now.get("shortage", false)):
				var sh := shortage(session, sid)
				return ScreenWords.w("valley.deed_consequences.gave_us_bread_for_days_its", {"lead2": lead2, "days_of_grain": _days(float(now.get("days_of_grain", 0.0))), "cp": _cp(gn), "measures": VoiceWords.count(int(sh.get("measures", 0)), "measure")})
			return ScreenWords.w("valley.deed_consequences.ended_the_shortage_a_measure_of", {"lead2": lead2, "cp": _cp(gn), "days_of_grain": _days(float(now.get("days_of_grain", 0.0)))})
		"kill_bandit_captain":
			var who := ScreenWords.w("valley.deed_consequences.you_cut_down_the_crag_captain") if knows else ScreenWords.w("valley.deed_consequences.the_crag_captain_was_cut_down")
			var heard := heard_count(session, int(d.get("player_slot", 0)), int(c.get("people_event", 0)))
			return ScreenWords.w("valley.deed_consequences.since_the_watch_counts_the_crag", {"who": who, "heard": int(heard)}) if heard > 1 \
				else ScreenWords.w("valley.deed_consequences.since_the_watch_counts_the_crag_2", {"who": who})
		"clear_lair":                                # cloud W: what the road makes of it, and only while it is so
			var r := RoadDen.rec(session, slot)
			RoadDen.listen(session, r)
			if int((r.get("ev", {}) as Dictionary).get("tick", 0)) > int(b.get("tick", 0)):
				return ""
			var n := RoadDen.days_since(session, int(b.get("tick", 0)))
			if n < 2:
				return ScreenWords.w("valley.deed_consequences.den_empty_you" if knows else "valley.deed_consequences.den_empty")
			return ScreenWords.w("valley.deed_consequences.den_quiet_you" if knows else "valley.deed_consequences.den_quiet", {"days": WildPlaces.cap(VoiceWords.count(n, "day"))})
		"raid_caravan":                              # never "you": who was seen at it is the law's to say
			var load := String(b.get("load", ""))
			if load == "" or RoadDen.days_since(session, int(b.get("tick", 0))) < 1:      # nobody misses it before the next morning
				return ""
			var good := ValleySurfaces.display_name(StringName(load)).to_lower()
			var was := int(b.get("load_cp", 0))
			var cp := price_cp(session, sid, load)
			if was > 0 and cp > was:
				return ScreenWords.w("valley.deed_consequences.cart_robbed", {"good": good, "now": _cp(cp), "was": _cp(was)})
			return ScreenWords.w("valley.deed_consequences.cart_robbed_bare", {"good": good}) if RoadDen.days_since(session, int(b.get("tick", 0))) <= LOAD_DAYS else ""
	return ""
