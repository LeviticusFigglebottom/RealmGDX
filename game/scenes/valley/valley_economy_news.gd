class_name ValleyEconomyNews
extends RefCounted
## Lane M (economy felt in live play; docs/cloud/m/REACH.md §1): the Chronicle's economy as the player meets it in
## the Living Valley, on the LivingClock's own signals (living_clock.gd is not edited):
##   - prices with reasons: each good's change since yesterday (the Chronicle's price at the last midnight against
##     today's), its smoothed price and a cause line from the price board's `last_shock_event` (the Chronicle's own
##     event text, through `why`), for the Market page and the dialogue's Prices topic;
##   - caravans late or never: ETA = Party.arrive - now on the meet card and in the book; arrivals found by diffing
##     the valley's caravan Parties at each midnight (OP_CARAVAN_ARRIVE emits no event) and told through the
##     NoticeFeed of every player slot;
##   - small economy news: PriceShock and Famine events BELOW the clock's notice floor (the clock surfaces those at
##     or above it) at the valley's settlements, with the price numbers, to the NoticeFeed and as rumours;
##   - the road (SIM_CONTRACT §20.11, only while a player is joined): the Chronicle's CaravanDelayed events (weather,
##     a host at war, brigands, beasts; N whole days, place = the town nearest) and road raids (CaravanLost with a
##     hazard subkind; actor 1 = the town it was lost near) of the valley's caravans are told at midnight as "held up
##     near X by Y: N days late" / "lost on the road near X", and an arrival after a hold-up says "late by N days
##     because ...".
## Presentation only: reads the Chronicle (prices, get_active_caravans, events_since, why_events, get_settlements),
## never changes it, draws nothing. Per player slot (NoticeFeed / quest log slots); no singletons.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const _ChronicleFormat = preload("res://core/chronicle_format.gd")
const _PeopleEnums = preload("res://people/people_enums.gd")

const TICKS_PER_DAY := 1440
## The LivingClock's default notice floor (living_clock.gd DEFAULT_MIN_NOTICE_IMPORTANCE); the bound clock's own
## `min_notice_importance` is read live when there is one.
const DEFAULT_NOTICE_FLOOR := 0.3
## The lowest importance the Chronicle gives an economy event (sys_economy.cpp PriceShock 0.15): the floor of the
## events_since read, so the per-step read stays small.
const NEWS_MIN_IMPORTANCE := 0.15
const NEWS_KINDS: Array[String] = ["PriceShock", "Famine"]  # l10n: ok (kinds of events, as the Chronicle files them)
## A trend under this (percent) shows as steady ("–").
const STEADY_PCT := 1.0
## Caravan arrivals are told under this entry (no channels.json EventKind: the Chronicle emits no arrival event).
const ARRIVAL_ENTRY_KEY := "event.CaravanArrived"
const ARRIVAL_ENTRY := {
	"channels": ["rumour", "price_board", "news_on_arrival", "on_screen_notice"],
	"urgency": "now",
	"toast_when": "valley.economy_news.you_are_in_near_or_travelling",
}
## Hold-ups and losses on the road are told under this entry (the Chronicle's CaravanDelayed is under the notice
## floor; a road raid's CaravanLost the clock tells in its own words, this one names the road).
const ROAD_ENTRY_KEY := "event.CaravanRoad"
const ROAD_ENTRY := {
	"channels": ["rumour", "price_board", "news_on_arrival", "on_screen_notice"],
	"urgency": "now",
	"toast_when": "valley.economy_news.you_are_in_near_or_travelling",
}
## CaravanHazard (chronicle/src/core_tokens.h): EK_CARAVAN_DELAYED.subkind and a road raid's EK_CARAVAN_LOST.subkind.
const HAZARD_WEATHER := 1
const HAZARD_WAR := 2
const HAZARD_BANDITS := 3
const HAZARD_BEASTS := 4
## Cloud WE (SIM_CONTRACT §20.18): the weather that really lay on the roads round the player.
const HAZARD_MUD := 5
const HAZARD_SNOW := 6
const HAZARD_STORM := 7
const HAZARD_PASS_SHUT := 8
## The weather a hold-up FAR from any player is put down to, by season (nobody here saw that sky) (0 spring, 1 summer, 2 autumn, 3 winter; 90-day seasons).
const SEASON_WEATHER := ["valley.economy_news.mud_on_the_road", "valley.economy_news.summer_storms", "valley.economy_news.autumn_rains", "valley.economy_news.snow"]

const T_PERSON := 1                      # Chronicle ids.h

signal day_news(summary: Dictionary)

var session: ValleySession = null
var clock: Object = null

var _event_cursor := 0
var _ch_iid := 0
var _pending_news: Array[Dictionary] = []
## Price snapshots: [{day, tick, prices: {sid: {theme_id: {price, cp}}}}], newest last, at most two distinct days.
var _snaps: Array[Dictionary] = []
## Caravan Parties touching the valley at the last look: id -> party Dictionary.
var _caravans: Dictionary = {}
var _caravan_tick := -1
var last_arrivals: Array[Dictionary] = []
var last_news: Array[Dictionary] = []
## Hold-ups of caravans touching the valley: id -> {days, why: [String], near: [int], events: [int]} (until it lands).
var road_delays: Dictionary = {}
var _pending_road: Array[Dictionary] = []
var last_road: Array[Dictionary] = []
var road_told := 0
var arrivals_told := 0
var news_told := 0
var rumours_recorded := 0
var last_pass_usec := 0


func _init(p_session: ValleySession = null) -> void:
	session = p_session


## Follows the LivingClock (duck-typed: `chronicle_advanced` and `day_rolled`). Idempotent.
func bind_clock(p_clock: Object) -> void:
	if p_clock == null:
		return
	if clock != null and clock != p_clock:
		unbind_clock()
	clock = p_clock
	if clock.has_signal(&"chronicle_advanced") and not clock.is_connected(&"chronicle_advanced", _on_advanced):
		clock.connect(&"chronicle_advanced", _on_advanced)
	if clock.has_signal(&"day_rolled") and not clock.is_connected(&"day_rolled", _on_day):
		clock.connect(&"day_rolled", _on_day)
	reset()


func unbind_clock() -> void:
	if clock != null and is_instance_valid(clock):
		if clock.is_connected(&"chronicle_advanced", _on_advanced):
			clock.disconnect(&"chronicle_advanced", _on_advanced)
		if clock.is_connected(&"day_rolled", _on_day):
			clock.disconnect(&"day_rolled", _on_day)
	clock = null


