class_name TownPledge
extends RefCounted
## Cloud X part "pledge" (docs/cloud/x/QUARTERS_TRADE.md part 2): "Leave something for coin". A thing out of his pack lies at the
## house for `days`, he has part of its worth in his hand; for the same coin he has it back. No interest and no book: after its
## day it hangs in the shop for sale for as long again, and then somebody else has it.
##
## A kind with a `pledge` object in its file does this; with `alone` only in a place where no other kind does (a village's shop
## where there is no pawnbroker). Every word and number is in the pawnbroker's object; another kind says only what differs.
##
## The thing itself never leaves the slot's ledger: it lies in an AWAY container of the house (ItemLedger.ensure_away), as in
## a chest, so a save keeps it as it is. The record (PLYR town_life.parts.pledge, per slot):
##   rows   [{iid, bid, house, town, n (copper lent), due (day), told (bool)}]
## Bounded: `most` things at once over all houses, the house's own till, and never more than a shop would pay for it
## (ItemTrade.pays), so nobody lives by what he buys and leaves.
## What he may not leave: what is another's (lent, marked, stolen), what somebody waits for (`waited_for`), and food or tools.
## Nothing here is drawn by chance.

const PART := "pledge"
const HOUSE := "pawnbroker"            # theme-lint: ok (the kind whose file has the words)
const BP := 10000
const KINDS: Array[StringName] = [&"weapon", &"shield", &"armour", &"clothing", &"curio"]      # theme-lint: ok (GearCatalog kinds, not words)
const BOX := "pledged_%d"


static func cfg_of(biz: Dictionary) -> Dictionary:
	return TownCatalog.kind(String(biz.get("kind", ""))).get(PART, {}) as Dictionary


static func num(key: String, dflt: int) -> int:
	return int((TownCatalog.kind(HOUSE).get(PART, {}) as Dictionary).get(key, dflt))


static func word(key: String, v: Dictionary = {}) -> String:
	var vv := v.duplicate()
	vv["money"] = String(TownCatalog.top().get("money_word", ""))
	return TownModel.fill(String(((TownCatalog.kind(HOUSE).get(PART, {}) as Dictionary).get("words", {}) as Dictionary).get(key, "")), vv)


# ------------------------------------------------------------------ the record

static func rows(s: Object, slot: int) -> Array:
	var rec := TownLifeLog.of(s).part(slot, PART)
	var out: Array = []
	for r_v: Variant in (rec.get("rows", []) as Array if rec.get("rows") is Array else []):
		if r_v is Dictionary:
			var r: Dictionary = r_v
			out.append({"iid": int(r.get("iid", 0)), "bid": String(r.get("bid", "")), "house": String(r.get("house", "")), "town": String(r.get("town", "")),
				"n": int(r.get("n", 0)), "due": int(r.get("due", 0)), "told": bool(r.get("told", false))})
	rec["rows"] = out
	return out


## Where a pledge stands on day `today`: "kept" (his for the coin), "sale" (it hangs in the shop), "gone".
static func stage(r: Dictionary, today: int) -> String:
	if today <= int(r["due"]):
		return "kept"
	return "sale" if today <= int(r["due"]) + num("days", 14) else "gone"


static func _box(bid: String) -> String:
	return BOX % absi(hash(bid))


# ------------------------------------------------------------------ what a thing is worth here, and whether it may be left

## "" when nobody waits for it, else the word that says who.
static func waited_for(lv: Node, slot: int, it: ItemModel) -> String:
	if String(SiteLootGrant.meta(it).get("cls", "")) == "keepsake":      # its people still look for it
		return "keepsake"
	var pr: Variant = (lv.get(&"session") as Object).get(&"progression") if lv is LivingValley else null
	var cp: CompanionParty = (pr as Object).get(&"companion_party") as CompanionParty if pr is Object else null
	for m: Dictionary in (cp.get_party(slot) if cp != null else []):
		if int((m.get("gear", {}) as Dictionary).get("item_id", 0)) == it.item_id:
			return "lent_out"
	for g_v: Variant in ((EarthWays.state(lv).shared.get("places", {}) as Dictionary).values() if lv is LivingValley else []):      # out of a grave: it can still be laid back
		if g_v is Dictionary and int((g_v as Dictionary).get("item", 0)) == it.item_id and int((g_v as Dictionary).get("by", -1)) == slot:
			return "from_grave"
	return ""


