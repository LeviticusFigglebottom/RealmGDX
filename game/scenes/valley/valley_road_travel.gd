class_name ValleyRoadTravel
extends Node
## W travel (docs/cloud/w/reach/travel.md): fast travel, the road's encounters, news on arrival, the counting house
## and the ferry, in the walked valley (region off, the default; region on the hamlets outside the open country are
## refused as ValleyPillarHub/LivingValley refuse them).
##   Trip     the wayfarers' waystone's card (ValleyPillarHub) lists the valley's other places with distance, hours
##            and road risk (ValleySession.plan_settlement_travel). Choosing one runs the living clock on by the
##            trip's hours (LivingClock.advance_minutes: day jobs, banks, estates, prices), sends `travel_settlement`
##            over the CommandBus for the slot (the session's encounter roll on STREAM_TRV_ENCOUNTER, the journal,
##            the arrival digest), builds the destination's ground (LivingValley._travel_to_hamlet) and sets the body
##            down by the destination's wayfarers' stone, the road in.
##   Road     a rolled encounter stands on that road, a few metres out: men demanding a toll (two real fighters
##            through ValleyCombatEncounters: pay, fight, or run), a caravan (escort for a fee and standing, or raid
##            for loot, a bounty and a Chronicle raid deed that its destination's market feels), the road watch (pay
##            your fines or refuse), pilgrims (alms, news of other markets), a broken cart (help, or pick it over).
##   News     a card on arrival: hours on the road and the date, the arrival digest (NoticeFeed), how the market
##            here compares with the one left, and what happened on the road.
##   Bank     the counting house's table in the market (ValleyTravelPlaces): deposit, withdraw, a letter of credit
##            drawn on the deposit, cashing a letter at any branch, a loan and its repayment (bank_* over the
##            CommandBus, M8EconomySiege). A loan that runs past its day posts a bounty (M8) and a fine on the
##            slot's name in ValleySurfaces (the watch then wants it).
##   Ferry    the landing by the fishing jetty: the crossing to the lakeland hamlet and back, a fare, shorter than
##            the road and no road encounter; tied up at night and in storms.
##            The party's people stand on the road: the carters and the caravan's guards by its wagon, the road
##            watch, the pilgrims, the broken cart's carter (crowd rigs, `_folk_line`); the robbers are fighters.
## Saves: the trip's mode, fare and the road's outcome ride in the TRVL travel history (ValleySession); the bank in
## the hub's M8 chunk. A party still standing when the game is saved rides in that trip's row (`road_party`) and
## stands on the road again after the load (`_persist` / `_reconcile_saved`; robbers mid-fight come back demanding
## their toll).
## Per player slot (the host's local slot drives the cards; every state is keyed by slot); no singletons; RealmRng
## counter draws only; words from data/travel/road_travel_live.json.

const NODE_NAME := "ValleyRoadTravel"
const DATA_PATH := "travel/road_travel_live.json"
const TRIP_PREFIX := "trip_"
const TRAVEL_WAYSTONE := "admiralty_wayfarer_post"
const TICK_S := 0.25
const STREAM_KEY_ROAD := 0x5452564C   # key namespace for this file's draws on STREAM_TRV_ENCOUNTER
const ENCOUNTER_KINDS: Array[String] = ["road_bandits", "caravan_merchant", "patrol_watch", "pilgrim_news", "broken_wagon"]

static var _cfg: Dictionary = {}

var host: Node = null
## slot -> {kind, stage ("open" | "fight" | "done"), to_id, to_name, from_name, pos: Vector3, fighters: Array[String],
##          caravan: Dictionary, toll, outcome, lines: Array[String], news: Dictionary, node}
var pending: Dictionary = {}
var last_trip: Dictionary = {}
var last_outcome: Dictionary = {}
var last_card: Dictionary = {}
var _card: InteractionCardPresenter = null
var _card_kind := ""          # "bank" | "ferry" | "road" | "news"
var _card_slot := 0
var _accum := 0.0
var _debts_seen: Dictionary = {}   # slot -> debt situations already posted as fines
var _rows_seen: Dictionary = {}    # slot -> the TRVL row this node last wrote (a different one: a load or a new trip)


static func live_cfg() -> Dictionary:
	if _cfg.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_cfg = (raw as Dictionary) if raw is Dictionary else {"words": {}}
	return _cfg


static func cfg(section: String) -> Dictionary:
	return (live_cfg().get(section, {}) as Dictionary)


static func word(key: String, args: Dictionary = {}) -> String:
	return String((live_cfg().get("words", {}) as Dictionary).get(key, key)).format(args)


static func find(p_host: Node) -> ValleyRoadTravel:
	var n := p_host.get_node_or_null(NODE_NAME) if p_host != null else null
	return n as ValleyRoadTravel


## The node under `p_host` (a LivingValley), created on first use.
static func of(p_host: Node) -> ValleyRoadTravel:
	var n := find(p_host)
	if n != null:
		return n
	var rt := ValleyRoadTravel.new()
	rt.name = NODE_NAME
	rt.host = p_host
	p_host.add_child(rt)
	return rt


static func is_trip_choice(choice_id: String) -> bool:
	return choice_id.begins_with(TRIP_PREFIX)


func _exit_tree() -> void:
	for sk: Variant in pending.keys():
		_clear_party(int(sk))
	if _card != null and is_instance_valid(_card):
		_card.dismiss()


# ------------------------------------------------------------------ host helpers

func _session() -> ValleySession:
	var s: Variant = host.get(&"session") if host != null and is_instance_valid(host) else null
	return s as ValleySession if s is ValleySession else null


func _world() -> ValleyWorld:
	var w: Variant = host.get(&"world") if host != null else null
	return w as ValleyWorld if w is ValleyWorld and is_instance_valid(w) else null


func local_slot() -> int:
	return int(host.get(&"local_slot")) if host != null else 0


func _player_pos() -> Variant:
	var a: Variant = host.get(&"player_actor") if host != null else null
	return (a as Node3D).global_position if a is Node3D and is_instance_valid(a) else null


func _enc() -> ValleyCombatEncounters:
	var e: Variant = host.get(&"combat_encounters") if host != null else null
	return e as ValleyCombatEncounters if e is ValleyCombatEncounters and is_instance_valid(e) else null


func _here(slot: int) -> int:
	var s := _session()
	return int(s.slot_locations.get(slot, s.active_settlement_id)) if s != null else 0


func purse_of(slot: int) -> int:
	var s := _session()
	if s == null or s.surfaces == null or not s.surfaces.has_player(slot):
		return 0
	if s.purse != null:
		s.purse.reconcile(slot)
	return s.surfaces.coin_of(slot)


func _purse_move(slot: int, delta: int) -> bool:
	var s := _session()
	if s == null or s.surfaces == null or not s.surfaces.has_player(slot):
		return false
	if delta < 0 and purse_of(slot) < -delta:
		return false
	s.surfaces.credit_coin(slot, delta)
	if s.purse != null:
		s.purse.reconcile(slot)
	return true


func _pay(slot: int, to: StringName, amount: int) -> bool:
	var s := _session()
	if amount <= 0:
		return true
	if s == null or purse_of(slot) < amount:
		return false
	var err := s.surfaces.submit(slot, &"pay", {"to": to, "amount": amount})
	if err != "":
		return false
	s.surfaces.flush()
	if s.purse != null:
		s.purse.reconcile(slot)
	return true


func _wound(slot: int, hp: int) -> void:
	var s := _session()
	if s == null or hp <= 0 or not s.surfaces.has_player(slot):
		return
	var cur := int(s.surfaces.player_state(slot).get("hp", 100))
	s.surfaces.set_hp(slot, maxi(1, cur - hp))


func _fine(slot: int, jurisdiction: String, amount: int, reason: String) -> bool:
	var s := _session()
	if s == null or amount <= 0 or not s.surfaces.has_player(slot):
		return false
	var err := s.surfaces.submit(slot, &"issue_fine", {"jurisdiction": jurisdiction, "amount": mini(amount, ValleySurfaces.MAX_FINE), "reason": reason})
	s.surfaces.flush()
	return err == ""


func _journal(slot: int, title: String, body: String) -> void:
	var s := _session()
	if s == null or not s.surfaces.has_player(slot):
		return
	s.surfaces.submit(slot, &"add_journal", {"kind": &"road", "title": title, "body": body})
	s.surfaces.flush()


func _toast(line: String) -> void:
	var h: Variant = host.get(&"hud") if host != null else null
	if line != "" and h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", line)


func _faction_deed(slot: int, deed: String) -> Dictionary:
	var eco := ValleyEconomyBinding.of(host)
	return eco.caravans._faction_deed(slot, deed) if eco != null and eco.caravans != null else {}


# ------------------------------------------------------------------ frame

func _process(dt: float) -> void:
	_accum += dt
	if _accum < TICK_S:
		return
	_accum = 0.0
	tick()


## The 0.25 s step: places on the current ground, the road's fights, loans gone to default.
func tick() -> void:
	if host == null or not bool(host.get(&"_ready_done")):
		return
	ensure_places()
	var slot := local_slot()
	_reconcile_saved(slot)
	_tick_fight(slot)
	check_defaults(slot)


func ensure_places() -> ValleyTravelPlaces:
	var w := _world()
	if w == null or w.landscape == null:
		return null
	var tp := ValleyTravelPlaces.ensure(host)
	if not tp.is_built_for(w):
		tp.build(w)
	return tp


# ------------------------------------------------------------------ the interact rule

