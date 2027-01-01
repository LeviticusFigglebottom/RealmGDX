class_name RoadDen
extends RefCounted
## Cloud W (docs/cloud/w/CARTS_AND_DENS.md): the beasts by the home town stop its carts; he can see it, and end it. The ValleyLife
## provider "road_den". The Chronicle alone decides what is held up or lost (sys_economy.cpp road_danger); nothing here draws a lot.
##
##   told     a cart was held up or lost to beasts by the town in the last days: carters on the road say so and ask for company
##            (ask, road_line), and a cart that was lost lies broken by the road nearest the den (the interact key). From either he
##            has the goal in his journal, and the den on his map.
##   ended    he empties the den (ValleyPlaces.clear_nest): the goal is done. The town's men were there first: one notice says so.
##   after    some days on, and only when no cart has been stopped since, a carter tells him; the price of food too, if it fell. Were
##            more stopped, he is told that there is another den, further out.
##
## Per player slot; saved in the road's memory (RoadLifeLog, optional key "den", docs/SAVES.md).

const NAME := "road_den"
const PREFIX := "road_den:"
const QUEST := "road_den_"
const DOC := "surfacing/road_den.json"
const POLL_S := 1.0
const TPD := 1440
const HAZARD_BEASTS := 4            # chronicle CaravanHazard
const T_SETTLEMENT := 3
const T_PARTY := 6

static var planted_deaf := false    # tests: a carter who praises him without looking whether carts were stopped since
static var planted_unasked := false # tests: who was not asked first is never thanked, as before
static var _doc: Dictionary = {}
static var _kinds := {"CaravanDelayed": -1, "CaravanLost": -1}

var _t := 0.0
var _card: InteractionCardPresenter = null
var _card_lv: WeakRef = null
var _wreck: Dictionary = {}         # {key, node, body, pos, use}


static func doc() -> Dictionary:
	if _doc.is_empty():
		var d: Variant = DataRoot.load_json(DOC)
		_doc = d if d is Dictionary else {}
	return _doc


static func rule(k: String) -> float:
	return float((doc()["rules"] as Dictionary)[k])


static func word(k: String, a: Dictionary = {}) -> String:
	return String((doc()["words"] as Dictionary)[k]).format(a)


static func _session(lv: Node) -> ValleySession:
	return lv.get(&"session") as ValleySession if lv != null else null


static func _slot(lv: Node) -> int:
	return int(lv.get(&"local_slot"))


static func _tick(s: ValleySession) -> int:
	return int(s.chronicle.call(&"get_tick"))


static func rec(s: ValleySession, slot: int) -> Dictionary:
	return RoadLifeLog.of(s).slot(slot).get_or_add("den", {})


static func _places(lv: Node) -> ValleyPlaces:
	var vl := ValleyLife.of(lv)
	return vl.provider(ValleyPlaces.PROVIDER) as ValleyPlaces if vl != null else null


## The nest that is the town's den in the history: its id, "" when there is none.
static func nest_id(lv: Node) -> String:
	var p := _places(lv)
	for id: String in p.wn.ids if p != null else ([] as Array[String]):
		if bool(p.wn.rec(id).get("history", false)):
			return id
	return ""


# ------------------------------------------------------------------ the days

func on_valley_tick(lv: Node, dt: float) -> void:
	_t -= dt
	if _t > 0.0:
		return
	_t = POLL_S
	sync(lv)


func on_loaded(_lv: Node) -> void:
	_drop_wreck()
	_t = 0.0


func sync(lv: Node) -> void:
	var s := _session(lv)
	if s == null or s.chronicle == null or s.quest_log == null or AwayTown.is_away(s):
		_drop_wreck()
		return
	var slot := _slot(lv)
	var r := rec(s, slot)
	listen(s, r)
	var id := nest_id(lv)
	if id == "" or not r.has("ev"):
		_drop_wreck()
		return
	var p := _places(lv)
	var ns := p.nest_state(lv, id)
	var empty := p.wn.is_cleared(ns)
	if String(r.get("state", "")) == "told":
		if empty:
			_ended(lv, s, slot, r, id)
		elif int(r.get("plea", 0)) == 0:
			_mark(lv, s, slot, r, id)
	elif empty and String(r.get("state", "")) == "" and int(r.get("end", -1)) < int(r["ev"]["tick"]) and int(r.get("his", -1)) >= int(r["ev"]["tick"]) and not planted_unasked:
		r["end"] = _tick(s)                                     # he emptied it before anybody had asked him: the road is as safe, and they say so too
		r["staple"] = staple_price(s)
		r["state"] = "done"
	_stand_wreck(lv, s, r, id)


