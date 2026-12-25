class_name AtlasTravelModel
extends SessionCardsModel
## M4/M8 World Atlas, Fast Travel, Road Encounters & News-on-Arrival Model, headless.
##
## Binds live to `ValleySession` (`chronicle`, `valley_map`, `slot_locations`, `plan_settlement_travel`,
## `travel_history_by_slot`, `ensure_site_dungeon_roster`) and submits `travel_settlement` over `CommandBus`.

const FORMAT := "realm-atlas-travel-model/1"


func _init(p_session: Object, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_session, p_slot, p_strings)


func current_settlement_id() -> int:
	if session == null:
		return 0
	var locs: Variant = session.get(&"slot_locations")
	if locs is Dictionary and (locs as Dictionary).has(player_slot):
		return int((locs as Dictionary)[player_slot])
	return int(session.get(&"active_settlement_id"))


func settlement_cards(gait: String = "trot", limit: int = 24) -> Array:
	var out: Array = []
	if session == null:
		return out
	var ch: Variant = session.get(&"chronicle")
	if ch == null or not (ch as Object).has_method(&"get_settlements"):
		return out
	var cur_sid := current_settlement_id()
	var shut := roads_shut()
	var dungeons_by_near := _count_dungeons_by_settlement()
	var setls: Array = ((ch as Object).call(&"get_settlements") as Array).duplicate()
	setls.sort_custom(func(a: Variant, b: Variant) -> bool:
		return int((a as Dictionary).get("id", 0)) < int((b as Dictionary).get("id", 0)))
	for sv: Variant in setls:
		if out.size() >= limit:
			break
		if not (sv is Dictionary):
			continue
		var s: Dictionary = sv
		var sid := int(s.get("id", 0))
		if sid <= 0:
			continue
		var sname := String(session.call(&"settlement_name", sid))
		var near_d := int(dungeons_by_near.get(sid, 0))
		var lines: Array = []
		var st: Dictionary
		var enabled := false
		var plan := {}
		if sid == cur_sid:
			st = status("active", "atlas.here")
		else:
			plan = session.call(&"plan_settlement_travel", player_slot, sid, gait)
			enabled = bool(plan.get("ok", false)) and shut == ""
			if shut != "":
				lines.append(shut)
				st = status("blocked")
			elif enabled:
				var km := float(plan.get("distance_km", 0.0))
				var hrs := float(plan.get("travel_hours", 1.0))
				var days := int(plan.get("travel_days", 1))
				var mounted := bool(plan.get("mounted", false))
				var risk_pct := int(round(float(plan.get("encounter_chance", 0.0)) * 100.0))
				lines.append(t("atlas.distance_line", {"km": snappedf(km, 0.1)}))
				lines.append(t("atlas.time_mounted" if mounted else "atlas.time_foot", {"hours": snappedf(hrs, 0.5), "days": days}))
				lines.append(t("atlas.danger_line", {"pct": risk_pct}))
				if String(plan.get("slow_why", "")) != "":
					lines.append(String(plan["slow_why"]).strip_edges())       # cloud WE: the weather on the way
				if risk_pct >= 45:
					st = status("warning", "atlas.hazard_high")
				elif risk_pct >= 25:
					st = status("caution", "atlas.hazard_caution")
				else:
					st = status("ready", "atlas.reachable")
			else:
				if String(plan.get("why", "")) != "":
					lines.append(String(plan["why"]))
				st = status("blocked")
		if near_d > 0:
			lines.append(tp("atlas.dungeons_near", near_d))
		var c := card("atlas.settlement.%d" % sid, sname, lines, st, enabled)
		c["settlement_id"] = sid
		c["here"] = sid == cur_sid
		c["plan"] = plan
		c["dungeons_near"] = near_d
		out.append(c)
	return out


