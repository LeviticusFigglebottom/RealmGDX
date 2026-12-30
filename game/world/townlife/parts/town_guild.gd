class_name TownGuild
extends RefCounted
## Cloud X part "guild" (docs/cloud/x/QUARTERS_TRADE.md part 3): what the badge is worth. A town's guildhall is the hall of one
## trade of that town (its own first trade; a second hall takes the next). Who is on its roll pays less at the shops of that
## trade in that town and is paid more for what he brings there, and the hall shows him its trade's orders (lane N's
## neighbours' orders, ValleyTownHouse) and pays them better. Who is caught cheating or stealing in a house of the trade is
## struck off for a season, and its shops ask more of him.
##
## Every row whose price it moves says so with the price anybody else would have (TownLife's pages ask `skip`): nothing is
## promised that the price does not do. Numbers and words are the `guild` object of the guildhall's file.
##
## The record (PLYR town_life.parts.guild, per slot):
## A stall of his own on the square (cloud W, TownOwnTrade's pitch): where a guild has a hall, a member of any pays less for
## the place, one struck off by any pays more, and so does a stranger under the realm's charter ("only guildsmen may sell in the square");
## where the realm lets anybody sell, the hall has no say. The rent goes by how he stands now, and he is told when it moves.
##
##   rolls  "town sid|trade" -> {until (day, -1 never on it), out (day until which he is shut out, -1), told (bool)}
## Nothing falls due by itself: a year on the roll ends, he is told once, and pays again or does not.

const PART := "guild"                 # theme-lint: ok (the name of this part, in ids and saves)
const HALL := "guildhall"              # theme-lint: ok (the kind whose file has the words)
const BADGE := "guild_member"          # theme-lint: ok (the buff CT's join gives; an older save has it and no roll)

var _halls: Dictionary = {}            # sid -> {bid: trade}
var _halls_key := ""


static func cfg() -> Dictionary:
	return TownCatalog.kind(HALL).get(PART, {}) as Dictionary


static func num(key: String, dflt: int) -> int:
	return int(cfg().get(key, dflt))


static func word(key: String, v: Dictionary = {}) -> String:
	var vv := v.duplicate()
	vv["money"] = String(TownCatalog.top().get("money_word", ""))
	return TownModel.fill(String((cfg().get("words", {}) as Dictionary).get(key, "")), vv)


static func trade_name(trade: String) -> String:
	return String(((cfg().get("trades", {}) as Dictionary).get(trade, {}) as Dictionary).get("name", trade))


static func kinds_of(trade: String) -> Array:
	return ((cfg().get("trades", {}) as Dictionary).get(trade, {}) as Dictionary).get("kinds", [])


# ------------------------------------------------------------------ the record

static func rolls(s: Object, slot: int) -> Dictionary:
	var rec := TownLifeLog.of(s).part(slot, PART)
	if not (rec.get("rolls") is Dictionary):
		rec["rolls"] = {}
	return rec["rolls"]


static func roll(s: Object, slot: int, sid: String, trade: String) -> Dictionary:
	var r: Variant = rolls(s, slot).get("%s|%s" % [sid, trade], {})
	var d: Dictionary = r if r is Dictionary else {}
	return {"until": int(d.get("until", -1)), "out": int(d.get("out", -1)), "told": bool(d.get("told", false))}


static func _put(s: Object, slot: int, sid: String, trade: String, r: Dictionary) -> void:
	rolls(s, slot)["%s|%s" % [sid, trade]] = r


## 1: on the roll, -1: shut out, 0: neither.
static func standing(r: Dictionary, today: int) -> int:
	if today <= int(r["out"]):
		return -1
	return 1 if today <= int(r["until"]) else 0


# ------------------------------------------------------------------ which hall is whose

