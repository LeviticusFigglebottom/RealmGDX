class_name ValleyHaggle
extends RefCounted
## Haggling at a market stall (cloud W; spec A61, V133: talk moves a price). The rules are data/dialogue/attitudes.json
## `haggle` (offer bands, patience, the lowest a keeper takes), written long ago and read by nothing in the walked town.
## One talk a day with each keeper, either his prices down or his payments up; what is struck holds at his stall until the
## day is out (ValleySurfaces `deals`, saved with the slot). No die is thrown: his temper, what he thinks of the player,
## the player's trade and the day decide, so a keeper can be known. Tunables: data/travel/road_travel_live.json `haggle`.

const BP := 10000
const E := preload("res://people/people_enums.gd")

static var _rules: Dictionary = {}


static func rules() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _rules.is_empty():
		var raw: Variant = DataRoot.load_json("dialogue/attitudes.json")
		_rules = (raw as Dictionary).get("haggle", {}) if raw is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd rules:19")
	return _rules


static func cfg() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ValleyRoadTravel.cfg("haggle")


## Where a talk with this keeper begins: {ask, floor, patience}. ask and floor are shares (bp) of the board's price: what
## he asks now, and the lowest he will ever take. `opinion` is his of the player (-1000..1000), `trade` the player's level.
static func opening(traits: Array, opinion: int, trade: int, day_seed: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := cfg()
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd opening:30")
	var op := float(opinion) / 10.0
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd opening:31")
	var give := 0.1 + E.pole(traits, &"generous") / 100.0 * 0.15 + op / 100.0 * 0.1 + minf(float(trade), 100.0) / 100.0 * 0.15
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd opening:32")
	var mood := float(posmod(day_seed, 7) - 3) / 100.0
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd opening:33")
	var low := clampi(int(round((1.0 - give - mood) * BP)), int(c.get("floor_min_bp", 8000)), int(c.get("floor_max_bp", 9600)))
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd opening:34")
	var pat := roundi(1.0 + maxf(E.pole(traits, &"calm"), 0) / 35.0 + maxf(op, 0.0) / 50.0 - maxf(E.pole(traits, &"hot"), 0) / 50.0)
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd opening:35")
	return {"ask": BP, "floor": low, "patience": maxi(1, pat), "done": false}


## The band `offer` (bp of the board's price) falls in: insult, lowball, close, fair.
static func band_of(offer: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for b: Dictionary in rules().get("offer_bands", []):
		if float(offer) / BP <= float(b.get("ratio_max", 99.0)):
			return b
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd band_of:43")
	return {}


## One offer. Changes `t` and returns {end: "" | "deal" | "walkout", symbol, opinion (the keeper's, -1000..1000)}.
static func offer(t: Dictionary, bp: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if bp >= int(t.floor) or bp >= int(t.ask):
		t["ask"] = mini(int(t.ask), bp)
		t["done"] = true
		return {"end": "deal", "symbol": "haggle.accept", "opinion": 0}
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd offer:52")
	var b := band_of(bp)
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd offer:53")
	var id := String(b.get("id", "close"))
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd offer:54")
	var op := 0
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd offer:55")
	match id:
		"insult":
			t["patience"] = int(t.patience) - 2
			op = -30
		"close":        # he comes half the way once, never under his lowest; to be pressed again tries his patience
			t["patience"] = int(t.patience) - int(bool(t.get("met", false)))
			t["met"] = true
			@warning_ignore("integer_division")
			t["ask"] = maxi(int(t.floor), (int(t.ask) + bp) / 2)
		_:
			t["patience"] = int(t.patience) - 1
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd offer:66")
	if int(t.patience) <= 0:
		t["ask"] = int(cfg().get("sour_bp", 10500))      # he has had enough: today he asks a little more of this one
		t["done"] = true
		return {"end": "walkout", "symbol": String((rules().get("end_states", {}) as Dictionary).get("walkout", "haggle.walkout")), "opinion": op}
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd offer:70")
	return {"end": "", "symbol": String(b.get("symbol", "haggle.counter")), "opinion": op}


# ------------------------------------------------------------------ the talk's card, one for every town's stalls

static func sell_bp(bp: int) -> int:
	var zzt := Time.get_ticks_usec()
	@warning_ignore("integer_division")
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd sell_bp:77")
	return BP * BP / maxi(1, bp)


## The sum a share `bp` stands for at `market_id`: of his price when buying; when selling, the same share the other way round.
static func sum_of(sf: ValleySurfaces, slot: int, good: StringName, bp: int, buying: bool, market_id: StringName = &"") -> int:
	var zzt := Time.get_ticks_usec()
	if buying:
		return ValleySurfaces.struck_cp(sf.buy_price_for(slot, good, market_id), bp)
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd sum_of:84")
	return ValleySurfaces.struck_cp(sf.sell_price_for(slot, good, market_id), sell_bp(bp))


## What the talk is about: the dearest ware of his `line` when buying, the player's own best good when selling.
static func good_of(sf: ValleySurfaces, slot: int, line: Array, buying: bool, market_id: StringName = &"") -> StringName:
	var zzt := Time.get_ticks_usec()
	var best := &""
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd good_of:90")
	for g: Variant in (line if buying else ValleySurfaces.BASE_PRICES.keys()):
		var gn := StringName(str(g))
		if (buying or sf.goods_of(slot, gn) > 0) and (best == &"" or sf.buy_price(gn, market_id) > sf.buy_price(best, market_id)):
			best = gn
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd good_of:94")
	return best if best != &"" else &"grain"


## {body, choices} of the talk `t` with `keeper_name`: `said` is his answer in words.
static func talk_card(sf: ValleySurfaces, slot: int, t: Dictionary, keeper_name: String, line: Array, said: String, market_id: StringName = &"") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := cfg()
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd talk_card:100")
	var buying := String(t.side) == "buy"
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd talk_card:101")
	var good := good_of(sf, slot, line, buying, market_id)
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd talk_card:102")
	var ask := sum_of(sf, slot, good, int(t.ask), buying, market_id)
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd talk_card:103")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd talk_card:104")
	var seen := [ask]
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd talk_card:105")
	for bp_v: Variant in c.get("offers", [9000, 8000, 7000, 5000]):
		var sum := sum_of(sf, slot, good, int(bp_v), buying, market_id)
		if int(bp_v) >= int(t.ask) or sum in seen:
			continue
		seen.append(sum)
		choices.append({"id": "offer:%d" % int(bp_v), "text": String(c.get("offer_buy" if buying else "offer_sell", "%s")) % VoiceWords.money(sum), "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd talk_card:111")
	if int(t.ask) < BP:
		choices.append({"id": "take", "text": String(c.get("take", "%s")) % VoiceWords.money(ask), "enabled": true})
	else:
		choices.append({"id": "turn", "text": String(c.get("turn_sell" if buying else "turn_buy", "")), "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd talk_card:115")
	choices.append({"id": "leave", "text": String(c.get("leave", "leave")), "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd talk_card:116")
	var moods: Array = c.get("patience", [""])
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd talk_card:117")
	return {"choices": choices, "body": "%s\n%s\n%s" % [said, String(c.get("ask_buy" if buying else "ask_sell", "%s %s %s")) % [keeper_name, VoiceWords.money(ask), ValleySurfaces.display_name(good).to_lower()],
		String(moods[clampi(int(t.patience), 0, moods.size() - 1)])]}


static func plain(symbol: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((cfg().get("plain", {}) as Dictionary).get(symbol, ""))


## The row on a stall's card: open once a day.
static func row(sf: ValleySurfaces, slot: int, keeper: int, day: int, keeper_name: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := cfg()
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd row:128")
	var d := sf.deal_with(slot, keeper, day)
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd row:129")
	var hint := String(c.get("row_hint", ""))
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd row:130")
	if not d.is_empty():
		var sour := int(d.bp) > BP if String(d.side) == "buy" else int(d.bp) < BP
		hint = String(c.get("row_sour" if sour else "row_done", "%s")) % keeper_name
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd row:133")
	return {"id": "haggle", "text": String(c.get("row", "%s")) % keeper_name, "enabled": d.is_empty(), "hint": hint}


## What was settled holds at this keeper's stall until the day is out. Returns the words for it ("" when nothing moved).
static func strike(sf: ValleySurfaces, slot: int, keeper: int, day: int, t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var c := cfg()
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd strike:139")
	var buying := String(t.side) == "buy"
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd strike:140")
	var bp := int(t.ask) if buying else mini(sell_bp(int(t.ask)), int(c.get("sell_most_bp", 11500)))
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd strike:141")
	sf.strike_deal(slot, keeper, day, String(t.side), bp)
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd strike:142")
	if (bp < BP) == buying and bp != BP:
		@warning_ignore("integer_division")
		return String(c.get("deal_buy" if buying else "deal_sell", "%s")) % (absi(bp - BP) / 100)
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd strike:145")
	return ""


## The temper of a keeper whom no store knows (a seller of the country's towns): his own for good, by who he is.
static func temper_of(keeper: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd temper_of:151")
	for i in E.TRAIT_POLES.size():
		out.append(posmod(hash(keeper * 31 + i * 7919), 121) - 60)
	zzt = LoadTrace.zz(zzt, "valley_haggle.gd temper_of:153")
	return out