func route_preview(to_settlement_id: int, gait: String = "trot") -> Dictionary:
	if session == null or not session.has_method(&"plan_settlement_travel"):
		return {"ok": false, "error": error_message("not initialized")}
	var p: Dictionary = session.call(&"plan_settlement_travel", player_slot, to_settlement_id, gait)
	if String(p.get("why", "")) != "":
		return {"ok": false, "error": {"text": String(p["why"])}}
	if not bool(p.get("ok", false)):
		return {"ok": false, "error": error_message(String(p.get("error", "generic")))}
	return p


## Why nobody can travel now, in the walked world's words ("" when they can, or with no valley up).
func roads_shut() -> String:
	var g: Variant = session.get(&"road_gate") if session != null else null
	return String((g as Callable).call()) if g is Callable and (g as Callable).is_valid() else ""


## With a valley up the trip is the waystone's own (ValleyRoadTravel: the clock, the road, the body set down there);
## without one, the session's command.
func travel(to_settlement_id: int, gait: String = "trot", advance_chronicle: bool = true) -> Dictionary:
	var trip: Variant = session.get(&"road_trip") if session != null else null
	if trip is Callable and (trip as Callable).is_valid():
		var r: Dictionary = (trip as Callable).call(player_slot, to_settlement_id)
		var ok := bool(r.get("ok", false))
		return {"ok": ok, "message": t("card.done.generic") if ok else String(r.get("error", "")), "error": {} if ok else {"text": String(r.get("error", ""))}, "result": r}
	return submit("travel_settlement", {
		"to_settlement_id": to_settlement_id,
		"gait": gait,
		"advance_chronicle": advance_chronicle,
	})


func recent_trips() -> Array:
	var out: Array = []
	if session == null:
		return out
	var hist_map: Variant = session.get(&"travel_history_by_slot")
	if not (hist_map is Dictionary):
		return out
	var rows: Array = (hist_map as Dictionary).get(player_slot, [])
	for i in range(rows.size() - 1, -1, -1):
		var tr: Dictionary = rows[i]
		var enc := String(tr.get("encounter_kind", "none"))
		var enc_key := "atlas.encounter.%s" % enc if strings.has_key("atlas.encounter.%s" % enc) else "atlas.encounter.none"
		var n_news := int(tr.get("arrival_notice_count", 0))
		var lines: Array = [
			t("atlas.trip_line", {
				"from": String(tr.get("from_name", "")),
				"to": String(tr.get("to_name", "")),
				"days": int(tr.get("travel_days", 1)),
				"km": snappedf(float(tr.get("distance_km", 0.0)), 0.1),
			}),
			t(enc_key),
		]
		if n_news > 0:
			lines.append(tp("atlas.arrival_news", n_news))
		var tone := "info" if enc == "none" else ("warning" if enc in ["road_bandits", "highwaymen", "deserters", "beast_on_kill", "ghost"] else "active")
		var c := card("atlas.trip.%d" % i, String(tr.get("to_name", "")), lines, status(tone), true)
		c["trip"] = tr.duplicate(true)
		out.append(c)
	return out


func snapshot(gait: String = "trot") -> Dictionary:
	return {
		"format": FORMAT,
		"slot": player_slot,
		"current_settlement_id": current_settlement_id(),
		"mounted": bool(session.call(&"slot_has_mount", player_slot)) if (session != null and session.has_method(&"slot_has_mount")) else false,
		"settlements": settlement_cards(gait),
		"recent_trips": recent_trips(),
	}


func _count_dungeons_by_settlement() -> Dictionary:
	var out := {}
	if session == null:
		return out
	var roster_v: Variant = session.get(&"site_dungeon_roster")
	if not (roster_v is Dictionary) or (roster_v as Dictionary).is_empty():
		return out
	var nears: Dictionary = (roster_v as Dictionary).get("near_by_site_id", {})
	for sid_k: Variant in nears.keys():
		var nr: Variant = nears[sid_k]
		if not SitePreset.known(session, player_slot, ((roster_v as Dictionary).get("plans_by_site_id", {}) as Dictionary).get(sid_k, {})):
			continue
		if nr is Dictionary:
			var nsid := int((nr as Dictionary).get("settlement_id", 0))
			if nsid > 0:
				out[nsid] = int(out.get(nsid, 0)) + 1
	return out
