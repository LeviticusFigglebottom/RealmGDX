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
	var zzt := Time.get_ticks_usec()
	TownParts.register_all(self)


## A part's handler (arena, bank, own): an Object with `handle(tl, lv, biz, act, ctx) -> {ok, text, effects}`.
func add_handler(name: String, h: Object) -> void:
	var zzt := Time.get_ticks_usec()
	if h != null and name != "":
		if handlers.has(name):      # the later one would silently take the earlier one's rows off every card
			name_clashes.append(name)
		handlers[name] = h


# ------------------------------------------------------------------ the towns in the world

## [{town, businesses}] for the walked world: Belorgard's, then the region's settlements when it is on.
func towns(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var key := _towns_key_of(lv)
	zzt = LoadTrace.zz(zzt, "town_life.gd towns:54")
	if key == _towns_key and not _towns.is_empty():
		return _towns
	zzt = LoadTrace.zz(zzt, "town_life.gd towns:56")
	_towns = []
	zzt = LoadTrace.zz(zzt, "town_life.gd towns:57")
	_towns_key = key
	zzt = LoadTrace.zz(zzt, "town_life.gd towns:58")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_life.gd towns:59")
	var seed := _seed(s)
	zzt = LoadTrace.zz(zzt, "town_life.gd towns:60")
	var vt := valley_town(lv)
	zzt = LoadTrace.zz(zzt, "town_life.gd towns:61")
	if not vt.is_empty():
		_towns.append({"town": vt, "businesses": TownModel.plan_town(seed, vt)})
	zzt = LoadTrace.zz(zzt, "town_life.gd towns:63")
	_towns.append_array(_region_planned(seed, key.get_slice(":", 0) + ":" + key.get_slice(":", 1) + ":" + key.get_slice(":", 2), region_towns(lv)))
	zzt = LoadTrace.zz(zzt, "town_life.gd towns:64")
	return _towns


## The region's rows. The key turns with the place the player stands in, for the valley's row is told by its name; the forty towns of
## the region are the same towns whoever stands where, and to plan them all again held the picture up at every arrival. They are planned
## anew only when a record of theirs is another than it was (its wealth, its trades, a war), as the arrival found out before.
func _region_planned(seed: int, key: String, recs: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	if key == _region_key and recs == _region_recs:
		return _region_rows
	zzt = LoadTrace.zz(zzt, "town_life.gd _region_planned:73")
	_region_key = key
	zzt = LoadTrace.zz(zzt, "town_life.gd _region_planned:74")
	_region_recs = recs.map(func(t: Dictionary) -> Dictionary: return t.duplicate())
	zzt = LoadTrace.zz(zzt, "town_life.gd _region_planned:75")
	_region_rows = []
	zzt = LoadTrace.zz(zzt, "town_life.gd _region_planned:76")
	for t: Dictionary in recs:
		_region_rows.append({"town": t, "businesses": TownModel.plan_town(seed, t)})
	zzt = LoadTrace.zz(zzt, "town_life.gd _region_planned:78")
	TownIdentity.decorate(_region_rows)   # each generated town's headline, its lacks and the one thing only it has
	zzt = LoadTrace.zz(zzt, "town_life.gd _region_planned:79")
	region_plans += 1
	zzt = LoadTrace.zz(zzt, "town_life.gd _region_planned:80")
	return _region_rows


## What stands under an act's button: why it is shut now, else its own line and how long it takes.
static func _act_hint(a: Dictionary, why: String, no_bed_now: String) -> String:
	var zzt := Time.get_ticks_usec()
	if why == "bed":
		return no_bed_now
	zzt = LoadTrace.zz(zzt, "town_life.gd _act_hint:87")
	if why == "blessed":
		return TownBlessing.word("refused")
	zzt = LoadTrace.zz(zzt, "town_life.gd _act_hint:89")
	if why == "night":
		return TownModel.fill(TownCatalog.word("from_dusk"), {"from": "%02d:00" % int(a["from_hour"])})
	zzt = LoadTrace.zz(zzt, "town_life.gd _act_hint:91")
	if why == "watched":
		return String(TownModel.break_in().get("watched_hint", ""))
	zzt = LoadTrace.zz(zzt, "town_life.gd _act_hint:93")
	if why == "shut":
		return TownCatalog.word("hint_shut")
	zzt = LoadTrace.zz(zzt, "town_life.gd _act_hint:95")
	if why == "done_today":
		return TownCatalog.word("hint_done")
	zzt = LoadTrace.zz(zzt, "town_life.gd _act_hint:97")
	if why == "short":
		return TownModel.fill(TownCatalog.word("short"), {"price": int(a.get("cost", 0)), "money": String(TownCatalog.top().get("money_word", ""))})
	zzt = LoadTrace.zz(zzt, "town_life.gd _act_hint:99")
	return (String(a.get("hint", "")) + " " + TownModel.takes_words(a)).strip_edges()


## Forget the planned towns, so the next ask plans them again (a part founded a business).
func replan() -> void:
	var zzt := Time.get_ticks_usec()
	_towns = []
	zzt = LoadTrace.zz(zzt, "town_life.gd replan:105")
	_towns_key = ""
	zzt = LoadTrace.zz(zzt, "town_life.gd replan:106")
	_region_rows = []
	zzt = LoadTrace.zz(zzt, "town_life.gd replan:107")
	_region_recs = []
	zzt = LoadTrace.zz(zzt, "town_life.gd replan:108")
	_region_key = ""


func _towns_key_of(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	var d := SettlementServices.design_of(lv)
	zzt = LoadTrace.zz(zzt, "town_life.gd _towns_key_of:113")
	var cr: Object = SettlementTalk.crowd_of(lv) if d != null else null
	zzt = LoadTrace.zz(zzt, "town_life.gd _towns_key_of:114")
	return "%d:%d:%d:%d" % [_seed(lv.get(&"session")), d.get_instance_id() if d != null else 0, cr.get_instance_id() if cr != null else 0, AwayTown.sid_of(lv)]


## Belorgard as a town record: its tier and wealth from town_life.json, its places at the live landmarks.
func valley_town(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var top := TownCatalog.top()
	zzt = LoadTrace.zz(zzt, "town_life.gd valley_town:120")
	var vd: Dictionary = top.get("valley", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_life.gd valley_town:121")
	var w: Object = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "town_life.gd valley_town:122")
	if w == null or not w.has_method(&"get_landmarks"):
		return {}
	zzt = LoadTrace.zz(zzt, "town_life.gd valley_town:124")
	var lm: Dictionary = w.call(&"get_landmarks") as Dictionary
	zzt = LoadTrace.zz(zzt, "town_life.gd valley_town:125")
	var places: Array = []
	zzt = LoadTrace.zz(zzt, "town_life.gd valley_town:126")
	for p_v: Variant in (vd.get("places", []) as Array):
		var p: Dictionary = p_v
		var at: Variant = lm.get(String(p.get("door", "")), lm.get(String(p.get("landmark", "")), null))
		if not (at is Vector3):
			continue
		var off: Array = p.get("off", [0.0, 0.0]) as Array
		var pos := (at as Vector3) + Vector3(float(off[0]), 0.0, float(off[1]))
		places.append({"kind": String(p["kind"]), "pos": pos, "building_id": "valley:" + String(p.get("landmark", ""))})
	zzt = LoadTrace.zz(zzt, "town_life.gd valley_town:134")
	var s: Object = lv.get(&"session")
	# In the open country the walked place is another town and this one stays home by its own name (`settlement_name()` is where he stands).
	zzt = LoadTrace.zz(zzt, "town_life.gd valley_town:136")
	var name := String(s.call(&"settlement_name", AwayTown.sid_of(lv) if AwayTown.is_away(lv) else AwayTown.home_of(lv))) if s != null and s.has_method(&"settlement_name") else ""
	# Cloud Y: down the road (region off) the same doors are another town's, with its own keepers, shelves and friends.
	zzt = LoadTrace.zz(zzt, "town_life.gd valley_town:138")
	var away := AwayTown.sid_of(lv) & 0xFFFFFF if AwayTown.is_away(lv) else 0
	zzt = LoadTrace.zz(zzt, "town_life.gd valley_town:139")
	return {"sid": VALLEY_SID if away == 0 else "%s_%d" % [VALLEY_SID, away], "entity": 1 + away, "name": name, "tier": String(vd.get("tier", "village")), "wealth": int(vd.get("wealth", 1)),
		"culture": "", "family": "", "trades": [], "facts": {}, "buildings": [], "places": places}


## The region's settlements as town records (region on only): each settlement record's buildings by type, its facts
## (water, temple, walls, war...) from the record and the Chronicle's row (TownSizes.from_record), so a kind's needs
## are the world's reasons.
func region_towns(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var d := SettlementServices.design_of(lv)
	zzt = LoadTrace.zz(zzt, "town_life.gd region_towns:148")
	if d == null:
		return []
	zzt = LoadTrace.zz(zzt, "town_life.gd region_towns:150")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_life.gd region_towns:151")
	var recs: Variant = d.get(&"settlement_recs")
	zzt = LoadTrace.zz(zzt, "town_life.gd region_towns:152")
	if not (recs is Array):
		return out
	zzt = LoadTrace.zz(zzt, "town_life.gd region_towns:154")
	var chron_rows: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_life.gd region_towns:155")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_life.gd region_towns:156")
	var ch: Variant = s.get(&"chronicle") if s != null else null
	zzt = LoadTrace.zz(zzt, "town_life.gd region_towns:157")
	var plan: Variant = d.get(&"plan")
	zzt = LoadTrace.zz(zzt, "town_life.gd region_towns:158")
	if ch is Object and ch != null and plan is Dictionary:
		chron_rows = SettlementPlanner.facts_from(ch as Object, plan as Dictionary)
	zzt = LoadTrace.zz(zzt, "town_life.gd region_towns:160")
	var crowd: Object = SettlementTalk.crowd_of(lv) if lv.is_inside_tree() else null
	zzt = LoadTrace.zz(zzt, "town_life.gd region_towns:161")
	var casts: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_life.gd region_towns:162")
	if crowd != null:
		for tw: Variant in (crowd.get(&"towns") as Array):
			if tw is Object and (tw as Object).get(&"rec") is Dictionary:
				casts[String(((tw as Object).get(&"rec") as Dictionary).get("id", ""))] = (tw as Object).get(&"cast")
	zzt = LoadTrace.zz(zzt, "town_life.gd region_towns:166")
	var seed_val := int(d.get(&"seed_val"))
	zzt = LoadTrace.zz(zzt, "town_life.gd region_towns:167")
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
	zzt = LoadTrace.zz(zzt, "town_life.gd region_towns:180")
	return out


## Every business in the world: [biz].
func businesses(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_life.gd businesses:186")
	for t: Dictionary in towns(lv):
		out.append_array(t["businesses"] as Array)
	zzt = LoadTrace.zz(zzt, "town_life.gd businesses:188")
	var vis: Object = handlers.get("visitors", null)
	zzt = LoadTrace.zz(zzt, "town_life.gd businesses:189")
	if vis != null:                          # market day: the traders from away, on the cross
		out.append_array(vis.call(&"today", self, lv) as Array)
	zzt = LoadTrace.zz(zzt, "town_life.gd businesses:191")
	return out


func business(lv: Node, bid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for b: Dictionary in businesses(lv):
		if String(b["bid"]) == bid:
			return b
	zzt = LoadTrace.zz(zzt, "town_life.gd business:198")
	return {}


func town_of(lv: Node, sid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for t: Dictionary in towns(lv):
		if String((t["town"] as Dictionary)["sid"]) == sid:
			return t["town"]
	zzt = LoadTrace.zz(zzt, "town_life.gd town_of:205")
	return {}


# ------------------------------------------------------------------ the world's state at a business

## The crises at a town now: Belorgard's from the town's reasons (ValleyDeeds' TownPressure) and the fever; a
## region town's from the Chronicle's settlement row when the journey has one.
func crises_at(lv: Node, sid: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_life.gd crises_at:214")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_life.gd crises_at:215")
	if s == null:
		return out
	zzt = LoadTrace.zz(zzt, "town_life.gd crises_at:217")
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
	zzt = LoadTrace.zz(zzt, "town_life.gd crises_at:235")
	return out


## A region town's crises now: the Chronicle's own row for it, read again each hour of the Chronicle (a siege that
## begins while the player is out in the country is there when he arrives); what its record said when the towns were
## planned only where the Chronicle has no such settlement.
func _region_crises(lv: Node, sid: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var town := town_of(lv, sid)
	zzt = LoadTrace.zz(zzt, "town_life.gd _region_crises:243")
	var ch: Variant = (lv.get(&"session") as Object).get(&"chronicle")
	zzt = LoadTrace.zz(zzt, "town_life.gd _region_crises:244")
	var id := int(town.get("settlement_id", 0))
	zzt = LoadTrace.zz(zzt, "town_life.gd _region_crises:245")
	if id == 0 or not (ch is Object) or ch == null or not (ch as Object).has_method(&"get_tick"):
		return town.get("crises", []) as Array
	zzt = LoadTrace.zz(zzt, "town_life.gd _region_crises:247")
	var key := "%d:%d" % [(ch as Object).get_instance_id(), int((ch as Object).call(&"get_tick")) / 60]
	zzt = LoadTrace.zz(zzt, "town_life.gd _region_crises:248")
	if key != _crises_key:
		_crises_key = key
		_crises.clear()
	zzt = LoadTrace.zz(zzt, "town_life.gd _region_crises:251")
	if not _crises.has(sid):
		var live: Variant = TownSizes.live_crises(ch as Object, id)
		_crises[sid] = live if live is Array else town.get("crises", [])
	zzt = LoadTrace.zz(zzt, "town_life.gd _region_crises:254")
	return _crises[sid] as Array


## The slot's state at `biz`, brought up to today (restocked toward the mean since the last visit).
func state_of(lv: Node, biz: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_life.gd state_of:260")
	var log := TownLifeLog.of(s)
	zzt = LoadTrace.zz(zzt, "town_life.gd state_of:261")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "town_life.gd state_of:262")
	var day := today(lv)
	zzt = LoadTrace.zz(zzt, "town_life.gd state_of:263")
	var crises := crises_at(lv, String(biz["sid"]))
	zzt = LoadTrace.zz(zzt, "town_life.gd state_of:264")
	var st := log.biz(slot, String(biz["bid"]))
	zzt = LoadTrace.zz(zzt, "town_life.gd state_of:265")
	if st.is_empty():
		st = TownModel.fresh_state(_seed(s), biz, day, crises)
	else:
		TownModel.restock(_seed(s), biz, st, day, crises)
	zzt = LoadTrace.zz(zzt, "town_life.gd state_of:269")
	log.set_biz(slot, String(biz["bid"]), st)
	zzt = LoadTrace.zz(zzt, "town_life.gd state_of:270")
	return st


func is_open_now(lv: Node, biz: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return TownModel.is_open(biz, hour_of(lv), crises_at(lv, String(biz["sid"])), rhythm_at(lv, String(biz["sid"])))


## The town's rhythm today (market day, feast, curfew: TownRhythm when the part is in), {} without it.
func rhythm_at(lv: Node, sid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var h: Object = handlers.get("rhythm", null)
	zzt = LoadTrace.zz(zzt, "town_life.gd rhythm_at:280")
	if h != null and h.has_method(&"rhythm_at"):
		return h.call(&"rhythm_at", self, lv, sid) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_life.gd rhythm_at:282")
	return {}


## How this business's keeper meets a man his town's watch holds a warrant for (ValleyLawTowns.shop_manner).
func manner_of(lv: Node, b: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var ll := ValleyLawLife.of(lv) if lv is LivingValley else null
	zzt = LoadTrace.zz(zzt, "town_life.gd manner_of:288")
	return String(ll.towns_of(lv).shop_manner(b)["manner"]) if ll != null else ""


func banned(st: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return int(st.get("friend", 0)) < int((TownCatalog.top().get("friend", {}) as Dictionary).get("banned_below", -40))


# ------------------------------------------------------------------ ValleyLife provider

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_life.gd interact_candidates:299")
	var reach := float(TownCatalog.top().get("reach_m", 3.2))
	zzt = LoadTrace.zz(zzt, "town_life.gd interact_candidates:300")
	for b: Dictionary in businesses(lv):
		var bp: Vector3 = b["pos"]
		if Vector2(bp.x - pos.x, bp.z - pos.z).length() <= reach:
			# A business's door answers before a settlement's own bed or stall at the same door (one card per door).
			# At the player's height, as the valley's other doors (_flat_at): a planner's door height is its lot's, not
			# the ground the player stands on.
			out.append({"id": ID_PREFIX + String(b["bid"]), "pos": Vector3(bp.x, pos.y, bp.z), "reach": reach, "fixed": true, "bias_deg": float(TownCatalog.top().get("door_bias_deg", 15.0))})
	zzt = LoadTrace.zz(zzt, "town_life.gd interact_candidates:307")
	for hn: String in handlers.keys():       # a part's own things to walk up to (the hustings of an election day)
		if (handlers[hn] as Object).has_method(&"part_candidates"):
			for m: Dictionary in (handlers[hn] as Object).call(&"part_candidates", self, lv, pos) as Array:
				out.append({"id": "%s%s:%s" % [ID_PREFIX, hn, m["id"]], "pos": Vector3(m["pos"].x, pos.y, m["pos"].z), "reach": float(m["reach"]), "fixed": true,
					"bias_deg": float(m.get("bias_deg", TownCatalog.top().get("door_bias_deg", 15.0)))})
	zzt = LoadTrace.zz(zzt, "town_life.gd interact_candidates:312")
	return out


## [handler, its own id] of a target that is a part's, [] else.
func _part_of_target(t: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var p := String(t.get("id", "")).trim_prefix(ID_PREFIX).split(":", true, 1)
	zzt = LoadTrace.zz(zzt, "town_life.gd _part_of_target:318")
	var h: Object = handlers.get(p[0], null)
	zzt = LoadTrace.zz(zzt, "town_life.gd _part_of_target:319")
	return [h, p[1]] if p.size() == 2 and h != null and h.has_method(&"part_open") else []


## Opens a part's own page on the card, not a business's: `who` stands for the business (bid, sid) while it is open.
func open_part_page(lv: Node, who: Dictionary, page: String, spec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_lv = lv
	zzt = LoadTrace.zz(zzt, "town_life.gd open_part_page:325")
	_talk = who
	zzt = LoadTrace.zz(zzt, "town_life.gd open_part_page:326")
	return show_page(lv, page, spec)


## Each part's handler that lives on the frame (bells, a bank's due loans, a business's takings) has `tick(tl, lv, dt)`.
func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_bind_lands(lv)
	zzt = LoadTrace.zz(zzt, "town_life.gd on_valley_tick:332")
	for hn: String in handlers.keys():
		var h: Object = handlers[hn]
		if h.has_method(&"tick"):
			h.call(&"tick", self, lv, dt)


## The session knows each country place by its land, for the prices told of it from afar (LandWorth), as soon as the country lies.
func _bind_lands(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_life.gd _bind_lands:341")
	var d := SettlementServices.design_of(lv)
	zzt = LoadTrace.zz(zzt, "town_life.gd _bind_lands:342")
	var key := "%d:%d:%d" % [s.get_instance_id(), (s.get(&"valley_map") as Object).get_instance_id() if s.get(&"valley_map") is Object else 0, d.get_instance_id() if d != null else 0] if s != null else ""
	zzt = LoadTrace.zz(zzt, "town_life.gd _bind_lands:343")
	if s != null and key != _lands_key:
		_lands_key = key
		LandWorth.bind(s, d)


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var pt := _part_of_target(t)
	zzt = LoadTrace.zz(zzt, "town_life.gd interact_prompt:350")
	if not pt.is_empty():
		return String((pt[0] as Object).call(&"part_prompt", self, lv, pt[1]))
	zzt = LoadTrace.zz(zzt, "town_life.gd interact_prompt:352")
	var b := _biz_of_target(lv, t)
	zzt = LoadTrace.zz(zzt, "town_life.gd interact_prompt:353")
	if b.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "town_life.gd interact_prompt:355")
	var v := vars_of(lv, b)
	zzt = LoadTrace.zz(zzt, "town_life.gd interact_prompt:356")
	return TownModel.fill(TownCatalog.word("prompt_open" if is_open_now(lv, b) else "prompt_closed"), v)


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var pt := _part_of_target(t)
	zzt = LoadTrace.zz(zzt, "town_life.gd use_interact_target:361")
	if not pt.is_empty():
		(pt[0] as Object).call(&"part_open", self, lv, pt[1])
		return true
	zzt = LoadTrace.zz(zzt, "town_life.gd use_interact_target:364")
	var b := _biz_of_target(lv, t)
	zzt = LoadTrace.zz(zzt, "town_life.gd use_interact_target:365")
	if b.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "town_life.gd use_interact_target:367")
	open_card(lv, b)
	zzt = LoadTrace.zz(zzt, "town_life.gd use_interact_target:368")
	return true


func _biz_of_target(lv: Node, t: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var id := String(t.get("id", ""))
	zzt = LoadTrace.zz(zzt, "town_life.gd _biz_of_target:373")
	if not id.begins_with(ID_PREFIX):
		return {}
	zzt = LoadTrace.zz(zzt, "town_life.gd _biz_of_target:375")
	return business(lv, id.substr(ID_PREFIX.length()))


## The words a card or prompt fills in for `b`.
func vars_of(lv: Node, b: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var k := TownCatalog.kind(String(b["kind"]))
	zzt = LoadTrace.zz(zzt, "town_life.gd vars_of:381")
	var kw: Dictionary = k.get("words", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_life.gd vars_of:382")
	var h := TownModel.hours_of(b, crises_at(lv, String(b["sid"])), rhythm_at(lv, String(b["sid"])))
	zzt = LoadTrace.zz(zzt, "town_life.gd vars_of:383")
	return {"name": String(b["name"]), "keeper": String(b["keeper"]), "noun": String(kw.get("noun", "")), "verb": String(kw.get("verb", "")),
		"open": _clock_words(int(h.get("open", 0))), "close": _clock_words(int(h.get("close", 24))), "town": String(b.get("town", "")),
		"money": String(TownCatalog.top().get("money_word", ""))}


static func _clock_words(h: int) -> String:
	var zzt := Time.get_ticks_usec()
	return "%02d:00" % posmod(h, 24)


# ------------------------------------------------------------------ the card

func open_card(lv: Node, b: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_lv = lv
	zzt = LoadTrace.zz(zzt, "town_life.gd open_card:396")
	_talk = b
	zzt = LoadTrace.zz(zzt, "town_life.gd open_card:397")
	_page = "main"
	zzt = LoadTrace.zz(zzt, "town_life.gd open_card:398")
	var news := ""
	zzt = LoadTrace.zz(zzt, "town_life.gd open_card:399")
	for hn: String in handlers.keys():        # what a part has to tell him on his next visit to this town, once
		if (handlers[hn] as Object).has_method(&"news_at"):
			news = String((handlers[hn] as Object).call(&"news_at", lv, String(b["sid"])))
	zzt = LoadTrace.zz(zzt, "town_life.gd open_card:402")
	return _present_main(lv, news)


func card_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _card != null and is_instance_valid(_card) and _card.is_open()


## The card goes down as by "leave" (a part opens a card of its own).
func put_down() -> void:
	var zzt := Time.get_ticks_usec()
	_talk = {}
	zzt = LoadTrace.zz(zzt, "town_life.gd put_down:412")
	if card_open():
		_card.dismiss()


## Whether an act's own effects put a harmful deed on the law's record.
static func _breaks_law(a: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	for part: String in ["effects", "win", "lose"]:
		for ef: Variant in (a.get(part, []) as Array if a.get(part) is Array else []):
			if ef is Dictionary and DeedJudge.is_harmful(StringName(str((ef as Dictionary).get("law", "")))):
				return true
	zzt = LoadTrace.zz(zzt, "town_life.gd _breaks_law:422")
	return false


## The business's main page again, with `extra` words above the greeting (parts redraw with this after a choice).
func present_main(lv: Node, extra: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _present_main(lv, extra)


func _present_main(lv: Node, extra: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var b := _talk
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:432")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:433")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:434")
	var st := state_of(lv, b)
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:435")
	var v := vars_of(lv, b)
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:436")
	var open := is_open_now(lv, b)
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:437")
	var crises := crises_at(lv, String(b["sid"]))
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:438")
	var body := ""
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:439")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:440")
	if banned(st):
		body = TownModel.fill(TownCatalog.word("banned_body"), v)
	elif not open:
		body = TownModel.fill(TownCatalog.word("closed_body"), v)
	else:
		body = TownModel.greeting(b, crises, today(lv))
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:446")
	for hb: String in handlers.keys():
		if (handlers[hb] as Object).has_method(&"extra_body"):
			var line := String((handlers[hb] as Object).call(&"extra_body", self, lv, b, st))
			if line != "":
				body = line + ("\n\n" + body if body != "" else "")
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:451")
	if extra != "":
		body = extra + ("\n\n" + body if body != "" else "")
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:453")
	var money := money_of(s, slot)
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:454")
	var refuses := manner_of(lv, b) == "refuse"           # cloud X roles: he serves nobody the watch is asking for (his line: TownDuties)
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:455")
	if open and not banned(st) and not refuses:
		if not TownModel.rows_of(b, crises).is_empty():
			choices.append({"id": "buy", "text": TownCatalog.word("buy"), "enabled": true, "hint": TownCatalog.word("buy_hint")})
		if not (TownCatalog.kind(String(b["kind"])).get("buys", []) as Array).is_empty():
			choices.append({"id": "sell", "text": TownCatalog.word("sell"), "enabled": true, "hint": TownCatalog.word("sell_hint")})
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:460")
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
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:471")
	if int(st.get("debt", 0)) > 0 and not banned(st):
		var dv := v.duplicate()
		dv["debt"] = int(st["debt"])
		choices.append({"id": "settle", "text": TownModel.fill(TownCatalog.word("settle"), dv), "enabled": money >= int(st["debt"]),
			"hint": TownModel.fill(TownCatalog.word("settle_hint"), dv)})
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:476")
	for hn: String in handlers.keys():
		var h: Object = handlers[hn]
		if h.has_method(&"extra_choices"):
			choices.append_array(h.call(&"extra_choices", self, lv, b, st) as Array)
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:480")
	choices.append({"id": "leave", "text": TownCatalog.word("leave"), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:481")
	var state_w := TownCatalog.word("state_banned" if banned(st) else ("state_open" if open else "state_closed"))
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:482")
	var hv := v.duplicate()
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:483")
	hv["state"] = state_w
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:484")
	var h := TownModel.hours_of(b, crises, rhythm_at(lv, String(b["sid"])))
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:485")
	var hours_w := TownCatalog.word("always_open") if int(h.get("open", 0)) == int(h.get("close", 24)) or (int(h.get("open", 0)) <= 0 and int(h.get("close", 24)) >= 24) \
		else TownModel.fill(TownCatalog.word("hours_fmt"), v)
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:487")
	var facts: Array = [
		{"k": TownCatalog.word("fact_keeper"), "v": String(b["keeper"])},
		{"k": TownCatalog.word("fact_hours"), "v": hours_w},
		{"k": TownCatalog.word("fact_friend"), "v": TownModel.friend_words(int(st.get("friend", 0)))},
		{"k": TownCatalog.word("fact_purse"), "v": "%d %s" % [money, String(TownCatalog.top().get("money_word", ""))]},  # theme-lint: ok (a key into the theme's words)
	]
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:493")
	var blessing := TownBlessing.line_now(lv)
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:494")
	if blessing != "":
		facts.append({"k": TownBlessing.word("fact"), "v": blessing})
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:496")
	_page = "main"
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_main:497")
	return _show(lv, {"title": TownModel.fill(TownCatalog.word("title"), v), "subtitle": TownModel.fill(TownCatalog.word("subtitle"), hv), "body": body,
		"facts": facts, "choices": choices, "show_hints": true})


func _present_buy(lv: Node, extra: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var b := _talk
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_buy:503")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_buy:504")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_buy:505")
	var st := state_of(lv, b)
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_buy:506")
	var crises := crises_at(lv, String(b["sid"]))
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_buy:507")
	var buffs := TownLifeLog.of(s).buffs_at(slot, now_min(lv))
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_buy:508")
	var money := money_of(s, slot)
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_buy:509")
	var bed := no_bed(lv)
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_buy:510")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_buy:511")
	for r: Dictionary in TownModel.rows_of(b, crises):
		var left := int((st["stock"] as Dictionary).get(String(r["id"]), 0))
		var price := row_price(lv, b, r, crises, int(st.get("friend", 0)), buffs)
		var v := {"item": String(r["words"]), "price": price, "money": String(TownCatalog.top().get("money_word", "")), "left": left}
		var shut := bed if TownModel.sleeps(r.get("use", {})) else ""
		choices.append({"id": "buy:" + String(r["id"]), "text": TownModel.fill(TownCatalog.word("buy_row"), v), "enabled": left > 0 and money >= price and shut == "",
			"hint": shut if shut != "" else TownModel.fill(TownCatalog.word("buy_row_hint"), v)})
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_buy:518")
	choices.append({"id": "back", "text": TownCatalog.word("back"), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_buy:519")
	_page = "buy"
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_buy:520")
	var v2 := vars_of(lv, b)
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_buy:521")
	return _show(lv, {"title": TownModel.fill(TownCatalog.word("title"), v2), "subtitle": String(b["keeper"]), "body": extra,
		"facts": [{"k": TownCatalog.word("fact_purse"), "v": "%d %s" % [money, String(TownCatalog.top().get("money_word", ""))]}],  # theme-lint: ok (a key into the theme's words)
		"choices": choices, "show_hints": true})


func _present_sell(lv: Node, extra: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var b := _talk
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_sell:528")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_sell:529")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_sell:530")
	var st := state_of(lv, b)
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_sell:531")
	var sf: Object = s.get(&"surfaces") if s != null else null
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_sell:532")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_sell:533")
	for g_v: Variant in (TownCatalog.kind(String(b["kind"])).get("buys", []) as Array):
		var g := String(g_v)
		var have := int(sf.call(&"goods_of", slot, StringName(g))) if sf != null else 0
		if have <= 0:
			continue
		var price := sell_price(lv, b, g)
		var v := {"item": _good_words(lv, g), "price": price, "money": String(TownCatalog.top().get("money_word", "")), "have": have}
		choices.append({"id": "sell:" + g, "text": TownModel.fill(TownCatalog.word("sell_row"), v), "enabled": int(st.get("till", 0)) >= price,
			"hint": TownModel.fill(TownCatalog.word("sell_row_hint"), v)})
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_sell:542")
	var body := extra
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_sell:543")
	if choices.is_empty():
		body = (extra + "\n\n" if extra != "" else "") + TownModel.fill(TownCatalog.word("nothing_to_sell"), vars_of(lv, b))
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_sell:545")
	choices.append({"id": "back", "text": TownCatalog.word("back"), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_sell:546")
	_page = "sell"
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_sell:547")
	var v2 := vars_of(lv, b)
	zzt = LoadTrace.zz(zzt, "town_life.gd _present_sell:548")
	return _show(lv, {"title": TownModel.fill(TownCatalog.word("title"), v2), "subtitle": String(b["keeper"]), "body": body,
		"facts": [{"k": TownCatalog.word("fact_till"), "v": "%d %s" % [int(st.get("till", 0)), String(TownCatalog.top().get("money_word", ""))]}],
		"choices": choices, "show_hints": true})


func _show(lv: Node, spec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "town_life.gd _show:555")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "TownLifeCard"
		lv.add_child(_card)
		_card.choice_selected.connect(func(id: String) -> void: choose(_lv, id))
	zzt = LoadTrace.zz(zzt, "town_life.gd _show:560")
	_card.bind(lv.get(&"hud_orchestrator"), slot)
	zzt = LoadTrace.zz(zzt, "town_life.gd _show:561")
	spec["realm_material"] = "manuscript"
	zzt = LoadTrace.zz(zzt, "town_life.gd _show:562")
	last_card = spec
	zzt = LoadTrace.zz(zzt, "town_life.gd _show:563")
	return _card.present(spec)


## The player's answer on the card. Returns the outcome {ok, choice, text, ...}.
func choose(lv: Node, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if lv == null or _talk.is_empty():
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "town_life.gd choose:570")
	var out: Dictionary = {"ok": true, "choice": id, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_life.gd choose:571")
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
	zzt = LoadTrace.zz(zzt, "town_life.gd choose:598")
	out["choice"] = id
	zzt = LoadTrace.zz(zzt, "town_life.gd choose:599")
	last_outcome = out
	zzt = LoadTrace.zz(zzt, "town_life.gd choose:600")
	return out


func _handler_for_choice(id: String) -> Object:
	var zzt := Time.get_ticks_usec()
	var i := id.find(":")
	zzt = LoadTrace.zz(zzt, "town_life.gd _handler_for_choice:605")
	return handlers.get(id.substr(0, i), null) if i > 0 else null


## Shows a part's own page (a handler's rows), keeping the card's frame.
func show_page(lv: Node, page: String, spec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_page = page
	zzt = LoadTrace.zz(zzt, "town_life.gd show_page:611")
	return _show(lv, spec)


# ------------------------------------------------------------------ buying, selling, doing

## What a stock row costs now: its own price, and for a row that is one of the market's goods never less than the town's
## stalls ask for as much of it (a shop would sell there itself).
func row_price(lv: Node, b: Dictionary, r: Dictionary, crises: Array, friend: int, buffs: Array) -> int:
	var zzt := Time.get_ticks_usec()
	var price := TownModel.price_of(b, r, crises, friend, buffs, extra_price_bp(lv, b))
	zzt = LoadTrace.zz(zzt, "town_life.gd row_price:620")
	var g: Variant = (r.get("use", {}) as Dictionary).get("good") if r.get("use") is Dictionary else null
	zzt = LoadTrace.zz(zzt, "town_life.gd row_price:621")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_life.gd row_price:622")
	var sf: Object = s.get(&"surfaces") if s != null else null
	zzt = LoadTrace.zz(zzt, "town_life.gd row_price:623")
	if g is Array and (g as Array).size() == 2 and sf != null and sf.has_method(&"buy_price"):
		price = maxi(price, int((g as Array)[1]) * int(sf.call(&"buy_price", StringName(String((g as Array)[0])), market_of(lv, b))))
	zzt = LoadTrace.zz(zzt, "town_life.gd row_price:625")
	if manner_of(lv, b) == "dear":           # what the risk of serving him costs (SP S26)
		price = ceili(float(price) * float((ValleyRegard.data().get("keepers", {}) as Dictionary).get("dear_bp", 15000)) / 10000.0)
	zzt = LoadTrace.zz(zzt, "town_life.gd row_price:627")
	return price


func buy(lv: Node, b: Dictionary, row_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_life.gd buy:632")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "town_life.gd buy:633")
	var st := state_of(lv, b)
	zzt = LoadTrace.zz(zzt, "town_life.gd buy:634")
	var crises := crises_at(lv, String(b["sid"]))
	zzt = LoadTrace.zz(zzt, "town_life.gd buy:635")
	var r := TownModel.row_of(b, row_id, crises)
	zzt = LoadTrace.zz(zzt, "town_life.gd buy:636")
	var mw := String(TownCatalog.top().get("money_word", ""))
	zzt = LoadTrace.zz(zzt, "town_life.gd buy:637")
	if r.is_empty() or not is_open_now(lv, b) or banned(st):
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_life.gd buy:639")
	var left := int((st["stock"] as Dictionary).get(row_id, 0))
	zzt = LoadTrace.zz(zzt, "town_life.gd buy:640")
	if left <= 0:
		return {"ok": false, "text": TownCatalog.word("sold_out")}
	zzt = LoadTrace.zz(zzt, "town_life.gd buy:642")
	var price := row_price(lv, b, r, crises, int(st.get("friend", 0)), TownLifeLog.of(s).buffs_at(slot, now_min(lv)))
	zzt = LoadTrace.zz(zzt, "town_life.gd buy:643")
	if money_of(s, slot) < price:
		return {"ok": false, "text": TownModel.fill(TownCatalog.word("short"), {"price": price, "money": mw})}
	zzt = LoadTrace.zz(zzt, "town_life.gd buy:645")
	if TownModel.sleeps(r.get("use", {})) and no_bed(lv) != "":      # asked before the money is taken
		return {"ok": false, "text": no_bed(lv)}
	zzt = LoadTrace.zz(zzt, "town_life.gd buy:647")
	pay(lv, -price)
	zzt = LoadTrace.zz(zzt, "town_life.gd buy:648")
	(st["stock"] as Dictionary)[row_id] = left - 1
	zzt = LoadTrace.zz(zzt, "town_life.gd buy:649")
	st["till"] = int(st.get("till", 0)) + price
	zzt = LoadTrace.zz(zzt, "town_life.gd buy:650")
	var fr := TownCatalog.top().get("friend", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_life.gd buy:651")
	_friend(st, int(fr.get("per_buy", 1)))
	zzt = LoadTrace.zz(zzt, "town_life.gd buy:652")
	var applied := apply_effects(lv, b, st, _use_effects(r.get("use", {})))
	zzt = LoadTrace.zz(zzt, "town_life.gd buy:653")
	TownLifeLog.of(s).set_biz(slot, String(b["bid"]), st)
	zzt = LoadTrace.zz(zzt, "town_life.gd buy:654")
	_minded(lv, b, "slept" if TownModel.sleeps(r.get("use", {})) else "bought", TownMemory.thing(String(r["words"])))
	zzt = LoadTrace.zz(zzt, "town_life.gd buy:655")
	var text := TownModel.fill(TownCatalog.word("bought"), {"item": String(r["words"]), "price": price, "money": mw})
	zzt = LoadTrace.zz(zzt, "town_life.gd buy:656")
	return {"ok": true, "text": text, "price": price, "row": row_id, "applied": applied}


## Cloud X: the keeper of `b` keeps him in mind for it (TownMemory), in the country's towns.
func _minded(lv: Node, b: Dictionary, kind: String, what := "") -> void:
	var zzt := Time.get_ticks_usec()
	TownMemory.note(lv.get(&"session"), _slot(lv), int(town_of(lv, String(b["sid"])).get("settlement_id", 0)), String(b.get("keeper", "")), kind, what)


## What the parts add to a business's prices now, in basis points (a town's matter that came out well or badly).
func extra_price_bp(lv: Node, b: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var bp := 0
	zzt = LoadTrace.zz(zzt, "town_life.gd extra_price_bp:667")
	for hn: String in handlers.keys():
		var h: Object = handlers[hn]
		if h.has_method(&"price_bp"):
			bp += int(h.call(&"price_bp", self, lv, b))
	zzt = LoadTrace.zz(zzt, "town_life.gd extra_price_bp:671")
	return bp


## A stock row's `use` (an object of effect keys) as an effect list.
static func _use_effects(use_v: Variant) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_life.gd _use_effects:677")
	if use_v is Dictionary:
		for k: String in (use_v as Dictionary).keys():
			out.append({k: (use_v as Dictionary)[k]})
	zzt = LoadTrace.zz(zzt, "town_life.gd _use_effects:680")
	return out


## The stalls whose prices this business goes by: its own country town's (lane N by role), "" for the board of the town the
## walked valley stands for.
func market_of(lv: Node, b: Dictionary) -> StringName:
	var zzt := Time.get_ticks_usec()
	var s := lv.get(&"session") as ValleySession
	zzt = LoadTrace.zz(zzt, "town_life.gd market_of:687")
	var rec := ValleyTownHouse.record(lv, int(town_of(lv, String(b["sid"])).get("settlement_id", 0))) if s != null and s.surfaces != null else {}
	zzt = LoadTrace.zz(zzt, "town_life.gd market_of:688")
	return SettlementServices.open_market(s.surfaces, rec, s.chronicle, s) if not rec.is_empty() else &""


func sell_price(lv: Node, b: Dictionary, good: String) -> int:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_life.gd sell_price:693")
	var sf: Object = s.get(&"surfaces") if s != null else null
	zzt = LoadTrace.zz(zzt, "town_life.gd sell_price:694")
	var base := int(sf.call(&"sell_price", StringName(good), market_of(lv, b))) if sf != null and sf.has_method(&"sell_price") else 5
	zzt = LoadTrace.zz(zzt, "town_life.gd sell_price:695")
	var bp := int((TownCatalog.kind(String(b["kind"])).get("buy_bp", 9000)))
	zzt = LoadTrace.zz(zzt, "town_life.gd sell_price:696")
	return maxi(1, (base * bp) / TownModel.BP)


func sell(lv: Node, b: Dictionary, good: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_life.gd sell:701")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "town_life.gd sell:702")
	var st := state_of(lv, b)
	zzt = LoadTrace.zz(zzt, "town_life.gd sell:703")
	var sf: Object = s.get(&"surfaces") if s != null else null
	zzt = LoadTrace.zz(zzt, "town_life.gd sell:704")
	if sf == null or not (good in (TownCatalog.kind(String(b["kind"])).get("buys", []) as Array)) or not is_open_now(lv, b) or banned(st):
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_life.gd sell:706")
	if int(sf.call(&"goods_of", slot, StringName(good))) <= 0:
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_life.gd sell:708")
	var price := sell_price(lv, b, good)
	zzt = LoadTrace.zz(zzt, "town_life.gd sell:709")
	if int(st.get("till", 0)) < price:
		return {"ok": false, "text": TownModel.fill(TownCatalog.word("till_short"), vars_of(lv, b))}
	zzt = LoadTrace.zz(zzt, "town_life.gd sell:711")
	sf.call(&"credit_goods", slot, StringName(good), -1)
	zzt = LoadTrace.zz(zzt, "town_life.gd sell:712")
	sf.emit_signal(&"sold_aside", slot, StringName(good), 1, market_of(lv, b))     # the town has one more of it: the next fetches less, here and at the stalls
	zzt = LoadTrace.zz(zzt, "town_life.gd sell:713")
	pay(lv, price)
	zzt = LoadTrace.zz(zzt, "town_life.gd sell:714")
	st["till"] = int(st.get("till", 0)) - price
	zzt = LoadTrace.zz(zzt, "town_life.gd sell:715")
	TownLifeLog.of(s).set_biz(slot, String(b["bid"]), st)
	zzt = LoadTrace.zz(zzt, "town_life.gd sell:716")
	return {"ok": true, "text": TownModel.fill(TownCatalog.word("sold"), {"item": _good_words(lv, good), "price": price,
		"money": String(TownCatalog.top().get("money_word", ""))}), "price": price}


## Pays what the slot owes this business (credit taken as the keeper's favour). The keeper warms a little.
func settle(lv: Node, b: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_life.gd settle:723")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "town_life.gd settle:724")
	var st := state_of(lv, b)
	zzt = LoadTrace.zz(zzt, "town_life.gd settle:725")
	var owed := int(st.get("debt", 0))
	zzt = LoadTrace.zz(zzt, "town_life.gd settle:726")
	if owed <= 0 or money_of(s, slot) < owed:
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_life.gd settle:728")
	pay(lv, -owed)
	zzt = LoadTrace.zz(zzt, "town_life.gd settle:729")
	st["debt"] = 0
	zzt = LoadTrace.zz(zzt, "town_life.gd settle:730")
	st["till"] = int(st.get("till", 0)) + owed
	zzt = LoadTrace.zz(zzt, "town_life.gd settle:731")
	_friend(st, 2)
	zzt = LoadTrace.zz(zzt, "town_life.gd settle:732")
	TownLifeLog.of(s).set_biz(slot, String(b["bid"]), st)
	zzt = LoadTrace.zz(zzt, "town_life.gd settle:733")
	return {"ok": true, "text": TownModel.fill(TownCatalog.word("settled"), {"debt": owed, "money": String(TownCatalog.top().get("money_word", ""))})}


func do_act(lv: Node, b: Dictionary, aid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:738")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:739")
	var st := state_of(lv, b)
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:740")
	var e := TownModel.act_by_id(b, aid)
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:741")
	if e.is_empty() or banned(st):
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:743")
	var open := is_open_now(lv, b)
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:744")
	var ctx := {"open": open, "friend": int(st.get("friend", 0)), "rank": rank_of(lv), "day": today(lv), "done": st.get("done", {}), "money": money_of(s, slot), "crises": crises_at(lv, String(b["sid"])), "no_bed": no_bed(lv), "minute": _minute(lv), "blessed": TownBlessing.had_now(lv), "watched": _watched(lv, slot), "own": _owns(lv, slot, b)}
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:745")
	var listed := TownModel.acts_for(b, ctx)
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:746")
	var ok := false
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:747")
	for x: Dictionary in listed:
		if String((x["act"] as Dictionary)["id"]) == aid and bool(x["enabled"]):
			ok = true
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:750")
	if not ok:
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:752")
	var act: Dictionary = e["act"]
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:753")
	if int(st.get("debt", 0)) > 0 and _gives_credit(act):   # no more on credit until the last is paid
		return {"ok": false, "text": TownModel.fill(TownCatalog.word("owe_first"), vars_of(lv, b))}
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:755")
	var role := String(e["role"])
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:756")
	var res: Dictionary
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:757")
	if String(act.get("handler", "")) != "" and handlers.has(String(act["handler"])):
		res = (handlers[String(act["handler"])] as Object).call(&"handle", self, lv, b, act, ctx) as Dictionary
	else:
		var busy := clampf(float(int(hour_of(lv)) in [11, 12, 13, 17, 18]) * 1.0, 0.0, 1.0)
		res = TownModel.resolve(b, act, {"seed": _seed(s), "slot": slot, "serial": int(st.get("serial", 0)), "friend": int(st.get("friend", 0)), "busy": busy})
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:762")
	st["serial"] = int(st.get("serial", 0)) + 1
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:763")
	var went := bool(res.get("ok", true))
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:764")
	var first_today := int((st["done"] as Dictionary).get(aid, -1)) != today(lv)
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:765")
	if went:
		(st["done"] as Dictionary)[aid] = today(lv)
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:767")
	if went and first_today and role == "acts" and String(act.get("handler", "")) == "":   # a part's page opening is not custom; nor is the tenth throw
		_friend(st, int((TownCatalog.top().get("friend", {}) as Dictionary).get("per_act", 2)))
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:769")
	if went:         # the work's hours first: what it leaves (a buff's hours, the morning's words) begins when it is done
		_pass_time(lv, TownModel.minutes_of(act, _minute(lv)))
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:771")
	var applied := apply_effects(lv, b, st, res.get("effects", []) as Array)
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:772")
	TownLifeLog.of(s).set_biz(slot, String(b["bid"]), st)
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:773")
	var text := String(res.get("text", ""))
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:774")
	for a: Dictionary in applied:
		if String(a["key"]) in ["rumour", "bless"] and String(a["value"]) != "":
			text = (text + " " + String(a["value"])).strip_edges()
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:777")
	if role == "thief" and res.get("won", null) == true and int(town_of(lv, String(b["sid"])).get("settlement_id", 0)) != 0:
		_unnoticed(lv, b, act)      # cloud X roles: the keeper was none the wiser; the street may have been
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:779")
	if role == "thief" and res.get("won", null) == false:
		_minded(lv, b, "caught")
	elif went and role == "acts" and int(act.get("cost", 0)) > 0:
		_minded(lv, b, "paid")
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:783")
	if role == "thief" and res.get("won", null) == false:
		text = TownModel.fill(TownCatalog.word("caught"), vars_of(lv, b)) + " " + text
	zzt = LoadTrace.zz(zzt, "town_life.gd do_act:785")
	return {"ok": bool(res.get("ok", true)), "text": text, "won": res.get("won", null), "role": role, "applied": applied}


## Whether a shutter was forced in town since last evening (the running buff the break-in leaves).
static func _watched(lv: Node, slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return String(TownModel.break_in().get("watched", "")) in TownLifeLog.of(lv.get(&"session")).buffs_at(slot, now_min(lv))


## Whether the house is the player's own (TownOwn): nobody breaks into his own shop.
static func _owns(lv: Node, slot: int, b: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var parts: Dictionary = TownLifeLog.of(lv.get(&"session")).slot(slot)["parts"]
	zzt = LoadTrace.zz(zzt, "town_life.gd _owns:796")
	return parts.has(TownOwn.PART) and TownOwn.owns(TownOwn.normalize(parts[TownOwn.PART]), String(b.get("bid", "")))


static func _minute(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return posmod(ValleyOrientation.visible_minute(lv), 1440)


## An act's minutes on the valley's one clock (ValleyOrientation.pass_minutes). MULTIPLAYER Rule 8: only a single player
## moves the shared clock (ValleySkillsLife keeps the same rule).
func _pass_time(lv: Node, minutes: int) -> void:
	var zzt := Time.get_ticks_usec()
	var sf: Object = (lv.get(&"session") as Object).get(&"surfaces")
	zzt = LoadTrace.zz(zzt, "town_life.gd _pass_time:807")
	var players: Variant = sf.get(&"slots") if sf != null else null
	zzt = LoadTrace.zz(zzt, "town_life.gd _pass_time:808")
	if minutes > 0 and (not (players is Object) or int((players as Object).call(&"count")) <= 1):
		ValleyOrientation.pass_minutes(lv, minutes)


static func _gives_credit(act: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	for e_v: Variant in (act.get("effects", []) as Array):
		if e_v is Dictionary and (e_v as Dictionary).has("debt"):
			return true
	zzt = LoadTrace.zz(zzt, "town_life.gd _gives_credit:816")
	return false


# ------------------------------------------------------------------ effects

## Applies an effect list for the local slot at business `b` (state `st`, saved by the caller). Returns what was done:
## [{key, value, ok}].
func apply_effects(lv: Node, b: Dictionary, st: Dictionary, effs: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_life.gd apply_effects:825")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "town_life.gd apply_effects:826")
	var log := TownLifeLog.of(s)
	zzt = LoadTrace.zz(zzt, "town_life.gd apply_effects:827")
	var done: Array = []
	zzt = LoadTrace.zz(zzt, "town_life.gd apply_effects:828")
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
	zzt = LoadTrace.zz(zzt, "town_life.gd apply_effects:898")
	return done


## Why no bed is to be had now, in words ("" when one is): the Flagon's own two rules hold at every bed in town. A night is
## taken from dusk (ValleyOrientation.may_sleep: a bed let at 15:00 woke the player at 23:00), and nobody lodges whom the
## watch holds a warrant for (ValleyLaw.refuses_rest).
func no_bed(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	var fighting := ValleyRest.fight_refusal(lv, _slot(lv))      # lane N: nor while a battle is open or a fight is on
	zzt = LoadTrace.zz(zzt, "town_life.gd no_bed:906")
	if fighting != "":
		return fighting
	zzt = LoadTrace.zz(zzt, "town_life.gd no_bed:908")
	if not ValleyOrientation.may_sleep(lv):
		return TownModel.fill(TownCatalog.word("bed_by_day"), {"from": "%02d:00" % ValleyOrientation.SLEEP_FROM_HOUR})
	zzt = LoadTrace.zz(zzt, "town_life.gd no_bed:910")
	var law := ValleyLaw.of(lv.get(&"session")) if lv.get(&"session") != null else null
	zzt = LoadTrace.zz(zzt, "town_life.gd no_bed:911")
	return TownCatalog.word("bed_wanted") if law != null and law.refuses_rest(_slot(lv)) else ""


## The one way to sleep (docs/cloud/z/OWNERS.md): the surfaces' rest, then the living clock to first light
## (ValleyOrientation.after_rest), then the needs' night (ValleyNeeds.after_sleep), then the sleep autosave, as the
## Flagon's room does. The bed was paid for by the act or row that named this effect.
func _sleep(lv: Node, slot: int, b: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_life.gd _sleep:919")
	var sf: Object = s.get(&"surfaces") if s != null else null
	zzt = LoadTrace.zz(zzt, "town_life.gd _sleep:920")
	if sf == null or not bool(sf.call(&"has_player", slot)):
		return false
	zzt = LoadTrace.zz(zzt, "town_life.gd _sleep:922")
	var before := int((sf.call(&"player_state", slot) as Dictionary).get("rest_count", 0))
	# The surfaces' rest needs a room lease: take one night under this business's id, its fee handed back first (the
	# bed was paid by the act or row that named the sleep), so the one rest path runs and the law sees a lodger.
	zzt = LoadTrace.zz(zzt, "town_life.gd _sleep:925")
	var lease_key := StringName(String(b.get("bid", "")))
	zzt = LoadTrace.zz(zzt, "town_life.gd _sleep:926")
	sf.call(&"credit_coin", slot, int(sf.call(&"room_rate", lease_key)))  # theme-lint: ok (existing one-purse API name)
	zzt = LoadTrace.zz(zzt, "town_life.gd _sleep:927")
	sf.call(&"submit", slot, &"rent_room", {"inn_id": lease_key, "nights": 1})  # theme-lint: ok (the surfaces' lease argument name)
	zzt = LoadTrace.zz(zzt, "town_life.gd _sleep:928")
	sf.call(&"flush")
	zzt = LoadTrace.zz(zzt, "town_life.gd _sleep:929")
	sf.call(&"submit", slot, &"rest", {"kind": &"sleep", "hours": 8, "inn_id": lease_key})  # theme-lint: ok (the surfaces' lease argument name)
	zzt = LoadTrace.zz(zzt, "town_life.gd _sleep:930")
	sf.call(&"flush")
	zzt = LoadTrace.zz(zzt, "town_life.gd _sleep:931")
	var after := int((sf.call(&"player_state", slot) as Dictionary).get("rest_count", 0))
	zzt = LoadTrace.zz(zzt, "town_life.gd _sleep:932")
	if after <= before:
		return false
	zzt = LoadTrace.zz(zzt, "town_life.gd _sleep:934")
	ValleyOrientation.after_rest(lv, before, _woken.bind(lv, slot, before, String(b.get("name", ""))))
	zzt = LoadTrace.zz(zzt, "town_life.gd _sleep:935")
	return true


static func _woken(lv: Node, slot: int, before: int, place: String) -> void:
	var zzt := Time.get_ticks_usec()
	ValleyNeeds.of(lv).after_sleep(slot, before)
	zzt = LoadTrace.zz(zzt, "town_life.gd _woken:940")
	if lv.has_method(&"request_valley_autosave"):
		lv.call(&"request_valley_autosave", AutosaveManager.TRIGGER_SLEEP, place, true)


static func _buff_arg(v: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if v.get("buff", null) is Dictionary:
		var bd: Dictionary = v["buff"]
		return {"cooked_buff": {"id": String(bd.get("id", "")), "label": String(bd.get("label", "")), "stamina_bonus": float(bd.get("stamina", 0.05)),
			"warmth_bonus": float(bd.get("warmth", 0.05)), "remaining_hours": float(bd.get("hours", 4.0)), "slot": TableRules.MEAL}}
	zzt = LoadTrace.zz(zzt, "town_life.gd _buff_arg:949")
	return {}


func _friend(st: Dictionary, n: int) -> void:
	var zzt := Time.get_ticks_usec()
	var fr := TownCatalog.top().get("friend", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_life.gd _friend:954")
	st["friend"] = clampi(int(st.get("friend", 0)) + n, int(fr.get("min", -100)), int(fr.get("max", 100)))


func _needs(lv: Node, slot: int, args: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_life.gd _needs:959")
	if s == null or not s.has_method(&"submit_sim_command"):
		return false
	zzt = LoadTrace.zz(zzt, "town_life.gd _needs:961")
	var nd: Object = ValleyNeeds.of(lv) if lv is Node else null
	zzt = LoadTrace.zz(zzt, "town_life.gd _needs:962")
	if nd != null and nd.has_method(&"drain_to_now"):
		nd.call(&"drain_to_now", slot, false)
	zzt = LoadTrace.zz(zzt, "town_life.gd _needs:964")
	var r: Variant = s.call(&"submit_sim_command", slot, &"needs_consume", args)
	zzt = LoadTrace.zz(zzt, "town_life.gd _needs:965")
	return r is Dictionary and bool((r as Dictionary).get("ok", false))


func _heal(lv: Node, frac: float) -> bool:
	var zzt := Time.get_ticks_usec()
	var pa: Variant = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "town_life.gd _heal:970")
	if not (pa is Object) or pa == null:
		return false
	zzt = LoadTrace.zz(zzt, "town_life.gd _heal:972")
	var hp: Variant = (pa as Object).get(&"hp")
	zzt = LoadTrace.zz(zzt, "town_life.gd _heal:973")
	var mx: Variant = (pa as Object).get(&"max_hp")
	zzt = LoadTrace.zz(zzt, "town_life.gd _heal:974")
	if hp == null or mx == null:
		return false
	zzt = LoadTrace.zz(zzt, "town_life.gd _heal:976")
	(pa as Object).set(&"hp", minf(float(mx), float(hp) + float(mx) * clampf(frac, 0.0, 1.0)))
	zzt = LoadTrace.zz(zzt, "town_life.gd _heal:977")
	return true


func _deed(lv: Node, slot: int, b: Dictionary, k: String, kind: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_life.gd _deed:982")
	if k == "standing":
		var prog: Variant = s.get(&"progression")
		if prog is Object and prog != null and bool((prog as Object).call(&"has_slot", slot)):
			var fid := ValleyRankVerbs.of(s).home_faction(slot) if s is ValleySession else ""
			if fid != "":
				(prog as Object).call(&"dispatch_deed", slot, fid, kind, 0, 1.0)
				return true
		return false
	zzt = LoadTrace.zz(zzt, "town_life.gd _deed:990")
	var dl: Object = s.get(&"deeds")
	zzt = LoadTrace.zz(zzt, "town_life.gd _deed:991")
	if dl == null:
		return false
	zzt = LoadTrace.zz(zzt, "town_life.gd _deed:993")
	if int(town_of(lv, String(b["sid"])).get("settlement_id", 0)) != 0:      # cloud X roles: seen and charged by that town's own people
		return ValleyLawLife.of(lv).towns_of(lv).business_deed(b, kind, true)
	zzt = LoadTrace.zz(zzt, "town_life.gd _deed:995")
	var rec: Dictionary = dl.call(&"record", slot, StringName(kind), {"pos": b.get("pos", Vector3.ZERO), "observers": [], "magnitude": 1.0,
		"subkind": "town_" + String(b["kind"]), "flags": 0}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_life.gd _deed:997")
	return bool(rec.get("ok", false))


## A thief's act that came off, in a town of the country: the crime it would have been, for whoever outside saw it.
func _unnoticed(lv: Node, b: Dictionary, act: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	for e_v: Variant in ((act.get("chance", {}) as Dictionary).get("lose", []) as Array):
		if e_v is Dictionary and (e_v as Dictionary).has("law"):
			ValleyLawLife.of(lv).towns_of(lv).business_deed(b, String((e_v as Dictionary)["law"]), false)
			return


## The rumours provider tells one through this business's keeper (a teller of the kind's `teller` kind, townsfolk by
## default): the map learns it and the words come back for the card. "" when there is nothing to tell today.
func _rumour(lv: Node, b: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "town_life.gd _rumour:1012")
	var ru: Object = vl.provider("rumours") if vl != null else null
	zzt = LoadTrace.zz(zzt, "town_life.gd _rumour:1013")
	if ru == null or not ru.has_method(&"tell"):
		return ""
	zzt = LoadTrace.zz(zzt, "town_life.gd _rumour:1015")
	var kind := String(TownCatalog.kind(String(b.get("kind", ""))).get("teller", "townsfolk"))
	zzt = LoadTrace.zz(zzt, "town_life.gd _rumour:1016")
	var r: Variant = ru.call(&"tell", lv, {"kind": kind, "id": "town:" + String(b.get("bid", "")), "name": String(b.get("keeper", "")), "pos": b.get("pos", Vector3.ZERO)})
	zzt = LoadTrace.zz(zzt, "town_life.gd _rumour:1017")
	return String((r as Dictionary).get("line", (r as Dictionary).get("text", ""))) if r is Dictionary else ""


func _toast(lv: Node, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	var hud: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "town_life.gd _toast:1022")
	if hud is Object and hud != null and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)


func _good_words(lv: Node, good: String) -> String:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_life.gd _good_words:1028")
	var sf: Object = s.get(&"surfaces") if s != null else null
	zzt = LoadTrace.zz(zzt, "town_life.gd _good_words:1029")
	return String(sf.call(&"display_name", StringName(good))) if sf != null and sf.has_method(&"display_name") else good


# ------------------------------------------------------------------ the one purse, the clock

## Moves `delta` copper into (or out of) the local slot's purse, keeping the purse's copies equal.
func pay(lv: Node, delta: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_life.gd pay:1037")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "town_life.gd pay:1038")
	var sf: Object = s.get(&"surfaces") if s != null else null
	zzt = LoadTrace.zz(zzt, "town_life.gd pay:1039")
	if sf == null or not bool(sf.call(&"has_player", slot)) or delta == 0:
		return 0
	zzt = LoadTrace.zz(zzt, "town_life.gd pay:1041")
	var before := int(sf.call(&"coin_of", slot))  # theme-lint: ok (existing one-purse API name)
	zzt = LoadTrace.zz(zzt, "town_life.gd pay:1042")
	var after := int(sf.call(&"credit_coin", slot, delta))  # theme-lint: ok (existing one-purse API name)
	zzt = LoadTrace.zz(zzt, "town_life.gd pay:1043")
	var mirror: Variant = s.get(&"purse")  # theme-lint: ok (existing one-purse API name)
	zzt = LoadTrace.zz(zzt, "town_life.gd pay:1044")
	if mirror is Object and mirror != null:
		(mirror as Object).call(&"reconcile", slot)
	zzt = LoadTrace.zz(zzt, "town_life.gd pay:1046")
	var dl: Object = s.get(&"deeds")
	zzt = LoadTrace.zz(zzt, "town_life.gd pay:1047")
	if dl != null and dl.get(&"store") != null:
		dl.call(&"adopt_purse", slot)  # theme-lint: ok (existing one-purse API name)
	zzt = LoadTrace.zz(zzt, "town_life.gd pay:1049")
	return after - before


func rank_of(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_life.gd rank_of:1054")
	if not (s is ValleySession):
		return 0
	zzt = LoadTrace.zz(zzt, "town_life.gd rank_of:1056")
	return int(ValleyRankVerbs.of(s).rep(_slot(lv)).get("rank_index", 0))


static func money_of(s: Object, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return WildEncounters.money_of(s, slot)


## Valley minutes since the start: the day from the Chronicle's tick (it moves on through a night's sleep; the AI
## clock's day does not always), the time of day from the valley's clock (what the sky and the people show).
static func now_min(lv: Node) -> float:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session") if lv != null else null
	zzt = LoadTrace.zz(zzt, "town_life.gd now_min:1067")
	var ch: Variant = s.get(&"chronicle") if s != null else null
	zzt = LoadTrace.zz(zzt, "town_life.gd now_min:1068")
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
	zzt = LoadTrace.zz(zzt, "town_life.gd now_min:1078")
	return WildEncounters.now_min(lv)


static func hour_of(lv: Node) -> float:
	# The minute the player sees. The residents' clock follows it a frame later: a card drawn right after an act had passed
	# six hours still offered the work of a shop that had shut meanwhile.
	var zzt := Time.get_ticks_usec()
	if lv.get(&"atmosphere_rig") is AtmosphereRig and is_instance_valid(lv.get(&"atmosphere_rig")):
		return float(posmod(ValleyOrientation.visible_minute(lv), 1440)) / 60.0
	zzt = LoadTrace.zz(zzt, "town_life.gd hour_of:1086")
	return WildEncounters.hour_of(lv)


static func today(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return int(floor(now_min(lv) / 1440.0))


static func _seed(s: Object) -> int:
	var zzt := Time.get_ticks_usec()
	return int(s.get(&"world_seed")) if s != null else 1


static func _slot(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return int(lv.get(&"local_slot")) if lv != null else 0