## {hall's bid: its trade} in the town `sid`: the town's own trades first, then the rest as the file has them, each only where
## a shop of it stands, and no trade twice.
func halls(tl: Object, lv: Node, sid: String) -> Dictionary:
	var key := "%d:%d" % [(lv.get(&"session") as Object).get_instance_id(), int(TownLife.today(lv))]
	if key != _halls_key:
		_halls_key = key
		_halls.clear()
	if not _halls.has(sid):
		var here: Array = (tl.call(&"businesses", lv) as Array).filter(func(b: Dictionary) -> bool: return String(b["sid"]) == sid)
		_halls[sid] = halls_in(here, (tl.call(&"town_of", lv, sid) as Dictionary).get("trades", []))
	return _halls[sid]


static func halls_in(here: Array, trades: Array) -> Dictionary:
	var order: Array = trades.filter(func(t: Variant) -> bool: return (cfg().get("trades", {}) as Dictionary).has(String(t)))
	for t: String in (cfg().get("trades", {}) as Dictionary).keys():
		if not t in order:
			order.append(t)
	order = order.filter(func(t: Variant) -> bool: return here.any(func(b: Dictionary) -> bool: return String(b["kind"]) in kinds_of(String(t))))
	var out: Dictionary = {}
	var i := 0
	for b: Dictionary in here:
		if String(b["kind"]) == HALL and i < order.size():
			out[String(b["bid"])] = String(order[i])
			i += 1
	return out


## The trades with a hall in `biz`'s town that `biz` belongs to: a hall to its own.
func trades_of(tl: Object, lv: Node, biz: Dictionary) -> Array:
	var hs := halls(tl, lv, String(biz["sid"]))
	if String(biz["kind"]) == HALL:
		return [hs[String(biz["bid"])]] if hs.has(String(biz["bid"])) else []
	return hs.values().filter(func(t: Variant) -> bool: return String(biz["kind"]) in kinds_of(String(t)))


## How he stands with the guild of `biz` (`standing`), the better of two never hiding that one has shut him out.
func stands(tl: Object, lv: Node, biz: Dictionary) -> int:
	var best := 0
	for t: String in trades_of(tl, lv, biz):
		var n := standing(roll(lv.get(&"session"), TownLife._slot(lv), String(biz["sid"]), t), int(TownLife.today(lv)))
		if n < 0:
			return -1
		best = maxi(best, n)
	return best


# ------------------------------------------------------------------ the prices (TownLife asks)

func price_bp(tl: Object, lv: Node, biz: Dictionary) -> int:
	match stands(tl, lv, biz):
		1: return -num("less_bp", 1000)
		-1: return num("more_bp", 1500)
	return 0


## What he brings is worth so much more to them, or less.
func sell_bp(tl: Object, lv: Node, biz: Dictionary) -> int:
	match stands(tl, lv, biz):
		1: return num("paid_bp", 500)
		-1: return -num("paid_less_bp", 1000)
	return 0


## Behind a row: what the badge does to this price; "" when it does nothing. `plain`: what anybody else has.
func note(tl: Object, lv: Node, biz: Dictionary, price: int, plain: int) -> String:
	if price == plain:
		return ""
	return word("for_member" if stands(tl, lv, biz) > 0 else "for_outcast", {"n": plain})


# ------------------------------------------------------------------ his own stall on the square

## The guild with a hall in the town `sid` that has its say about his stall of `kind`: {trade, how (`standing`)}, {} where no hall stands.
## The square is all the guilds': one that has struck him off comes first, then one whose roll he is on, else that of the stall's own
## trade, or the town's first.
static func pitch_guild(tl: Object, lv: Node, sid: String, kind: String) -> Dictionary:
	var g: TownGuild = (tl.get(&"handlers") as Dictionary).get(PART, null)
	var out := {}
	for t: String in (g.halls(tl, lv, sid).values() if g != null else []):
		var how := standing(roll(lv.get(&"session"), TownLife._slot(lv), sid, t), int(TownLife.today(lv)))
		if out.is_empty() or how < 0 and int(out["how"]) >= 0 or how > 0 and int(out["how"]) == 0 or how == 0 and int(out["how"]) == 0 and kind in kinds_of(t):
			out = {"trade": t, "how": how}
	return out


