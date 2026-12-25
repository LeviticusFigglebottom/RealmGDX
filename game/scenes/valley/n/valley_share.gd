class_name ValleyShare
extends Node
## Lane N (docs/cloud/n/reach/caravan_share.md): a share in a cart. At the loader's stand by the east highroad the player puts
## his own goods, or coin turned into goods at the market, on a cart that goes to another town, is sold there and comes
## home with the money. Two carts take them:
##   valley    Tessa Merrow's own cart: round the valley's hamlets by turns, on set days at noon. Its road is the real
##             distance at a laden cart's pace; a storm keeps it in the yard; men on the highroad may stop it.
##   caravan   the Chronicle's caravan of the town, on the day it loads: it goes where the Chronicle sends it, is held up
##             or lost by the Chronicle's own hazards (sys_economy.cpp caravan_hazards), and this class only looks.
## It is sold at that town's board with the player's own glut there (ValleyLand.path_of, the ledger the waystone
## reads too), as far as the town's purse goes; the coin and what was not sold come back with the cart.
## What comes the other way, from his pines above Halungard (ValleyUpland), rides home on Tessa's cart as the load `upland`: the
## same road and the same men, nothing sold.
## He may walk out beside it: RoadTraffic's cart on the highroad is sent off from the town's end and escorted
## (ValleyCaravanParties). Whoever waits for the cart steps out then, and what he does decides it.
## The place itself (stand, loader, hours, prompt, card) is ValleyLand's place `carter`; this class gives its card.
## Per player slot; saved by ValleyShareSave; draws by RealmRng only; words in data/ai/cart_share.json.

const NODE_NAME := "ValleyShare"
const TICK_S := 0.25
const STREAM := RealmRng.STREAM_TRV_ENCOUNTER
const ROAD_SALT := 0x4E534852          # this file's draws on the stream
const DAY := 1440

static var _doc: Dictionary = {}

var host: Node = null
var slots: Dictionary = {}            # slot -> {loads: [load], tell: {}}, a load as ValleyShareSave keeps it
var ride: Dictionary = {}             # the walk beside the cart now: {slot, cart, tid, men: waits | out | done, ids}; not saved
var last_line := ""
var last_told := ""
var _accum := 0.0
var _seen_load := -1


static func of(p_host: Node) -> ValleyShare:
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_share.gd of:38")
	if n is ValleyShare:
		return n as ValleyShare
	zzt = LoadTrace.zz(zzt, "valley_share.gd of:40")
	var nb := ValleyShare.new()
	zzt = LoadTrace.zz(zzt, "valley_share.gd of:41")
	nb.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_share.gd of:42")
	nb.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_share.gd of:43")
	p_host.add_child(nb)
	zzt = LoadTrace.zz(zzt, "valley_share.gd of:44")
	return nb


static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _doc.is_empty():
		_doc = AiData.load_doc("cart_share")
	zzt = LoadTrace.zz(zzt, "valley_share.gd doc:50")
	return _doc


