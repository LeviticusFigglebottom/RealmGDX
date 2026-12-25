class_name ValleyVillages
extends RefCounted
## Cloud Y (docs/cloud/y/VILLAGES.md): the towns down the road from the waystone, each with its own reason to go, while
## the wide country is off; since 25 December in the open country's own towns as well (_sync_where). A ValleyLife provider ("villages"), per
## LivingValley and for its own player slot (lv.local_slot). At home it offers nothing.
##
##   arrival   what the traveller sees coming in, by the town's state in the live Chronicle (siege, famine, unrest,
##             poor, rich, plain), and who to ask for: a row on the arrival card (ValleyRoadTravel._present_news), else
##             a line through the one gate for notices (ValleyFirstHour.tell).
##   elder     the town's own head (woodreeve, pit-warden, ferry-elder), named from the town's culture (AwayTown.holder),
##             standing by the road in from 6 to 22: who lives there and whose land it is, what is cheap there today
##             against home (ValleySession.price_board; the stalls trade it, nothing is sold here), the Chronicle's
##             latest event of the town.
##   trouble   one at a time, by the town's state, with two or three answers: money, goods from the pack or hours of the
##             valley clock, at most rules.gain_max_cp to gain, then rules.rest_days of quiet. What came of it is told
##             from rules.later_days on, and how the town greets him follows from his regard there. Grain given in a
##             famine is the Chronicle's own relief (ValleySession.perform_deed "deliver_grain").
##
## No random draw: the names are AwayTown's, the trouble follows from the state and the count answered.
## State: VillagesLog (PLYR `villages`). Words: data/surfacing/villages.json.

const PROVIDER := "villages"
const CAND := "villages:elder"
const DATA_REL := "surfacing/villages.json"
const POST := "elder"
const STATES: Array[String] = ["siege", "famine", "unrest", "poor", "rich", "plain"]
const TICKS_PER_DAY := 1440
const POLL_S := 0.5
const SEARCH_M := [0.0, 1.5, 3.0, 4.5]

static var _doc: Dictionary = {}

var last_outcome: Dictionary = {}     # the last answer: {trouble, choice, money, goods, hours, regard, deed}
var _lv: Node = null
var _card: InteractionCardPresenter = null
var _body: StandIns = null
var _body_for := ""
var _post_for := ""
var _post_at := Vector3.INF
var _poll := 0.0
var _people_for := ""
var _told_for := ""                   # "sid:tick" whose arrival words have been said (or are on the card)


# ------------------------------------------------------------------ data

static func doc() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = doc_q152()
	ValleyLife.QE("valley_villages.doc", _qt)
	return _qr


static func doc_q152() -> Dictionary:
	if _doc.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_REL)
		_doc = raw if raw is Dictionary else {}
	return _doc


static func rule(key: String, dflt: Variant) -> Variant:
	var _qt := ValleyLife.QB()
	var _qr: Variant = rule_q152(key, dflt)
	ValleyLife.QE("valley_villages.rule", _qt)
	return _qr


static func rule_q152(key: String, dflt: Variant) -> Variant:
	return (doc().get("rules", {}) as Dictionary).get(key, dflt)


