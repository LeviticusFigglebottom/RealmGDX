class_name SettlementServices
extends Node
## Shops and beds of the outlying settlements (docs/slice/b1/SETTLEMENTS.md section 13), region on only.
##
## Every stall of a settlement's cast (SettlementPeople.cast: a market piece, or a selling work building's door) and
## every inn bed (service kind "bed", at the inn's door) is an interactable at its world spot. The interact key there
## (LivingValley lists the stall or bed in its pick, `point_near`; `SettlementServices.interact` for tools) opens the shared
## interaction card, as Belorgard's stall does (ValleyDeedsPresenter.open_stall), with that settlement's goods at its
## own prices (SettlementPeople.prices_for: the Chronicle's get_settlement_prices when the journey has them).
## Buying and selling go through ValleySurfaces like Belorgard's market (the canonical &"buy"/&"sell" with
## args.market = the settlement's market id, opened in ValleySurfaces.markets); a bed is &"rent_room" at the inn's
## rate plus &"rest", then the living clock runs to morning (ValleyOrientation.after_rest), as the Flagon's rest does.
##
## The pure parts (points_of, open_market, buy, sell, rest) take a design / surfaces / slot and touch no node, so the
## tests run them headless. Per player slot (the host's local_slot); no singletons. Tunables: "services" in
## data/world/settlement_rules.json. Region off (no design): interact() returns false before anything is made.

const NODE_NAME := "SettlementServices"

var host: Node = null
var _points: Array = []
var _points_design: Object = null
var _points_ms := 0
var _points_at := Vector2.INF           # where they were asked for: those about there only (NEAR_M)
const NEAR_M := 80.0                    # a stall or bed whose house stands further off than this is not asked for its doorway
const NEAR_MOVED_M := 25.0              # and all are asked again once he has gone this far
var _card: InteractionCardPresenter = null
var _card_ctx: Dictionary = {}
const TALK_M := 4.0                # so near their stall its keeper is spoken to over it


# ------------------------------------------------------------------ the hook

