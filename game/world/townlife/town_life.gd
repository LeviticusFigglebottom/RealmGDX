class_name TownLife
extends RefCounted
## Cloud CT: the businesses of the walked world's towns as one ValleyLife provider ("townlife"): walk to a shop's,
## an inn's, a bank's door, press interact, and its card opens: who keeps it, whether it is open, what it sells at
## today's prices, what it buys, and the things to do there (TownModel's acts: a haggle, a game, a bath, a job), with
## what a thief, the town's lord or a friend of the keeper can do. Everything is bought through the one purse
## (ValleySurfaces credit_coin / credit_goods), eaten through the needs (needs_consume), slept through the one rest
## (ValleyOrientation.sleep_until_morning), reported to the law (ValleyDeeds.record) and the realm (dispatch_deed).
##
## Where the businesses stand: Belorgard's from town_life.json `valley.places` at its landmarks; with the region on,
## every outlying settlement's from its planned buildings' types (SettlementPlanner records, design.settlement_recs).
## Parts register handlers by name (arena, bank, own: `handler` acts) so they live in their own files.
## Per player slot (lv.local_slot), state in TownLifeLog (PLYR `town_life`). No singletons.

const ID_PREFIX := "town:"
const VALLEY_SID := "valley"

var last_card: Dictionary = {}
var last_outcome: Dictionary = {}
var name_clashes: PackedStringArray = []      # names two parts asked for (must stay empty: test_w_duties_live TD0)
var handlers: Dictionary = {}      # handler name -> Object with handle(tl, lv, biz, act, ctx) -> Dictionary, card_rows(...)
var _towns: Array = []             # [{town, businesses}]
var _lands_key := ""
var _towns_key := ""
var _region_rows: Array = []       # the region's own rows of `_towns`, kept while the records they were planned from are the same
var _region_recs: Array = []       # those records, as they were before TownIdentity wrote on them
var _region_key := ""
var region_plans := 0              # how often the region's towns were planned (the tests ask)
var _crises: Dictionary = {}       # region sid -> its crises in the Chronicle's hour `_crises_key`
var _crises_key := ""
var _card: InteractionCardPresenter = null
var _talk: Dictionary = {}         # the business whose card is open
var _page := "main"
var _lv: Node = null


func _init() -> void:
	TownParts.register_all(self)


## A part's handler (arena, bank, own): an Object with `handle(tl, lv, biz, act, ctx) -> {ok, text, effects}`.
func add_handler(name: String, h: Object) -> void:
	var _qt := ValleyLife.QB()
	add_handler_q137(name, h)
	ValleyLife.QE("town_life.add_handler", _qt)


func add_handler_q137(name: String, h: Object) -> void:
	if h != null and name != "":
		if handlers.has(name):      # the later one would silently take the earlier one's rows off every card
			name_clashes.append(name)
		handlers[name] = h


# ------------------------------------------------------------------ the towns in the world

## [{town, businesses}] for the walked world: Belorgard's, then the region's settlements when it is on.
func towns(lv: Node) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = towns_q137(lv)
	ValleyLife.QE("town_life.towns", _qt)
	return _qr


func towns_q137(lv: Node) -> Array:
	var key := _towns_key_of(lv)
	if key == _towns_key and not _towns.is_empty():
		return _towns
	_towns = []
	_towns_key = key
	var s: Object = lv.get(&"session")
	var seed := _seed(s)
	var vt := valley_town(lv)
	if not vt.is_empty():
		_towns.append({"town": vt, "businesses": TownModel.plan_town(seed, vt)})
	_towns.append_array(_region_planned(seed, key.get_slice(":", 0) + ":" + key.get_slice(":", 1) + ":" + key.get_slice(":", 2), region_towns(lv)))
	return _towns


## The region's rows. The key turns with the place the player stands in, for the valley's row is told by its name; the forty towns of
## the region are the same towns whoever stands where, and to plan them all again held the picture up at every arrival. They are planned
## anew only when a record of theirs is another than it was (its wealth, its trades, a war), as the arrival found out before.
func _region_planned(seed: int, key: String, recs: Array) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _region_planned_q137(seed, key, recs)
	ValleyLife.QE("town_life._region_planned", _qt)
	return _qr


func _region_planned_q137(seed: int, key: String, recs: Array) -> Array:
	if key == _region_key and recs == _region_recs:
		return _region_rows
	_region_key = key
	_region_recs = recs.map(func(t: Dictionary) -> Dictionary: return t.duplicate())
	_region_rows = []
	for t: Dictionary in recs:
		_region_rows.append({"town": t, "businesses": TownModel.plan_town(seed, t)})
	TownIdentity.decorate(_region_rows)   # each generated town's headline, its lacks and the one thing only it has
	region_plans += 1
	return _region_rows


