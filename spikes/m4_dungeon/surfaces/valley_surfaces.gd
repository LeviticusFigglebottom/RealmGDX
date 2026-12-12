class_name ValleySurfaces
extends RefCounted
## M4 Player Gameplay Surfaces (GAME_PLAN §6 M4, GAPS G-6/G-18/G-20/G-26/G-29/G-31/G-55).
## Strictly multiplayer-ready (MULTIPLAYER_READY.md):
##   - ZERO player singletons; every piece of state is keyed by `player_slot: int` (and `person_id: int`).
##   - Every player action enters via a validated GameCommand routed through PlayerSlots + CommandOps + CommandBus
##     and sorted by (arrival, player_slot, client_seq).
##   - World time compression (sleep_rest / day_labour clock skip) respects MULTIPLAYER_READY.md Rule 8:
##     single-player auto-agrees; 2+ active players require unanimous agreement via sleep_rest / agree_compression.
##   - Fixed-point integer basis points (BP = 10000) with strict bounds & int64 overflow guards.

signal command_applied(record: Dictionary)
signal command_rejected(player_slot: int, op: StringName, reason: String)
signal deed_emitted(deed: Dictionary)

const BP := 10000
const MIN_PRICE_MULT_BP := 2500      # 0.25x floor (GAME_PLAN §4.4)
const MAX_PRICE_MULT_BP := 40000     # 4.00x ceiling (GAME_PLAN §4.4)
const SELL_RATIO_BP := 7500          # merchants buy at 75% of current local price
const INN_ROOM_RATE := 12            # copper coins per night
const MAX_NIGHTS := 365
const MAX_QTY := 10000
const MAX_FINE := 1000000
const MAX_BOUNTY := 10000000
const MAX_COIN := 1000000000

## Canonical 8 basic goods from GAME_PLAN §4.4 (base prices chosen divisible by 4 for exact 75% integer payouts).
const BASE_PRICES := {
	&"grain":         12,
	&"meat_fish":     16,
	&"timber":        12,
	&"stone":         16,
	&"iron":          28,
	&"tools_weapons": 48,
	&"cloth":         24,
	&"luxury":        80,
}

## Day labour workplaces (M4 lite structures: smithy, sawmill, farmstead).
const WORKPLACES := {
	&"smithy":    {wage = 24, hours = 6, output = &"tools_weapons", out_qty = 1, sfx = &"anvil_hit",   bark = "Good hammer work—here's your copper."},
	&"sawmill":   {wage = 18, hours = 6, output = &"timber",        out_qty = 2, sfx = &"saw_cut",     bark = "Clean planks stacked. Take your pay."},
	&"farmstead": {wage = 14, hours = 6, output = &"grain",         out_qty = 2, sfx = &"wheat_scythe",bark = "Fair day in the furrow. Earned every coin."},
}

const DISPLAY_NAMES := {
	&"sunken_flagon": "The Sunken Flagon",
	&"harrow_ford": "Harrow Ford",
	&"smithy": "Smithy",
	&"sawmill": "Sawmill",
	&"farmstead": "Farmstead",
	&"grain": "Grain",
	&"meat_fish": "Meat & Fish",
	&"timber": "Timber",
	&"stone": "Stone",
	&"iron": "Iron",
	&"tools_weapons": "Tools & Weapons",
	&"cloth": "Cloth",
	&"luxury": "Luxury Goods",
	&"trespass": "trespass",
	&"brawl": "brawl",
	&"famine": "famine",
}

var seed := 1
var slots: PlayerSlots
var bus: CommandBus
var needs: NeedsSim
var audio: MaterialAudio
var world_hour := 8                  # authoritative world sim clock (hours since day 0 00:00)
var tick := 0
var _players: Dictionary = {}        # player_slot -> PlayerState Dictionary
var _next_fine_id := 1
var _next_comp_id := 1
var pending_compression: Dictionary = {active = false, id = 0, kind = &"", hours = 0, sleepers = {}, votes = {}}
var command_log: Array[Dictionary] = []
var deeds_log: Array[Dictionary] = []

## Settlement market state (shared world state observed & mutated cleanly via commands).
var market: Dictionary = {
	settlement_id = &"harrow_ford",
	merchant_coin = 2000,
	stock = {},
	price_mult_bp = {},
}