## InteractPick candidates: the counting house, the ferry landing, and the slot's party on the road.
func interact_candidates(pos: Vector3) -> Array:
	var out: Array = []
	var tp := ensure_places()
	if tp != null:
		var near := tp.nearest(pos)
		if not near.is_empty():
			var key := "bank_prompt" if String(near["mech"]) == "counting_house" else "ferry_prompt"
			out.append({"id": "travel:" + String(near["id"]), "kind": "w_travel", "ref": String(near["mech"]),
				"pos": Vector3((near["use"] as Vector3).x, pos.y, (near["use"] as Vector3).z), "reach": ValleyTravelPlaces.INTERACT_RADIUS_M,
				"fixed": true, "prompt": "[E] " + word(key)})
	var p: Dictionary = pending.get(local_slot(), {})
	if not p.is_empty() and String(p.get("stage", "")) == "open":
		var at: Vector3 = p["pos"]
		if Vector2(at.x - pos.x, at.z - pos.z).length() <= float(cfg("trip").get("party_reach_m", 5.0)):
			out.append({"id": "travel:road", "kind": "w_travel", "ref": "road", "pos": Vector3(at.x, pos.y, at.z),
				"reach": float(cfg("trip").get("party_reach_m", 5.0)), "fixed": false,
				"prompt": "[E] " + word("party_prompt_" + String(p["kind"]))})
	return out


## Uses a candidate from interact_candidates. True when a card opened.
func interact(t: Dictionary) -> bool:
	var slot := local_slot()
	match String(t.get("ref", "")):
		"counting_house":
			return bool(open_bank(slot).get("ok", false))
		"ferry_landing":
			return bool(open_ferry(slot).get("ok", false))
		"road":
			return bool(open_road(slot).get("ok", false))
	return false


# ------------------------------------------------------------------ the card

func _present(kind: String, slot: int, spec: Dictionary) -> Dictionary:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "RoadTravelCard"
		add_child(_card)
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(_on_dismissed)
	_card.bind(host.get(&"hud_orchestrator") if host != null else null, slot)
	_card_kind = kind
	_card_slot = slot
	last_card = spec.duplicate(true)
	last_card["kind"] = kind
	var res := _card.present(spec)
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)
	return res


func is_card_open() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


func close_card() -> void:
	if is_card_open():
		_card.dismiss()


func _on_dismissed() -> void:
	_card_kind = ""
	if host != null and is_instance_valid(host) and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func _on_choice(choice_id: String) -> void:
	var slot := _card_slot
	match _card_kind:
		"bank":
			if choice_id == "leave":
				close_card()
				return
			var r := bank_act(slot, choice_id)
			_present_bank(slot, {"title": word("bank_done") if bool(r.get("ok", false)) else "", "text": String(r.get("text", ""))})
		"ferry":
			if choice_id == "ferry_cross":
				close_card()
				call_deferred(&"ferry_cross", slot)
			else:
				close_card()
		"road":
			road_act(slot, choice_id)
		_:
			close_card()


# ------------------------------------------------------------------ the trip (the wayfarers' waystone)

## The places a trip can go from here, as {idx, settlement_id, name, plan}.
func destinations(slot: int) -> Array[Dictionary]:
	var s := _session()
	var out: Array[Dictionary] = []
	if s == null or s.valley_map == null:
		return out
	var w := _world()
	var hams: Array = s.valley_map.hamlets
	for i in hams.size():
		var h: Dictionary = hams[i]
		var sid := int(h.get("settlement_id", 0))
		if sid == 0 or sid == _here(slot):
			continue
		if w != null and w.region != null and not w.hamlet_in_country(i):
			continue
		var plan := s.plan_settlement_travel(slot, sid, "trot")
		out.append({"idx": i, "settlement_id": sid, "name": String(h.get("name", s.settlement_name(sid))), "plan": plan})
	return out


## The wayfarers' waystone's travel lines for the slot: {facts, choices} (ValleyPillarHub merges them in).
func waystone_card(slot: int) -> Dictionary:
	var facts: Array[Dictionary] = []
	var choices: Array[Dictionary] = []
	var dests := destinations(slot)
	facts.append({"k": word("trip_fact_k"), "v": word("trip_fact_v", {"count": dests.size()})})
	var busy := _busy(slot)
	for d: Dictionary in dests:
		var plan: Dictionary = d["plan"]
		if not bool(plan.get("ok", false)):
			continue
		var hrs := float(plan.get("travel_hours", 1.0))
		choices.append({"id": TRIP_PREFIX + str(int(d["idx"])),
			"text": word("trip_offer", {"to": String(d["name"]), "km": snappedf(float(plan.get("distance_km", 0.0)), 0.1), "hours": snappedf(hrs, 0.5)}),
			"hint": word("trip_busy") if busy else word("trip_offer_hint", {"hours": snappedf(hrs, 0.5), "risk": int(round(float(plan.get("encounter_chance", 0.0)) * 100.0))}),
			"enabled": not busy})
	return {"facts": facts, "choices": choices}


func _busy(slot: int) -> bool:
	var p: Dictionary = pending.get(slot, {})
	return not p.is_empty() and String(p.get("stage", "")) in ["open", "fight"]


## Runs a waystone card choice "trip_<hamlet index>".
func perform_trip(choice_id: String, slot: int) -> Dictionary:
	var idx_s := choice_id.substr(TRIP_PREFIX.length())
	if not idx_s.is_valid_int():
		return _done({"ok": false, "error": "bad trip choice"})
	# Deferred: the card's button is still emitting, and the trip rebuilds the ground the card stands on.
	call_deferred(&"travel", slot, int(idx_s), "road")
	return {"ok": true, "deferred": true}


## Travels the slot to the valley's hamlet `idx` by `mode` ("road" | "ferry"). See the class notes.
func travel(slot: int, idx: int, mode: String = "road") -> Dictionary:
	var s := _session()
	var w := _world()
	if s == null or w == null:
		return _done({"ok": false, "error": "no session"})
	if _busy(slot):
		return _done({"ok": false, "error": word("trip_busy")})
	var hams: Array = s.valley_map.hamlets
	if idx < 0 or idx >= hams.size():
		return _done({"ok": false, "error": "no such place"})
	if w.region != null and not w.hamlet_in_country(idx):
		return _done({"ok": false, "error": word("trip_refused", {"why": "outside the open country"})})
	var h: Dictionary = hams[idx]
	var sid := int(h["settlement_id"])
	var plan := s.plan_settlement_travel(slot, sid, "trot")
	if not bool(plan.get("ok", false)):
		return _done({"ok": false, "error": word("trip_refused", {"why": String(plan.get("error", ""))})})
	var fare := 0
	var hours := float(plan["travel_hours"])
	if mode == "ferry":
		var fs := ferry_status(slot)
		if not bool(fs.get("open", false)):
			return _done({"ok": false, "error": String(fs.get("why", ""))})
		fare = int(fs["fare"])
		hours = float(fs["hours"])
		if not _pay(slot, &"ferry", fare):
			return _done({"ok": false, "error": word("ferry_cant_pay", {"fare": fare})})
	var from_id := int(plan["from_id"])
	var home_board := s.price_board(from_id)
	var minutes := maxi(int(cfg("trip").get("min_minutes", 30)), roundi(hours * 60.0))
	var clk := _advance_clock(minutes)
	var cmd := s.submit_sim_command(slot, &"travel_settlement", {"to_settlement_id": sid, "gait": "trot", "advance_chronicle": false, "mode": mode})
	if not bool(cmd.get("ok", false)):
		if fare > 0:
			_purse_move(slot, fare)
		return _done({"ok": false, "error": String(cmd.get("error", "")), "cmd": cmd})
	var res: Dictionary = cmd.get("result", {})
	# The walked world: the destination's ground, the body set down on the road in.
	host.call(&"_travel_to_hamlet", idx)
	var arrive := _arrival_point()
	var hc := host.get(&"hud_orchestrator") as Object
	if hc != null and hc.has_method(&"close_screens"):
		hc.call(&"close_screens")
	var enc := String(res.get("encounter", "none"))
	var out := {"ok": true, "mode": mode, "from_id": from_id, "to_id": sid, "to_idx": idx,
		"from_name": String(plan["from_name"]), "to_name": String(plan["to_name"]), "hours": snappedf(hours, 0.5), "minutes": minutes,
		"tick_from": int(clk["from"]), "tick_to": int(clk["to"]), "encounter": enc, "fare_cp": fare,
		"date": String(res.get("date", "")), "arrival_notices": (res.get("arrival_notices", []) as Array).duplicate(true)}
	out["news"] = _news(slot, out, home_board)
	_note_trip(slot, {"mode": mode, "fare_cp": fare, "encounter_outcome": "none" if enc == "none" else "met"})
	# Cloud Z: the wild director (cloud Y) chose who is met; its kinds map onto the road scenes staged here.
	var stage := String(cfg("director_stage").get(enc, enc))
	if enc != "none" and stage in ENCOUNTER_KINDS:
		out["stage"] = stage
	last_trip = out.duplicate(true)   # the trip as the card and the tests read it (with the staged scene, if any)
	if out.has("stage"):
		_stage(slot, stage, out, arrive)
		(pending[slot] as Dictionary)["home_board"] = home_board
		_persist(slot)
		open_road(slot)
	else:
		_present_news(slot, out, String(res.get("encounter_text", "")))
	return _done(out)


## Runs the living clock on `minutes` (day jobs, banks, estates, prices) and puts the sky at the new hour.
func _advance_clock(minutes: int) -> Dictionary:
	var s := _session()
	var ch: Object = s.chronicle
	var t0 := int(ch.call(&"get_tick"))
	var clock: Variant = host.get(&"living_clock")
	if clock is LivingClock and is_instance_valid(clock):
		(clock as LivingClock).advance_minutes(minutes)
		(clock as LivingClock).flush_jobs()
	else:
		ch.call(&"run_to_tick", t0 + minutes)
		s.sync_all()
		s.advance_world_days(maxi(1, minutes / 1440))
	if s.has_method(&"flush_p5_day"):
		s.call(&"flush_p5_day")
	var t1 := int(ch.call(&"get_tick"))
	var rig: Variant = host.get(&"atmosphere_rig")
	if rig is AtmosphereRig and is_instance_valid(rig):
		var r := rig as AtmosphereRig
		r.set_hour(float(posmod(t1, 1440)) / 60.0, r.is_clock_held())
		r.acknowledge_tick(t1)
	return {"from": t0, "to": t1}


