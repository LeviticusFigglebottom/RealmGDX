class_name ValleyErrands
extends RefCounted
## Errands: small authored quests that data packs post on the notice board (docs/MODDING.md, B8 modding kit), and the
## town's own work (cloud MQ, docs/cloud/mq/ENDS.md).
##
## A pack's rows live in data/quests/errands.json, read through DataRoot (so the layered loader adds them); the game ships
## none there. A row carries its own words (the pack's), a goal (a market good brought to the board) and a reward (money, a
## loot hoard rolled into the player's inventory, a spell the player learns). Nothing in a row is executed.
##
## The town's work: when the world posts little that can be done, up to three rows ask for goods the town is short of, by the
## Chronicle's stock and demand (`refresh`, themes/<theme>/quests/town_work.json). They are drawn with RealmRng every few
## days, kept in ValleyQuestBoard.town_work (saved with the board), and what is handed in goes into the Chronicle's stock.
##
## The state is the player's journal: an accepted errand is a PlayerQuestLog entry (quest id ERRAND_PREFIX + row id,
## quest kind "errand"), a finished one is that entry completed. So Continue, the autosave ring and travel keep it
## with no save field of its own, and `learned_spells` is worked out from the journal.
## Per player slot; no singletons (the hoard roll is the ItemLedger's own seeded stream).

const REL := "quests/errands.json"
const ERRAND_PREFIX := "errand_"
const QUEST_KIND := "errand"
const DEFAULT_DAYS := 7
const TOWN_REL := "quests/town_work.json"
const TOWN_PREFIX := "town_"
const TICKS_PER_DAY := 1440
const STOCK_PER_UNIT := 50          # the Chronicle's stock behind one unit at the stall (ValleySession._sync_market_prices_from_chronicle)

var _session_ref: WeakRef = null
var _rows: Array = []
var _loaded := false

var session: Object:
	get:
		return _session_ref.get_ref() if _session_ref != null else null
	set(v):
		_session_ref = weakref(v) if v != null else null


func _init(p_session: Object = null) -> void:
	session = p_session


## Every errand row, in registry order (pack rows after the game's own). Rows without an id, a goal or a reward
## are skipped.
func rows() -> Array:
	if not _loaded:
		_loaded = true
		_rows.clear()
		var doc: Variant = DataRoot.load_json(REL)
		if doc is Dictionary:
			for r: Variant in (doc as Dictionary).get("errands", []):
				if r is Dictionary and String((r as Dictionary).get("id", "")) != "" \
						and (r as Dictionary).get("goal") is Dictionary and (r as Dictionary).get("reward") is Dictionary:
					_rows.append((r as Dictionary).duplicate(true))
	return _rows


func row(errand_id: String) -> Dictionary:
	for r: Dictionary in rows() + town_rows():
		if String(r["id"]) == errand_id:
			return r
	return {}


static func quest_id_of(errand_id: String) -> String:
	return ERRAND_PREFIX + errand_id


static func is_errand_quest(quest_id: String) -> bool:
	return quest_id.begins_with(ERRAND_PREFIX)


func _settlement_of(r: Dictionary) -> int:
	var s := session
	if r.has("town_id"):
		return int(r["town_id"])
	var key := String(r.get("settlement", ""))
	if key != "" and s != null and s.get(&"valley_map") != null:
		for h: Dictionary in s.valley_map.hamlets:
			if String(h.get("key", "")) == key:
				return int(h.get("settlement_id", 0))
	return int(s.active_settlement_id) if s != null else 0