## The Chronicle's log since the last look: the last cart beasts stopped by this town.
static func listen(s: ValleySession, r: Dictionary) -> void:
	var n := int(s.chronicle.call(&"event_count"))
	var from := int(r.get("seen", n))                       # what was before him is no news
	r["seen"] = n
	if from >= n:
		return
	if int(_kinds["CaravanLost"]) < 0:
		for k: String in _kinds.keys():
			_kinds[k] = preload("res://people/people_enums.gd").EVENT_KINDS.find(StringName(k))
	var home := ValleyPlaces.home_sid(s)
	for e: Dictionary in s.chronicle.call(&"events_since", from, 0.0, false):
		var x := struck(e, home)
		if not x.is_empty():
			if String(r.get("state", "")) == "done":              # not from there any more: a town can have more dens than one
				r["state"] = "more"
			elif String(r.get("state", "")) == "said":
				r["state"] = ""
			r["ev"] = x


## {id, tick, lost, from} of an event in which beasts stopped a cart by the town `home`; {} for every other.
static func struck(e: Dictionary, home: int) -> Dictionary:
	var kind := int(e.get("kind", 0))
	var lost := kind == int(_kinds["CaravanLost"])
	if int(e.get("subkind", 0)) != HAZARD_BEASTS or not (lost or kind == int(_kinds["CaravanDelayed"])):
		return {}
	var towns: Array = (e.get("actors", []) as Array).filter(func(a: Dictionary) -> bool: return int(a["type"]) == T_SETTLEMENT)
	var near := int((towns[1] as Dictionary)["id"]) if lost and towns.size() > 1 else int(e.get("place", 0))
	if near != home or towns.is_empty():
		return {}
	return {"id": str(e["id"]), "tick": int(e["tick"]), "lost": lost, "from": str((towns[0] as Dictionary)["id"])}      # (as text: too long for a save's numbers)


static func days_since(s: ValleySession, tick: int) -> int:
	return maxi(0, _tick(s) / TPD - tick / TPD)


## Carts are in danger here now: something was stopped in the last days, and the den is full.
static func fresh(lv: Node) -> bool:
	var s := _session(lv)
	if s == null or s.chronicle == null or AwayTown.is_away(s):
		return false
	var r := rec(s, _slot(lv))
	var id := nest_id(lv)
	if id == "" or not r.has("ev") or String(r.get("state", "")) in ["done", "more", "said"]:
		return false
	return days_since(s, int(r["ev"]["tick"])) <= int(rule("fresh_days")) and not _places(lv).wn.is_cleared(_places(lv).nest_state(lv, id))


static func args(lv: Node, who := "") -> Dictionary:
	var s := _session(lv)
	var r := rec(s, _slot(lv))
	var v: Dictionary = _places(lv)._nwords(nest_id(lv))["vars"]
	var ev: Dictionary = r.get("ev", {})
	var n := days_since(s, int(ev.get("tick", 0)))
	var from := s.settlement_name(String(ev.get("from", "0")).to_int())
	return {"den": v["name"], "Den": v["Name"], "beasts": v["beasts"], "Beasts": WildPlaces.cap(String(v["beasts"])), "who": who, "from": from, "From": from,
		"home": s.settlement_name(ValleyPlaces.home_sid(s)), "ago": word("ago_%s" % (str(n) if n < 2 else "n"), {"days": VoiceWords.count(n, "day")})}


# ------------------------------------------------------------------ what is said

## The carter whose cart he has stopped: asks for company past the place, or tells how it ended. "" when there is nothing.
static func ask(lv: Node, who: String) -> String:
	var told := _after(lv, who)
	if told != "" or not fresh(lv):
		return told
	var ev: Dictionary = rec(_session(lv), _slot(lv))["ev"]
	begin(lv, "journal_told", who)
	return word("ask_lost" if bool(ev["lost"]) else "ask_held", args(lv, who))


## Whoever is met on the road and asked for news: once each time a cart was stopped.
static func road_line(lv: Node, who: String) -> String:
	var told := _after(lv, who)
	if told != "" or not fresh(lv):
		return told
	var r := rec(_session(lv), _slot(lv))
	if String(r.get("line", "")) == String(r["ev"]["id"]):
		return ""
	r["line"] = r["ev"]["id"]
	begin(lv, "journal_told", who)
	return word("road_lost" if bool(r["ev"]["lost"]) else "road_held", args(lv, who))


