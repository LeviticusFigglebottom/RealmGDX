class_name WarBand
extends RefCounted
## The war band (GAME_PLAN 1 pillar P5: "you can lead a war band of up to about 20 with orders you could shout"):
## the authoritative, node-free state of every player slot's band. No unit selection, no tactical map: the leader
## shouts one of four orders to the whole band (FOLLOW, HOLD, CHARGE, FALL BACK) and each member acts on it.
##
## Per player slot (MULTIPLAYER_READY rule 1, no singleton): the members (recruited companions from CompanionParty
## and sworn retainers hired for coin), the order in force, the HOLD point, and the battle morale (the slot's
## CompanionRetinueSim gauge). Every change is a command (rule 2): `execute(GameCommand)` with the ops registered in
## CommandOps (warband_order, warband_hire, warband_muster, warband_dismiss); presentation (ValleyWarBand) only
## submits commands and reads state. Draws are RealmRng counter draws keyed by (slot, member number, n), never
## randf. Size cap: `max_size` in data/combat/warband.json (default 20), read live on every hire through
## `max_size_fn` (the valley lets a host override `player.warband_cap` in GameSession.config_overrides win), never
## above HARD_CAP. (Not a schema.json knob yet: every schema knob is compiled into Chronicle's knob_ids.h, whose
## fingerprint the committed Windows DLLs check at create_world; adding one needs a Chronicle rebuild on Windows.)
##
## Words and fighting numbers are data/combat/warband.json (WarBandData).

signal order_given(slot: int, order: String, rec: Dictionary)
signal member_joined(slot: int, member: Dictionary)
signal member_left(slot: int, member: Dictionary, why: String)
signal morale_changed(slot: int, state: String, milli: int)
## A sellsword contract was signed, served, broken or paid off (SellswordContract): rec {event, company, line, ...}.
signal contract_event(slot: int, rec: Dictionary)

const ValleyNames := preload("res://people/valley_names.gd")
const SCHEMA_VERSION := 1
const HARD_CAP := 20
const KNOB := "player.warband_cap"
const ROW_BASE := 100000          # ValleyCombatEncounters target-row slot of a member: ROW_BASE + slot * 1000 + num
const OFFER_STEP := 331            # how far apart the draws of the men at the rail lie (offers)
const STREAM := RealmRng.STREAM_CNT_TEXT
const STREAM_FIGHT := RealmRng.STREAM_MON_RESPONSE
const OPS := [&"warband_order", &"warband_hire", &"warband_muster", &"warband_dismiss", &"warband_pay", &"warband_contract",
	&"warband_break", &"warband_merc_pay"]
const PRICE_KNOB := "player.sellsword_price_mult"

var world_seed := 1
## () -> int: the live cap (the valley: a host override, else the data). Defaults to the data.
var max_size_fn: Callable = Callable()
## Lane M (rank verbs): slot -> how many the slot's faction rank lets it lead (ValleyRankVerbs.max_band_size), or
## invalid for no rank limit. The slot's cap is min(max_size(), max(rank_floor, that)); see cap_for().
var slot_cap_fn: Callable = Callable()
## (slot) -> int coin in the slot's one purse, -1 when it has none.
var purse_coin_fn: Callable = Callable()
## (slot, cp) -> bool: debits the slot's one purse (ValleySurfaces then every mirror).
var purse_debit_fn: Callable = Callable()
## (slot) -> Array[Dictionary]: the slot's recruited companions (CompanionParty.get_party).
var companions_fn: Callable = Callable()
## () -> float: the live wage multiplier (the valley: a host's `player.warband_wage_mult` override, else the data's
## `wages.mult`). Invalid: the data's.
var wage_mult_fn: Callable = Callable()
## () -> int: today's day number (the valley: Chronicle tick / 1440). Invalid: wages wait for the first settle_days.
var today_fn: Callable = Callable()
## () -> float: the live sellsword price multiplier (the valley: a host's `player.sellsword_price_mult` override, else
## data/combat/sellswords.json `price_mult`; 0 = no contracts). Invalid: the data's.
var contract_price_mult_fn: Callable = Callable()
var retinue: CompanionRetinueSim = null
## Cloud SK: the skill book whose leadership perks act on this band (set by the walked valley's presence hooks; derived,
## not saved; null: every number stays the data's).
var skill_book: SkillBook = null
var _slots: Dictionary = {}       # slot -> state (see _new_state)
var command_log: Array = []       # {slot, op, args, ok, error}


static func _ops_registered() -> bool:
	var ok := true
	ok = CommandOps.register(&"warband_order", CommandOps.Route.BUBBLE, ["order"]) and ok
	ok = CommandOps.register(&"warband_hire", CommandOps.Route.BUBBLE, ["kind"]) and ok
	ok = CommandOps.register(&"warband_muster", CommandOps.Route.BUBBLE, []) and ok
	ok = CommandOps.register(&"warband_dismiss", CommandOps.Route.BUBBLE, ["member"]) and ok
	ok = CommandOps.register(&"warband_pay", CommandOps.Route.BUBBLE, []) and ok
	ok = CommandOps.register(&"warband_contract", CommandOps.Route.BUBBLE, ["company", "days"]) and ok
	ok = CommandOps.register(&"warband_break", CommandOps.Route.BUBBLE, []) and ok
	ok = CommandOps.register(&"warband_merc_pay", CommandOps.Route.BUBBLE, ["company"]) and ok
	return ok


