class_name ValleyCaravanParties
extends RefCounted
## WS7 / Q5: the carts on the valley roads are the Chronicle's caravans (M4: "caravans as Parties you can meet,
## escort or raid"). RoadTraffic owns where each cart is (a pure function of the valley time); this class binds
## each cart to one of the Chronicle's in-transit caravan Parties and keeps what each player slot has done with
## it. It draws nothing: the cart is the real AI cart, and the interaction card is the shared one.
##
##   meet   - the carters stop and talk: the Party's house, cargo, destination and that market's price board.
##   escort - walk beside the cart while it rolls ESCORT_DISTANCE_M; stay within ESCORT_NEAR_M. Leaving it by
##            more than ESCORT_LOST_M abandons the escort. Done: the Chronicle's DEED_ESCORT_CARAVAN, a fee into
##            the purse, standing with the road watch and the guild.
##   raid   - fall on the cart. The guards (the Party's troops) are weighed against the raider's strength with a
##            seeded draw: plundered (the Chronicle's DEED_RAID_CARAVAN, spoils rolled through LootRoller's
##            "caravan_wreck" hoard into the item ledger, a bounty from the guards who saw it) or repelled (wounds,
##            the bounty anyway, nothing taken).
## Per player slot; no singletons. Deterministic: outcomes depend on the world seed, the Party and the slot.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const ESCORT_DISTANCE_M := 90.0
const ESCORT_NEAR_M := 18.0
const ESCORT_LOST_M := 70.0
const MEET_RADIUS_M := 6.0
const ESCORT_FEE_CP := 30
const RAID_BOUNTY_CP := 60
const RAID_WOUND_HP := 12
const RAID_HOARD := "caravan_wreck"
const CART_TYPES: Array[String] = ["cart"]
const GUILD_FACTIONS: Array[String] = ["free_guild", "hearth_watch"]

var session: ValleySession = null
## Callable() -> Array of {id, type, pos: Vector3, s: float, road, wagon, names}; RoadTraffic.roster() in play.
var roster_provider: Callable = Callable()
var world_seed: int = 1
## Lane M: ETA against the Chronicle clock (ValleyEconomyNews.caravan_eta); null = no ETA shown.
var eta_source: RefCounted = null

var _state: Dictionary = {}        # traffic_id -> {status, met_by: {slot: true}, raided_by, escorted_by}
var _escorts: Dictionary = {}      # player_slot -> {traffic_id, progress_m, last_s, started_tick}
var last_outcome: Dictionary = {}


func _init(p_session: ValleySession = null, p_roster: Callable = Callable()) -> void:
	bind(p_session, p_roster)


func bind(p_session: ValleySession, p_roster: Callable) -> void:
	var _qt := ValleyLife.QB()
	bind_q68(p_session, p_roster)
	ValleyLife.QE("valley_caravan_parties.bind", _qt)


func bind_q68(p_session: ValleySession, p_roster: Callable) -> void:
	session = p_session
	roster_provider = p_roster
	if session != null:
		world_seed = session.world_seed


# ------------------------------------------------------------------ the parties

func _roster() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _roster_q68()
	ValleyLife.QE("valley_caravan_parties._roster", _qt)
	return _qr


func _roster_q68() -> Array:
	if not roster_provider.is_valid():
		return []
	var r: Variant = roster_provider.call()
	return r if r is Array else []


func _chronicle_caravans() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _chronicle_caravans_q68()
	ValleyLife.QE("valley_caravan_parties._chronicle_caravans", _qt)
	return _qr


func _chronicle_caravans_q68() -> Array:
	if session == null or session.chronicle == null:
		return []
	var out: Array = []
	for c: Variant in session.chronicle.call(&"view").call(&"get_active_caravans"):
		if c is Dictionary and int((c as Dictionary).get("destination", 0)) != 0:
			out.append(c)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	return out


## Every cart on the roads as a Party record (sorted by traffic id). Carts beyond the Chronicle's in-transit
## caravans are local carters (caravan_id 0): they can be met, escorted and raided, with no Chronicle deed.
func parties() -> Array[Dictionary]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Dictionary] = parties_q68()
	ValleyLife.QE("valley_caravan_parties.parties", _qt)
	return _qr