## What the house gives for it: part of its worth, never above what a shop would pay, never more than its till holds.
static func offer(it: ItemModel, shop_pays: int, till: int) -> int:
	return mini(mini(GearCatalog.price_cp(it) * num("share_bp", 5000) / BP, shop_pays), till)


## [{it, n, why, worn}] of what he carries that could be left: what lies in the pack before what he has on, the dearest first;
## behind them a few that may not be, with `why`.
func _things(lv: Node, biz: Dictionary, st: Dictionary) -> Array:
	var s: ValleySession = lv.get(&"session") as ValleySession
	var slot := TownLife._slot(lv)
	var out: Array = []
	var not_these: Array = []
	if s == null or s.m9_world == null:
		return out
	var led: ItemLedger = s.m9_world.item_ledger
	if not led.is_slot_active(slot):
		return out
	var trade := ItemTrade.open(s, slot, "market", int(String(biz["sid"]).trim_prefix("s")) if String(biz["sid"]) != TownLife.VALLEY_SID else 0)
	for it: ItemModel in led.list_items(slot):
		if led.is_away(slot, it.item_id) or not GearCatalog.kind(it) in KINDS:
			continue
		var why := trade.refuses(it)
		var wait := waited_for(lv, slot, it)
		if wait != "":
			why = word(wait)
		var n := offer(it, trade.pays(it), int(st.get("till", 0))) if why == "" else 0
		if why == "" and n < num("least", 3) or why != "" and wait == "" and not it.craft_spec.has(ValleyGear.LOAN_KEY) and not it.is_stolen():
			continue                         # what he would not think of leaving is not on the page
		(out if why == "" else not_these).append({"it": it, "n": n, "why": why, "worn": PlayerGear.of(s, slot).slot_of(it.item_id) != ""})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if bool(a["worn"]) != bool(b["worn"]):
			return bool(b["worn"])
		return int(a["n"]) > int(b["n"]) if int(a["n"]) != int(b["n"]) else (a["it"] as ItemModel).item_id < (b["it"] as ItemModel).item_id)
	return out.slice(0, num("shown", 8)) + not_these.slice(0, 3)


# ------------------------------------------------------------------ on the cards

## Whether this house takes pledges: its kind does, and with `alone` nobody else in the place does it better.
func does(tl: Object, lv: Node, biz: Dictionary) -> bool:
	var c := cfg_of(biz)
	if c.is_empty():
		return false
	return not bool(c.get("alone", false)) or not (tl.call(&"businesses", lv) as Array).any(func(b: Dictionary) -> bool:
		return String(b["sid"]) == String(biz["sid"]) and not cfg_of(b).is_empty() and not bool(cfg_of(b).get("alone", false)))


func extra_choices(tl: Object, lv: Node, biz: Dictionary, st: Dictionary) -> Array:
	if cfg_of(biz).is_empty() or bool(tl.call(&"banned", st)) or not bool(tl.call(&"is_open_now", lv, biz)) or not (lv.get(&"session") is ValleySession) or not does(tl, lv, biz):
		return []
	return [{"id": "pledge:open", "text": word("row"), "enabled": true, "hint": word("row_hint", {"days": num("days", 14)})}]


## The days up to `day` and that day by name.
static func _by(lv: Node, day: int) -> String:
	var said := TownBank.day_name(day)
	var left := day - int(TownLife.today(lv))
	return said if left < 1 else word("by_tomorrow" if left == 1 else "by_days", {"day": said, "n": left})