func _init(p_seed: int = 1) -> void:
	world_seed = p_seed
	_ops_registered()
	retinue = CompanionRetinueSim.new(p_seed)


## The data's cap (data/combat/warband.json `max_size`, 20), clamped to HARD_CAP; read from the file each call.
static func data_max_size() -> int:
	var raw: Variant = DataRoot.load_json("combat/warband.json")
	if raw is Dictionary and ((raw as Dictionary).get("max_size") is int or (raw as Dictionary).get("max_size") is float):
		return clampi(int((raw as Dictionary)["max_size"]), 0, HARD_CAP)
	return HARD_CAP


## The band size this slot may lead now: the live cap, lowered by the slot's rank but never below the data's
## `rank_floor` (anyone may hire a few swords; data/progression/rank_privileges.json lifts it from Warden up).
func cap_for(slot: int) -> int:
	var cap := max_size()
	if slot_cap_fn.is_valid():
		var v: Variant = slot_cap_fn.call(slot)
		if (v is int or v is float) and not (v is bool):
			cap = mini(cap, maxi(rank_floor(), int(v)) + int(sk_fx(slot, "leadership.band_cap_add", "band", 0.0)))  # cloud SK
	return cap


## Cloud SK: a leadership key's value for `slot` (`ident` without a book).
func sk_fx(slot: int, key: String, scope: String, ident: float) -> float:
	return skill_book.fx(slot, key, scope) if skill_book != null and skill_book.has_slot(slot) else ident


static func rank_floor() -> int:
	return clampi(int(WarBandData.doc().get("rank_floor", HARD_CAP)), 0, HARD_CAP)


func max_size() -> int:
	if max_size_fn.is_valid():
		var v: Variant = max_size_fn.call()
		if (v is int or v is float) and not (v is bool):
			return clampi(int(v), 0, HARD_CAP)
	return data_max_size()


# ------------------------------------------------------------------ slots

func _new_state(slot: int) -> Dictionary:
	return {"slot": slot, "order": "follow", "hold": [0, 0, 0], "hold_yaw_mrad": 0, "next_num": 1, "members": [],
		"shouts": 0, "hires": 0, "kills": 0, "losses": 0, "rally_t": -1000.0, "wage_day": -1, "wages_paid": 0, "deserted": 0,
		"paid_ahead_cp": 0, "contract": {}, "merc": {}, "march_army": 0, "offers": {}}


func ensure_slot(slot: int) -> Dictionary:
	if slot < 0 or slot > 254:
		return {}
	if not _slots.has(slot):
		_slots[slot] = _new_state(slot)
		retinue.register_slot(slot)
	return _slots[slot]


func has_slot(slot: int) -> bool:
	return _slots.has(slot)


func slots() -> Array[int]:
	var out: Array[int] = []
	for s: Variant in _slots.keys():
		out.append(int(s))
	out.sort()
	return out


func state(slot: int) -> Dictionary:
	return _slots.get(slot, {})


func members(slot: int) -> Array:
	return (state(slot).get("members", []) as Array)


func living(slot: int) -> Array:
	var out: Array = []
	for m: Dictionary in members(slot):
		if bool(m["alive"]):
			out.append(m)
	return out


func order_of(slot: int) -> String:
	return String(state(slot).get("order", "follow"))


func member(slot: int, member_id: String) -> Dictionary:
	for m: Dictionary in members(slot):
		if String(m["id"]) == member_id:
			return m
	return {}


## The ValleyCombatEncounters target-row slot of a member (distinct from every player slot).
static func row_slot(slot: int, num: int) -> int:
	return ROW_BASE + slot * 1000 + num


func hold_point(slot: int) -> Vector3:
	var h: Array = state(slot).get("hold", [0, 0, 0])
	return Vector3(float(h[0]), float(h[1]), float(h[2])) / 100.0


func hold_yaw(slot: int) -> float:
	return float(state(slot).get("hold_yaw_mrad", 0)) / 1000.0


# ------------------------------------------------------------------ morale (CompanionRetinueSim)

func morale_milli(slot: int) -> int:
	ensure_slot(slot)
	return int(retinue.get_slot_state(slot).get("morale_milli", CompanionRetinueSim.MORALE_DEFAULT))


func morale_state(slot: int) -> String:
	ensure_slot(slot)
	return String(retinue.get_slot_state(slot).get("morale_state", "steady"))


func is_routed(slot: int) -> bool:
	return morale_state(slot) == "routed"


func morale_shock(slot: int, kind: String) -> Dictionary:
	ensure_slot(slot)
	var r := retinue.apply_morale_shock(slot, kind, roundi(1000.0 * sk_fx(slot, "leadership.shock_mult", "band", 1.0)))  # cloud SK
	if bool(r.get("ok", false)) and String(r.get("state_before", "")) != String(r.get("state_after", "")):
		morale_changed.emit(slot, String(r["state_after"]), int(r["morale_after"]))
	return r


func morale_restore(slot: int, kind: String) -> Dictionary:
	ensure_slot(slot)
	var r := retinue.restore_morale(slot, kind)
	if bool(r.get("ok", false)) and String(r.get("state_before", "")) != String(r.get("state_after", "")):
		morale_changed.emit(slot, String(r["state_after"]), int(r["morale_after"]))
	return r