## Sets the body down by the wayfarers' stone, the road in (it stands where the road leaves the green). Returns
## {at: where the body stands, out: the road's direction away from the green}.
func _arrival_point() -> Dictionary:
	var w := _world()
	var a: Variant = host.get(&"player_actor")
	# Region on (REALM_REGION=1): a hamlet in the country is a place of this one world, and the trip has already
	# set the body down on its road in (LivingValley._travel_to_hamlet -> ValleyWorld.arrive). The wayfarers' stone
	# of the built hamlet is not this place's: the road out is from the place's middle through where the body stands.
	var idx := int(host.get(&"_hamlet_idx")) if host != null else -1
	if w != null and w.region != null and idx != w.built_hamlet_idx and w.hamlet_in_country(idx):
		var place := RegionPlaces.by_idx(w.hamlet_places, idx)
		var arr := w.hamlet_arrival(idx)
		if arr == Vector3.INF and a is Node3D:
			arr = (a as Node3D).global_position
		var mid: Vector2 = place.get("pos", Vector2(arr.x, arr.z))
		var away_r := Vector3(arr.x - mid.x, 0.0, arr.z - mid.y)
		away_r = away_r.normalized() if away_r.length() > 0.5 else Vector3(-1.0, 0.0, 0.0)
		if a is RigActor and is_instance_valid(a):
			(a as RigActor).face_yaw = atan2(away_r.x, away_r.z)
		return {"at": arr, "out": away_r}
	var stone: Variant = ValleyWaystoneStones.stone_of(host, TRAVEL_WAYSTONE)
	var base: Vector3 = stone if stone is Vector3 else (a as Node3D).global_position if a is Node3D else Vector3.ZERO
	var centre := Vector3(w.player_spawn.x, 0.0, w.player_spawn.z) if w != null else Vector3.ZERO
	var away := Vector3(base.x - centre.x, 0.0, base.z - centre.z)
	away = away.normalized() if away.length() > 0.5 else Vector3(-1.0, 0.0, 0.0)
	var side := Vector3(-away.z, 0.0, away.x)
	var at := base + side * float(cfg("trip").get("arrive_back_m", 2.0))
	if w != null:
		at.y = w.ground_y_at(at.x, at.z) + 0.05
		if a is RigActor and is_instance_valid(a):
			w.teleport_player(a as RigActor, at)
			(a as RigActor).face_yaw = atan2(away.x, away.z)
	return {"at": at, "out": away}


func _note_trip(slot: int, extra: Dictionary) -> void:
	var s := _session()
	var hist: Array = s.travel_history_by_slot.get(slot, [])
	if hist.is_empty():
		return
	(hist[hist.size() - 1] as Dictionary).merge(extra, true)


# ------------------------------------------------------------------ news on arrival

func _news(slot: int, trip: Dictionary, home_board: Dictionary) -> Dictionary:
	var lead := word("news_water" if String(trip["mode"]) == "ferry" else "news_road",
		{"hours": trip["hours"], "from": String(trip["from_name"]), "date": String(trip["date"])})
	var heard: Array[String] = []
	for it_v: Variant in (trip.get("arrival_notices", []) as Array):
		if it_v is Dictionary:
			var it: Dictionary = it_v
			var line := String(it.get("text", it.get("title", it.get("headline", ""))))
			if line != "":
				heard.append(line)
		if heard.size() >= 4:
			break
	if heard.is_empty():
		heard.append(word("news_none", {"to": String(trip["to_name"])}))
	return {"lead": lead, "heard": heard, "prices": _price_lines(trip, home_board)}


## How the market here compares with the one left: its dearest and its cheapest good against `home_board`.
func _price_lines(trip: Dictionary, home_board: Dictionary) -> Array[String]:
	var s := _session()
	var prices: Array[String] = []
	var here_board := s.price_board(int(trip["to_id"]))
	var home: Dictionary = {}
	for r: Dictionary in (home_board.get("goods", []) as Array):
		home[String(r["theme_id"])] = r
	var dear: Dictionary = {}
	var cheap: Dictionary = {}
	var dear_d := 0
	var cheap_d := 0
	for r: Dictionary in (here_board.get("goods", []) as Array):
		var hr: Dictionary = home.get(String(r["theme_id"]), {})
		if hr.is_empty():
			continue
		var d := int(r["shop_buy_cp"]) - int(hr["shop_buy_cp"])
		if d > dear_d:
			dear_d = d
			dear = {"good": String(r["label"]), "here": int(r["shop_buy_cp"]), "home": int(hr["shop_buy_cp"])}
		if d < cheap_d:
			cheap_d = d
			cheap = {"good": String(r["label"]), "here": int(r["shop_buy_cp"]), "home": int(hr["shop_buy_cp"])}
	var from_name := String(trip["from_name"])
	if not dear.is_empty():
		prices.append(word("news_price_dear", {"good": String(dear["good"]).to_lower(), "here": dear["here"], "home": dear["home"], "from": from_name}))
	if not cheap.is_empty():
		prices.append(word("news_price_cheap", {"good": String(cheap["good"]), "here": cheap["here"], "home": cheap["home"], "from": from_name}))
	return prices


func _present_news(slot: int, trip: Dictionary, road_line: String) -> Dictionary:
	var n: Dictionary = trip.get("news", {})
	var facts: Array[Dictionary] = []
	if road_line != "":
		facts.append({"k": word("news_k_road"), "v": road_line})
	facts.append({"k": word("news_k_news"), "v": "\n".join(PackedStringArray(n.get("heard", [])))})
	if not (n.get("prices", []) as Array).is_empty():
		facts.append({"k": word("news_k_prices"), "v": "\n".join(PackedStringArray(n.get("prices", [])))})
	return _present("news", slot, {
		"title": word("news_title", {"to": String(trip["to_name"])}),
		"subtitle": String(trip.get("date", "")),
		"body": String(n.get("lead", "")),
		"facts": facts,
		"choices": [{"id": "ok", "text": word("ok"), "hint": "", "enabled": true}],
		"realm_material": "forge_iron",
	})


# ------------------------------------------------------------------ the road

func _stage(slot: int, kind: String, trip: Dictionary, arrive: Dictionary, saved: Dictionary = {}) -> void:
	_clear_party(slot)
	var w := _world()
	var out_dir: Vector3 = arrive.get("out", Vector3(-1.0, 0.0, 0.0))
	var at: Vector3 = (arrive.get("at", Vector3.ZERO) as Vector3) + out_dir * float(cfg("trip").get("encounter_out_m", 10.0))
	if not saved.is_empty():
		at = _v3(saved.get("pos", []), at)
	if w != null:
		at.y = w.ground_y_at(at.x, at.z)
	var p := {"kind": kind, "stage": "open", "to_id": int(trip["to_id"]), "to_name": String(trip["to_name"]),
		"from_name": String(trip["from_name"]), "pos": at, "out": out_dir, "fighters": [], "bodies": [], "caravan": {}, "outcome": "",
		"lines": [], "trip": trip.duplicate(true), "key": int(trip["tick_to"]), "home_board": {}}
	if not saved.is_empty():
		p["key"] = int(saved.get("key", p["key"]))
		for l: Variant in (saved.get("lines", []) as Array):
			(p["lines"] as Array).append(String(l))
		p["home_board"] = _board_from_save(saved.get("home_prices", {}))
	var side := Vector3(-out_dir.z, 0.0, out_dir.x)
	var face := atan2(-out_dir.x, -out_dir.z)   # back down the road, towards the traveller
	var fc := cfg("folk")
	match kind:
		"road_bandits":
			var bc := cfg("bandits")
			var toll := clampi(purse_of(slot) * int(bc.get("toll_share_bp", 2000)) / 10000, int(bc.get("toll_min_cp", 10)), int(bc.get("toll_max_cp", 60)))
			p["toll"] = int(saved.get("toll", toll)) if not saved.is_empty() else toll
			p["fighters"] = _spawn_bandits(slot, at, out_dir, int(bc.get("count", 2)))
		"caravan_merchant":
			p["caravan"] = _caravan_from_save(saved.get("caravan", {})) if not saved.is_empty() else _pick_caravan(int(trip["to_id"]), slot)
			p["node"] = _prop_node("wagon", at + side * 2.5, atan2(-out_dir.x, -out_dir.z))
			# The carters by their wagon and its guards on the verge (the guards as many as the caravan has, bounded).
			var guards := road_guards(p["caravan"] as Dictionary)
			var roles: Array = [["merchant", "common", "carter"], ["commoner", "poor", "carter"]]
			for g in guards:
				roles.append(["guard", "common", "caravan_guard"])
			p["bodies"] = _folk_line(slot, int(p["key"]), roles, at - side * 0.5, out_dir, face)
		"patrol_watch":
			p["bodies"] = _folk_line(slot, int(p["key"]), [["guard", "common", "road_watch"], ["guard", "common", "road_watch"]], at, out_dir, face)
		"pilgrim_news":
			var roles2: Array = [["priest", "poor", "pilgrim"]]
			for k in maxi(1, int(fc.get("pilgrims", 3)) - 1):
				roles2.append(["commoner", "poor", "pilgrim"])
			p["bodies"] = _folk_line(slot, int(p["key"]), roles2, at, out_dir, face)
		"broken_wagon":
			p["node"] = _prop_node("cart_raided", at + side * 2.5, atan2(out_dir.z, out_dir.x))
			p["bodies"] = _folk_line(slot, int(p["key"]), [["commoner", "poor", "carter"]], at + side * 1.0, out_dir, face)
	pending[slot] = p
	_persist(slot)


## The guards walking with a caravan met on the road: its troops, at most `folk.caravan_guards_max` (the rest ride
## ahead with the carts). The raid's odds are against these.
static func road_guards(cv: Dictionary) -> int:
	return clampi(int(cv.get("troops", 1)), 1, int(cfg("folk").get("caravan_guards_max", 3)))


