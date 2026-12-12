class_name ValleySurfaces
extends RefCounted
## M4 Player Gameplay Surfaces (GAME_PLAN §6 M4, GAPS G-6/G-18/G-20/G-26/G-29/G-31/G-55).
## Strictly multiplayer-ready (MULTIPLAYER_READY.md):
##   - ZERO player singletons; every piece of state is keyed by `player_slot: int` (and `person_id: int`).
##   - Every player action enters via a deterministic command queue (`submit()` -> `flush()`),
##     validated through PlayerSlots + CommandOps and sorted by (arrival, player_slot, seq).
##   - Fixed-point integer basis points (BP = 10000) for all money, wages, fines, and dynamic market prices.
##
## Covers:
##   * Rented inn rooms & sleep/rest (restores HP & warmth, consumes lease, advances world clock)
##   * Day labour at smithy / sawmill / farmstead (pays wages, advances shift, feeds settlement stock)
##   * Fines & justice (issue / pay / resist -> bounty escalation & wanted flag per player slot)
##   * Market shop with dynamic local settlement price multipliers (8 basic goods, finite stock & purse)
##   * Per-player local map fog-of-war + map pins + per-player journal (deeds, quests, observed prices)

signal command_applied(record: Dictionary)
signal command_rejected(player_slot: int, op: StringName, reason: String)
signal deed_emitted(deed: Dictionary)

const BP := 10000
const MIN_PRICE_MULT_BP := 2500      # 0.25x floor (GAME_PLAN §4.4)
const MAX_PRICE_MULT_BP := 40000     # 4.00x ceiling (GAME_PLAN §4.4)
const SELL_RATIO_BP := 7500          # merchants buy at 75% of current local price
const INN_ROOM_RATE := 12            # copper coins per night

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

var seed := 1
var slots: PlayerSlots
var needs: NeedsSim
var audio: MaterialAudio
var world_hour := 8                  # authoritative world sim clock (hours since day 0 00:00)
var tick := 0
var _players: Dictionary = {}        # player_slot -> PlayerState Dictionary
var _queue: Array[Dictionary] = []   # pending commands before flush()
var _seq_by_slot: Dictionary = {}    # player_slot -> last seq
var _next_fine_id := 1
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
	needs = p_needs if p_needs != null else NeedsSim.new(NeedsSim.MODE_WET_COLD)
	audio = p_audio if p_audio != null else MaterialAudio.new()
	_register_ops()
	_init_market()


static func _register_ops() -> void:
	for op_spec: Array in [
		[&"rent_room",      ["inn_id"]],
		[&"sleep_rest",     []],
		[&"day_labour",     ["workplace"]],
		[&"issue_fine",     ["jurisdiction", "amount", "reason"]],
		[&"pay_fine",       ["fine_id"]],
		[&"resist_fine",    ["fine_id"]],
		[&"set_price_mult", ["good", "mult_bp"]],
		[&"market_buy",     ["good", "qty"]],
		[&"market_sell",    ["good", "qty"]],
		[&"discover_tile",  ["tile", "kind"]],
		[&"add_map_pin",    ["pos", "label"]],
		[&"add_journal",    ["kind", "title", "body"]],
	]:
		CommandOps.register(op_spec[0], CommandOps.Route.SIM, op_spec[1])
	CommandOps.register(&"swim", CommandOps.Route.BUBBLE, ["vertical"])


func _init_market() -> void:
	market.stock = {}
	market.price_mult_bp = {}
	for g: StringName in BASE_PRICES:
		market.stock[g] = 40
		market.price_mult_bp[g] = BP


## Registers a player slot (isolated per-slot wallet, vitals, lease, fines, inventory, map, journal).
func join_player(player_slot: int, person_id: int, starting_coin := 100) -> int:
	var assigned := slots.join(person_id, tick, player_slot)
	var inv := {}
	for g: StringName in BASE_PRICES:
		inv[g] = 0
	_players[assigned] = {
		player_slot = assigned,
		person_id = person_id,
		coin = starting_coin,
		hp = 100,
		max_hp = 100,
		inventory = inv,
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
	_seq_by_slot[assigned] = 0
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


# ---------- deterministic command queue ----------

## Queues one command for `player_slot`. Validates op & slot ownership immediately.
func submit(player_slot: int, op: StringName, args: Dictionary = {}) -> String:
	if not _players.has(player_slot):
		var err := "unknown player_slot %d" % player_slot
		command_rejected.emit(player_slot, op, err)
		return err
	var why := CommandOps.check_args(op, args)
	if why != "":
		command_rejected.emit(player_slot, op, why)
		return why
	var seq: int = int(_seq_by_slot[player_slot]) + 1
	_seq_by_slot[player_slot] = seq
	_queue.append({
		arrival = tick,
		player_slot = player_slot,
		person_id = int(_players[player_slot].person_id),
		seq = seq,
		op = op,
		args = args.duplicate(true),
	})
	return ""


## Sorts queued commands by (arrival, player_slot, seq) and applies them serially.
func flush() -> int:
	if _queue.is_empty():
		return 0
	var batch := _queue
	_queue = []
	batch.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.arrival) != int(b.arrival):
			return int(a.arrival) < int(b.arrival)
		if int(a.player_slot) != int(b.player_slot):
			return int(a.player_slot) < int(b.player_slot)
		return int(a.seq) < int(b.seq)
	)
	for cmd: Dictionary in batch:
		tick += 1
		var res := _apply(cmd)
		var rec := cmd.duplicate(true)
		rec.ok = bool(res.ok)
		rec.reason = String(res.get("reason", ""))
		command_log.append(rec)
		if bool(res.ok):
			command_applied.emit(rec)
		else:
			command_rejected.emit(int(cmd.player_slot), cmd.op, rec.reason)
	return batch.size()