## Starts over from the Chronicle as it stands (boot, a loaded save): today's prices, the caravans on the roads.
func reset() -> void:
	_snaps.clear()
	_caravans.clear()
	_pending_news.clear()
	_pending_road.clear()
	road_delays.clear()
	_event_cursor = _event_count()
	_ch_iid = _ch().get_instance_id() if _ch() != null else 0
	if _ch() == null:
		return
	_snapshot_prices()
	_caravans = _valley_caravans()
	_caravan_tick = _tick()


# ------------------------------------------------------------------ the valley

## The valley's Chronicle settlements: the active one, then the hamlets of the valley map.
func valley_ids() -> Array[int]:
	var out: Array[int] = []
	if session == null:
		return out
	if session.active_settlement_id != 0:
		out.append(session.active_settlement_id)
	if session.valley_map != null:
		for h: Dictionary in session.valley_map.hamlets:
			var sid := int(h.get("settlement_id", 0))
			if sid != 0 and not (sid in out):
				out.append(sid)
	return out


func _ch() -> Object:
	return session.chronicle if session != null else null


func _tick() -> int:
	var ch := _ch()
	return int(ch.call(&"get_tick")) if ch != null else 0


func _event_count() -> int:
	var ch := _ch()
	return int(ch.call(&"event_count")) if ch != null else 0


func _floor() -> float:
	if clock != null and is_instance_valid(clock):
		var f: Variant = clock.get(&"min_notice_importance")
		if f is float or f is int:
			return float(f)
	return DEFAULT_NOTICE_FLOOR


# ------------------------------------------------------------------ prices with reasons

func _snapshot_prices() -> void:
	var ch := _ch()
	if ch == null:
		return
	var t := _tick()
	@warning_ignore("integer_division")
	var day := t / TICKS_PER_DAY
	if not _snaps.is_empty():
		var last: Dictionary = _snaps.back()
		if t < int(last["tick"]):
			_snaps.clear()        # the Chronicle went back (a load): yesterday is not ours any more
		elif int(last["day"]) == day:
			_snaps.pop_back()     # same day: keep the freshest read of it
	var prices: Dictionary = {}
	for sid in valley_ids():
		var per: Dictionary = {}
		for r: Dictionary in session.price_board(sid).get("goods", []):
			per[String(r["theme_id"])] = {"price": float(r["price"]), "cp": int(r["shop_buy_cp"])}
		prices[sid] = per
	_snaps.append({"day": day, "tick": t, "prices": prices})
	while _snaps.size() > 2:
		_snaps.pop_front()


## The snapshot to compare today with: the newest one from an earlier day ({} if none).
func _ref_snap() -> Dictionary:
	@warning_ignore("integer_division")
	var today := _tick() / TICKS_PER_DAY
	if not _snaps.is_empty() and int((_snaps.back() as Dictionary)["day"]) != today:
		_snapshot_prices()
	for i in range(_snaps.size() - 1, -1, -1):
		var s: Dictionary = _snaps[i]
		if int(s["day"]) < today:
			return s
	return {}


## Per good at `settlement_id`, from the Chronicle's board: {theme_id: {trend_pct, trend_arrow, trend_text,
## trend_basis ("yesterday" | "days" | "usual"), price, price_smoothed, prev_cp, cp, band, cause, shock_event}}.
## The change is since the last midnight this valley saw; without one (a loaded save) it is the Chronicle's own
## `trend` (price against its smoothed price).
func price_reasons(settlement_id: int) -> Dictionary:
	var out: Dictionary = {}
	var ch := _ch()
	if ch == null or settlement_id == 0:
		return out
	var raw: Dictionary = ch.call(&"view").call(&"prices", settlement_id)
	var board := session.price_board(settlement_id)
	var cp_of: Dictionary = {}
	for r: Dictionary in board.get("goods", []):
		cp_of[String(r["theme_id"])] = int(r["shop_buy_cp"])
	var ref := _ref_snap()
	var ref_prices: Dictionary = (ref.get("prices", {}) as Dictionary).get(settlement_id, {})
	@warning_ignore("integer_division")
	var gap_days := (_tick() / TICKS_PER_DAY) - int(ref.get("day", 0)) if not ref.is_empty() else 0
	var cause_cache: Dictionary = {}
	for g_v: Variant in raw.get("goods", []):
		if not (g_v is Dictionary):
			continue
		var g: Dictionary = g_v
		var tid := String(g.get("theme_id", g.get("core_token", "")))
		var price := float(g.get("price", 1.0))
		var pct := 0.0
		var basis := "usual"
		var prev_cp := -1
		if ref_prices.has(tid) and float((ref_prices[tid] as Dictionary)["price"]) > 0.0:
			var prev := float((ref_prices[tid] as Dictionary)["price"])
			pct = (price - prev) / prev * 100.0
			basis = "yesterday" if gap_days <= 1 else "days"
			prev_cp = int((ref_prices[tid] as Dictionary)["cp"])
		else:
			pct = float(g.get("trend", 0.0)) * 100.0
		var shock := int(g.get("last_shock_event", 0))
		var band := String(g.get("band", "fair"))
		var cause := ""
		if shock != 0:
			if not cause_cache.has(shock):
				cause_cache[shock] = event_body(shock)
			cause = cause_line(band, String(cause_cache[shock]))
		if session.trade_flow != null and absf(pct) >= STEADY_PCT:      # cloud W: his own trade is the nearer reason
			var own := session.trade_flow.cause(settlement_id, tid, pct, float(g.get("demand", 0.0)))
			cause = own if own != "" else cause
		if cause == "":      # cloud W (spec G059): what the dear good is short of
			var want := want_behind(board.get("goods", []), tid)
			var stalls := ValleyRoadTravel.cfg("stalls")
			if want == tid:
				cause = String(stalls.get("want_self", ""))
			elif want != "":
				cause = String(stalls.get("want", "")).format({"input": ValleySurfaces.display_name(StringName(want)).to_lower()})
		out[tid] = {
			"trend_pct": pct,
			"trend_arrow": trend_arrow(pct),
			"trend_text": trend_text(pct, basis, gap_days),
			"trend_basis": basis,
			"price": price,
			"price_smoothed": float(g.get("price_smoothed", price)),
			"cp": int(cp_of.get(tid, 0)),
			"prev_cp": prev_cp,
			"band": band,
			"cause": cause,
			"shock_event": shock,
		}
	return out