func _init(p_seed := 1, p_needs: NeedsSim = null, p_audio: MaterialAudio = null) -> void:
	seed = p_seed
	slots = PlayerSlots.new()
	bus = CommandBus.new(slots)
	bus.sim_sink = _on_bus_sim_command
	needs = p_needs if p_needs != null else NeedsSim.new(NeedsSim.MODE_WET_COLD)
	audio = p_audio if p_audio != null else MaterialAudio.new()
	_register_ops()
	_init_market()


static func display_name(id: StringName) -> String:
	if DISPLAY_NAMES.has(id):
		return String(DISPLAY_NAMES[id])
	var parts := String(id).split("_")
	for i in parts.size():
		if parts[i].length() > 0:
			parts[i] = parts[i].substr(0, 1).to_upper() + parts[i].substr(1)
	return " ".join(parts)


static func _register_ops() -> void:
	for op_spec: Array in [
		[&"rent_room",          ["inn_id"],                         {}],
		[&"sleep_rest",         [],                                 {}],
		[&"agree_compression",  [],                                 {}],
		[&"day_labour",         ["workplace"],                      {}],
		[&"issue_fine",         ["jurisdiction", "amount", "reason"], {"amount": TYPE_INT}],
		[&"pay_fine",           ["fine_id"],                        {"fine_id": TYPE_INT}],
		[&"resist_fine",        ["fine_id"],                        {"fine_id": TYPE_INT}],
		[&"set_price_mult",     ["good", "mult_bp"],                {"mult_bp": TYPE_INT}],
		[&"market_buy",         ["good", "qty"],                    {"qty": TYPE_INT}],
		[&"market_sell",        ["good", "qty"],                    {"qty": TYPE_INT}],
		[&"discover_tile",      ["tile", "kind"],                   {"tile": TYPE_VECTOR2I}],
		[&"add_map_pin",        ["pos", "label"],                   {"pos": TYPE_VECTOR2I, "label": TYPE_STRING}],
		[&"add_journal",        ["kind", "title", "body"],          {"title": TYPE_STRING, "body": TYPE_STRING}],
		[&"tick_needs",         ["dt"],                             {}],
	]:
		CommandOps.register(op_spec[0], CommandOps.Route.SIM, op_spec[1], op_spec[2])
	CommandOps.register(&"swim", CommandOps.Route.BUBBLE, ["vertical"])


func _init_market() -> void:
	market.stock = {}
	market.price_mult_bp = {}
	for g: StringName in BASE_PRICES:
		market.stock[g] = 40
		market.price_mult_bp[g] = BP


## Registers a player slot (isolated per-slot wallet, vitals, leases, fines, inventory, map, journal).
func join_player(player_slot: int, person_id: int, starting_coin := 100) -> int:
	var assigned := slots.join(person_id, tick, player_slot)
	var inv := {}
	for g: StringName in BASE_PRICES:
		inv[g] = 0
	_players[assigned] = {
		player_slot = assigned,
		person_id = person_id,
		coin = clampi(starting_coin, 0, MAX_COIN),
		hp = 100,
		max_hp = 100,
		inventory = inv,
		leases = {},            # inn_id (StringName) -> nights_left (prevents cross-inn night merging)
		rented_room = {active = false, inn_id = &"", nights_left = 0},
		fines = [],
		wanted = false,
		bounty = 0,
		shifts_worked = 0,
		rest_count = 0,
		map_discovered = {},    # Vector2i -> StringName tile kind
		map_pins = [],          # [{pos: Vector2i, label: String, confidence: int}]
		journal = [],           # [{tick: int, hour: int, kind: StringName, title: String, body: String}]
	}
	needs.ensure_slot(assigned)
	return assigned


func has_player(player_slot: int) -> bool:
	return _players.has(player_slot)


func player_state(player_slot: int) -> Dictionary:
	return (_players[player_slot] as Dictionary).duplicate(true)


func set_hp(player_slot: int, value: int) -> void:
	if _players.has(player_slot):
		_players[player_slot].hp = clampi(value, 0, int(_players[player_slot].max_hp))


func buy_price(good: StringName) -> int:
	var base: int = int(BASE_PRICES.get(good, 10))
	var mult: int = int(market.price_mult_bp.get(good, BP))
	return maxi(1, (base * mult) / BP)


