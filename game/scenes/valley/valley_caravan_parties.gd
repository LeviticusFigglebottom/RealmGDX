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

const ESCORT_DISTANCE_M := 90.0
const ESCORT_NEAR_M := 18.0
const ESCORT_LOST_M := 70.0
const MEET_RADIUS_M := 6.0
const ESCORT_FEE_CP := 30
const RAID_BOUNTY_CP := 60
const RAID_WOUND_HP := 12
const RAID_HOARD := "caravan_wreck"
const WRECK_DAYS := 7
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
	session = p_session
	roster_provider = p_roster
	if session != null:
		world_seed = session.world_seed
		ValleyCarter.of(session).carts = self


# ------------------------------------------------------------------ the parties

func _roster() -> Array:
	if not roster_provider.is_valid():
		return []
	var r: Variant = roster_provider.call()
	return r if r is Array else []


func _chronicle_caravans() -> Array:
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
	var carter: ValleyCarter = ValleyCarter.of(session) if session != null else null
	var held: Dictionary = {}
	for g: Dictionary in carts:
		var bound := int((_state.get(int(g["id"]), {}) as Dictionary).get("caravan_id", -1))
		if bound > 0:
			held[bound] = true
	var free: Array = []
	for c: Dictionary in cvs:
		if not held.has(int(c["id"])):
			free.append(c)
	_wanted_first(free)
	var out: Array[Dictionary] = []
	for i in carts.size():
		var g: Dictionary = carts[i]
		var tid := int(g["id"])
		var st := _st(tid)
		var cv: Dictionary = {}
		var bound := int(st.get("caravan_id", -1))
		var ld: Dictionary = carter.load_of(tid, true) if carter != null else {}
		var hired: Dictionary = ld["run"] if not ld.is_empty() and bool((ld["run"] as Dictionary)["hired"]) else {}
		if not hired.is_empty():
			pass                         # hired at the granary: it carries that load and nobody else's until it is home again
		elif bound > 0:
			cv = by_id.get(bound, {})
			if cv.is_empty() and session != null and session.chronicle != null:
				cv = session.chronicle.call(&"view").call(&"party", bound)
		elif bound < 0:
			if not free.is_empty():
				cv = free.pop_front()
			st["caravan_id"] = int(cv.get("id", 0))
		out.append({
			"traffic_id": tid,
			"load": ld,
			"caravan_id": int(st.get("caravan_id", 0)) if hired.is_empty() else 0,
			"pos": g.get("pos", Vector3.ZERO),
			"s": float(g.get("s", 0.0)),
			"road": String(g.get("road", "")),
			"wagon": bool(g.get("wagon", false)),
			"carters": (g.get("names", []) as Array).duplicate(),
			"destination": int(cv.get("destination", 0)) if hired.is_empty() else int(hired["sid"]),
			"origin": int(cv.get("origin", 0)),
			"troops": int(cv.get("troops", 0)) if not cv.is_empty() else _local_guards(tid),
			"cargo": _cargo_lines(cv),
			"status": String(st.get("status", "on_road")),
			# Lane M: the Party's schedule (Chronicle ticks) and its ETA ("due in 1 day 4 hours" / "overdue by 5 hours").
			"order": String(cv.get("status", "")),
			"depart": int(cv.get("depart", 0)),
			"arrive": int(cv.get("arrive", 0)) if hired.is_empty() else int(hired["arrive"]),
			"eta_text": String(_eta(cv).get("text", "")),
			"overdue": bool(_eta(cv).get("overdue", false)),
		})
	return out


## A town whose missing goods `session`'s players took up to see to (the board's "recover_caravan"): the next cart for it
## is the next to come along the valley's road, so there is one to walk with (QuestWays "walk_cart").
func _wanted_first(free: Array) -> void:
	if session == null or session.quest_log == null or free.size() < 2:
		return
	var want := {}
	for slot: int in session.quest_log.slot_ids():
		for e: Dictionary in session.quest_log.get_entries(slot, "active"):
			if String(e.get("situation_kind", "")) == "caravan_missing":
				want[int(e.get("settlement_id", 0))] = true
	if want.is_empty():
		return
	var first: Array = free.filter(func(c: Dictionary) -> bool: return want.has(int(c.get("destination", 0))))
	var rest: Array = free.filter(func(c: Dictionary) -> bool: return not want.has(int(c.get("destination", 0))))
	free.assign(first + rest)


# ------------------------------------------------------------------ grain for another village (ValleyCarter)