func _set_morale(slot: int, milli: int) -> void:
	ensure_slot(slot)
	var st: Dictionary = retinue.slot_retinues[str(slot)]
	st["morale_milli"] = clampi(milli, CompanionRetinueSim.MORALE_MIN, CompanionRetinueSim.MORALE_MAX)
	st["morale_state"] = CompanionRetinueSim._classify_morale_state(int(st["morale_milli"]))


# ------------------------------------------------------------------ commands

## Applies one player command. `cmd.slot` is the leader's slot; ops: warband_order {order, at: Vector3, yaw},
## warband_hire {kind}, warband_muster {}, warband_dismiss {member}. Returns {ok, error, ...}.
func execute(cmd: GameCommand) -> Dictionary:
	var res: Dictionary
	var why := CommandOps.check_args(cmd.op, cmd.args)
	if not (cmd.op in OPS):
		res = {"ok": false, "error": "not a war band op: %s" % cmd.op}
	elif why != "":
		res = {"ok": false, "error": why}
	elif cmd.slot < 0 or cmd.slot > 254:
		res = {"ok": false, "error": "invalid slot %d" % cmd.slot}
	else:
		match cmd.op:
			&"warband_order":
				res = _order(cmd.slot, String(cmd.args["order"]), cmd.args.get("at", Vector3.ZERO), float(cmd.args.get("yaw", 0.0)), float(cmd.args.get("now", 0.0)))
			&"warband_hire":
				res = _hire(cmd.slot, String(cmd.args["kind"]))
			&"warband_muster":
				res = _muster(cmd.slot)
			&"warband_dismiss":
				if String(member(cmd.slot, String(cmd.args["member"])).get("source", "")) == SellswordContract.SOURCE:
					res = {"ok": false, "error": "under contract"}      # a company leaves whole: break the contract at its camp
				else:
					res = _dismiss(cmd.slot, String(cmd.args["member"]), "dismissed")
			&"warband_pay":
				res = _pay_ahead(cmd.slot, int(cmd.args.get("ahead_days", 0))) if int(cmd.args.get("ahead_days", 0)) > 0 else _pay_arrears(cmd.slot)
			&"warband_contract":
				res = SellswordContract.sign(self, cmd.slot, String(cmd.args["company"]), int(cmd.args["days"]))
			&"warband_break":
				res = SellswordContract.break_contract(self, cmd.slot)
			&"warband_merc_pay":
				res = SellswordContract.pay_debt(self, cmd.slot, String(cmd.args["company"]))
	command_log.append({"slot": cmd.slot, "op": String(cmd.op), "ok": bool(res.get("ok", false)), "error": String(res.get("error", ""))})
	if command_log.size() > 256:
		command_log = command_log.slice(128)
	return res


## Convenience: builds the command and executes it.
## `client_seq`: the number the slot's row gave the command that asks for this; 0, as everywhere, when the host itself asks. The band
## keeps no count of its own: a second counter for one slot is what took the player's keys at the inn (CommandSource).
func submit(slot: int, op: StringName, args: Dictionary = {}, actor_id: int = 0, client_seq: int = 0) -> Dictionary:
	ensure_slot(slot)
	return execute(GameCommand.make(actor_id, op, args, slot, client_seq))


func _order(slot: int, order: String, at: Variant, yaw: float, now: float) -> Dictionary:
	if not (order in WarBandData.order_ids()):
		return {"ok": false, "error": "unknown order %s" % order}
	var st := ensure_slot(slot)
	var live := living(slot)
	if live.is_empty():
		return {"ok": false, "error": "empty", "line": WarBandData.caption("empty")}
	var prev := String(st["order"])
	st["order"] = order
	st["shouts"] = int(st["shouts"]) + 1
	var n := int(st["shouts"])
	if order == "hold" and at is Vector3:
		var p := at as Vector3
		st["hold"] = [roundi(p.x * 100.0), roundi(p.y * 100.0), roundi(p.z * 100.0)]
		st["hold_yaw_mrad"] = roundi(wrapf(yaw, -PI, PI) * 1000.0)
	var od := WarBandData.order(order)
	var form := String(od.get("formation", ""))
	if form != "":
		retinue.set_formation(slot, form)
	var rallied := false
	if (order == "fall_back" or sk_fx(slot, "leadership.rally_any", "band", 0.0) >= 1.0) and is_routed(slot) and now - float(st["rally_t"]) >= float(WarBandData.morale().get("rally_cooldown_s", 10.0)):
		st["rally_t"] = now
		morale_restore(slot, String(WarBandData.morale().get("rally", "rally_horn")))
		rallied = not is_routed(slot)
	var shout := WarBandData.pick(od.get("shout", []), world_seed, slot, n, 0)
	var acks: Array = []
	var routed := is_routed(slot)
	for i in live.size():
		var m: Dictionary = live[i]
		m["order"] = order
		if acks.size() < 3 and not routed:
			acks.append({"id": String(m["id"]), "name": String(m["name"]),
				"line": WarBandData.pick(od.get("ack", []), world_seed, slot * 1000 + int(m["num"]), n, 1)})
	var rec := {"ok": true, "slot": slot, "order": order, "previous": prev, "shout": shout, "acks": acks,
		"members": live.size(), "rallied": rallied, "routed": routed}
	order_given.emit(slot, order, rec)
	return rec