## The trade law of the realm the town `sid` lies in: RealmLawBook.market_law, "" for none.
static func square_law(lv: Node, sid: String) -> String:
	var s: Object = lv.get(&"session")
	var book := RealmLawBook.of(s)
	var id := TownOwnTrade.town_id(s, {"sid": sid})
	var ch: Variant = s.get(&"chronicle") if s != null else null
	if book == null or id == 0 or not (ch is Object) or ch == null:
		return ""
	for t: Dictionary in (ch as Object).call(&"get_settlements"):
		if int(t.get("id", 0)) == id:
			return book.market_law(int(t["owner"])) if int(t.get("owner", 0)) != 0 else ""
	return ""


## Why the place costs him what it does: "" (no hall in the town, or an open market), "member", "outcast", "charter" or "stranger".
static func pitch_why(tl: Object, lv: Node, sid: String, kind: String) -> String:
	var g := pitch_guild(tl, lv, sid, kind)
	if g.is_empty():
		return ""
	var law := square_law(lv, sid)
	if law != "" and law != RealmLaws.CHARTER:
		return ""
	match int(g["how"]):
		1: return "member"
		-1: return "outcast"
	return "charter" if law != "" else "stranger"


static func why_bp(why: String) -> int:
	match why:
		"member": return -num("pitch_less_bp", 2000)
		"outcast", "charter": return num("pitch_more_bp", 5000)
	return 0


static func pitch_bp(tl: Object, lv: Node, sid: String, kind: String) -> int:
	return why_bp(pitch_why(tl, lv, sid, kind))


## Behind the row that lets the place: what the guild makes of its rent, and what a member pays.
static func pitch_note(tl: Object, lv: Node, sid: String, kind: String, wealth: int) -> String:
	var why := pitch_why(tl, lv, sid, kind)
	if why == "":
		return ""
	var other := why_bp("charter" if square_law(lv, sid) == RealmLaws.CHARTER else "stranger")
	return word("pitch_" + why, {"trade": trade_name(String(pitch_guild(tl, lv, sid, kind)["trade"])), "other": TownOwnTrade.pitch_terms(wealth, other)["rent"],
		"member": TownOwnTrade.pitch_terms(wealth, why_bp("member"))["rent"]})


## Each day, before the week is reckoned: the rent of the stall `e` goes by how he stands with the guild now. He is told when it moves.
static func rerate_pitch(tl: Object, lv: Node, e: Dictionary) -> void:
	if not TownOwnTrade.is_pitch(e):
		return
	var sid := String(e["sid"])
	var why := pitch_why(tl, lv, sid, String(e["kind"]))
	var r := TownOwnTrade.rerate(e, why_bp(why))
	if r.is_empty():
		return
	var line := word("pitch_now_" + ("less" if int(r["now"]) < int(r["was"]) else "more"), {"name": String(e.get("name", "")), "n": r["now"], "was": r["was"]})
	if why in ["outcast", "charter"]:
		line += " " + pitch_note(tl, lv, sid, String(e["kind"]), int(e["wealth"]))
	tl.call(&"_toast", lv, line)
	TownBank.write_down(lv.get(&"session"), TownLife._slot(lv), word("over_title"), line)


# ------------------------------------------------------------------ at the hall

func extra_body(tl: Object, lv: Node, biz: Dictionary, _st: Dictionary) -> String:
	if String(biz["kind"]) != HALL:
		return ""
	var ts := trades_of(tl, lv, biz)
	if ts.is_empty():
		return ""
	var t := String(ts[0])
	_from_badge(lv, String(biz["sid"]), t)
	var r := roll(lv.get(&"session"), TownLife._slot(lv), String(biz["sid"]), t)
	var today := int(TownLife.today(lv))
	var shops: Array = (tl.call(&"businesses", lv) as Array).filter(func(b: Dictionary) -> bool:
		return String(b["sid"]) == String(biz["sid"]) and String(b["kind"]) in kinds_of(t)).map(func(b2: Dictionary) -> String: return String(b2["name"]))
	var said := word("whose", {"trade": trade_name(t), "shops": _list(shops.slice(0, 4))})
	match standing(r, today):
		1: said += " " + word("on_roll", {"day": _until(lv, int(r["until"]))})
		-1: said += " " + word("off_roll", {"day": TownBank.day_name(int(r["out"]))})
	return (said + " " + _of_his_stall(tl, lv, String(biz["sid"]), t)).strip_edges()