## The cart that would take a load to `sid`, 0 when none is free: not robbed, nobody's load on it, no escort beside it; a
## cart out of the player's sight before one in it, a local carter before one of the Chronicle's caravans.
func cart_to_hire(_sid: int) -> int:
	var seen := {}
	for g: Variant in _roster():
		if g is Dictionary:
			seen[int((g as Dictionary).get("id", 0))] = bool((g as Dictionary).get("drawn", false)) and bool((g as Dictionary).get("moving", true))
	var best := 0
	var best_rank := 99
	for p: Dictionary in parties():
		if String(p["status"]) in ["raided", "escorted"] or not (p["load"] as Dictionary).is_empty():
			continue
		var rank := (2 if bool(seen.get(int(p["traffic_id"]), false)) else 0) + (1 if int(p["caravan_id"]) != 0 else 0)
		if rank < best_rank:
			best_rank = rank
			best = int(p["traffic_id"])
	return best


## Cart `traffic_id` takes a load at the granary: whatever it was bound for before, it is the granary's now.
func hire(traffic_id: int) -> void:
	var st := _st(traffic_id)
	st["caravan_id"] = -1
	st["status"] = "on_road"


## How far a hired cart has driven along its road (whole millimetres), -1 when it is not on the valley's roads.
func driven_mm(traffic_id: int) -> int:
	for g: Variant in _roster():
		if g is Dictionary and int((g as Dictionary).get("id", 0)) == traffic_id:
			return roundi(float((g as Dictionary).get("hired_s", -0.001)) * 1000.0)
	return -1


## A robbed cart's wreck is cleared from the verge after WRECK_DAYS and another cart drives that road (before 2026-12-23 it
## stood for ever, and three of them ended the valley's traffic).
func _clear_old_wrecks() -> void:
	if session == null or session.chronicle == null:
		return
	var now := int(session.chronicle.call(&"get_tick"))
	for tid: int in _state:
		var st: Dictionary = _state[tid]
		if String(st.get("status", "")) != "raided":
			continue
		if int(st.get("raided_tick", 0)) == 0:
			st["raided_tick"] = now
		elif now - int(st["raided_tick"]) >= WRECK_DAYS * 1440:
			_state[tid] = {"status": "on_road", "met_by": {}}


func _eta(cv: Dictionary) -> Dictionary:
	if cv.is_empty() or eta_source == null:
		return {}
	return eta_source.call(&"caravan_eta", cv)


func get_party(traffic_id: int) -> Dictionary:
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
	return RealmRng.draw_int_range(world_seed, traffic_id, RealmRng.STREAM_ECO_CARAVAN, 21, 0, 1, 3)


static func _cargo_lines(cv: Dictionary) -> Array:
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
	if session == null or sid == 0:
		return "the next market"
	return session.settlement_name(sid)


# ------------------------------------------------------------------ meet

func meet(slot: int, traffic_id: int) -> Dictionary:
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
		news.append("The cart rides heavy with %s, bound for %s." % [String(top["good"]).replace("_", " "), _place_name(dest)])
	else:
		news.append("The carters are hauling odds and ends to %s." % _place_name(dest))
	if session != null and dest != 0:
		var pb := session.price_board(dest)
		for r: Dictionary in pb.get("goods", []):
			if String(r.get("band", "fair")) in ["dear", "scarce"]:
				news.append("They say %s is dear in %s just now (%s)." % [String(r["label"]).to_lower(), _place_name(dest), VoiceWords.money(int(r["shop_buy_cp"]))])
				break
	var eta := String(p.get("eta_text", ""))
	if eta != "" and dest != 0:
		if bool(p.get("overdue", false)):
			news.append("They were due in %s already: %s." % [_place_name(dest), eta])
		else:
			news.append("They reckon to reach %s %s." % [_place_name(dest), eta.replace("due ", "")])
	news.append("%d guards walk with them." % int(p["troops"]))
	_journal(slot, "Met a caravan on the road", " ".join(news))
	return _done({"ok": true, "action": "meet", "outcome": "met", "traffic_id": traffic_id,
		"caravan_id": int(p["caravan_id"]), "news": news, "destination": dest})


# ------------------------------------------------------------------ escort

func begin_escort(slot: int, traffic_id: int) -> Dictionary:
	var p := get_party(traffic_id)
	if p.is_empty():
		return _done({"ok": false, "error": "no cart %d on the roads" % traffic_id})
	if String(p["status"]) == "raided":
		return _done({"ok": false, "error": "this caravan was raided; nobody needs an escort for an empty cart"})
	if _escorts.has(slot):
		return _done({"ok": false, "error": "already escorting a caravan"})
	_escorts[slot] = {"traffic_id": traffic_id, "progress_m": 0.0, "last_s": float(p["s"])}
	_st(traffic_id)["status"] = "escorted"
	SettlementReasons.pin(session, slot, "Escort bound for %s" % _place_name(int(p["destination"])), int(p["destination"]))  # B1: region on, where it is going
	return _done({"ok": true, "action": "escort", "outcome": "escort_started", "traffic_id": traffic_id,
		"caravan_id": int(p["caravan_id"]), "distance_m": ESCORT_DISTANCE_M})