## The short good behind a dear one on `goods` (the Chronicle's own board): the dearest of what its makers use up, when
## that is dear and the town holds less of it than it wants; the good itself when nothing behind it is short; "" when it
## is not dear. The chain is data (road_travel_live.json stalls.chain), as sys_economy.cpp has it.
static func want_behind(goods: Array, tid: String) -> String:
	var c := ValleyRoadTravel.cfg("stalls")
	var at := float(c.get("dear_at", 1.5))
	var by := {}
	for g: Variant in goods:
		if g is Dictionary:
			by[String((g as Dictionary).get("theme_id", ""))] = g
	if not by.has(tid) or float((by[tid] as Dictionary).get("index_ratio", 1.0)) < at:
		return ""
	var best := tid
	var top := at
	for input: Variant in ((c.get("chain", {}) as Dictionary).get(tid, []) as Array):
		var r: Dictionary = by.get(String(input), {})
		if float(r.get("index_ratio", 0.0)) >= top and float(r.get("stock", 0.0)) < float(r.get("demand", 0.0)):
			best = String(input)
			top = float(r.index_ratio)
	return best


## `tid` on `goods` (the Chronicle's own board) is still dear, but on its way down: under its smoothed price by `by_bp`.
static func easing(goods: Array, tid: String, by_bp: int) -> bool:
	var at := float(ValleyRoadTravel.cfg("stalls").get("dear_at", 1.5))
	for g: Variant in goods:
		if g is Dictionary and String((g as Dictionary).get("theme_id", "")) == tid:
			var r: Dictionary = g
			return float(r.get("index_ratio", 1.0)) >= at and float(r.get("trend", 0.0)) * 10000.0 <= -float(by_bp)
	return false


## Grain a ruler sent to the hungry town `sid` (Chronicle, SIM_CONTRACT 20.21), as the town knows it on `tick`: what the
## people at its stalls would tell first. `carts`: view.get_active_caravans(); `events`: the last days' events_since rows.
## {what, from (settlement id), days (until it comes)}; what: "coming", "lost" (robbed or taken, and none after it yet),
## "came" (within RELIEF_NEWS_DAYS), "" (nobody sends any).
const RELIEF_NEWS_DAYS := 4

static func relief(carts: Array, events: Array, sid: int, tick: int) -> Dictionary:
	var best := {"what": "", "from": 0, "days": 0}
	for c: Variant in carts:
		if c is Dictionary and bool((c as Dictionary).get("relief", false)) and int((c as Dictionary).get("goal", 0)) == sid:
			var days := maxi(0, ceili(float(int((c as Dictionary).get("arrive", tick)) - tick) / float(TICKS_PER_DAY)))
			if String(best["what"]) == "" or days < int(best["days"]):
				best = {"what": "coming", "from": int((c as Dictionary).get("home", 0)), "days": days}
	if String(best["what"]) != "":
		return best
	var sent := {}                       # cart id -> the town it left, of those sent here
	for e_v: Variant in events:
		var e: Dictionary = e_v
		var kind := String(DirectiveDesk._event_kind_name(int(e.get("kind", 0))))
		if kind != "Relief" and kind != "CaravanLost":
			continue
		var ids: Array = (e.get("actors", []) as Array).map(func(x: Dictionary) -> int: return int(x["id"]))
		if ids.is_empty():
			continue
		var cart: int = ids[-1]
		var fresh := tick - int(e.get("tick", 0)) <= RELIEF_NEWS_DAYS * TICKS_PER_DAY
		if kind == "Relief" and int(e.get("place", 0)) == sid and ids.size() > 1:
			if int(e.get("subkind", 0)) == 1:
				sent[cart] = int(ids[1])
			else:
				sent.erase(cart)
				best = {"what": "came", "from": int(ids[1]), "days": 0} if fresh else {"what": "", "from": 0, "days": 0}
		elif kind == "CaravanLost" and sent.has(cart):
			best = {"what": "lost", "from": int(sent[cart]), "days": 0} if fresh else {"what": "", "from": 0, "days": 0}
			sent.erase(cart)
	return best


static func trend_arrow(pct: float) -> String:
	if pct >= STEADY_PCT:
		return "▲"
	if pct <= -STEADY_PCT:
		return "▼"
	return "–"


## "▲ +38% since yesterday", "▼ -12% in 3 days", "– steady", "▲ 9% over this month's price".
static func trend_text(pct: float, basis: String, gap_days: int = 1) -> String:
	var arrow := trend_arrow(pct)
	if arrow == "–":
		return "– steady" if basis != "usual" else ScreenWords.w("valley.economy_news.as_it_has_been")
	var since := ScreenWords.w("valley.economy_news.since_yesterday")
	if basis == "days":
		since = ScreenWords.w("valley.economy_news.in_days", {"gap_days": gap_days})
	elif basis == "usual":
		return "%s %d%% %s" % [arrow, absi(int(round(pct))), ScreenWords.w("valley.economy_news.over_this_months_price") if pct > 0.0 else ScreenWords.w("valley.economy_news.under_this_months_price")]
	return "%s %+d%% %s" % [arrow, int(round(pct)), since]


## The Chronicle's own words for an event ("Hunger in Mossby"), without the date and the CLI tag.
func event_body(event_id: int) -> String:
	var ch := _ch()
	if ch == null or event_id == 0:
		return ""
	var arr: Array = ch.call(&"view").call(&"why_events", event_id)
	if arr.is_empty():
		return ""
	var ev: Dictionary = arr[0]
	if arr.size() > 1 and String(ev.get("kind_token", "")) == "price_shock":      # cloud W: "dear since the price jumps" says nothing; what made it jump does
		ev = arr[1]
	if String(ev.get("kind_token", "")) == "caravan_lost" and bool(ev.get("player_involved", false)) and not planted_host:      # nobody saw "the free folk" either
		return ScreenWords.w("valley.economy_news.robbed_on_the_way", {"what": "caravan", "session": session.settlement_name(int(ev.get("place", 0)))}).trim_suffix(".")
	return local_names(String(_ChronicleFormat.parse_event_line(String(ev.get("text", ""))).get("body", "")))


## The Chronicle's text names the valley's hamlets by their recorded names; players read the valley's names
## (ValleySession.settlement_name: the hub is Belorgard whatever the Chronicle calls it).
func local_names(text: String) -> String:
	var out := text
	if session == null or session.valley_map == null:
		return out
	for h: Dictionary in session.valley_map.hamlets:
		var rn := String(h.get("recorded_name", ""))
		var dn := String(h.get("name", ""))
		if rn != "" and dn != "" and rn != dn:
			out = out.replace(rn, dn)
	return out


static func cause_line(band: String, body: String) -> String:
	if body == "":
		return ""
	var b := body.substr(0, 1).to_lower() + body.substr(1)
	match band:
		"dear", "scarce":
			return ScreenWords.w("valley.economy_news.dear_since", {"b": b})
		"cheap", "glut":
			return ScreenWords.w("valley.economy_news.cheap_since", {"b": b})
	return ScreenWords.w("valley.economy_news.settling_after", {"b": b})