## What the hall of `trade` says of his stall on this square, "" when he has none, or another guild has the say about it.
static func _of_his_stall(tl: Object, lv: Node, sid: String, trade: String) -> String:
	var rec: Dictionary = (TownLifeLog.of(lv.get(&"session")).slot(TownLife._slot(lv))["parts"] as Dictionary).get(TownOwn.PART, {})
	var bid := TownOwnTrade.pitch_in(rec, sid)
	if bid == "":
		return ""
	var e: Dictionary = rec["owned"][bid]
	if String(pitch_guild(tl, lv, sid, String(e["kind"])).get("trade", "")) != trade:
		return ""
	var note := pitch_note(tl, lv, sid, String(e["kind"]), int(e["wealth"]))
	return (word("pitch_yours", {"name": String(e["name"]), "n": int(e["rent"])}) + " " + note).strip_edges() if note != "" else ""


## The day by name; one that lies more than half a year off is said to be next year's.
static func _until(lv: Node, day: int) -> String:
	return TownBank.day_name(day) + (" " + word("next_year") if day - int(TownLife.today(lv)) > 182 else "")


static func _list(names: Array) -> String:
	if names.size() < 2:
		return "".join(PackedStringArray(names))
	return word("and").format([", ".join(PackedStringArray(names.slice(0, -1))), names[-1]])


## A journey from before the roll: whoever wears the badge is on the roll of the first hall he comes to, for as long as it says.
static func _from_badge(lv: Node, sid: String, trade: String) -> void:
	var s: Object = lv.get(&"session")
	var slot := TownLife._slot(lv)
	var b: Dictionary = (TownLifeLog.of(s).slot(slot)["buffs"] as Dictionary).get(BADGE, {})
	if rolls(s, slot).is_empty() and not b.is_empty():
		_put(s, slot, sid, trade, {"until": floori(float(b.get("until", 0)) / 1440.0), "out": -1, "told": false})


## The hall's orders: for who is on its roll.
func extra_choices(tl: Object, lv: Node, biz: Dictionary, st: Dictionary) -> Array:
	if String(biz["kind"]) != HALL or trades_of(tl, lv, biz).is_empty() or bool(tl.call(&"banned", st)) or not bool(tl.call(&"is_open_now", lv, biz)):
		return []
	var on := stands(tl, lv, biz) > 0
	return [{"id": "service:buyer", "text": word("orders"), "enabled": on, "hint": word("orders_hint" if on else "orders_not", {"pct": num("order_bp", 1000) / 100})}]


## Those of `houses` whose wishes a hall's board shows: its own trade's; where none of them wants anything, everybody's.
func wishes(tl: Object, lv: Node, biz: Dictionary, houses: Array) -> Array:
	var ts := trades_of(tl, lv, biz)
	if String(biz["kind"]) != HALL or ts.is_empty():
		return houses
	var own := houses.filter(func(b: Dictionary) -> bool: return String(b["kind"]) in kinds_of(String(ts[0])))
	return own if not ValleyTownHouse.askers_in(own, biz).is_empty() else houses


## "join" and "dues" (the act's `handler`): the same coin and the same effects as they are written, and the roll.
func handle(tl: Object, lv: Node, biz: Dictionary, act: Dictionary, _ctx: Dictionary) -> Dictionary:
	var ts := trades_of(tl, lv, biz)
	if ts.is_empty():
		return {"ok": false, "text": "", "effects": []}
	var s: Object = lv.get(&"session")
	var slot := TownLife._slot(lv)
	var today := int(TownLife.today(lv))
	var t := String(ts[0])
	var r := roll(s, slot, String(biz["sid"]), t)
	var how := standing(r, today)
	var renew := String(act.get("id", "")) == "dues"
	if how < 0:
		return {"ok": false, "text": word("not_you", {"day": TownBank.day_name(int(r["out"]))}), "effects": []}
	if renew and how == 0:
		return {"ok": false, "text": word("not_on_it"), "effects": []}
	if not renew and how > 0:
		return {"ok": false, "text": word("on_it"), "effects": []}
	r["until"] = maxi(today, int(r["until"])) + num("dues_days", 90) if renew else today + num("join_days", 365)
	r["told"] = false
	_put(s, slot, String(biz["sid"]), t, r)
	var eff: Array = [{"coin": -int(act.get("cost", 0))}]      # theme-lint: ok (the contract's effect key)
	eff.append_array((act.get("effects", []) as Array).duplicate(true))
	return {"ok": true, "text": String(act.get("text", "")) + " " + word("joined", {"trade": trade_name(t), "day": _until(lv, int(r["until"]))}), "effects": eff}