static func ui(key: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = ui_q152(key)
	ValleyLife.QE("valley_villages.ui", _qt)
	return _qr


static func ui_q152(key: String) -> String:
	return String((doc().get("ui", {}) as Dictionary).get(key, ""))


## The entry of the town stood in, {} at home or in a town with none.
static func entry(x: Object) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = entry_q152(x)
	ValleyLife.QE("valley_villages.entry", _qt)
	return _qr


static func entry_q152(x: Object) -> Dictionary:
	var c := _where(x)
	return entry_named(String(c["kind"])) if not c.is_empty() else (doc().get("towns", {}) as Dictionary).get(AwayTown.town_key(x), {}) as Dictionary


static func entry_named(id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = entry_named_q152(id)
	ValleyLife.QE("valley_villages.entry_named", _qt)
	return _qr


static func entry_named_q152(id: String) -> Dictionary:
	return (doc().get("towns", {}) as Dictionary).get(id, (doc().get("country_towns", {}) as Dictionary).get(id, {})) as Dictionary


# ------------------------------------------------------------------ the open country (T, 25 Dec: nobody met them there any more)

## With the country on he walks to the towns, and the valley is never built anew as another. The town whose ground he is on (or NEAR_M
## before it) is then the one all of this speaks of: {sid, kind, pos, key}, kept on the session; {} at home, on the road, with the
## country off. Its elder goes by its trade (villages.json `country`).
const WHERE := &"village_where"
const NEAR_M := 45.0

static func _where(x: Object) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _where_q152(x)
	ValleyLife.QE("valley_villages._where", _qt)
	return _qr


static func _where_q152(x: Object) -> Dictionary:
	var s := AwayTown.session_of(x)
	return s.get_meta(WHERE, {}) as Dictionary if s != null and s.has_meta(WHERE) else {}


## The settlement all this speaks of: the country's town he is in, else the one the valley stands for.
static func sid_in(x: Object) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = sid_in_q152(x)
	ValleyLife.QE("valley_villages.sid_in", _qt)
	return _qr


static func sid_in_q152(x: Object) -> int:
	var c := _where(x)
	return int(c["sid"]) if not c.is_empty() else AwayTown.sid_of(x)


static func kind_for(trade: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = kind_for_q152(trade)
	ValleyLife.QE("valley_villages.kind_for", _qt)
	return _qr


static func kind_for_q152(trade: String) -> String:
	var m: Dictionary = doc().get("country", {})
	return String(m.get(trade, m.get("", "")))


func _sync_where(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_sync_where_q152(lv)
	ValleyLife.QE("valley_villages._sync_where", _qt)


func _sync_where_q152(lv: Node) -> void:
	var s := _session(lv)
	if s == null or card_open():
		return
	var actor := lv.get(&"player_actor") as Node3D
	var ts := WildEncounters.towns(lv)
	var got := {}
	if actor != null and not ts.is_empty() and not bool(lv.get(&"_in_dungeon")):
		var here := Vector2(actor.global_position.x, actor.global_position.z)
		var t := RegionPlaces.nearest(ts, here.x, here.y)
		var sid := int(t.get("settlement_id", 0))
		if sid != 0 and sid != AwayTown.home_of(s) and here.distance_to(t["pos"]) <= float(t["radius_m"]) + NEAR_M:
			got = {"sid": sid, "kind": kind_for(_trade_at(lv, t["pos"])), "pos": t["pos"], "key": "c%d" % sid}
	if got.is_empty():
		if s.has_meta(WHERE):
			s.remove_meta(WHERE)
	else:
		s.set_meta(WHERE, got)


static func _trade_at(lv: Node, at: Vector2) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _trade_at_q152(lv, at)
	ValleyLife.QE("valley_villages._trade_at", _qt)
	return _qr


static func _trade_at_q152(lv: Node, at: Vector2) -> String:
	var w := lv.get(&"world") as ValleyWorld
	if w == null or w.region == null or w.region.design == null:
		return ""
	for rec: Dictionary in w.region.design.settlement_recs:
		if (rec["pos"] as Vector2).distance_to(at) < 60.0:
			return String(rec["trade"])
	return ""


## Which town's elder stands now: the country's, or the one the valley stands for; "" at home.
static func _town(lv: Node) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _town_q152(lv)
	ValleyLife.QE("valley_villages._town", _qt)
	return _qr


static func _town_q152(lv: Node) -> String:
	var c := _where(lv)
	return String(c["key"]) if not c.is_empty() else AwayTown.town_key(lv)


static func fill(t: String, v: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = fill_q152(t, v)
	ValleyLife.QE("valley_villages.fill", _qt)
	return _qr


static func fill_q152(t: String, v: Dictionary) -> String:
	for k: Variant in v:
		t = t.replace("{%s}" % String(k), str(v[k]))
	return t


# ------------------------------------------------------------------ the town, read from the live world

static func _session(lv: Object) -> ValleySession:
	var _qt := ValleyLife.QB()
	var _qr: ValleySession = _session_q152(lv)
	ValleyLife.QE("valley_villages._session", _qt)
	return _qr


static func _session_q152(lv: Object) -> ValleySession:
	return AwayTown.session_of(lv) as ValleySession


static func _slot(lv: Object) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_q152(lv)
	ValleyLife.QE("valley_villages._slot", _qt)
	return _qr


static func _slot_q152(lv: Object) -> int:
	return int(lv.get(&"local_slot")) if lv != null and lv.get(&"local_slot") != null else 0


static func _tick(s: ValleySession) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _tick_q152(s)
	ValleyLife.QE("valley_villages._tick", _qt)
	return _qr


static func _tick_q152(s: ValleySession) -> int:
	return int(s.chronicle.call(&"get_tick")) if s != null and s.chronicle != null else 0


static func today(s: ValleySession) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = today_q152(s)
	ValleyLife.QE("valley_villages.today", _qt)
	return _qr


static func today_q152(s: ValleySession) -> int:
	return _tick(s) / TICKS_PER_DAY


static func row_of(s: ValleySession, sid: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = row_of_q152(s, sid)
	ValleyLife.QE("valley_villages.row_of", _qt)
	return _qr


static func row_of_q152(s: ValleySession, sid: int) -> Dictionary:
	if s != null and s.chronicle != null:
		for r: Variant in s.chronicle.call(&"get_settlements"):
			if r is Dictionary and int((r as Dictionary).get("id", 0)) == sid:
				return r
	return {}


static func state_of(row: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = state_of_q152(row)
	ValleyLife.QE("valley_villages.state_of", _qt)
	return _qr


static func state_of_q152(row: Dictionary) -> String:
	if bool(row.get("besieged", false)):
		return "siege"
	if bool(row.get("famine", false)):
		return "famine"
	if float(row.get("unrest", 0.0)) > float(rule("unrest_above", 0.35)):
		return "unrest"
	if float(row.get("prosperity", 0.6)) < float(rule("poor_below", 0.4)):
		return "poor"
	if float(row.get("prosperity", 0.6)) > float(rule("rich_above", 0.8)):
		return "rich"
	return "plain"


## The town's elder: {name, first}.
static func elder(x: Object) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = elder_q152(x)
	ValleyLife.QE("valley_villages.elder", _qt)
	return _qr


static func elder_q152(x: Object) -> Dictionary:
	var e := entry(x)
	var s := _session(x)
	if e.is_empty() or s == null:
		return {}
	var sid := sid_in(s)
	return AwayTown.holder(int(s.world_seed), sid, s.settlement_culture(sid), POST, String((e.get("look", {}) as Dictionary).get("sex", "m")))


## What the words of a card or a line are filled with.
static func vars_of(x: Object) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = vars_of_q152(x)
	ValleyLife.QE("valley_villages.vars_of", _qt)
	return _qr


static func vars_of_q152(x: Object) -> Dictionary:
	var s := _session(x)
	if s == null:
		return {}
	var sid := sid_in(s)
	var row := row_of(s, sid)
	var who := elder(x)
	var lord := ""
	var realm := ""
	for r_v: Variant in s.chronicle.call(&"get_realms") if s.chronicle != null else []:
		if int((r_v as Dictionary).get("id", 0)) == int(row.get("owner", 0)):
			lord = String((r_v as Dictionary).get("leader_name", ""))
			realm = String((r_v as Dictionary).get("name", ""))
	return {"town": s.settlement_name(sid), "home": s.settlement_name(AwayTown.home_of(s)), "elder": String(who.get("name", "")),
		"first": String(who.get("first", "")), "lord": lord if lord != "" else realm, "realm": realm, "state": state_of(row),
		"folk": keeper_name(s, sid)}


## Somebody who keeps a stall there (rules.folk_post): the same name his stall carries.
static func keeper_name(s: ValleySession, sid: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = keeper_name_q152(s, sid)
	ValleyLife.QE("valley_villages.keeper_name", _qt)
	return _qr


static func keeper_name_q152(s: ValleySession, sid: int) -> String:
	var d: ValleyDeeds = s.deeds as ValleyDeeds
	var id := d.person_by_key(AwayTown.key_in(sid, String(rule("folk_post", "")))) if d != null else 0
	return String(d.store.call(&"display_name", id)) if id != 0 else (ui("folk_country") if not _where(s).is_empty() else s.settlement_name(sid))


## The good the town is known for today, against the home town's board: {cheap: bool, good, price, home_price}. Cheap:
## the one that costs least here for what it costs at home. Else what fetches most here against home.
static func trade_of(s: ValleySession) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = trade_of_q152(s)
	ValleyLife.QE("valley_villages.trade_of", _qt)
	return _qr


static func trade_of_q152(s: ValleySession) -> Dictionary:
	var home := {}
	for r: Dictionary in (s.price_board(AwayTown.home_of(s)).get("goods", []) as Array):
		home[String(r["theme_id"])] = r
	var cheap := {}
	var dear := {}
	var lo := 0.95
	var hi := 0.0
	for r: Dictionary in (s.price_board(sid_in(s)).get("goods", []) as Array):
		var h: Dictionary = home.get(String(r["theme_id"]), {})
		if h.is_empty() or int(h["shop_buy_cp"]) <= 0:
			continue
		var q := float(r["shop_buy_cp"]) / float(h["shop_buy_cp"])
		if q < lo:
			lo = q
			cheap = {"cheap": true, "id": String(r["theme_id"]), "good": String(r["label"]), "price": int(r["shop_buy_cp"]), "home_price": int(h["shop_buy_cp"])}
		if q > hi:
			hi = q
			dear = {"cheap": false, "id": String(r["theme_id"]), "good": String(r["label"]).to_lower(), "price": int(r["shop_sell_cp"]), "home_price": int(h["shop_sell_cp"])}
	return cheap if not cheap.is_empty() else dear


## The latest thing the Chronicle tells of the town, as people tell it, "" when it is silent.
static func news_of(s: ValleySession, sid: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = news_of_q152(s, sid)
	ValleyLife.QE("valley_villages.news_of", _qt)
	return _qr


static func news_of_q152(s: ValleySession, sid: int) -> String:
	var ch: Object = s.chronicle
	if ch == null or not ch.has_method(&"events_since"):
		return ""
	var n := int(ch.call(&"event_count")) if ch.has_method(&"event_count") else 0
	var evs: Array = ch.call(&"events_since", maxi(0, n - 1200), 0.2, false)
	for i in range(evs.size() - 1, -1, -1):
		var e: Dictionary = evs[i]
		if int(e.get("place", 0)) != sid or bool(e.get("secret", false)) or String(e.get("text", "")) == "":
			continue
		if today(s) - int(e.get("tick", 0)) / TICKS_PER_DAY > int(rule("news_max_days", 720)):
			return ""
		return ValleyPlaces.told(String(e["text"]))
	return ""


# ------------------------------------------------------------------ the trouble

static func _quiet(t: Dictionary, day: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _quiet_q152(t, day)
	ValleyLife.QE("valley_villages._quiet", _qt)
	return _qr


static func _quiet_q152(t: Dictionary, day: int) -> bool:
	return int(t["day"]) >= 0 and day - int(t["day"]) < int(rule("rest_days", 4))


## The trouble the town would tell `slot` of today, {} in its days of quiet. The state's own first, else the plain ones
## in turn; the same one is not told twice running while there is another.
static func trouble_of(x: Object, slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = trouble_of_q152(x, slot)
	ValleyLife.QE("valley_villages.trouble_of", _qt)
	return _qr


static func trouble_of_q152(x: Object, slot: int) -> Dictionary:
	var s := _session(x)
	var e := entry(x)
	if s == null or e.is_empty():
		return {}
	var sid := sid_in(s)
	var t := VillagesLog.of(s).town(slot, sid)
	if _quiet(t, today(s)):
		return {}
	var state := state_of(row_of(s, sid))
	var plain: Array = []
	for d: Dictionary in e.get("troubles", []):
		if String(d["when"]) == state and String(d["id"]) != String(t["trouble"]):
			return d
		if String(d["when"]) == "any":
			plain.append(d)
	if plain.is_empty():
		return {}
	var i := int(t["done"]) % plain.size()
	if String((plain[i] as Dictionary)["id"]) == String(t["trouble"]):
		i = (i + 1) % plain.size()
	return plain[i]


static func trouble_by_id(e: Dictionary, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = trouble_by_id_q152(e, id)
	ValleyLife.QE("valley_villages.trouble_by_id", _qt)
	return _qr


static func trouble_by_id_q152(e: Dictionary, id: String) -> Dictionary:
	for d: Dictionary in e.get("troubles", []):
		if String(d["id"]) == id:
			return d
	return {}


static func choice_by_id(d: Dictionary, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = choice_by_id_q152(d, id)
	ValleyLife.QE("valley_villages.choice_by_id", _qt)
	return _qr


static func choice_by_id_q152(d: Dictionary, id: String) -> Dictionary:
	for c: Dictionary in d.get("choices", []):
		if String(c["id"]) == id:
			return c
	return {}


## Whether `slot` can pay for `c`: "" or the words that say why not.
func why_not(s: ValleySession, slot: int, c: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = why_not_q152(s, slot, c)
	ValleyLife.QE("valley_villages.why_not", _qt)
	return _qr


func why_not_q152(s: ValleySession, slot: int, c: Dictionary) -> String:
	if int(c.get("cost", 0)) > _purse(s, slot):
		return ui("short_money")
	if c.has("cost_good") and s.surfaces.goods_of(slot, StringName(String(c["cost_good"]))) < int(c.get("cost_n", 1)):
		return fill(ui("short_goods"), {"good_need": _good_word(String(c["cost_good"]))})
	return ""


static func _good_word(good: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _good_word_q152(good)
	ValleyLife.QE("valley_villages._good_word", _qt)
	return _qr


static func _good_word_q152(good: String) -> String:
	return ValleySurfaces.display_name(StringName(good)).to_lower()


static func hint_of(c: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = hint_of_q152(c)
	ValleyLife.QE("valley_villages.hint_of", _qt)
	return _qr


static func hint_of_q152(c: Dictionary) -> String:
	var out: PackedStringArray = []
	if int(c.get("cost", 0)) > 0:
		out.append(fill(ui("cost_money"), {"n": int(c["cost"])}))
	if c.has("cost_good"):
		out.append(fill(ui("cost_goods"), {"n": int(c.get("cost_n", 1)), "good_need": _good_word(String(c["cost_good"]))}))
	if int(c.get("hours", 0)) > 0:
		out.append(fill(ui("cost_hours"), {"n": int(c["hours"])}))
	if int(c.get("gain", 0)) > 0:
		out.append(fill(ui("gain_money"), {"n": int(c["gain"])}))
	return " ".join(out)


static func _purse(s: ValleySession, slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _purse_q152(s, slot)
	ValleyLife.QE("valley_villages._purse", _qt)
	return _qr


static func _purse_q152(s: ValleySession, slot: int) -> int:
	if s.purse != null:
		s.purse.reconcile(slot)
	return s.surfaces.coin_of(slot)


static func _move(s: ValleySession, slot: int, coin: int, good: String, n: int) -> void:
	var _qt := ValleyLife.QB()
	_move_q152(s, slot, coin, good, n)
	ValleyLife.QE("valley_villages._move", _qt)


static func _move_q152(s: ValleySession, slot: int, coin: int, good: String, n: int) -> void:
	if coin != 0:
		s.surfaces.credit_coin(slot, coin)
	if good != "" and n != 0:
		s.surfaces.credit_goods(slot, StringName(good), n)
	if s.purse != null:
		s.purse.reconcile(slot)


## Answers the trouble `tid` with `cid` for the local slot. {} when it cannot be (asked again, or not paid for).
func answer(lv: Node, tid: String, cid: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = answer_q152(lv, tid, cid)
	ValleyLife.QE("valley_villages.answer", _qt)
	return _qr


func answer_q152(lv: Node, tid: String, cid: String) -> Dictionary:
	var s := _session(lv)
	var slot := _slot(lv)
	var d := trouble_of(lv, slot)
	var c := choice_by_id(d, cid)
	if s == null or String(d.get("id", "")) != tid or c.is_empty() or why_not(s, slot, c) != "":
		return {}
	var sid := sid_in(s)
	var gain := mini(int(c.get("gain", 0)), int(rule("gain_max_cp", 14)))
	_move(s, slot, gain - int(c.get("cost", 0)), String(c.get("cost_good", "")), -int(c.get("cost_n", 0)))
	var deed := false
	if int(c.get("deed_grain", 0)) > 0:
		deed = bool(s.perform_deed(slot, "deliver_grain", {"advance_days": 0, "witnessed": false, "settlement_id": sid,
			"amount": int(c["deed_grain"]) * int(rule("grain_unit", 400))}).get("ok", false))
	VillagesLog.of(s).answer(slot, sid, tid, cid, today(s), int(c.get("regard", 0)))
	var hours := int(c.get("hours", 0))
	if hours > 0:
		ValleyLawLife.pass_minutes(lv, hours * 60)
	var v := vars_of(lv)
	var said := fill(String(c["said"]), v)
	_journal(s, slot, fill(ui("journal"), v), said)
	last_outcome = {"trouble": tid, "choice": cid, "money": gain - int(c.get("cost", 0)), "goods": -int(c.get("cost_n", 0)), "hours": hours,
		"regard": int(c.get("regard", 0)), "deed": deed, "said": said}
	return last_outcome


## What came of the last answer, once it is time: the words, and the town's small thanks handed over. "" before, or when told.
func _tell_later(s: ValleySession, slot: int, e: Dictionary, v: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _tell_later_q152(s, slot, e, v)
	ValleyLife.QE("valley_villages._tell_later", _qt)
	return _qr


func _tell_later_q152(s: ValleySession, slot: int, e: Dictionary, v: Dictionary) -> String:
	var t := VillagesLog.of(s).town(slot, sid_in(s))
	if bool(t["told"]) or today(s) - int(t["day"]) < int(rule("later_days", 2)):
		return ""
	t["told"] = true
	var c := choice_by_id(trouble_by_id(e, String(t["trouble"])), String(t["choice"]))
	var line := fill(String(c.get("later", "")), v)
	var g: Dictionary = c.get("gift", {})
	if not g.is_empty():
		_move(s, slot, 0, String(g["good"]), int(g["n"]))
		line += "\n" + fill(ui("gift"), {"n": int(g["n"]), "good_need": _good_word(String(g["good"]))})
	return line


static func _journal(s: ValleySession, slot: int, title: String, body: String) -> void:
	var _qt := ValleyLife.QB()
	_journal_q152(s, slot, title, body)
	ValleyLife.QE("valley_villages._journal", _qt)


static func _journal_q152(s: ValleySession, slot: int, title: String, body: String) -> void:
	if s.surfaces.has_player(slot):
		s.surfaces.submit(slot, &"add_journal", {"kind": &"road", "title": title, "body": body})
		s.surfaces.flush()


# ------------------------------------------------------------------ the arrival

## The words of coming in: what he sees, and who to ask for. "" at home. Marks them said for this arrival.
func arrival_words(lv: Node) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = arrival_words_q152(lv)
	ValleyLife.QE("valley_villages.arrival_words", _qt)
	return _qr


func arrival_words_q152(lv: Node) -> String:
	var e := entry(lv)
	if e.is_empty():
		return ""
	var v := vars_of(lv)
	_told_for = "%d" % sid_in(lv)
	return fill(String((e["arrive"] as Dictionary)[String(v["state"])]), v) + " " + fill(String(e["find"]), v)


## The one line ValleyRoadTravel's arrival card asks for.
static func arrival_of(lv: Node) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = arrival_of_q152(lv)
	ValleyLife.QE("valley_villages.arrival_of", _qt)
	return _qr


static func arrival_of_q152(lv: Node) -> String:
	var p := ValleyLife.of(lv).provider(PROVIDER) as ValleyVillages
	return p.arrival_words(lv) if p != null else ""


# ------------------------------------------------------------------ ValleyLife provider

func elder_there(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = elder_there_q152(lv)
	ValleyLife.QE("valley_villages.elder_there", _qt)
	return _qr


func elder_there_q152(lv: Node) -> bool:
	var h := posmod(_tick(_session(lv)), TICKS_PER_DAY) / 60
	var hs: Array = rule("hours", [6, 22])
	return not entry(lv).is_empty() and h >= int(hs[0]) and h < int(hs[1])


## Where the elder stands: the town's post, moved to the nearest spot nothing solid stands on.
func post_pos(lv: Node) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = post_pos_q152(lv)
	ValleyLife.QE("valley_villages.post_pos", _qt)
	return _qr


func post_pos_q152(lv: Node) -> Vector3:
	var e := entry(lv)
	var w: ValleyWorld = lv.get(&"world") as ValleyWorld
	if e.is_empty() or w == null or w.landscape == null:
		return Vector3.INF
	var key := "%s:%d" % [_town(lv), w.get_instance_id()]
	if _post_for == key:
		return _post_at
	var c := _where(lv)
	if not c.is_empty():                                # by the middle of the town, where nothing stands
		var mid: Vector2 = c["pos"]
		if not w.ground_live_at(mid.x, mid.y):
			return Vector3.INF
		_post_at = _free_spot(w, mid + Vector2(0.0, 5.0))
		_post_for = key
		return _post_at
	var xz: Array = (e["post"] as Dictionary)["xz"]
	_post_at = _free_spot(w, Vector2(float(xz[0]), float(xz[1])))
	_post_for = key
	return _post_at


static func _free_spot(w: ValleyWorld, want: Vector2) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _free_spot_q152(w, want)
	ValleyLife.QE("valley_villages._free_spot", _qt)
	return _qr


static func _free_spot_q152(w: ValleyWorld, want: Vector2) -> Vector3:
	var space := w.get_world_3d().direct_space_state if w.is_inside_tree() else null
	var first := Vector3(want.x, w.ground_y_at(want.x, want.y), want.y)
	if space == null:
		return first
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 1.2
	q.shape = cap
	q.collision_mask = 1
	for r: float in SEARCH_M:
		for k in (1 if r == 0.0 else 8):
			var at := want + Vector2.from_angle(TAU * k / 8.0) * r
			var y := w.ground_y_at(at.x, at.y)
			q.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, y + 1.3, at.y))
			if space.intersect_shape(q, 1).is_empty():
				return Vector3(at.x, y, at.y)
	return first


func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q152(lv, pos, _fwd)
	ValleyLife.QE("valley_villages.interact_candidates", _qt)
	return _qr


func interact_candidates_q152(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	if not elder_there(lv):
		return []
	var at := post_pos(lv)
	var reach := float(rule("reach_m", 3.0))
	if not at.is_finite() or Vector2(at.x - pos.x, at.z - pos.z).length() > reach:
		return []
	return [{"id": CAND, "pos": Vector3(at.x, pos.y, at.z), "reach": reach, "fixed": true}]


func interact_prompt(lv: Node, _t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q152(lv, _t)
	ValleyLife.QE("valley_villages.interact_prompt", _qt)
	return _qr


func interact_prompt_q152(lv: Node, _t: Dictionary) -> String:
	return fill(ui("prompt"), {"elder": String(elder(lv).get("name", ""))})


func use_interact_target(lv: Node, _t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q152(lv, _t)
	ValleyLife.QE("valley_villages.use_interact_target", _qt)
	return _qr


func use_interact_target_q152(lv: Node, _t: Dictionary) -> bool:
	open_card(lv)
	return true


func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q152(lv, dt)
	ValleyLife.QE("valley_villages.on_valley_tick", _qt)


func on_valley_tick_q152(lv: Node, dt: float) -> void:
	_poll -= dt
	if _poll > 0.0:
		return
	_poll = POLL_S
	_sync_where(lv)
	_sync_people(lv)
	_sync_body(lv)
	_sync_arrival(lv)


## The town's residents as Persons, once per ground built (ValleyDeeds needs the keepers and the witnesses).
func _sync_people(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_sync_people_q152(lv)
	ValleyLife.QE("valley_villages._sync_people", _qt)


func _sync_people_q152(lv: Node) -> void:
	AwayTown.name_town(lv)
	var ai: Variant = lv.get(&"ai_director")
	if not AwayTown.is_away(lv) or not (ai is AiDirector) or not is_instance_valid(ai) or (ai as AiDirector).table == null:
		return
	var key := str((ai as AiDirector).get_instance_id())
	if key != _people_for:
		_people_for = key
		AwayTown.ensure_people(lv, (ai as AiDirector).table)


func _sync_body(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_sync_body_q152(lv)
	ValleyLife.QE("valley_villages._sync_body", _qt)


func _sync_body_q152(lv: Node) -> void:
	if not StandIns.shown():
		return
	var want := _town(lv) if elder_there(lv) else ""
	var at := post_pos(lv) if want != "" else Vector3.INF
	if want == _body_for or (want != "" and not at.is_finite()):
		return
	if _body == null or not is_instance_valid(_body):
		if want == "":
			return
		_body = StandIns.make(lv, "VillageElder")
	_body.clear()
	_body_for = want
	if want == "":
		return
	var e := entry(lv)
	var who := {}
	for k: String in (e.get("look", {}) as Dictionary):
		who[StringName(k)] = StringName(String(e["look"][k]))
	who[&"person_seed"] = AiData.key_id("%d:%s" % [sid_in(lv), POST]) % 1000003
	_body.person(want, who, at, StandIns.yaw_to(at, Vector3(-53.0, at.y, -2.0) if _where(lv).is_empty() else (lv.get(&"player_actor") as Node3D).global_position), &"idle_look", StringName(String(e.get("holds", ""))))


## An arrival whose card did not say the town's words (a trip that began on the map, a meeting on the road): the gate says them.
func _sync_arrival(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_sync_arrival_q152(lv)
	ValleyLife.QE("valley_villages._sync_arrival", _qt)


func _sync_arrival_q152(lv: Node) -> void:
	var sid := str(sid_in(lv))
	var c := _where(lv)
	if not c.is_empty():                                # the country has its own words for coming in (FC); these say who to ask for, once
		if _told_for != sid and elder_there(lv) and not (lv.has_method(&"_is_any_modal_open") and bool(lv.call(&"_is_any_modal_open"))) \
				and (lv.get(&"player_actor") as Node3D).global_position.distance_to(Vector3(c["pos"].x, (lv.get(&"player_actor") as Node3D).global_position.y, c["pos"].y)) < 60.0:
			if bool(VillagesLog.of(_session(lv)).town(_slot(lv), sid_in(lv))["met"]):
				_told_for = sid
				return
			# it is not queued: a line that waits its turn would name the elder to one who has already spoken to them
			var words := fill(String(entry(lv)["find"]), vars_of(lv))
			var fh := lv.get_node_or_null(ValleyFirstHour.NODE_NAME) as ValleyFirstHour
			if fh == null or fh.may_show(words, "news"):
				_told_for = sid
				ValleyFirstHour.tell(lv, words, "news", 6.0)
		return
	if not AwayTown.is_away(lv):
		_told_for = sid
	elif _told_for != sid:
		if _told_for == "":                         # a journey opened here: he has been here a while
			_told_for = sid
		elif not (lv.has_method(&"_is_any_modal_open") and bool(lv.call(&"_is_any_modal_open"))):
			ValleyFirstHour.tell(lv, arrival_words(lv), "news", 6.0)


# ------------------------------------------------------------------ the card

func open_card(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	open_card_q152(lv)
	ValleyLife.QE("valley_villages.open_card", _qt)


func open_card_q152(lv: Node) -> void:
	_lv = lv
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "VillagesCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(_on_dismissed)
	_card.bind(lv.get(&"hud_orchestrator"), _slot(lv))
	var s := _session(lv)
	var e := entry(lv)
	if s == null or e.is_empty():
		return
	var slot := _slot(lv)
	var v := vars_of(lv)
	var t := VillagesLog.of(s).town(slot, sid_in(s))
	var hello := fill(String((e["greet"] as Dictionary)[String(v["state"])]), v)
	if int(t["regard"]) < 0:
		hello = fill(String(e["cold"]), v)
	elif bool(t["met"]) and int(t["regard"]) > 0:
		hello = fill(String(e["warm"]), v)
	t["met"] = true
	var later := _tell_later(s, slot, e, v)
	_main(hello + ("\n" + later if later != "" else ""))


func card_open() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = card_open_q152()
	ValleyLife.QE("valley_villages.card_open", _qt)
	return _qr


func card_open_q152() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


func _main(body: String) -> void:
	var _qt := ValleyLife.QB()
	_main_q152(body)
	ValleyLife.QE("valley_villages._main", _qt)


func _main_q152(body: String) -> void:
	var s := _session(_lv)
	var e := entry(_lv)
	var choices: Array = []
	for k: String in ["trouble", "people", "trade", "news"]:
		choices.append({"id": "ask:" + k, "text": String(e["ask_" + k]), "hint": "", "enabled": true})
	choices.append({"id": "leave", "text": ui("leave"), "hint": "", "enabled": true})
	_show(s, e, body, choices)


func _show(s: ValleySession, e: Dictionary, body: String, choices: Array) -> void:
	var _qt := ValleyLife.QB()
	_show_q152(s, e, body, choices)
	ValleyLife.QE("valley_villages._show", _qt)


func _show_q152(s: ValleySession, e: Dictionary, body: String, choices: Array) -> void:
	var v := vars_of(_lv)
	var facts: Array = [{"k": ui("fact_office"), "v": String(e["office"])}, {"k": ui("fact_lord"), "v": String(v["lord"])}]
	var tr := trade_of(s)
	if not tr.is_empty():
		facts.append({"k": ui("fact_trade") if bool(tr["cheap"]) else ui("fact_dear"), "v": fill(ui("fact_trade_v"), tr.merged(v))})
	_card.present({"title": String(v["elder"]), "subtitle": String(v["town"]), "body": body, "facts": facts, "choices": choices,
		"show_hints": true, "realm_material": "manuscript"})
	if _lv.has_method(&"sync_modal_input_state"):
		_lv.call(&"sync_modal_input_state", true)


func _on_choice(id: String) -> void:
	var _qt := ValleyLife.QB()
	_on_choice_q152(id)
	ValleyLife.QE("valley_villages._on_choice", _qt)


func _on_choice_q152(id: String) -> void:
	if _lv == null or not is_instance_valid(_lv):
		return
	var s := _session(_lv)
	var e := entry(_lv)
	if id == "leave" or s == null or e.is_empty():
		_card.dismiss()
		return
	var v := vars_of(_lv)
	if id.begins_with("do:"):
		var parts := id.split(":")
		var res := answer(_lv, parts[1], parts[2])
		_show(s, e, String(res.get("said", e["trouble_none"])), [{"id": "ask:back", "text": ui("back"), "hint": "", "enabled": true},
			{"id": "leave", "text": ui("leave"), "hint": "", "enabled": true}])
		return
	match id.trim_prefix("ask:"):
		"people":
			_main(fill(String(e["people"]), v).replace(". the ", ". The "))
		"trade":
			var tr := trade_of(s)
			_main(fill(String(e["trade" if bool(tr.get("cheap", false)) else "trade_dear"]), tr.merged(v)))
		"news":
			var line := news_of(s, sid_in(s))
			_main(fill(String(e["news"]), {"event": line}) if line != "" else String(e["news_none"]))
		"trouble":
			_trouble_page(s, e, v)
		_:
			_main(fill(String((e["greet"] as Dictionary)[String(v["state"])]), v))


func _trouble_page(s: ValleySession, e: Dictionary, v: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_trouble_page_q152(s, e, v)
	ValleyLife.QE("valley_villages._trouble_page", _qt)


func _trouble_page_q152(s: ValleySession, e: Dictionary, v: Dictionary) -> void:
	var slot := _slot(_lv)
	var d := trouble_of(_lv, slot)
	if d.is_empty():
		_main(fill(String(e["trouble_none"]), v))
		return
	var choices: Array = []
	for c: Dictionary in d["choices"]:
		var no := why_not(s, slot, c)
		choices.append({"id": "do:%s:%s" % [String(d["id"]), String(c["id"])], "text": fill(String(c["label"]), v),
			"hint": (hint_of(c) + " " + no).strip_edges(), "enabled": no == ""})
	choices.append({"id": "leave", "text": ui("leave"), "hint": "", "enabled": true})
	_show(s, e, fill(String(d["text"]), v), choices)


func _on_dismissed() -> void:
	var _qt := ValleyLife.QB()
	_on_dismissed_q152()
	ValleyLife.QE("valley_villages._on_dismissed", _qt)


func _on_dismissed_q152() -> void:
	if _lv != null and is_instance_valid(_lv) and _lv.has_method(&"sync_modal_input_state"):
		_lv.call(&"sync_modal_input_state", true)