## The Prices topic's numbers for the dialogue (DialogueService.price_board_fn): the board of `settlement_id`
## (needs no clock: the change is the Chronicle's own `trend`, price against smoothed price)
## (default: the active settlement) and its neighbours by name. {} without a Chronicle.
## {settlement, goods: [{good, label, now_cp, base_cp, delta_pct, band, cause, cause_kind}], mover (index of the
##  biggest |change|), cheap_good, dear_place, dear_place_cp, cheap_place, cheap_place_cp}
func dialogue_prices(settlement_id: int = 0) -> Dictionary:
	var ch := _ch()
	if ch == null or session == null:
		return {}
	var sid := settlement_id if settlement_id != 0 else session.active_settlement_id
	var raw: Dictionary = ch.call(&"view").call(&"prices", sid)
	if raw.is_empty():
		return {}
	var board := session.price_board(sid)
	var goods: Array[Dictionary] = []
	var mover := -1
	var cheapest := -1
	var raw_goods: Array = raw.get("goods", [])
	for i in mini(raw_goods.size(), (board.get("goods", []) as Array).size()):
		var g: Dictionary = raw_goods[i]
		var r: Dictionary = board["goods"][i]
		var tid := String(r["theme_id"])
		var shock := int(g.get("last_shock_event", 0))
		var kind := ""
		var place_name := ""
		if shock != 0:
			var we: Array = ch.call(&"view").call(&"why_events", shock)
			if not we.is_empty():
				var ki := int((we[0] as Dictionary).get("kind", 0))
				if ki > 0 and ki < _PeopleEnums.EVENT_KINDS.size():
					# The theme's cause words key on these (haggle.json prices.cause_phrase): the only Deed that
					# moves a price is arson (m4_views.cpp shock_affects_good).
					kind = "deed.Arson" if _PeopleEnums.EVENT_KINDS[ki] == &"Deed" else "event." + String(_PeopleEnums.EVENT_KINDS[ki])
				place_name = session.settlement_name(int((we[0] as Dictionary).get("place", 0)))
		goods.append({
			"good": String(r["label"]).to_lower(),
			"theme_id": tid,
			"label": String(r["label"]),
			"now_cp": int(r["shop_buy_cp"]),
			"base_cp": int(ValleySurfaces.BASE_PRICES.get(StringName(tid), 12)),
			# The Chronicle's `trend` (price against its smoothed price): the topic's "since last week".
			"delta_pct": int(round(float(g.get("trend", 0.0)) * 100.0)),
			"index_ratio": float(r["index_ratio"]),
			"band": String(r["band"]),
			"cause_kind": kind,
			"cause_place": place_name,
		})
		var k := goods.size() - 1
		if mover < 0 or absi(int(goods[k]["delta_pct"])) > absi(int(goods[mover]["delta_pct"])):
			mover = k
		if cheapest < 0 or float(goods[k]["index_ratio"]) < float(goods[cheapest]["index_ratio"]):
			cheapest = k
	var out := {"settlement": session.settlement_name(sid), "goods": goods, "mover": mover}
	if cheapest >= 0:
		# Neighbours by route: who pays most / least (smoothed price) for the good cheapest here.
		var gi := int((raw_goods[cheapest] as Dictionary).get("index", cheapest))
		var here := float((raw_goods[cheapest] as Dictionary).get("price_smoothed", 1.0))
		var base_cp := int(goods[cheapest]["base_cp"])
		var base_p := maxf(0.0001, float((raw_goods[cheapest] as Dictionary).get("base", 1.0)))
		var best := -1.0
		var worst := INF
		for nb_v: Variant in raw.get("neighbours", []):
			var nb: Dictionary = nb_v
			var ps: PackedFloat32Array = nb.get("prices_smoothed", PackedFloat32Array())
			if gi >= ps.size():
				continue
			var p := float(ps[gi])
			var nm := session.settlement_name(int(nb.get("settlement", 0)))
			if p > best:
				best = p
				out["dear_place"] = nm
				out["dear_place_cp"] = maxi(1, int(round(float(base_cp) * p / base_p)))
			if p < worst:
				worst = p
				out["cheap_place"] = nm
				out["cheap_place_cp"] = maxi(1, int(round(float(base_cp) * p / base_p)))
		out["cheap_good"] = String(goods[cheapest]["good"])
		out["cheap_good_here_smoothed"] = here
		out["dear_place_pays_more"] = best > here
	return out


# ------------------------------------------------------------------ the clock's signals

## A new Chronicle object under the session (a loaded save): start over from it.
func _check_chronicle() -> void:
	var ch := _ch()
	if ch != null and ch.get_instance_id() != _ch_iid:
		reset()


func _on_advanced(from_tick: int, to_tick: int, days: int) -> void:
	var ch := _ch()
	if ch == null:
		return
	_check_chronicle()
	if days == 0:
		_snapshot_prices()   # today's latest board: what "yesterday" will mean after the next midnight
	var total := _event_count()
	if total < _event_cursor:
		_event_cursor = total
	if total <= _event_cursor:
		return
	var evs: Array = ch.call(&"events_since", _event_cursor, NEWS_MIN_IMPORTANCE, false)
	_event_cursor = total
	var floor_imp := _floor()
	var ids := valley_ids()
	for ev_v: Variant in evs:
		var ev: Dictionary = ev_v
		var imp := float(ev.get("importance", 0.0))
		if _road_event(ev, ids):
			continue                      # a valley caravan held up or lost on the road (told at midnight)
		if imp >= floor_imp:
			continue                      # the clock surfaces these itself
		var tick := int(ev.get("tick", 0))
		if tick <= from_tick or tick > to_tick:
			continue                      # moved by someone else (a deed's days): their news is theirs
		var place := int(ev.get("place", 0))
		if not (place in ids):
			continue
		var k := int(ev.get("kind", 0))
		if k <= 0 or k >= _PeopleEnums.EVENT_KINDS.size():
			continue
		var kind := String(_PeopleEnums.EVENT_KINDS[k])
		if not (kind in NEWS_KINDS):
			continue
		var e2 := ev.duplicate()
		e2["kind_name"] = kind
		_pending_news.append(e2)


func _on_day(_day_start: int, _days: int) -> void:
	run_daily_pass()