func parties_q68() -> Array[Dictionary]:
	var carts: Array = []
	for g: Variant in _roster():
		if g is Dictionary and String((g as Dictionary).get("type", "")) in CART_TYPES:
			carts.append(g)
	carts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	# A cart keeps the Party it was first bound to (a raided caravan leaves the in-transit list, but its cart is
	# still the cart that was raided); unbound carts take the next in-transit caravans nobody holds.
	var cvs := _chronicle_caravans()
	var by_id: Dictionary = {}
	for c: Dictionary in cvs:
		by_id[int(c["id"])] = c
	var held: Dictionary = {}
	for g: Dictionary in carts:
		var bound := int((_state.get(int(g["id"]), {}) as Dictionary).get("caravan_id", -1))
		if bound > 0:
			held[bound] = true
	var free: Array = []
	for c: Dictionary in cvs:
		if not held.has(int(c["id"])):
			free.append(c)
	var out: Array[Dictionary] = []
	for i in carts.size():
		var g: Dictionary = carts[i]
		var tid := int(g["id"])
		var st := _st(tid)
		var cv: Dictionary = {}
		var bound := int(st.get("caravan_id", -1))
		if bound > 0:
			cv = by_id.get(bound, {})
			if cv.is_empty() and session != null and session.chronicle != null:
				cv = session.chronicle.call(&"view").call(&"party", bound)
		elif bound < 0:
			if not free.is_empty():
				cv = free.pop_front()
			st["caravan_id"] = int(cv.get("id", 0))
		out.append({
			"traffic_id": tid,
			"caravan_id": int(st.get("caravan_id", 0)),
			"pos": g.get("pos", Vector3.ZERO),
			"s": float(g.get("s", 0.0)),
			"road": String(g.get("road", "")),
			"wagon": bool(g.get("wagon", false)),
			"carters": (g.get("names", []) as Array).duplicate(),
			"destination": int(cv.get("destination", 0)),
			"origin": int(cv.get("origin", 0)),
			"troops": int(cv.get("troops", 0)) if not cv.is_empty() else _local_guards(tid),
			"cargo": _cargo_lines(cv),
			"status": String(st.get("status", "on_road")),
			# Lane M: the Party's schedule (Chronicle ticks) and its ETA ("due in 1 day 4 hours" / "overdue by 5 hours").
			"order": String(cv.get("status", "")),
			"depart": int(cv.get("depart", 0)),
			"arrive": int(cv.get("arrive", 0)),
			"eta_text": String(_eta(cv).get("text", "")),
			"overdue": bool(_eta(cv).get("overdue", false)),
		})
	return out