func _apply(cmd: Dictionary) -> Dictionary:
	var s: int = int(cmd.player_slot)
	var p: Dictionary = _players[s]
	var a: Dictionary = cmd.args
	match cmd.op:
		&"rent_room":
			var inn_id := StringName(str(a.get("inn_id", "sunken_flagon")))
			var nights := maxi(1, int(a.get("nights", 1)))
			var cost := INN_ROOM_RATE * nights
			if int(p.coin) < cost:
				return {ok = false, reason = "insufficient coin for room (%d < %d)" % [int(p.coin), cost]}
			p.coin = int(p.coin) - cost
			p.rented_room = {active = true, inn_id = inn_id, nights_left = int(p.rented_room.nights_left) + nights}
			_add_journal_entry(p, &"lodging", "Rented room at %s" % inn_id, "Paid %d copper for %d night(s)." % [cost, nights])
			audio.play_sfx(s, &"coin_clink")
			audio.voice_bark(s, &"innkeeper", &"hearthfolk", "Key's on the peg—warm hearth upstairs.")
			return {ok = true}

		&"sleep_rest":
			var hours := clampi(int(a.get("hours", 8)), 1, 24)
			var lease: Dictionary = p.rented_room
			if not bool(lease.active) or int(lease.nights_left) <= 0:
				_emit_deed(&"Trespass", s, {reason = "slept_without_lease"})
				return {ok = false, reason = "no active room lease for slot %d" % s}
			lease.nights_left = int(lease.nights_left) - 1
			if int(lease.nights_left) <= 0:
				lease.active = false
			p.hp = int(p.max_hp)
			p.rest_count = int(p.rest_count) + 1
			needs.warm_and_dry(s)
			world_hour += hours
			_add_journal_entry(p, &"rest", "Rested at %s" % lease.inn_id, "Slept %dh; HP restored to %d, warmed and dried." % [hours, int(p.hp)])
			audio.play_sfx(s, &"sleep_chime")
			return {ok = true}

		&"day_labour":
			var wp := StringName(str(a.get("workplace", "")))
			if not WORKPLACES.has(wp):
				return {ok = false, reason = "unknown workplace %s" % wp}
			var spec: Dictionary = WORKPLACES[wp]
			var wage: int = int(spec.wage)
			var hrs: int = int(spec.hours)
			p.coin = int(p.coin) + wage
			p.shifts_worked = int(p.shifts_worked) + 1
			world_hour += hrs
			var out_good: StringName = spec.output
			market.stock[out_good] = int(market.stock.get(out_good, 0)) + int(spec.out_qty)
			_add_journal_entry(p, &"labour", "Day labour at %s" % wp, "Worked %dh shift, earned %d copper." % [hrs, wage])
			audio.play_sfx(s, spec.sfx)
			audio.voice_bark(s, wp, &"artisan", String(spec.bark))
			_emit_deed(&"DayLabour", s, {workplace = String(wp), wage = wage})
			return {ok = true}

		&"issue_fine":
			var fid := _next_fine_id
			_next_fine_id += 1
			var amt := maxi(1, int(a.get("amount", 10)))
			var jur := StringName(str(a.get("jurisdiction", "harrow_ford")))
			var reason := String(a.get("reason", "disturbance"))
			var f := {id = fid, jurisdiction = jur, amount = amt, reason = reason, paid = false, resisted = false}
			(p.fines as Array).append(f)
			p.bounty = int(p.bounty) + amt
			_add_journal_entry(p, &"law", "Fine issued (%s)" % jur, "Owe %d copper for %s (fine #%d)." % [amt, reason, fid])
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
			if int(p.coin) < amt:
				return {ok = false, reason = "insufficient coin for fine (%d < %d)" % [int(p.coin), amt]}
			p.coin = int(p.coin) - amt
			found.paid = true
			p.bounty = maxi(0, int(p.bounty) - amt)
			if int(p.bounty) == 0:
				p.wanted = false
			_add_journal_entry(p, &"law", "Paid fine #%d" % fid, "Settled %d copper with %s." % [amt, found.jurisdiction])
			audio.play_sfx(s, &"coin_clink")
			audio.voice_bark(s, &"guard", &"guard", "Debt squared. Keep the peace.")
			_emit_deed(&"FinePaid", s, {fine_id = fid, amount = amt})
			return {ok = true}

		&"resist_fine":
			var fid := int(a.get("fine_id", -1))
			var found: Dictionary = _find_fine(p, fid)
			if found.is_empty() or bool(found.paid):
				return {ok = false, reason = "active fine %d not found for slot %d" % [fid, s]}
			found.resisted = true
			var surcharge := maxi(5, int(found.amount) / 2)
			found.amount = int(found.amount) + surcharge
			p.bounty = int(p.bounty) + surcharge
			p.wanted = true
			_add_journal_entry(p, &"law", "Resisted arrest (fine #%d)" % fid, "Bounty increased by %d to %d copper; wanted!" % [surcharge, int(p.bounty)])
			audio.voice_bark(s, &"guard", &"guard", "Resisting the watch! Seize them!")
			_emit_deed(&"ResistArrest", s, {fine_id = fid, bounty = int(p.bounty)})
			return {ok = true}

		&"set_price_mult":
			var good := StringName(str(a.get("good", "")))
			if not BASE_PRICES.has(good):
				return {ok = false, reason = "unknown good %s" % good}
			var mbp := clampi(int(a.get("mult_bp", BP)), MIN_PRICE_MULT_BP, MAX_PRICE_MULT_BP)
			market.price_mult_bp[good] = mbp
			var reason := String(a.get("reason", "market_shift"))
			_add_journal_entry(p, &"prices", "Price board: %s" % good, "%s now trades at %d/%d copper (%s)." % [good, buy_price(good), sell_price(good), reason])
			return {ok = true}

		&"market_buy":
			var good := StringName(str(a.get("good", "")))
			var qty := maxi(1, int(a.get("qty", 1)))
			if not BASE_PRICES.has(good):
				return {ok = false, reason = "unknown good %s" % good}
			var avail: int = int(market.stock.get(good, 0))
			if avail < qty:
				return {ok = false, reason = "market short on %s (%d < %d)" % [good, avail, qty]}
			var unit := buy_price(good)
			var total := unit * qty
			if int(p.coin) < total:
				return {ok = false, reason = "insufficient coin (%d < %d)" % [int(p.coin), total]}
			p.coin = int(p.coin) - total
			market.merchant_coin = int(market.merchant_coin) + total
			market.stock[good] = avail - qty
			p.inventory[good] = int(p.inventory.get(good, 0)) + qty
			_add_journal_entry(p, &"trade", "Bought %dx %s" % [qty, good], "Paid %d copper (%d each) at %s." % [total, unit, market.settlement_id])
			audio.play_sfx(s, &"coin_clink")
			audio.voice_bark(s, &"merchant", &"merchant", "Fine goods, fair weight.")
			return {ok = true}

		&"market_sell":
			var good := StringName(str(a.get("good", "")))
			var qty := maxi(1, int(a.get("qty", 1)))
			if not BASE_PRICES.has(good):
				return {ok = false, reason = "unknown good %s" % good}
			var have: int = int(p.inventory.get(good, 0))
			if have < qty:
				return {ok = false, reason = "slot %d short on %s (%d < %d)" % [s, good, have, qty]}
			var unit := sell_price(good)
			var payout := unit * qty
			if int(market.merchant_coin) < payout:
				return {ok = false, reason = "merchant purse too low (%d < %d)" % [int(market.merchant_coin), payout]}
			p.inventory[good] = have - qty
			p.coin = int(p.coin) + payout
			market.merchant_coin = int(market.merchant_coin) - payout
			market.stock[good] = int(market.stock.get(good, 0)) + qty
			_add_journal_entry(p, &"trade", "Sold %dx %s" % [qty, good], "Received %d copper (%d each) at %s." % [payout, unit, market.settlement_id])
			audio.play_sfx(s, &"coin_clink")
			audio.voice_bark(s, &"merchant", &"merchant", "Always buying—here's your coin.")
			return {ok = true}

		&"discover_tile":
			var tile: Vector2i = a.get("tile", Vector2i.ZERO)
			var kind := StringName(str(a.get("kind", "meadow")))
			(p.map_discovered as Dictionary)[tile] = kind
			return {ok = true}

		&"add_map_pin":
			var pos: Vector2i = a.get("pos", Vector2i.ZERO)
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

		_:
			return {ok = false, reason = "unhandled surface op %s" % cmd.op}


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
	return hash([seed, tick, world_hour, int(market.merchant_coin), mh, ph, deeds_log.size()])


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