## Days after he emptied it, once, and only if it is so.
static func _after(lv: Node, who: String) -> String:
	var s := _session(lv)
	if s == null or s.chronicle == null or AwayTown.is_away(s):
		return ""
	var r := rec(s, _slot(lv))
	if String(r.get("state", "")) == "more" and not planted_deaf:
		r["state"] = ""
		return word("after_more", args(lv, who))
	if String(r.get("state", "")) != "done":
		return ""
	var n := days_since(s, int(r["end"]))
	if n < int(rule("quiet_days")) or n > int(rule("tell_days")):
		return ""
	if not planted_deaf:
		listen(s, r)
		if String(r["state"]) != "done":
			return _after(lv, who)
	r["state"] = "said"
	var out := word("after", args(lv, who).merged({"days": WildPlaces.cap(VoiceWords.count(n, "day"))}))
	var now := staple_price(s)
	if now > 0 and now < int(r.get("staple", 0)):
		out += word("after_cheaper", {"now": VoiceWords.money(now), "was": VoiceWords.money(int(r["staple"]))})
	return out


## What the staple food is asked for at home today, in coppers.
static func staple_price(s: ValleySession) -> int:
	for g: Dictionary in s.price_board(ValleyPlaces.home_sid(s)).get("goods", []):
		if String(g.get("theme_id", "")) == String(doc()["staple"]):
			return int(g.get("shop_buy_cp", 0))
	return 0


# ------------------------------------------------------------------ the goal

static func begin(lv: Node, journal: String, who := "") -> void:
	var s := _session(lv)
	var slot := _slot(lv)
	var r := rec(s, slot)
	if String(r.get("state", "")) in ["told", "done", "more"]:
		return
	r["state"] = "told"
	r["qid"] = QUEST + String(r["ev"]["id"])
	r["plea"] = int(PleaBook.of(s).runs(slot).values().any(func(q: Dictionary) -> bool: return String(q["scene"]) == "threat_wolves" and String(q["state"]) == "asked"))
	if int(r["plea"]) == 1:                  # a notice has given him these beasts already: one goal, not two
		return
	var a := args(lv, who)
	s.quest_log.accept_quest(slot, {"quest_id": r["qid"], "state": "active", "state_token": "open", "quest_kind": "story", "settlement_id": ValleyPlaces.home_sid(s),
		"settlement_name": a["home"], "giver_name": who, "player_linked": true,
		"surfaces": {"title": word("title"), "objective": word("objective", a), "journal_full": word(journal, a)}}, _tick(s))
	s.quest_log.set_task(slot, r["qid"], {"aim": word("objective", a), "who": who, "why": word("why", a), "scale": PlayerQuestLog.SCALE_TOWN, "gain": word("gain")})
	_mark(lv, s, slot, r, nest_id(lv))


static func _mark(lv: Node, s: ValleySession, slot: int, r: Dictionary, id: String) -> void:
	var mk := MapKnowledge.of(s)
	if mk.mark_of(slot, String(r["qid"])).is_empty():
		mk.mark(slot, {"id": r["qid"], "kind": "story", "pos": _places(lv).pos_of(lv, id), "words": word("pin", args(lv)), "source": NAME, "state": "known", "tick": _tick(s)})


static func _ended(lv: Node, s: ValleySession, slot: int, r: Dictionary, id: String) -> void:
	var a := args(lv)
	var his := int(r.get("his", -1)) >= int(r["ev"]["tick"])
	r["end"] = _tick(s)
	r["staple"] = staple_price(s)
	r["state"] = "done" if his else "said"
	if int(r.get("plea", 0)) == 1:
		return
	if his:
		s.quest_log.complete_quest(slot, String(r["qid"]), _tick(s), word("done", a))
	else:
		s.quest_log.mark_moot(slot, String(r["qid"]), _tick(s), "others", word("others", a))
		ValleyFirstHour.tell(lv, word("others", a), "story")
	MapKnowledge.of(s).confirm(slot, String(r["qid"]), "faded", "", _tick(s))


## ValleyPlaces.clear_nest: he emptied it himself.
static func by_him(s: ValleySession, slot: int) -> void:
	rec(s, slot)["his"] = _tick(s)


## QuestWhere: the den; INF when nobody can say.
static func quest_at(lv: Node, slot: int, qid: String) -> Vector3:
	var r := rec(_session(lv), slot)
	var id := nest_id(lv)
	if id == "" or String(r.get("qid", "")) != qid or AwayTown.is_away(_session(lv)):
		return Vector3.INF
	return _places(lv).pos_of(lv, id)


# ------------------------------------------------------------------ the broken cart