# ------------------------------------------------------------------ who cheats

## After an act at `biz` that did not come off (TownLife.do_act): a theft in a house of the trade, or an act that is a cheat
## (`cheat` in its row), and he is off the roll. The words of it, "" when no guild minds.
func after_act(tl: Object, lv: Node, biz: Dictionary, act: Dictionary, role: String, won: Variant) -> String:
	if not (won is bool) or bool(won) or not (role == "thief" or bool(act.get("cheat", false))):
		return ""
	return _strike(lv, String(biz["sid"]), trades_of(tl, lv, biz))


## Seen lifting something from a stall in the square of the town `sid` (ValleyLawTowns.steal_from_stall): the guilds of what lies on it,
## where they have a hall there, mind it as in a house of theirs. It stands in his journal too: the watch has more to say just then.
func stall_robbed(tl: Object, lv: Node, sid: String, goods: Array) -> String:
	var ts: Array = halls(tl, lv, sid).values().filter(func(t: Variant) -> bool:
		return (((cfg().get("trades", {}) as Dictionary).get(String(t), {}) as Dictionary).get("goods", []) as Array).any(func(g: Variant) -> bool: return goods.has(g)))
	var line := _strike(lv, sid, ts)
	if line != "":
		tl.call(&"_toast", lv, line)
		TownBank.write_down(lv.get(&"session"), TownLife._slot(lv), word("over_title"), line)
	return line


## Off the roll of `trades` in the town `sid`, and shut out for a season. The words of it, "" for no trade.
func _strike(lv: Node, sid: String, trades: Array) -> String:
	var said := PackedStringArray()
	var s: Object = lv.get(&"session")
	var slot := TownLife._slot(lv)
	for t: String in trades:
		var until := int(TownLife.today(lv)) + num("out_days", 90)
		_put(s, slot, sid, t, {"until": -1, "out": until, "told": true})
		said.append(word("struck", {"trade": trade_name(t), "day": TownBank.day_name(until)}))
	if not said.is_empty():
		(TownLifeLog.of(s).slot(slot)["buffs"] as Dictionary).erase(BADGE)
	return " ".join(said)


## The morning after his year is over he is told, once.
func tick(tl: Object, lv: Node, _dt: float) -> void:
	var s: Object = lv.get(&"session")
	if s == null:
		return
	var rec := TownLifeLog.of(s).part(TownLife._slot(lv), PART)
	if not (rec.get("rolls") is Dictionary) or (rec["rolls"] as Dictionary).is_empty():
		return
	var today := int(TownLife.today(lv))
	if int(rec.get("day", -1)) == today or TownLife.hour_of(lv) < TownBank.MORNING:
		return
	rec["day"] = today
	for k: String in (rec["rolls"] as Dictionary).keys():
		var r := roll(s, TownLife._slot(lv), k.get_slice("|", 0), k.get_slice("|", 1))
		if int(r["until"]) >= 0 and today > int(r["until"]) and not bool(r["told"]):
			r["told"] = true
			(rec["rolls"] as Dictionary)[k] = r
			var line := word("over", {"trade": trade_name(k.get_slice("|", 1)), "town": TownBank._town_name(tl, lv, k.get_slice("|", 0))})
			tl.call(&"_toast", lv, line)
			TownBank.write_down(s, TownLife._slot(lv), word("over_title"), line)
