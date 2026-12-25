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
	var zzt := Time.get_ticks_usec()
	bind(p_session, p_roster)


func bind(p_session: ValleySession, p_roster: Callable) -> void:
	var zzt := Time.get_ticks_usec()
	session = p_session
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd bind:48")
	roster_provider = p_roster
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd bind:49")
	if session != null:
		world_seed = session.world_seed


# ------------------------------------------------------------------ the parties

func _roster() -> Array:
	var zzt := Time.get_ticks_usec()
	if not roster_provider.is_valid():
		return []
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _roster:58")
	var r: Variant = roster_provider.call()
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _roster:59")
	return r if r is Array else []


func _chronicle_caravans() -> Array:
	var zzt := Time.get_ticks_usec()
	if session == null or session.chronicle == null:
		return []
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _chronicle_caravans:65")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _chronicle_caravans:66")
	for c: Variant in session.chronicle.call(&"view").call(&"get_active_caravans"):
		if c is Dictionary and int((c as Dictionary).get("destination", 0)) != 0:
			out.append(c)
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _chronicle_caravans:69")
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _chronicle_caravans:70")
	return out


## Every cart on the roads as a Party record (sorted by traffic id). Carts beyond the Chronicle's in-transit
## caravans are local carters (caravan_id 0): they can be met, escorted and raided, with no Chronicle deed.
func parties() -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var carts: Array = []
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd parties:77")
	for g: Variant in _roster():
		if g is Dictionary and String((g as Dictionary).get("type", "")) in CART_TYPES:
			carts.append(g)
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd parties:80")
	carts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	# A cart keeps the Party it was first bound to (a raided caravan leaves the in-transit list, but its cart is
	# still the cart that was raided); unbound carts take the next in-transit caravans nobody holds.
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd parties:83")
	var cvs := _chronicle_caravans()
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd parties:84")
	var by_id: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd parties:85")
	for c: Dictionary in cvs:
		by_id[int(c["id"])] = c
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd parties:87")
	var held: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd parties:88")
	for g: Dictionary in carts:
		var bound := int((_state.get(int(g["id"]), {}) as Dictionary).get("caravan_id", -1))
		if bound > 0:
			held[bound] = true
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd parties:92")
	var free: Array = []
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd parties:93")
	for c: Dictionary in cvs:
		if not held.has(int(c["id"])):
			free.append(c)
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd parties:96")
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd parties:97")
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
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd parties:131")
	return out