## By the road nearest the den, out of the town; the place is kept with the event.
func _stand_wreck(lv: Node, s: ValleySession, r: Dictionary, id: String) -> void:
	var ev: Dictionary = r["ev"]
	if bool(ev["lost"]) and String((r.get("wreck", {}) as Dictionary).get("ev", "")) != String(ev["id"]):
		var spot := wreck_spot(lv, _places(lv).pos_of(lv, id))
		if not spot.is_empty():
			r["wreck"] = spot.merged({"ev": ev["id"], "tick": int(ev["tick"]), "from": ev["from"]})
	var w: Dictionary = r.get("wreck", {})
	if w.is_empty() or days_since(s, int(w["tick"])) > int(rule("wreck_days")):
		_drop_wreck()
		return
	var gp := ValleyGroundedProps.of(lv)
	var key := "%s:%d" % [w["ev"], gp.get_instance_id() if gp != null else 0]
	if gp == null or (String(_wreck.get("key", "")) == key and is_instance_valid(_wreck["body"])):
		return
	_drop_wreck()
	var pos := Vector3(float(w["x_mm"]), float(w["y_mm"]), float(w["z_mm"])) / 1000.0
	if gp.world.ground_moved_since(pos.x, pos.z):
		pos.y = gp.world.terrain_y_at(pos.x, pos.z)
	var b := Basis(Vector3.UP, float(w["yaw_mrad"]) / 1000.0)
	_wreck = {"key": key, "pos": pos, "use": pos + b * ValleyGroundedProps.use_local(String(doc()["prop"])), "node": null,
		"body": gp._make_body("DenCartBody", String(doc()["prop"]), Transform3D(b, pos))}
	if gp.visuals:
		_wreck["node"] = gp._make_node("DenCart", String(doc()["prop"]), Transform3D(b, pos))


static func wreck_spot(lv: Node, den: Vector3) -> Dictionary:
	var rl := ValleyLife.of(lv).provider("roadlife") as RoadLife
	var gp := ValleyGroundedProps.of(lv)
	if rl == null or gp == null:
		return {}
	var d := Vector2(den.x, den.z)
	var best := {}
	var best_d := INF
	for rid: String in rl.roads(lv):
		var road: Dictionary = rl.roads(lv)[rid]
		if bool(road.get("region", false)):
			continue
		var at := float(road["s0"])
		while at < float(road["s1"]):
			var q := rl.road_point(road, at)
			var p: Vector2 = q["p"]
			var m := p.distance_to(d)
			if m < best_d and m > rule("from_den_m") and p.length() > rule("from_town_m"):
				best_d = m
				best = q
			at += 4.0
	if best.is_empty():
		return {}
	var dir: Vector2 = best["d"]
	var side := Vector2(-dir.y, dir.x)
	var off: Vector2 = best["p"] + side * (0.8 if side.dot(d - (best["p"] as Vector2)) > 0.0 else -0.8)      # on the den's side of the middle
	var pos := Vector3(off.x, 0.0, off.y)
	return gp._wreck_spot({"pos": pos, "traffic_id": -1}, [{"id": -1, "pos": pos, "yaw": atan2(dir.x, dir.y)}])


func _drop_wreck() -> void:
	for k: String in ["node", "body"]:
		var n: Variant = _wreck.get(k, null)
		if n is Node and is_instance_valid(n):
			(n as Node).queue_free()
	_wreck = {}


func wreck_at() -> Dictionary:
	return _wreck


func interact_candidates(_lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	if _wreck.is_empty():
		return []
	var u: Vector3 = _wreck["use"]
	if Vector2(u.x - pos.x, u.z - pos.z).length() > rule("reach_m") + 0.5:
		return []
	return [{"id": PREFIX + "wreck", "pos": u, "reach": rule("reach_m"), "fixed": true}]


func interact_prompt(_lv: Node, _t_: Dictionary) -> String:
	return word("wreck_prompt")


func use_interact_target(lv: Node, _t_: Dictionary) -> bool:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "RoadDenCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(_on_dismissed)
	_card_lv = weakref(lv)
	_card.bind(lv.get(&"hud_orchestrator"), _slot(lv))
	_card.present(card_spec(lv))
	lv.call(&"sync_modal_input_state", true)
	return true


static func card_spec(lv: Node) -> Dictionary:
	var s := _session(lv)
	var from := s.settlement_name(String(rec(s, _slot(lv))["wreck"]["from"]).to_int())
	var a := args(lv).merged({"from": from, "From": from}, true)
	var live := not _places(lv).wn.is_cleared(_places(lv).nest_state(lv, nest_id(lv)))
	var rows: Array = [{"id": "leave", "text": word("wreck_leave"), "hint": "", "enabled": true}]
	if live:
		rows.push_front({"id": "follow", "text": word("wreck_follow"), "hint": word("wreck_follow_hint", a), "enabled": true})
	return {"title": word("wreck_title"), "subtitle": "", "body": word("wreck_body" if live else "wreck_body_after", a), "choices": rows, "show_hints": true, "realm_material": String(doc()["skin"])}


func _on_choice(id: String) -> void:
	var lv := _card_lv.get_ref() as Node if _card_lv != null else null
	if lv != null and id == "follow":
		begin(lv, "journal_wreck")
	_card.dismiss()


func _on_dismissed() -> void:
	var lv := _card_lv.get_ref() as Node if _card_lv != null else null
	if lv != null:
		lv.call(&"sync_modal_input_state", false)