func escort_of(slot: int) -> Dictionary:
	return (_escorts.get(slot, {}) as Dictionary).duplicate(true)


## Advances every escort from the players' positions ({slot: Vector3}). Returns the outcomes that ended.
func tick(players: Dictionary) -> Array[Dictionary]:
	var ended: Array[Dictionary] = []
	_clear_old_wrecks()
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
	var tid := int(p["traffic_id"])
	var cid := int(p["caravan_id"])
	var st := _st(tid)
	st["status"] = "arrived"
	st["escorted_by"] = slot
	ValleyCarter.of(session).guarded(tid)          # grain for a village aboard: whoever watches the road saw it guarded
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
	_journal(slot, "Saw a caravan safely on", "Walked beside the cart until the road was safe. The carters paid %s." % VoiceWords.money(paid))
	return _done({"ok": true, "action": "escort", "outcome": "escort_completed", "traffic_id": tid, "caravan_id": cid,
		"fee_cp": paid, "chronicle_deed_ok": bool(deed.get("ok", false)), "faction": rep})


# ------------------------------------------------------------------ raid

## `opts.power` overrides the raider's strength (tools and tests); otherwise it comes from the slot's best
## weapon skill.
func raid(slot: int, traffic_id: int, opts: Dictionary = {}) -> Dictionary:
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
		_journal(slot, "Driven off from a caravan", "The guards closed ranks and drove you off. They will remember your face.")
		return _done(out)
	st["status"] = "raided"
	st["raided_by"] = slot
	st["raided_tick"] = int(session.chronicle.call(&"get_tick")) if session != null and session.chronicle != null else 0
	var aboard := ValleyCarter.of(session).fallen_upon(traffic_id, slot) if session != null else 0
	if aboard > 0:                                 # the grain somebody sent: it is in the raider's hands now
		session.surfaces.credit_goods(slot, &"grain", aboard)
	out["grain"] = aboard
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
			"biome": session.active_hamlet_biome() if session != null else "temperate_meadow",
			"found_place": "a caravan on the %s road" % String(p["road"]).replace("_", " "),
		})
		if session.purse != null:
			session.purse.reconcile(slot)
	out["loot"] = loot
	out["outcome"] = "raid_plundered"
	_journal(slot, "Plundered a caravan", "You stripped the cart on the valley road. Word will reach the market before you do.")
	return _done(out)


## The copper on the slot's name in the one wanted record.
func _posted(slot: int) -> int:
	return int(session.surfaces.player_state(slot).get("bounty", 0)) if session != null and session.surfaces != null and session.surfaces.has_player(slot) else 0


## The guards who saw it name the raider: a fine on the road's list, in the one wanted record. Returns the copper.
func _guards_word(slot: int) -> int:
	if session == null or session.surfaces == null or not session.surfaces.has_player(slot):
		return 0
	session.surfaces.submit(slot, &"issue_fine", {"jurisdiction": "valley_road", "amount": RAID_BOUNTY_CP, "reason": "falling on a caravan"})
	session.surfaces.flush()
	return RAID_BOUNTY_CP


func _raider_power(slot: int) -> float:
	var best := 0
	if session != null and session.progression != null and session.progression.has_slot(slot):
		var all: Dictionary = session.progression.weapon_skills.get_all_skills(slot)
		for k: Variant in all.keys():
			var v: Variant = all[k]
			if v is Dictionary:
				best = maxi(best, int((v as Dictionary).get("level", 0)))
	return 1.0 + float(best) / 20.0


func _faction_deed(slot: int, deed: String) -> Dictionary:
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
	if not _state.has(traffic_id):
		_state[traffic_id] = {"status": "on_road", "met_by": {}}
	return _state[traffic_id]


func _done(out: Dictionary) -> Dictionary:
	last_outcome = out.duplicate(true)
	return out


func _journal(slot: int, title: String, body: String) -> void:
	if session == null or session.surfaces == null or not session.surfaces.has_player(slot):
		return
	session.surfaces.submit(slot, &"add_journal", {"kind": &"road", "title": title, "body": body})
	session.surfaces.flush()


## A note kept with a cart's state and saved with it (ValleyGroundedProps keeps where a raided cart's wreck stands).
func note(traffic_id: int, key: String, value: Variant) -> void:
	_st(traffic_id)[key] = value


func noted(traffic_id: int) -> Dictionary:
	return (_state.get(traffic_id, {}) as Dictionary).duplicate(true)


func export_state_dict() -> Dictionary:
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