## The midnight pass (the clock's `day_rolled`): yesterday's prices kept, caravans diffed, the day's small economy
## news told. Returns {arrivals, news, usec}. Emits `day_news`.
func run_daily_pass() -> Dictionary:
	var us0 := Time.get_ticks_usec()
	if _ch() == null or session == null:
		return {}
	_check_chronicle()
	if _tick() < _caravan_tick:
		reset()
	_snapshot_prices()
	last_road = _tell_road()
	last_arrivals = _diff_caravans()
	last_news = _tell_news()
	tell_feared_roads()
	for a: Dictionary in last_arrivals:
		_tell_arrival(a)
	if (not last_arrivals.is_empty() or not last_news.is_empty() or not last_road.is_empty()) and clock != null and is_instance_valid(clock):
		var poll: Variant = clock.get(&"notice_poll")
		if poll is Callable and (poll as Callable).is_valid():
			(poll as Callable).call(_tick() * 1000)
	last_pass_usec = Time.get_ticks_usec() - us0
	var summary := {"arrivals": last_arrivals.duplicate(true), "news": last_news.duplicate(true), "road": last_road.duplicate(true),
		"usec": last_pass_usec, "tick": _tick()}
	day_news.emit(summary)
	return summary


# ------------------------------------------------------------------ caravans

func _valley_caravans() -> Dictionary:
	var out: Dictionary = {}
	var ch := _ch()
	if ch == null:
		return out
	var ids := valley_ids()
	for c_v: Variant in ch.call(&"view").call(&"get_active_caravans"):
		var c: Dictionary = c_v
		if int(c.get("goal", 0)) in ids or int(c.get("home", 0)) in ids or int(c.get("origin", 0)) in ids:
			out[int(c["id"])] = c
	return out


## Arrivals since the last look: a Party that was on the road (trade / return) to G and now has turned for home
## (trade -> return) or come home to rest (return -> idle, resting 2 days). A trade run that went idle, or an idle
## that rests 30 days, was lost (the Chronicle's CaravanLost event tells that one).
func _diff_caravans() -> Array[Dictionary]:
	var now_c := _valley_caravans()
	var out: Array[Dictionary] = []
	var ch := _ch()
	var ids := _caravans.keys()
	ids.sort()
	for id_v: Variant in ids:
		var p: Dictionary = _caravans[id_v]
		var ord := String(p.get("status", "idle"))
		if not (ord in ["trade", "return"]):
			continue
		var n: Dictionary = now_c.get(id_v, {})
		if n.is_empty():
			n = ch.call(&"view").call(&"party", int(id_v))
		if n.is_empty():
			continue
		var nord := String(n.get("status", "idle"))
		var arrived := false
		if ord == "trade" and nord == "return" and int(n.get("goal", 0)) != int(p.get("goal", 0)):
			arrived = true
		elif ord == "return" and nord == "idle" and int(n.get("arrive", 0)) - int(n.get("depart", 0)) <= 2 * TICKS_PER_DAY:
			arrived = true
		if not arrived:
			continue
		if ord == "trade":
			_been[int(id_v)] = int(p.get("goal", 0))      # where it turned for home: once it is held up on the way back the Chronicle's `origin` is its home town (m4_views.cpp find_settlement_at_pos)
		var at_tick := int(n.get("depart", _tick()))      # the Chronicle stamps depart = the arrival tick
		var due := _ChronicleFormat.caravan_due_tick(int(p.get("arrive", 0)))
		var dest := int(p.get("goal", 0))
		var from := int(p.get("origin", p.get("home", 0)))
		var been := _turned_at(int(id_v), dest) if ord == "return" else 0
		var good := _main_good(p.get("cargo_manifest", {}))
		# A hold-up on the road moved Party.arrive (and so `due`) on by whole days: lateness is against the first due.
		var held: Dictionary = road_delays.get(int(id_v), {})
		var held_days := int(held.get("days", 0))
		road_delays.erase(int(id_v))
		out.append({
			"caravan_id": int(id_v),
			"origin": from if from != dest or planted_round else been,
			"destination": dest,
			"due_tick": due - held_days * TICKS_PER_DAY,
			"arrived_tick": at_tick,
			"late_ticks": at_tick - due + held_days * TICKS_PER_DAY,
			"delay_days": held_days,
			"delay_why": because_text(held),
			"good": good,
			"home_run": ord == "return",
		})
	_caravans = now_c
	_caravan_tick = _tick()
	return out


var _been := {}                         # caravan id -> the town it turned for home in; not saved
static var planted_round := false       # tests: a cart comes home from home, as before


## Where a cart that came home to `home` had been; 0 when nobody here saw it turn.
func _turned_at(id: int, home: int) -> int:
	var sid := int(_been.get(id, 0))
	_been.erase(id)
	return sid if sid != home else 0


static func _main_good(man: Variant) -> String:
	var best := ""
	var best_q := 0.0
	if man is Dictionary:
		var keys := (man as Dictionary).keys()
		keys.sort()
		for k: Variant in keys:
			var q := float((man as Dictionary)[k])
			if q > best_q:
				best_q = q
				best = String(k)
	return best


## "The grain caravan from Harrow reached Belorgard, 9 hours late; grain eases to 11 cp (was 13 cp)."
func arrival_text(a: Dictionary) -> String:
	var good := String(a.get("good", ""))
	var label := ValleySurfaces.display_name(StringName(good)).to_lower() if good != "" else ""
	var what := (ScreenWords.w("valley.economy_news.caravan", {"label": label})) if label != "" else "caravan"
	var dest := int(a["destination"])
	var late := int(a["late_ticks"])
	var when := ScreenWords.w("valley.economy_news.on_time") if late < 60 else ScreenWords.w("valley.economy_news.late", {"chronicleformat": _ChronicleFormat.span_text(late)})
	if int(a.get("delay_days", 0)) > 0:
		var dd := int(a["delay_days"])
		when = ScreenWords.w("valley.economy_news.late_by_because_of", {"count": VoiceWords.count(dd, "day"), "delay_why": String(a.get("delay_why", ScreenWords.w("valley.economy_news.the_road")))})
	var from := int(a["origin"])
	var txt := ScreenWords.w("valley.economy_news.the_from_reached", {"what": what, "origin": session.settlement_name(from), "session": session.settlement_name(dest), "when": when}) if from != 0 \
		else ScreenWords.w("valley.economy_news.came_home", {"what": what, "session": session.settlement_name(dest), "when": when})
	if good != "" and dest != 0:
		var rs: Dictionary = price_reasons(dest).get(good, {})
		if not rs.is_empty():
			var cp := int(rs["cp"])
			var prev := int(rs["prev_cp"])
			if prev > 0 and cp < prev:
				txt += ScreenWords.w("valley.economy_news.eases_to_it_was", {"label": label, "money": VoiceWords.money(cp), "money2": VoiceWords.money(prev)})
			elif prev > 0 and cp > prev:
				txt += ScreenWords.w("valley.economy_news.still_climbs_it_was", {"label": label, "money": VoiceWords.money(cp), "money2": VoiceWords.money(prev)})
			else:
				txt += ScreenWords.w("valley.economy_news.holds_at", {"label": label, "money": VoiceWords.money(cp)})
	return txt + "."


