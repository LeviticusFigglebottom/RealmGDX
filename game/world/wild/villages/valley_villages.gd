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
	var zzt := Time.get_ticks_usec()
	if _doc.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_REL)
		_doc = raw if raw is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_villages.gd doc:51")
	return _doc


static func rule(key: String, dflt: Variant) -> Variant:
	var zzt := Time.get_ticks_usec()
	return (doc().get("rules", {}) as Dictionary).get(key, dflt)


static func ui(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((doc().get("ui", {}) as Dictionary).get(key, ""))


## The entry of the town stood in, {} at home or in a town with none.
static func entry(x: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := _where(x)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd entry:65")
	return entry_named(String(c["kind"])) if not c.is_empty() else (doc().get("towns", {}) as Dictionary).get(AwayTown.town_key(x), {}) as Dictionary


static func entry_named(id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (doc().get("towns", {}) as Dictionary).get(id, (doc().get("country_towns", {}) as Dictionary).get(id, {})) as Dictionary


# ------------------------------------------------------------------ the open country (T, 25 Dec: nobody met them there any more)

## With the country on he walks to the towns, and the valley is never built anew as another. The town whose ground he is on (or NEAR_M
## before it) is then the one all of this speaks of: {sid, kind, pos, key}, kept on the session; {} at home, on the road, with the
## country off. Its elder goes by its trade (villages.json `country`).
const WHERE := &"village_where"
const NEAR_M := 45.0

static func _where(x: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := AwayTown.session_of(x)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _where:82")
	return s.get_meta(WHERE, {}) as Dictionary if s != null and s.has_meta(WHERE) else {}


## The settlement all this speaks of: the country's town he is in, else the one the valley stands for.
static func sid_in(x: Object) -> int:
	var zzt := Time.get_ticks_usec()
	var c := _where(x)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd sid_in:88")
	return int(c["sid"]) if not c.is_empty() else AwayTown.sid_of(x)


static func kind_for(trade: String) -> String:
	var zzt := Time.get_ticks_usec()
	var m: Dictionary = doc().get("country", {})
	zzt = LoadTrace.zz(zzt, "valley_villages.gd kind_for:93")
	return String(m.get(trade, m.get("", "")))


func _sync_where(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _sync_where:98")
	if s == null or card_open():
		return
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _sync_where:100")
	var actor := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _sync_where:101")
	var ts := WildEncounters.towns(lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _sync_where:102")
	var got := {}
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _sync_where:103")
	if actor != null and not ts.is_empty() and not bool(lv.get(&"_in_dungeon")):
		var here := Vector2(actor.global_position.x, actor.global_position.z)
		var t := RegionPlaces.nearest(ts, here.x, here.y)
		var sid := int(t.get("settlement_id", 0))
		if sid != 0 and sid != AwayTown.home_of(s) and here.distance_to(t["pos"]) <= float(t["radius_m"]) + NEAR_M:
			got = {"sid": sid, "kind": kind_for(_trade_at(lv, t["pos"])), "pos": t["pos"], "key": "c%d" % sid}
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _sync_where:109")
	if got.is_empty():
		if s.has_meta(WHERE):
			s.remove_meta(WHERE)
	else:
		s.set_meta(WHERE, got)


static func _trade_at(lv: Node, at: Vector2) -> String:
	var zzt := Time.get_ticks_usec()
	var w := lv.get(&"world") as ValleyWorld
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _trade_at:118")
	if w == null or w.region == null or w.region.design == null:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _trade_at:120")
	for rec: Dictionary in w.region.design.settlement_recs:
		if (rec["pos"] as Vector2).distance_to(at) < 60.0:
			return String(rec["trade"])
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _trade_at:123")
	return ""


## Which town's elder stands now: the country's, or the one the valley stands for; "" at home.
static func _town(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	var c := _where(lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _town:129")
	return String(c["key"]) if not c.is_empty() else AwayTown.town_key(lv)


static func fill(t: String, v: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	for k: Variant in v:
		t = t.replace("{%s}" % String(k), str(v[k]))
	zzt = LoadTrace.zz(zzt, "valley_villages.gd fill:135")
	return t


# ------------------------------------------------------------------ the town, read from the live world

static func _session(lv: Object) -> ValleySession:
	var zzt := Time.get_ticks_usec()
	return AwayTown.session_of(lv) as ValleySession


static func _slot(lv: Object) -> int:
	var zzt := Time.get_ticks_usec()
	return int(lv.get(&"local_slot")) if lv != null and lv.get(&"local_slot") != null else 0


static func _tick(s: ValleySession) -> int:
	var zzt := Time.get_ticks_usec()
	return int(s.chronicle.call(&"get_tick")) if s != null and s.chronicle != null else 0


static func today(s: ValleySession) -> int:
	var zzt := Time.get_ticks_usec()
	return _tick(s) / TICKS_PER_DAY


static func row_of(s: ValleySession, sid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if s != null and s.chronicle != null:
		for r: Variant in s.chronicle.call(&"get_settlements"):
			if r is Dictionary and int((r as Dictionary).get("id", 0)) == sid:
				return r
	zzt = LoadTrace.zz(zzt, "valley_villages.gd row_of:161")
	return {}


static func state_of(row: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if bool(row.get("besieged", false)):
		return "siege"
	zzt = LoadTrace.zz(zzt, "valley_villages.gd state_of:167")
	if bool(row.get("famine", false)):
		return "famine"
	zzt = LoadTrace.zz(zzt, "valley_villages.gd state_of:169")
	if float(row.get("unrest", 0.0)) > float(rule("unrest_above", 0.35)):
		return "unrest"
	zzt = LoadTrace.zz(zzt, "valley_villages.gd state_of:171")
	if float(row.get("prosperity", 0.6)) < float(rule("poor_below", 0.4)):
		return "poor"
	zzt = LoadTrace.zz(zzt, "valley_villages.gd state_of:173")
	if float(row.get("prosperity", 0.6)) > float(rule("rich_above", 0.8)):
		return "rich"
	zzt = LoadTrace.zz(zzt, "valley_villages.gd state_of:175")
	return "plain"


## The town's elder: {name, first}.
static func elder(x: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var e := entry(x)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd elder:181")
	var s := _session(x)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd elder:182")
	if e.is_empty() or s == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_villages.gd elder:184")
	var sid := sid_in(s)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd elder:185")
	return AwayTown.holder(int(s.world_seed), sid, s.settlement_culture(sid), POST, String((e.get("look", {}) as Dictionary).get("sex", "m")))


## What the words of a card or a line are filled with.
static func vars_of(x: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session(x)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd vars_of:191")
	if s == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_villages.gd vars_of:193")
	var sid := sid_in(s)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd vars_of:194")
	var row := row_of(s, sid)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd vars_of:195")
	var who := elder(x)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd vars_of:196")
	var lord := ""
	zzt = LoadTrace.zz(zzt, "valley_villages.gd vars_of:197")
	var realm := ""
	zzt = LoadTrace.zz(zzt, "valley_villages.gd vars_of:198")
	for r_v: Variant in s.chronicle.call(&"get_realms") if s.chronicle != null else []:
		if int((r_v as Dictionary).get("id", 0)) == int(row.get("owner", 0)):
			lord = String((r_v as Dictionary).get("leader_name", ""))
			realm = String((r_v as Dictionary).get("name", ""))
	zzt = LoadTrace.zz(zzt, "valley_villages.gd vars_of:202")
	return {"town": s.settlement_name(sid), "home": s.settlement_name(AwayTown.home_of(s)), "elder": String(who.get("name", "")),
		"first": String(who.get("first", "")), "lord": lord if lord != "" else realm, "realm": realm, "state": state_of(row),
		"folk": keeper_name(s, sid)}


## Somebody who keeps a stall there (rules.folk_post): the same name his stall carries.
static func keeper_name(s: ValleySession, sid: int) -> String:
	var zzt := Time.get_ticks_usec()
	var d: ValleyDeeds = s.deeds as ValleyDeeds
	zzt = LoadTrace.zz(zzt, "valley_villages.gd keeper_name:210")
	var id := d.person_by_key(AwayTown.key_in(sid, String(rule("folk_post", "")))) if d != null else 0
	zzt = LoadTrace.zz(zzt, "valley_villages.gd keeper_name:211")
	return String(d.store.call(&"display_name", id)) if id != 0 else (ui("folk_country") if not _where(s).is_empty() else s.settlement_name(sid))


## The good the town is known for today, against the home town's board: {cheap: bool, good, price, home_price}. Cheap:
## the one that costs least here for what it costs at home. Else what fetches most here against home.
static func trade_of(s: ValleySession) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var home := {}
	zzt = LoadTrace.zz(zzt, "valley_villages.gd trade_of:218")
	for r: Dictionary in (s.price_board(AwayTown.home_of(s)).get("goods", []) as Array):
		home[String(r["theme_id"])] = r
	zzt = LoadTrace.zz(zzt, "valley_villages.gd trade_of:220")
	var cheap := {}
	zzt = LoadTrace.zz(zzt, "valley_villages.gd trade_of:221")
	var dear := {}
	zzt = LoadTrace.zz(zzt, "valley_villages.gd trade_of:222")
	var lo := 0.95
	zzt = LoadTrace.zz(zzt, "valley_villages.gd trade_of:223")
	var hi := 0.0
	zzt = LoadTrace.zz(zzt, "valley_villages.gd trade_of:224")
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
	zzt = LoadTrace.zz(zzt, "valley_villages.gd trade_of:235")
	return cheap if not cheap.is_empty() else dear


## The latest thing the Chronicle tells of the town, as people tell it, "" when it is silent.
static func news_of(s: ValleySession, sid: int) -> String:
	var zzt := Time.get_ticks_usec()
	var ch: Object = s.chronicle
	zzt = LoadTrace.zz(zzt, "valley_villages.gd news_of:241")
	if ch == null or not ch.has_method(&"events_since"):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_villages.gd news_of:243")
	var n := int(ch.call(&"event_count")) if ch.has_method(&"event_count") else 0
	zzt = LoadTrace.zz(zzt, "valley_villages.gd news_of:244")
	var evs: Array = ch.call(&"events_since", maxi(0, n - 1200), 0.2, false)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd news_of:245")
	for i in range(evs.size() - 1, -1, -1):
		var e: Dictionary = evs[i]
		if int(e.get("place", 0)) != sid or bool(e.get("secret", false)) or String(e.get("text", "")) == "":
			continue
		if today(s) - int(e.get("tick", 0)) / TICKS_PER_DAY > int(rule("news_max_days", 720)):
			return ""
		return ValleyPlaces.told(String(e["text"]))
	zzt = LoadTrace.zz(zzt, "valley_villages.gd news_of:252")
	return ""


# ------------------------------------------------------------------ the trouble

static func _quiet(t: Dictionary, day: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return int(t["day"]) >= 0 and day - int(t["day"]) < int(rule("rest_days", 4))


## The trouble the town would tell `slot` of today, {} in its days of quiet. The state's own first, else the plain ones
## in turn; the same one is not told twice running while there is another.
static func trouble_of(x: Object, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session(x)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd trouble_of:265")
	var e := entry(x)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd trouble_of:266")
	if s == null or e.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_villages.gd trouble_of:268")
	var sid := sid_in(s)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd trouble_of:269")
	var t := VillagesLog.of(s).town(slot, sid)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd trouble_of:270")
	if _quiet(t, today(s)):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_villages.gd trouble_of:272")
	var state := state_of(row_of(s, sid))
	zzt = LoadTrace.zz(zzt, "valley_villages.gd trouble_of:273")
	var plain: Array = []
	zzt = LoadTrace.zz(zzt, "valley_villages.gd trouble_of:274")
	for d: Dictionary in e.get("troubles", []):
		if String(d["when"]) == state and String(d["id"]) != String(t["trouble"]):
			return d
		if String(d["when"]) == "any":
			plain.append(d)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd trouble_of:279")
	if plain.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_villages.gd trouble_of:281")
	var i := int(t["done"]) % plain.size()
	zzt = LoadTrace.zz(zzt, "valley_villages.gd trouble_of:282")
	if String((plain[i] as Dictionary)["id"]) == String(t["trouble"]):
		i = (i + 1) % plain.size()
	zzt = LoadTrace.zz(zzt, "valley_villages.gd trouble_of:284")
	return plain[i]


static func trouble_by_id(e: Dictionary, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for d: Dictionary in e.get("troubles", []):
		if String(d["id"]) == id:
			return d
	zzt = LoadTrace.zz(zzt, "valley_villages.gd trouble_by_id:291")
	return {}


static func choice_by_id(d: Dictionary, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for c: Dictionary in d.get("choices", []):
		if String(c["id"]) == id:
			return c
	zzt = LoadTrace.zz(zzt, "valley_villages.gd choice_by_id:298")
	return {}


## Whether `slot` can pay for `c`: "" or the words that say why not.
func why_not(s: ValleySession, slot: int, c: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if int(c.get("cost", 0)) > _purse(s, slot):
		return ui("short_money")
	zzt = LoadTrace.zz(zzt, "valley_villages.gd why_not:305")
	if c.has("cost_good") and s.surfaces.goods_of(slot, StringName(String(c["cost_good"]))) < int(c.get("cost_n", 1)):
		return fill(ui("short_goods"), {"good_need": _good_word(String(c["cost_good"]))})
	zzt = LoadTrace.zz(zzt, "valley_villages.gd why_not:307")
	return ""


static func _good_word(good: String) -> String:
	var zzt := Time.get_ticks_usec()
	return ValleySurfaces.display_name(StringName(good)).to_lower()


static func hint_of(c: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var out: PackedStringArray = []
	zzt = LoadTrace.zz(zzt, "valley_villages.gd hint_of:316")
	if int(c.get("cost", 0)) > 0:
		out.append(fill(ui("cost_money"), {"n": int(c["cost"])}))
	zzt = LoadTrace.zz(zzt, "valley_villages.gd hint_of:318")
	if c.has("cost_good"):
		out.append(fill(ui("cost_goods"), {"n": int(c.get("cost_n", 1)), "good_need": _good_word(String(c["cost_good"]))}))
	zzt = LoadTrace.zz(zzt, "valley_villages.gd hint_of:320")
	if int(c.get("hours", 0)) > 0:
		out.append(fill(ui("cost_hours"), {"n": int(c["hours"])}))
	zzt = LoadTrace.zz(zzt, "valley_villages.gd hint_of:322")
	if int(c.get("gain", 0)) > 0:
		out.append(fill(ui("gain_money"), {"n": int(c["gain"])}))
	zzt = LoadTrace.zz(zzt, "valley_villages.gd hint_of:324")
	return " ".join(out)


static func _purse(s: ValleySession, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	if s.purse != null:
		s.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _purse:330")
	return s.surfaces.coin_of(slot)


static func _move(s: ValleySession, slot: int, coin: int, good: String, n: int) -> void:
	var zzt := Time.get_ticks_usec()
	if coin != 0:
		s.surfaces.credit_coin(slot, coin)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _move:336")
	if good != "" and n != 0:
		s.surfaces.credit_goods(slot, StringName(good), n)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _move:338")
	if s.purse != null:
		s.purse.reconcile(slot)


## Answers the trouble `tid` with `cid` for the local slot. {} when it cannot be (asked again, or not paid for).
func answer(lv: Node, tid: String, cid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd answer:345")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd answer:346")
	var d := trouble_of(lv, slot)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd answer:347")
	var c := choice_by_id(d, cid)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd answer:348")
	if s == null or String(d.get("id", "")) != tid or c.is_empty() or why_not(s, slot, c) != "":
		return {}
	zzt = LoadTrace.zz(zzt, "valley_villages.gd answer:350")
	var sid := sid_in(s)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd answer:351")
	var gain := mini(int(c.get("gain", 0)), int(rule("gain_max_cp", 14)))
	zzt = LoadTrace.zz(zzt, "valley_villages.gd answer:352")
	_move(s, slot, gain - int(c.get("cost", 0)), String(c.get("cost_good", "")), -int(c.get("cost_n", 0)))
	zzt = LoadTrace.zz(zzt, "valley_villages.gd answer:353")
	var deed := false
	zzt = LoadTrace.zz(zzt, "valley_villages.gd answer:354")
	if int(c.get("deed_grain", 0)) > 0:
		deed = bool(s.perform_deed(slot, "deliver_grain", {"advance_days": 0, "witnessed": false, "settlement_id": sid,
			"amount": int(c["deed_grain"]) * int(rule("grain_unit", 400))}).get("ok", false))
	zzt = LoadTrace.zz(zzt, "valley_villages.gd answer:357")
	VillagesLog.of(s).answer(slot, sid, tid, cid, today(s), int(c.get("regard", 0)))
	zzt = LoadTrace.zz(zzt, "valley_villages.gd answer:358")
	var hours := int(c.get("hours", 0))
	zzt = LoadTrace.zz(zzt, "valley_villages.gd answer:359")
	if hours > 0:
		ValleyLawLife.pass_minutes(lv, hours * 60)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd answer:361")
	var v := vars_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd answer:362")
	var said := fill(String(c["said"]), v)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd answer:363")
	_journal(s, slot, fill(ui("journal"), v), said)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd answer:364")
	last_outcome = {"trouble": tid, "choice": cid, "money": gain - int(c.get("cost", 0)), "goods": -int(c.get("cost_n", 0)), "hours": hours,
		"regard": int(c.get("regard", 0)), "deed": deed, "said": said}
	zzt = LoadTrace.zz(zzt, "valley_villages.gd answer:366")
	return last_outcome


## What came of the last answer, once it is time: the words, and the town's small thanks handed over. "" before, or when told.
func _tell_later(s: ValleySession, slot: int, e: Dictionary, v: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var t := VillagesLog.of(s).town(slot, sid_in(s))
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _tell_later:372")
	if bool(t["told"]) or today(s) - int(t["day"]) < int(rule("later_days", 2)):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _tell_later:374")
	t["told"] = true
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _tell_later:375")
	var c := choice_by_id(trouble_by_id(e, String(t["trouble"])), String(t["choice"]))
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _tell_later:376")
	var line := fill(String(c.get("later", "")), v)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _tell_later:377")
	var g: Dictionary = c.get("gift", {})
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _tell_later:378")
	if not g.is_empty():
		_move(s, slot, 0, String(g["good"]), int(g["n"]))
		line += "\n" + fill(ui("gift"), {"n": int(g["n"]), "good_need": _good_word(String(g["good"]))})
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _tell_later:381")
	return line


static func _journal(s: ValleySession, slot: int, title: String, body: String) -> void:
	var zzt := Time.get_ticks_usec()
	if s.surfaces.has_player(slot):
		s.surfaces.submit(slot, &"add_journal", {"kind": &"road", "title": title, "body": body})
		s.surfaces.flush()


# ------------------------------------------------------------------ the arrival

## The words of coming in: what he sees, and who to ask for. "" at home. Marks them said for this arrival.
func arrival_words(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	var e := entry(lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd arrival_words:395")
	if e.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_villages.gd arrival_words:397")
	var v := vars_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd arrival_words:398")
	_told_for = "%d" % sid_in(lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd arrival_words:399")
	return fill(String((e["arrive"] as Dictionary)[String(v["state"])]), v) + " " + fill(String(e["find"]), v)


## The one line ValleyRoadTravel's arrival card asks for.
static func arrival_of(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	var p := ValleyLife.of(lv).provider(PROVIDER) as ValleyVillages
	zzt = LoadTrace.zz(zzt, "valley_villages.gd arrival_of:405")
	return p.arrival_words(lv) if p != null else ""


# ------------------------------------------------------------------ ValleyLife provider

func elder_there(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var h := posmod(_tick(_session(lv)), TICKS_PER_DAY) / 60
	zzt = LoadTrace.zz(zzt, "valley_villages.gd elder_there:412")
	var hs: Array = rule("hours", [6, 22])
	zzt = LoadTrace.zz(zzt, "valley_villages.gd elder_there:413")
	return not entry(lv).is_empty() and h >= int(hs[0]) and h < int(hs[1])


## Where the elder stands: the town's post, moved to the nearest spot nothing solid stands on.
func post_pos(lv: Node) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var e := entry(lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd post_pos:419")
	var w: ValleyWorld = lv.get(&"world") as ValleyWorld
	zzt = LoadTrace.zz(zzt, "valley_villages.gd post_pos:420")
	if e.is_empty() or w == null or w.landscape == null:
		return Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_villages.gd post_pos:422")
	var key := "%s:%d" % [_town(lv), w.get_instance_id()]
	zzt = LoadTrace.zz(zzt, "valley_villages.gd post_pos:423")
	if _post_for == key:
		return _post_at
	zzt = LoadTrace.zz(zzt, "valley_villages.gd post_pos:425")
	var c := _where(lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd post_pos:426")
	if not c.is_empty():                                # by the middle of the town, where nothing stands
		var mid: Vector2 = c["pos"]
		if not w.ground_live_at(mid.x, mid.y):
			return Vector3.INF
		_post_at = _free_spot(w, mid + Vector2(0.0, 5.0))
		_post_for = key
		return _post_at
	zzt = LoadTrace.zz(zzt, "valley_villages.gd post_pos:433")
	var xz: Array = (e["post"] as Dictionary)["xz"]
	zzt = LoadTrace.zz(zzt, "valley_villages.gd post_pos:434")
	_post_at = _free_spot(w, Vector2(float(xz[0]), float(xz[1])))
	zzt = LoadTrace.zz(zzt, "valley_villages.gd post_pos:435")
	_post_for = key
	zzt = LoadTrace.zz(zzt, "valley_villages.gd post_pos:436")
	return _post_at


static func _free_spot(w: ValleyWorld, want: Vector2) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var space := w.get_world_3d().direct_space_state if w.is_inside_tree() else null
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _free_spot:441")
	var first := Vector3(want.x, w.ground_y_at(want.x, want.y), want.y)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _free_spot:442")
	if space == null:
		return first
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _free_spot:444")
	var q := PhysicsShapeQueryParameters3D.new()
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _free_spot:445")
	var cap := CapsuleShape3D.new()
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _free_spot:446")
	cap.radius = 0.45
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _free_spot:447")
	cap.height = 1.2
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _free_spot:448")
	q.shape = cap
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _free_spot:449")
	q.collision_mask = 1
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _free_spot:450")
	for r: float in SEARCH_M:
		for k in (1 if r == 0.0 else 8):
			var at := want + Vector2.from_angle(TAU * k / 8.0) * r
			var y := w.ground_y_at(at.x, at.y)
			q.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, y + 1.3, at.y))
			if space.intersect_shape(q, 1).is_empty():
				return Vector3(at.x, y, at.y)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _free_spot:457")
	return first


func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	if not elder_there(lv):
		return []
	zzt = LoadTrace.zz(zzt, "valley_villages.gd interact_candidates:463")
	var at := post_pos(lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd interact_candidates:464")
	var reach := float(rule("reach_m", 3.0))
	zzt = LoadTrace.zz(zzt, "valley_villages.gd interact_candidates:465")
	if not at.is_finite() or Vector2(at.x - pos.x, at.z - pos.z).length() > reach:
		return []
	zzt = LoadTrace.zz(zzt, "valley_villages.gd interact_candidates:467")
	return [{"id": CAND, "pos": Vector3(at.x, pos.y, at.z), "reach": reach, "fixed": true}]


func interact_prompt(lv: Node, _t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return fill(ui("prompt"), {"elder": String(elder(lv).get("name", ""))})


func use_interact_target(lv: Node, _t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	open_card(lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd use_interact_target:476")
	return true


func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_poll -= dt
	zzt = LoadTrace.zz(zzt, "valley_villages.gd on_valley_tick:481")
	if _poll > 0.0:
		return
	zzt = LoadTrace.zz(zzt, "valley_villages.gd on_valley_tick:483")
	_poll = POLL_S
	zzt = LoadTrace.zz(zzt, "valley_villages.gd on_valley_tick:484")
	_sync_where(lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd on_valley_tick:485")
	_sync_people(lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd on_valley_tick:486")
	_sync_body(lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd on_valley_tick:487")
	_sync_arrival(lv)


## The town's residents as Persons, once per ground built (ValleyDeeds needs the keepers and the witnesses).
func _sync_people(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	AwayTown.name_town(lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _sync_people:493")
	var ai: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _sync_people:494")
	if not AwayTown.is_away(lv) or not (ai is AiDirector) or not is_instance_valid(ai) or (ai as AiDirector).table == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _sync_people:496")
	var key := str((ai as AiDirector).get_instance_id())
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _sync_people:497")
	if key != _people_for:
		_people_for = key
		AwayTown.ensure_people(lv, (ai as AiDirector).table)


func _sync_body(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	if not StandIns.shown():
		return
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _sync_body:505")
	var want := _town(lv) if elder_there(lv) else ""
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _sync_body:506")
	var at := post_pos(lv) if want != "" else Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _sync_body:507")
	if want == _body_for or (want != "" and not at.is_finite()):
		return
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _sync_body:509")
	if _body == null or not is_instance_valid(_body):
		if want == "":
			return
		_body = StandIns.make(lv, "VillageElder")
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _sync_body:513")
	_body.clear()
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _sync_body:514")
	_body_for = want
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _sync_body:515")
	if want == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _sync_body:517")
	var e := entry(lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _sync_body:518")
	var who := {}
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _sync_body:519")
	for k: String in (e.get("look", {}) as Dictionary):
		who[StringName(k)] = StringName(String(e["look"][k]))
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _sync_body:521")
	who[&"person_seed"] = AiData.key_id("%d:%s" % [sid_in(lv), POST]) % 1000003
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _sync_body:522")
	_body.person(want, who, at, StandIns.yaw_to(at, Vector3(-53.0, at.y, -2.0) if _where(lv).is_empty() else (lv.get(&"player_actor") as Node3D).global_position), &"idle_look", StringName(String(e.get("holds", ""))))


## An arrival whose card did not say the town's words (a trip that began on the map, a meeting on the road): the gate says them.
func _sync_arrival(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var sid := str(sid_in(lv))
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _sync_arrival:528")
	var c := _where(lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _sync_arrival:529")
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
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _sync_arrival:542")
	if not AwayTown.is_away(lv):
		_told_for = sid
	elif _told_for != sid:
		if _told_for == "":                         # a journey opened here: he has been here a while
			_told_for = sid
		elif not (lv.has_method(&"_is_any_modal_open") and bool(lv.call(&"_is_any_modal_open"))):
			ValleyFirstHour.tell(lv, arrival_words(lv), "news", 6.0)


# ------------------------------------------------------------------ the card

func open_card(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	_lv = lv
	zzt = LoadTrace.zz(zzt, "valley_villages.gd open_card:555")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "VillagesCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(_on_dismissed)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd open_card:561")
	_card.bind(lv.get(&"hud_orchestrator"), _slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_villages.gd open_card:562")
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd open_card:563")
	var e := entry(lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd open_card:564")
	if s == null or e.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_villages.gd open_card:566")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd open_card:567")
	var v := vars_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd open_card:568")
	var t := VillagesLog.of(s).town(slot, sid_in(s))
	zzt = LoadTrace.zz(zzt, "valley_villages.gd open_card:569")
	var hello := fill(String((e["greet"] as Dictionary)[String(v["state"])]), v)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd open_card:570")
	if int(t["regard"]) < 0:
		hello = fill(String(e["cold"]), v)
	elif bool(t["met"]) and int(t["regard"]) > 0:
		hello = fill(String(e["warm"]), v)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd open_card:574")
	t["met"] = true
	zzt = LoadTrace.zz(zzt, "valley_villages.gd open_card:575")
	var later := _tell_later(s, slot, e, v)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd open_card:576")
	_main(hello + ("\n" + later if later != "" else ""))


func card_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _card != null and is_instance_valid(_card) and _card.is_open()


func _main(body: String) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(_lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _main:585")
	var e := entry(_lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _main:586")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _main:587")
	for k: String in ["trouble", "people", "trade", "news"]:
		choices.append({"id": "ask:" + k, "text": String(e["ask_" + k]), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _main:589")
	choices.append({"id": "leave", "text": ui("leave"), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _main:590")
	_show(s, e, body, choices)


func _show(s: ValleySession, e: Dictionary, body: String, choices: Array) -> void:
	var zzt := Time.get_ticks_usec()
	var v := vars_of(_lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _show:595")
	var facts: Array = [{"k": ui("fact_office"), "v": String(e["office"])}, {"k": ui("fact_lord"), "v": String(v["lord"])}]
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _show:596")
	var tr := trade_of(s)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _show:597")
	if not tr.is_empty():
		facts.append({"k": ui("fact_trade") if bool(tr["cheap"]) else ui("fact_dear"), "v": fill(ui("fact_trade_v"), tr.merged(v))})
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _show:599")
	_card.present({"title": String(v["elder"]), "subtitle": String(v["town"]), "body": body, "facts": facts, "choices": choices,
		"show_hints": true, "realm_material": "manuscript"})
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _show:601")
	if _lv.has_method(&"sync_modal_input_state"):
		_lv.call(&"sync_modal_input_state", true)


func _on_choice(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if _lv == null or not is_instance_valid(_lv):
		return
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _on_choice:608")
	var s := _session(_lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _on_choice:609")
	var e := entry(_lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _on_choice:610")
	if id == "leave" or s == null or e.is_empty():
		_card.dismiss()
		return
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _on_choice:613")
	var v := vars_of(_lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _on_choice:614")
	if id.begins_with("do:"):
		var parts := id.split(":")
		var res := answer(_lv, parts[1], parts[2])
		_show(s, e, String(res.get("said", e["trouble_none"])), [{"id": "ask:back", "text": ui("back"), "hint": "", "enabled": true},
			{"id": "leave", "text": ui("leave"), "hint": "", "enabled": true}])
		return
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _on_choice:620")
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
	var zzt := Time.get_ticks_usec()
	var slot := _slot(_lv)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _trouble_page:637")
	var d := trouble_of(_lv, slot)
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _trouble_page:638")
	if d.is_empty():
		_main(fill(String(e["trouble_none"]), v))
		return
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _trouble_page:641")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _trouble_page:642")
	for c: Dictionary in d["choices"]:
		var no := why_not(s, slot, c)
		choices.append({"id": "do:%s:%s" % [String(d["id"]), String(c["id"])], "text": fill(String(c["label"]), v),
			"hint": (hint_of(c) + " " + no).strip_edges(), "enabled": no == ""})
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _trouble_page:646")
	choices.append({"id": "leave", "text": ui("leave"), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_villages.gd _trouble_page:647")
	_show(s, e, fill(String(d["text"]), v), choices)


func _on_dismissed() -> void:
	var zzt := Time.get_ticks_usec()
	if _lv != null and is_instance_valid(_lv) and _lv.has_method(&"sync_modal_input_state"):
		_lv.call(&"sync_modal_input_state", true)