## The people of a road party standing on the road: a short line across it at `at`, facing back towards the
## traveller. Each is a Node3D (meta: role, who) with a crowd rig drawn under it (a marker only, headless).
## `roles` is [[look role, wealth, who], ...]; the looks come from the world seed and the party's key (no RNG).
func _folk_line(slot: int, key: int, roles: Array, at: Vector3, out_dir: Vector3, yaw: float) -> Array:
	var w := _world()
	var side := Vector3(-out_dir.z, 0.0, out_dir.x)
	var ws := _session().world_seed if _session() != null else 1
	var gap := float(cfg("folk").get("gap_m", 1.3))
	var out: Array = []
	var n := roles.size()
	for k in n:
		var r: Array = roles[k]
		var p := at + side * (float(k) - float(n - 1) * 0.5) * gap + out_dir * (0.6 if k % 2 == 1 else 0.0)
		if w != null:
			p.y = w.ground_y_at(p.x, p.z)
		var node := Node3D.new()
		node.name = "RoadFolk_%d_%d" % [slot, k]
		node.set_meta(&"role", String(r[0]))
		node.set_meta(&"who", String(r[2]))
		add_child(node)
		node.global_position = p
		node.rotation.y = yaw
		if DisplayServer.get_name() != "headless":
			var pseed := absi(ws * 613 + key * 31 + slot * 7 + k)
			var look: NpcLook = NpcAssembler.look_for({person_seed = pseed, lineage_seed = pseed * 7 + 3, culture = &"hearthfolk",
				role = StringName(String(r[0])), wealth = StringName(String(r[1])), age_band = &"adult"},
				{culture = &"hearthfolk", wealth = StringName(String(r[1])), variety = 1.0, gore = "off"})
			var rig := CrowdRig.from_desc(NpcAssembler.build_rig_desc(look), RigBake.material(), null)
			rig.name = "Rig"
			node.add_child(rig)
			# Cloud W looks: each stands its own way, at its own task, alive (ValleyCampLife ticks it near the camera).
			var task := folk_task(String(r[2]), String(r[0]), k)
			node.rotation.y = yaw + float(task["turn"])
			var life := ValleyCampLife.under(node, host)
			var t0 := float(posmod(pseed, 97)) * 0.37
			life.add_swinger(rig, func(n: Node3D, t: float) -> void:
				(n as CrowdRig).set_pose(folk_pose(StringName(String(task["pose"])), t + t0, (n as CrowdRig).leg_drop_m, _look_yaw(n))))
		out.append(node)
	return out


## What one of a road party does while it waits on the road (cloud W looks): the merchant calls to the traveller, the
## carters and the broken cart's carter tend to the load and the wheel, the guards and the watch stand guard across the
## road a little turned, the priest stands with joined hands, the pilgrims look about. {pose, turn (rad)}.
static func folk_task(who: String, role: String, k: int) -> Dictionary:
	match who:
		"carter":
			if role == "merchant":
				return {"pose": "hawk", "turn": 0.15}
			return {"pose": "tend", "turn": 1.2 if k % 2 == 0 else -1.0}
		"caravan_guard", "road_watch":
			return {"pose": "guard", "turn": (0.25 if k % 2 == 0 else -0.3)}
		"pilgrim":
			return {"pose": "kneel" if role == "priest" else "idle_look", "turn": 0.0 if role == "priest" else (0.4 if k % 2 == 0 else -0.5)}
	return {"pose": "idle_look", "turn": 0.0}


## The pose of a road body at time `t`: the task's loop (ResidentPoses) over a breath and a slow shift of weight, the
## head turned `look` toward the traveller when near (clamped as the townsfolk's are).
static func folk_pose(kind: StringName, t: float, leg_drop: float, look: float) -> Dictionary:
	var p := {}
	p[&"torso"] = Vector3(deg_to_rad(1.5 * sin(t * 1.6)), deg_to_rad(3.0 * sin(t * 0.31)), 0.0)
	if kind != &"kneel":
		p[&"hips_offset"] = Vector3(0.025 * sin(t * 0.42), 0.0, 0.0)
	ResidentPoses.apply(p, kind, t, leg_drop)
	var h: Vector3 = p.get(&"head", Vector3.ZERO)
	p[&"head"] = Vector3(h.x, clampf(h.y + look, -deg_to_rad(70.0), deg_to_rad(70.0)), h.z)
	return p


## The head's turn toward the local player when within 8 m and in front (else 0).
func _look_yaw(n: Node3D) -> float:
	var pp: Variant = _player_pos()
	if not (pp is Vector3) or n == null or not n.is_inside_tree():
		return 0.0
	var to := (pp as Vector3) - n.global_position
	if Vector2(to.x, to.z).length() > 8.0:
		return 0.0
	var fwd := n.global_transform.basis.z
	var rel := wrapf(atan2(to.x, to.z) - atan2(fwd.x, fwd.z), -PI, PI)
	return clampf(rel, -deg_to_rad(70.0), deg_to_rad(70.0)) if absf(rel) < deg_to_rad(100.0) else 0.0


# ------------------------------------------------------------------ a party left standing is saved with the trip

## The slot's party, as plain data, in the trip's TRVL row (`road_party`): saved with the journey and put back on
## the road after a load (`_reconcile_saved`). Cleared from the row when the party is settled.
func _persist(slot: int) -> void:
	var p: Dictionary = pending.get(slot, {})
	var s := _session()
	if s == null:
		return
	var hist: Array = s.travel_history_by_slot.get(slot, [])
	if hist.is_empty() or not (hist.back() is Dictionary):
		return
	var row: Dictionary = hist.back()
	_rows_seen[slot] = row
	if p.is_empty() or String(p.get("stage", "")) == "done":
		row.erase("road_party")
		return
	var pos: Vector3 = p["pos"]
	var od: Vector3 = p.get("out", Vector3(-1.0, 0.0, 0.0))
	var t: Dictionary = p["trip"]
	var cv: Dictionary = p.get("caravan", {})
	var man: Dictionary = {}
	var man_v: Variant = cv.get("cargo_manifest", {})
	if man_v is Dictionary:
		for k: Variant in (man_v as Dictionary).keys():
			man[String(k)] = float((man_v as Dictionary)[k])
	var hp: Dictionary = {}
	for r: Dictionary in ((p.get("home_board", {}) as Dictionary).get("goods", []) as Array):
		hp[String(r["theme_id"])] = int(r["shop_buy_cp"])
	var news: Dictionary = t.get("news", {})
	row["road_party"] = {
		"kind": String(p["kind"]), "key": int(p["key"]), "pos": [pos.x, pos.y, pos.z], "out": [od.x, 0.0, od.z],
		"toll": int(p.get("toll", 0)), "lines": (p["lines"] as Array).duplicate(),
		"caravan": {} if cv.is_empty() else {"id": int(cv.get("id", 0)), "destination": int(cv.get("destination", 0)),
			"troops": int(cv.get("troops", 1)), "cargo_manifest": man},
		"home_prices": hp,
		"trip": {"to_id": int(t["to_id"]), "to_name": String(t["to_name"]), "from_name": String(t["from_name"]),
			"from_id": int(t.get("from_id", 0)), "date": String(t.get("date", "")), "hours": float(t.get("hours", 0.0)),
			"mode": String(t.get("mode", "road")), "tick_to": int(t.get("tick_to", 0)),
			"news": {"lead": String(news.get("lead", "")), "heard": _strings(news.get("heard", [])), "prices": _strings(news.get("prices", []))}},
	}


## After a load (the slot's last TRVL row is a new one this node has not written): the party in memory goes, and a
## party saved in the row stands on the road again when the slot is in the place it was met.
func _reconcile_saved(slot: int) -> void:
	var s := _session()
	if s == null or _world() == null:
		return
	var hist: Array = s.travel_history_by_slot.get(slot, [])
	var row: Variant = hist.back() if not hist.is_empty() else null
	var seen: Variant = _rows_seen.get(slot, null)
	if row == null and seen == null:
		return
	if row != null and seen != null and is_same(row, seen):
		return
	_rows_seen[slot] = row
	if pending.has(slot):
		_clear_party(slot)
		pending.erase(slot)
	if not (row is Dictionary):
		return
	var d: Variant = (row as Dictionary).get("road_party", {})
	if not (d is Dictionary) or (d as Dictionary).is_empty():
		return
	var sd: Dictionary = d
	var t: Dictionary = sd.get("trip", {})
	if int(t.get("to_id", -1)) != _here(slot) or String(sd.get("kind", "")) not in ENCOUNTER_KINDS:
		return
	var trip := {"to_id": int(t["to_id"]), "to_name": String(t.get("to_name", "")), "from_name": String(t.get("from_name", "")),
		"from_id": int(t.get("from_id", 0)), "date": String(t.get("date", "")), "hours": float(t.get("hours", 0.0)),
		"mode": String(t.get("mode", "road")), "tick_to": int(t.get("tick_to", 0)), "news": (t.get("news", {}) as Dictionary).duplicate(true)}
	var od := _v3(sd.get("out", []), Vector3(-1.0, 0.0, 0.0))
	_stage(slot, String(sd["kind"]), trip, {"at": _v3(sd.get("pos", []), Vector3.ZERO), "out": od}, sd)
	_toast(word("party_still_there"))


static func _v3(a: Variant, fallback: Vector3) -> Vector3:
	if a is Array and (a as Array).size() >= 3:
		return Vector3(float(a[0]), float(a[1]), float(a[2]))
	return fallback


static func _strings(a: Variant) -> Array:
	var out: Array = []
	if a is Array:
		for x: Variant in a:
			out.append(String(x))
	return out


static func _caravan_from_save(d: Variant) -> Dictionary:
	if not (d is Dictionary):
		return {}
	var cd: Dictionary = d
	var man: Dictionary = {}
	var man_v: Variant = cd.get("cargo_manifest", {})
	if man_v is Dictionary:
		for k: Variant in (man_v as Dictionary).keys():
			man[String(k)] = float((man_v as Dictionary)[k])
	return {"id": int(cd.get("id", 0)), "destination": int(cd.get("destination", 0)), "troops": int(cd.get("troops", 1)), "cargo_manifest": man}


static func _board_from_save(d: Variant) -> Dictionary:
	var rows: Array = []
	if d is Dictionary:
		for k: Variant in (d as Dictionary).keys():
			rows.append({"theme_id": String(k), "shop_buy_cp": int((d as Dictionary)[k])})
	return {"goods": rows}