func _tell_arrival(a: Dictionary) -> void:
	var feed := session.notice_feed
	if feed == null:
		return
	var txt := arrival_text(a)
	a["text"] = txt
	var dest := int(a["destination"])
	var tick := int(a["arrived_tick"])
	for slot: int in feed.slot_ids():
		var here := int(session.slot_locations.get(slot, session.active_settlement_id))
		feed.push_presented(slot, ARRIVAL_ENTRY_KEY, ScreenWords.said(ARRIVAL_ENTRY), {
			"settlement_id": dest,
			"player_settlement_id": here,
			"in_settlement": here == dest,
			"near_settlement": dest in valley_ids(),   # toast for the valley's own hamlets; elsewhere, news on arrival
			"tick": tick,
			"now_ms": _tick() * 1000,
			"importance": 0.25,
			"text": txt,
		})
		_rumour(slot, "caravan_%d_%d" % [int(a["caravan_id"]), tick], dest, tick, txt)
	arrivals_told += 1


# ------------------------------------------------------------------ the road (hold-ups and losses)

## Takes a CaravanDelayed of a valley caravan, or a CaravanLost of one (road raid or army), into the midnight news.
## True when the event was the road's (the caller then skips it).
func _road_event(ev: Dictionary, ids: Array[int]) -> bool:
	var k := int(ev.get("kind", 0))
	if k <= 0 or k >= _PeopleEnums.EVENT_KINDS.size():
		return false
	var kind := String(_PeopleEnums.EVENT_KINDS[k])
	if kind != "CaravanDelayed" and kind != "CaravanLost":
		return false
	var actors: Array = ev.get("actors", [])
	var car := 0
	var parties: Array[int] = []
	var setl: Array[int] = []
	var realm := 0
	for a_v: Variant in actors:
		var a: Dictionary = a_v
		var t := int(a.get("type", 0))
		if t == 6:                                     # T_PARTY
			parties.append(int(a.id))
		elif t == 3:                                   # T_SETTLEMENT
			setl.append(int(a.id))
		elif t == 5 and realm == 0:                    # T_FACTION
			realm = int(a.id)
	car = parties.back() if not parties.is_empty() else 0
	var home := int(ev.get("place", 0)) if kind == "CaravanLost" else (setl[0] if not setl.is_empty() else 0)
	var goal := setl[1] if kind == "CaravanDelayed" and setl.size() > 1 else int((_caravans.get(car, {}) as Dictionary).get("goal", 0))
	if not (home in ids or goal in ids or _caravans.has(car)):
		return false
	var sub := int(ev.get("subkind", 0))
	var near := int(ev.get("place", 0)) if kind == "CaravanDelayed" else (setl[1] if setl.size() > 1 else 0)
	var e2 := ev.duplicate()
	if kind == "CaravanLost" and sub == 0 and actors.size() > 1 and int((actors[1] as Dictionary).get("type", 0)) == T_PERSON:
		goal = home                                       # cloud W: robbed by one man and by no host; `place` is the town that waits for it
		e2["robbed"] = true
	e2.merge({"kind_name": kind, "caravan_id": car, "home": home, "goal": goal, "hazard": sub, "near": near, "realm": realm,
		"days": int(ev.get("payload0", 0)) if kind == "CaravanDelayed" else 0}, true)
	_pending_road.append(e2)
	if kind == "CaravanDelayed":
		var d: Dictionary = road_delays.get(car, {"days": 0, "why": [], "near": [], "events": []})
		d["days"] = int(d.days) + int(e2.days)
		var w := hazard_words(sub, int(ev.get("tick", 0)), realm)
		if not (w in (d.why as Array)):
			(d.why as Array).append(w)
		if near != 0 and not (near in (d.near as Array)):
			(d.near as Array).append(near)
		(d.events as Array).append(int(ev.get("id", 0)))
		road_delays[car] = d
	else:
		road_delays.erase(car)
	return true


## "snow", "a host of the Kingdom of Selorwyn on the road", "brigands", "beasts".
func hazard_words(hazard: int, tick: int, realm: int = 0) -> String:
	match hazard:
		HAZARD_WEATHER:
			@warning_ignore("integer_division")
			var season := ((tick % 518400) / 43200 / 3) % 4
			return ScreenWords.w(SEASON_WEATHER[season])
		HAZARD_WAR:
			var nm := _realm_name(realm)
			return (ScreenWords.w("valley.economy_news.a_host_of_on_the_road", {"nm": nm})) if nm != "" else ScreenWords.w("valley.economy_news.a_host_at_war_on_the_road")
		HAZARD_BANDITS:
			return "brigands"
		HAZARD_BEASTS:
			return ScreenWords.w("valley.economy_news.beasts_from_a_lair")
		HAZARD_MUD:
			return ScreenWords.w("valley.economy_news.mud_on_the_road")
		HAZARD_SNOW:
			return ScreenWords.w("valley.economy_news.snow_on_the_road")
		HAZARD_STORM:
			return "a storm"
		HAZARD_PASS_SHUT:
			return ScreenWords.w("valley.economy_news.snow_on_the_pass")
	return ScreenWords.w("valley.economy_news.the_road")


## "snow near Mossby and brigands" (the reasons a caravan's hold-ups gave, with the first place).
func because_text(held: Dictionary) -> String:
	var why: Array = held.get("why", [])
	if why.is_empty():
		return ""
	var near: Array = held.get("near", [])
	var txt := String(why[0])
	if not near.is_empty():
		txt += ScreenWords.w("valley.economy_news.near", {"session": session.settlement_name(int(near[0]))})
	for i in range(1, why.size()):
		txt += (" and " if i == why.size() - 1 else ", ") + String(why[i])
	return txt


func _realm_name(fid: int) -> String:
	if fid == 0 or _ch() == null:
		return ""
	for r_v: Variant in _ch().call(&"get_realms"):
		if int((r_v as Dictionary).get("id", 0)) == fid:
			return String((r_v as Dictionary).get("name", ""))
	return ""