func _eta(cv: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _eta_q68(cv)
	ValleyLife.QE("valley_caravan_parties._eta", _qt)
	return _qr


func _eta_q68(cv: Dictionary) -> Dictionary:
	if cv.is_empty() or eta_source == null:
		return {}
	return eta_source.call(&"caravan_eta", cv)


func get_party(traffic_id: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = get_party_q68(traffic_id)
	ValleyLife.QE("valley_caravan_parties.get_party", _qt)
	return _qr


func get_party_q68(traffic_id: int) -> Dictionary:
	for p: Dictionary in parties():
		if int(p["traffic_id"]) == traffic_id:
			return p
	return {}


## The nearest cart within `radius_m` of `pos` (on the ground plane), or {}.
## Only a cart that stands where the player sees it can be met: one rolling on the road, or a raided cart's wreck by
## the verge (ValleyGroundedProps.fix_roster marks it `wreck`). A camped cart (RoadTraffic `moving` false, off the
## hour's moving share) is not drawn and not placed, so its `pos` is stale, or the origin (the village green) when it
## has camped since the valley loaded, and it must not answer the key there.
func nearest(pos: Vector3, radius_m: float = MEET_RADIUS_M) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = nearest_q68(pos, radius_m)
	ValleyLife.QE("valley_caravan_parties.nearest", _qt)
	return _qr


func nearest_q68(pos: Vector3, radius_m: float = MEET_RADIUS_M) -> Dictionary:
	var best: Dictionary = {}
	var best_d := radius_m
	var on_road: Dictionary = {}
	for g: Variant in _roster():
		if g is Dictionary and (bool((g as Dictionary).get("moving", true)) or bool((g as Dictionary).get("wreck", false))):
			on_road[int((g as Dictionary).get("id", 0))] = true
	for p: Dictionary in parties():
		if not on_road.has(int(p["traffic_id"])):
			continue
		var cp: Vector3 = p["pos"]
		var d := Vector2(cp.x - pos.x, cp.z - pos.z).length()
		if d <= best_d:
			best_d = d
			best = p
			best["distance_m"] = d
	return best


func _local_guards(traffic_id: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _local_guards_q68(traffic_id)
	ValleyLife.QE("valley_caravan_parties._local_guards", _qt)
	return _qr


func _local_guards_q68(traffic_id: int) -> int:
	return RealmRng.draw_int_range(world_seed, traffic_id, RealmRng.STREAM_ECO_CARAVAN, 21, 0, 1, 3)


static func _cargo_lines(cv: Dictionary) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _cargo_lines_q68(cv)
	ValleyLife.QE("valley_caravan_parties._cargo_lines", _qt)
	return _qr


static func _cargo_lines_q68(cv: Dictionary) -> Array:
	var lines: Array = []
	var man: Variant = cv.get("cargo_manifest", {})
	if man is Dictionary:
		var keys := (man as Dictionary).keys()
		keys.sort()
		for k: Variant in keys:
			var q := float((man as Dictionary)[k])
			if q > 0.0:
				lines.append({"good": String(k), "qty": snappedf(q, 0.01)})
	return lines


func _place_name(sid: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _place_name_q68(sid)
	ValleyLife.QE("valley_caravan_parties._place_name", _qt)
	return _qr


func _place_name_q68(sid: int) -> String:
	if session == null or sid == 0:
		return ScreenWords.w("valley.caravan_parties.the_next_market")
	return session.settlement_name(sid)


# ------------------------------------------------------------------ meet

func meet(slot: int, traffic_id: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = meet_q68(slot, traffic_id)
	ValleyLife.QE("valley_caravan_parties.meet", _qt)
	return _qr


func meet_q68(slot: int, traffic_id: int) -> Dictionary:
	var p := get_party(traffic_id)
	if p.is_empty():
		return _done({"ok": false, "error": "no cart %d on the roads" % traffic_id})
	var st := _st(traffic_id)
	(st["met_by"] as Dictionary)[str(slot)] = true
	var dest := int(p["destination"])
	var news: Array[String] = []
	var cargo: Array = p["cargo"]
	if not cargo.is_empty():
		var top: Dictionary = cargo[0]
		for c: Dictionary in cargo:
			if float(c["qty"]) > float(top["qty"]):
				top = c
		news.append(ScreenWords.w("valley.caravan_parties.the_cart_rides_heavy_with_bound", {"good": String(top["good"]).replace("_", " "), "place_name": _place_name(dest)}))
	else:
		news.append(ScreenWords.w("valley.caravan_parties.the_carters_are_hauling_odds", {"place_name": _place_name(dest)}))
	if session != null and dest != 0:
		var pb := session.price_board(dest)
		for r: Dictionary in pb.get("goods", []):
			if String(r.get("band", "fair")) in ["dear", "scarce"]:
				news.append(ScreenWords.w("valley.caravan_parties.they_say_is_dear_in_just_now", {"label": String(r["label"]).to_lower(), "place_name": _place_name(dest), "shop_buy_cp": VoiceWords.money(int(r["shop_buy_cp"]))}))
				break
	var eta := String(p.get("eta_text", ""))
	if eta != "" and dest != 0:
		if bool(p.get("overdue", false)):
			news.append(ScreenWords.w("valley.caravan_parties.they_were_due_in_already", {"place_name": _place_name(dest), "eta": eta}))
		else:
			news.append(ScreenWords.w("valley.caravan_parties.they_reckon_to_reach", {"place_name": _place_name(dest), "eta": eta.replace("due ", "")}))
	var fear := ValleyEconomyNews.new(session).carters_fear() if session != null else ""
	if fear != "":
		news.append(fear)
	for g: Variant in _roster():                 # lane DG: they stand before a road dug through (RoadBreaks)
		if g is Dictionary and int((g as Dictionary).get("id", 0)) == traffic_id and bool((g as Dictionary).get("held", false)):
			news.append(ValleyEarth.word("cart_news"))
	news.append(ScreenWords.w("valley.caravan_parties.guards_walk_with_them", {"troops": int(p["troops"])}))
	_journal(slot, ScreenWords.w("valley.caravan_parties.met_a_caravan_on_the_road"), " ".join(news))
	return _done({"ok": true, "action": "meet", "outcome": "met", "traffic_id": traffic_id,
		"caravan_id": int(p["caravan_id"]), "news": news, "destination": dest})


# ------------------------------------------------------------------ escort

func begin_escort(slot: int, traffic_id: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = begin_escort_q68(slot, traffic_id)
	ValleyLife.QE("valley_caravan_parties.begin_escort", _qt)
	return _qr


func begin_escort_q68(slot: int, traffic_id: int) -> Dictionary:
	var p := get_party(traffic_id)
	if p.is_empty():
		return _done({"ok": false, "error": "no cart %d on the roads" % traffic_id})
	if String(p["status"]) == "raided":
		return _done({"ok": false, "error": "this caravan was raided; nobody needs an escort for an empty cart"})
	if _escorts.has(slot):
		return _done({"ok": false, "error": "already escorting a caravan"})
	_escorts[slot] = {"traffic_id": traffic_id, "progress_m": 0.0, "last_s": float(p["s"])}
	_st(traffic_id)["status"] = "escorted"
	SettlementReasons.pin(session, slot, ScreenWords.w("valley.caravan_parties.escort_bound_for", {"destination": _place_name(int(p["destination"]))}), int(p["destination"]))  # B1: region on, where it is going
	return _done({"ok": true, "action": "escort", "outcome": "escort_started", "traffic_id": traffic_id,
		"caravan_id": int(p["caravan_id"]), "distance_m": ESCORT_DISTANCE_M})


## Lane N (ValleyShare): this cart is caravan `caravan_id`'s now (0: a carter of the valley, no Chronicle party), as when
## the player's own load goes out on it. Another cart that stood for that caravan becomes a local one.
func bind_cart(traffic_id: int, caravan_id: int) -> void:
	var _qt := ValleyLife.QB()
	bind_cart_q68(traffic_id, caravan_id)
	ValleyLife.QE("valley_caravan_parties.bind_cart", _qt)


func bind_cart_q68(traffic_id: int, caravan_id: int) -> void:
	for k: Variant in _state:
		if caravan_id != 0 and int((_state[k] as Dictionary).get("caravan_id", -1)) == caravan_id:
			(_state[k] as Dictionary)["caravan_id"] = 0
	var st := _st(traffic_id)
	st["caravan_id"] = caravan_id
	st["status"] = "on_road"


## Lane N: the escort is over without a delivery (the cart was stopped and he did not hold it).
func end_escort(slot: int) -> void:
	var _qt := ValleyLife.QB()
	end_escort_q68(slot)
	ValleyLife.QE("valley_caravan_parties.end_escort", _qt)


func end_escort_q68(slot: int) -> void:
	if _escorts.has(slot):
		_st(int((_escorts[slot] as Dictionary)["traffic_id"]))["status"] = "on_road"
		_escorts.erase(slot)


func escort_of(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = escort_of_q68(slot)
	ValleyLife.QE("valley_caravan_parties.escort_of", _qt)
	return _qr


func escort_of_q68(slot: int) -> Dictionary:
	return (_escorts.get(slot, {}) as Dictionary).duplicate(true)


## Advances every escort from the players' positions ({slot: Vector3}). Returns the outcomes that ended.
func tick(players: Dictionary) -> Array[Dictionary]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Dictionary] = tick_q68(players)
	ValleyLife.QE("valley_caravan_parties.tick", _qt)
	return _qr


func tick_q68(players: Dictionary) -> Array[Dictionary]:
	var ended: Array[Dictionary] = []
	if _escorts.is_empty():
		return ended
	var by_id: Dictionary = {}
	for p: Dictionary in parties():
		by_id[int(p["traffic_id"])] = p
	var slots := _escorts.keys()
	slots.sort()
	for sk: Variant in slots:
		var slot := int(sk)
		var e: Dictionary = _escorts[slot]
		var tid := int(e["traffic_id"])
		if not by_id.has(tid) or not players.has(slot):
			continue
		var p: Dictionary = by_id[tid]
		var cp: Vector3 = p["pos"]
		var pp: Vector3 = players[slot]
		var d := Vector2(cp.x - pp.x, cp.z - pp.z).length()
		var ds := absf(float(p["s"]) - float(e["last_s"]))
		e["last_s"] = float(p["s"])
		if d > ESCORT_LOST_M:
			_escorts.erase(slot)
			_st(tid)["status"] = "on_road"
			ended.append(_done({"ok": true, "action": "escort", "outcome": "escort_abandoned", "traffic_id": tid,
				"caravan_id": int(p["caravan_id"]), "progress_m": float(e["progress_m"])}))
			continue
		if d <= ESCORT_NEAR_M:
			e["progress_m"] = float(e["progress_m"]) + ds
		if float(e["progress_m"]) >= ESCORT_DISTANCE_M:
			_escorts.erase(slot)
			ended.append(_finish_escort(slot, p))
	return ended


func _finish_escort(slot: int, p: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _finish_escort_q68(slot, p)
	ValleyLife.QE("valley_caravan_parties._finish_escort", _qt)
	return _qr


func _finish_escort_q68(slot: int, p: Dictionary) -> Dictionary:
	var tid := int(p["traffic_id"])
	var cid := int(p["caravan_id"])
	var st := _st(tid)
	st["status"] = "arrived"
	st["escorted_by"] = slot
	var deed: Dictionary = {}
	if session != null and cid != 0:
		var dopts := {"caravan_id": cid, "advance_days": 0}
		if SettlementReasons.region_settlement(session, int(p["destination"])) != 0:   # B1: region on, it is heard of where it went
			dopts["settlement_id"] = int(p["destination"])
		deed = session.perform_deed(slot, "escort_caravan", dopts)
	var paid := 0
	if session != null and session.surfaces != null and session.surfaces.has_player(slot):
		session.surfaces.credit_coin(slot, ESCORT_FEE_CP)
		paid = ESCORT_FEE_CP
		if session.purse != null:
			session.purse.reconcile(slot)
	var rep := _faction_deed(slot, "escort_caravan")
	_journal(slot, ScreenWords.w("valley.caravan_parties.saw_a_caravan_safely_on"), ScreenWords.w("valley.caravan_parties.walked_beside_the_cart_until", {"money": VoiceWords.money(paid)}))
	return _done({"ok": true, "action": "escort", "outcome": "escort_completed", "traffic_id": tid, "caravan_id": cid,
		"fee_cp": paid, "chronicle_deed_ok": bool(deed.get("ok", false)), "faction": rep})


# ------------------------------------------------------------------ raid

## `opts.power` overrides the raider's strength (tools and tests); otherwise it comes from the slot's best
## weapon skill.
func raid(slot: int, traffic_id: int, opts: Dictionary = {}) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = raid_q68(slot, traffic_id, opts)
	ValleyLife.QE("valley_caravan_parties.raid", _qt)
	return _qr


func raid_q68(slot: int, traffic_id: int, opts: Dictionary = {}) -> Dictionary:
	var p := get_party(traffic_id)
	if p.is_empty():
		return _done({"ok": false, "error": "no cart %d on the roads" % traffic_id})
	var st := _st(traffic_id)
	if String(st.get("status", "")) == "raided":
		return _done({"ok": false, "error": "this cart was already stripped"})
	if _escorts.has(slot) and int((_escorts[slot] as Dictionary)["traffic_id"]) == traffic_id:
		_escorts.erase(slot)
	var cid := int(p["caravan_id"])
	var guards := maxi(1, int(p["troops"]))
	var power := float(opts.get("power", _raider_power(slot)))
	var attempts := int(st.get("raid_attempts", 0))
	st["raid_attempts"] = attempts + 1
	var odds := power / (power + float(guards))
	var roll := RealmRng.draw_f01(world_seed, (cid if cid != 0 else traffic_id) ^ (slot << 40), RealmRng.STREAM_ECO_CARAVAN, 31, attempts)
	var plundered := roll < odds
	var out := {"ok": true, "action": "raid", "traffic_id": traffic_id, "caravan_id": cid, "guards": guards,
		"power": power, "odds": snappedf(odds, 0.0001), "roll": snappedf(roll, 0.0001)}
	out["faction"] = _faction_deed(slot, "raid_caravan")
	if not plundered:
		if session != null and session.surfaces != null and session.surfaces.has_player(slot):
			var hp := int(session.surfaces.player_state(slot).get("hp", 100))
			session.surfaces.set_hp(slot, hp - RAID_WOUND_HP * guards)
		out["bounty_cp"] = _guards_word(slot)
		out["outcome"] = "raid_repelled"
		_journal(slot, ScreenWords.w("valley.caravan_parties.driven_off_from_a_caravan"), ScreenWords.w("valley.caravan_parties.the_guards_closed_ranks_and"))
		return _done(out)
	st["status"] = "raided"
	st["raided_by"] = slot
	var deed: Dictionary = {}
	var posted := _posted(slot)
	if session != null and cid != 0:
		var ropts := {"caravan_id": cid, "advance_days": 0}
		if SettlementReasons.region_settlement(session, int(p["destination"])) != 0:   # B1: region on, the market it was bound for hears
			ropts["settlement_id"] = int(p["destination"])
		deed = session.perform_deed(slot, "raid_caravan", ropts)
	out["chronicle_deed_ok"] = bool(deed.get("ok", false))
	# One act, one charge: a Chronicle caravan's raid that was seen is already on the wanted record as the theft it is;
	# the guards' own word is the charge only where that deed brought none (a local carter, nobody else about).
	var charged := _posted(slot) - posted
	out["bounty_cp"] = charged if charged > 0 else _guards_word(slot)
	var loot: Dictionary = {}
	var led: ItemLedger = session.m9_world.item_ledger if (session != null and session.m9_world != null) else null
	if led != null and led.is_slot_active(slot):
		loot = led.submit_command(slot, "add_loot_hoard", {
			"hoard_id": RAID_HOARD,
			"lair_id": (cid if cid != 0 else traffic_id) & 0x7FFFFFFF,
			"biome": session.active_hamlet_biome() if session != null else "",
			"found_place": ScreenWords.w("valley.caravan_parties.a_caravan_on_the_road", {"road": String(p["road"]).replace("_", " ")}),
		})
		if session.purse != null:
			session.purse.reconcile(slot)
	out["loot"] = loot
	out["outcome"] = "raid_plundered"
	_journal(slot, ScreenWords.w("valley.caravan_parties.plundered_a_caravan"), ScreenWords.w("valley.caravan_parties.you_stripped_the_cart_on_the"))
	return _done(out)


## The copper on the slot's name in the one wanted record.
func _posted(slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _posted_q68(slot)
	ValleyLife.QE("valley_caravan_parties._posted", _qt)
	return _qr


func _posted_q68(slot: int) -> int:
	return int(session.surfaces.player_state(slot).get("bounty", 0)) if session != null and session.surfaces != null and session.surfaces.has_player(slot) else 0


## The guards who saw it name the raider: a fine on the road's list, in the one wanted record. Returns the copper.
func _guards_word(slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _guards_word_q68(slot)
	ValleyLife.QE("valley_caravan_parties._guards_word", _qt)
	return _qr


func _guards_word_q68(slot: int) -> int:
	if session == null or session.surfaces == null or not session.surfaces.has_player(slot):
		return 0
	session.surfaces.submit(slot, &"issue_fine", {"jurisdiction": "valley_road", "amount": RAID_BOUNTY_CP, "reason": ScreenWords.w("valley.caravan_parties.falling_on_a_caravan")})
	session.surfaces.flush()
	return RAID_BOUNTY_CP


func _raider_power(slot: int) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _raider_power_q68(slot)
	ValleyLife.QE("valley_caravan_parties._raider_power", _qt)
	return _qr


func _raider_power_q68(slot: int) -> float:
	var best := 0
	if session != null and session.progression != null and session.progression.has_slot(slot):
		var all: Dictionary = session.progression.weapon_skills.get_all_skills(slot)
		for k: Variant in all.keys():
			var v: Variant = all[k]
			if v is Dictionary:
				best = maxi(best, int((v as Dictionary).get("level", 0)))
	return 1.0 + float(best) / 20.0


func _faction_deed(slot: int, deed: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _faction_deed_q68(slot, deed)
	ValleyLife.QE("valley_caravan_parties._faction_deed", _qt)
	return _qr


func _faction_deed_q68(slot: int, deed: String) -> Dictionary:
	if session == null or session.progression == null or not session.progression.has_slot(slot):
		return {}
	var fl := session.progression.faction_ledger
	var fid := ""
	for f: String in GUILD_FACTIONS:
		if fl.factions.has(f):
			fid = f
			break
	if fid == "":
		var keys := fl.factions.keys()
		keys.sort()
		if keys.is_empty():
			return {}
		fid = String(keys[0])
	return session.progression.dispatch_deed(slot, fid, deed, 0, 1.0)


# ------------------------------------------------------------------ state

func _st(traffic_id: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _st_q68(traffic_id)
	ValleyLife.QE("valley_caravan_parties._st", _qt)
	return _qr


func _st_q68(traffic_id: int) -> Dictionary:
	if not _state.has(traffic_id):
		_state[traffic_id] = {"status": "on_road", "met_by": {}}
	return _state[traffic_id]


func _done(out: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _done_q68(out)
	ValleyLife.QE("valley_caravan_parties._done", _qt)
	return _qr


func _done_q68(out: Dictionary) -> Dictionary:
	last_outcome = out.duplicate(true)
	return out


func _journal(slot: int, title: String, body: String) -> void:
	var _qt := ValleyLife.QB()
	_journal_q68(slot, title, body)
	ValleyLife.QE("valley_caravan_parties._journal", _qt)


func _journal_q68(slot: int, title: String, body: String) -> void:
	if session == null or session.surfaces == null or not session.surfaces.has_player(slot):
		return
	session.surfaces.submit(slot, &"add_journal", {"kind": &"road", "title": title, "body": body})
	session.surfaces.flush()


## A note kept with a cart's state and saved with it (ValleyGroundedProps keeps where a raided cart's wreck stands).
func note(traffic_id: int, key: String, value: Variant) -> void:
	var _qt := ValleyLife.QB()
	note_q68(traffic_id, key, value)
	ValleyLife.QE("valley_caravan_parties.note", _qt)


func note_q68(traffic_id: int, key: String, value: Variant) -> void:
	_st(traffic_id)[key] = value


func noted(traffic_id: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = noted_q68(traffic_id)
	ValleyLife.QE("valley_caravan_parties.noted", _qt)
	return _qr


func noted_q68(traffic_id: int) -> Dictionary:
	return (_state.get(traffic_id, {}) as Dictionary).duplicate(true)


func export_state_dict() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = export_state_dict_q68()
	ValleyLife.QE("valley_caravan_parties.export_state_dict", _qt)
	return _qr


func export_state_dict_q68() -> Dictionary:
	var parts := {}
	var keys := _state.keys()
	keys.sort()
	for k: Variant in keys:
		parts[str(int(k))] = (_state[k] as Dictionary).duplicate(true)
	var esc := {}
	var ek := _escorts.keys()
	ek.sort()
	for k: Variant in ek:
		var e: Dictionary = _escorts[k]
		esc[str(int(k))] = {"traffic_id": int(e["traffic_id"]), "progress_mm": roundi(float(e["progress_m"]) * 1000.0),
			"last_s_mm": roundi(float(e["last_s"]) * 1000.0)}
	return {"schema_version": 1, "parties": parts, "escorts": esc}


func import_state_dict(d: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = import_state_dict_q68(d)
	ValleyLife.QE("valley_caravan_parties.import_state_dict", _qt)
	return _qr


func import_state_dict_q68(d: Dictionary) -> bool:
	if not (d.get("parties", {}) is Dictionary) or not (d.get("escorts", {}) is Dictionary):
		return false
	_state.clear()
	_escorts.clear()
	for k: Variant in (d["parties"] as Dictionary):
		if String(k).is_valid_int() and (d["parties"] as Dictionary)[k] is Dictionary:
			_state[int(String(k))] = ((d["parties"] as Dictionary)[k] as Dictionary).duplicate(true)
	for k: Variant in (d["escorts"] as Dictionary):
		var e: Variant = (d["escorts"] as Dictionary)[k]
		if String(k).is_valid_int() and e is Dictionary:
			_escorts[int(String(k))] = {"traffic_id": int((e as Dictionary).get("traffic_id", 0)),
				"progress_m": float((e as Dictionary).get("progress_mm", 0)) / 1000.0,
				"last_s": float((e as Dictionary).get("last_s_mm", 0)) / 1000.0}
	return true