func _make_member(slot: int, src: String, kit: Dictionary, extra: Dictionary) -> Dictionary:
	var st := ensure_slot(slot)
	var num := int(st["next_num"])
	st["next_num"] = num + 1
	var hp := float(kit.get("hp", 80.0))
	var m := {
		"num": num, "id": String(extra.get("id", "ret_%d_%d" % [slot, num])), "name": String(extra.get("name", "")),
		"source": src, "kind": String(extra.get("kind", "")), "companion_id": String(extra.get("companion_id", "")),
		"person_id": int(extra.get("person_id", 0)),
		"archetype": String(kit.get("archetype", "arming_sword")), "tier": String(kit.get("tier", "iron")),
		"shield": String(kit.get("shield", "")), "gear_kit": String(kit.get("gear_kit", "watch")),
		"role": String(kit.get("role", "guard")),
		"max_hp": hp, "hp": hp, "attack_damage": float(kit.get("attack_damage", 12.0)),
		"armor_pierce": float(kit.get("armor_pierce", 0.1)), "poise_damage": float(kit.get("poise_damage", 14.0)),
		"move_speed": float(kit.get("move_speed", 3.3)),
		"alive": true, "down": false, "order": String(st["order"]), "kills": 0, "look_seed": world_seed * 977 + slot * 7919 + num * 131,
	}
	return m


## Who waits at the rail: {retainer kind: name}, a man of his own under each weapon, and each waits there until he is
## hired. (One name stood under every weapon, the next one drawn: with the first man hired, the button that had offered
## him with an axe brought somebody else.) Reading draws nothing down: `offers` in the state is written by a hire only.
func offers(slot: int) -> Dictionary:
	var st := ensure_slot(slot)
	var out := {}
	if st.is_empty():
		return out
	var taken: Array = []
	for lm: Dictionary in living(slot):
		taken.append(String(lm["name"]))
	var firsts := {}
	for nm_v: Variant in taken:
		firsts[ValleyNames.first_of(String(nm_v))] = true
	var kept: Dictionary = st.get("offers", {})
	for k: Dictionary in WarBandData.retainer_kinds():
		var was := String(kept.get(String(k["id"]), ""))
		if was != "" and not firsts.has(ValleyNames.first_of(was)):
			out[String(k["id"])] = was
			taken.append(was)
	var i := 0
	for k: Dictionary in WarBandData.retainer_kinds():
		if not out.has(String(k["id"])):
			var nm := WarBandData.retainer_name(world_seed, slot, int(st["next_num"]) + i * OFFER_STEP, taken)
			out[String(k["id"])] = nm
			taken.append(nm)
		i += 1
	return out


func _hire(slot: int, kind: String) -> Dictionary:
	var kd := WarBandData.retainer_kind(kind)
	if kd.is_empty():
		return {"ok": false, "error": "unknown retainer kind %s" % kind}
	var st := ensure_slot(slot)
	var cap := cap_for(slot)
	if living(slot).size() >= cap:
		return {"ok": false, "error": "full", "cap": cap, "line": WarBandData.caption("full") % cap}
	var cost := hire_cost(slot, kd)
	var have: int = int(purse_coin_fn.call(slot)) if purse_coin_fn.is_valid() else -1
	if have < cost:
		return {"ok": false, "error": "short", "cost": cost, "purse": have}
	if not purse_debit_fn.is_valid() or not bool(purse_debit_fn.call(slot, cost)):
		return {"ok": false, "error": "purse refused", "cost": cost, "purse": have}
	var rail := offers(slot)
	var nm := String(rail[kind])
	var m := _make_member(slot, "retainer", kd, {"name": nm, "kind": kind})
	m["wage_cp"] = wage_for_kind(kd, slot)
	m["owed_cp"] = 0
	m["unpaid_days"] = 0
	if int(st.get("wage_day", -1)) < 0 and today_fn.is_valid():
		st["wage_day"] = int(today_fn.call())     # the first wage falls due at the next dawn
	(st["members"] as Array).append(m)
	rail.erase(kind)
	st["offers"] = rail           # the others wait on
	st["offers"] = offers(slot)   # and another man takes his place
	st["hires"] = int(st["hires"]) + 1
	member_joined.emit(slot, m)
	return {"ok": true, "member": m, "cost": cost, "purse": int(purse_coin_fn.call(slot)) if purse_coin_fn.is_valid() else -1,
		"line": WarBandData.caption("joined") % nm}


## Brings every recruited companion (CompanionParty) who is not already in the band into it.
func _muster(slot: int) -> Dictionary:
	ensure_slot(slot)
	var party: Array = companions_fn.call(slot) if companions_fn.is_valid() else []
	var added: Array = []
	var cap := cap_for(slot)
	for c_v: Variant in party:
		if not (c_v is Dictionary):
			continue
		var c: Dictionary = c_v
		var cid := String(c.get("companion_id", ""))
		if cid == "" or not member(slot, cid).is_empty():
			continue
		if living(slot).size() >= cap:
			break
		var kit := WarBandData.companion_kit(String(c.get("weapon_family", "")))
		var m := _make_member(slot, "companion", kit, {"id": cid, "name": String(c.get("name", cid)), "companion_id": cid,
			"person_id": int(c.get("person_id", 0)), "kind": String(c.get("archetype", ""))})
		(state(slot)["members"] as Array).append(m)
		member_joined.emit(slot, m)
		added.append(m)
	return {"ok": not added.is_empty(), "added": added, "error": "" if not added.is_empty() else "no companions to call"}