func _prop_node(what: String, at: Vector3, yaw: float) -> Node3D:
	if DisplayServer.get_name() == "headless":
		return null
	var parts: Array = []
	if what == "cart_raided":
		parts = ValleyGroundedProps.parts_of("cart_raided")
	else:
		for a_v: Variant in ((AiVoxelModels.doc().get("assemblies", {}) as Dictionary).get(what, []) as Array):
			var a := a_v as Dictionary
			var aat: Array = a["at"]
			parts.append({"model": String(a["model"]), "xf": Transform3D(Basis.IDENTITY, Vector3(float(aat[0]), float(aat[1]), float(aat[2])) * ValleyGroundedProps.S)})
	var me := AiVoxelModels.merged(parts)
	if me == null:
		return null
	var mi := MeshInstance3D.new()
	mi.name = "RoadParty_" + what
	mi.mesh = me
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_transform = Transform3D(Basis(Vector3.UP, yaw), at)
	return mi


func _spawn_bandits(slot: int, at: Vector3, out_dir: Vector3, n: int) -> Array:
	var enc := _enc()
	var w := _world()
	var ids: Array = []
	if enc == null:
		return ids
	var bc := cfg("bandits")
	var side := Vector3(-out_dir.z, 0.0, out_dir.x)
	var ws := _session().world_seed if _session() != null else 1
	for k in n:
		var p := at + side * (float(k) - float(n - 1) * 0.5) * 2.2
		if w != null:
			p.y = w.ground_y_at(p.x, p.z)
		var sid := "road_toll_%d_%d" % [slot, k]
		var spec := {
			"id": sid, "display_name": "Road robber", "kind": "soldier", "faction": "outlaws", "role": &"guard", "gear_kit": &"outlaw",
			"archetype": "falchion" if k % 2 == 0 else "great_dane_axe", "material_tier": "iron", "shield_kind": "buckler" if k % 2 == 0 else "",
			"armor_type": "leather", "armor_dr": 0.10, "impact_material": "flesh",
			"hp": float(bc.get("hp", 70.0)), "poise": 30.0, "attack_damage": float(bc.get("attack_damage", 13.0)), "attack_poise": 14.0,
			"windup_sec": 0.5, "active_sec": 0.16, "recover_sec": 0.55, "move_speed": 3.0,
			"hostile": true, "pos": p, "patrol_points": [p], "person_seed": ws * 31 + slot * 7 + k, "loot_index": k % 3,
			"with_trail": false, "side": "b",
		}
		var f := enc.spawn_battle_fighter(spec)
		if f.is_empty():
			continue
		f["aggro"] = false
		f["state"] = "idle"
		f["yaw"] = atan2(-out_dir.x, -out_dir.z)
		var actor := f.get("actor") as EncounterActor
		if actor != null:
			actor.place(p, float(f["yaw"]))
		ids.append(sid)
	return ids


func _pick_caravan(to_id: int, slot: int) -> Dictionary:
	var s := _session()
	var best: Dictionary = {}
	for c: Variant in s.chronicle.call(&"view").call(&"get_active_caravans"):
		if not (c is Dictionary):
			continue
		var cd: Dictionary = c
		if int(cd.get("destination", 0)) == 0:
			continue   # idle or turned back: not on a road to anywhere
		if int(cd.get("destination", 0)) == to_id:
			return cd
		if best.is_empty() or int(cd.get("id", 0)) < int(best.get("id", 0)):
			best = cd
	if best.is_empty():
		best = {"id": 0, "destination": to_id, "troops": 1 + RealmRng.draw_int_range(s.world_seed, slot ^ to_id, RealmRng.STREAM_TRV_ENCOUNTER, STREAM_KEY_ROAD, 1, 0, 2)}
	return best


func _clear_party(slot: int) -> void:
	var p: Dictionary = pending.get(slot, {})
	if p.is_empty():
		return
	var enc := _enc()
	if enc != null:
		for id: Variant in (p.get("fighters", []) as Array):
			enc.remove_battle_fighter(String(id))
	var n: Variant = p.get("node", null)
	if n is Node and is_instance_valid(n):
		(n as Node).queue_free()
	for b: Variant in (p.get("bodies", []) as Array):
		if b is Node and is_instance_valid(b):
			(b as Node).queue_free()
	p["node"] = null
	p["fighters"] = []
	p["bodies"] = []


## The road card for the slot's party (open while it stands).
func open_road(slot: int) -> Dictionary:
	var p: Dictionary = pending.get(slot, {})
	if p.is_empty() or String(p["stage"]) != "open":
		return {"ok": false, "error": "nobody on the road"}
	var s := _session()
	var kind := String(p["kind"])
	var to := String(p["to_name"])
	var title := ""
	var body := ""
	var choices: Array[Dictionary] = []
	var facts: Array[Dictionary] = []
	match kind:
		"road_bandits":
			title = word("bandits_title")
			body = word("bandits_body", {"n": (p["fighters"] as Array).size(), "to": to, "toll": int(p["toll"])})
			choices = [
				{"id": "pay", "text": word("bandits_pay", {"toll": int(p["toll"])}), "hint": "", "enabled": purse_of(slot) >= int(p["toll"])},
				{"id": "fight", "text": word("bandits_fight"), "hint": "", "enabled": true},
				{"id": "flee", "text": word("bandits_flee"), "hint": "", "enabled": true},
			]
		"caravan_merchant":
			var cv: Dictionary = p["caravan"]
			var dest := s.settlement_name(int(cv.get("destination", 0)) if int(cv.get("destination", 0)) != 0 else int(p["to_id"]))
			var cargo := _top_cargo(cv)
			title = word("caravan_title")
			body = word("caravan_body", {"dest": dest, "guards": road_guards(cv),
				"cargo": word("caravan_cargo", {"good": cargo.replace("_", " ")}) if cargo != "" else word("caravan_cargo_none")})
			choices = [
				{"id": "escort", "text": word("caravan_escort", {"to": to, "fee": int(cfg("caravan").get("escort_fee_cp", 30))}), "hint": "", "enabled": true},
				{"id": "raid", "text": word("caravan_raid"), "hint": "", "enabled": true},
				{"id": "news", "text": word("caravan_news"), "hint": "", "enabled": true},
				{"id": "leave", "text": word("leave"), "hint": "", "enabled": true},
			]
		"patrol_watch":
			var bounty := int(s.surfaces.player_state(slot).get("bounty", 0))
			title = word("patrol_title")
			if bounty > 0:
				body = word("patrol_body_wanted", {"bounty": bounty})
				choices = [
					{"id": "pay", "text": word("patrol_pay", {"bounty": bounty}), "hint": "", "enabled": purse_of(slot) >= bounty},
					{"id": "refuse", "text": word("patrol_refuse"), "hint": "", "enabled": true},
				]
			else:
				body = word("patrol_body_clean")
				choices = [{"id": "ride", "text": word("patrol_ride"), "hint": "", "enabled": true}]
		"pilgrim_news":
			var alms := int(cfg("pilgrim").get("alms_cp", 5))
			title = word("pilgrim_title")
			body = word("pilgrim_body")
			choices = [
				{"id": "alms", "text": word("pilgrim_alms", {"alms": alms}), "hint": "", "enabled": purse_of(slot) >= alms},
				{"id": "listen", "text": word("pilgrim_listen"), "hint": "", "enabled": true},
			]
		"broken_wagon":
			title = word("wagon_title")
			body = word("wagon_body")
			choices = [
				{"id": "help", "text": word("wagon_help"), "hint": "", "enabled": true},
				{"id": "pick", "text": word("wagon_pick"), "hint": "", "enabled": true},
			]
	if not (p["lines"] as Array).is_empty():
		facts.append({"k": word("news_k_road"), "v": "\n".join(PackedStringArray(p["lines"]))})
	_present("road", slot, {"title": title, "subtitle": to, "body": body, "facts": facts, "choices": choices, "realm_material": "forge_iron"})
	return {"ok": true, "kind": kind}


static func _top_cargo(cv: Dictionary) -> String:
	var best := ""
	var q := 0.0
	var man: Variant = cv.get("cargo_manifest", {})
	if man is Dictionary:
		var keys := (man as Dictionary).keys()
		keys.sort()
		for k: Variant in keys:
			if float((man as Dictionary)[k]) > q:
				q = float((man as Dictionary)[k])
				best = String(k)
	return best