func _page(tl: Object, lv: Node, biz: Dictionary, extra: String) -> Dictionary:
	var s: Object = lv.get(&"session")
	var slot := TownLife._slot(lv)
	var st: Dictionary = tl.call(&"state_of", lv, biz)
	var led: ItemLedger = s.m9_world.item_ledger
	var money := TownLife.money_of(s, slot)
	var today := int(TownLife.today(lv))
	var ch: Array = []
	var facts: Array = [{"k": TownCatalog.word("fact_purse"), "v": "%d %s" % [money, String(TownCatalog.top().get("money_word", ""))]}]      # theme-lint: ok (a word's key)
	var mine := rows(s, slot)
	for r: Dictionary in mine:
		if String(r["bid"]) != String(biz["bid"]):
			continue
		var it := led.get_item(slot, int(r["iid"]))
		if it == null:
			continue
		var sale := stage(r, today) == "sale"
		var ask := maxi(int(r["n"]), GearCatalog.price_cp(it)) if sale else int(r["n"])
		var v := {"item": GearCatalog.title(it), "n": ask, "by": _by(lv, int(r["due"]))}
		facts.append({"k": GearCatalog.title(it), "v": word("fact_sale" if sale else "fact_kept", v)})
		ch.append({"id": "pledge:back:%d" % int(r["iid"]), "text": word("buy_back" if sale else "fetch", v), "enabled": money >= ask, "hint": "" if sale else word("fetch_hint" if money >= ask else "fetch_short", v)})
	var full := mine.size() >= num("most", 3)
	if not full:
		for t: Dictionary in _things(lv, biz, st):
			var it2: ItemModel = t["it"]
			ch.append({"id": "pledge:show:%d" % it2.item_id, "text": word("leave", {"item": GearCatalog.title(it2), "n": int(t["n"])}) if String(t["why"]) == "" else GearCatalog.title(it2),
				"enabled": String(t["why"]) == "", "hint": String(t["why"]) if String(t["why"]) != "" else (word("worn") if bool(t["worn"]) else "")})
	var body := word("body", {"days": num("days", 14)})
	if full:
		body = word("full", {"n": num("most", 3)})
	elif ch.is_empty():
		body = word("nothing")
	ch.append({"id": "back", "text": TownCatalog.word("back"), "enabled": true, "hint": ""})
	return tl.call(&"show_page", lv, PART, {"title": word("title", {"name": String(biz["name"])}), "subtitle": String(biz["keeper"]), "body": extra + ("\n\n" + body if extra != "" else body),
		"facts": facts, "choices": ch, "show_hints": true})


## The thing on the counter, with its coin and its day, before he lets go of it.
func _show(tl: Object, lv: Node, biz: Dictionary, t: Dictionary) -> void:
	var it: ItemModel = t["it"]
	var v := {"item": GearCatalog.title(it), "n": int(t["n"]), "worth": GearCatalog.price_cp(it), "keeper": String(biz["keeper"]).get_slice(" ", 0), "by": _by(lv, int(TownLife.today(lv)) + num("days", 14)), "days": num("days", 14)}
	tl.call(&"show_page", lv, PART, {"title": GearCatalog.title(it), "subtitle": String(biz["keeper"]), "body": word("sure", v),
		"facts": [{"k": word("fact_worth"), "v": "%d %s" % [int(v["worth"]), String(TownCatalog.top().get("money_word", ""))]}, {"k": word("fact_day"), "v": String(v["by"])}],
		"choices": [{"id": "pledge:leave:%d" % it.item_id, "text": word("leave_it", v), "enabled": true, "hint": word("leave_hint", v)},
			{"id": "pledge:open", "text": word("keep_it"), "enabled": true, "hint": ""}], "show_hints": true})


func choose(tl: Object, lv: Node, biz: Dictionary, id: String) -> Dictionary:
	var s: ValleySession = lv.get(&"session") as ValleySession
	if s == null or not does(tl, lv, biz) or not bool(tl.call(&"is_open_now", lv, biz)):
		return {"ok": false, "text": ""}
	var op := id.get_slice(":", 1)
	var iid := id.get_slice(":", 2).to_int()
	var text := ""
	var ok := true
	match op:
		"show", "leave":
			var st: Dictionary = tl.call(&"state_of", lv, biz)
			var t: Dictionary = {}
			for x: Dictionary in _things(lv, biz, st):
				if (x["it"] as ItemModel).item_id == iid and String(x["why"]) == "":
					t = x
			ok = not t.is_empty() and rows(s, TownLife._slot(lv)).size() < num("most", 3)
			if ok and op == "show":
				_show(tl, lv, biz, t)
				return {"ok": true, "text": ""}
			if ok:
				text = _leave(tl, lv, biz, st, t)
				ok = text != ""
		"back":
			text = _fetch(tl, lv, biz, iid)
			ok = text != ""
	_page(tl, lv, biz, text)
	return {"ok": ok, "text": text}