func _dismiss(slot: int, member_id: String, why: String) -> Dictionary:
	var arr := members(slot)
	for i in arr.size():
		var m: Dictionary = arr[i]
		if String(m["id"]) == member_id:
			arr.remove_at(i)
			member_left.emit(slot, m, why)
			return {"ok": true, "member": m, "line": WarBandData.caption("dismissed") % String(m["name"])}
	return {"ok": false, "error": "no such member %s" % member_id}


# ------------------------------------------------------------------ wages (data/combat/warband.json `wages`)
## A hired sword is paid by the day out of the one purse (VISION 2.1: regulated, disruptable, bounded). Each dawn
## (settle_days, the glue calls it with the day number) every living retainer's wage falls due, in hire order, as long
## as the purse holds it; a wage the purse cannot pay is owed (owed_cp) and counts an unpaid day. A day with anyone
## unpaid costs the band's morale (wages.unpaid_morale_milli); a retainer unpaid for wages.desert_after_days days
## deserts (member_left "deserted"). Paying what is owed (warband_pay, the muster card) clears it and lifts morale.
## The loop back: an unpaid band shrinks until the purse can carry it. A companion takes no wage (they follow for
## loyalty, CompanionParty) but one of the town asked along for a wage (ValleyFriends sets wage_cp). At most wages.max_days_per_settle days are settled at once (a long absence is not a
## ruin). Draws: none.

static func wages_doc() -> Dictionary:
	return WarBandData.doc().get("wages", {})


func wage_mult() -> float:
	if wage_mult_fn.is_valid():
		var v: Variant = wage_mult_fn.call()
		if (v is int or v is float) and not (v is bool):
			return clampf(float(v), 0.0, 10.0)
	return clampf(float(wages_doc().get("mult", 1.0)), 0.0, 10.0)


func contract_price_mult() -> float:
	if contract_price_mult_fn.is_valid():
		var v: Variant = contract_price_mult_fn.call()
		if (v is int or v is float) and not (v is bool):
			return clampf(float(v), 0.0, 10.0)
	return clampf(float(SellswordContract.doc().get("price_mult", 1.0)), 0.0, 10.0)


## The daily wage a retainer of kind `kd` agrees to; with `slot`, the slot's leadership perk (cloud SK) lowers it.
func wage_for_kind(kd: Dictionary, slot: int = -1) -> int:
	var lead := sk_fx(slot, "leadership.wage_mult", "band", 1.0) if slot >= 0 else 1.0
	return maxi(0, roundi(float(kd.get("wage_cp_day", 0)) * wage_mult() * lead))


## Cloud SK: what hiring a retainer of kind `kd` costs `slot` (the data's price x the slot's leadership perk).
func hire_cost(slot: int, kd: Dictionary) -> int:
	var base := int(kd.get("cost_cp", 40))
	var m := sk_fx(slot, "leadership.hire_mult", "self", 1.0)
	return base if m >= 1.0 else maxi(1, roundi(float(base) * m))


func wages_per_day(slot: int) -> int:
	var t := 0
	for m: Dictionary in living(slot):
		t += int(m.get("wage_cp", 0))
	return t


func owed(slot: int) -> int:
	var t := 0
	for m: Dictionary in members(slot):
		t += int(m.get("owed_cp", 0))
	return t


func _morale_delta(slot: int, milli: int) -> void:
	var before := morale_state(slot)
	_set_morale(slot, morale_milli(slot) + milli)
	if morale_state(slot) != before:
		morale_changed.emit(slot, morale_state(slot), morale_milli(slot))


## Settles the slot's wages up to `today` (a day number). Returns {} when nothing fell due, else
## {days, paid, short: [names], deserted: [names], owed, line}.
func settle_days(slot: int, today: int) -> Dictionary:
	var st := ensure_slot(slot)
	if st.is_empty():
		return {}
	var last := int(st.get("wage_day", -1))
	if last < 0 or today <= last:
		if last < 0:
			st["wage_day"] = today
		return {}
	var wd := wages_doc()
	var days := mini(today - last, maxi(1, int(wd.get("max_days_per_settle", 30))))
	st["wage_day"] = today
	var paid := 0
	var short: Array = []
	var short_days := 0
	for _d in days:
		var any_short := false
		for m: Dictionary in living(slot):
			var w := int(m.get("wage_cp", 0))
			if w <= 0:
				continue
			if int(st.get("paid_ahead_cp", 0)) >= w:          # wages the player paid ahead at the muster come first
				st["paid_ahead_cp"] = int(st["paid_ahead_cp"]) - w
				continue
			var have: int = int(purse_coin_fn.call(slot)) if purse_coin_fn.is_valid() else -1
			if have >= w and purse_debit_fn.is_valid() and bool(purse_debit_fn.call(slot, w)):
				paid += w
			else:
				m["owed_cp"] = int(m.get("owed_cp", 0)) + w
				m["unpaid_days"] = int(m.get("unpaid_days", 0)) + 1
				any_short = true
				if not (String(m["name"]) in short):
					short.append(String(m["name"]))
		if any_short:
			short_days += 1
	st["wages_paid"] = int(st.get("wages_paid", 0)) + paid
	if short_days > 0:
		_morale_delta(slot, -int(wd.get("unpaid_morale_milli", 12000)) * short_days)
	var gone: Array = []
	var gone_m: Array = []
	var after := maxi(1, int(wd.get("desert_after_days", 3)))
	for m: Dictionary in living(slot).duplicate():
		if int(m.get("unpaid_days", 0)) >= after:
			_dismiss(slot, String(m["id"]), "deserted")
			st["deserted"] = int(st.get("deserted", 0)) + 1
			gone.append(String(m["name"]))
			gone_m.append(m)
	var cr := SellswordContract.on_dawn(self, slot, today, gone_m)     # a sellsword contract served, walked or broken
	var caps: Dictionary = wd.get("captions", {})
	var line := ""
	if not gone.is_empty():
		line = String(caps.get("deserted", "%s deserted: unpaid.")) % ", ".join(PackedStringArray(gone))
	elif not short.is_empty():
		line = String(caps.get("short", "You owe %d copper in wages.")) % owed(slot)
	elif paid > 0:
		line = String(caps.get("paid", "Wages paid: %d copper.")) % paid
	if String(cr.get("line", "")) != "":
		line = String(cr.line) if line == "" else "%s %s" % [line, String(cr.line)]
	return {"days": days, "paid": paid, "short": short, "deserted": gone, "owed": owed(slot), "line": line, "contract": cr}