## Runs a road card choice for the slot's party. Returns the outcome.
func road_act(slot: int, choice: String) -> Dictionary:
	var p: Dictionary = pending.get(slot, {})
	if p.is_empty() or String(p["stage"]) != "open":
		close_card()
		return _done({"ok": false, "error": "nobody on the road"})
	var s := _session()
	var kind := String(p["kind"])
	var out := {"ok": true, "kind": kind, "choice": choice}
	var line := ""
	var finished := true
	match kind:
		"road_bandits":
			var toll := int(p["toll"])
			match choice:
				"pay":
					if not _pay(slot, &"road_toll", toll):
						line = word("bandits_cant_pay", {"toll": toll})
						finished = false
						out["ok"] = false
					else:
						line = word("bandits_paid", {"toll": toll})
						out["outcome"] = "paid_toll"
						out["paid_cp"] = toll
						_clear_party(slot)
				"fight":
					var enc := _enc()
					if enc != null:
						for id: Variant in (p["fighters"] as Array):
							var f: Dictionary = enc._targets_by_id.get(String(id), {})
							if not f.is_empty():
								f["aggro"] = true
					p["stage"] = "fight"
					out["outcome"] = "fight"
					close_card()
					_toast(word("bandits_fight_on"))
					return _done(out)
				"flee":
					var lost := purse_of(slot) * int(cfg("bandits").get("flee_loss_bp", 1000)) / 10000
					if lost > 0:
						_purse_move(slot, -lost)
					_wound(slot, int(cfg("bandits").get("flee_wound_hp", 10)))
					line = word("bandits_fled", {"lost": lost})
					out["outcome"] = "fled"
					out["lost_cp"] = lost
					_clear_party(slot)
				_:
					finished = false
		"caravan_merchant":
			var cv: Dictionary = p["caravan"]
			var cid := int(cv.get("id", 0))
			var dest_id := int(cv.get("destination", 0))
			if dest_id == 0:
				dest_id = int(p["to_id"])
			var dest := s.settlement_name(dest_id)
			match choice:
				"escort":
					var good_e := _top_cargo(cv)
					var before_e := _price_of(dest_id, good_e)
					var stock_e := _stock_of(dest_id, good_e)
					var fee := int(cfg("caravan").get("escort_fee_cp", 30))
					var deed := s.perform_deed(slot, "escort_caravan", {"caravan_id": cid, "advance_days": 0}) if cid != 0 else {}
					# The last mile in with the cart: the clock runs on, and the Chronicle takes the deed (a deed
					# lands at its next step), so the destination's market has the cart's goods on the arrival card.
					_advance_clock(int(cfg("caravan").get("escort_minutes", 60)))
					_purse_move(slot, fee)
					out["faction"] = _faction_deed(slot, "escort_caravan")
					out["chronicle_deed_ok"] = bool(deed.get("ok", false))
					out["outcome"] = "escorted"
					out["fee_cp"] = fee
					out["dest_price_before"] = before_e
					out["dest_price_after"] = _price_of(dest_id, good_e)
					out["dest_stock_before"] = stock_e
					out["dest_stock_after"] = _stock_of(dest_id, good_e)
					_market_moved(p, dest_id, good_e, out, "news_price_escorted")
					line = word("caravan_escorted", {"fee": fee})
				"raid":
					var before := _price_of(dest_id, _top_cargo(cv))
					var stock0 := _stock_of(dest_id, _top_cargo(cv))
					# The odds are against the guards standing with the cart on the road (the bodies drawn, bounded), and
					# the roll is this meeting's (the caravan and the hour it was met), not the caravan's for ever.
					var guards := road_guards(cv)
					var eco := ValleyEconomyBinding.of(host)
					var power := eco.caravans._raider_power(slot) if eco != null and eco.caravans != null else 1.0
					var odds := power / (power + float(guards))
					var roll := RealmRng.draw_f01(s.world_seed, cid ^ int(p["key"]) ^ (slot << 40), RealmRng.STREAM_TRV_ENCOUNTER, STREAM_KEY_ROAD, 2)
					var bounty := int(cfg("caravan").get("raid_bounty_cp", 60))
					_fine(slot, "valley_road", bounty, "falling on a caravan")
					out["faction"] = _faction_deed(slot, "raid_caravan")
					out["bounty_cp"] = bounty
					out["odds"] = snappedf(odds, 0.0001)
					out["roll"] = snappedf(roll, 0.0001)
					if roll < odds:
						var deed2 := s.perform_deed(slot, "raid_caravan", {"caravan_id": cid, "advance_days": 0}) if cid != 0 else {}
						# Stripping the cart takes its time; the Chronicle takes the raid at its next step, and the
						# destination's market feels it (its price on the arrival card).
						_advance_clock(int(cfg("caravan").get("raid_minutes", 60)))
						out["chronicle_deed_ok"] = bool(deed2.get("ok", false))
						var led: ItemLedger = s.m9_world.item_ledger if s.m9_world != null else null
						if led != null and led.is_slot_active(slot):
							out["loot"] = led.submit_command(slot, "add_loot_hoard", {"hoard_id": ValleyCaravanParties.RAID_HOARD,
								"lair_id": (cid if cid != 0 else int(p["key"])) & 0x7FFFFFFF, "biome": s.active_hamlet_biome(),
								"found_place": "a caravan on the road to %s" % String(p["to_name"])})
							if s.purse != null:
								s.purse.reconcile(slot)
						out["outcome"] = "plundered"
						out["dest_price_before"] = before
						out["dest_price_after"] = _price_of(dest_id, _top_cargo(cv))
						out["dest_stock_before"] = stock0
						out["dest_stock_after"] = _stock_of(dest_id, _top_cargo(cv))
						_market_moved(p, dest_id, _top_cargo(cv), out, "news_price_raided")
						line = word("caravan_plundered", {"bounty": bounty, "dest": dest})
					else:
						_wound(slot, int(cfg("caravan").get("raid_wound_hp", 12)) * guards)
						out["outcome"] = "repelled"
						line = word("caravan_repelled", {"bounty": bounty})
					_clear_party(slot)
				"news":
					var said := _market_line(dest_id, "caravan_said", "caravan_said_none", {"dest": dest})
					(p["lines"] as Array).append(said)
					out["outcome"] = "talked"
					finished = false
					line = said
				"leave":
					out["outcome"] = "passed"
					_clear_party(slot)
				_:
					finished = false
		"patrol_watch":
			match choice:
				"pay":
					var paid := _pay_fines(slot)
					if paid < 0:
						line = word("patrol_cant_pay", {"bounty": int(s.surfaces.player_state(slot).get("bounty", 0))})
						finished = false
						out["ok"] = false
					else:
						out["outcome"] = "paid_fines"
						out["paid_cp"] = paid
						line = word("patrol_paid", {"paid": paid})
				"refuse":
					var fid := _first_unpaid_fine(slot)
					if fid >= 0:
						s.surfaces.submit(slot, &"resist_fine", {"fine_id": fid})
						s.surfaces.flush()
					out["outcome"] = "refused"
					line = word("patrol_refused")
				"ride":
					out["faction"] = _faction_deed(slot, "escort_caravan")
					out["outcome"] = "rode_with_watch"
					line = word("patrol_rode")
				_:
					finished = false
		"pilgrim_news":
			match choice:
				"alms":
					var alms := int(cfg("pilgrim").get("alms_cp", 5))
					if _pay(slot, &"pilgrims", alms):
						out["outcome"] = "gave_alms"
						line = word("pilgrim_gave", {"alms": alms})
						(p["lines"] as Array).append(line)
						out["paid_cp"] = alms
					finished = false
				"listen":
					out["outcome"] = "listened"
					line = _pilgrim_news(slot, int(p["to_id"]))
				_:
					finished = false
		"broken_wagon":
			match choice:
				"help":
					var pay := int(cfg("wagon").get("help_pay_cp", 10))
					_advance_clock(int(cfg("wagon").get("help_minutes", 60)))
					_purse_move(slot, pay)
					out["faction"] = _faction_deed(slot, "escort_caravan")
					out["outcome"] = "helped"
					line = word("wagon_helped", {"pay": pay})
				"pick":
					var coin := int(cfg("wagon").get("pick_coin_cp", 15))
					_purse_move(slot, coin)
					line = word("wagon_picked", {"coin": coin})
					out["outcome"] = "picked"
					var seen := RealmRng.draw_int_range(s.world_seed, int(p["key"]) ^ slot, RealmRng.STREAM_TRV_ENCOUNTER, STREAM_KEY_ROAD, 3, 0, 9999) < int(cfg("wagon").get("seen_chance_bp", 5000))
					if seen:
						var fine := int(cfg("wagon").get("seen_fine_cp", 25))
						_fine(slot, "valley_road", fine, "robbing a broken cart")
						line += " " + word("wagon_seen", {"fine": fine})
						out["fine_cp"] = fine
					out["seen"] = seen
					_clear_party(slot)
				_:
					finished = false
	if not finished:
		if line != "" and not (p["lines"] as Array).has(line):
			(p["lines"] as Array).append(line)
		_persist(slot)
		open_road(slot)
		return _done(out)
	_finish(slot, String(out.get("outcome", choice)), line)
	return _done(out)


func _finish(slot: int, outcome: String, line: String) -> void:
	var p: Dictionary = pending.get(slot, {})
	if p.is_empty():
		return
	p["stage"] = "done"
	p["outcome"] = outcome
	_clear_party(slot)
	_note_trip(slot, {"encounter_outcome": outcome})
	_persist(slot)
	if line != "":
		_journal(slot, word(String(p["kind"]).replace("road_bandits", "bandits").replace("caravan_merchant", "caravan").replace("patrol_watch", "patrol").replace("pilgrim_news", "pilgrim").replace("broken_wagon", "wagon") + "_title"), line)
	_present_news(slot, p["trip"] as Dictionary, word("news_road_line", {"line": line}) if line != "" else "")
	pending.erase(slot)


## What the caravan's fate did to its destination's market, for the News on arrival card: the cart's good's price
## now against before (first among the market lines), and the dearest/cheapest comparison drawn again.
## Where the price cannot move (it already sits at the market's ceiling or floor) the stores the cart took away or
## brought in are named instead.
func _market_moved(p: Dictionary, dest_id: int, good: String, out: Dictionary, key: String) -> void:
	var trip: Dictionary = p["trip"]
	var news: Dictionary = trip.get("news", {})
	var lines: Array = []
	var before := int(out.get("dest_price_before", 0))
	var after := int(out.get("dest_price_after", 0))
	var s0 := roundi(float(out.get("dest_stock_before", 0.0)))
	var s1 := roundi(float(out.get("dest_stock_after", 0.0)))
	if good != "" and before > 0:
		var k := key
		if after == before:
			k = "news_price_same" if s0 == s1 else ("news_stock_fell" if s1 < s0 else "news_stock_rose")
			if s0 == s1 and key == "news_price_raided" and _ratio_of(dest_id, good) >= 3.95:
				k = "news_price_capped"
		lines.append(word(k, {"good": ValleySurfaces.display_name(StringName(good)).to_lower(),
			"dest": _session().settlement_name(dest_id), "before": before, "after": after, "s0": s0, "s1": s1}))
	var hb: Dictionary = p.get("home_board", {})
	if not (hb.get("goods", []) as Array).is_empty():
		lines.append_array(_price_lines(trip, hb))
	else:
		lines.append_array(news.get("prices", []) as Array)
	news["prices"] = lines
	trip["news"] = news


func _ratio_of(sid: int, good: String) -> float:
	for r: Dictionary in (_session().price_board(sid).get("goods", []) as Array):
		if String(r["theme_id"]) == good:
			return float(r.get("index_ratio", 1.0))
	return 1.0


func _stock_of(sid: int, good: String) -> float:
	if good == "":
		return 0.0
	for r: Dictionary in (_session().price_board(sid).get("goods", []) as Array):
		if String(r["theme_id"]) == good:
			return float(r.get("stock", 0.0))
	return 0.0