func _leave(tl: Object, lv: Node, biz: Dictionary, st: Dictionary, t: Dictionary) -> String:
	var s: ValleySession = lv.get(&"session")
	var slot := TownLife._slot(lv)
	var it: ItemModel = t["it"]
	var n := int(t["n"])
	if not bool(PlayerGear.of(s, slot).put_away(it.item_id, _box(String(biz["bid"])), {"house": String(biz["name"]), "town": String(biz.get("town", ""))}).get("ok", false)):
		return ""
	var due := int(TownLife.today(lv)) + num("days", 14)
	(TownLifeLog.of(s).part(slot, PART)["rows"] as Array).append({"iid": it.item_id, "bid": String(biz["bid"]), "house": String(biz["name"]), "town": String(biz.get("town", "")), "n": n, "due": due, "told": false})
	st["till"] = maxi(0, int(st.get("till", 0)) - n)
	TownLifeLog.of(s).set_biz(slot, String(biz["bid"]), st)
	tl.call(&"pay", lv, n)
	return word("left", {"item": GearCatalog.title(it), "n": n, "by": _by(lv, due)})


func _fetch(tl: Object, lv: Node, biz: Dictionary, iid: int) -> String:
	var s: ValleySession = lv.get(&"session")
	var slot := TownLife._slot(lv)
	var all := rows(s, slot)
	for r: Dictionary in all:
		if int(r["iid"]) != iid or String(r["bid"]) != String(biz["bid"]):
			continue
		var it := s.m9_world.item_ledger.get_item(slot, iid)
		var where := stage(r, int(TownLife.today(lv)))
		if it == null or where == "gone":
			return ""
		var ask := maxi(int(r["n"]), GearCatalog.price_cp(it)) if where == "sale" else int(r["n"])
		if TownLife.money_of(s, slot) < ask or not bool(PlayerGear.of(s, slot).take_up(iid).get("ok", false)):
			return ""
		all.erase(r)
		tl.call(&"pay", lv, -ask)
		var st: Dictionary = tl.call(&"state_of", lv, biz)
		st["till"] = int(st.get("till", 0)) + ask
		TownLifeLog.of(s).set_biz(slot, String(biz["bid"]), st)
		return word("fetched", {"item": GearCatalog.title(it), "n": ask})
	return ""


# ------------------------------------------------------------------ its day

## Once a day, in the morning: the day before he is told; when its time in the shop is over the thing is somebody else's.
func tick(tl: Object, lv: Node, _dt: float) -> void:
	var s: Object = lv.get(&"session")
	var log := TownLifeLog.of(s)
	var slot := TownLife._slot(lv)
	if not (s is ValleySession) or log == null:
		return
	var rec := log.part(slot, PART)
	if not (rec.get("rows") is Array) or (rec["rows"] as Array).is_empty():
		return
	var today := int(TownLife.today(lv))
	if int(rec.get("day", -1)) == today or TownLife.hour_of(lv) < TownBank.MORNING:
		return
	rec["day"] = today
	var led: ItemLedger = (s as ValleySession).m9_world.item_ledger
	var all := rows(s, slot)
	for r: Dictionary in all.duplicate():
		var it := led.get_item(slot, int(r["iid"]))
		if it == null or stage(r, today) == "gone":
			all.erase(r)
			if it != null:
				tl.call(&"_toast", lv, word("gone", {"item": GearCatalog.title(it), "house": String(r["house"]), "town": String(r["town"])}))
				led.remove_item(slot, int(r["iid"]))
		elif not bool(r["told"]) and today >= int(r["due"]) - 1:
			r["told"] = true
			var line := word("told" if today <= int(r["due"]) else "told_sale", {"item": GearCatalog.title(it), "house": String(r["house"]), "town": String(r["town"]), "n": int(r["n"]), "by": _by(lv, int(r["due"]))})
			tl.call(&"_toast", lv, line)
			TownBank.write_down(s, slot, String(r["house"]), line)