## What stands under an act's button: why it is shut now, else its own line and how long it takes.
static func _act_hint(a: Dictionary, why: String, no_bed_now: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _act_hint_q137(a, why, no_bed_now)
	ValleyLife.QE("town_life._act_hint", _qt)
	return _qr


static func _act_hint_q137(a: Dictionary, why: String, no_bed_now: String) -> String:
	if why == "bed":
		return no_bed_now
	if why == "blessed":
		return TownBlessing.word("refused")
	if why == "night":
		return TownModel.fill(TownCatalog.word("from_dusk"), {"from": "%02d:00" % int(a["from_hour"])})
	if why == "watched":
		return String(TownModel.break_in().get("watched_hint", ""))
	if why == "shut":
		return TownCatalog.word("hint_shut")
	if why == "done_today":
		return TownCatalog.word("hint_done")
	if why == "short":
		return TownModel.fill(TownCatalog.word("short"), {"price": int(a.get("cost", 0)), "money": String(TownCatalog.top().get("money_word", ""))})
	return (String(a.get("hint", "")) + " " + TownModel.takes_words(a)).strip_edges()


## Forget the planned towns, so the next ask plans them again (a part founded a business).
func replan() -> void:
	var _qt := ValleyLife.QB()
	replan_q137()
	ValleyLife.QE("town_life.replan", _qt)


func replan_q137() -> void:
	_towns = []
	_towns_key = ""
	_region_rows = []
	_region_recs = []
	_region_key = ""


func _towns_key_of(lv: Node) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _towns_key_of_q137(lv)
	ValleyLife.QE("town_life._towns_key_of", _qt)
	return _qr


func _towns_key_of_q137(lv: Node) -> String:
	var d := SettlementServices.design_of(lv)
	var cr: Object = SettlementTalk.crowd_of(lv) if d != null else null
	return "%d:%d:%d:%d" % [_seed(lv.get(&"session")), d.get_instance_id() if d != null else 0, cr.get_instance_id() if cr != null else 0, AwayTown.sid_of(lv)]


## Belorgard as a town record: its tier and wealth from town_life.json, its places at the live landmarks.
func valley_town(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = valley_town_q137(lv)
	ValleyLife.QE("town_life.valley_town", _qt)
	return _qr


func valley_town_q137(lv: Node) -> Dictionary:
	var top := TownCatalog.top()
	var vd: Dictionary = top.get("valley", {}) as Dictionary
	var w: Object = lv.get(&"world")
	if w == null or not w.has_method(&"get_landmarks"):
		return {}
	var lm: Dictionary = w.call(&"get_landmarks") as Dictionary
	var places: Array = []
	for p_v: Variant in (vd.get("places", []) as Array):
		var p: Dictionary = p_v
		var at: Variant = lm.get(String(p.get("door", "")), lm.get(String(p.get("landmark", "")), null))
		if not (at is Vector3):
			continue
		var off: Array = p.get("off", [0.0, 0.0]) as Array
		var pos := (at as Vector3) + Vector3(float(off[0]), 0.0, float(off[1]))
		places.append({"kind": String(p["kind"]), "pos": pos, "building_id": "valley:" + String(p.get("landmark", ""))})
	var s: Object = lv.get(&"session")
	# In the open country the walked place is another town and this one stays home by its own name (`settlement_name()` is where he stands).
	var name := String(s.call(&"settlement_name", AwayTown.sid_of(lv) if AwayTown.is_away(lv) else AwayTown.home_of(lv))) if s != null and s.has_method(&"settlement_name") else ""
	# Cloud Y: down the road (region off) the same doors are another town's, with its own keepers, shelves and friends.
	var away := AwayTown.sid_of(lv) & 0xFFFFFF if AwayTown.is_away(lv) else 0
	return {"sid": VALLEY_SID if away == 0 else "%s_%d" % [VALLEY_SID, away], "entity": 1 + away, "name": name, "tier": String(vd.get("tier", "village")), "wealth": int(vd.get("wealth", 1)),
		"culture": "", "family": "", "trades": [], "facts": {}, "buildings": [], "places": places}


## The region's settlements as town records (region on only): each settlement record's buildings by type, its facts
## (water, temple, walls, war...) from the record and the Chronicle's row (TownSizes.from_record), so a kind's needs
## are the world's reasons.
func region_towns(lv: Node) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = region_towns_q137(lv)
	ValleyLife.QE("town_life.region_towns", _qt)
	return _qr


func region_towns_q137(lv: Node) -> Array:
	var d := SettlementServices.design_of(lv)
	if d == null:
		return []
	var out: Array = []
	var recs: Variant = d.get(&"settlement_recs")
	if not (recs is Array):
		return out
	var chron_rows: Dictionary = {}
	var s: Object = lv.get(&"session")
	var ch: Variant = s.get(&"chronicle") if s != null else null
	var plan: Variant = d.get(&"plan")
	if ch is Object and ch != null and plan is Dictionary:
		chron_rows = SettlementPlanner.facts_from(ch as Object, plan as Dictionary)
	var crowd: Object = SettlementTalk.crowd_of(lv) if lv.is_inside_tree() else null
	var casts: Dictionary = {}
	if crowd != null:
		for tw: Variant in (crowd.get(&"towns") as Array):
			if tw is Object and (tw as Object).get(&"rec") is Dictionary:
				casts[String(((tw as Object).get(&"rec") as Dictionary).get("id", ""))] = (tw as Object).get(&"cast")
	var seed_val := int(d.get(&"seed_val"))
	for r_v: Variant in (recs as Array):
		if r_v is Dictionary:
			var r: Dictionary = r_v
			var row: Variant = chron_rows.get(int(r.get("settlement_id", 0)), {})
			var t := TownSizes.from_record(r, row if row is Dictionary else {})
			# Its own people: the crowd's cast (the folk the player meets there), else the same cast made from the record.
			var cast_v: Variant = casts.get(String(r.get("id", "")), null)
			var cast: Dictionary = cast_v if cast_v is Dictionary else SettlementPeople.cast(r, seed_val)
			t["own_people"] = true
			var vacant: Array = SettlementPeople.vacant_homes(r)      # cloud X roles: an empty house for sale is no shop front
			t["buildings"] = (t["buildings"] as Array).filter(func(bl: Dictionary) -> bool: return not vacant.has(String(bl["id"])))
			t["people"] = TownSizes.people_of(cast)
			out.append(t)
	return out


## Every business in the world: [biz].
func businesses(lv: Node) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = businesses_q137(lv)
	ValleyLife.QE("town_life.businesses", _qt)
	return _qr


func businesses_q137(lv: Node) -> Array:
	var out: Array = []
	for t: Dictionary in towns(lv):
		out.append_array(t["businesses"] as Array)
	var vis: Object = handlers.get("visitors", null)
	if vis != null:                          # market day: the traders from away, on the cross
		out.append_array(vis.call(&"today", self, lv) as Array)
	return out


func business(lv: Node, bid: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = business_q137(lv, bid)
	ValleyLife.QE("town_life.business", _qt)
	return _qr


func business_q137(lv: Node, bid: String) -> Dictionary:
	for b: Dictionary in businesses(lv):
		if String(b["bid"]) == bid:
			return b
	return {}


func town_of(lv: Node, sid: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = town_of_q137(lv, sid)
	ValleyLife.QE("town_life.town_of", _qt)
	return _qr


func town_of_q137(lv: Node, sid: String) -> Dictionary:
	for t: Dictionary in towns(lv):
		if String((t["town"] as Dictionary)["sid"]) == sid:
			return t["town"]
	return {}


# ------------------------------------------------------------------ the world's state at a business

## The crises at a town now: Belorgard's from the town's reasons (ValleyDeeds' TownPressure) and the fever; a
## region town's from the Chronicle's settlement row when the journey has one.
func crises_at(lv: Node, sid: String) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = crises_at_q137(lv, sid)
	ValleyLife.QE("town_life.crises_at", _qt)
	return _qr


func crises_at_q137(lv: Node, sid: String) -> Array:
	var out: Array = []
	var s: Object = lv.get(&"session")
	if s == null:
		return out
	if sid == VALLEY_SID or sid.begins_with(VALLEY_SID + "_"):
		var dl: Object = s.get(&"deeds")
		var store: Variant = dl.get(&"store") if dl != null else null
		var rs: Array = []
		if store is Object and store != null:
			var r_v: Variant = (store as Object).get(&"town_reasons")
			if r_v is Array:
				rs = r_v
		out.append_array(TownSizes.crises_of_reasons(rs))
		var nd: Variant = lv.get_node_or_null("ValleyNeeds") if lv.has_method(&"get_node_or_null") else null
		if nd is Object and nd != null and (nd as Object).get(&"outbreak") is Object:
			var ob: Object = (nd as Object).get(&"outbreak")
			if ob.has_method(&"is_active") and bool(ob.call(&"is_active")) and not ("plague" in out):
				out.append("plague")
	else:
		for c: Variant in _region_crises(lv, sid):
			if not (String(c) in out):
				out.append(String(c))
	return out


## A region town's crises now: the Chronicle's own row for it, read again each hour of the Chronicle (a siege that
## begins while the player is out in the country is there when he arrives); what its record said when the towns were
## planned only where the Chronicle has no such settlement.
func _region_crises(lv: Node, sid: String) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _region_crises_q137(lv, sid)
	ValleyLife.QE("town_life._region_crises", _qt)
	return _qr


func _region_crises_q137(lv: Node, sid: String) -> Array:
	var town := town_of(lv, sid)
	var ch: Variant = (lv.get(&"session") as Object).get(&"chronicle")
	var id := int(town.get("settlement_id", 0))
	if id == 0 or not (ch is Object) or ch == null or not (ch as Object).has_method(&"get_tick"):
		return town.get("crises", []) as Array
	var key := "%d:%d" % [(ch as Object).get_instance_id(), int((ch as Object).call(&"get_tick")) / 60]
	if key != _crises_key:
		_crises_key = key
		_crises.clear()
	if not _crises.has(sid):
		var live: Variant = TownSizes.live_crises(ch as Object, id)
		_crises[sid] = live if live is Array else town.get("crises", [])
	return _crises[sid] as Array


## The slot's state at `biz`, brought up to today (restocked toward the mean since the last visit).
func state_of(lv: Node, biz: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = state_of_q137(lv, biz)
	ValleyLife.QE("town_life.state_of", _qt)
	return _qr


func state_of_q137(lv: Node, biz: Dictionary) -> Dictionary:
	var s: Object = lv.get(&"session")
	var log := TownLifeLog.of(s)
	var slot := _slot(lv)
	var day := today(lv)
	var crises := crises_at(lv, String(biz["sid"]))
	var st := log.biz(slot, String(biz["bid"]))
	if st.is_empty():
		st = TownModel.fresh_state(_seed(s), biz, day, crises)
	else:
		TownModel.restock(_seed(s), biz, st, day, crises)
	log.set_biz(slot, String(biz["bid"]), st)
	return st


func is_open_now(lv: Node, biz: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_open_now_q137(lv, biz)
	ValleyLife.QE("town_life.is_open_now", _qt)
	return _qr


func is_open_now_q137(lv: Node, biz: Dictionary) -> bool:
	return TownModel.is_open(biz, hour_of(lv), crises_at(lv, String(biz["sid"])), rhythm_at(lv, String(biz["sid"])))


## The town's rhythm today (market day, feast, curfew: TownRhythm when the part is in), {} without it.
func rhythm_at(lv: Node, sid: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = rhythm_at_q137(lv, sid)
	ValleyLife.QE("town_life.rhythm_at", _qt)
	return _qr


func rhythm_at_q137(lv: Node, sid: String) -> Dictionary:
	var h: Object = handlers.get("rhythm", null)
	if h != null and h.has_method(&"rhythm_at"):
		return h.call(&"rhythm_at", self, lv, sid) as Dictionary
	return {}


## How this business's keeper meets a man his town's watch holds a warrant for (ValleyLawTowns.shop_manner).
func manner_of(lv: Node, b: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = manner_of_q137(lv, b)
	ValleyLife.QE("town_life.manner_of", _qt)
	return _qr


func manner_of_q137(lv: Node, b: Dictionary) -> String:
	var ll := ValleyLawLife.of(lv) if lv is LivingValley else null
	return String(ll.towns_of(lv).shop_manner(b)["manner"]) if ll != null else ""


func banned(st: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = banned_q137(st)
	ValleyLife.QE("town_life.banned", _qt)
	return _qr


func banned_q137(st: Dictionary) -> bool:
	return int(st.get("friend", 0)) < int((TownCatalog.top().get("friend", {}) as Dictionary).get("banned_below", -40))


# ------------------------------------------------------------------ ValleyLife provider

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q137(lv, pos, _fwd)
	ValleyLife.QE("town_life.interact_candidates", _qt)
	return _qr


func interact_candidates_q137(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var out: Array = []
	var reach := float(TownCatalog.top().get("reach_m", 3.2))
	for b: Dictionary in businesses(lv):
		var bp: Vector3 = b["pos"]
		if Vector2(bp.x - pos.x, bp.z - pos.z).length() <= reach:
			# A business's door answers before a settlement's own bed or stall at the same door (one card per door).
			# At the player's height, as the valley's other doors (_flat_at): a planner's door height is its lot's, not
			# the ground the player stands on.
			out.append({"id": ID_PREFIX + String(b["bid"]), "pos": Vector3(bp.x, pos.y, bp.z), "reach": reach, "fixed": true, "bias_deg": float(TownCatalog.top().get("door_bias_deg", 15.0))})
	for hn: String in handlers.keys():       # a part's own things to walk up to (the hustings of an election day)
		if (handlers[hn] as Object).has_method(&"part_candidates"):
			for m: Dictionary in (handlers[hn] as Object).call(&"part_candidates", self, lv, pos) as Array:
				out.append({"id": "%s%s:%s" % [ID_PREFIX, hn, m["id"]], "pos": Vector3(m["pos"].x, pos.y, m["pos"].z), "reach": float(m["reach"]), "fixed": true,
					"bias_deg": float(m.get("bias_deg", TownCatalog.top().get("door_bias_deg", 15.0)))})
	return out


## [handler, its own id] of a target that is a part's, [] else.
func _part_of_target(t: Dictionary) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _part_of_target_q137(t)
	ValleyLife.QE("town_life._part_of_target", _qt)
	return _qr


func _part_of_target_q137(t: Dictionary) -> Array:
	var p := String(t.get("id", "")).trim_prefix(ID_PREFIX).split(":", true, 1)
	var h: Object = handlers.get(p[0], null)
	return [h, p[1]] if p.size() == 2 and h != null and h.has_method(&"part_open") else []


## Opens a part's own page on the card, not a business's: `who` stands for the business (bid, sid) while it is open.
func open_part_page(lv: Node, who: Dictionary, page: String, spec: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_part_page_q137(lv, who, page, spec)
	ValleyLife.QE("town_life.open_part_page", _qt)
	return _qr


func open_part_page_q137(lv: Node, who: Dictionary, page: String, spec: Dictionary) -> Dictionary:
	_lv = lv
	_talk = who
	return show_page(lv, page, spec)


## Each part's handler that lives on the frame (bells, a bank's due loans, a business's takings) has `tick(tl, lv, dt)`.
func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q137(lv, dt)
	ValleyLife.QE("town_life.on_valley_tick", _qt)


func on_valley_tick_q137(lv: Node, dt: float) -> void:
	_bind_lands(lv)
	for hn: String in handlers.keys():
		var h: Object = handlers[hn]
		if h.has_method(&"tick"):
			h.call(&"tick", self, lv, dt)


## The session knows each country place by its land, for the prices told of it from afar (LandWorth), as soon as the country lies.
func _bind_lands(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_bind_lands_q137(lv)
	ValleyLife.QE("town_life._bind_lands", _qt)


func _bind_lands_q137(lv: Node) -> void:
	var s: Object = lv.get(&"session")
	var d := SettlementServices.design_of(lv)
	var key := "%d:%d:%d" % [s.get_instance_id(), (s.get(&"valley_map") as Object).get_instance_id() if s.get(&"valley_map") is Object else 0, d.get_instance_id() if d != null else 0] if s != null else ""
	if s != null and key != _lands_key:
		_lands_key = key
		LandWorth.bind(s, d)


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q137(lv, t)
	ValleyLife.QE("town_life.interact_prompt", _qt)
	return _qr


func interact_prompt_q137(lv: Node, t: Dictionary) -> String:
	var pt := _part_of_target(t)
	if not pt.is_empty():
		return String((pt[0] as Object).call(&"part_prompt", self, lv, pt[1]))
	var b := _biz_of_target(lv, t)
	if b.is_empty():
		return ""
	var v := vars_of(lv, b)
	return TownModel.fill(TownCatalog.word("prompt_open" if is_open_now(lv, b) else "prompt_closed"), v)


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q137(lv, t)
	ValleyLife.QE("town_life.use_interact_target", _qt)
	return _qr


func use_interact_target_q137(lv: Node, t: Dictionary) -> bool:
	var pt := _part_of_target(t)
	if not pt.is_empty():
		(pt[0] as Object).call(&"part_open", self, lv, pt[1])
		return true
	var b := _biz_of_target(lv, t)
	if b.is_empty():
		return false
	open_card(lv, b)
	return true


func _biz_of_target(lv: Node, t: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _biz_of_target_q137(lv, t)
	ValleyLife.QE("town_life._biz_of_target", _qt)
	return _qr


func _biz_of_target_q137(lv: Node, t: Dictionary) -> Dictionary:
	var id := String(t.get("id", ""))
	if not id.begins_with(ID_PREFIX):
		return {}
	return business(lv, id.substr(ID_PREFIX.length()))


## The words a card or prompt fills in for `b`.
func vars_of(lv: Node, b: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = vars_of_q137(lv, b)
	ValleyLife.QE("town_life.vars_of", _qt)
	return _qr


func vars_of_q137(lv: Node, b: Dictionary) -> Dictionary:
	var k := TownCatalog.kind(String(b["kind"]))
	var kw: Dictionary = k.get("words", {}) as Dictionary
	var h := TownModel.hours_of(b, crises_at(lv, String(b["sid"])), rhythm_at(lv, String(b["sid"])))
	return {"name": String(b["name"]), "keeper": String(b["keeper"]), "noun": String(kw.get("noun", "")), "verb": String(kw.get("verb", "")),
		"open": _clock_words(int(h.get("open", 0))), "close": _clock_words(int(h.get("close", 24))), "town": String(b.get("town", "")),
		"money": String(TownCatalog.top().get("money_word", ""))}


static func _clock_words(h: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _clock_words_q137(h)
	ValleyLife.QE("town_life._clock_words", _qt)
	return _qr


static func _clock_words_q137(h: int) -> String:
	return "%02d:00" % posmod(h, 24)


# ------------------------------------------------------------------ the card

func open_card(lv: Node, b: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_card_q137(lv, b)
	ValleyLife.QE("town_life.open_card", _qt)
	return _qr


func open_card_q137(lv: Node, b: Dictionary) -> Dictionary:
	_lv = lv
	_talk = b
	_page = "main"
	var news := ""
	for hn: String in handlers.keys():        # what a part has to tell him on his next visit to this town, once
		if (handlers[hn] as Object).has_method(&"news_at"):
			news = String((handlers[hn] as Object).call(&"news_at", lv, String(b["sid"])))
	return _present_main(lv, news)


func card_open() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = card_open_q137()
	ValleyLife.QE("town_life.card_open", _qt)
	return _qr


func card_open_q137() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


## The card goes down as by "leave" (a part opens a card of its own).
func put_down() -> void:
	var _qt := ValleyLife.QB()
	put_down_q137()
	ValleyLife.QE("town_life.put_down", _qt)


func put_down_q137() -> void:
	_talk = {}
	if card_open():
		_card.dismiss()


## Whether an act's own effects put a harmful deed on the law's record.
static func _breaks_law(a: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _breaks_law_q137(a)
	ValleyLife.QE("town_life._breaks_law", _qt)
	return _qr


static func _breaks_law_q137(a: Dictionary) -> bool:
	for part: String in ["effects", "win", "lose"]:
		for ef: Variant in (a.get(part, []) as Array if a.get(part) is Array else []):
			if ef is Dictionary and DeedJudge.is_harmful(StringName(str((ef as Dictionary).get("law", "")))):
				return true
	return false


## The business's main page again, with `extra` words above the greeting (parts redraw with this after a choice).
func present_main(lv: Node, extra: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = present_main_q137(lv, extra)
	ValleyLife.QE("town_life.present_main", _qt)
	return _qr


func present_main_q137(lv: Node, extra: String) -> Dictionary:
	return _present_main(lv, extra)


func _present_main(lv: Node, extra: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _present_main_q137(lv, extra)
	ValleyLife.QE("town_life._present_main", _qt)
	return _qr


func _present_main_q137(lv: Node, extra: String) -> Dictionary:
	var b := _talk
	var s: Object = lv.get(&"session")
	var slot := _slot(lv)
	var st := state_of(lv, b)
	var v := vars_of(lv, b)
	var open := is_open_now(lv, b)
	var crises := crises_at(lv, String(b["sid"]))
	var body := ""
	var choices: Array = []
	if banned(st):
		body = TownModel.fill(TownCatalog.word("banned_body"), v)
	elif not open:
		body = TownModel.fill(TownCatalog.word("closed_body"), v)
	else:
		body = TownModel.greeting(b, crises, today(lv))
	for hb: String in handlers.keys():
		if (handlers[hb] as Object).has_method(&"extra_body"):
			var line := String((handlers[hb] as Object).call(&"extra_body", self, lv, b, st))
			if line != "":
				body = line + ("\n\n" + body if body != "" else "")
	if extra != "":
		body = extra + ("\n\n" + body if body != "" else "")
	var money := money_of(s, slot)
	var refuses := manner_of(lv, b) == "refuse"           # cloud X roles: he serves nobody the watch is asking for (his line: TownDuties)
	if open and not banned(st) and not refuses:
		if not TownModel.rows_of(b, crises).is_empty():
			choices.append({"id": "buy", "text": TownCatalog.word("buy"), "enabled": true, "hint": TownCatalog.word("buy_hint")})
		if not (TownCatalog.kind(String(b["kind"])).get("buys", []) as Array).is_empty():
			choices.append({"id": "sell", "text": TownCatalog.word("sell"), "enabled": true, "hint": TownCatalog.word("sell_hint")})
	if not banned(st) and not refuses:
		var ctx := {"open": open, "friend": int(st.get("friend", 0)), "rank": rank_of(lv), "day": today(lv), "done": st.get("done", {}), "money": money, "crises": crises, "no_bed": no_bed(lv), "minute": _minute(lv), "blessed": TownBlessing.had_now(lv), "watched": _watched(lv, slot), "own": _owns(lv, slot, b)}
		for e: Dictionary in TownModel.acts_for(b, ctx):
			var a: Dictionary = e["act"]
			var cost := int(a.get("cost", 0))
			var label := String(a.get("label", ""))
			if bool(a.get("local", false)):
				label = TownIdentity.only_label(label)
			label = TownModel.priced(label, cost)
			choices.append({"id": "act:" + String(a["id"]), "text": label, "enabled": bool(e["enabled"]), "hint": _act_hint(a, String(e["why"]), String(ctx["no_bed"])),
				"harm": String(e["role"]) == "thief" or _breaks_law(a)})
	if int(st.get("debt", 0)) > 0 and not banned(st):
		var dv := v.duplicate()
		dv["debt"] = int(st["debt"])
		choices.append({"id": "settle", "text": TownModel.fill(TownCatalog.word("settle"), dv), "enabled": money >= int(st["debt"]),
			"hint": TownModel.fill(TownCatalog.word("settle_hint"), dv)})
	for hn: String in handlers.keys():
		var h: Object = handlers[hn]
		if h.has_method(&"extra_choices"):
			choices.append_array(h.call(&"extra_choices", self, lv, b, st) as Array)
	choices.append({"id": "leave", "text": TownCatalog.word("leave"), "enabled": true, "hint": ""})
	var state_w := TownCatalog.word("state_banned" if banned(st) else ("state_open" if open else "state_closed"))
	var hv := v.duplicate()
	hv["state"] = state_w
	var h := TownModel.hours_of(b, crises, rhythm_at(lv, String(b["sid"])))
	var hours_w := TownCatalog.word("always_open") if int(h.get("open", 0)) == int(h.get("close", 24)) or (int(h.get("open", 0)) <= 0 and int(h.get("close", 24)) >= 24) \
		else TownModel.fill(TownCatalog.word("hours_fmt"), v)
	var facts: Array = [
		{"k": TownCatalog.word("fact_keeper"), "v": String(b["keeper"])},
		{"k": TownCatalog.word("fact_hours"), "v": hours_w},
		{"k": TownCatalog.word("fact_friend"), "v": TownModel.friend_words(int(st.get("friend", 0)))},
		{"k": TownCatalog.word("fact_purse"), "v": "%d %s" % [money, String(TownCatalog.top().get("money_word", ""))]},  # theme-lint: ok (a key into the theme's words)
	]
	var blessing := TownBlessing.line_now(lv)
	if blessing != "":
		facts.append({"k": TownBlessing.word("fact"), "v": blessing})
	_page = "main"
	return _show(lv, {"title": TownModel.fill(TownCatalog.word("title"), v), "subtitle": TownModel.fill(TownCatalog.word("subtitle"), hv), "body": body,
		"facts": facts, "choices": choices, "show_hints": true})


func _present_buy(lv: Node, extra: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _present_buy_q137(lv, extra)
	ValleyLife.QE("town_life._present_buy", _qt)
	return _qr


func _present_buy_q137(lv: Node, extra: String) -> Dictionary:
	var b := _talk
	var s: Object = lv.get(&"session")
	var slot := _slot(lv)
	var st := state_of(lv, b)
	var crises := crises_at(lv, String(b["sid"]))
	var buffs := TownLifeLog.of(s).buffs_at(slot, now_min(lv))
	var money := money_of(s, slot)
	var bed := no_bed(lv)
	var choices: Array = []
	for r: Dictionary in TownModel.rows_of(b, crises):
		var left := int((st["stock"] as Dictionary).get(String(r["id"]), 0))
		var price := row_price(lv, b, r, crises, int(st.get("friend", 0)), buffs)
		var v := {"item": String(r["words"]), "price": price, "money": String(TownCatalog.top().get("money_word", "")), "left": left}
		var shut := bed if TownModel.sleeps(r.get("use", {})) else ""
		choices.append({"id": "buy:" + String(r["id"]), "text": TownModel.fill(TownCatalog.word("buy_row"), v), "enabled": left > 0 and money >= price and shut == "",
			"hint": shut if shut != "" else TownModel.fill(TownCatalog.word("buy_row_hint"), v)})
	choices.append({"id": "back", "text": TownCatalog.word("back"), "enabled": true, "hint": ""})
	_page = "buy"
	var v2 := vars_of(lv, b)
	return _show(lv, {"title": TownModel.fill(TownCatalog.word("title"), v2), "subtitle": String(b["keeper"]), "body": extra,
		"facts": [{"k": TownCatalog.word("fact_purse"), "v": "%d %s" % [money, String(TownCatalog.top().get("money_word", ""))]}],  # theme-lint: ok (a key into the theme's words)
		"choices": choices, "show_hints": true})


func _present_sell(lv: Node, extra: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _present_sell_q137(lv, extra)
	ValleyLife.QE("town_life._present_sell", _qt)
	return _qr


func _present_sell_q137(lv: Node, extra: String) -> Dictionary:
	var b := _talk
	var s: Object = lv.get(&"session")
	var slot := _slot(lv)
	var st := state_of(lv, b)
	var sf: Object = s.get(&"surfaces") if s != null else null
	var choices: Array = []
	for g_v: Variant in (TownCatalog.kind(String(b["kind"])).get("buys", []) as Array):
		var g := String(g_v)
		var have := int(sf.call(&"goods_of", slot, StringName(g))) if sf != null else 0
		if have <= 0:
			continue
		var price := sell_price(lv, b, g)
		var v := {"item": _good_words(lv, g), "price": price, "money": String(TownCatalog.top().get("money_word", "")), "have": have}
		choices.append({"id": "sell:" + g, "text": TownModel.fill(TownCatalog.word("sell_row"), v), "enabled": int(st.get("till", 0)) >= price,
			"hint": TownModel.fill(TownCatalog.word("sell_row_hint"), v)})
	var body := extra
	if choices.is_empty():
		body = (extra + "\n\n" if extra != "" else "") + TownModel.fill(TownCatalog.word("nothing_to_sell"), vars_of(lv, b))
	choices.append({"id": "back", "text": TownCatalog.word("back"), "enabled": true, "hint": ""})
	_page = "sell"
	var v2 := vars_of(lv, b)
	return _show(lv, {"title": TownModel.fill(TownCatalog.word("title"), v2), "subtitle": String(b["keeper"]), "body": body,
		"facts": [{"k": TownCatalog.word("fact_till"), "v": "%d %s" % [int(st.get("till", 0)), String(TownCatalog.top().get("money_word", ""))]}],
		"choices": choices, "show_hints": true})


func _show(lv: Node, spec: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _show_q137(lv, spec)
	ValleyLife.QE("town_life._show", _qt)
	return _qr


func _show_q137(lv: Node, spec: Dictionary) -> Dictionary:
	var slot := _slot(lv)
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "TownLifeCard"
		lv.add_child(_card)
		_card.choice_selected.connect(func(id: String) -> void: choose(_lv, id))
	_card.bind(lv.get(&"hud_orchestrator"), slot)
	spec["realm_material"] = "manuscript"
	last_card = spec
	return _card.present(spec)


## The player's answer on the card. Returns the outcome {ok, choice, text, ...}.
func choose(lv: Node, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = choose_q137(lv, id)
	ValleyLife.QE("town_life.choose", _qt)
	return _qr


func choose_q137(lv: Node, id: String) -> Dictionary:
	if lv == null or _talk.is_empty():
		return {"ok": false}
	var out: Dictionary = {"ok": true, "choice": id, "text": ""}
	if id == "leave":
		_talk = {}
		if card_open():
			_card.dismiss()
	elif id == "back":
		_present_main(lv, "")
	elif id == "buy":
		_present_buy(lv, "")
	elif id == "sell":
		_present_sell(lv, "")
	elif id.begins_with("buy:"):
		out = buy(lv, _talk, id.substr(4))
		_present_buy(lv, String(out.get("text", "")))
	elif id.begins_with("sell:"):
		out = sell(lv, _talk, id.substr(5))
		_present_sell(lv, String(out.get("text", "")))
	elif id == "settle":
		out = settle(lv, _talk)
		_present_main(lv, String(out.get("text", "")))
	elif id.begins_with("act:"):
		out = do_act(lv, _talk, id.substr(4))
		if not _talk.is_empty() and (_page == "main" or not card_open()):
			_present_main(lv, String(out.get("text", "")))
	else:
		var h: Object = _handler_for_choice(id)
		if h != null:
			out = h.call(&"choose", self, lv, _talk, id) as Dictionary
	out["choice"] = id
	last_outcome = out
	return out


func _handler_for_choice(id: String) -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _handler_for_choice_q137(id)
	ValleyLife.QE("town_life._handler_for_choice", _qt)
	return _qr


func _handler_for_choice_q137(id: String) -> Object:
	var i := id.find(":")
	return handlers.get(id.substr(0, i), null) if i > 0 else null


## Shows a part's own page (a handler's rows), keeping the card's frame.
func show_page(lv: Node, page: String, spec: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = show_page_q137(lv, page, spec)
	ValleyLife.QE("town_life.show_page", _qt)
	return _qr


func show_page_q137(lv: Node, page: String, spec: Dictionary) -> Dictionary:
	_page = page
	return _show(lv, spec)


# ------------------------------------------------------------------ buying, selling, doing

## What a stock row costs now: its own price, and for a row that is one of the market's goods never less than the town's
## stalls ask for as much of it (a shop would sell there itself).
func row_price(lv: Node, b: Dictionary, r: Dictionary, crises: Array, friend: int, buffs: Array) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = row_price_q137(lv, b, r, crises, friend, buffs)
	ValleyLife.QE("town_life.row_price", _qt)
	return _qr


func row_price_q137(lv: Node, b: Dictionary, r: Dictionary, crises: Array, friend: int, buffs: Array) -> int:
	var price := TownModel.price_of(b, r, crises, friend, buffs, extra_price_bp(lv, b))
	var g: Variant = (r.get("use", {}) as Dictionary).get("good") if r.get("use") is Dictionary else null
	var s: Object = lv.get(&"session")
	var sf: Object = s.get(&"surfaces") if s != null else null
	if g is Array and (g as Array).size() == 2 and sf != null and sf.has_method(&"buy_price"):
		price = maxi(price, int((g as Array)[1]) * int(sf.call(&"buy_price", StringName(String((g as Array)[0])), market_of(lv, b))))
	if manner_of(lv, b) == "dear":           # what the risk of serving him costs (SP S26)
		price = ceili(float(price) * float((ValleyRegard.data().get("keepers", {}) as Dictionary).get("dear_bp", 15000)) / 10000.0)
	return price


func buy(lv: Node, b: Dictionary, row_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = buy_q137(lv, b, row_id)
	ValleyLife.QE("town_life.buy", _qt)
	return _qr


func buy_q137(lv: Node, b: Dictionary, row_id: String) -> Dictionary:
	var s: Object = lv.get(&"session")
	var slot := _slot(lv)
	var st := state_of(lv, b)
	var crises := crises_at(lv, String(b["sid"]))
	var r := TownModel.row_of(b, row_id, crises)
	var mw := String(TownCatalog.top().get("money_word", ""))
	if r.is_empty() or not is_open_now(lv, b) or banned(st):
		return {"ok": false, "text": ""}
	var left := int((st["stock"] as Dictionary).get(row_id, 0))
	if left <= 0:
		return {"ok": false, "text": TownCatalog.word("sold_out")}
	var price := row_price(lv, b, r, crises, int(st.get("friend", 0)), TownLifeLog.of(s).buffs_at(slot, now_min(lv)))
	if money_of(s, slot) < price:
		return {"ok": false, "text": TownModel.fill(TownCatalog.word("short"), {"price": price, "money": mw})}
	if TownModel.sleeps(r.get("use", {})) and no_bed(lv) != "":      # asked before the money is taken
		return {"ok": false, "text": no_bed(lv)}
	pay(lv, -price)
	(st["stock"] as Dictionary)[row_id] = left - 1
	st["till"] = int(st.get("till", 0)) + price
	var fr := TownCatalog.top().get("friend", {}) as Dictionary
	_friend(st, int(fr.get("per_buy", 1)))
	var applied := apply_effects(lv, b, st, _use_effects(r.get("use", {})))
	TownLifeLog.of(s).set_biz(slot, String(b["bid"]), st)
	_minded(lv, b, "slept" if TownModel.sleeps(r.get("use", {})) else "bought", TownMemory.thing(String(r["words"])))
	var text := TownModel.fill(TownCatalog.word("bought"), {"item": String(r["words"]), "price": price, "money": mw})
	return {"ok": true, "text": text, "price": price, "row": row_id, "applied": applied}


## Cloud X: the keeper of `b` keeps him in mind for it (TownMemory), in the country's towns.
func _minded(lv: Node, b: Dictionary, kind: String, what := "") -> void:
	var _qt := ValleyLife.QB()
	_minded_q137(lv, b, kind, what)
	ValleyLife.QE("town_life._minded", _qt)


func _minded_q137(lv: Node, b: Dictionary, kind: String, what := "") -> void:
	TownMemory.note(lv.get(&"session"), _slot(lv), int(town_of(lv, String(b["sid"])).get("settlement_id", 0)), String(b.get("keeper", "")), kind, what)


## What the parts add to a business's prices now, in basis points (a town's matter that came out well or badly).
func extra_price_bp(lv: Node, b: Dictionary) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = extra_price_bp_q137(lv, b)
	ValleyLife.QE("town_life.extra_price_bp", _qt)
	return _qr


func extra_price_bp_q137(lv: Node, b: Dictionary) -> int:
	var bp := 0
	for hn: String in handlers.keys():
		var h: Object = handlers[hn]
		if h.has_method(&"price_bp"):
			bp += int(h.call(&"price_bp", self, lv, b))
	return bp


## A stock row's `use` (an object of effect keys) as an effect list.
static func _use_effects(use_v: Variant) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _use_effects_q137(use_v)
	ValleyLife.QE("town_life._use_effects", _qt)
	return _qr


static func _use_effects_q137(use_v: Variant) -> Array:
	var out: Array = []
	if use_v is Dictionary:
		for k: String in (use_v as Dictionary).keys():
			out.append({k: (use_v as Dictionary)[k]})
	return out


## The stalls whose prices this business goes by: its own country town's (lane N by role), "" for the board of the town the
## walked valley stands for.
func market_of(lv: Node, b: Dictionary) -> StringName:
	var _qt := ValleyLife.QB()
	var _qr: StringName = market_of_q137(lv, b)
	ValleyLife.QE("town_life.market_of", _qt)
	return _qr


func market_of_q137(lv: Node, b: Dictionary) -> StringName:
	var s := lv.get(&"session") as ValleySession
	var rec := ValleyTownHouse.record(lv, int(town_of(lv, String(b["sid"])).get("settlement_id", 0))) if s != null and s.surfaces != null else {}
	return SettlementServices.open_market(s.surfaces, rec, s.chronicle, s) if not rec.is_empty() else &""


func sell_price(lv: Node, b: Dictionary, good: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = sell_price_q137(lv, b, good)
	ValleyLife.QE("town_life.sell_price", _qt)
	return _qr


func sell_price_q137(lv: Node, b: Dictionary, good: String) -> int:
	var s: Object = lv.get(&"session")
	var sf: Object = s.get(&"surfaces") if s != null else null
	var base := int(sf.call(&"sell_price", StringName(good), market_of(lv, b))) if sf != null and sf.has_method(&"sell_price") else 5
	var bp := int((TownCatalog.kind(String(b["kind"])).get("buy_bp", 9000)))
	return maxi(1, (base * bp) / TownModel.BP)


func sell(lv: Node, b: Dictionary, good: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = sell_q137(lv, b, good)
	ValleyLife.QE("town_life.sell", _qt)
	return _qr


func sell_q137(lv: Node, b: Dictionary, good: String) -> Dictionary:
	var s: Object = lv.get(&"session")
	var slot := _slot(lv)
	var st := state_of(lv, b)
	var sf: Object = s.get(&"surfaces") if s != null else null
	if sf == null or not (good in (TownCatalog.kind(String(b["kind"])).get("buys", []) as Array)) or not is_open_now(lv, b) or banned(st):
		return {"ok": false, "text": ""}
	if int(sf.call(&"goods_of", slot, StringName(good))) <= 0:
		return {"ok": false, "text": ""}
	var price := sell_price(lv, b, good)
	if int(st.get("till", 0)) < price:
		return {"ok": false, "text": TownModel.fill(TownCatalog.word("till_short"), vars_of(lv, b))}
	sf.call(&"credit_goods", slot, StringName(good), -1)
	sf.emit_signal(&"sold_aside", slot, StringName(good), 1, market_of(lv, b))     # the town has one more of it: the next fetches less, here and at the stalls
	pay(lv, price)
	st["till"] = int(st.get("till", 0)) - price
	TownLifeLog.of(s).set_biz(slot, String(b["bid"]), st)
	return {"ok": true, "text": TownModel.fill(TownCatalog.word("sold"), {"item": _good_words(lv, good), "price": price,
		"money": String(TownCatalog.top().get("money_word", ""))}), "price": price}


## Pays what the slot owes this business (credit taken as the keeper's favour). The keeper warms a little.
func settle(lv: Node, b: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = settle_q137(lv, b)
	ValleyLife.QE("town_life.settle", _qt)
	return _qr


func settle_q137(lv: Node, b: Dictionary) -> Dictionary:
	var s: Object = lv.get(&"session")
	var slot := _slot(lv)
	var st := state_of(lv, b)
	var owed := int(st.get("debt", 0))
	if owed <= 0 or money_of(s, slot) < owed:
		return {"ok": false, "text": ""}
	pay(lv, -owed)
	st["debt"] = 0
	st["till"] = int(st.get("till", 0)) + owed
	_friend(st, 2)
	TownLifeLog.of(s).set_biz(slot, String(b["bid"]), st)
	return {"ok": true, "text": TownModel.fill(TownCatalog.word("settled"), {"debt": owed, "money": String(TownCatalog.top().get("money_word", ""))})}


func do_act(lv: Node, b: Dictionary, aid: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = do_act_q137(lv, b, aid)
	ValleyLife.QE("town_life.do_act", _qt)
	return _qr


func do_act_q137(lv: Node, b: Dictionary, aid: String) -> Dictionary:
	var s: Object = lv.get(&"session")
	var slot := _slot(lv)
	var st := state_of(lv, b)
	var e := TownModel.act_by_id(b, aid)
	if e.is_empty() or banned(st):
		return {"ok": false, "text": ""}
	var open := is_open_now(lv, b)
	var ctx := {"open": open, "friend": int(st.get("friend", 0)), "rank": rank_of(lv), "day": today(lv), "done": st.get("done", {}), "money": money_of(s, slot), "crises": crises_at(lv, String(b["sid"])), "no_bed": no_bed(lv), "minute": _minute(lv), "blessed": TownBlessing.had_now(lv), "watched": _watched(lv, slot), "own": _owns(lv, slot, b)}
	var listed := TownModel.acts_for(b, ctx)
	var ok := false
	for x: Dictionary in listed:
		if String((x["act"] as Dictionary)["id"]) == aid and bool(x["enabled"]):
			ok = true
	if not ok:
		return {"ok": false, "text": ""}
	var act: Dictionary = e["act"]
	if int(st.get("debt", 0)) > 0 and _gives_credit(act):   # no more on credit until the last is paid
		return {"ok": false, "text": TownModel.fill(TownCatalog.word("owe_first"), vars_of(lv, b))}
	var role := String(e["role"])
	var res: Dictionary
	if String(act.get("handler", "")) != "" and handlers.has(String(act["handler"])):
		res = (handlers[String(act["handler"])] as Object).call(&"handle", self, lv, b, act, ctx) as Dictionary
	else:
		var busy := clampf(float(int(hour_of(lv)) in [11, 12, 13, 17, 18]) * 1.0, 0.0, 1.0)
		res = TownModel.resolve(b, act, {"seed": _seed(s), "slot": slot, "serial": int(st.get("serial", 0)), "friend": int(st.get("friend", 0)), "busy": busy})
	st["serial"] = int(st.get("serial", 0)) + 1
	var went := bool(res.get("ok", true))
	var first_today := int((st["done"] as Dictionary).get(aid, -1)) != today(lv)
	if went:
		(st["done"] as Dictionary)[aid] = today(lv)
	if went and first_today and role == "acts" and String(act.get("handler", "")) == "":   # a part's page opening is not custom; nor is the tenth throw
		_friend(st, int((TownCatalog.top().get("friend", {}) as Dictionary).get("per_act", 2)))
	if went:         # the work's hours first: what it leaves (a buff's hours, the morning's words) begins when it is done
		_pass_time(lv, TownModel.minutes_of(act, _minute(lv)))
	var applied := apply_effects(lv, b, st, res.get("effects", []) as Array)
	TownLifeLog.of(s).set_biz(slot, String(b["bid"]), st)
	var text := String(res.get("text", ""))
	for a: Dictionary in applied:
		if String(a["key"]) in ["rumour", "bless"] and String(a["value"]) != "":
			text = (text + " " + String(a["value"])).strip_edges()
	if role == "thief" and res.get("won", null) == true and int(town_of(lv, String(b["sid"])).get("settlement_id", 0)) != 0:
		_unnoticed(lv, b, act)      # cloud X roles: the keeper was none the wiser; the street may have been
	if role == "thief" and res.get("won", null) == false:
		_minded(lv, b, "caught")
	elif went and role == "acts" and int(act.get("cost", 0)) > 0:
		_minded(lv, b, "paid")
	if role == "thief" and res.get("won", null) == false:
		text = TownModel.fill(TownCatalog.word("caught"), vars_of(lv, b)) + " " + text
	return {"ok": bool(res.get("ok", true)), "text": text, "won": res.get("won", null), "role": role, "applied": applied}


## Whether a shutter was forced in town since last evening (the running buff the break-in leaves).
static func _watched(lv: Node, slot: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _watched_q137(lv, slot)
	ValleyLife.QE("town_life._watched", _qt)
	return _qr


static func _watched_q137(lv: Node, slot: int) -> bool:
	return String(TownModel.break_in().get("watched", "")) in TownLifeLog.of(lv.get(&"session")).buffs_at(slot, now_min(lv))


## Whether the house is the player's own (TownOwn): nobody breaks into his own shop.
static func _owns(lv: Node, slot: int, b: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _owns_q137(lv, slot, b)
	ValleyLife.QE("town_life._owns", _qt)
	return _qr


static func _owns_q137(lv: Node, slot: int, b: Dictionary) -> bool:
	var parts: Dictionary = TownLifeLog.of(lv.get(&"session")).slot(slot)["parts"]
	return parts.has(TownOwn.PART) and TownOwn.owns(TownOwn.normalize(parts[TownOwn.PART]), String(b.get("bid", "")))


static func _minute(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _minute_q137(lv)
	ValleyLife.QE("town_life._minute", _qt)
	return _qr


static func _minute_q137(lv: Node) -> int:
	return posmod(ValleyOrientation.visible_minute(lv), 1440)


## An act's minutes on the valley's one clock (ValleyOrientation.pass_minutes). MULTIPLAYER Rule 8: only a single player
## moves the shared clock (ValleySkillsLife keeps the same rule).
func _pass_time(lv: Node, minutes: int) -> void:
	var _qt := ValleyLife.QB()
	_pass_time_q137(lv, minutes)
	ValleyLife.QE("town_life._pass_time", _qt)


func _pass_time_q137(lv: Node, minutes: int) -> void:
	var sf: Object = (lv.get(&"session") as Object).get(&"surfaces")
	var players: Variant = sf.get(&"slots") if sf != null else null
	if minutes > 0 and (not (players is Object) or int((players as Object).call(&"count")) <= 1):
		ValleyOrientation.pass_minutes(lv, minutes)


static func _gives_credit(act: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _gives_credit_q137(act)
	ValleyLife.QE("town_life._gives_credit", _qt)
	return _qr


static func _gives_credit_q137(act: Dictionary) -> bool:
	for e_v: Variant in (act.get("effects", []) as Array):
		if e_v is Dictionary and (e_v as Dictionary).has("debt"):
			return true
	return false


# ------------------------------------------------------------------ effects

## Applies an effect list for the local slot at business `b` (state `st`, saved by the caller). Returns what was done:
## [{key, value, ok}].
func apply_effects(lv: Node, b: Dictionary, st: Dictionary, effs: Array) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = apply_effects_q137(lv, b, st, effs)
	ValleyLife.QE("town_life.apply_effects", _qt)
	return _qr


func apply_effects_q137(lv: Node, b: Dictionary, st: Dictionary, effs: Array) -> Array:
	var s: Object = lv.get(&"session")
	var slot := _slot(lv)
	var log := TownLifeLog.of(s)
	var done: Array = []
	for e_v: Variant in effs:
		if not (e_v is Dictionary) or (e_v as Dictionary).is_empty():
			continue
		var k := String((e_v as Dictionary).keys()[0])
		var v: Variant = (e_v as Dictionary)[k]
		var ok := true
		match k:
			"coin":  # theme-lint: ok (the effect schema key)
				pay(lv, int(v))
			"good":
				var g: Array = v as Array
				if int(g[1]) != 0:
					var sf: Object = s.get(&"surfaces")
					ok = sf != null and int(sf.call(&"credit_goods", slot, StringName(String(g[0])), int(g[1]))) >= 0
			"keep":
				log.add_bag(slot, String(v), 1)
			"eat":
				ok = _needs(lv, slot, {"kind": "food", "nutrition": float((v as Dictionary).get("nutrition", 30.0))}.merged(_buff_arg(v as Dictionary)))
			"drink":
				ok = _needs(lv, slot, {"kind": "drink", "amount": float(v)})
			"tire":
				var nd: Object = ValleyNeeds.of(lv) if lv is Node else null
				if nd != null and nd.has_method(&"note_work"):
					nd.call(&"note_work", slot, 0.6, float(v))
			"sleep":
				ok = _sleep(lv, slot, b)
			"cure":
				var r: Variant = s.call(&"submit_sim_command", slot, &"cure_disease", {"remedy_id": String(v)}) if s.has_method(&"submit_sim_command") else {}
				ok = r is Dictionary and bool((r as Dictionary).get("ok", false))
			"heal":
				ok = _heal(lv, float(v))
			"buff":
				var bd: Dictionary = v
				log.add_buff(slot, String(bd.get("id", "")), String(bd.get("label", "")), now_min(lv) + float(bd.get("hours", 1)) * 60.0)
			"bless":
				var got := TownBlessing.pray(lv, String(v))
				ok = bool(got["ok"])
				v = String(got["text"])
			"friend":
				_friend(st, int(v))
			"fame":
				log.add_fame(slot, String(b["sid"]), int(v))
			"debt":
				st["debt"] = int(st.get("debt", 0)) + int(v)
			"till_take":
				var take := roundi(float(int(st.get("till", 0))) * clampf(float(v), 0.0, 1.0))
				st["till"] = int(st.get("till", 0)) - take
				pay(lv, take)
			"steal":
				var rows := TownModel.rows_of(b, crises_at(lv, String(b["sid"])))
				var stock: Dictionary = st["stock"]
				var got := ""
				for r: Dictionary in rows:
					if int(stock.get(String(r["id"]), 0)) > 0:
						got = String(r["id"])
						stock[got] = int(stock[got]) - 1
						apply_effects(lv, b, st, _use_effects(r.get("use", {})))
						break
				ok = got != ""
			"standing", "law":
				ok = _deed(lv, slot, b, k, String(v))
			"rumour":
				var said := _rumour(lv, b)
				ok = said != ""
				v = said
			"toast":
				_toast(lv, String(v))
			"handler":
				pass
		done.append({"key": k, "value": v, "ok": ok})
	return done


## Why no bed is to be had now, in words ("" when one is): the Flagon's own two rules hold at every bed in town. A night is
## taken from dusk (ValleyOrientation.may_sleep: a bed let at 15:00 woke the player at 23:00), and nobody lodges whom the
## watch holds a warrant for (ValleyLaw.refuses_rest).
func no_bed(lv: Node) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = no_bed_q137(lv)
	ValleyLife.QE("town_life.no_bed", _qt)
	return _qr


func no_bed_q137(lv: Node) -> String:
	var fighting := ValleyRest.fight_refusal(lv, _slot(lv))      # lane N: nor while a battle is open or a fight is on
	if fighting != "":
		return fighting
	if not ValleyOrientation.may_sleep(lv):
		return TownModel.fill(TownCatalog.word("bed_by_day"), {"from": "%02d:00" % ValleyOrientation.SLEEP_FROM_HOUR})
	var law := ValleyLaw.of(lv.get(&"session")) if lv.get(&"session") != null else null
	return TownCatalog.word("bed_wanted") if law != null and law.refuses_rest(_slot(lv)) else ""


## The one way to sleep (docs/cloud/z/OWNERS.md): the surfaces' rest, then the living clock to first light
## (ValleyOrientation.after_rest), then the needs' night (ValleyNeeds.after_sleep), then the sleep autosave, as the
## Flagon's room does. The bed was paid for by the act or row that named this effect.
func _sleep(lv: Node, slot: int, b: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _sleep_q137(lv, slot, b)
	ValleyLife.QE("town_life._sleep", _qt)
	return _qr


func _sleep_q137(lv: Node, slot: int, b: Dictionary) -> bool:
	var s: Object = lv.get(&"session")
	var sf: Object = s.get(&"surfaces") if s != null else null
	if sf == null or not bool(sf.call(&"has_player", slot)):
		return false
	var before := int((sf.call(&"player_state", slot) as Dictionary).get("rest_count", 0))
	# The surfaces' rest needs a room lease: take one night under this business's id, its fee handed back first (the
	# bed was paid by the act or row that named the sleep), so the one rest path runs and the law sees a lodger.
	var lease_key := StringName(String(b.get("bid", "")))
	sf.call(&"credit_coin", slot, int(sf.call(&"room_rate", lease_key)))  # theme-lint: ok (existing one-purse API name)
	sf.call(&"submit", slot, &"rent_room", {"inn_id": lease_key, "nights": 1})  # theme-lint: ok (the surfaces' lease argument name)
	sf.call(&"flush")
	sf.call(&"submit", slot, &"rest", {"kind": &"sleep", "hours": 8, "inn_id": lease_key})  # theme-lint: ok (the surfaces' lease argument name)
	sf.call(&"flush")
	var after := int((sf.call(&"player_state", slot) as Dictionary).get("rest_count", 0))
	if after <= before:
		return false
	ValleyOrientation.after_rest(lv, before, _woken.bind(lv, slot, before, String(b.get("name", ""))))
	return true


static func _woken(lv: Node, slot: int, before: int, place: String) -> void:
	var _qt := ValleyLife.QB()
	_woken_q137(lv, slot, before, place)
	ValleyLife.QE("town_life._woken", _qt)


static func _woken_q137(lv: Node, slot: int, before: int, place: String) -> void:
	ValleyNeeds.of(lv).after_sleep(slot, before)
	if lv.has_method(&"request_valley_autosave"):
		lv.call(&"request_valley_autosave", AutosaveManager.TRIGGER_SLEEP, place, true)


static func _buff_arg(v: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _buff_arg_q137(v)
	ValleyLife.QE("town_life._buff_arg", _qt)
	return _qr


static func _buff_arg_q137(v: Dictionary) -> Dictionary:
	if v.get("buff", null) is Dictionary:
		var bd: Dictionary = v["buff"]
		return {"cooked_buff": {"id": String(bd.get("id", "")), "label": String(bd.get("label", "")), "stamina_bonus": float(bd.get("stamina", 0.05)),
			"warmth_bonus": float(bd.get("warmth", 0.05)), "remaining_hours": float(bd.get("hours", 4.0)), "slot": TableRules.MEAL}}
	return {}


func _friend(st: Dictionary, n: int) -> void:
	var _qt := ValleyLife.QB()
	_friend_q137(st, n)
	ValleyLife.QE("town_life._friend", _qt)


func _friend_q137(st: Dictionary, n: int) -> void:
	var fr := TownCatalog.top().get("friend", {}) as Dictionary
	st["friend"] = clampi(int(st.get("friend", 0)) + n, int(fr.get("min", -100)), int(fr.get("max", 100)))


func _needs(lv: Node, slot: int, args: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _needs_q137(lv, slot, args)
	ValleyLife.QE("town_life._needs", _qt)
	return _qr


func _needs_q137(lv: Node, slot: int, args: Dictionary) -> bool:
	var s: Object = lv.get(&"session")
	if s == null or not s.has_method(&"submit_sim_command"):
		return false
	var nd: Object = ValleyNeeds.of(lv) if lv is Node else null
	if nd != null and nd.has_method(&"drain_to_now"):
		nd.call(&"drain_to_now", slot, false)
	var r: Variant = s.call(&"submit_sim_command", slot, &"needs_consume", args)
	return r is Dictionary and bool((r as Dictionary).get("ok", false))


func _heal(lv: Node, frac: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _heal_q137(lv, frac)
	ValleyLife.QE("town_life._heal", _qt)
	return _qr


func _heal_q137(lv: Node, frac: float) -> bool:
	var pa: Variant = lv.get(&"player_actor")
	if not (pa is Object) or pa == null:
		return false
	var hp: Variant = (pa as Object).get(&"hp")
	var mx: Variant = (pa as Object).get(&"max_hp")
	if hp == null or mx == null:
		return false
	(pa as Object).set(&"hp", minf(float(mx), float(hp) + float(mx) * clampf(frac, 0.0, 1.0)))
	return true


func _deed(lv: Node, slot: int, b: Dictionary, k: String, kind: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _deed_q137(lv, slot, b, k, kind)
	ValleyLife.QE("town_life._deed", _qt)
	return _qr


func _deed_q137(lv: Node, slot: int, b: Dictionary, k: String, kind: String) -> bool:
	var s: Object = lv.get(&"session")
	if k == "standing":
		var prog: Variant = s.get(&"progression")
		if prog is Object and prog != null and bool((prog as Object).call(&"has_slot", slot)):
			var fid := ValleyRankVerbs.of(s).home_faction(slot) if s is ValleySession else ""
			if fid != "":
				(prog as Object).call(&"dispatch_deed", slot, fid, kind, 0, 1.0)
				return true
		return false
	var dl: Object = s.get(&"deeds")
	if dl == null:
		return false
	if int(town_of(lv, String(b["sid"])).get("settlement_id", 0)) != 0:      # cloud X roles: seen and charged by that town's own people
		return ValleyLawLife.of(lv).towns_of(lv).business_deed(b, kind, true)
	var rec: Dictionary = dl.call(&"record", slot, StringName(kind), {"pos": b.get("pos", Vector3.ZERO), "observers": [], "magnitude": 1.0,
		"subkind": "town_" + String(b["kind"]), "flags": 0}) as Dictionary
	return bool(rec.get("ok", false))


## A thief's act that came off, in a town of the country: the crime it would have been, for whoever outside saw it.
func _unnoticed(lv: Node, b: Dictionary, act: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_unnoticed_q137(lv, b, act)
	ValleyLife.QE("town_life._unnoticed", _qt)


func _unnoticed_q137(lv: Node, b: Dictionary, act: Dictionary) -> void:
	for e_v: Variant in ((act.get("chance", {}) as Dictionary).get("lose", []) as Array):
		if e_v is Dictionary and (e_v as Dictionary).has("law"):
			ValleyLawLife.of(lv).towns_of(lv).business_deed(b, String((e_v as Dictionary)["law"]), false)
			return


## The rumours provider tells one through this business's keeper (a teller of the kind's `teller` kind, townsfolk by
## default): the map learns it and the words come back for the card. "" when there is nothing to tell today.
func _rumour(lv: Node, b: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _rumour_q137(lv, b)
	ValleyLife.QE("town_life._rumour", _qt)
	return _qr


func _rumour_q137(lv: Node, b: Dictionary) -> String:
	var vl := ValleyLife.of(lv)
	var ru: Object = vl.provider("rumours") if vl != null else null
	if ru == null or not ru.has_method(&"tell"):
		return ""
	var kind := String(TownCatalog.kind(String(b.get("kind", ""))).get("teller", "townsfolk"))
	var r: Variant = ru.call(&"tell", lv, {"kind": kind, "id": "town:" + String(b.get("bid", "")), "name": String(b.get("keeper", "")), "pos": b.get("pos", Vector3.ZERO)})
	return String((r as Dictionary).get("line", (r as Dictionary).get("text", ""))) if r is Dictionary else ""


func _toast(lv: Node, text: String) -> void:
	var _qt := ValleyLife.QB()
	_toast_q137(lv, text)
	ValleyLife.QE("town_life._toast", _qt)


func _toast_q137(lv: Node, text: String) -> void:
	var hud: Variant = lv.get(&"hud")
	if hud is Object and hud != null and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)


func _good_words(lv: Node, good: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _good_words_q137(lv, good)
	ValleyLife.QE("town_life._good_words", _qt)
	return _qr


func _good_words_q137(lv: Node, good: String) -> String:
	var s: Object = lv.get(&"session")
	var sf: Object = s.get(&"surfaces") if s != null else null
	return String(sf.call(&"display_name", StringName(good))) if sf != null and sf.has_method(&"display_name") else good


# ------------------------------------------------------------------ the one purse, the clock

## Moves `delta` copper into (or out of) the local slot's purse, keeping the purse's copies equal.
func pay(lv: Node, delta: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = pay_q137(lv, delta)
	ValleyLife.QE("town_life.pay", _qt)
	return _qr


func pay_q137(lv: Node, delta: int) -> int:
	var s: Object = lv.get(&"session")
	var slot := _slot(lv)
	var sf: Object = s.get(&"surfaces") if s != null else null
	if sf == null or not bool(sf.call(&"has_player", slot)) or delta == 0:
		return 0
	var before := int(sf.call(&"coin_of", slot))  # theme-lint: ok (existing one-purse API name)
	var after := int(sf.call(&"credit_coin", slot, delta))  # theme-lint: ok (existing one-purse API name)
	var mirror: Variant = s.get(&"purse")  # theme-lint: ok (existing one-purse API name)
	if mirror is Object and mirror != null:
		(mirror as Object).call(&"reconcile", slot)
	var dl: Object = s.get(&"deeds")
	if dl != null and dl.get(&"store") != null:
		dl.call(&"adopt_purse", slot)  # theme-lint: ok (existing one-purse API name)
	return after - before


func rank_of(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = rank_of_q137(lv)
	ValleyLife.QE("town_life.rank_of", _qt)
	return _qr


func rank_of_q137(lv: Node) -> int:
	var s: Object = lv.get(&"session")
	if not (s is ValleySession):
		return 0
	return int(ValleyRankVerbs.of(s).rep(_slot(lv)).get("rank_index", 0))


static func money_of(s: Object, slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = money_of_q137(s, slot)
	ValleyLife.QE("town_life.money_of", _qt)
	return _qr


static func money_of_q137(s: Object, slot: int) -> int:
	return WildEncounters.money_of(s, slot)


## Valley minutes since the start: the day from the Chronicle's tick (it moves on through a night's sleep; the AI
## clock's day does not always), the time of day from the valley's clock (what the sky and the people show).
static func now_min(lv: Node) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = now_min_q137(lv)
	ValleyLife.QE("town_life.now_min", _qt)
	return _qr


static func now_min_q137(lv: Node) -> float:
	var s: Object = lv.get(&"session") if lv != null else null
	var ch: Variant = s.get(&"chronicle") if s != null else null
	if ch is Object and ch != null and (ch as Object).has_method(&"get_tick"):
		var t := int((ch as Object).call(&"get_tick"))
		var h := hour_of(lv) * 60.0
		var day := floori(float(t) / 1440.0)
		var tm := float(posmod(t, 1440))
		if tm - h > 720.0:      # the sky has passed midnight before the tick: the next day
			day += 1
		elif h - tm > 720.0:    # the tick has passed midnight before the sky: still the day before
			day -= 1
		return float(day) * 1440.0 + h
	return WildEncounters.now_min(lv)


static func hour_of(lv: Node) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = hour_of_q137(lv)
	ValleyLife.QE("town_life.hour_of", _qt)
	return _qr


static func hour_of_q137(lv: Node) -> float:
	# The minute the player sees. The residents' clock follows it a frame later: a card drawn right after an act had passed
	# six hours still offered the work of a shop that had shut meanwhile.
	if lv.get(&"atmosphere_rig") is AtmosphereRig and is_instance_valid(lv.get(&"atmosphere_rig")):
		return float(posmod(ValleyOrientation.visible_minute(lv), 1440)) / 60.0
	return WildEncounters.hour_of(lv)


static func today(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = today_q137(lv)
	ValleyLife.QE("town_life.today", _qt)
	return _qr


static func today_q137(lv: Node) -> int:
	return int(floor(now_min(lv) / 1440.0))


static func _seed(s: Object) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _seed_q137(s)
	ValleyLife.QE("town_life._seed", _qt)
	return _qr


static func _seed_q137(s: Object) -> int:
	return int(s.get(&"world_seed")) if s != null else 1


static func _slot(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_q137(lv)
	ValleyLife.QE("town_life._slot", _qt)
	return _qr


static func _slot_q137(lv: Node) -> int:
	return int(lv.get(&"local_slot")) if lv != null else 0