func _price_of(sid: int, good: String) -> int:
	if good == "":
		return 0
	for r: Dictionary in (_session().price_board(sid).get("goods", []) as Array):
		if String(r["theme_id"]) == good:
			return int(r["shop_buy_cp"])
	return 0


func _market_line(sid: int, key: String, none_key: String, args: Dictionary) -> String:
	for r: Dictionary in (_session().price_board(sid).get("goods", []) as Array):
		if String(r.get("band", "fair")) in ["dear", "scarce", "cheap", "glut"]:
			var a := args.duplicate()
			a.merge({"good": String(r["label"]).to_lower(), "band": String(r["band"]), "price": int(r["shop_buy_cp"])}, true)
			return word(key, a)
	return word(none_key, args)


func _pilgrim_news(slot: int, to_id: int) -> String:
	var lines: Array[String] = []
	for d: Dictionary in destinations(slot):
		if int(d["settlement_id"]) == to_id:
			continue
		var l := _market_line(int(d["settlement_id"]), "pilgrim_said", "", {"place": String(d["name"])})
		if l != "":
			lines.append(l)
		if lines.size() >= 2:
			break
	return " ".join(PackedStringArray(lines)) if not lines.is_empty() else word("pilgrim_said_none")


func _first_unpaid_fine(slot: int) -> int:
	var st := _session().surfaces.player_state(slot)
	for f: Variant in (st.get("fines", []) as Array):
		if f is Dictionary and not bool((f as Dictionary).get("paid", false)):
			return int((f as Dictionary).get("id", -1))
	return -1


## Pays every unpaid fine of the slot (ValleySurfaces `pay`). The sum paid, or -1 when the purse cannot.
func _pay_fines(slot: int) -> int:
	var s := _session()
	var bounty := int(s.surfaces.player_state(slot).get("bounty", 0))
	if purse_of(slot) < bounty:
		return -1
	var paid := 0
	for f: Variant in (s.surfaces.player_state(slot).get("fines", []) as Array):
		if f is Dictionary and not bool((f as Dictionary).get("paid", false)):
			if s.surfaces.submit(slot, &"pay", {"kind": &"fine", "fine_id": int((f as Dictionary)["id"])}) == "":
				paid += int((f as Dictionary).get("amount", 0))
	s.surfaces.flush()
	if s.purse != null:
		s.purse.reconcile(slot)
	return paid


## The fight on the road: done when the men are down (their purses are the reward), or when the slot got clear.
func _tick_fight(slot: int) -> void:
	var p: Dictionary = pending.get(slot, {})
	if p.is_empty() or String(p["stage"]) != "fight":
		return
	var enc := _enc()
	var alive := 0
	if enc != null:
		for id: Variant in (p["fighters"] as Array):
			var f: Dictionary = enc._targets_by_id.get(String(id), {})
			if not f.is_empty() and bool(f.get("alive", false)):
				alive += 1
	if alive == 0:
		var reward := int(cfg("bandits").get("reward_cp", 25))
		_purse_move(slot, reward)
		_faction_deed(slot, "escort_caravan")
		last_outcome = {"ok": true, "kind": "road_bandits", "outcome": "won", "reward_cp": reward}
		p["fighters"] = []
		_finish(slot, "won", word("bandits_won", {"reward": reward}))
		return
	var pp: Variant = _player_pos()
	if pp is Vector3:
		var at: Vector3 = p["pos"]
		if Vector2((pp as Vector3).x - at.x, (pp as Vector3).z - at.z).length() > float(cfg("bandits").get("give_up_m", 45.0)):
			last_outcome = {"ok": true, "kind": "road_bandits", "outcome": "escaped"}
			_finish(slot, "escaped", word("bandits_gave_up"))


## The road party standing for the slot ({} when none): {kind, stage, pos, fighters}.
func party_of(slot: int) -> Dictionary:
	var p: Dictionary = pending.get(slot, {})
	if p.is_empty():
		return {}
	return {"kind": String(p["kind"]), "stage": String(p["stage"]), "pos": p["pos"], "fighters": (p["fighters"] as Array).duplicate(),
		"toll": int(p.get("toll", 0)), "caravan_id": int((p.get("caravan", {}) as Dictionary).get("id", 0)), "bodies": bodies_of(slot),
		"key": int(p.get("key", 0)), "lines": (p["lines"] as Array).duplicate()}


## The party's people standing on the road: [{who, role, pos, rig: drawn}] (the bandits are fighters, not here).
func bodies_of(slot: int) -> Array:
	var out: Array = []
	for b: Variant in ((pending.get(slot, {}) as Dictionary).get("bodies", []) as Array):
		if b is Node3D and is_instance_valid(b) and not (b as Node3D).is_queued_for_deletion():
			var n := b as Node3D
			out.append({"who": String(n.get_meta(&"who", "")), "role": String(n.get_meta(&"role", "")), "pos": n.global_position,
				"rig": n.get_node_or_null(^"Rig") != null})
	return out


# ------------------------------------------------------------------ the counting house

func _m8() -> M8Session:
	var s := _session()
	if s == null:
		return null
	s.ensure_hub_models(local_slot())
	return s.hub_m8


## The settlement whose counting house / landing the slot stands at: where the slot is, or, with the region on
## (one world, the places stand in the built hamlet only), the built hamlet's.
func place_sid(slot: int) -> int:
	var w := _world()
	var s := _session()
	if w != null and w.region != null and s != null and w.built_hamlet_idx >= 0 and w.built_hamlet_idx < s.valley_map.hamlets.size():
		return int((s.valley_map.hamlets[w.built_hamlet_idx] as Dictionary)["settlement_id"])
	return _here(slot)


func branch_info(slot: int) -> Dictionary:
	var m8 := _m8()
	var sid := place_sid(slot)
	if m8 == null or not m8.world.settlements.has(sid):
		return {"has": false, "sid": sid}
	return {"has": bool((m8.world.settlements[sid] as Dictionary).get("has_counting_house", false)), "sid": sid}


func bank_state(slot: int) -> Dictionary:
	var m8 := _m8()
	if m8 == null:
		return {}
	var bs := m8.civic.get_slot_bank_state(slot)
	var letters: Array[Dictionary] = []
	for lid: Variant in m8.civic.letters_of_credit.keys():
		var loc: Dictionary = m8.civic.letters_of_credit[lid]
		if int(loc["owner_slot"]) == slot and not bool(loc["redeemed"]):
			letters.append(loc.duplicate())
	letters.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	var loans: Array[Dictionary] = []
	for l: Variant in (bs.get("loans", []) as Array):
		loans.append((l as Dictionary).duplicate())
	var deps: Dictionary = bs.get("deposits_by_branch", {})
	return {"deposit_here": float(deps.get(place_sid(slot), 0.0)), "letters": letters, "loans": loans,
		"bounty": m8.civic.get_slot_total_bounty(slot), "debts": (bs.get("debt_situations", []) as Array).size()}


func open_bank(slot: int) -> Dictionary:
	return _present_bank(slot, {})


func _present_bank(slot: int, notice: Dictionary) -> Dictionary:
	var s := _session()
	var bi := branch_info(slot)
	var place := s.settlement_name(int(bi.get("sid", 0)))
	var facts: Array[Dictionary] = [{"k": word("bank_k_purse"), "v": "%d cp" % purse_of(slot)}]
	var choices: Array[Dictionary] = []
	if not bool(bi.get("has", false)):
		var near: Array[String] = []
		var m8 := _m8()
		for d: Dictionary in destinations(slot):
			if m8 != null and m8.world.settlements.has(int(d["settlement_id"])) and bool((m8.world.settlements[int(d["settlement_id"])] as Dictionary).get("has_counting_house", false)):
				near.append(String(d["name"]))
		choices.append({"id": "leave", "text": word("leave"), "hint": "", "enabled": true})
		return _present("bank", slot, {"title": word("bank_none_title"), "subtitle": place, "body": word("bank_none_body", {"place": place, "near": ", ".join(PackedStringArray(near))}),
			"facts": facts, "choices": choices, "notice": notice, "realm_material": "forge_iron"})
	var st := bank_state(slot)
	var bc := cfg("bank")
	var dep := int(floor(float(st.get("deposit_here", 0.0))))
	facts.append({"k": word("bank_k_deposit"), "v": "%d cp" % dep})
	var lv: Array[String] = []
	for l: Dictionary in (st.get("letters", []) as Array):
		lv.append(word("bank_v_letter", {"id": int(l["id"]), "net": int(l["net_payout"]), "issuer": s.settlement_name(int(l["issuer_branch_id"]))}))
	if not lv.is_empty():
		facts.append({"k": word("bank_k_letters"), "v": "\n".join(PackedStringArray(lv))})
	var active_loan: Dictionary = {}
	var lo: Array[String] = []
	for l: Dictionary in (st.get("loans", []) as Array):
		if String(l["status"]) == "active":
			active_loan = l
		if String(l["status"]) != "repaid":
			lo.append(word("bank_v_loan", {"id": int(l["loan_id"]), "balance": int(ceil(float(l["balance"]))), "due": int(l["due_day"]), "status": String(l["status"])}))
	if not lo.is_empty():
		facts.append({"k": word("bank_k_loans"), "v": "\n".join(PackedStringArray(lo))})
	if int(st.get("bounty", 0)) > 0:
		facts.append({"k": word("bank_k_bounty"), "v": "%d cp" % int(st["bounty"])})
	var purse := purse_of(slot)
	for k: String in ["deposit_small_cp", "deposit_large_cp"]:
		var amt := int(bc.get(k, 50))
		choices.append({"id": "bank_dep_%d" % amt, "text": word("bank_deposit", {"amount": amt}), "hint": "", "enabled": purse >= amt})
	var ws := int(bc.get("withdraw_small_cp", 50))
	choices.append({"id": "bank_wd_%d" % ws, "text": word("bank_withdraw", {"amount": ws}), "hint": "", "enabled": dep >= ws})
	if dep > 0 and dep != ws:
		choices.append({"id": "bank_wd_%d" % dep, "text": word("bank_withdraw_all", {"amount": dep}), "hint": "", "enabled": true})
	var face := int(bc.get("loc_face_cp", 100))
	choices.append({"id": "bank_loc", "text": word("bank_loc", {"face": face, "fee": maxi(1, roundi(float(face) * M8EconomySiege.LOC_FEE_RATE))}), "hint": "", "enabled": dep >= face})
	for l: Dictionary in (st.get("letters", []) as Array):
		choices.append({"id": "bank_redeem_%d" % int(l["id"]), "text": word("bank_redeem", {"id": int(l["id"]), "net": int(l["net_payout"])}), "hint": "", "enabled": true})
	if active_loan.is_empty():
		choices.append({"id": "bank_loan", "text": word("bank_loan", {"principal": int(bc.get("loan_principal_cp", 200)), "days": int(bc.get("loan_term_days", 7))}),
			"hint": word("bank_loan_hint"), "enabled": int(st.get("debts", 0)) == 0})
	else:
		var owed := int(ceil(float(active_loan["balance"])))
		var amt2 := mini(owed, int(bc.get("repay_step_cp", 100)))
		choices.append({"id": "bank_repay_%d_%d" % [int(active_loan["loan_id"]), amt2], "text": word("bank_repay", {"amount": amt2, "id": int(active_loan["loan_id"])}), "hint": "", "enabled": purse >= amt2})
	choices.append({"id": "leave", "text": word("leave"), "hint": "", "enabled": true})
	return _present("bank", slot, {"title": word("bank_title", {"place": place}), "subtitle": place, "body": word("bank_body"),
		"facts": facts, "choices": choices, "notice": notice, "realm_material": "forge_iron"})