## The errand as a quest record (the shape QuestDirector's quests have, so the journal and the board read it alike).
func quest_of(r: Dictionary) -> Dictionary:
	var goal: Dictionary = r["goal"]
	return {
		"quest_id": quest_id_of(String(r["id"])), "state": "active", "state_token": "open", "quest_kind": QUEST_KIND,
		"situation_kind": QUEST_KIND, "settlement_id": _settlement_of(r), "template_id": String(r["id"]),
		"surfaces": {"title": String(r.get("title", r["id"])), "notice": String(r.get("offer", "")),
			"objective": String(r.get("objective", "")), "journal_full": String(r.get("offer", r.get("objective", "")))},
		"clock": {"days_remaining": maxi(1, int(r.get("days", DEFAULT_DAYS))) if not r.has("until") else maxi(0, int(r["until"]) - _tick() / TICKS_PER_DAY), "stage": "simmer", "clock_kind": "standard"},
		"goal": {"good": String(goal.get("good", "")), "count": maxi(0, int(goal.get("count", 0)))},
	}


func _entry(slot: int, errand_id: String) -> Dictionary:
	var s := session
	if s == null or s.get(&"quest_log") == null:
		return {}
	return s.quest_log.get_entry(slot, quest_id_of(errand_id))


## The errands on the board for `slot`: those not finished, each as a quest record plus `accepted` and `ready`
## (accepted and the goal is in the player's pack). The town's own work fills the board up to its `max` beside the
## `world_n` notices the world posted; what is taken stays.
func open_for(slot: int, world_n: int = 0) -> Array:
	refresh()
	var out: Array = []
	var room := int(_rules().get("max", 0)) - world_n
	for r: Dictionary in rows() + town_rows():
		var e := _entry(slot, String(r["id"]))
		if not e.is_empty() and String(e.get("status", "")) != "active":
			continue
		if bool(r.get("town", false)):
			if int(r["town_id"]) != int(session.active_settlement_id):
				continue
			room -= 1
			if e.is_empty() and room < 0:
				continue
		var q := quest_of(r)
		q["accepted"] = not e.is_empty()
		q["ready"] = not e.is_empty() and goal_met(slot, String(r["id"]))
		out.append(q)
	return out


func goal_met(slot: int, errand_id: String) -> bool:
	var r := row(errand_id)
	var s := session
	if r.is_empty() or s == null or s.get(&"surfaces") == null or not s.surfaces.has_player(slot):
		return false
	var g: Dictionary = r["goal"]
	var good := String(g.get("good", ""))
	return good == "" or s.surfaces.goods_of(slot, StringName(good)) >= maxi(0, int(g.get("count", 0)))


func _tick() -> int:
	var s := session
	if s != null and s.get(&"chronicle") != null:
		return int(s.chronicle.call(&"get_tick"))
	return 0


## Takes the errand into `slot`'s journal. {ok, quest_id, error?}
func accept(slot: int, errand_id: String) -> Dictionary:
	var r := row(errand_id)
	if r.is_empty():
		return {"ok": false, "error": "no such errand", "quest_id": quest_id_of(errand_id)}
	var s := session
	if s == null or s.get(&"quest_log") == null:
		return {"ok": false, "error": "no session"}
	if not _entry(slot, errand_id).is_empty():
		return {"ok": false, "error": "already taken", "quest_id": quest_id_of(errand_id)}
	var ok: bool = s.quest_log.accept_quest(slot, quest_of(r), _tick())
	return {"ok": ok, "quest_id": quest_id_of(errand_id), "error": "" if ok else "the journal refused it"}