## warband_pay: pays every member what he is owed, in hire order, while the purse holds it.
func _pay_arrears(slot: int) -> Dictionary:
	var due := owed(slot)
	var caps: Dictionary = wages_doc().get("captions", {})
	if due <= 0:
		return {"ok": false, "error": "nothing owed", "line": String(caps.get("none", "You owe your band nothing."))}
	var paid := 0
	var cleared: Array = []
	for m: Dictionary in members(slot):
		var o := int(m.get("owed_cp", 0))
		if o <= 0:
			continue
		var have: int = int(purse_coin_fn.call(slot)) if purse_coin_fn.is_valid() else -1
		if have < o or not purse_debit_fn.is_valid() or not bool(purse_debit_fn.call(slot, o)):
			continue
		paid += o
		m["owed_cp"] = 0
		m["unpaid_days"] = 0
		cleared.append(String(m["name"]))
	if paid == 0:
		return {"ok": false, "error": "short", "owed": due, "line": String(caps.get("cannot", "You cannot pay the %d copper you owe.")) % due}
	var st := state(slot)
	st["wages_paid"] = int(st.get("wages_paid", 0)) + paid
	if owed(slot) == 0:
		_morale_delta(slot, int(wages_doc().get("paid_morale_milli", 8000)))
	return {"ok": true, "paid": paid, "cleared": cleared, "owed": owed(slot),
		"line": String(caps.get("settled", "You pay %d copper of wages owed.")) % paid}


## The most days of wages the muster takes ahead (data/combat/warband.json wages.max_ahead_days).
func max_ahead_days() -> int:
	return maxi(1, int(wages_doc().get("max_ahead_days", 7)))


func paid_ahead(slot: int) -> int:
	return int(state(slot).get("paid_ahead_cp", 0))


## warband_pay {ahead_days}: pays `days` days of the band's wages from the purse now; the dawns that follow take
## them from what was paid ahead before the purse. At most max_ahead_days() days are held ahead.
func _pay_ahead(slot: int, days: int) -> Dictionary:
	var caps: Dictionary = wages_doc().get("captions", {})
	var per := wages_per_day(slot)
	if per <= 0:
		return {"ok": false, "error": "no wages", "line": String(caps.get("no_wages", "Nobody in your band draws a wage."))}
	var room := per * max_ahead_days() - paid_ahead(slot)
	var cost := mini(per * maxi(1, days), room)
	if cost <= 0:
		return {"ok": false, "error": "ahead", "line": String(caps.get("ahead_full", "Your band is paid %d days ahead already.")) % max_ahead_days()}
	var have: int = int(purse_coin_fn.call(slot)) if purse_coin_fn.is_valid() else -1
	if have < cost or not purse_debit_fn.is_valid() or not bool(purse_debit_fn.call(slot, cost)):
		return {"ok": false, "error": "short", "line": String(caps.get("cannot", "You cannot pay the %d copper you owe.")) % cost}
	var st := ensure_slot(slot)
	st["paid_ahead_cp"] = paid_ahead(slot) + cost
	st["wages_paid"] = int(st.get("wages_paid", 0)) + cost
	_morale_delta(slot, int(wages_doc().get("paid_morale_milli", 8000)) / 2)
	return {"ok": true, "paid": cost, "ahead": paid_ahead(slot), "line": String(caps.get("ahead",
		"You pay %d copper of wages ahead: the band is paid for %d days.")) % [cost, paid_ahead(slot) / per]}


## A member died in the field (the band records it; the glue calls it). Morale takes the ally_downed shock.
func member_died(slot: int, member_id: String) -> Dictionary:
	var m := member(slot, member_id)
	if m.is_empty() or not bool(m["alive"]):
		return {}
	m["alive"] = false
	m["hp"] = 0.0
	var st := state(slot)
	st["losses"] = int(st["losses"]) + 1
	var r := morale_shock(slot, String(WarBandData.morale().get("on_fall", "ally_downed")))
	_dismiss(slot, member_id, "fell")
	return r


## Cloud X: how often this member went down since the last morning (six o'clock). `tick` < 0 (no Chronicle): as counted.
static func falls_today(m: Dictionary, tick: int) -> int:
	return int(m.get("falls", 0)) if tick < 0 or int(m.get("fall_day", -1)) == fall_day(tick) else 0


static func fall_day(tick: int) -> int:
	return floori(float(tick - 360) / 1440.0)