## Runs a counting-house choice over the CommandBus for the slot.
func bank_act(slot: int, choice: String) -> Dictionary:
	var s := _session()
	var bi := branch_info(slot)
	if not bool(bi.get("has", false)):
		return _done({"ok": false, "error": "no branch", "text": word("bank_refused", {"why": "no branch"})})
	var sid := int(bi["sid"])
	var bc := cfg("bank")
	var op := &""
	var args := {}
	var parts := choice.split("_")
	if choice.begins_with("bank_dep_"):
		op = &"bank_deposit"
		args = {"branch_id": sid, "amount": int(parts[2])}
	elif choice.begins_with("bank_wd_"):
		op = &"bank_withdraw"
		args = {"branch_id": sid, "amount": int(parts[2])}
	elif choice == "bank_loc":
		op = &"bank_issue_loc"
		args = {"branch_id": sid, "face_value": int(bc.get("loc_face_cp", 100)), "from_deposit": true}
	elif choice.begins_with("bank_redeem_"):
		op = &"bank_redeem_loc"
		args = {"branch_id": sid, "loc_id": int(parts[2])}
	elif choice == "bank_loan":
		op = &"bank_loan"
		args = {"branch_id": sid, "principal": int(bc.get("loan_principal_cp", 200)), "term_days": int(bc.get("loan_term_days", 7)), "collateral_value": 0}
	elif choice.begins_with("bank_repay_"):
		op = &"bank_repay"
		args = {"loan_id": int(parts[2]), "amount": int(parts[3])}
	else:
		return _done({"ok": false, "error": "unknown choice"})
	var r := s.submit_sim_command(slot, op, args)
	var ok := bool(r.get("ok", false))
	var text := word("bank_done") if ok else word("bank_refused", {"why": String(r.get("error", ""))})
	if ok:
		_journal(slot, word("bank_title", {"place": s.settlement_name(sid)}), "%s: %s" % [String(op), JSON.stringify(args)])
	return _done({"ok": ok, "op": String(op), "args": args, "result": r.get("result", {}), "text": text, "error": String(r.get("error", ""))})


## A loan gone past its day (M8 debt situation) becomes a fine on the slot's name (the watch then wants it).
func check_defaults(slot: int) -> int:
	var s := _session()
	if s == null or s.hub_m8 == null or s.hub_m8.civic == null:
		return 0
	var bs := s.hub_m8.civic.get_slot_bank_state(slot)
	var debts: Array = bs.get("debt_situations", [])
	if not _debts_seen.has(slot):
		_debts_seen[slot] = debts.size() if s.surfaces.has_player(slot) and _had_fine_for(slot, debts) else 0
	var seen := int(_debts_seen[slot])
	var posted := 0
	for i in range(seen, debts.size()):
		var d: Dictionary = debts[i]
		var amt := int(d.get("bounty_coin", 0))
		if _fine(slot, String(cfg("bank").get("default_jurisdiction", "counting_house")), amt, "loan #%d in default" % int(d.get("loan_id", 0))):
			posted += 1
			_toast(word("bank_default", {"place": s.settlement_name(int(d.get("branch_id", 0))), "bounty": amt}))
	_debts_seen[slot] = debts.size()
	return posted


## True when the slot's fines already carry its debts (a loaded journey): no second fine for them.
func _had_fine_for(slot: int, debts: Array) -> bool:
	if debts.is_empty():
		return true
	var st := _session().surfaces.player_state(slot)
	var jur := String(cfg("bank").get("default_jurisdiction", "counting_house"))
	var n := 0
	for f: Variant in (st.get("fines", []) as Array):
		if f is Dictionary and String((f as Dictionary).get("jurisdiction", "")) == jur:
			n += 1
	return n >= debts.size()


# ------------------------------------------------------------------ the ferry

func _ferry_ends() -> Array[int]:
	var s := _session()
	var fc := cfg("ferry")
	var a := -1
	var b := -1
	for i in s.valley_map.hamlets.size():
		var k := String((s.valley_map.hamlets[i] as Dictionary).get("key", ""))
		if k == String(fc.get("home_hamlet", "hub_meadow")):
			a = i
		elif k == String(fc.get("dest_hamlet", "west_lakeland")):
			b = i
	# Region on (REALM_REGION=1) the country's hamlets are the region plan's, not the valley's named slots: the
	# landing stays the hub's, and the boat crosses to the nearest other hamlet in the open country.
	if a < 0 and not s.valley_map.hamlets.is_empty():
		a = 0
	var w := _world()
	if b < 0 and w != null and w.region != null:
		var best_km := INF
		for i in s.valley_map.hamlets.size():
			if i == a or not w.hamlet_in_country(i):
				continue
			var plan := s.plan_settlement_travel(local_slot(), int((s.valley_map.hamlets[i] as Dictionary)["settlement_id"]), "trot")
			if bool(plan.get("ok", false)) and float(plan["distance_km"]) < best_km:
				best_km = float(plan["distance_km"])
				b = i
	return [a, b]


## Whether the crossing runs now for the slot: {open, why, fare, hours, dest_idx, dest}.
func ferry_status(slot: int) -> Dictionary:
	var s := _session()
	var fc := cfg("ferry")
	var ends := _ferry_ends()
	if ends[0] < 0 or ends[1] < 0:
		return {"open": false, "why": "no crossing"}
	var cur := int(host.get(&"_hamlet_idx")) if host != null else 0
	var w := _world()
	if w != null and w.region != null:
		cur = w.built_hamlet_idx   # region on: the landing stands in the built hamlet only
	var dest_idx := ends[1] if cur != ends[1] else ends[0]
	var dsid := int((s.valley_map.hamlets[dest_idx] as Dictionary)["settlement_id"])
	var plan := s.plan_settlement_travel(slot, dsid, "trot")
	var hours := maxf(0.5, snappedf(float(plan.get("travel_hours", 2.0)) * float(int(fc.get("hours_bp", 5000))) / 10000.0, 0.5))
	var out := {"open": true, "why": "", "fare": int(fc.get("fare_cp", 12)), "hours": hours, "dest_idx": dest_idx, "dest": s.settlement_name(dsid)}
	var hour := posmod(int(s.chronicle.call(&"get_tick")), 1440) / 60
	if hour < int(fc.get("open_hour", 6)) or hour >= int(fc.get("close_hour", 20)):
		out["open"] = false
		out["why"] = word("ferry_closed_night", {"open": int(fc.get("open_hour", 6)), "close": int(fc.get("close_hour", 20))})
	var wx := String(s.weather_sim.weather_state) if s.weather_sim != null else "clear"
	if wx in (fc.get("closed_weather", []) as Array):
		out["open"] = false
		out["why"] = word("ferry_closed_weather", {"weather": wx})
	if not bool(plan.get("ok", false)):
		out["open"] = false
		out["why"] = String(plan.get("error", ""))
	return out


func open_ferry(slot: int) -> Dictionary:
	var fs := ferry_status(slot)
	if not fs.has("fare"):
		return {"ok": false, "error": String(fs.get("why", ""))}
	var open := bool(fs["open"])
	var facts: Array[Dictionary] = [
		{"k": word("ferry_k_fare"), "v": "%d cp" % int(fs["fare"])},
		{"k": word("ferry_k_today"), "v": word("ferry_open") if open else String(fs["why"])},
		{"k": word("bank_k_purse"), "v": "%d cp" % purse_of(slot)},
	]
	_present("ferry", slot, {"title": word("ferry_title"), "subtitle": String(fs["dest"]),
		"body": word("ferry_body", {"dest": String(fs["dest"]), "hours": fs["hours"]}), "facts": facts,
		"choices": [
			{"id": "ferry_cross", "text": word("ferry_cross", {"fare": int(fs["fare"]), "dest": String(fs["dest"])}), "hint": "",
				"enabled": open and purse_of(slot) >= int(fs["fare"])},
			{"id": "leave", "text": word("leave"), "hint": "", "enabled": true}],
		"realm_material": "forge_iron"})
	return {"ok": true, "status": fs}


func ferry_cross(slot: int) -> Dictionary:
	var fs := ferry_status(slot)
	if not bool(fs.get("open", false)):
		return _done({"ok": false, "error": String(fs.get("why", ""))})
	return travel(slot, int(fs["dest_idx"]), "ferry")


func _done(out: Dictionary) -> Dictionary:
	last_outcome = out.duplicate(true)
	if not bool(out.get("ok", true)) and String(out.get("error", "")) != "":
		_toast(String(out["error"]))
	return out