static func cfg(section: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return doc().get(section, {}) as Dictionary


static func word(key: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	return VoiceWords.fill(String(cfg("words").get(key, key)), args)


# ------------------------------------------------------------------ the rules (pure)

## The next minute Tessa's cart sets out, at or after `now`.
static func next_leave(now: int, every_days: int, leaves_min: int) -> int:
	var zzt := Time.get_ticks_usec()
	var d := now / DAY
	zzt = LoadTrace.zz(zzt, "valley_share.gd next_leave:66")
	while posmod(d, maxi(1, every_days)) != 0 or d * DAY + leaves_min <= now:
		d += 1
	zzt = LoadTrace.zz(zzt, "valley_share.gd next_leave:68")
	return d * DAY + leaves_min


## The chance (0..1) that men stop a cart: the road's danger as the waystone reads it, times the cart's slowness.
static func risk_of(road_chance: float, cleared: bool) -> float:
	var zzt := Time.get_ticks_usec()
	var r := cfg("road")
	zzt = LoadTrace.zz(zzt, "valley_share.gd risk_of:74")
	return clampf(road_chance * float(r.get("cart_mult", 1.0)) * (float(r.get("cleared_bp", 10000)) / 10000.0 if cleared else 1.0), 0.0, float(r.get("max", 0.6)))


static func risk_word(risk: float) -> String:
	var zzt := Time.get_ticks_usec()
	for row: Variant in cfg("road").get("risk_words", []):
		if risk < float((row as Array)[0]):
			return String((row as Array)[1])
	zzt = LoadTrace.zz(zzt, "valley_share.gd risk_word:81")
	return "bad"


## What men take of a load: `bp` of each good, rounded up.
static func taken(goods: Dictionary, bp: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "valley_share.gd taken:87")
	for g: Variant in goods:
		var n := int(goods[g])
		if n > 0 and bp > 0:
			out[String(g)] = mini(n, int(ceil(float(n) * float(bp) / 10000.0)))
	zzt = LoadTrace.zz(zzt, "valley_share.gd taken:91")
	return out


static func less(goods: Dictionary, away: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "valley_share.gd less:96")
	for g: Variant in goods:
		var n := int(goods[g]) - int(away.get(g, 0))
		if n > 0:
			out[String(g)] = n
	zzt = LoadTrace.zz(zzt, "valley_share.gd less:100")
	return out


static func count(goods: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_share.gd count:105")
	for g: Variant in goods:
		n += int(goods[g])
	zzt = LoadTrace.zz(zzt, "valley_share.gd count:107")
	return n


## `qty` of `good` sold one after another at the multipliers `path` (ValleyLand.path_of) out of a purse of `coin`:
## {sold, sum}.
static func sale(good: String, path: PackedInt32Array, coin: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sum := 0
	zzt = LoadTrace.zz(zzt, "valley_share.gd sale:114")
	for i in path.size() - 1:
		var unit := ValleySurfaces._stall_pays(StringName(good), path[i + 1])      # the price this one leaves
		if sum + unit > coin:
			return {"sold": i, "sum": sum}
		sum += unit
	zzt = LoadTrace.zz(zzt, "valley_share.gd sale:119")
	return {"sold": maxi(0, path.size() - 1), "sum": sum}


static func carriage(sum: int) -> int:
	var zzt := Time.get_ticks_usec()
	if sum <= 0:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_share.gd carriage:125")
	return mini(sum, maxi(int(doc().get("carriage_min_cp", 0)), sum * int(doc().get("carriage_bp", 0)) / 10000))


## Where the Chronicle's caravan of a load stands, from its party record: "out", "back", "home" or "lost". A trade run
## that turned idle, or an idle that rests longer than a homecoming does, was lost (ValleyEconomyNews._diff_caravans).
static func party_stage(party: Dictionary, was: String, now: int, left: int) -> String:
	var zzt := Time.get_ticks_usec()
	if party.is_empty():
		return "lost"
	zzt = LoadTrace.zz(zzt, "valley_share.gd party_stage:133")
	var c := cfg("caravan")
	zzt = LoadTrace.zz(zzt, "valley_share.gd party_stage:134")
	match String(party.get("status", "idle")):
		"trade":
			# A trade run after its way back was seen, or long after: that is the next journey.
			return "home" if was == "back" or now - left > int(c.get("give_up_days", 20)) * DAY else "out"
		"return":
			return "back"
	zzt = LoadTrace.zz(zzt, "valley_share.gd party_stage:140")
	var rests := int(party.get("arrive", 0)) - int(party.get("depart", 0))
	zzt = LoadTrace.zz(zzt, "valley_share.gd party_stage:141")
	if rests <= int(c.get("rest_days", 2)) * DAY:
		return "home"
	zzt = LoadTrace.zz(zzt, "valley_share.gd party_stage:143")
	return "lost"


# ------------------------------------------------------------------ who and where

func _session() -> ValleySession:
	var zzt := Time.get_ticks_usec()
	var s: Variant = host.get(&"session") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_share.gd _session:150")
	return s as ValleySession if s is ValleySession else null


func _world() -> ValleyWorld:
	var zzt := Time.get_ticks_usec()
	var w: Variant = host.get(&"world") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_share.gd _world:155")
	return w as ValleyWorld if w is ValleyWorld and is_instance_valid(w) else null


func _land() -> ValleyLand:
	var zzt := Time.get_ticks_usec()
	return ValleyLand.of(host)


func _slot() -> int:
	var zzt := Time.get_ticks_usec()
	return int(host.get(&"local_slot")) if host != null else 0


## The town whose ground the stand is on.
func _home_sid() -> int:
	var zzt := Time.get_ticks_usec()
	var w := _world()
	zzt = LoadTrace.zz(zzt, "valley_share.gd _home_sid:169")
	if w != null and w.settlement_id != 0:
		return w.settlement_id
	zzt = LoadTrace.zz(zzt, "valley_share.gd _home_sid:171")
	return _session().active_settlement_id if _session() != null else 0


func _traffic() -> RoadTraffic:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = host.get(&"ai_director") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_share.gd _traffic:176")
	if ai is AiDirector and (ai as AiDirector).traffic != null and is_instance_valid((ai as AiDirector).traffic):
		return (ai as AiDirector).traffic
	zzt = LoadTrace.zz(zzt, "valley_share.gd _traffic:178")
	return null


func _parties() -> ValleyCaravanParties:
	var zzt := Time.get_ticks_usec()
	var eco := ValleyEconomyBinding.of(host)
	zzt = LoadTrace.zz(zzt, "valley_share.gd _parties:183")
	return eco.caravans if eco != null else null


func now() -> int:
	var zzt := Time.get_ticks_usec()
	return _land().now_minutes()


func rec_of(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not slots.has(slot):
		slots[slot] = {"loads": [], "tell": {}}
	zzt = LoadTrace.zz(zzt, "valley_share.gd rec_of:193")
	return slots[slot]


## The slot's load on `cart` ("valley" | "caravan"), {} for none.
func load_on(slot: int, cart: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for l: Dictionary in rec_of(slot)["loads"]:
		if String(l["cart"]) == cart:
			return l
	zzt = LoadTrace.zz(zzt, "valley_share.gd load_on:201")
	return {}


func _party(id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_share.gd _party:206")
	if s == null or s.chronicle == null or id == 0:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_share.gd _party:208")
	var p: Variant = s.chronicle.call(&"view").call(&"party", id)
	zzt = LoadTrace.zz(zzt, "valley_share.gd _party:209")
	return p as Dictionary if p is Dictionary else {}


func _row(sid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_share.gd _row:214")
	return s.valley_map.hamlet_by_settlement(sid) if s != null and s.valley_map != null else {}


## Nobody trades in a town that is shut or dead: besieged, or a ruin.
func _shut(sid: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_share.gd _shut:220")
	if s == null:
		return true
	zzt = LoadTrace.zz(zzt, "valley_share.gd _shut:222")
	var r := s._settlement_record_by_id(sid)
	zzt = LoadTrace.zz(zzt, "valley_share.gd _shut:223")
	return r.is_empty() or bool(r.get("besieged", false)) or bool(r.get("ruined", false))


func board_bp(sid: int, good: String) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_share.gd board_bp:228")
	for r: Dictionary in (s.price_board(sid).get("goods", []) as Array) if s != null else []:
		if String(r["theme_id"]) == good:
			return clampi(int(round(float(r["index_ratio"]) * float(ValleySurfaces.BP))), ValleySurfaces.MIN_PRICE_MULT_BP, ValleySurfaces.MAX_PRICE_MULT_BP)
	zzt = LoadTrace.zz(zzt, "valley_share.gd board_bp:231")
	return ValleySurfaces.BP


## What `qty` of `good` would bring in `sid` today, before the carriage.
func worth_there(sid: int, good: String, qty: int) -> int:
	var zzt := Time.get_ticks_usec()
	return int(sale(good, _land().town_path(sid, StringName(good), qty, board_bp(sid, good)), 1 << 40)["sum"])


# ------------------------------------------------------------------ the carts that load now

## Tessa's cart as it stands in the yard: {cart, to, leaves, home, risk}, {} while it is on the road or nobody will trade.
func valley_offer(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_share.gd valley_offer:244")
	if s == null or s.valley_map == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_share.gd valley_offer:246")
	var c := cfg("valley")
	zzt = LoadTrace.zz(zzt, "valley_share.gd valley_offer:247")
	var leave := next_leave(now(), int(c.get("every_days", 4)), int(c.get("leaves_min", 720)))
	zzt = LoadTrace.zz(zzt, "valley_share.gd valley_offer:248")
	var home := _home_sid()
	zzt = LoadTrace.zz(zzt, "valley_share.gd valley_offer:249")
	var towns: Array[int] = []
	zzt = LoadTrace.zz(zzt, "valley_share.gd valley_offer:250")
	for h: Dictionary in s.valley_map.hamlets:
		var sid := int(h.get("settlement_id", 0))
		if sid != 0 and sid != home:
			towns.append(sid)
	zzt = LoadTrace.zz(zzt, "valley_share.gd valley_offer:254")
	if towns.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_share.gd valley_offer:256")
	for to: int in _round(slot, leave, towns):
		if _shut(to):
			continue
		var plan := _plan(to)
		return {"cart": "valley", "party": 0, "to": to, "leaves": leave, "way_min": int(plan["way_min"]),
			"home": leave + 2 * int(plan["way_min"]) + int(c.get("trade_min", 240)), "chance": float(plan["chance"])}
	zzt = LoadTrace.zz(zzt, "valley_share.gd valley_offer:262")
	return {}


## Where Tessa goes on the run that leaves at `leave`: by turns, the first that will trade; every other run by the town where a
## load of the slot's waits to come home (ValleyUpland.freight_town).
func _round(slot: int, leave: int, towns: Array[int]) -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var turn := leave / DAY / maxi(1, int(cfg("valley").get("every_days", 4)))
	zzt = LoadTrace.zz(zzt, "valley_share.gd _round:269")
	var out: Array[int] = []
	zzt = LoadTrace.zz(zzt, "valley_share.gd _round:270")
	var up := _land().upland
	zzt = LoadTrace.zz(zzt, "valley_share.gd _round:271")
	var waits := up.freight_town(slot) if up != null else 0
	zzt = LoadTrace.zz(zzt, "valley_share.gd _round:272")
	if waits != 0 and posmod(turn, 2) == 0:
		out.append(waits)
	zzt = LoadTrace.zz(zzt, "valley_share.gd _round:274")
	for k in towns.size():
		out.append(towns[posmod(turn + k, towns.size())])
	zzt = LoadTrace.zz(zzt, "valley_share.gd _round:276")
	return out


## Her last run that has turned for home in the upland town since minute `since`: {to, leaves (there), home, way_min, chance}, {} for none.
func upland_run(slot: int, since: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_share.gd upland_run:282")
	var up := _land().upland
	zzt = LoadTrace.zz(zzt, "valley_share.gd upland_run:283")
	if s == null or s.valley_map == null or up == null or up.freight_town(slot) == 0:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_share.gd upland_run:285")
	var sid := up.town()
	zzt = LoadTrace.zz(zzt, "valley_share.gd upland_run:286")
	var c := cfg("valley")
	zzt = LoadTrace.zz(zzt, "valley_share.gd upland_run:287")
	var every := int(c.get("every_days", 4))
	zzt = LoadTrace.zz(zzt, "valley_share.gd upland_run:288")
	var towns: Array[int] = []
	zzt = LoadTrace.zz(zzt, "valley_share.gd upland_run:289")
	for h: Dictionary in s.valley_map.hamlets:
		if int(h.get("settlement_id", 0)) not in [0, _home_sid()]:
			towns.append(int(h["settlement_id"]))
	zzt = LoadTrace.zz(zzt, "valley_share.gd upland_run:292")
	var plan := _plan(sid)
	zzt = LoadTrace.zz(zzt, "valley_share.gd upland_run:293")
	var there := int(plan["way_min"]) + int(c.get("trade_min", 240))
	zzt = LoadTrace.zz(zzt, "valley_share.gd upland_run:294")
	var leave := next_leave(now(), every, int(c.get("leaves_min", 720)))
	zzt = LoadTrace.zz(zzt, "valley_share.gd upland_run:295")
	for _i in 8:
		leave -= every * DAY
		if leave + there <= since:
			break
		if leave + there <= now() and _round(slot, leave, towns)[0] == sid:
			return {"to": sid, "leaves": leave + there, "way_min": int(plan["way_min"]), "home": leave + there + int(plan["way_min"]), "chance": float(plan["chance"])}
	zzt = LoadTrace.zz(zzt, "valley_share.gd upland_run:301")
	return {}


## Goods of the slot's that Tessa takes on up there for the road home (upland_run's answer).
func take_on(slot: int, run: Dictionary, goods: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var l := {"cart": "upland", "party": 0, "to": int(run["to"]), "leaves": int(run["leaves"]), "way_min": int(run["way_min"]), "home": int(run["home"]), "chance_bp": roundi(float(run["chance"]) * 10000.0),
		"chance": float(run["chance"]), "stage": "out", "goods": goods.duplicate(), "guarded": 0, "taken": {}, "sold": {}, "sum": 0, "paid": 0, "late_min": 0, "why": "", "cost": 0}
	zzt = LoadTrace.zz(zzt, "valley_share.gd take_on:308")
	(rec_of(slot)["loads"] as Array).append(l)
	zzt = LoadTrace.zz(zzt, "valley_share.gd take_on:309")
	if waylaid(l):
		_rob(l)


## The road to `sid` for the cart: how long, and the danger a traveller would read (his own pack does not count).
func _plan(sid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_share.gd _plan:316")
	var a := s._settlement_record_by_id(_home_sid())
	zzt = LoadTrace.zz(zzt, "valley_share.gd _plan:317")
	var b := s._settlement_record_by_id(sid)
	zzt = LoadTrace.zz(zzt, "valley_share.gd _plan:318")
	var m := Vector2(float(b.get("x", 0.0)) - float(a.get("x", 0.0)), float(b.get("z", 0.0)) - float(a.get("z", 0.0))).length()
	zzt = LoadTrace.zz(zzt, "valley_share.gd _plan:319")
	var km := maxf(0.5, m / 1000.0 if m > 10.0 else 1.8)
	zzt = LoadTrace.zz(zzt, "valley_share.gd _plan:320")
	var p := s.plan_settlement_travel(_slot(), sid, "walk")
	zzt = LoadTrace.zz(zzt, "valley_share.gd _plan:321")
	var chance := 0.0
	zzt = LoadTrace.zz(zzt, "valley_share.gd _plan:322")
	if bool(p.get("ok", false)):
		chance = maxf(0.0, float(p.get("encounter_chance", 0.0)) - float(p.get("cargo_danger", 0.0)))
	zzt = LoadTrace.zz(zzt, "valley_share.gd _plan:324")
	return {"way_min": roundi(km / float(cfg("valley").get("kph", 3.0)) * 60.0), "chance": chance}


## The Chronicle's caravan that loads in the town today, as valley_offer. Its home, its goal and its hours are the Party's.
func caravan_offer(_slot_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_share.gd caravan_offer:330")
	if s == null or s.chronicle == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_share.gd caravan_offer:332")
	var home := _home_sid()
	zzt = LoadTrace.zz(zzt, "valley_share.gd caravan_offer:333")
	var best := {}
	zzt = LoadTrace.zz(zzt, "valley_share.gd caravan_offer:334")
	for c_v: Variant in s.chronicle.call(&"view").call(&"get_active_caravans"):
		var c: Dictionary = c_v
		if String(c.get("status", "")) != "trade" or int(c.get("home", 0)) != home or int(c.get("destination", 0)) in [0, home]:
			continue
		var leaves := int(c.get("depart", 0)) + int(cfg("caravan").get("loads_min", 720))
		if now() >= leaves or now() < int(c.get("depart", 0)):
			continue
		if best.is_empty() or int(c["id"]) < int(best["party"]):
			var leg := int(c["arrive"]) - int(c["depart"])
			best = {"cart": "caravan", "party": int(c["id"]), "to": int(c["destination"]), "leaves": leaves, "way_min": leg,
				"home": int(c["arrive"]) + leg + 2 * DAY, "chance": 0.0}
	zzt = LoadTrace.zz(zzt, "valley_share.gd caravan_offer:345")
	return best


func offer(slot: int, cart: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return caravan_offer(slot) if cart == "caravan" else valley_offer(slot)


## The danger of the road for a load: the road's, and the worth of the goods that draw eyes (road_travel_live cargo_risk).
func load_risk(chance: float, goods: Dictionary) -> float:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_share.gd load_risk:355")
	var worth := 0
	zzt = LoadTrace.zz(zzt, "valley_share.gd load_risk:356")
	for g: Variant in goods:
		worth += int(goods[g]) * s.surfaces.sell_price(StringName(String(g)))
	zzt = LoadTrace.zz(zzt, "valley_share.gd load_risk:358")
	var cr := ValleyRoadTravel.cfg("cargo_risk")
	zzt = LoadTrace.zz(zzt, "valley_share.gd load_risk:359")
	var add := minf(float(cr.get("max", 0.25)), float(worth) / maxf(1.0, float(cr.get("per_cp", 500))) * float(cr.get("add", 0.05)))
	zzt = LoadTrace.zz(zzt, "valley_share.gd load_risk:360")
	var rate := clampf(float(preload("res://core/journey_knobs.gd").overrides_of(s).get("travel.encounter_rate", 1.0)), 0.0, 3.0)
	zzt = LoadTrace.zz(zzt, "valley_share.gd load_risk:361")
	return risk_of(chance + add * rate, bool(_row(_home_sid()).get("bandits_cleared", false)))


# ------------------------------------------------------------------ the card (ValleyLand's place `carter`)

func has_load(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return not (rec_of(slot)["loads"] as Array).is_empty()


func _cart_word(cart: String) -> String:
	var zzt := Time.get_ticks_usec()
	return word("cart_" + cart)


func _town(sid: int) -> String:
	var zzt := Time.get_ticks_usec()
	return _session().settlement_name(sid)


func _leave_word(at: int) -> String:
	var zzt := Time.get_ticks_usec()
	var d := at / DAY - now() / DAY
	zzt = LoadTrace.zz(zzt, "valley_share.gd _leave_word:380")
	return word("noon_today") if d <= 0 else (word("noon_tomorrow") if d == 1 else word("noon_days", {"n": d}))


func _back_word(at: int) -> String:
	var zzt := Time.get_ticks_usec()
	var d := at / DAY - now() / DAY
	zzt = LoadTrace.zz(zzt, "valley_share.gd _back_word:385")
	return word("back_today") if d <= 0 else (word("back_tomorrow") if d == 1 else word("back_days", {"n": d}))


static func goods_words(goods: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return ValleyRoadTravel.cargo_take_words(goods)


## {body, facts, choices} for the stand's card.
func rows(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	settle(slot)
	zzt = LoadTrace.zz(zzt, "valley_share.gd rows:395")
	var body := word("body")
	zzt = LoadTrace.zz(zzt, "valley_share.gd rows:396")
	var facts: Array = []
	zzt = LoadTrace.zz(zzt, "valley_share.gd rows:397")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_share.gd rows:398")
	var room := int(doc().get("room", 10))
	zzt = LoadTrace.zz(zzt, "valley_share.gd rows:399")
	var offers := {}
	zzt = LoadTrace.zz(zzt, "valley_share.gd rows:400")
	for cart: String in ["upland", "valley", "caravan"]:
		var l := load_on(slot, cart)
		var stage := String(l.get("stage", ""))
		if cart == "upland":
			if stage == "out":
				facts.append({"k": word("fact_upland"), "v": word("upland_v", {"what": goods_words(l["goods"]), "when": _back_word(int(l["home"]))})})
			elif stage == "home":
				body = word("body_home", {"who": word("upland_who"), "to": _town(int(l["to"])), "story": story(l)})
				choices.append({"id": "share:upland:collect", "text": word("collect_upland", {"what": goods_words(l["goods"])}), "enabled": true, "hint": ""})
			continue
		if stage in ["out", "back"]:
			var due := int(l["home"])
			body = word("body_out", {"who": word(cart + "_who"), "to": _town(int(l["to"])), "when": _back_word(due)}) if now() < due + 180 \
				else word("body_held", {"who": word(cart + "_who"), "why": _held_words(l)})
			facts.append({"k": word("fact_load"), "v": goods_words(l["goods"])})
			continue
		if stage in ["home", "lost"]:
			body = word("body_home", {"who": word(cart + "_who"), "to": _town(int(l["to"])), "story": story(l)}) if stage == "home" else "\"%s\"" % story(l)
			var got := int(l["paid"])
			choices.append({"id": "share:%s:collect" % cart, "text": word("collect", {"money": VoiceWords.money(got)}) if got > 0 else word("collect_goods"), "enabled": true, "hint": ""})
			continue
		var o := offer(slot, cart) if l.is_empty() else l
		if o.is_empty():
			continue
		offers[cart] = o
		var on: Dictionary = l.get("goods", {})
		var free := room - count(on)
		var risk := load_risk(float(o["chance"]), on)
		if cart == "caravan":
			body += word("body_caravan", {"to": _town(int(o["to"]))}) if body == word("body") else ""
			facts.append({"k": word("fact_car_to"), "v": _town(int(o["to"]))})
			facts.append({"k": word("fact_car_back"), "v": _back_word(int(o["home"]))})
		else:
			facts.append({"k": word("fact_to"), "v": _town(int(o["to"]))})
			facts.append({"k": word("fact_leaves"), "v": _leave_word(int(o["leaves"]))})
			facts.append({"k": word("fact_back"), "v": _back_word(int(o["home"]))})
			facts.append({"k": word("fact_road"), "v": word("road_" + risk_word(risk))})
		if not on.is_empty():
			facts.append({"k": word("fact_load"), "v": goods_words(on)})
			var early := now() < int(o["leaves"]) - int(cfg("ride").get("from_min", 360))
			choices.append({"id": "share:%s:ride" % cart, "text": word("ride", {"cart": _cart_word(cart)}), "enabled": not early and ride.is_empty(),
				"hint": word("ride_early") if early else word("ride_hint")})
			choices.append({"id": "share:%s:back" % cart, "text": word("back", {"cart": _cart_word(cart)}), "enabled": ride.is_empty(), "hint": ""})
		if free > 0:
			choices.append_array(_put_rows(slot, cart, o, free))
			if not on.is_empty():
				facts.append({"k": word("fact_room"), "v": word("room_v", {"n": free})})
	zzt = LoadTrace.zz(zzt, "valley_share.gd rows:447")
	if _land().upland != null and _land().upland.owns(slot):
		choices.append({"id": ValleyUpland.PLACE, "text": ValleyUpland.word("ask_after"), "enabled": true, "hint": ValleyUpland.word("ask_after_hint")})
	zzt = LoadTrace.zz(zzt, "valley_share.gd rows:449")
	return {"body": body, "facts": facts, "choices": choices}


func _put_rows(slot: int, cart: String, o: Dictionary, free: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_share.gd _put_rows:454")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_share.gd _put_rows:455")
	var to := int(o["to"])
	zzt = LoadTrace.zz(zzt, "valley_share.gd _put_rows:456")
	var most := int(doc().get("goods_shown", 4)) if cart == "valley" and caravan_offer(slot).is_empty() else 2
	zzt = LoadTrace.zz(zzt, "valley_share.gd _put_rows:457")
	var mine: Array = []
	zzt = LoadTrace.zz(zzt, "valley_share.gd _put_rows:458")
	for g: StringName in ValleySurfaces.BASE_PRICES:
		var n := mini(free, s.surfaces.goods_of(slot, g))
		if n > 0:
			var there := worth_there(to, String(g), n)
			var here := s.surfaces.trade_total(slot, &"sell", g, n)
			mine.append({"g": String(g), "n": n, "there": there, "here": here})
	zzt = LoadTrace.zz(zzt, "valley_share.gd _put_rows:464")
	mine.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["there"]) - int(a["here"]) > int(b["there"]) - int(b["here"]))
	zzt = LoadTrace.zz(zzt, "valley_share.gd _put_rows:465")
	for r: Dictionary in mine.slice(0, most):
		out.append({"id": "share:%s:put:%s" % [cart, r["g"]], "text": word("put", {"qty": r["n"], "good": ValleySurfaces.display_name(StringName(String(r["g"]))), "cart": _cart_word(cart)}),
			"enabled": true, "hint": word("put_hint", {"there": VoiceWords.money(int(r["there"])), "here": VoiceWords.money(int(r["here"]))})})
	zzt = LoadTrace.zz(zzt, "valley_share.gd _put_rows:468")
	var b := best_buy(slot, to, free)
	zzt = LoadTrace.zz(zzt, "valley_share.gd _put_rows:469")
	if not b.is_empty():
		out.append({"id": "share:%s:coin:%s" % [cart, b["g"]], "text": word("coin", {"qty": b["n"], "good": ValleySurfaces.display_name(StringName(String(b["g"]))), "cost": VoiceWords.money(int(b["cost"])), "cart": _cart_word(cart)}),
			"enabled": true, "hint": word("coin_hint", {"there": VoiceWords.money(int(b["there"]))})})
	zzt = LoadTrace.zz(zzt, "valley_share.gd _put_rows:472")
	return out


## The good a man with coin would send to `to`: bought at the market here (each unit dearer), at most coin_units of it,
## as many as still leave something after the carriage. {} when nothing does.
func best_buy(slot: int, to: int, free: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_share.gd best_buy:479")
	if s.surfaces.market_closed_reason != "" or s.surfaces.exchange != null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_share.gd best_buy:481")
	var best := {}
	zzt = LoadTrace.zz(zzt, "valley_share.gd best_buy:482")
	var best_net := 0
	zzt = LoadTrace.zz(zzt, "valley_share.gd best_buy:483")
	for g: StringName in ValleySurfaces.BASE_PRICES:
		var most := mini(mini(free, int(doc().get("coin_units", 6))), int(s.surfaces.market.stock.get(g, 0)))
		most = s.surfaces.units_for(slot, &"buy", g, most, s.surfaces.coin_of(slot))
		for n in range(1, most + 1):
			var cost := s.surfaces.trade_total(slot, &"buy", g, n)
			var there := worth_there(to, String(g), n)
			var net := there - carriage(there) - cost
			if net > best_net:
				best_net = net
				best = {"g": String(g), "n": n, "cost": cost, "there": there, "net": net}
	zzt = LoadTrace.zz(zzt, "valley_share.gd best_buy:493")
	return best


func choose(slot: int, choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var p := choice.split(":")
	zzt = LoadTrace.zz(zzt, "valley_share.gd choose:498")
	if p.size() < 3:
		return {"ok": false, "line": ""}
	zzt = LoadTrace.zz(zzt, "valley_share.gd choose:500")
	settle(slot)
	zzt = LoadTrace.zz(zzt, "valley_share.gd choose:501")
	var out := _choose(slot, p[1], p[2], p[3] if p.size() > 3 else "")
	zzt = LoadTrace.zz(zzt, "valley_share.gd choose:502")
	last_line = String(out.get("line", ""))
	zzt = LoadTrace.zz(zzt, "valley_share.gd choose:503")
	return out


func _choose(slot: int, cart: String, what: String, good: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_share.gd _choose:508")
	var l := load_on(slot, cart)
	zzt = LoadTrace.zz(zzt, "valley_share.gd _choose:509")
	match what:
		"put", "coin":
			var o := offer(slot, cart) if l.is_empty() else l
			if o.is_empty() or String(l.get("stage", "loading")) != "loading" or not ride.is_empty():
				return {"ok": false, "line": word("no_room")}
			var free := int(doc().get("room", 10)) - count(l.get("goods", {}))
			var g := StringName(good)
			var n := mini(free, s.surfaces.goods_of(slot, g))
			var line := "loaded"
			var cost := 0
			if what == "coin":
				var b := best_buy(slot, int(o["to"]), free)
				if b.is_empty() or String(b["g"]) != good:
					return {"ok": false, "line": word("short")}
				var had := s.surfaces.goods_of(slot, g)
				var c0 := s.surfaces.coin_of(slot)
				s.surfaces.submit(slot, &"buy", {source = &"market", good = g, qty = int(b["n"])})
				s.surfaces.flush()
				n = s.surfaces.goods_of(slot, g) - had
				cost = c0 - s.surfaces.coin_of(slot)
				line = "loaded_coin"
			if n <= 0:
				return {"ok": false, "line": word("no_room") if free <= 0 else word("short")}
			if l.is_empty():
				l = {"cart": cart, "party": int(o["party"]), "to": int(o["to"]), "leaves": int(o["leaves"]), "way_min": int(o["way_min"]), "home": int(o["home"]),
					"chance_bp": roundi(float(o["chance"]) * 10000.0), "stage": "loading", "goods": {}, "guarded": 0, "taken": {}, "sold": {}, "sum": 0, "paid": 0, "late_min": 0, "why": "", "cost": 0}
				l["chance"] = float(o["chance"])
				(rec_of(slot)["loads"] as Array).append(l)
			_carry(slot, {good: -n})
			(l["goods"] as Dictionary)[good] = int((l["goods"] as Dictionary).get(good, 0)) + n
			l["cost"] = int(l["cost"]) + cost
			return {"ok": true, "qty": n, "cost": cost, "line": word(line, {"what": goods_words({good: n}), "cost": VoiceWords.money(cost)})}
		"back":
			if String(l.get("stage", "")) != "loading" or not ride.is_empty():
				return {"ok": false, "line": ""}
			_carry(slot, l["goods"])
			(rec_of(slot)["loads"] as Array).erase(l)
			return {"ok": true, "line": word("unloaded", {"what": goods_words(l["goods"])})}
		"collect":
			if not (String(l.get("stage", "")) in ["home", "lost"]):
				return {"ok": false, "line": ""}
			var line2 := ""
			if int(l["paid"]) > 0:
				s.surfaces.credit_coin(slot, int(l["paid"]))
				line2 = word("collected", {"money": VoiceWords.money(int(l["paid"]))})
			if count(l["goods"]) > 0:
				_carry(slot, l["goods"])
				line2 = (line2 + " " + word("collected_goods", {"what": goods_words(l["goods"])})).strip_edges()
			if s.purse != null:
				s.purse.reconcile(slot)
			(rec_of(slot)["loads"] as Array).erase(l)
			return {"ok": true, "paid": int(l["paid"]), "line": line2 if line2 != "" else word("collected_none")}
		"ride":
			return _begin_ride(slot, l)
	zzt = LoadTrace.zz(zzt, "valley_share.gd _choose:563")
	return {"ok": false, "line": ""}


## Goods into (or with negative counts out of) the pack: the one purse's, the ledger follows.
func _carry(slot: int, goods: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_share.gd _carry:569")
	for g: Variant in goods:
		s.surfaces.credit_goods(slot, StringName(String(g)), int(goods[g]))
	zzt = LoadTrace.zz(zzt, "valley_share.gd _carry:571")
	if s.purse != null:
		s.purse.reconcile(slot)


# ------------------------------------------------------------------ the road (every quarter of a second, and at a look)

## Brings the slot's loads up to the hour, through as many steps as the time that passed holds.
func settle(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	if _session() == null or not slots.has(slot):
		return
	zzt = LoadTrace.zz(zzt, "valley_share.gd settle:581")
	for l: Dictionary in (rec_of(slot)["loads"] as Array).duplicate():
		if int(ride.get("slot", -1)) == slot and String(ride.get("cart", "")) == String(l["cart"]):
			continue                       # he walks beside it: it is where he is
		for _i in 12:
			if not (_step_caravan(slot, l) if String(l["cart"]) == "caravan" else _step_valley(slot, l)):
				break


func _step_valley(slot: int, l: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var t := now()
	zzt = LoadTrace.zz(zzt, "valley_share.gd _step_valley:591")
	var c := cfg("valley")
	zzt = LoadTrace.zz(zzt, "valley_share.gd _step_valley:592")
	if String(l["cart"]) == "upland":
		if String(l["stage"]) == "out" and t >= int(l["home"]):
			_come_home(slot, l)
		return false
	zzt = LoadTrace.zz(zzt, "valley_share.gd _step_valley:596")
	match String(l["stage"]):
		"loading":
			if t < int(l["leaves"]):
				return false
			var ws: Object = _session().weather_sim
			var sky := String(ws.get(&"weather_state")) if ws != null else ""
			if sky in (c.get("weather_holds", []) as Array) and int(l["late_min"]) < 3 * DAY and int(l["guarded"]) == 0:
				_late(l, int(c.get("held_min", DAY)), "weather")
				return true
			_leave(slot, l)
			return true
		"out":
			if t < int(l["leaves"]) + int(l["way_min"]):
				return false
			_sell(l)
			l["stage"] = "back"
			return true
		"back":
			if t < int(l["home"]):
				return false
			_come_home(slot, l)
	zzt = LoadTrace.zz(zzt, "valley_share.gd _step_valley:617")
	return false


func _late(l: Dictionary, minutes: int, why: String) -> void:
	var zzt := Time.get_ticks_usec()
	l["leaves"] = int(l["leaves"]) + minutes
	zzt = LoadTrace.zz(zzt, "valley_share.gd _late:622")
	l["home"] = int(l["home"]) + minutes
	zzt = LoadTrace.zz(zzt, "valley_share.gd _late:623")
	l["late_min"] = int(l["late_min"]) + minutes
	zzt = LoadTrace.zz(zzt, "valley_share.gd _late:624")
	l["why"] = why


## Do men wait for this cart? Drawn once from the world and its day, whoever looks and whenever.
func waylaid(l: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var day := (int(l["leaves"]) - int(l["late_min"])) / DAY
	zzt = LoadTrace.zz(zzt, "valley_share.gd waylaid:630")
	var roll := RealmRng.draw_f01(_session().world_seed, ROAD_SALT, STREAM, day, 2 if String(l["cart"]) == "upland" else 1)
	zzt = LoadTrace.zz(zzt, "valley_share.gd waylaid:631")
	return String(l["cart"]) in ["valley", "upland"] and roll < load_risk(float(l["chance"]), l["goods"])


func _leave(slot: int, l: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	_news(slot, word("news_left", {"who": word(String(l["cart"]) + "_who"), "to": _town(int(l["to"])), "what": goods_words(l["goods"])}))
	zzt = LoadTrace.zz(zzt, "valley_share.gd _leave:636")
	if int(l["guarded"]) == 0 and waylaid(l):
		_rob(l)
	zzt = LoadTrace.zz(zzt, "valley_share.gd _leave:638")
	l["stage"] = "out"


func _rob(l: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var r := cfg("road")
	zzt = LoadTrace.zz(zzt, "valley_share.gd _rob:643")
	var away := taken(l["goods"], int(r.get("take_bp", 0)))
	zzt = LoadTrace.zz(zzt, "valley_share.gd _rob:644")
	l["taken"] = away
	zzt = LoadTrace.zz(zzt, "valley_share.gd _rob:645")
	l["goods"] = less(l["goods"], away)
	zzt = LoadTrace.zz(zzt, "valley_share.gd _rob:646")
	_late(l, int(r.get("late_min", 0)), "men")


func _step_caravan(slot: int, l: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var was := String(l["stage"])
	zzt = LoadTrace.zz(zzt, "valley_share.gd _step_caravan:651")
	if was in ["home", "lost"]:
		return false
	zzt = LoadTrace.zz(zzt, "valley_share.gd _step_caravan:653")
	var p := _party(int(l["party"]))
	zzt = LoadTrace.zz(zzt, "valley_share.gd _step_caravan:654")
	var is_at := party_stage(p, was, now(), int(l["leaves"]))
	zzt = LoadTrace.zz(zzt, "valley_share.gd _step_caravan:655")
	if was == "loading":
		if now() < int(l["leaves"]) and is_at == "out":
			return false
		_leave(slot, l)
		return true
	zzt = LoadTrace.zz(zzt, "valley_share.gd _step_caravan:660")
	_hear_delay(l, p)
	zzt = LoadTrace.zz(zzt, "valley_share.gd _step_caravan:661")
	if is_at == "lost":
		# Lost on the way out, the load is gone; lost on the way home, the purse is.
		l["stage"] = "lost"
		l["why"] = "purse" if was == "back" else "load"
		l["taken"] = (l["goods"] as Dictionary).duplicate() if was == "out" else {}
		l["goods"] = {}
		l["paid"] = 0
		_news(slot, word("news_lost", {"who": word("caravan_who"), "to": _town(int(l["to"])), "what": goods_words(l["taken"] if was == "out" else l["sold"])}))
		_told_next(slot, l)
		return false
	zzt = LoadTrace.zz(zzt, "valley_share.gd _step_caravan:671")
	if is_at == was:
		return false
	zzt = LoadTrace.zz(zzt, "valley_share.gd _step_caravan:673")
	if was == "out":
		_sell(l)
		l["stage"] = "back"
		return true
	zzt = LoadTrace.zz(zzt, "valley_share.gd _step_caravan:677")
	_come_home(slot, l)
	zzt = LoadTrace.zz(zzt, "valley_share.gd _step_caravan:678")
	return false


## A hold-up of the Chronicle's caravan, in the news' own words (ValleyEconomyNews.road_delays).
func _hear_delay(l: Dictionary, p: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var eco := ValleyEconomyBinding.of(host)
	zzt = LoadTrace.zz(zzt, "valley_share.gd _hear_delay:684")
	var held: Dictionary = eco.news.road_delays.get(int(l["party"]), {}) if eco != null and eco.news != null else {}
	zzt = LoadTrace.zz(zzt, "valley_share.gd _hear_delay:685")
	if not held.is_empty() and String(l["why"]) != eco.news.because_text(held):
		l["why"] = eco.news.because_text(held)
	zzt = LoadTrace.zz(zzt, "valley_share.gd _hear_delay:687")
	if String(p.get("status", "")) == "return":
		l["home"] = maxi(int(l["home"]), int(p.get("arrive", 0)))


## Sold in the town it came to: at that board, with the player's own glut there, out of a purse that ends somewhere.
func _sell(l: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var sid := int(l["to"])
	zzt = LoadTrace.zz(zzt, "valley_share.gd _sell:694")
	if _shut(sid):
		l["why"] = "shut"
		return
	zzt = LoadTrace.zz(zzt, "valley_share.gd _sell:697")
	var coin := int(doc().get("town_purse_cp", 600))
	zzt = LoadTrace.zz(zzt, "valley_share.gd _sell:698")
	var goods: Dictionary = l["goods"]
	zzt = LoadTrace.zz(zzt, "valley_share.gd _sell:699")
	var keys := goods.keys()
	zzt = LoadTrace.zz(zzt, "valley_share.gd _sell:700")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "valley_share.gd _sell:701")
	for g: Variant in keys:
		var r := _land().sell_in_town(sid, StringName(String(g)), int(goods[g]), board_bp(sid, String(g)), coin)
		if int(r["sold"]) > 0:
			(l["sold"] as Dictionary)[String(g)] = int(r["sold"])
			l["sum"] = int(l["sum"]) + int(r["sum"])
			coin -= int(r["sum"])
	zzt = LoadTrace.zz(zzt, "valley_share.gd _sell:707")
	l["goods"] = less(goods, l["sold"])
	zzt = LoadTrace.zz(zzt, "valley_share.gd _sell:708")
	l["paid"] = int(l["sum"]) - carriage(int(l["sum"]))


func _come_home(slot: int, l: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	l["stage"] = "home"
	zzt = LoadTrace.zz(zzt, "valley_share.gd _come_home:713")
	_news(slot, word("news_back", {"who": word(String(l["cart"]) + "_who"), "to": _town(int(l["to"]))}))
	zzt = LoadTrace.zz(zzt, "valley_share.gd _come_home:714")
	_told_next(slot, l)


func _held_words(l: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var why := String(l["why"])
	zzt = LoadTrace.zz(zzt, "valley_share.gd _held_words:719")
	if why in ["weather", "men"]:
		return word("held_" + why)
	zzt = LoadTrace.zz(zzt, "valley_share.gd _held_words:721")
	return word("held_road", {"why": why}) if why != "" and why != "shut" else ""


## What came of the load, in the loader's words.
func story(l: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if String(l["stage"]) == "lost":
		return word("story_lost_purse") if String(l["why"]) == "purse" else word("story_lost")
	zzt = LoadTrace.zz(zzt, "valley_share.gd story:728")
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_share.gd story:729")
	var to := _town(int(l["to"]))
	zzt = LoadTrace.zz(zzt, "valley_share.gd story:730")
	if not (l["taken"] as Dictionary).is_empty():
		out.append(word("story_taken", {"what": goods_words(l["taken"])}))
	elif int(l["guarded"]) == 1:
		out.append(word("story_guarded"))
	zzt = LoadTrace.zz(zzt, "valley_share.gd story:734")
	if String(l["cart"]) == "upland":
		out.append(word("story_upland" if count(l["goods"]) > 0 else "story_upland_none", {"what": goods_words(l["goods"])}))
		return " ".join(PackedStringArray(out))
	zzt = LoadTrace.zz(zzt, "valley_share.gd story:737")
	if int(l["sum"]) > 0:
		out.append(word("story_sold", {"what": goods_words(l["sold"]), "sum": VoiceWords.money(int(l["sum"])), "to": to, "carriage": VoiceWords.money(carriage(int(l["sum"])))}))
	zzt = LoadTrace.zz(zzt, "valley_share.gd story:739")
	if count(l["goods"]) > 0:
		out.append(word("story_shut" if String(l["why"]) == "shut" else "story_unsold", {"to": to, "what": goods_words(l["goods"])}))
	zzt = LoadTrace.zz(zzt, "valley_share.gd story:741")
	if int(l["late_min"]) >= DAY:
		out.append(word("story_late", {"n": VoiceWords.count(int(l["late_min"]) / DAY, "day")}))
	zzt = LoadTrace.zz(zzt, "valley_share.gd story:743")
	if String(l["why"]) != "men":
		out.append(_held_words(l))
	zzt = LoadTrace.zz(zzt, "valley_share.gd story:745")
	return " ".join(PackedStringArray(out)).strip_edges()


# ------------------------------------------------------------------ told by a person

func _told_next(slot: int, l: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var kind := "good"
	zzt = LoadTrace.zz(zzt, "valley_share.gd _told_next:752")
	if String(l["stage"]) == "lost":
		kind = "lost"
	elif not (l["taken"] as Dictionary).is_empty():
		kind = "robbed"
	elif int(l["guarded"]) == 1:
		kind = "guarded"
	elif String(l["cart"]) == "upland":
		kind = "upland"
	elif count(l["goods"]) > 0:
		kind = "poor"
	zzt = LoadTrace.zz(zzt, "valley_share.gd _told_next:762")
	var top := ""
	zzt = LoadTrace.zz(zzt, "valley_share.gd _told_next:763")
	for g: Variant in (l["sold"] as Dictionary):
		if top == "" or int(l["sold"][g]) > int(l["sold"][top]):
			top = String(g)
	zzt = LoadTrace.zz(zzt, "valley_share.gd _told_next:766")
	rec_of(slot)["tell"] = {"kind": kind, "good": top, "to": int(l["to"]), "day": now() / DAY}


## Tessa Merrow, met in the street, says how it went with him: once, within some days.
func _try_tell(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var t: Dictionary = rec_of(slot).get("tell", {})
	zzt = LoadTrace.zz(zzt, "valley_share.gd _try_tell:772")
	if t.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_share.gd _try_tell:774")
	var tc := cfg("tell")
	zzt = LoadTrace.zz(zzt, "valley_share.gd _try_tell:775")
	if now() / DAY > int(t["day"]) + int(tc.get("keep_days", 12)):
		rec_of(slot)["tell"] = {}
		return
	zzt = LoadTrace.zz(zzt, "valley_share.gd _try_tell:778")
	var a := _land()._actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_share.gd _try_tell:779")
	var res := _land()._residents()
	zzt = LoadTrace.zz(zzt, "valley_share.gd _try_tell:780")
	if a == null or res == null or res.gate == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_share.gd _try_tell:782")
	for ag: ValleyResidents.Agent in res.agents:
		if ag.key != String(doc().get("teller", "")) or (ag.phase != ValleyResidents.PH_AT and ag.phase != ValleyResidents.PH_WALK):
			continue
		if Vector2(ag.pos.x - a.global_position.x, ag.pos.z - a.global_position.z).length() > float(tc.get("reach_m", 6.0)):
			return
		rec_of(slot)["tell"] = {}
		var said := word("tell_" + String(t["kind"]), {"to": _town(int(t["to"])), "good": ValleySurfaces.display_name(StringName(String(t["good"]))).to_lower()})
		last_told = "%s: %s" % [ag.speaker, said]
		res.gate.say(ag.speaker, said, {"speaker_pos": ag.pos, "listener_pos": a.global_position, "listener_forward": -a.global_transform.basis.z,
			"priority": AmbientBarkGate.PRIORITY_BARK, "head_node": ag.rig if (ag.drawn and ag.rig != null) else null,
			"head_height": ag.rig.height if ag.rig != null else 1.7})
		_journal(slot, last_told)
		return


func _news(slot: int, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	if slot == _slot():
		_land()._toast(text)
	zzt = LoadTrace.zz(zzt, "valley_share.gd _news:800")
	_journal(slot, text)


func _journal(slot: int, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_share.gd _journal:805")
	if s != null and s.surfaces != null and s.surfaces.has_player(slot):
		s.surfaces.submit(slot, &"add_journal", {"kind": "road", "title": word("title_news"), "body": text})
		s.surfaces.flush()


# ------------------------------------------------------------------ beside the cart

func _begin_ride(slot: int, l: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if String(l.get("stage", "")) != "loading" or not ride.is_empty():
		return {"ok": false, "line": ""}
	zzt = LoadTrace.zz(zzt, "valley_share.gd _begin_ride:815")
	if now() < int(l["leaves"]) - int(cfg("ride").get("from_min", 360)):
		return {"ok": false, "line": word("ride_early")}
	zzt = LoadTrace.zz(zzt, "valley_share.gd _begin_ride:817")
	var tr := _traffic()
	zzt = LoadTrace.zz(zzt, "valley_share.gd _begin_ride:818")
	var cp := _parties()
	zzt = LoadTrace.zz(zzt, "valley_share.gd _begin_ride:819")
	var tid := tr.send_off(String(cfg("ride").get("road", ""))) if tr != null else 0
	zzt = LoadTrace.zz(zzt, "valley_share.gd _begin_ride:820")
	if cp == null or tid == 0:
		return {"ok": false, "line": word("ride_no_cart")}
	zzt = LoadTrace.zz(zzt, "valley_share.gd _begin_ride:822")
	cp.bind_cart(tid, int(l["party"]))
	zzt = LoadTrace.zz(zzt, "valley_share.gd _begin_ride:823")
	var r := cp.begin_escort(slot, tid)
	zzt = LoadTrace.zz(zzt, "valley_share.gd _begin_ride:824")
	if not bool(r.get("ok", false)):
		return {"ok": false, "line": word("ride_no_cart")}
	zzt = LoadTrace.zz(zzt, "valley_share.gd _begin_ride:826")
	ride = {"slot": slot, "cart": String(l["cart"]), "tid": tid, "men": "waits" if waylaid(l) else "done", "ids": []}
	zzt = LoadTrace.zz(zzt, "valley_share.gd _begin_ride:827")
	return {"ok": true, "line": word("ride_out"), "close": true}


## The walk beside the cart: the men step out when it has gone at_m, the cart stands while they are fought, and it is
## over when the stretch is walked, when he falls behind, or when they have the cart.
func _tick_ride() -> void:
	var zzt := Time.get_ticks_usec()
	if ride.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_share.gd _tick_ride:835")
	var slot := int(ride["slot"])
	zzt = LoadTrace.zz(zzt, "valley_share.gd _tick_ride:836")
	var cp := _parties()
	zzt = LoadTrace.zz(zzt, "valley_share.gd _tick_ride:837")
	var tr := _traffic()
	zzt = LoadTrace.zz(zzt, "valley_share.gd _tick_ride:838")
	var l := load_on(slot, String(ride["cart"]))
	zzt = LoadTrace.zz(zzt, "valley_share.gd _tick_ride:839")
	if cp == null or tr == null or l.is_empty():
		_end_ride()
		return
	zzt = LoadTrace.zz(zzt, "valley_share.gd _tick_ride:842")
	var tid := int(ride["tid"])
	zzt = LoadTrace.zz(zzt, "valley_share.gd _tick_ride:843")
	var a := _land()._actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_share.gd _tick_ride:844")
	var rc := cfg("road")
	zzt = LoadTrace.zz(zzt, "valley_share.gd _tick_ride:845")
	if String(ride["men"]) == "out":
		var enc := host.get(&"combat_encounters") as ValleyCombatEncounters
		var up := 0
		for id: Variant in (ride["ids"] as Array):
			up += 1 if enc != null and bool((enc._targets_by_id.get(String(id), {}) as Dictionary).get("alive", false)) else 0
		var at: Vector3 = tr.group_pos(tid)
		var off := Vector2(a.global_position.x - at.x, a.global_position.z - at.z).length() if a != null else INF
		var down: bool = a == null or a.is_down()
		if up == 0:
			ride["men"] = "done"
			l["guarded"] = 1                # beaten off: nobody else waits on this road today
			tr.held.erase(tid)
			_land()._toast(word("ride_won"))
		elif down or off > float(rc.get("give_up_m", 38.0)):
			_rob(l)
			_land()._toast(word("ride_robbed", {"what": goods_words(l["taken"])}))
			cp.end_escort(slot)
			_journal(slot, word("ride_robbed", {"what": goods_words(l["taken"])}))
			_end_ride()
			l["stage"] = "out"
		return
	zzt = LoadTrace.zz(zzt, "valley_share.gd _tick_ride:866")
	var e := cp.escort_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_share.gd _tick_ride:867")
	if not e.is_empty() and int(e["traffic_id"]) == tid:
		if String(ride["men"]) == "waits" and float(e["progress_m"]) >= float(rc.get("at_m", 40.0)):
			_men_out(slot, tid)
		return
	zzt = LoadTrace.zz(zzt, "valley_share.gd _tick_ride:871")
	var done := String(cp.last_outcome.get("outcome", "")) == "escort_completed" and int(cp.last_outcome.get("traffic_id", 0)) == tid
	zzt = LoadTrace.zz(zzt, "valley_share.gd _tick_ride:872")
	if done:
		l["guarded"] = 1
		_news(slot, word("ride_done"))
		_leave(slot, l)
	else:
		_land()._toast(word("ride_left"))
		_leave(slot, l)                    # it goes on without him, and whoever waits, waits
	# It left when it left: a walk begun before noon brings it there, and home, the sooner.
	zzt = LoadTrace.zz(zzt, "valley_share.gd _tick_ride:880")
	var early := int(l["leaves"]) - now()
	zzt = LoadTrace.zz(zzt, "valley_share.gd _tick_ride:881")
	if String(l["cart"]) == "valley" and early > 0 and (l["taken"] as Dictionary).is_empty():
		l["leaves"] = int(l["leaves"]) - early
		l["home"] = int(l["home"]) - early
	zzt = LoadTrace.zz(zzt, "valley_share.gd _tick_ride:884")
	_end_ride()


func _men_out(slot: int, tid: int) -> void:
	var zzt := Time.get_ticks_usec()
	var tr := _traffic()
	zzt = LoadTrace.zz(zzt, "valley_share.gd _men_out:889")
	var rt := ValleyRoadTravel.of(host)
	zzt = LoadTrace.zz(zzt, "valley_share.gd _men_out:890")
	var w := _world()
	zzt = LoadTrace.zz(zzt, "valley_share.gd _men_out:891")
	var rc := cfg("road")
	zzt = LoadTrace.zz(zzt, "valley_share.gd _men_out:892")
	var ahead := tr.point_ahead(tid, float(rc.get("ahead_m", 13.0)))
	zzt = LoadTrace.zz(zzt, "valley_share.gd _men_out:893")
	var at: Vector3 = ahead["pos"]
	zzt = LoadTrace.zz(zzt, "valley_share.gd _men_out:894")
	if w != null:
		at.y = w.ground_y_at(at.x, at.z)
	zzt = LoadTrace.zz(zzt, "valley_share.gd _men_out:896")
	ride["ids"] = rt._spawn_bandits(slot, at, ahead["dir"], int(rc.get("men", 2)))
	zzt = LoadTrace.zz(zzt, "valley_share.gd _men_out:897")
	ride["men"] = "out"
	zzt = LoadTrace.zz(zzt, "valley_share.gd _men_out:898")
	tr.held[tid] = true
	zzt = LoadTrace.zz(zzt, "valley_share.gd _men_out:899")
	var enc := host.get(&"combat_encounters") as ValleyCombatEncounters
	zzt = LoadTrace.zz(zzt, "valley_share.gd _men_out:900")
	for id: Variant in (ride["ids"] as Array):
		var f: Dictionary = enc._targets_by_id.get(String(id), {}) if enc != null else {}
		if not f.is_empty():
			f["aggro"] = true
	zzt = LoadTrace.zz(zzt, "valley_share.gd _men_out:904")
	_land()._toast(word("ride_men"))


func _end_ride() -> void:
	var zzt := Time.get_ticks_usec()
	var tr := _traffic()
	zzt = LoadTrace.zz(zzt, "valley_share.gd _end_ride:909")
	if tr != null:
		tr.held.erase(int(ride.get("tid", 0)))
	zzt = LoadTrace.zz(zzt, "valley_share.gd _end_ride:911")
	var enc := host.get(&"combat_encounters") as ValleyCombatEncounters
	zzt = LoadTrace.zz(zzt, "valley_share.gd _end_ride:912")
	if enc != null and String(ride.get("men", "")) == "out":
		for id: Variant in (ride.get("ids", []) as Array):
			enc.remove_battle_fighter(String(id))
	zzt = LoadTrace.zz(zzt, "valley_share.gd _end_ride:915")
	ride = {}


# ------------------------------------------------------------------ the clock, the save

func build() -> void:
	var zzt := Time.get_ticks_usec()
	ride = {}
	zzt = LoadTrace.zz(zzt, "valley_share.gd build:922")
	var ad := ValleyShareSave.adapter_of(_session())
	zzt = LoadTrace.zz(zzt, "valley_share.gd build:923")
	if ad == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_share.gd build:925")
	if ad.load_seq != _seen_load:
		_seen_load = ad.load_seq
		slots.clear()
		for sk: Variant in ad.restored.keys():
			slots[int(sk)] = ValleyShareSave.read_slot(ad.restored[sk])
		ad.restored.clear()
	zzt = LoadTrace.zz(zzt, "valley_share.gd build:931")
	ad.capture_slot = capture_slot


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	var ad := ValleyShareSave.adapter_of(_session())
	zzt = LoadTrace.zz(zzt, "valley_share.gd _exit_tree:936")
	if ad != null and ad.capture_slot == Callable(self, &"capture_slot"):
		for sk: Variant in slots.keys():
			ad.to_dict(int(sk))
		ad.capture_slot = Callable()


func capture_slot(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ValleyShareSave.make_slot(slots[slot]) if slots.has(slot) else {}


func _process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_accum += dt
	zzt = LoadTrace.zz(zzt, "valley_share.gd _process:948")
	if _accum < TICK_S or _session() == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_share.gd _process:950")
	_accum = 0.0
	zzt = LoadTrace.zz(zzt, "valley_share.gd _process:951")
	_tick_ride()
	zzt = LoadTrace.zz(zzt, "valley_share.gd _process:952")
	for sk: Variant in slots.keys():
		settle(int(sk))
	zzt = LoadTrace.zz(zzt, "valley_share.gd _process:954")
	if slots.has(_slot()):
		_try_tell(_slot())