func sell_price(good: StringName) -> int:
	var base: int = int(BASE_PRICES.get(good, 10))
	var mult: int = int(market.price_mult_bp.get(good, BP))
	return maxi(1, (base * mult * SELL_RATIO_BP) / (BP * BP))


# ---------- deterministic command queue (routed through CommandBus + PlayerSlots) ----------

## Queues one command for `player_slot` via CommandBus. Validates op, arg types, active slot, and client_seq.
func submit(player_slot: int, op: StringName, args: Dictionary = {}) -> String:
	if not _players.has(player_slot):
		var err := "unknown player_slot %d" % player_slot
		command_rejected.emit(player_slot, op, err)
		return err
	if not slots.is_active(player_slot):
		var err := "slot %d not active" % player_slot
		command_rejected.emit(player_slot, op, err)
		return err
	var pre_err := _validate_arg_types(op, args)
	if pre_err != "":
		command_rejected.emit(player_slot, op, pre_err)
		return pre_err
	var next_seq: int = int(slots.row(player_slot).get("last_client_seq", 0)) + 1
	var cmd := GameCommand.make(int(_players[player_slot].person_id), op, args.duplicate(true), player_slot, next_seq)
	bus.arrival = tick
	var why := bus.submit(cmd)
	if why != "":
		command_rejected.emit(player_slot, op, why)
		return why
	return ""


## Convenience wrapper routing a wet_cold NeedsSim step through the deterministic command log for exact replay.
func tick_needs(player_slot: int, dt: float, env: Dictionary = {}) -> String:
	return submit(player_slot, &"tick_needs", {dt = dt, env = env.duplicate(true)})


## Validates optional & required argument types strictly so flush() can never encounter a runtime type error.
static func _validate_arg_types(op: StringName, args: Dictionary) -> String:
	match op:
		&"rent_room":
			if args.has("nights") and typeof(args["nights"]) != TYPE_INT:
				return "rent_room: arg nights must be int"
		&"sleep_rest":
			if args.has("hours") and typeof(args["hours"]) != TYPE_INT:
				return "sleep_rest: arg hours must be int"
		&"agree_compression":
			if args.has("agree") and typeof(args["agree"]) != TYPE_BOOL:
				return "agree_compression: arg agree must be bool"
		&"add_map_pin":
			if args.has("confidence") and typeof(args["confidence"]) != TYPE_INT:
				return "add_map_pin: arg confidence must be int"
		&"tick_needs":
			if args.has("dt") and not (typeof(args["dt"]) in [TYPE_FLOAT, TYPE_INT]):
				return "tick_needs: arg dt must be float or int"
			if args.has("env") and typeof(args["env"]) != TYPE_DICTIONARY:
				return "tick_needs: arg env must be Dictionary"
	return ""


## Sorts queued commands via CommandBus (arrival, slot, client_seq) and applies them serially.
func flush() -> int:
	return bus.flush()


func _on_bus_sim_command(cmd: GameCommand) -> void:
	tick += 1
	var res := _apply(cmd)
	var rec := {
		arrival = cmd.arrival,
		player_slot = cmd.slot,
		person_id = cmd.actor_id,
		seq = cmd.client_seq,
		op = cmd.op,
		args = cmd.args.duplicate(true),
		ok = bool(res.ok),
		reason = String(res.get("reason", "")),
	}
	command_log.append(rec)
	if bool(res.ok):
		command_applied.emit(rec)
	else:
		command_rejected.emit(cmd.slot, cmd.op, rec.reason)