## Hands the goal in at the board: takes the goods, pays the reward money, rolls the hoard into the player's inventory,
## teaches the spell, and closes the journal entry. {ok, quest_id, pay, item_ids, spell, line, error?}
func turn_in(slot: int, errand_id: String) -> Dictionary:
	var r := row(errand_id)
	var qid := quest_id_of(errand_id)
	if r.is_empty():
		return {"ok": false, "error": "no such errand", "quest_id": qid}
	var e := _entry(slot, errand_id)
	if e.is_empty() or String(e.get("status", "")) != "active":
		return {"ok": false, "error": "not taken", "quest_id": qid}
	if not goal_met(slot, errand_id):
		return {"ok": false, "error": "goal not met", "quest_id": qid}
	var s := session
	var g: Dictionary = r["goal"]
	var good := String(g.get("good", ""))
	if good != "":
		s.surfaces.credit_goods(slot, StringName(good), -maxi(0, int(g.get("count", 0))))
	var rw: Dictionary = r["reward"]
	var pay := maxi(0, int(rw.get("pay", 0)))
	if pay > 0:
		s.surfaces.credit_coin(slot, pay)   # theme-lint: ok (ValleySurfaces API name)
	var item_ids: Array = []
	var hoard := String(rw.get("hoard", ""))
	var led: Object = s.m9_world.item_ledger if s.get(&"m9_world") != null else null
	if hoard != "" and led != null and led.is_slot_active(slot):
		var got: Dictionary = led.submit_command(slot, "add_loot_hoard", {"hoard_id": hoard,
			"lair_id": absi(RealmRng.hash_string(qid)) & 0x7FFFFFFF, "found_place": String(r.get("title", errand_id))})
		item_ids = (got.get("item_ids", []) as Array).duplicate()
	if String(rw.get("good", "")) != "":                  # a town that trades goods for goods pays in them
		s.surfaces.credit_goods(slot, StringName(String(rw["good"])), int(rw.get("count", 0)))
	if s.get(&"purse") != null:   # theme-lint: ok (ValleySession member name)
		s.purse.reconcile(slot)   # theme-lint: ok (ValleySession member name)
	if bool(r.get("town", false)) and s.get(&"quest_director") != null:      # it is in the town's stores now, by the Chronicle's own deed
		s.quest_director.deed_deliver_goods(s.chronicle, slot, int(s.active_settlement_id), good, int(g.get("count", 0)) * STOCK_PER_UNIT, s.quest_log)
	var line := String(r.get("done_line", ""))
	s.quest_log.complete_quest(slot, qid, _tick(), line)
	return {"ok": true, "quest_id": qid, "pay": pay, "item_ids": item_ids, "spell": String(rw.get("spell", "")), "line": line}


## The spells `slot` has learned from finished errands, in registry order.
func learned_spells(slot: int) -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in rows():
		var sp := String((r["reward"] as Dictionary).get("spell", ""))
		if sp == "" or out.has(sp):
			continue
		if String(_entry(slot, String(r["id"])).get("status", "")) == "completed":
			out.append(sp)
	return out


# ------------------------------------------------------------------ the town's own work

func _rules() -> Dictionary:
	return ThemeData.table(TOWN_REL).get("rules", {})


func _work() -> Dictionary:
	var s := session
	var bd: Variant = s.get(&"quest_board") if s != null else null
	return (bd as Object).get(&"town_work") if bd is Object and bd != null else {}


## The town's rows as they were drawn, in the shape of a pack's row plus {town: true, town_id, until: the day it falls due}.
func town_rows() -> Array:
	return _work().get("rows", [])


## Draws the town's work when it is due: every `period_days`, in another town, or when the Chronicle stands before the last
## draw (another save). Rows somebody has taken stay until they are done or due; an overdue one is closed in the journal.
func refresh() -> void:
	var s := session
	if s == null or s.get(&"chronicle") == null or s.get(&"quest_board") == null or not s.has_method(&"price_board") or _rules().is_empty():
		return
	var day := _tick() / TICKS_PER_DAY
	var work := _work()
	var drawn := int(work.get("day", -1))
	var town := int(s.active_settlement_id)
	var fresh := drawn >= 0 and day >= drawn and day < drawn + int(_rules()["period_days"]) and int(work.get("town_id", 0)) == town
	if fresh and int(work.get("seen", -1)) == day:
		return
	work["seen"] = day
	var keep: Array = []
	for r: Dictionary in work.get("rows", []):
		var held := false
		for slot: int in s.quest_log.slot_ids():
			if String(_entry(slot, String(r["id"])).get("status", "")) != "active":
				continue
			if day > int(r["until"]):
				s.quest_log.fail_quest(slot, quest_id_of(String(r["id"])), _tick(), String(r.get("late_line", "")))
			else:
				held = true
		if held or (fresh and day <= int(r["until"])):
			keep.append(r)
	work["rows"] = keep
	if fresh:
		return
	work["day"] = day
	work["town_id"] = town
	(work["rows"] as Array).append_array(_draw(day, keep))