## One fall more on that day's count; returns the count.
func count_fall(slot: int, member_id: String, tick: int) -> int:
	var m := member(slot, member_id)
	if m.is_empty():
		return 0
	var n := falls_today(m, tick) + 1
	m["falls"] = n
	if tick >= 0:
		m["fall_day"] = fall_day(tick)
	return n


## A member knocked down (not dead): also an ally_downed shock.
func member_downed(slot: int, member_id: String) -> Dictionary:
	var m := member(slot, member_id)
	if m.is_empty():
		return {}
	m["down"] = true
	return morale_shock(slot, String(WarBandData.morale().get("on_fall", "ally_downed")))


func member_kill(slot: int, member_id: String) -> Dictionary:
	var m := member(slot, member_id)
	if not m.is_empty():
		m["kills"] = int(m["kills"]) + 1
	var st := state(slot)
	st["kills"] = int(st.get("kills", 0)) + 1
	return morale_restore(slot, String(WarBandData.morale().get("on_kill", "war_banner_proximity")))


# ------------------------------------------------------------------ the numbers (P3)

## {members, cap, order, hud_order, morale_state, morale, routed, list: [{name, hp, max_hp, down}]}.
func summary(slot: int) -> Dictionary:
	var live := living(slot)
	var list: Array = []
	for m: Dictionary in live:
		list.append({"name": String(m["name"]), "hp": float(m["hp"]), "max_hp": float(m["max_hp"]), "down": bool(m["down"]),
			"source": String(m["source"]), "kills": int(m["kills"])})
	return {"members": live.size(), "cap": cap_for(slot), "order": order_of(slot),
		"hud_order": String(WarBandData.order(order_of(slot)).get("hud", order_of(slot).to_upper())),
		"morale_state": morale_state(slot), "morale": morale_milli(slot) / 1000, "routed": is_routed(slot), "list": list,
		"kills": int(state(slot).get("kills", 0)), "losses": int(state(slot).get("losses", 0)),
		"wages_day": wages_per_day(slot), "owed": owed(slot), "deserted": int(state(slot).get("deserted", 0))}


# ------------------------------------------------------------------ save (per slot; JSON whole numbers)

func slot_to_dict(slot: int) -> Dictionary:
	if not _slots.has(slot):
		return {}
	var st: Dictionary = _slots[slot]
	var ms: Array = []
	for m: Dictionary in st["members"]:
		var r := m.duplicate(true)
		r["hp_x10"] = roundi(float(m["hp"]) * 10.0)
		r["max_hp_x10"] = roundi(float(m["max_hp"]) * 10.0)
		r["attack_damage_x10"] = roundi(float(m["attack_damage"]) * 10.0)
		r["armor_pierce_x1000"] = roundi(float(m["armor_pierce"]) * 1000.0)
		r["poise_damage_x10"] = roundi(float(m["poise_damage"]) * 10.0)
		r["move_speed_x100"] = roundi(float(m["move_speed"]) * 100.0)
		for k: String in ["hp", "max_hp", "attack_damage", "armor_pierce", "poise_damage", "move_speed"]:
			r.erase(k)
		ms.append(r)
	var out := {"schema_version": SCHEMA_VERSION, "order": String(st["order"]), "hold": (st["hold"] as Array).duplicate(),
		"hold_yaw_mrad": int(st["hold_yaw_mrad"]), "next_num": int(st["next_num"]), "members": ms,
		"shouts": int(st["shouts"]), "hires": int(st["hires"]), "kills": int(st.get("kills", 0)), "losses": int(st.get("losses", 0)),
		"morale_milli": morale_milli(slot), "wage_day": int(st.get("wage_day", -1)), "wages_paid": int(st.get("wages_paid", 0)),
		"paid_ahead_cp": int(st.get("paid_ahead_cp", 0)), "deserted": int(st.get("deserted", 0)), "contract": SellswordContract.to_save(st.get("contract", {}) as Dictionary),
		"merc": (st.get("merc", {}) as Dictionary).duplicate(true), "march_army": int(st.get("march_army", 0))}
	if not (st.get("offers", {}) as Dictionary).is_empty():      # only once somebody was hired: other slots keep their bytes
		out["offers"] = (st["offers"] as Dictionary).duplicate()
	return out