func _apply(cmd: GameCommand) -> Dictionary:
	var s: int = cmd.slot
	if not _players.has(s):
		return {ok = false, reason = "unknown player_slot %d" % s}
	var p: Dictionary = _players[s]
	var a: Dictionary = cmd.args
	match cmd.op:
		&"rent_room":
			var inn_id := StringName(str(a.get("inn_id", "sunken_flagon")))
			if inn_id == &"":
				return {ok = false, reason = "inn_id cannot be empty"}
			var nights := int(a.get("nights", 1))
			if nights <= 0 or nights > MAX_NIGHTS:
				return {ok = false, reason = "invalid nights %d (must be 1..%d)" % [nights, MAX_NIGHTS]}
			var cost := INN_ROOM_RATE * nights
			if cost <= 0 or int(p.coin) < cost:
				return {ok = false, reason = "insufficient coin for room (%d < %d)" % [int(p.coin), cost]}
			p.coin = int(p.coin) - cost
			var leases: Dictionary = p.leases
			var cur_nights: int = int(leases.get(inn_id, 0))
			if cur_nights + nights > MAX_NIGHTS:
				p.coin = int(p.coin) + cost
				return {ok = false, reason = "lease cap exceeded for %s" % inn_id}
			leases[inn_id] = cur_nights + nights
			p.rented_room = {active = true, inn_id = inn_id, nights_left = int(leases[inn_id])}
			_add_journal_entry(p, &"lodging", "Rented room at %s" % display_name(inn_id), "Paid %d copper for %d night(s)." % [cost, nights])
			audio.play_sfx(s, &"coin_clink")
			audio.voice_bark(s, &"innkeeper", &"hearthfolk", "Key's on the peg—warm hearth upstairs.")
			return {ok = true}

		&"sleep_rest":
			var hours := int(a.get("hours", 8))
			if hours <= 0 or hours > 24:
				return {ok = false, reason = "invalid sleep hours %d (must be 1..24)" % hours}
			var target_inn := StringName(str(a.get("inn_id", p.rented_room.inn_id)))
			var leases: Dictionary = p.leases
			var avail_nights: int = int(leases.get(target_inn, 0))
			if target_inn == &"" or avail_nights <= 0:
				_emit_deed(&"Trespass", s, {reason = "slept_without_lease"})
				return {ok = false, reason = "no active room lease for slot %d" % s}
			# MULTIPLAYER_READY.md Rule 8: single-player auto-agrees; 2+ active players require agreement.
			if slots.count() <= 1:
				_complete_sleep(s, target_inn, hours)
				world_hour += hours
				return {ok = true}
			if not bool(pending_compression.active):
				pending_compression = {
					active = true,
					id = _next_comp_id,
					kind = &"sleep_rest",
					hours = hours,
					sleepers = {},
					votes = {},
				}
				_next_comp_id += 1
			(pending_compression.sleepers as Dictionary)[s] = target_inn
			(pending_compression.votes as Dictionary)[s] = true
			if _all_active_slots_agreed():
				_resolve_pending_compression()
			return {ok = true}

		&"agree_compression":
			if not bool(pending_compression.active):
				return {ok = false, reason = "no pending time compression request"}
			var agree := bool(a.get("agree", true))
			if not agree:
				pending_compression = {active = false, id = 0, kind = &"", hours = 0, sleepers = {}, votes = {}}
				return {ok = true}
			(pending_compression.votes as Dictionary)[s] = true
			if _all_active_slots_agreed():
				_resolve_pending_compression()
			return {ok = true}

		&"day_labour":
			var wp := StringName(str(a.get("workplace", "")))
			if not WORKPLACES.has(wp):
				return {ok = false, reason = "unknown workplace %s" % wp}
			var spec: Dictionary = WORKPLACES[wp]
			var wage: int = int(spec.wage)
			var hrs: int = int(spec.hours)
			p.coin = mini(MAX_COIN, int(p.coin) + wage)
			p.shifts_worked = int(p.shifts_worked) + 1
			# Rule 8: only single-player unilaterally advances the shared world clock.
			if slots.count() <= 1:
				world_hour += hrs
			var out_good: StringName = spec.output
			market.stock[out_good] = int(market.stock.get(out_good, 0)) + int(spec.out_qty)
			_add_journal_entry(p, &"labour", "Day labour at %s" % display_name(wp), "Worked %dh shift, earned %d copper." % [hrs, wage])
			audio.play_sfx(s, spec.sfx)
			audio.voice_bark(s, wp, &"artisan", String(spec.bark))
			_emit_deed(&"DayLabour", s, {workplace = String(wp), wage = wage})
			return {ok = true}

		&"issue_fine":
			var amt := int(a.get("amount", 0))
			if amt <= 0 or amt > MAX_FINE:
				return {ok = false, reason = "invalid fine amount %d (must be 1..%d)" % [amt, MAX_FINE]}
			var fid := _next_fine_id
			_next_fine_id += 1
			var jur := StringName(str(a.get("jurisdiction", "harrow_ford")))
			var reason := String(a.get("reason", "disturbance"))
			var f := {id = fid, jurisdiction = jur, amount = amt, reason = reason, paid = false, resisted = false}
			(p.fines as Array).append(f)
			p.bounty = mini(MAX_BOUNTY, int(p.bounty) + amt)
			_add_journal_entry(p, &"law", "Fine issued (%s)" % display_name(jur), "Owe %d copper for %s (fine #%d)." % [amt, reason, fid])
			audio.play_sfx(s, &"fine_horn")
			audio.voice_bark(s, &"guard", &"guard", "Halt! Answer the bailiff's fine.")
			return {ok = true}

		&"pay_fine":
			var fid := int(a.get("fine_id", -1))
			var found: Dictionary = _find_fine(p, fid)
			if found.is_empty():
				return {ok = false, reason = "fine %d not found for slot %d" % [fid, s]}
			if bool(found.paid):
				return {ok = false, reason = "fine %d already paid" % fid}
			var amt: int = int(found.amount)
			if amt <= 0 or amt > MAX_FINE:
				return {ok = false, reason = "corrupt fine amount %d" % amt}
			if int(p.coin) < amt:
				return {ok = false, reason = "insufficient coin for fine (%d < %d)" % [int(p.coin), amt]}
			p.coin = int(p.coin) - amt
			found.paid = true
			p.bounty = maxi(0, int(p.bounty) - amt)
			if int(p.bounty) == 0:
				p.wanted = false
			_add_journal_entry(p, &"law", "Paid fine #%d" % fid, "Settled %d copper with %s." % [amt, display_name(found.jurisdiction)])
			audio.play_sfx(s, &"coin_clink")
			audio.voice_bark(s, &"guard", &"guard", "Debt squared. Keep the peace.")
			_emit_deed(&"FinePaid", s, {fine_id = fid, amount = amt})
			return {ok = true}

		&"resist_fine":
			var fid := int(a.get("fine_id", -1))
			var found: Dictionary = _find_fine(p, fid)
			if found.is_empty() or bool(found.paid):
				return {ok = false, reason = "active fine %d not found for slot %d" % [fid, s]}
			var cur_amt: int = int(found.amount)
			var raw_surcharge: int = maxi(5, cur_amt / 2)
			var surcharge: int = mini(MAX_FINE - cur_amt, raw_surcharge)
			found.resisted = true
			found.amount = cur_amt + surcharge
			p.bounty = mini(MAX_BOUNTY, int(p.bounty) + surcharge)
			p.wanted = true
			_add_journal_entry(p, &"law", "Resisted arrest (fine #%d)" % fid, "Bounty increased by %d to %d copper; wanted!" % [surcharge, int(p.bounty)])
			audio.voice_bark(s, &"guard", &"guard", "Resisting the watch! Seize them!")
			_emit_deed(&"ResistArrest", s, {fine_id = fid, bounty = int(p.bounty)})
			return {ok = true}

		&"set_price_mult":
			var good := StringName(str(a.get("good", "")))
			if not BASE_PRICES.has(good):
				return {ok = false, reason = "unknown good %s" % good}
			var raw_mbp := int(a.get("mult_bp", 0))
			if raw_mbp <= 0:
				return {ok = false, reason = "invalid mult_bp %d (must be > 0)" % raw_mbp}
			var mbp := clampi(raw_mbp, MIN_PRICE_MULT_BP, MAX_PRICE_MULT_BP)
			market.price_mult_bp[good] = mbp
			var reason := String(a.get("reason", "market shift"))
			_add_journal_entry(p, &"prices", "Price board: %s" % display_name(good), "%s now trades at %d/%d copper (%s)." % [display_name(good), buy_price(good), sell_price(good), reason])
			return {ok = true}

		&"market_buy":
			var good := StringName(str(a.get("good", "")))
			var qty := int(a.get("qty", 0))
			if qty <= 0 or qty > MAX_QTY:
				return {ok = false, reason = "invalid qty %d (must be 1..%d)" % [qty, MAX_QTY]}
			if not BASE_PRICES.has(good):
				return {ok = false, reason = "unknown good %s" % good}
			var avail: int = int(market.stock.get(good, 0))
			if avail < qty:
				return {ok = false, reason = "market short on %s (%d < %d)" % [good, avail, qty]}
			var unit := buy_price(good)
			var total := unit * qty
			if total <= 0 or int(p.coin) < total:
				return {ok = false, reason = "insufficient coin (%d < %d)" % [int(p.coin), total]}
			p.coin = int(p.coin) - total
			market.merchant_coin = mini(MAX_COIN, int(market.merchant_coin) + total)
			market.stock[good] = avail - qty
			p.inventory[good] = int(p.inventory.get(good, 0)) + qty
			_add_journal_entry(p, &"trade", "Bought %dx %s" % [qty, display_name(good)], "Paid %d copper (%d each) at %s." % [total, unit, display_name(market.settlement_id)])
			audio.play_sfx(s, &"coin_clink")
			audio.voice_bark(s, &"merchant", &"merchant", "Fine goods, fair weight.")
			return {ok = true}

		&"market_sell":
			var good := StringName(str(a.get("good", "")))
			var qty := int(a.get("qty", 0))
			if qty <= 0 or qty > MAX_QTY:
				return {ok = false, reason = "invalid qty %d (must be 1..%d)" % [qty, MAX_QTY]}
			if not BASE_PRICES.has(good):
				return {ok = false, reason = "unknown good %s" % good}
			var have: int = int(p.inventory.get(good, 0))
			if have < qty:
				return {ok = false, reason = "slot %d short on %s (%d < %d)" % [s, good, have, qty]}
			var unit := sell_price(good)
			var payout := unit * qty
			if payout <= 0 or int(market.merchant_coin) < payout:
				return {ok = false, reason = "merchant purse too low (%d < %d)" % [int(market.merchant_coin), payout]}
			p.inventory[good] = have - qty
			p.coin = mini(MAX_COIN, int(p.coin) + payout)
			market.merchant_coin = int(market.merchant_coin) - payout
			market.stock[good] = int(market.stock.get(good, 0)) + qty
			_add_journal_entry(p, &"trade", "Sold %dx %s" % [qty, display_name(good)], "Received %d copper (%d each) at %s." % [payout, unit, display_name(market.settlement_id)])
			audio.play_sfx(s, &"coin_clink")
			audio.voice_bark(s, &"merchant", &"merchant", "Always buying—here's your coin.")
			return {ok = true}

		&"discover_tile":
			var tile_v: Variant = a.get("tile", null)
			if typeof(tile_v) != TYPE_VECTOR2I:
				return {ok = false, reason = "discover_tile: tile must be Vector2i"}
			var tile: Vector2i = tile_v
			var kind := StringName(str(a.get("kind", "temperate_meadow")))
			(p.map_discovered as Dictionary)[tile] = kind
			return {ok = true}

		&"add_map_pin":
			var pos_v: Variant = a.get("pos", null)
			if typeof(pos_v) != TYPE_VECTOR2I:
				return {ok = false, reason = "add_map_pin: pos must be Vector2i"}
			var pos: Vector2i = pos_v
			var label := String(a.get("label", ""))
			var conf := clampi(int(a.get("confidence", 100)), 0, 100)
			(p.map_pins as Array).append({pos = pos, label = label, confidence = conf})
			return {ok = true}

		&"add_journal":
			var kind := StringName(str(a.get("kind", "note")))
			var title := String(a.get("title", ""))
			var body := String(a.get("body", ""))
			_add_journal_entry(p, kind, title, body)
			return {ok = true}

		&"tick_needs":
			var dt := float(a.get("dt", 0.0))
			if dt <= 0.0 or dt > 60.0:
				return {ok = false, reason = "invalid tick_needs dt %.3f" % dt}
			var env: Dictionary = a.get("env", {})
			needs.tick_slot(s, dt, env)
			return {ok = true}

		_:
			return {ok = false, reason = "unhandled surface op %s" % cmd.op}