## "The grain caravan from Harrow to Belorgard is held up near Mossby by snow: 2 days late."
## "The grain caravan from Harrow was lost on the road near Mossby: plundered by brigands."
func road_text(e: Dictionary) -> String:
	var car := int(e.get("caravan_id", 0))
	var p: Dictionary = _caravans.get(car, {})
	var good := _main_good(p.get("cargo_manifest", {}))
	var label := ValleySurfaces.display_name(StringName(good)).to_lower() if good != "" else ""
	var what := (ScreenWords.w("valley.economy_news.caravan", {"label": label})) if label != "" else "caravan"
	var home := int(e.get("home", 0))
	var goal := int(e.get("goal", 0))
	var hz := int(e.get("hazard", 0))
	if String(e.get("kind_name", "")) == "CaravanDelayed":
		var days := int(e.get("days", 1))
		# A return leg's goal is its home: "returning to Harrow"; an outward leg "from Harrow to Belorgard".
		var leg := (ScreenWords.w("valley.economy_news.returning_to", {"session": session.settlement_name(home)})) if goal == home or goal == 0 \
			else (ScreenWords.w("valley.economy_news.from_to", {"session": session.settlement_name(home), "session2": session.settlement_name(goal)}))
		return ScreenWords.w("valley.economy_news.the_is_held_up_near_by_late", {"what": what, "leg": leg, "near": session.settlement_name(int(e.get("near", 0))), "realm": hazard_words(hz, int(e.get("tick", 0)), int(e.get("realm", 0))), "count": VoiceWords.count(days, "day")})
	if bool(e.get("robbed", false)) and not planted_host:
		var g := int(e.get("payload1", -1))
		var load := ScreenWords.w("valley.economy_news.caravan", {"label": ValleySurfaces.display_name(ValleyTradeFlow.GOODS[g]).to_lower()}) if g >= 0 and g < ValleyTradeFlow.GOODS.size() else what
		return ScreenWords.w("valley.economy_news.robbed_on_the_way", {"what": load, "session": session.settlement_name(goal)})
	var near := int(e.get("near", 0))
	if hz == HAZARD_BANDITS or hz == HAZARD_BEASTS:
		return ScreenWords.w("valley.economy_news.the_from_was_lost_on_the_road", {"what": what, "session": session.settlement_name(home), "session2": session.settlement_name(near), "tick": hazard_words(hz, int(e.get("tick", 0)))})
	var foe := _realm_name(int(e.get("realm", 0)))
	return ScreenWords.w("valley.economy_news.the_from_was_lost_on_the_road_2", {"what": what, "session": session.settlement_name(home), "foe": foe if foe != "" else ScreenWords.w("valley.economy_news.an_enemy")})


func _tell_road() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var feed := session.notice_feed
	var pend := _pending_road.duplicate()
	_pending_road.clear()
	pend.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.get("tick", 0)) != int(b.get("tick", 0)):
			return int(a.get("tick", 0)) < int(b.get("tick", 0))
		return int(a.get("id", 0)) < int(b.get("id", 0)))
	for e: Dictionary in pend:
		var txt := road_text(e)
		var tick := int(e.get("tick", 0))
		var dest := int(e.get("goal", 0)) if int(e.get("goal", 0)) != 0 else int(e.get("home", 0))
		var item := {"event_id": int(e.get("id", 0)), "kind": String(e.kind_name), "caravan_id": int(e.caravan_id), "hazard": int(e.hazard),
			"days": int(e.days), "near": int(e.near), "settlement_id": dest, "tick": tick, "text": txt}
		if feed != null:
			for slot: int in feed.slot_ids():
				var here := int(session.slot_locations.get(slot, session.active_settlement_id))
				feed.push_presented(slot, ROAD_ENTRY_KEY, ScreenWords.said(ROAD_ENTRY), {
					"settlement_id": dest,
					"player_settlement_id": here,
					"in_settlement": here == dest,
					"near_settlement": dest in valley_ids(),
					"tick": tick,
					"now_ms": _tick() * 1000,
					"importance": 0.3 if String(e.kind_name) == "CaravanLost" else 0.2,
					"text": txt,
				})
				_rumour(slot, "road_%d" % int(e.get("id", 0)), dest, tick, txt)
		out.append(item)
		road_told += 1
	return out


# ------------------------------------------------------------------ roads the carters will not take (cloud W, spec G067)

const FEARED_AT := 0.25          # Chronicle road_danger: from here on hardly a cart sets out for the town (SIM_CONTRACT 20.11)
const SAFE_AT := 0.12
var _feared := {}                # settlement -> true, as last told; {} before the first look (nothing is told of that one)
var _feared_seen := false


## Which of the valley's towns the carters have given up, or go to again, since the last midnight: a word on every tongue.
func tell_feared_roads() -> Array[String]:
	var out: Array[String] = []
	var ids := valley_ids()
	for s: Dictionary in _ch().call(&"get_settlements"):
		var sid := int(s.get("id", 0))
		if not sid in ids or not s.has("road_danger"):
			continue
		var d := float(s["road_danger"])
		var was := bool(_feared.get(sid, false))
		var now := d >= FEARED_AT if not was else d > SAFE_AT
		if now == was:
			continue
		_feared[sid] = now
		if not _feared_seen:
			continue
		var txt := feared_text(sid, now, _bound_instead(sid) if now else 0)
		out.append(txt)
		for slot: int in session.notice_feed.slot_ids() if session.notice_feed != null else []:
			_rumour(slot, "feared_%d_%d" % [sid, _tick()], sid, _tick(), txt)
	_feared_seen = true
	return out


## The town the carters fear most now, in their own words ("" when they fear none): for the carter met on the road.
func carters_fear() -> String:
	var worst := 0
	var top := FEARED_AT
	var ids := valley_ids()
	for s: Dictionary in _ch().call(&"get_settlements"):
		if int(s.get("id", 0)) in ids and float(s.get("road_danger", 0.0)) >= top:
			worst = int(s.id)
			top = float(s.road_danger)
	return feared_text(worst, true, _bound_instead(worst)) if worst != 0 else ""


## Cloud W: whom the carters no longer drive to, in their own words, "" in peace. The Chronicle sends no cart from a town to one whose realm
## is at war with its own (sys_economy.cpp, where a caravan chooses its goal); those on the road already come in. A town of the valley by
## its name, else the realm (the war that began last).
func carters_shun() -> String:
	var ch := _ch()
	if ch == null:
		return ""
	var owner := {}
	for s: Dictionary in ch.call(&"get_settlements"):
		owner[int(s.get("id", 0))] = int(s.get("owner", 0))
	var ours := int(owner.get(session.active_settlement_id, 0))
	var foe := 0
	var since := -1
	for r: Dictionary in ch.call(&"get_realms"):
		if ours == 0 or int(r.get("id", 0)) != ours:
			continue
		var foes: PackedInt64Array = r.get("enemies", PackedInt64Array())
		var from: PackedInt64Array = r.get("war_since", PackedInt64Array())
		for i in foes.size():
			for sid: int in valley_ids():
				if int(owner.get(sid, 0)) == foes[i]:
					return ScreenWords.w("valley.economy_news.carters_shun_war", {"place": session.settlement_name(sid), "realm": _realm_name(foes[i])})
			if int(from[i]) > since:
				since = int(from[i])
				foe = foes[i]
	return ScreenWords.w("valley.economy_news.carters_shun_realm", {"realm": _realm_name(foe)}) if foe != 0 else ""