## Up to `max` rows less those kept: the shorter the town is of a good, the likelier it asks for it.
func _draw(day: int, keep: Array) -> Array:
	var s := session
	var doc := ThemeData.table(TOWN_REL)
	var rules := _rules()
	var board: Dictionary = s.price_board()
	var stock := {}
	for g: Dictionary in board.get("goods", []):
		stock[String(g["theme_id"])] = g
	var defs: Array = []
	var weights: Array = []
	for cap: bool in [true, false]:                         # dear goods are asked for only when there is nothing else
		for w: Dictionary in doc.get("work", []):
			var g: Dictionary = stock.get(String(w["good"]), {})
			if g.is_empty() or keep.any(func(r: Dictionary) -> bool: return String((r["goal"] as Dictionary)["good"]) == String(w["good"])):
				continue
			var days := _days_of(g)
			if (cap and int(g["shop_buy_cp"]) > int(rules["price_max"])) or (bool(w.get("only_short", false)) and days >= int(rules["short_days"])):
				continue
			defs.append(w)
			weights.append(6.0 if days < 1 else (4.0 if days < int(rules["short_days"]) else 1.0))
		if not defs.is_empty():
			break
	var out: Array = []
	var town := int(s.active_settlement_id)
	while not defs.is_empty() and keep.size() + out.size() < int(rules["max"]):
		var i := RealmRng.pick_weighted_index(weights, int(s.world_seed), town, RealmRng.STREAM_QST_DIRECTOR, day, 700 + out.size())
		var w: Dictionary = defs[i]
		out.append(_town_row(doc, w, stock[String(w["good"])], day))
		defs.remove_at(i)
		weights.remove_at(i)
	return out


## Days the town's stock of a good lasts at its demand.
static func _days_of(g: Dictionary) -> int:
	var need := float(g["demand"])
	return int(float(g["stock"]) * 30.0 / need) if need > 0.0 else 9999


func _town_row(doc: Dictionary, w: Dictionary, g: Dictionary, day: int) -> Dictionary:
	var s := session
	var rules: Dictionary = doc["rules"]
	var words: Dictionary = doc["words"]
	var price := int(g["shop_buy_cp"])
	var n := 1
	for step: Array in rules["count_by_price"]:
		if price <= int(step[0]):
			n = int(step[1])
			break
	var cost := price * n
	var fee := maxi(int(rules["fee_min"]), cost * int(rules["fee_pct"]) / 100)
	var pay: int = cost + int(s.quest_director.scale_reward_coin(fee))  # theme-lint: ok (QuestDirector API name)
	var reward := {"pay": pay}
	var pay_words := VoiceWords.money(pay)
	if s.surfaces.get(&"exchange") != null:                 # goods for goods: the pay is food of the same worth
		var measures := clampi(ceili(float(pay) / float(maxi(1, s.surfaces.buy_price(&"grain")))), 1, 40)
		reward = {"good": "grain", "count": measures}
		pay_words = String(words["pay_goods"]).format({"n": measures})
	var days := _days_of(g)
	var unit: Array = w["unit"]
	var has := String(w["none"] if days < 1 else (w["short"] if days < int(rules["short_days"]) else w["steady"]))
	has = has.format({"days": String(words["days_one"]) if days == 1 else String(words["days_many"]).format({"n": days})})
	var ask := String(w["ask"]).format({"n": VoiceWords.count(n, String(unit[0]), String(unit[1])), "pay": pay_words})
	return {"id": "%s%d_%d_%s" % [TOWN_PREFIX, int(s.active_settlement_id) & 0xFFFF, day, String(w["id"])], "town": true, "town_id": int(s.active_settlement_id), "until": day + int(rules["term_days"]), "title": String(w["title"]),
		"offer": "%s %s %s" % [has, ask, String(words["where"])], "objective": "%s %s" % [ask, String(words["where"])], "done_line": String(w["done"]),
		"late_line": String(words["late"]), "goal": {"good": String(w["good"]), "count": n}, "reward": reward}