static func validate(d: Dictionary) -> String:
	if int(d.get("schema_version", -1)) != SCHEMA_VERSION:
		return "unsupported schema_version"
	if not (String(d.get("order", "")) in WarBandData.order_ids()):
		return "unknown order"
	var h: Variant = d.get("hold", [])
	if not (h is Array) or (h as Array).size() != 3:
		return "hold must be three whole numbers"
	var ms: Variant = d.get("members", [])
	if not (ms is Array) or (ms as Array).size() > HARD_CAP:
		return "members must be an Array of at most %d" % HARD_CAP
	var seen := {}
	for m_v: Variant in (ms as Array):
		if not (m_v is Dictionary):
			return "a member is not a Dictionary"
		var m: Dictionary = m_v
		var id := String(m.get("id", ""))
		if id == "" or seen.has(id):
			return "a member has no id or a duplicate id"
		seen[id] = true
		if not (String(m.get("source", "")) in ["retainer", "companion", SellswordContract.SOURCE]):
			return "member %s: unknown source" % id
		for k: String in ["num", "hp_x10", "max_hp_x10"]:
			if not (m.get(k) is int or (m.get(k) is float and float(m[k]) == floorf(float(m[k])))):
				return "member %s: %s must be a whole number" % [id, k]
		if int(m["max_hp_x10"]) <= 0:
			return "member %s: max_hp must be positive" % id
		for k: String in ["wage_cp", "owed_cp", "unpaid_days", "falls"]:
			if m.has(k) and (not (m[k] is int or (m[k] is float and float(m[k]) == floorf(float(m[k])))) or int(m[k]) < 0):
				return "member %s: %s must be a whole number >= 0" % [id, k]
	var pa: Variant = d.get("paid_ahead_cp", 0)
	if not (pa is int or (pa is float and float(pa) == floorf(float(pa)))) or int(pa) < 0:
		return "paid_ahead_cp must be a whole number >= 0"
	var of: Variant = d.get("offers", {})
	if not (of is Dictionary) or not (of as Dictionary).values().all(func(n: Variant) -> bool: return n is String):
		return "offers must name a man for each kind"
	var cv := SellswordContract.validate(d.get("contract", {}), d.get("merc", {}))
	if cv != "":
		return cv
	var mm: Variant = d.get("morale_milli", 0)
	if not (mm is int or mm is float) or int(mm) < CompanionRetinueSim.MORALE_MIN or int(mm) > CompanionRetinueSim.MORALE_MAX:
		return "morale_milli out of range"
	return ""


func slot_from_dict(slot: int, d: Dictionary) -> Dictionary:
	if d.is_empty():
		_slots.erase(slot)
		return {"ok": true, "error": ""}
	var err := validate(d)
	if err != "":
		return {"ok": false, "error": err}
	var st := _new_state(slot)
	st["order"] = String(d["order"])
	st["hold"] = [int(d["hold"][0]), int(d["hold"][1]), int(d["hold"][2])]
	st["hold_yaw_mrad"] = int(d.get("hold_yaw_mrad", 0))
	st["next_num"] = int(d.get("next_num", 1))
	st["shouts"] = int(d.get("shouts", 0))
	st["hires"] = int(d.get("hires", 0))
	st["kills"] = int(d.get("kills", 0))
	st["losses"] = int(d.get("losses", 0))
	st["wage_day"] = int(d.get("wage_day", -1))
	st["wages_paid"] = int(d.get("wages_paid", 0))
	st["paid_ahead_cp"] = maxi(0, int(d.get("paid_ahead_cp", 0)))
	st["deserted"] = int(d.get("deserted", 0))
	st["contract"] = SellswordContract.from_save(d.get("contract", {}))
	st["merc"] = SellswordContract.merc_from_save(d.get("merc", {}))
	st["march_army"] = int(d.get("march_army", 0))
	st["offers"] = (d.get("offers", {}) as Dictionary).duplicate()
	var ms: Array = []
	for m_v: Variant in (d["members"] as Array):
		var r: Dictionary = (m_v as Dictionary).duplicate(true)
		r["num"] = int(r["num"])
		r["hp"] = float(int(r["hp_x10"])) / 10.0
		r["max_hp"] = float(int(r["max_hp_x10"])) / 10.0
		r["attack_damage"] = float(int(r.get("attack_damage_x10", 120))) / 10.0
		r["armor_pierce"] = float(int(r.get("armor_pierce_x1000", 100))) / 1000.0
		r["poise_damage"] = float(int(r.get("poise_damage_x10", 140))) / 10.0
		r["move_speed"] = float(int(r.get("move_speed_x100", 330))) / 100.0
		for k: String in ["hp_x10", "max_hp_x10", "attack_damage_x10", "armor_pierce_x1000", "poise_damage_x10", "move_speed_x100"]:
			r.erase(k)
		r["person_id"] = int(r.get("person_id", 0))
		r["look_seed"] = int(r.get("look_seed", 0))
		r["kills"] = int(r.get("kills", 0))
		r["alive"] = bool(r.get("alive", true))
		r["down"] = bool(r.get("down", false))
		if r.has("falls"):
			r["falls"] = int(r["falls"])
			r["fall_day"] = int(r.get("fall_day", -1))
		if String(r.get("source", "")) == "companion" and r.has("wage_cp"):      # a resident asked along for a wage (ValleyFriends)
			for k: String in ["wage_cp", "owed_cp", "unpaid_days"]:
				r[k] = int(r.get(k, 0))
		if String(r.get("source", "")) == SellswordContract.SOURCE:
			r["wage_cp"] = int(r.get("wage_cp", 0))
			r["owed_cp"] = int(r.get("owed_cp", 0))
			r["unpaid_days"] = int(r.get("unpaid_days", 0))
		if String(r.get("source", "")) == "retainer":
			r["wage_cp"] = int(r.get("wage_cp", wage_for_kind(WarBandData.retainer_kind(String(r.get("kind", ""))))))
			r["owed_cp"] = int(r.get("owed_cp", 0))
			r["unpaid_days"] = int(r.get("unpaid_days", 0))
		ms.append(r)
	st["members"] = ms
	_slots[slot] = st
	retinue.register_slot(slot)
	_set_morale(slot, int(d.get("morale_milli", CompanionRetinueSim.MORALE_DEFAULT)))
	var form := String(WarBandData.order(String(st["order"])).get("formation", ""))
	if form != "":
		(retinue.slot_retinues[str(slot)] as Dictionary)["active_formation"] = form
	return {"ok": true, "error": ""}


func digest(slot: int) -> String:
	return JSON.stringify(slot_to_dict(slot)).sha256_text()