static var planted_host := false         # tests: a cart one man robbed was plundered by an enemy's host, as before


## Where most of the carts on the road now are bound, other than `sid` (0: none).
func _bound_instead(sid: int) -> int:
	var n := {}
	for c: Dictionary in _ch().call(&"get_active_caravans"):
		var to := int(c.get("destination", 0))
		if to != 0 and to != sid and to != int(c.get("origin", 0)):
			n[to] = int(n.get(to, 0)) + 1
	var best := 0
	var keys := n.keys()
	keys.sort()
	for k: int in keys:
		if best == 0 or int(n[k]) > int(n[best]):
			best = k
	return best


func feared_text(sid: int, feared: bool, instead: int) -> String:
	var place := session.settlement_name(sid)
	if not feared:
		return ScreenWords.w("valley.economy_news.the_carts_are_running_again", {"place": place})
	if instead == 0:
		return ScreenWords.w("valley.economy_news.no_carter_will_take_the_road", {"place": place})
	return ScreenWords.w("valley.economy_news.no_carter_and_the_carts_go_to", {"place": place, "instead": session.settlement_name(instead)})


# ------------------------------------------------------------------ small economy news

func _tell_news() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var feed := session.notice_feed
	var pend := _pending_news.duplicate()
	_pending_news.clear()
	pend.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.get("tick", 0)) != int(b.get("tick", 0)):
			return int(a.get("tick", 0)) < int(b.get("tick", 0))
		return int(a.get("id", 0)) < int(b.get("id", 0)))
	for ev: Dictionary in pend:
		var txt := news_text(ev)
		var place := int(ev.get("place", 0))
		var tick := int(ev.get("tick", 0))
		var kind := String(ev["kind_name"])
		var item := {"event_id": int(ev.get("id", 0)), "kind": kind, "settlement_id": place, "tick": tick,
			"importance": float(ev.get("importance", 0.0)), "text": txt}
		if feed != null:
			for slot: int in feed.slot_ids():
				var here := int(session.slot_locations.get(slot, session.active_settlement_id))
				feed.push_event(slot, kind, {
					"event_id": int(ev.get("id", 0)),
					"settlement_id": place,
					"player_settlement_id": here,
					"in_settlement": here == place,
					"tick": tick,
					"now_ms": tick * 1000,
					"importance": float(ev.get("importance", 0.2)),
					"player_caused": false,
					"text": txt,
				})
				_rumour(slot, "econ_%d" % int(ev.get("id", 0)), place, tick, txt)
		out.append(item)
		news_told += 1
	return out


## The Chronicle's line for the event and the numbers behind it, e.g.
## "The price of grain jumps in Belorgard: grain 47 cp, 3.9× a fair 12 cp (▲ +52% since yesterday)."
## "Hunger in Belorgard: grain 47 cp, 3.9× a fair 12 cp, food stores at 8%."
func news_text(ev: Dictionary) -> String:
	var place := int(ev.get("place", 0))
	var body := local_names(String(_ChronicleFormat.parse_event_line(String(ev.get("text", ""))).get("body", "")))
	var reasons := price_reasons(place)
	var kind := String(ev.get("kind_name", ""))
	var good := ""
	if kind == "PriceShock":
		for tid: Variant in reasons:
			if int((reasons[tid] as Dictionary)["shock_event"]) == int(ev.get("id", 0)):
				good = String(tid)
				break
	if good == "":
		good = "grain" if reasons.has("grain") else (String(reasons.keys()[0]) if not reasons.is_empty() else "")
	var nums := ""
	if good != "" and reasons.has(good):
		# The board as it stands after the event: the shop price, how far that is from a fair price (the Chronicle's
		# index_ratio), and the change since yesterday when the valley saw yesterday.
		var rs: Dictionary = reasons[good]
		var label := ValleySurfaces.display_name(StringName(good)).to_lower()
		var fair := int(ValleySurfaces.BASE_PRICES.get(StringName(good), 12))
		var ratio := 1.0
		var raw: Dictionary = _ch().call(&"view").call(&"prices", place)
		for g: Dictionary in raw.get("goods", []):
			if String(g.get("theme_id", "")) == good:
				ratio = LandWorth.place_ratio(session, place, good, float(g.get("index_ratio", 1.0)))      # cloud W: as many times as the copper beside it says
				break
		nums = ScreenWords.w("valley.economy_news.times_a_fair", {"label": label, "cp": VoiceWords.money(int(rs["cp"])), "ratio": "%.1f" % [ratio], "money": VoiceWords.money(fair)})
		# (A jump the valley saw before its last look, a deed's, is not "since yesterday": only a rise is quoted then.)
		var arrow := String(rs["trend_arrow"])
		if String(rs["trend_basis"]) != "usual" and int(rs["prev_cp"]) > 0 and arrow != "–" \
				and (kind != "PriceShock" or arrow == "▲"):
			nums += " (%s)" % String(rs["trend_text"])
	if kind == "Famine":
		for s: Variant in _ch().call(&"get_settlements"):
			if s is Dictionary and int((s as Dictionary).get("id", 0)) == place:
				nums += ("" if nums == "" else ", ") + ScreenWords.w("valley.economy_news.food_stores_at", {"food_security": int(round(float((s as Dictionary).get("food_security", 0.0)) * 100.0))})
				break
	if body == "":
		body = "%s at %s" % [kind, session.settlement_name(place)]
	return "%s: %s." % [body, nums] if nums != "" else body + "."


func _rumour(slot: int, rid: String, place: int, tick: int, txt: String) -> void:
	if session.quest_log == null:
		return
	if session.quest_log.record_rumor(slot, {"rumor_id": rid, "settlement_id": place, "tick": tick, "text": txt}):
		rumours_recorded += 1


# ------------------------------------------------------------------ caravans for the card and the book

## The caravan Party's ETA against the Chronicle clock ({moving, eta_ticks, overdue, text}).
func caravan_eta(party: Dictionary) -> Dictionary:
	return _ChronicleFormat.caravan_eta(int(party.get("arrive", 0)), _tick(), String(party.get("status", "idle")))


func perf_report() -> Dictionary:
	return {"last_pass_usec": last_pass_usec, "arrivals_told": arrivals_told, "news_told": news_told, "road_told": road_told,
		"rumours_recorded": rumours_recorded, "valley_caravans": _caravans.size(), "snapshots": _snaps.size()}