func _all_active_slots_agreed() -> bool:
	var votes: Dictionary = pending_compression.get("votes", {})
	var active := slots.players()
	if active.is_empty():
		return false
	for row: Dictionary in active:
		if not bool(votes.get(int(row["slot"]), false)):
			return false
	return true


func _resolve_pending_compression() -> void:
	var hours: int = int(pending_compression.hours)
	var sleepers: Dictionary = pending_compression.sleepers
	world_hour += hours
	var skeys := sleepers.keys()
	skeys.sort()
	for sl: int in skeys:
		_complete_sleep(sl, StringName(sleepers[sl]), hours)
	pending_compression = {active = false, id = 0, kind = &"", hours = 0, sleepers = {}, votes = {}}


func _complete_sleep(s: int, inn_id: StringName, hours: int) -> void:
	var p: Dictionary = _players[s]
	var leases: Dictionary = p.leases
	var left: int = maxi(0, int(leases.get(inn_id, 0)) - 1)
	if left <= 0:
		leases.erase(inn_id)
	else:
		leases[inn_id] = left
	if p.rented_room.inn_id == inn_id:
		p.rented_room.nights_left = left
		p.rented_room.active = left > 0
	p.hp = int(p.max_hp)
	p.rest_count = int(p.rest_count) + 1
	needs.warm_and_dry(s)
	_add_journal_entry(p, &"rest", "Rested at %s" % display_name(inn_id), "Slept %dh; HP restored to %d, warmed and dried." % [hours, int(p.hp)])
	audio.play_sfx(s, &"sleep_chime")