func _eta(cv: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if cv.is_empty() or eta_source == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _eta:137")
	return eta_source.call(&"caravan_eta", cv)


func get_party(traffic_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for p: Dictionary in parties():
		if int(p["traffic_id"]) == traffic_id:
			return p
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd get_party:144")
	return {}


## The nearest cart within `radius_m` of `pos` (on the ground plane), or {}.
## Only a cart that stands where the player sees it can be met: one rolling on the road, or a raided cart's wreck by
## the verge (ValleyGroundedProps.fix_roster marks it `wreck`). A camped cart (RoadTraffic `moving` false, off the
## hour's moving share) is not drawn and not placed, so its `pos` is stale, or the origin (the village green) when it
## has camped since the valley loaded, and it must not answer the key there.
func nearest(pos: Vector3, radius_m: float = MEET_RADIUS_M) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var best: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd nearest:154")
	var best_d := radius_m
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd nearest:155")
	var on_road: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd nearest:156")
	for g: Variant in _roster():
		if g is Dictionary and (bool((g as Dictionary).get("moving", true)) or bool((g as Dictionary).get("wreck", false))):
			on_road[int((g as Dictionary).get("id", 0))] = true
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd nearest:159")
	for p: Dictionary in parties():
		if not on_road.has(int(p["traffic_id"])):
			continue
		var cp: Vector3 = p["pos"]
		var d := Vector2(cp.x - pos.x, cp.z - pos.z).length()
		if d <= best_d:
			best_d = d
			best = p
			best["distance_m"] = d
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd nearest:168")
	return best


func _local_guards(traffic_id: int) -> int:
	var zzt := Time.get_ticks_usec()
	return RealmRng.draw_int_range(world_seed, traffic_id, RealmRng.STREAM_ECO_CARAVAN, 21, 0, 1, 3)


static func _cargo_lines(cv: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var lines: Array = []
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _cargo_lines:177")
	var man: Variant = cv.get("cargo_manifest", {})
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _cargo_lines:178")
	if man is Dictionary:
		var keys := (man as Dictionary).keys()
		keys.sort()
		for k: Variant in keys:
			var q := float((man as Dictionary)[k])
			if q > 0.0:
				lines.append({"good": String(k), "qty": snappedf(q, 0.01)})
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _cargo_lines:185")
	return lines


func _place_name(sid: int) -> String:
	var zzt := Time.get_ticks_usec()
	if session == null or sid == 0:
		return ScreenWords.w("valley.caravan_parties.the_next_market")
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _place_name:191")
	return session.settlement_name(sid)


# ------------------------------------------------------------------ meet

func meet(slot: int, traffic_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var p := get_party(traffic_id)
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd meet:198")
	if p.is_empty():
		return _done({"ok": false, "error": "no cart %d on the roads" % traffic_id})
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd meet:200")
	var st := _st(traffic_id)
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd meet:201")
	(st["met_by"] as Dictionary)[str(slot)] = true
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd meet:202")
	var dest := int(p["destination"])
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd meet:203")
	var news: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd meet:204")
	var cargo: Array = p["cargo"]
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd meet:205")
	if not cargo.is_empty():
		var top: Dictionary = cargo[0]
		for c: Dictionary in cargo:
			if float(c["qty"]) > float(top["qty"]):
				top = c
		news.append(ScreenWords.w("valley.caravan_parties.the_cart_rides_heavy_with_bound", {"good": String(top["good"]).replace("_", " "), "place_name": _place_name(dest)}))
	else:
		news.append(ScreenWords.w("valley.caravan_parties.the_carters_are_hauling_odds", {"place_name": _place_name(dest)}))
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd meet:213")
	if session != null and dest != 0:
		var pb := session.price_board(dest)
		for r: Dictionary in pb.get("goods", []):
			if String(r.get("band", "fair")) in ["dear", "scarce"]:
				news.append(ScreenWords.w("valley.caravan_parties.they_say_is_dear_in_just_now", {"label": String(r["label"]).to_lower(), "place_name": _place_name(dest), "shop_buy_cp": VoiceWords.money(int(r["shop_buy_cp"]))}))
				break
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd meet:219")
	var eta := String(p.get("eta_text", ""))
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd meet:220")
	if eta != "" and dest != 0:
		if bool(p.get("overdue", false)):
			news.append(ScreenWords.w("valley.caravan_parties.they_were_due_in_already", {"place_name": _place_name(dest), "eta": eta}))
		else:
			news.append(ScreenWords.w("valley.caravan_parties.they_reckon_to_reach", {"place_name": _place_name(dest), "eta": eta.replace("due ", "")}))
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd meet:225")
	var fear := ValleyEconomyNews.new(session).carters_fear() if session != null else ""
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd meet:226")
	if fear != "":
		news.append(fear)
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd meet:228")
	for g: Variant in _roster():                 # lane DG: they stand before a road dug through (RoadBreaks)
		if g is Dictionary and int((g as Dictionary).get("id", 0)) == traffic_id and bool((g as Dictionary).get("held", false)):
			news.append(ValleyEarth.word("cart_news"))
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd meet:231")
	news.append(ScreenWords.w("valley.caravan_parties.guards_walk_with_them", {"troops": int(p["troops"])}))
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd meet:232")
	_journal(slot, ScreenWords.w("valley.caravan_parties.met_a_caravan_on_the_road"), " ".join(news))
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd meet:233")
	return _done({"ok": true, "action": "meet", "outcome": "met", "traffic_id": traffic_id,
		"caravan_id": int(p["caravan_id"]), "news": news, "destination": dest})


# ------------------------------------------------------------------ escort

func begin_escort(slot: int, traffic_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var p := get_party(traffic_id)
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd begin_escort:241")
	if p.is_empty():
		return _done({"ok": false, "error": "no cart %d on the roads" % traffic_id})
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd begin_escort:243")
	if String(p["status"]) == "raided":
		return _done({"ok": false, "error": "this caravan was raided; nobody needs an escort for an empty cart"})
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd begin_escort:245")
	if _escorts.has(slot):
		return _done({"ok": false, "error": "already escorting a caravan"})
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd begin_escort:247")
	_escorts[slot] = {"traffic_id": traffic_id, "progress_m": 0.0, "last_s": float(p["s"])}
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd begin_escort:248")
	_st(traffic_id)["status"] = "escorted"
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd begin_escort:249")
	SettlementReasons.pin(session, slot, ScreenWords.w("valley.caravan_parties.escort_bound_for", {"destination": _place_name(int(p["destination"]))}), int(p["destination"]))  # B1: region on, where it is going
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd begin_escort:250")
	return _done({"ok": true, "action": "escort", "outcome": "escort_started", "traffic_id": traffic_id,
		"caravan_id": int(p["caravan_id"]), "distance_m": ESCORT_DISTANCE_M})


## Lane N (ValleyShare): this cart is caravan `caravan_id`'s now (0: a carter of the valley, no Chronicle party), as when
## the player's own load goes out on it. Another cart that stood for that caravan becomes a local one.
func bind_cart(traffic_id: int, caravan_id: int) -> void:
	var zzt := Time.get_ticks_usec()
	for k: Variant in _state:
		if caravan_id != 0 and int((_state[k] as Dictionary).get("caravan_id", -1)) == caravan_id:
			(_state[k] as Dictionary)["caravan_id"] = 0
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd bind_cart:260")
	var st := _st(traffic_id)
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd bind_cart:261")
	st["caravan_id"] = caravan_id
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd bind_cart:262")
	st["status"] = "on_road"


## Lane N: the escort is over without a delivery (the cart was stopped and he did not hold it).
func end_escort(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	if _escorts.has(slot):
		_st(int((_escorts[slot] as Dictionary)["traffic_id"]))["status"] = "on_road"
		_escorts.erase(slot)


func escort_of(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (_escorts.get(slot, {}) as Dictionary).duplicate(true)


## Advances every escort from the players' positions ({slot: Vector3}). Returns the outcomes that ended.
func tick(players: Dictionary) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var ended: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd tick:279")
	if _escorts.is_empty():
		return ended
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd tick:281")
	var by_id: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd tick:282")
	for p: Dictionary in parties():
		by_id[int(p["traffic_id"])] = p
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd tick:284")
	var slots := _escorts.keys()
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd tick:285")
	slots.sort()
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd tick:286")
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
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd tick:309")
	return ended


func _finish_escort(slot: int, p: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var tid := int(p["traffic_id"])
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _finish_escort:314")
	var cid := int(p["caravan_id"])
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _finish_escort:315")
	var st := _st(tid)
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _finish_escort:316")
	st["status"] = "arrived"
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _finish_escort:317")
	st["escorted_by"] = slot
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _finish_escort:318")
	var deed: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _finish_escort:319")
	if session != null and cid != 0:
		var dopts := {"caravan_id": cid, "advance_days": 0}
		if SettlementReasons.region_settlement(session, int(p["destination"])) != 0:   # B1: region on, it is heard of where it went
			dopts["settlement_id"] = int(p["destination"])
		deed = session.perform_deed(slot, "escort_caravan", dopts)
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _finish_escort:324")
	var paid := 0
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _finish_escort:325")
	if session != null and session.surfaces != null and session.surfaces.has_player(slot):
		session.surfaces.credit_coin(slot, ESCORT_FEE_CP)
		paid = ESCORT_FEE_CP
		if session.purse != null:
			session.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _finish_escort:330")
	var rep := _faction_deed(slot, "escort_caravan")
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _finish_escort:331")
	_journal(slot, ScreenWords.w("valley.caravan_parties.saw_a_caravan_safely_on"), ScreenWords.w("valley.caravan_parties.walked_beside_the_cart_until", {"money": VoiceWords.money(paid)}))
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _finish_escort:332")
	return _done({"ok": true, "action": "escort", "outcome": "escort_completed", "traffic_id": tid, "caravan_id": cid,
		"fee_cp": paid, "chronicle_deed_ok": bool(deed.get("ok", false)), "faction": rep})


# ------------------------------------------------------------------ raid

## `opts.power` overrides the raider's strength (tools and tests); otherwise it comes from the slot's best
## weapon skill.
func raid(slot: int, traffic_id: int, opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var p := get_party(traffic_id)
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:342")
	if p.is_empty():
		return _done({"ok": false, "error": "no cart %d on the roads" % traffic_id})
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:344")
	var st := _st(traffic_id)
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:345")
	if String(st.get("status", "")) == "raided":
		return _done({"ok": false, "error": "this cart was already stripped"})
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:347")
	if _escorts.has(slot) and int((_escorts[slot] as Dictionary)["traffic_id"]) == traffic_id:
		_escorts.erase(slot)
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:349")
	var cid := int(p["caravan_id"])
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:350")
	var guards := maxi(1, int(p["troops"]))
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:351")
	var power := float(opts.get("power", _raider_power(slot)))
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:352")
	var attempts := int(st.get("raid_attempts", 0))
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:353")
	st["raid_attempts"] = attempts + 1
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:354")
	var odds := power / (power + float(guards))
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:355")
	var roll := RealmRng.draw_f01(world_seed, (cid if cid != 0 else traffic_id) ^ (slot << 40), RealmRng.STREAM_ECO_CARAVAN, 31, attempts)
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:356")
	var plundered := roll < odds
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:357")
	var out := {"ok": true, "action": "raid", "traffic_id": traffic_id, "caravan_id": cid, "guards": guards,
		"power": power, "odds": snappedf(odds, 0.0001), "roll": snappedf(roll, 0.0001)}
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:359")
	out["faction"] = _faction_deed(slot, "raid_caravan")
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:360")
	if not plundered:
		if session != null and session.surfaces != null and session.surfaces.has_player(slot):
			var hp := int(session.surfaces.player_state(slot).get("hp", 100))
			session.surfaces.set_hp(slot, hp - RAID_WOUND_HP * guards)
		out["bounty_cp"] = _guards_word(slot)
		out["outcome"] = "raid_repelled"
		_journal(slot, ScreenWords.w("valley.caravan_parties.driven_off_from_a_caravan"), ScreenWords.w("valley.caravan_parties.the_guards_closed_ranks_and"))
		return _done(out)
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:368")
	st["status"] = "raided"
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:369")
	st["raided_by"] = slot
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:370")
	var deed: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:371")
	var posted := _posted(slot)
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:372")
	if session != null and cid != 0:
		var ropts := {"caravan_id": cid, "advance_days": 0}
		if SettlementReasons.region_settlement(session, int(p["destination"])) != 0:   # B1: region on, the market it was bound for hears
			ropts["settlement_id"] = int(p["destination"])
		deed = session.perform_deed(slot, "raid_caravan", ropts)
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:377")
	out["chronicle_deed_ok"] = bool(deed.get("ok", false))
	# One act, one charge: a Chronicle caravan's raid that was seen is already on the wanted record as the theft it is;
	# the guards' own word is the charge only where that deed brought none (a local carter, nobody else about).
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:380")
	var charged := _posted(slot) - posted
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:381")
	out["bounty_cp"] = charged if charged > 0 else _guards_word(slot)
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:382")
	var loot: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:383")
	var led: ItemLedger = session.m9_world.item_ledger if (session != null and session.m9_world != null) else null
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:384")
	if led != null and led.is_slot_active(slot):
		loot = led.submit_command(slot, "add_loot_hoard", {
			"hoard_id": RAID_HOARD,
			"lair_id": (cid if cid != 0 else traffic_id) & 0x7FFFFFFF,
			"biome": session.active_hamlet_biome() if session != null else "",
			"found_place": ScreenWords.w("valley.caravan_parties.a_caravan_on_the_road", {"road": String(p["road"]).replace("_", " ")}),
		})
		if session.purse != null:
			session.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:393")
	out["loot"] = loot
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:394")
	out["outcome"] = "raid_plundered"
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:395")
	_journal(slot, ScreenWords.w("valley.caravan_parties.plundered_a_caravan"), ScreenWords.w("valley.caravan_parties.you_stripped_the_cart_on_the"))
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd raid:396")
	return _done(out)


## The copper on the slot's name in the one wanted record.
func _posted(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return int(session.surfaces.player_state(slot).get("bounty", 0)) if session != null and session.surfaces != null and session.surfaces.has_player(slot) else 0


## The guards who saw it name the raider: a fine on the road's list, in the one wanted record. Returns the copper.
func _guards_word(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	if session == null or session.surfaces == null or not session.surfaces.has_player(slot):
		return 0
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _guards_word:408")
	session.surfaces.submit(slot, &"issue_fine", {"jurisdiction": "valley_road", "amount": RAID_BOUNTY_CP, "reason": ScreenWords.w("valley.caravan_parties.falling_on_a_caravan")})
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _guards_word:409")
	session.surfaces.flush()
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _guards_word:410")
	return RAID_BOUNTY_CP


func _raider_power(slot: int) -> float:
	var zzt := Time.get_ticks_usec()
	var best := 0
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _raider_power:415")
	if session != null and session.progression != null and session.progression.has_slot(slot):
		var all: Dictionary = session.progression.weapon_skills.get_all_skills(slot)
		for k: Variant in all.keys():
			var v: Variant = all[k]
			if v is Dictionary:
				best = maxi(best, int((v as Dictionary).get("level", 0)))
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _raider_power:421")
	return 1.0 + float(best) / 20.0


func _faction_deed(slot: int, deed: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if session == null or session.progression == null or not session.progression.has_slot(slot):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _faction_deed:427")
	var fl := session.progression.faction_ledger
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _faction_deed:428")
	var fid := ""
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _faction_deed:429")
	for f: String in GUILD_FACTIONS:
		if fl.factions.has(f):
			fid = f
			break
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _faction_deed:433")
	if fid == "":
		var keys := fl.factions.keys()
		keys.sort()
		if keys.is_empty():
			return {}
		fid = String(keys[0])
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _faction_deed:439")
	return session.progression.dispatch_deed(slot, fid, deed, 0, 1.0)


# ------------------------------------------------------------------ state

func _st(traffic_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _state.has(traffic_id):
		_state[traffic_id] = {"status": "on_road", "met_by": {}}
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _st:447")
	return _state[traffic_id]


func _done(out: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	last_outcome = out.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _done:452")
	return out


func _journal(slot: int, title: String, body: String) -> void:
	var zzt := Time.get_ticks_usec()
	if session == null or session.surfaces == null or not session.surfaces.has_player(slot):
		return
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _journal:458")
	session.surfaces.submit(slot, &"add_journal", {"kind": &"road", "title": title, "body": body})
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd _journal:459")
	session.surfaces.flush()


## A note kept with a cart's state and saved with it (ValleyGroundedProps keeps where a raided cart's wreck stands).
func note(traffic_id: int, key: String, value: Variant) -> void:
	var zzt := Time.get_ticks_usec()
	_st(traffic_id)[key] = value


func noted(traffic_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (_state.get(traffic_id, {}) as Dictionary).duplicate(true)


func export_state_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var parts := {}
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd export_state_dict:473")
	var keys := _state.keys()
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd export_state_dict:474")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd export_state_dict:475")
	for k: Variant in keys:
		parts[str(int(k))] = (_state[k] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd export_state_dict:477")
	var esc := {}
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd export_state_dict:478")
	var ek := _escorts.keys()
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd export_state_dict:479")
	ek.sort()
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd export_state_dict:480")
	for k: Variant in ek:
		var e: Dictionary = _escorts[k]
		esc[str(int(k))] = {"traffic_id": int(e["traffic_id"]), "progress_mm": roundi(float(e["progress_m"]) * 1000.0),
			"last_s_mm": roundi(float(e["last_s"]) * 1000.0)}
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd export_state_dict:484")
	return {"schema_version": 1, "parties": parts, "escorts": esc}


func import_state_dict(d: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	if not (d.get("parties", {}) is Dictionary) or not (d.get("escorts", {}) is Dictionary):
		return false
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd import_state_dict:490")
	_state.clear()
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd import_state_dict:491")
	_escorts.clear()
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd import_state_dict:492")
	for k: Variant in (d["parties"] as Dictionary):
		if String(k).is_valid_int() and (d["parties"] as Dictionary)[k] is Dictionary:
			_state[int(String(k))] = ((d["parties"] as Dictionary)[k] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd import_state_dict:495")
	for k: Variant in (d["escorts"] as Dictionary):
		var e: Variant = (d["escorts"] as Dictionary)[k]
		if String(k).is_valid_int() and e is Dictionary:
			_escorts[int(String(k))] = {"traffic_id": int((e as Dictionary).get("traffic_id", 0)),
				"progress_m": float((e as Dictionary).get("progress_mm", 0)) / 1000.0,
				"last_s": float((e as Dictionary).get("last_s_mm", 0)) / 1000.0}
	zzt = LoadTrace.zz(zzt, "valley_caravan_parties.gd import_state_dict:501")
	return true