## The interact key's hook. False (and nothing made) when the region is off or nothing is within reach.
static func interact(p_host: Node, pos: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = interact_q128(p_host, pos)
	ValleyLife.QE("settlement_services.interact", _qt)
	return _qr


static func interact_q128(p_host: Node, pos: Vector3) -> bool:
	if design_of(p_host) == null:
		return false
	return of(p_host).try_interact(pos)


static func of(p_host: Node) -> SettlementServices:
	var _qt := ValleyLife.QB()
	var _qr: SettlementServices = of_q128(p_host)
	ValleyLife.QE("settlement_services.of", _qt)
	return _qr


static func of_q128(p_host: Node) -> SettlementServices:
	var n := p_host.get_node_or_null(NODE_NAME)
	if n is SettlementServices:
		return n as SettlementServices
	var nb := SettlementServices.new()
	nb.name = NODE_NAME
	nb.host = p_host
	p_host.add_child(nb)
	return nb


## The region's design under a host (host.world.region.design), or null with the region off.
## The region's grown prefabs (RegionPager.sites_kit), or null.
static func kit_of(p_host: Object) -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = kit_of_q128(p_host)
	ValleyLife.QE("settlement_services.kit_of", _qt)
	return _qr


static func kit_of_q128(p_host: Object) -> Object:
	var w: Variant = p_host.get(&"world") if p_host != null else null
	var r: Variant = (w as Object).get(&"region") if w is Object and is_instance_valid(w) else null
	var k: Variant = (r as Object).get(&"sites_kit") if r is Object and is_instance_valid(r) else null
	return k as Object if k is Object else null


static func design_of(p_host: Object) -> RegionDesign:
	var _qt := ValleyLife.QB()
	var _qr: RegionDesign = design_of_q128(p_host)
	ValleyLife.QE("settlement_services.design_of", _qt)
	return _qr


static func design_of_q128(p_host: Object) -> RegionDesign:
	if p_host == null:
		return null
	var w: Variant = p_host.get(&"world")
	if not (w is Object) or not is_instance_valid(w):
		return null
	var r: Variant = (w as Object).get(&"region")
	if not (r is Object) or not is_instance_valid(r):
		return null
	var d: Variant = (r as Object).get(&"design")
	return d as RegionDesign if d is RegionDesign else null


static func cfg() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = cfg_q128()
	ValleyLife.QE("settlement_services.cfg", _qt)
	return _qr


static func cfg_q128() -> Dictionary:
	return SettlementPlanner.rules().get("services", {})


const _ThemeData = preload("res://themes/theme_data.gd")
const WORDS_REL := "settlements/services.json"
## Stand-ins with the same placeholders, used only when the theme ships no settlements/services.json "text" key.
const _NEUTRAL_WORDS := {
	"money": "%d", "buy": "Buy %s for %d", "buy_hint": "%d left. You hold %d.", "sell": "Sell %s for %d",
	"sell_hint": "You carry %d.", "leave_stall": "Leave", "steal": "Lift something while %s looks away", "steal_hint": "Theft is a deed. Eyes in the square may be on you.", "wares": "See what hangs on the boards", "wares_hint": "Arms, clothes and things for the road, bought and sold.", "chest": "Open your chest", "chest_hint": "The house keeps it for you. What lies in it weighs nothing on the road.", "stall_title": "%s's Wares", "stall_title_anon": "Wares",
	"stall_body": "Wares at %s's own prices.", "stall_road": "The %s came by the road from %s.", "fact_purse": "You hold", "fact_stall_purse": "Seller holds",
	"bed_title": "A Bed", "bed_body": "%s keeps a bed for travellers.", "bed_body_anon": "A bed for travellers.",
	"fact_night": "A night", "sleep": "Sleep here", "sleep_hint": "Sleep until morning.", "not_tonight": "Not tonight",
	"trade_title": "Trade", "bought": "You buy %s for %d.", "sold": "You sell %s for %d.", "no_trade_why": "No trade: %s.",
	"no_trade": "No trade.", "rested": "Slept the night at %s for %d.", "rest_save": "%s — Rest",
	"no_bed": "%s has no bed for you tonight (%d a night).",
	"stall_nobody": "A cloth lies over the board. Nobody keeps this stall.", "stall_not_today": "A cloth lies over the board. %s is not at the stall today.",
	"stall_shut": "Nobody is behind the stall now. %s keeps it from %d to %d.",
}


## The active theme's word for a stall or bed card line (data/themes/<theme>/settlements/services.json "text",
## through ThemeData; docs/prod/theme/AUDIT.md finding 53). Format strings keep their placeholders.
static func word(key: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = word_q128(key)
	ValleyLife.QE("settlement_services.word", _qt)
	return _qr


static func word_q128(key: String) -> String:
	var t: Variant = _ThemeData.table(WORDS_REL).get("text", {})
	if t is Dictionary and (t as Dictionary).has(key):
		return String((t as Dictionary)[key])
	return String(_NEUTRAL_WORDS.get(key, key))


## The card spec with the theme's art-kit material, when it names one (else the card's own default).
static func _with_material(spec: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _with_material_q128(spec)
	ValleyLife.QE("settlement_services._with_material", _qt)
	return _qr


static func _with_material_q128(spec: Dictionary) -> Dictionary:
	var m := String(_ThemeData.table(WORDS_REL).get("card_material", ""))
	if m != "":
		spec["realm_material"] = m
	return spec


func _session() -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _session_q128()
	ValleyLife.QE("settlement_services._session", _qt)
	return _qr


func _session_q128() -> Object:
	return host.get(&"session") if host != null else null


func _slot() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_q128()
	ValleyLife.QE("settlement_services._slot", _qt)
	return _qr


func _slot_q128() -> int:
	return int(host.get(&"local_slot")) if host != null and host.get(&"local_slot") != null else 0


func _chronicle() -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _chronicle_q128()
	ValleyLife.QE("settlement_services._chronicle", _qt)
	return _qr


func _chronicle_q128() -> Object:
	var s := _session()
	var c: Variant = s.get(&"chronicle") if s != null else null
	return c as Object if c is Object else null


func try_interact(pos: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = try_interact_q128(pos)
	ValleyLife.QE("settlement_services.try_interact", _qt)
	return _qr


func try_interact_q128(pos: Vector3) -> bool:
	return use_point(point_near(pos))


## The stall or bed the interact key would use at `pos`, {} when none is in reach (or the region is off). LivingValley's
## InteractPick lists it, so the HUD shows its prompt ("[E] Take a bed at the inn") as it does the Flagon's door.
func point_near(pos: Vector3) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = point_near_q128(pos)
	ValleyLife.QE("settlement_services.point_near", _qt)
	return _qr


func point_near_q128(pos: Vector3) -> Dictionary:
	var d := design_of(host)
	var s := _session()
	if d == null or s == null or s.get(&"surfaces") == null:
		return {}
	# Again every few seconds: a building's door moves from the plan's to its grown prefab's doorway once it has grown.
	# Only of the houses about him: the doorways of every town at once, each found in the whole region's plan, were 30 to 270 ms.
	var here := Vector2(pos.x, pos.z)
	if _points_design != d or Time.get_ticks_msec() - _points_ms > 3000 or _points_at.distance_squared_to(here) > NEAR_MOVED_M * NEAR_MOVED_M:
		_points = points_of(d, kit_of(host), here)
		_points_at = here
		_points_design = d
		_points_ms = Time.get_ticks_msec()
	return _as_lived(nearest(_points, pos, float(cfg().get("reach_m", 3.0))))


## Lane N: the point with the name of whoever truly keeps it. The points are planned without the Chronicle's people, and with them the
## place has other keepers: the prompt named one and another stood behind the counter.
func _as_lived(pt: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _as_lived_q128(pt)
	ValleyLife.QE("settlement_services._as_lived", _qt)
	return _qr


func _as_lived_q128(pt: Dictionary) -> Dictionary:
	var crowd := SettlementTalk.crowd_of(host)
	if pt.is_empty() or crowd == null:
		return pt
	var nm := crowd.keeper_name(String(pt["settlement"]), String(pt["id"]), String(pt["kind"]) == "bed")
	if nm == "" or nm == String(pt["seller"]):
		return pt
	var out := pt.duplicate()
	out["seller"] = nm
	return out


## Lane N: what is said at a stall of the square that nobody stands behind now ("" where it is kept, for a shop's door, and where
## the place is not alive: the tools and the tests of the pure parts).
func shut_line(pt: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = shut_line_q128(pt)
	ValleyLife.QE("settlement_services.shut_line", _qt)
	return _qr


func shut_line_q128(pt: Dictionary) -> String:
	var st: Dictionary = pt.get("stall", {})
	var crowd := SettlementTalk.crowd_of(host)
	if not st.has("piece_index") or crowd == null:
		return ""
	var now := crowd.stall_now(String(pt["settlement"]), int(st["piece_index"]))
	if not bool(now["known"]) or bool(now["kept"]):
		return ""
	if String(now["name"]) == "":
		return word("stall_nobody")
	return word("stall_not_today") % String(now["name"]) if int(now["from"]) < 0 else word("stall_shut") % [String(now["name"]), int(now["from"]), int(now["until"])]


## Opens the card of a point from point_near. False for {}.
func use_point(pt: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_point_q128(pt)
	ValleyLife.QE("settlement_services.use_point", _qt)
	return _qr


func use_point_q128(pt: Dictionary) -> bool:
	if pt.is_empty():
		return false
	if String(pt["kind"]) == "bed":
		open_inn_card(pt)
	elif shut_line(pt) != "":
		_toast(shut_line(pt))
	else:
		open_stall_card(pt)
	return true


# ------------------------------------------------------------------ where (pure)

## Every stall and bed of the design's settlements: [{kind: "stall"|"bed", settlement (rec id), pos: Vector3, rec,
## stall | service, seller (name), id}]. Stalls at a market piece stand at the piece, others a step outside their
## building's door (SettlementDoors: the grown prefab's doorway when `kit` has grown it, else the planner's door).
## With `near`, only those whose piece or house stands within NEAR_M of it, in the same order.
static func points_of(design: RegionDesign, kit: Object = null, near := Vector2.INF) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = points_of_q128(design, kit, near)
	ValleyLife.QE("settlement_services.points_of", _qt)
	return _qr


static func points_of_q128(design: RegionDesign, kit: Object = null, near := Vector2.INF) -> Array:
	var out: Array = []
	if design == null:
		return out
	for rec: Dictionary in design.settlement_recs:
		if near.is_finite() and not (rec["buildings"] as Array).any(_about.bind(near)) and not (rec.get("centre_pieces", []) as Array).any(_about.bind(near)):
			continue
		var c := cast_of(rec, design.seed_val)
		var names := {}
		for r: Dictionary in c["residents"]:
			names[String(r["id"])] = String(r["name"])
		var gy := float(rec["ground_y"])
		var rk := "%d|%s" % [design.get_instance_id(), String(rec["id"])]
		if not _road_cache.has(rk):                      # asked again every few seconds, for every place of the country
			if _road_cache.size() > 1000:
				_road_cache.clear()
			_road_cache[rk] = road_brings(rec, design.settlement_recs)
		var road: Dictionary = _road_cache[rk]
		var wares := wares_of(rec, c, road.keys())
		for si in (c["stalls"] as Array).size():
			var st: Dictionary = ((c["stalls"] as Array)[si] as Dictionary).duplicate()
			if (wares[si] as Array).is_empty():
				continue
			st["goods"] = wares[si]
			for g: Variant in wares[si]:
				if road.has(g) and not st.has("road"):
					st["road"] = [String(g), String(road[g])]
			var at := Vector3.INF
			if st.has("piece_index"):
				var pc: Dictionary = rec["centre_pieces"][int(st["piece_index"])]
				if not _about(pc, near):
					continue
				at = Vector3((pc["pos"] as Vector2).x, gy, (pc["pos"] as Vector2).y)
			else:
				var b := _building(rec, String(st.get("building", "")))
				if not b.is_empty():
					if not _about(b, near):
						continue
					at = SettlementDoors.door_of(rec, b, SettlementDoors.part_of(design, b), kit)["outside"]
			if at.is_finite() and not tradable(st.get("goods", []), rec).is_empty():
				out.append({"kind": "stall", "id": String(st["id"]), "settlement": String(rec["id"]), "pos": at, "rec": rec,
					"stall": st, "seller": String(names.get(String(st.get("seller", "")), ""))})
		for sv: Dictionary in c["services"]:
			if String(sv.get("kind", "")) != "bed":
				continue
			var ib := _building(rec, String(sv["building"]))
			if ib.is_empty() or not _about(ib, near):
				continue
			out.append({"kind": "bed", "id": String(sv["building"]), "settlement": String(rec["id"]),
				"pos": SettlementDoors.door_of(rec, ib, SettlementDoors.part_of(design, ib), kit)["outside"], "rec": rec,
				"service": sv, "seller": String(names.get(String(sv.get("keeper", "")), ""))})
	return out


static func _about(thing: Dictionary, near: Vector2) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _about_q128(thing, near)
	ValleyLife.QE("settlement_services._about", _qt)
	return _qr


static func _about_q128(thing: Dictionary, near: Vector2) -> bool:
	return not near.is_finite() or (thing["pos"] as Vector2).distance_squared_to(near) <= NEAR_M * NEAR_M


static var _cast_cache := {}
static var _road_cache := {}


static func cast_of(rec: Dictionary, seed: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = cast_of_q128(rec, seed)
	ValleyLife.QE("settlement_services.cast_of", _qt)
	return _qr


static func cast_of_q128(rec: Dictionary, seed: int) -> Dictionary:
	var key := "%d|%s|%d" % [seed, String(rec["id"]), rec.hash()]
	if not _cast_cache.has(key):
		_cast_cache[key] = SettlementPeople.cast(rec, seed)
	return _cast_cache[key]


static func _building(rec: Dictionary, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _building_q128(rec, id)
	ValleyLife.QE("settlement_services._building", _qt)
	return _qr


static func _building_q128(rec: Dictionary, id: String) -> Dictionary:
	for b: Dictionary in rec["buildings"]:
		if String(b["id"]) == id:
			return b
	return {}


static func nearest(points: Array, pos: Vector3, reach_m: float) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = nearest_q128(points, pos, reach_m)
	ValleyLife.QE("settlement_services.nearest", _qt)
	return _qr


static func nearest_q128(points: Array, pos: Vector3, reach_m: float) -> Dictionary:
	var best: Dictionary = {}
	var bd := reach_m
	for p: Dictionary in points:
		var at: Vector3 = p["pos"]
		var d := Vector2(at.x - pos.x, at.z - pos.z).length()
		if d <= bd and absf(at.y - pos.y) < 4.0:
			bd = d
			best = p
	return best


## What the road brings the settlement: the market's goods that its nearest neighbours bring forth and it does not make, the nearest first:
## good -> how the place it comes from is called here (settlement_people.json "stall_row" road_towns: how many towns count).
static func road_brings(rec: Dictionary, all: Array) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = road_brings_q128(rec, all)
	ValleyLife.QE("settlement_services.road_brings", _qt)
	return _qr


static func road_brings_q128(rec: Dictionary, all: Array) -> Dictionary:
	var cf: Dictionary = SettlementPeople._data(SettlementPeople.PEOPLE_REL).get("stall_row", {})
	var own: Array = (rec.get("goods", []) as Array).duplicate()
	for b: Dictionary in rec.get("buildings", []):                 # what its own workshops make needs no road
		own.append_array((cf.get("by_work", {}) as Dictionary).get(String(b.get("type", "")), []))
	var out := {}
	for o: Dictionary in SettlementPeople.nearest(rec, all, int(cf.get("road_towns", 4))):
		for g: Variant in o.get("goods", []):
			if ValleySurfaces.BASE_PRICES.has(StringName(str(g))) and not (g in own) and not out.has(g):
				out[g] = SettlementPeople.neighbour_label(rec, o)
	return out


## What each stall of the cast `c` lays out, in the order of c["stalls"], [] where nobody trades (settlement_people.json
## "stall_row"). The cast
## gives every stall the place's own goods, and a timber town's twenty stalls sold timber twenty times (QA AUDIT_6).
## `road`: what road_brings names; those come first in the rounds, then the usual ones the road has not brought.
static func wares_of(rec: Dictionary, c: Dictionary, road: Array = []) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = wares_of_q128(rec, c, road)
	ValleyLife.QE("settlement_services.wares_of", _qt)
	return _qr


static func wares_of_q128(rec: Dictionary, c: Dictionary, road: Array = []) -> Array:
	var cf: Dictionary = SettlementPeople._data(SettlementPeople.PEOPLE_REL).get("stall_row", {})
	var by_work: Dictionary = cf.get("by_work", {})
	var by_people: Dictionary = cf.get("by_people", {})
	var rounds: Array = road.map(func(g: Variant) -> Array: return [g])
	for q: Array in cf.get("rounds", []):
		if not (q.size() == 1 and road.has(q[0])):
			rounds.append(q)
	var types := {}
	for b: Dictionary in rec["buildings"]:
		types[String(b["id"])] = String(b["type"])
	var work := {}
	for r: Dictionary in c["residents"]:
		work[String(r["id"])] = String(types.get(String(r["work"]), ""))
	var a_row := (c["stalls"] as Array).size() >= int(cf.get("row_from", 4)) and not rounds.is_empty()
	var no_trade: Array = cf.get("no_trade", []) if a_row else []
	# A square of one or two stalls has no room for a stall a ware: its keeper lays out two of the rounds side by side.
	var each := 2 if (c["stalls"] as Array).filter(func(s: Dictionary) -> bool: return s.has("piece_index")).size() <= 2 else 1
	var laid := {}        # what the place's stalls have already
	var out: Array = []
	var at := 0           # which stall of the place
	var turn := 0         # which of the rounds comes next
	for s: Dictionary in c["stalls"]:
		var goods: Array = s.get("goods", [])
		if s.has("building") and String(types.get(String(s["building"]), "")) in no_trade:
			out.append([])
			continue
		var own: Variant = by_work.get(String(types.get(String(s["building"]), "")) if s.has("building") else String(work.get(String(s["seller"]), "")))
		if own is Array and (s.has("building") or (at > 0 and not laid.has_all(own as Array))):
			goods = own
		elif a_row or s.has("piece_index"):       # a small place's second stall has wares of its own too; its doors sell as they did
			if at == 0:
				goods = rec.get("goods", goods)
			else:
				turn += 1
				var of_people: Variant = by_people.get(String(rec.get("culture", "")))
				if of_people is Array and turn % maxi(2, int(cf.get("people_every", 4))) == 0:
					goods = of_people
				else:
					goods = []
					for k in each:
						for g: Variant in rounds[(turn - 1 + k) % rounds.size()]:
							if not goods.has(g):
								goods.append(g)
			at += 1
		for g2: Variant in goods:
			laid[g2] = true
		out.append(goods.duplicate())
	return out


## The goods of a stall the valley's economy trades (ValleySurfaces.BASE_PRICES); the settlement's when the stall's
## own are none of them.
static func tradable(goods: Array, rec: Dictionary) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = tradable_q128(goods, rec)
	ValleyLife.QE("settlement_services.tradable", _qt)
	return _qr


static func tradable_q128(goods: Array, rec: Dictionary) -> Array:
	var out: Array = []
	for g: Variant in goods:
		if ValleySurfaces.BASE_PRICES.has(StringName(str(g))) and not (String(g) in out):
			out.append(String(g))
	if out.is_empty():
		for g2: Variant in rec.get("goods", []):
			if ValleySurfaces.BASE_PRICES.has(StringName(str(g2))) and not (String(g2) in out):
				out.append(String(g2))
	return out


## What the stalls of the country's settlement `sid` sell: {market: its id, goods: {good: true}}; {} for a place that has none (Belorgard's
## market is the valley's own). Its market is opened, or priced anew.
static func shelves_of(p_host: Object, sid: int, chronicle: Object = null, sky: Object = null) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = shelves_of_q128(p_host, sid, chronicle, sky)
	ValleyLife.QE("settlement_services.shelves_of", _qt)
	return _qr


static func shelves_of_q128(p_host: Object, sid: int, chronicle: Object = null, sky: Object = null) -> Dictionary:
	var sf: ValleySurfaces = (p_host.get(&"session") as Object).get(&"surfaces")
	var goods := {}
	var rec := {}
	for pt: Dictionary in points_of(design_of(p_host), kit_of(p_host)):
		if String(pt["kind"]) == "stall" and int((pt["rec"] as Dictionary).get("settlement_id", 0)) == sid:
			rec = pt["rec"]
			for g: String in tradable((pt["stall"] as Dictionary).get("goods", []), rec):
				goods[g] = true
	return {} if rec.is_empty() else {"market": open_market(sf, rec, chronicle, sky), "goods": goods}


# ------------------------------------------------------------------ trade and rest (pure)

static func market_id(rec: Dictionary) -> StringName:
	var _qt := ValleyLife.QB()
	var _qr: StringName = market_id_q128(rec)
	ValleyLife.QE("settlement_services.market_id", _qt)
	return _qr


static func market_id_q128(rec: Dictionary) -> StringName:
	return StringName(String(rec["id"]))


static func place_name(rec: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = place_name_q128(rec)
	ValleyLife.QE("settlement_services.place_name", _qt)
	return _qr


static func place_name_q128(rec: Dictionary) -> String:
	return String(rec.get("name", "")) if String(rec.get("name", "")) != "" else String(rec["id"])


## The town's own price board (good -> its price over the usual one), as ValleySession.price_board reads it: the waystone,
## the news on arrival and the stalls all quote one price (they did not: the stalls looked the goods up by another name
## and paid the usual price for them). {} without a Chronicle or for a town it does not know.
static func board_ratios(rec: Dictionary, chronicle: Object) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = board_ratios_q128(rec, chronicle)
	ValleyLife.QE("settlement_services.board_ratios", _qt)
	return _qr


static func board_ratios_q128(rec: Dictionary, chronicle: Object) -> Dictionary:
	var out := {}
	var v: Variant = chronicle.call(&"view") if chronicle != null and chronicle.has_method(&"view") else null
	if not (v is Object) or not (v as Object).has_method(&"prices") or int(rec.get("settlement_id", 0)) == 0:
		return out
	for gv: Variant in ((v as Object).call(&"prices", int(rec["settlement_id"])) as Dictionary).get("goods", []):
		if gv is Dictionary:
			var good := String((gv as Dictionary).get("theme_id", (gv as Dictionary).get("core_token", "")))
			out[good] = LandWorth.ratio(rec, good, float((gv as Dictionary).get("index_ratio", 1.0)))
	return out


## Opens (or re-prices) the settlement's market in ValleySurfaces from its prices, in the season of `sky` (cloud WE: the session,
## or whatever carries the weather; null: a price over the year). Returns the market id.
static func open_market(surfaces: ValleySurfaces, rec: Dictionary, chronicle: Object = null, sky: Object = null) -> StringName:
	var _qt := ValleyLife.QB()
	var _qr: StringName = open_market_q128(surfaces, rec, chronicle, sky)
	ValleyLife.QE("settlement_services.open_market", _qt)
	return _qr


static func open_market_q128(surfaces: ValleySurfaces, rec: Dictionary, chronicle: Object = null, sky: Object = null) -> StringName:
	var cf := cfg()
	var pr := SettlementPeople.prices_for(rec, chronicle)
	var own: Array = rec.get("goods", [])
	var mult := {}
	var stock := {}
	var board := board_ratios(rec, chronicle)
	for g: StringName in ValleySurfaces.BASE_PRICES:
		mult[g] = int(round(float(board.get(String(g), pr.get(String(g), 1.0))) * ValleyWeSeasons.worth(sky, String(g)) * float(ValleySurfaces.BP)))
		stock[g] = int(cf.get("stock_own", 30)) if String(g) in own else int(cf.get("stock_other", 4))
		if String(g) == String(LandWorth.cfg().get("luxury", "")):      # cloud CT: fine things come a few at a time, wherever they are cheap
			stock[g] = mini(int(stock[g]), int(cf.get("stock_luxury", 3)))
	var coins: Array = cf.get("merchant_coin_by_wealth", [300, 600, 1200, 2400])
	var mid := market_id(rec)
	var mk := surfaces.open_market(mid, place_name(rec), mult, stock, int(coins[clampi(int(rec.get("wealth", 1)), 0, coins.size() - 1)]))
	mk["settlement"] = int(rec.get("settlement_id", 0))      # whose stock a trade here moves (ValleyTradeFlow), and whose glut its prices bear (ValleyLand.unit_bp)
	if chronicle != null and chronicle.has_method(&"get_tick"):
		surfaces.refill_market(mid, int(chronicle.call(&"get_tick")) / 1440, int(coins[clampi(int(rec.get("wealth", 1)), 0, coins.size() - 1)]), stock,
			int(cf.get("funds_back_bp", 800)), int(cf.get("stock_back_bp", 2500)))
	return mid


## A bed's rate at the place's prices: the cast's price for a night by wealth, times the mean of its price multipliers.
static func bed_rate(rec: Dictionary, service: Dictionary, chronicle: Object = null) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = bed_rate_q128(rec, service, chronicle)
	ValleyLife.QE("settlement_services.bed_rate", _qt)
	return _qr


static func bed_rate_q128(rec: Dictionary, service: Dictionary, chronicle: Object = null) -> int:
	var pr := SettlementPeople.prices_for(rec, chronicle)
	var m := 1.0
	if not pr.is_empty():
		var sum := 0.0
		for k: Variant in pr:
			sum += float(pr[k])
		m = sum / float(pr.size())
	return maxi(1, int(round(float(service.get("price_hint", ValleySurfaces.INN_ROOM_RATE)) * m)))


static func buy(surfaces: ValleySurfaces, slot: int, rec: Dictionary, good: String, qty := 1, chronicle: Object = null, sky: Object = null) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = buy_q128(surfaces, slot, rec, good, qty, chronicle, sky)
	ValleyLife.QE("settlement_services.buy", _qt)
	return _qr


static func buy_q128(surfaces: ValleySurfaces, slot: int, rec: Dictionary, good: String, qty := 1, chronicle: Object = null, sky: Object = null) -> Dictionary:
	return _trade(surfaces, slot, rec, &"buy", good, qty, chronicle, sky)


static func sell(surfaces: ValleySurfaces, slot: int, rec: Dictionary, good: String, qty := 1, chronicle: Object = null, sky: Object = null) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = sell_q128(surfaces, slot, rec, good, qty, chronicle, sky)
	ValleyLife.QE("settlement_services.sell", _qt)
	return _qr


static func sell_q128(surfaces: ValleySurfaces, slot: int, rec: Dictionary, good: String, qty := 1, chronicle: Object = null, sky: Object = null) -> Dictionary:
	return _trade(surfaces, slot, rec, &"sell", good, qty, chronicle, sky)


static func _trade(surfaces: ValleySurfaces, slot: int, rec: Dictionary, op: StringName, good: String, qty: int, chronicle: Object, sky: Object = null) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _trade_q128(surfaces, slot, rec, op, good, qty, chronicle, sky)
	ValleyLife.QE("settlement_services._trade", _qt)
	return _qr


static func _trade_q128(surfaces: ValleySurfaces, slot: int, rec: Dictionary, op: StringName, good: String, qty: int, chronicle: Object, sky: Object = null) -> Dictionary:
	var mid := open_market(surfaces, rec, chronicle, sky)
	var c0 := surfaces.coin_of(slot)
	var g0 := surfaces.goods_of(slot, StringName(good))
	var err := surfaces.submit(slot, op, {source = &"market", good = StringName(good), qty = qty, market = mid})
	surfaces.flush()
	var c1 := surfaces.coin_of(slot)
	return {"ok": err == "" and surfaces.goods_of(slot, StringName(good)) != g0, "op": String(op), "good": good, "qty": qty,
		"coin_before": c0, "coin_after": c1, "paid": c0 - c1, "error": err}


## A night at the settlement's inn: the room at its rate, then sleep (time passes, rest applies).
static func rest(surfaces: ValleySurfaces, slot: int, rec: Dictionary, service: Dictionary, chronicle: Object = null) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = rest_q128(surfaces, slot, rec, service, chronicle)
	ValleyLife.QE("settlement_services.rest", _qt)
	return _qr


static func rest_q128(surfaces: ValleySurfaces, slot: int, rec: Dictionary, service: Dictionary, chronicle: Object = null) -> Dictionary:
	var inn := StringName(String(service["building"]))
	var rate := bed_rate(rec, service, chronicle)
	surfaces.open_inn(inn, place_name(rec), rate)
	var c0 := surfaces.coin_of(slot)
	var h0 := surfaces.world_hour
	var r0 := int(surfaces.player_state(slot).get("rest_count", 0)) if surfaces.has_player(slot) else 0
	surfaces.submit(slot, &"rent_room", {inn_id = inn, nights = 1})
	surfaces.submit(slot, &"rest", {kind = &"sleep", hours = int(cfg().get("rest_hours", 8)), inn_id = inn})
	surfaces.flush()
	var r1 := int(surfaces.player_state(slot).get("rest_count", 0)) if surfaces.has_player(slot) else 0
	return {"ok": r1 > r0, "rate": rate, "paid": c0 - surfaces.coin_of(slot), "hours": surfaces.world_hour - h0,
		"rest_count_before": r0}


# ------------------------------------------------------------------ the card

func _ensure_card() -> void:
	var _qt := ValleyLife.QB()
	_ensure_card_q128()
	ValleyLife.QE("settlement_services._ensure_card", _qt)


func _ensure_card_q128() -> void:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "SettlementCard"
		add_child(_card)
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(_on_dismissed)
	_card.bind(host.get(&"hud_orchestrator"), _slot())


func close_card() -> void:
	var _qt := ValleyLife.QB()
	close_card_q128()
	ValleyLife.QE("settlement_services.close_card", _qt)


func close_card_q128() -> void:
	if _session() != null and _session().get(&"surfaces") != null:
		(_session().get(&"surfaces") as ValleySurfaces).risk_bp.erase(_slot())       # dear at that counter only
	if _card != null and is_instance_valid(_card):
		_card.dismiss()


func is_card_open() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_card_open_q128()
	ValleyLife.QE("settlement_services.is_card_open", _qt)
	return _qr


func is_card_open_q128() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


func open_stall_card(pt: Dictionary, notice: Dictionary = {}) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_stall_card_q128(pt, notice)
	ValleyLife.QE("settlement_services.open_stall_card", _qt)
	return _qr


func open_stall_card_q128(pt: Dictionary, notice: Dictionary = {}) -> Dictionary:
	var s := _session()
	var sf: ValleySurfaces = s.get(&"surfaces")
	var slot := _slot()
	var rec: Dictionary = pt["rec"]
	var mid := open_market(sf, rec, _chronicle(), s)
	var m := sf.market_of(mid)
	var ll := ValleyLawLife.of(host) if host is LivingValley else null
	var meets: Dictionary = ll.towns_of(host).seller_manner(pt) if ll != null else {"manner": "", "line": ""}      # a warrant shuts doors here too (SP S26)
	sf.risk_bp.erase(slot)
	if String(meets["manner"]) == "dear":
		sf.risk_bp[slot] = int((ValleyRegard.data().get("keepers", {}) as Dictionary).get("dear_bp", 15000))
	var goods := tradable((pt["stall"] as Dictionary).get("goods", []), rec)
	var keeper := keeper_id(pt)
	if keeper != 0:
		sf.stand_at_counter(slot, keeper, _day(), mid)
	var choices: Array = []
	for g: String in goods:
		var gn := StringName(g)
		var price := sf.buy_price_for(slot, gn, mid)
		var left := int(m.stock.get(gn, 0))
		choices.append({"id": "buy:" + g, "text": word("buy") % [ValleySurfaces.display_name(gn), price],
			"enabled": left > 0 and sf.coin_of(slot) >= price,
			"hint": word("buy_hint") % [left, sf.coin_of(slot)]})
	var sells := 0
	var keys := ValleySurfaces.BASE_PRICES.keys()
	keys.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for gk: StringName in keys:
		if sf.goods_of(slot, gk) <= 0 or sells >= int(cfg().get("card_sells_max", 5)):
			continue
		sells += 1
		var sp := sf.sell_price_for(slot, gk, mid)
		choices.append({"id": "sell:" + String(gk), "text": word("sell") % [ValleySurfaces.display_name(gk), sp],
			"enabled": int(m.merchant_coin) >= sp, "hint": word("sell_hint") % sf.goods_of(slot, gk)})
	if host != null and host.get(&"valley_gear") is ValleyGear:
		choices.push_front({"id": "wares", "text": word("wares"), "enabled": true, "hint": word("wares_hint")})
	if String(meets["manner"]) == "refuse":
		choices.clear()
	elif keeper != 0:               # cloud W: a talk moves his prices, as at the home market (ValleyHaggle)
		choices.append(ValleyHaggle.row(sf, slot, keeper, _day(), String(pt["seller"]).get_slice(" ", 0)))
	var seller := String(pt.get("seller", ""))
	if _at_stall(pt) != "":              # cloud X: who stands at it all day can be spoken to, as at the home market (ValleyMatters)
		choices.append({"id": "talk", "text": TownMatters.word("stall_talk", {"who": seller.get_slice(" ", 0)}), "enabled": true, "hint": TownMatters.word("stall_talk_hint")})
	if seller != "" and ll != null:      # cloud X roles: a deed the town's own people see and its watch answers
		choices.append({"id": "steal", "text": word("steal") % seller.get_slice(" ", 0), "enabled": true, "hint": word("steal_hint")})
	choices.append({"id": "leave", "text": word("leave_stall"), "enabled": true, "hint": ""})
	_card_ctx = {"kind": "stall", "pt": pt}
	var body := word("stall_body") % place_name(rec)
	var road: Array = (pt["stall"] as Dictionary).get("road", [])
	if road.size() == 2 and String(road[0]) in goods:
		body += " " + word("stall_road") % [ValleySurfaces.display_name(StringName(String(road[0]))).to_lower(), String(road[1])]
	_ensure_card()
	var res := _card.present(_with_material({"title": (word("stall_title") % seller.get_slice(" ", 0)) if seller != "" else word("stall_title_anon"),
		"subtitle": place_name(rec), "body": body if String(meets["line"]) == "" else String(meets["line"]),
		"facts": [{"k": word("fact_purse"), "v": word("money") % sf.coin_of(slot)}, {"k": word("fact_stall_purse"), "v": word("money") % int(m.merchant_coin)}],
		"notice": notice, "choices": choices, "show_hints": true}))
	_sync_modal()
	return res


## The key of the seller (as _as_lived names them) when they stand by their stall now, "" when they are somewhere else.
func _at_stall(pt: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _at_stall_q128(pt)
	ValleyLife.QE("settlement_services._at_stall", _qt)
	return _qr


func _at_stall_q128(pt: Dictionary) -> String:
	var crowd := SettlementTalk.crowd_of(host)
	var at: Vector3 = pt["pos"]
	for tw: SettlementCrowd.Town in (crowd.towns if crowd != null else []):
		if String(tw.rec["id"]) != String(pt["settlement"]):
			continue
		for a: SettlementCrowd.Agent in tw.agents:
			if a.name == String(pt.get("seller", "")) and a.drawn and a.phase != SettlementCrowd.PH_INDOORS and a.pos2.distance_to(Vector2(at.x, at.z)) <= TALK_M:
				return a.key
	return ""


## The seller at a stall as a number of his own, the same every day (0: nobody by name stands there).
static func keeper_id(pt: Dictionary) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = keeper_id_q128(pt)
	ValleyLife.QE("settlement_services.keeper_id", _qt)
	return _qr


static func keeper_id_q128(pt: Dictionary) -> int:
	var nm := String(pt.get("seller", ""))
	return 0 if nm == "" else hash("%d:%s" % [int((pt["rec"] as Dictionary).get("settlement_id", 0)), nm])


func _day() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _day_q128()
	ValleyLife.QE("settlement_services._day", _qt)
	return _qr


func _day_q128() -> int:
	var ch := _chronicle()
	@warning_ignore("integer_division")
	return int(ch.call(&"get_tick")) / 1440 if ch != null and ch.has_method(&"get_tick") else 0


## The talk over his prices, once a day with each seller.
func open_haggle_card(pt: Dictionary, talk: Dictionary = {}, said := "haggle.open") -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_haggle_card_q128(pt, talk, said)
	ValleyLife.QE("settlement_services.open_haggle_card", _qt)
	return _qr


func open_haggle_card_q128(pt: Dictionary, talk: Dictionary = {}, said := "haggle.open") -> Dictionary:
	var sf: ValleySurfaces = _session().get(&"surfaces")
	var slot := _slot()
	var keeper := keeper_id(pt)
	var t := talk
	if t.is_empty():
		var lv: int = sf.skill_book.level(slot, "trade") if sf.skill_book != null and sf.skill_book.has_slot(slot) else 0
		t = ValleyHaggle.opening(ValleyHaggle.temper_of(keeper), 0, lv, keeper ^ (_day() * 7919))
		t["side"] = "buy"
	_card_ctx = {"kind": "haggle", "pt": pt, "talk": t}
	_ensure_card()
	var nm := String(pt["seller"]).get_slice(" ", 0)
	var mid := market_id(pt["rec"])
	var c := ValleyHaggle.talk_card(sf, slot, t, nm, tradable((pt["stall"] as Dictionary).get("goods", []), pt["rec"]), ValleyHaggle.plain(said), mid)
	var res := _card.present(_with_material({"title": String(ValleyHaggle.cfg().get("title", "%s")) % nm, "subtitle": place_name(pt["rec"]), "body": c["body"],
		"facts": [{"k": word("fact_purse"), "v": word("money") % sf.coin_of(slot)}], "choices": c["choices"], "show_hints": true}))      # theme-lint: ok (a word's key)
	_sync_modal()
	return res


func _on_haggle(id: String) -> void:
	var _qt := ValleyLife.QB()
	_on_haggle_q128(id)
	ValleyLife.QE("settlement_services._on_haggle", _qt)


func _on_haggle_q128(id: String) -> void:
	var pt: Dictionary = _card_ctx["pt"]
	var t: Dictionary = _card_ctx["talk"]
	if id == "leave" and int(t.ask) >= ValleyHaggle.BP:
		open_stall_card(pt)
		return
	if id == "turn":
		t["side"] = "sell" if String(t.side) == "buy" else "buy"
		open_haggle_card(pt, t)
		return
	var end := "haggle.accept"            # he had come down already and is left at that: it stands
	if id != "leave":
		var r := ValleyHaggle.offer(t, int(t.ask) if id == "take" else int(id.trim_prefix("offer:")))
		if String(r.end) == "":
			open_haggle_card(pt, t, String(r.symbol))
			return
		end = String(r.symbol)
	var deal := ValleyHaggle.strike(_session().get(&"surfaces"), _slot(), keeper_id(pt), _day(), t)
	open_stall_card(pt, {"title": word("trade_title"), "text": (ValleyHaggle.plain(end) + " " + deal).strip_edges()})


func open_inn_card(pt: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_inn_card_q128(pt)
	ValleyLife.QE("settlement_services.open_inn_card", _qt)
	return _qr


func open_inn_card_q128(pt: Dictionary) -> Dictionary:
	var s := _session()
	var sf: ValleySurfaces = s.get(&"surfaces")
	var rec: Dictionary = pt["rec"]
	var rate := bed_rate(rec, pt["service"], _chronicle())
	var keeper := String(pt.get("seller", ""))
	_card_ctx = {"kind": "bed", "pt": pt}
	_ensure_card()
	var res := _card.present(_with_material({"title": word("bed_title"), "subtitle": place_name(rec),
		"body": (word("bed_body") % keeper) if keeper != "" else word("bed_body_anon"),
		"facts": [{"k": word("fact_night"), "v": word("money") % rate}, {"k": word("fact_purse"), "v": word("money") % sf.coin_of(_slot())}],
		"choices": [
			{"id": "sleep", "text": word("sleep"), "enabled": sf.coin_of(_slot()) >= rate,
				"hint": word("sleep_hint")},
			{"id": "chest", "text": word("chest"), "enabled": host != null and host.get(&"valley_gear") is ValleyGear, "hint": word("chest_hint")},
			{"id": "leave", "text": word("not_tonight"), "enabled": true, "hint": ""},
		], "show_hints": true}))
	_sync_modal()
	return res


func _on_choice(id: String) -> void:
	var _qt := ValleyLife.QB()
	_on_choice_q128(id)
	ValleyLife.QE("settlement_services._on_choice", _qt)


func _on_choice_q128(id: String) -> void:
	var s := _session()
	if s == null or _card_ctx.is_empty():
		return
	var sf: ValleySurfaces = s.get(&"surfaces")
	var slot := _slot()
	var pt: Dictionary = _card_ctx["pt"]
	if String(_card_ctx["kind"]) == "haggle":
		_on_haggle(id)
		return
	if id == "leave":
		close_card()
		return
	if id == "steal":
		close_card()
		ValleyLawLife.of(host).towns_of(host).steal_from_stall(pt)
		return
	if id == "talk":
		var who := _at_stall(pt)
		close_card()
		if who != "":
			SettlementTalk.of(host).talk_to_key(who)
		return
	if id == "haggle":
		open_haggle_card(pt)
		return
	if id == "wares" or id == "chest":
		close_card()
		var vg: ValleyGear = host.get(&"valley_gear")
		if id == "chest":
			vg.open_chest(int(s.get(&"active_settlement_id")))
		else:
			var sold := tradable((pt["stall"] as Dictionary).get("goods", []), pt["rec"])
			vg.open_shop(ItemSources.keeper_for(sold))
		return
	if id == "sleep":
		close_card()
		rest_here(pt)
		return
	var op := id.get_slice(":", 0)
	var good := id.get_slice(":", 1)
	var r := buy(sf, slot, pt["rec"], good, 1, _chronicle(), _session()) if op == "buy" else sell(sf, slot, pt["rec"], good, 1, _chronicle(), _session())
	_reconcile(slot)
	_foley(&"coin_clink" if bool(r["ok"]) else &"button_click")
	var line := ""
	if bool(r["ok"]):
		TownMemory.note(s, slot, int((pt["rec"] as Dictionary).get("settlement_id", 0)), String(pt.get("seller", "")), "bought" if op == "buy" else "sold",
			TownMemory.thing(ValleySurfaces.display_name(StringName(good)).to_lower()))
		line = word("bought" if op == "buy" else "sold") % [ValleySurfaces.display_name(StringName(good)), absi(int(r["paid"]))]
	else:
		line = word("no_trade_why") % String(r["error"]) if String(r["error"]) != "" else word("no_trade")
	open_stall_card(pt, {"title": word("trade_title"), "text": line})


## The inn's rest for the host's slot, the way LivingValley.action_rest_tavern does the Flagon's.
func rest_here(pt: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = rest_here_q128(pt)
	ValleyLife.QE("settlement_services.rest_here", _qt)
	return _qr


func rest_here_q128(pt: Dictionary) -> Dictionary:
	var s := _session()
	var sf: ValleySurfaces = s.get(&"surfaces")
	var slot := _slot()
	var fighting := ValleyRest.fight_refusal(host, slot)       # lane N: one rule for every bed
	if fighting != "":
		_toast(fighting)
		return {"ok": false, "error": "fight"}
	var r := rest(sf, slot, pt["rec"], pt["service"], _chronicle())
	_reconcile(slot)
	if bool(r["ok"]):
		TownMemory.note(s, slot, int((pt["rec"] as Dictionary).get("settlement_id", 0)), String(pt.get("seller", "")), "slept")
		ValleyOrientation.after_rest(host, int(r["rest_count_before"]), _woken.bind(pt, int(r["paid"])))
	else:
		_toast(word("no_bed") % [place_name(pt["rec"]), int(r["rate"])])
	return r


func _woken(pt: Dictionary, paid: int) -> void:
	var _qt := ValleyLife.QB()
	_woken_q128(pt, paid)
	ValleyLife.QE("settlement_services._woken", _qt)


func _woken_q128(pt: Dictionary, paid: int) -> void:
	_toast(word("rested") % [place_name(pt["rec"]), paid])
	if host.has_method(&"request_valley_autosave"):
		host.call(&"request_valley_autosave", AutosaveManager.TRIGGER_SLEEP, word("rest_save") % place_name(pt["rec"]), true)


func _reconcile(slot: int) -> void:
	var _qt := ValleyLife.QB()
	_reconcile_q128(slot)
	ValleyLife.QE("settlement_services._reconcile", _qt)


func _reconcile_q128(slot: int) -> void:
	var s := _session()
	var pu: Variant = s.get(&"purse")
	if pu is Object and (pu as Object).has_method(&"reconcile"):
		(pu as Object).call(&"reconcile", slot)
	var dl: Variant = s.get(&"deeds")
	if dl is Object and (dl as Object).has_method(&"reconcile_purse"):
		(dl as Object).call(&"reconcile_purse", slot)
	var hud: Variant = host.get(&"hud")
	if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"refresh") and host.get(&"world") != null:
		(hud as Object).call(&"refresh", s, host.get(&"world"), host.call(&"current_camera_label") if host.has_method(&"current_camera_label") else "", false)


func _toast(line: String) -> void:
	var _qt := ValleyLife.QB()
	_toast_q128(line)
	ValleyLife.QE("settlement_services._toast", _qt)


func _toast_q128(line: String) -> void:
	var hud: Variant = host.get(&"hud") if host != null else null
	if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", line)


func _foley(id: StringName) -> void:
	var _qt := ValleyLife.QB()
	_foley_q128(id)
	ValleyLife.QE("settlement_services._foley", _qt)


func _foley_q128(id: StringName) -> void:
	var o: Variant = host.get(&"hud_orchestrator") if host != null else null
	if o is Object and is_instance_valid(o) and (o as Object).has_method(&"play_ui_foley"):
		(o as Object).call(&"play_ui_foley", id)


func _sync_modal() -> void:
	var _qt := ValleyLife.QB()
	_sync_modal_q128()
	ValleyLife.QE("settlement_services._sync_modal", _qt)


func _sync_modal_q128() -> void:
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func _on_dismissed() -> void:
	var _qt := ValleyLife.QB()
	_on_dismissed_q128()
	ValleyLife.QE("settlement_services._on_dismissed", _qt)


func _on_dismissed_q128() -> void:
	if _session() != null and _session().get(&"surfaces") != null:
		(_session().get(&"surfaces") as ValleySurfaces).risk_bp.erase(_slot())
	_card_ctx = {}
	var s := _session()
	if s != null and s.get(&"surfaces") is ValleySurfaces:
		(s.get(&"surfaces") as ValleySurfaces).counters.erase(_slot())      # a struck deal is good at that counter only
	_sync_modal()