func _find_fine(p: Dictionary, fid: int) -> Dictionary:
	for f: Dictionary in p.fines:
		if int(f.id) == fid:
			return f
	return {}


func _add_journal_entry(p: Dictionary, kind: StringName, title: String, body: String) -> void:
	(p.journal as Array).append({
		tick = tick,
		hour = world_hour,
		kind = kind,
		title = title,
		body = body,
	})


func _emit_deed(kind: StringName, player_slot: int, payload: Dictionary) -> void:
	var d := {
		tick = tick,
		hour = world_hour,
		kind = kind,
		player_slot = player_slot,
		person_id = int(_players[player_slot].person_id),
		payload = payload.duplicate(true),
	}
	deeds_log.append(d)
	deed_emitted.emit(d)


# ---------- deterministic hashing & replay ----------

func slot_hash(player_slot: int) -> int:
	var p: Dictionary = _players[player_slot]
	var inv_keys := (p.inventory as Dictionary).keys()
	inv_keys.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	var inv_arr := []
	for k: StringName in inv_keys:
		inv_arr.append([String(k), int(p.inventory[k])])
	var lease_keys := (p.leases as Dictionary).keys()
	lease_keys.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	var lease_arr := []
	for lk: StringName in lease_keys:
		lease_arr.append([String(lk), int(p.leases[lk])])
	var tile_keys := (p.map_discovered as Dictionary).keys()
	tile_keys.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y if a.y != b.y else a.x < b.x)
	var tile_arr := []
	for t: Vector2i in tile_keys:
		tile_arr.append([t, String(p.map_discovered[t])])
	return hash([
		int(p.player_slot),
		int(p.person_id),
		int(p.coin),
		int(p.hp),
		inv_arr,
		lease_arr,
		p.rented_room,
		p.fines,
		bool(p.wanted),
		int(p.bounty),
		int(p.shifts_worked),
		int(p.rest_count),
		tile_arr,
		p.map_pins,
		p.journal,
		needs.slot_hash(player_slot),
	])


func state_hash() -> int:
	var pkeys := _players.keys()
	pkeys.sort()
	var ph := []
	for s: int in pkeys:
		ph.append(slot_hash(s))
	var mkeys := BASE_PRICES.keys()
	mkeys.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	var mh := []
	for g: StringName in mkeys:
		mh.append([String(g), int(market.stock[g]), int(market.price_mult_bp[g])])
	return hash([seed, tick, world_hour, int(market.merchant_coin), mh, ph, deeds_log.size(), pending_compression])


## Replays a recorded command_log from scratch on a fresh ValleySurfaces instance.
static func replay(p_seed: int, player_inits: Array, log_cmds: Array) -> ValleySurfaces:
	var sim := ValleySurfaces.new(p_seed)
	for init_d: Dictionary in player_inits:
		sim.join_player(int(init_d.player_slot), int(init_d.person_id), int(init_d.coin))
		if init_d.has("hp"):
			sim.set_hp(int(init_d.player_slot), int(init_d.hp))
	for rec: Dictionary in log_cmds:
		sim.submit(int(rec.player_slot), rec.op, rec.args)
		sim.flush()
	return sim
