class_name ValleyWarBand
extends Node3D
## The war band in the Living Valley (P5): every member of every player slot's WarBand as a body in the field that
## follows its leader in formation, holds a place, charges, falls back, fights the valley's hostiles (the crag
## bandits, the Deepwood wolves) and can be struck, downed and killed by them.
##
## One node under LivingValley (`of()`), ticked by one line in LivingValley._process (`frame`). It owns no rules:
##   - Orders are WarBand commands (warband_order ...) from four input actions (data/input/actions.json:
##     warband_follow / warband_hold / warband_charge / warband_fall_back); the shout is a caption, the members
##     answer with barks over their heads.
##   - A member's blow is ValleyCombatEncounters.apply_ally_melee_hit: the same armour, poise, stagger, fall and loot
##     rules as the hero's own blow. Its result comes back on `ally_hit` (never combat_hit, which is the hero's), and
##     a kill is a Kill deed whose agent is the member (his Person in Belorgard's store), with the leader or another
##     member as instruments under DamageShare (>= 30 % of the damage in the last 60 s, SIM_CONTRACT 10.2) - never the
##     player's own Kill.
##   - Enemies strike members through the shared swept blow (RigActor.receive_hit on the member's body): the member
##     rows go into the encounter's target rows (ValleyCombatEncounters.ally_rows_fn).
##   - Morale is the slot's CompanionRetinueSim gauge; at "routed" the members run (flee pose, barks, the HUD says so).
##   - Hiring: the interact key at the training yard's rail opens a muster card; coin comes out of the one purse.
##   - The numbers (P3): a small panel lists the band, the order and the morale.
## Per player slot throughout (MULTIPLAYER_READY): `leaders` maps every slot to its leader's body; the local slot's is
## LivingValley.player_actor. Draws: RealmRng only.

const NODE_NAME := "ValleyWarBand"
const ACTIONS := {&"warband_follow": "follow", &"warband_hold": "hold", &"warband_charge": "charge", &"warband_fall_back": "fall_back"}
const HOSTILE_KINDS := ["bandit", "wolf", "soldier"]   # soldier: an instanced battle's other side (never "friendly")
const LOD_M := 55.0
const LOD_STEP_S := 0.1
const CORPSE_S := 25.0
const CALM_POSE_S := 0.05
const YARD_FALLBACK := Vector3(34.0, 2.64, 16.0)
## The muster: at the yard's south rail, level with Ser Aldric's post (radius 8 m from the yard's centre). Cloud Z
## (INBOX_Z, PC play review item 6): it stood 2.6 m from the drill-master west of the drill ring, and E there opened
## one or the other by a step; the lesson keeps that ground.
const MUSTER_OFFSET := Vector3(1.5, 0.0, 7.6)
const E := preload("res://people/people_enums.gd")

var host: Node = null
var auto_tick := true
static var planted_band_upright := false      # tests only (test_life_friends): they walk on upright while he creeps, as before
var sim_time := 0.0
var deeds := CombatDeeds.new()
## Extra leaders: slot -> RigActor (a second local or remote player). The local slot's leader is the host's player_actor.
var leaders: Dictionary = {}
var bodies: Dictionary = {}          # "slot:member_id" -> body record
var shout_log: Array = []            # {slot, order, shout, acks, t, ok}
var kill_log: Array = []             # {slot, member, target_id, deed}
var fall_log: Array = []             # {slot, member, how}
var caption_log: Array = []          # every line this node put on the caption strip
var bark_log: Array = []             # {slot, member, line}
var wage_log: Array = []             # {slot, day, paid, short, deserted, owed}
var last_hud_text := ""
var last_prompt := ""
var hud_visible := true
var debug_numbers := false           # lane N review: show the numbers line (hud_text) on screen; the player sees ValleyBandView's words

## Cloud X: called (session, slot, companion id, tick) when a companion has really died in the field.
var estate_fn: Callable = ValleyHomes.fallen

var _style: RigStyle = null
var _enc_bound: Object = null
var _damage: Dictionary = {}         # target_id -> [[t, dmg, who]] (who: "p:<slot>" or "m:<slot>:<member>")
var _calm_t: Dictionary = {}         # slot -> seconds without a hostile near the leader
var _morale_seen: Dictionary = {}    # slot -> last morale state shown
var _hud_layer: CanvasLayer = null
var _hud_label: Label = null
var _hud_acc := 0.0
var _card: InteractionCardPresenter = null
var _card_slot := 0
var _prompt_owned := false
var _frame := 0
var _person_of_actor: Dictionary = {}  # RigActor.actor_id -> Person id in the valley's store


static func of(p_host: Node) -> ValleyWarBand:
	var _qt := ValleyLife.QB()
	var _qr: ValleyWarBand = of_q36(p_host)
	ValleyLife.QE("valley_war_band.of", _qt)
	return _qr


static func of_q36(p_host: Node) -> ValleyWarBand:
	var n := p_host.get_node_or_null(NODE_NAME)
	if n is ValleyWarBand:
		return n as ValleyWarBand
	var wb := ValleyWarBand.new()
	wb.name = NODE_NAME
	wb.host = p_host
	p_host.add_child(wb)
	return wb


func _ready() -> void:
	var _qt := ValleyLife.QB()
	_ready_q36()
	ValleyLife.QE("valley_war_band._ready", _qt)


func _ready_q36() -> void:
	_style = ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	deeds.sink = _deed_to_store
	deeds.slot_of = func(id: int) -> int:
		var st := _store()
		return int(st.call(&"slot_of", id)) if st != null and id != 0 else -1


func _exit_tree() -> void:
	var _qt := ValleyLife.QB()
	_exit_tree_q36()
	ValleyLife.QE("valley_war_band._exit_tree", _qt)


func _exit_tree_q36() -> void:
	var enc: ValleyCombatEncounters = null
	if is_instance_valid(_enc_bound):
		enc = _enc_bound as ValleyCombatEncounters
	if enc != null:
		if enc.ally_rows_fn == Callable(self, &"encounter_rows"):
			enc.ally_rows_fn = Callable()
		if enc.ally_hit.is_connected(_on_ally_hit):
			enc.ally_hit.disconnect(_on_ally_hit)
		if enc.combat_hit.is_connected(_on_player_hit):
			enc.combat_hit.disconnect(_on_player_hit)
	_enc_bound = null


# ------------------------------------------------------------------ wiring

func _session() -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _session_q36()
	ValleyLife.QE("valley_war_band._session", _qt)
	return _qr


func _session_q36() -> Object:
	var s: Variant = host.get(&"session") if host != null else null
	return s as Object if s != null and is_instance_valid(s) else null


func _tick_now() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _tick_now_q36()
	ValleyLife.QE("valley_war_band._tick_now", _qt)
	return _qr


func _tick_now_q36() -> int:
	var s := _session()
	var ch: Variant = s.get(&"chronicle") if s != null else null
	return maxi(0, int((ch as Object).call(&"get_tick"))) if ch != null and is_instance_valid(ch) else -1


func band() -> WarBand:
	var _qt := ValleyLife.QB()
	var _qr: WarBand = band_q36()
	ValleyLife.QE("valley_war_band.band", _qt)
	return _qr


func band_q36() -> WarBand:
	var s := _session()
	if s == null:
		return null
	var b := WarBandSave.band_of(s)
	if b != null and not b.max_size_fn.is_valid():
		b.world_seed = int(s.get(&"world_seed")) if s.get(&"world_seed") != null else b.world_seed
		b.max_size_fn = _knob_max_size
		b.slot_cap_fn = _rank_cap
		b.purse_coin_fn = _purse_coin
		b.purse_debit_fn = _purse_debit
		b.companions_fn = _companions
		b.wage_mult_fn = _wage_mult
		b.contract_price_mult_fn = _contract_price_mult
		b.today_fn = today
		if not b.member_left.is_connected(_on_member_left):
			b.member_left.connect(_on_member_left)
	return b


func _enc() -> ValleyCombatEncounters:
	var _qt := ValleyLife.QB()
	var _qr: ValleyCombatEncounters = _enc_q36()
	ValleyLife.QE("valley_war_band._enc", _qt)
	return _qr


func _enc_q36() -> ValleyCombatEncounters:
	var e: Variant = host.get(&"combat_encounters") if host != null else null
	return e as ValleyCombatEncounters if e != null and is_instance_valid(e) else null


func _bind_encounters() -> void:
	var _qt := ValleyLife.QB()
	_bind_encounters_q36()
	ValleyLife.QE("valley_war_band._bind_encounters", _qt)


func _bind_encounters_q36() -> void:
	var enc := _enc()
	if enc == _enc_bound:
		return
	_enc_bound = enc
	if enc == null:
		return
	enc.ally_rows_fn = encounter_rows
	if not enc.ally_hit.is_connected(_on_ally_hit):
		enc.ally_hit.connect(_on_ally_hit)
	if not enc.combat_hit.is_connected(_on_player_hit):
		enc.combat_hit.connect(_on_player_hit)


func local_slot() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = local_slot_q36()
	ValleyLife.QE("valley_war_band.local_slot", _qt)
	return _qr


func local_slot_q36() -> int:
	var v: Variant = host.get(&"local_slot") if host != null else 0
	return int(v) if v != null else 0


func leader(slot: int) -> RigActor:
	var _qt := ValleyLife.QB()
	var _qr: RigActor = leader_q36(slot)
	ValleyLife.QE("valley_war_band.leader", _qt)
	return _qr


func leader_q36(slot: int) -> RigActor:
	var a: Variant = leaders.get(slot, null)
	if a == null and slot == local_slot() and host != null:
		a = host.get(&"player_actor")
	if a is RigActor and is_instance_valid(a) and (a as RigActor).is_inside_tree():
		return a as RigActor
	return null


func bind_leader(slot: int, actor: RigActor) -> void:
	var _qt := ValleyLife.QB()
	bind_leader_q36(slot, actor)
	ValleyLife.QE("valley_war_band.bind_leader", _qt)


func bind_leader_q36(slot: int, actor: RigActor) -> void:
	leaders[slot] = actor


## Lane M: the slot's rank limit (ValleyRankVerbs.max_band_size: 0/2/4/8/12/20 by FactionLedger rank), or -1 when
## the session has no rank verbs (tools, old sessions) so only the live cap applies.
func _rank_cap(slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _rank_cap_q36(slot)
	ValleyLife.QE("valley_war_band._rank_cap", _qt)
	return _qr


func _rank_cap_q36(slot: int) -> int:
	var s := _session()
	var rv: Variant = ValleyRankVerbs.of(s) if s != null else null
	return int(rv.call(&"max_band_size", slot)) if rv != null else 1 << 20


## The live cap: the host's `player.warband_cap` config override when it has one, else data/combat/warband.json
## `max_size` (read again on every hire; clamped to WarBand.HARD_CAP).
func _knob_max_size() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _knob_max_size_q36()
	ValleyLife.QE("valley_war_band._knob_max_size", _qt)
	return _qr


func _knob_max_size_q36() -> int:
	var s := _session()
	var gs: Variant = s.get(&"game_session") if s != null else null
	if gs != null and gs is Object:
		var ov: Variant = (gs as Object).get(&"config_overrides")
		if ov is Dictionary and (ov as Dictionary).has(WarBand.KNOB):
			var v: Variant = (ov as Dictionary)[WarBand.KNOB]
			if (v is int or v is float) and not (v is bool):
				return clampi(int(v), 0, WarBand.HARD_CAP)
	return WarBand.data_max_size()


## Wages: the host's `player.warband_wage_mult` config override when it has one, else the data's `wages.mult`.
func _wage_mult() -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _wage_mult_q36()
	ValleyLife.QE("valley_war_band._wage_mult", _qt)
	return _qr


func _wage_mult_q36() -> float:
	var s := _session()
	var gs: Variant = s.get(&"game_session") if s != null else null
	if gs != null and gs is Object:
		var ov: Variant = (gs as Object).get(&"config_overrides")
		if ov is Dictionary and (ov as Dictionary).has("player.warband_wage_mult"):
			var v: Variant = (ov as Dictionary)["player.warband_wage_mult"]
			if (v is int or v is float) and not (v is bool):
				return clampf(float(v), 0.0, 10.0)
	return float(WarBand.wages_doc().get("mult", 1.0))


## Sellsword prices: the host's `player.sellsword_price_mult` config override when it has one, else
## data/combat/sellswords.json `price_mult` (0 = no contracts offered).
func _contract_price_mult() -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _contract_price_mult_q36()
	ValleyLife.QE("valley_war_band._contract_price_mult", _qt)
	return _qr


func _contract_price_mult_q36() -> float:
	var s := _session()
	var gs: Variant = s.get(&"game_session") if s != null else null
	if gs != null and gs is Object:
		var ov: Variant = (gs as Object).get(&"config_overrides")
		if ov is Dictionary and (ov as Dictionary).has(WarBand.PRICE_KNOB):
			var v: Variant = (ov as Dictionary)[WarBand.PRICE_KNOB]
			if (v is int or v is float) and not (v is bool):
				return clampf(float(v), 0.0, 10.0)
	return float(SellswordContract.doc().get("price_mult", 1.0))


## Today's day number on the Chronicle's clock (wages fall due at each new one); -1 without a Chronicle.
func today() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = today_q36()
	ValleyLife.QE("valley_war_band.today", _qt)
	return _qr


func today_q36() -> int:
	var s := _session()
	if s == null or s.get(&"chronicle") == null:
		return -1
	return int(s.chronicle.call(&"get_tick")) / 1440


## Each new day: every slot's wages (WarBand.settle_days); the local slot hears of it on the caption strip.
func _settle_wages(b: WarBand) -> void:
	var _qt := ValleyLife.QB()
	_settle_wages_q36(b)
	ValleyLife.QE("valley_war_band._settle_wages", _qt)


func _settle_wages_q36(b: WarBand) -> void:
	var d := today()
	if d < 0:
		return
	for slot: int in b.slots():
		var r := b.settle_days(slot, d)
		if r.is_empty():
			continue
		wage_log.append({"slot": slot, "day": d, "paid": int(r.get("paid", 0)), "short": r.get("short", []),
			"deserted": r.get("deserted", []), "owed": int(r.get("owed", 0))})
		if slot == local_slot() and String(r.get("line", "")) != "":
			_caption(&"warband_wages", String(r["line"]), "", false)
			if not (r.get("deserted", []) as Array).is_empty() or not (r.get("contract", {}) as Dictionary).is_empty():
				_toast(String(r["line"]))


func _purse_coin(slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _purse_coin_q36(slot)
	ValleyLife.QE("valley_war_band._purse_coin", _qt)
	return _qr


func _purse_coin_q36(slot: int) -> int:
	var s := _session()
	var sf: Variant = s.get(&"surfaces") if s != null else null
	if sf == null or not (sf as Object).call(&"has_player", slot):
		return -1
	var pu: Variant = s.get(&"purse")
	if pu != null:
		(pu as Object).call(&"reconcile", slot)
	return int((sf as Object).call(&"coin_of", slot))


## The one purse (as ValleyMounts.buy_horse): ValleySurfaces is debited, then every mirror and the player's Person.
func _purse_debit(slot: int, cp: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _purse_debit_q36(slot, cp)
	ValleyLife.QE("valley_war_band._purse_debit", _qt)
	return _qr


func _purse_debit_q36(slot: int, cp: int) -> bool:
	var s := _session()
	var sf: Variant = s.get(&"surfaces") if s != null else null
	if sf == null or not (sf as Object).call(&"has_player", slot) or int((sf as Object).call(&"coin_of", slot)) < cp:
		return false
	(sf as Object).call(&"credit_coin", slot, -cp)
	var pu: Variant = s.get(&"purse")
	if pu != null:
		(pu as Object).call(&"reconcile", slot)
	var dl: Variant = s.get(&"deeds")
	if dl != null and (dl as Object).has_method(&"reconcile_purse"):
		(dl as Object).call(&"reconcile_purse", slot)
	return true


func _companions(slot: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _companions_q36(slot)
	ValleyLife.QE("valley_war_band._companions", _qt)
	return _qr


func _companions_q36(slot: int) -> Array:
	var s := _session()
	var pr: Variant = s.get(&"progression") if s != null else null
	if pr == null:
		return []
	var cp: Variant = (pr as Object).get(&"companion_party")
	if cp == null or not (cp as CompanionParty).has_slot(slot):
		return []
	return (cp as CompanionParty).get_party(slot)


# ------------------------------------------------------------------ commands (the only way state changes)

## Shouts `order` for `slot` (FOLLOW, HOLD, CHARGE, FALL BACK): the band's command, then the shout as a caption and
## the members' answers as barks. Returns the WarBand result.
func shout(slot: int, order: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = shout_q36(slot, order)
	ValleyLife.QE("valley_war_band.shout", _qt)
	return _qr


func shout_q36(slot: int, order: String) -> Dictionary:
	var b := band()
	var lead := leader(slot)
	if b == null:
		return {"ok": false, "error": "no session"}
	var at := lead.global_position if lead != null else Vector3.ZERO
	var yaw := lead.rotation.y if lead != null else 0.0
	var r := b.submit(slot, &"warband_order", {"order": order, "at": at, "yaw": yaw, "now": sim_time}, lead.actor_id if lead != null else 0)
	shout_log.append({"slot": slot, "order": order, "ok": bool(r.get("ok", false)), "shout": String(r.get("shout", "")),
		"acks": r.get("acks", []), "t": sim_time})
	if not bool(r.get("ok", false)):
		var vb := ValleyBattle.of(host)
		if vb.is_active() and int(vb.battle.slot) == slot:      # nobody of his own, but he stands in a line
			r = vb.line_shout(order)
		if slot == local_slot():
			_toast(String(r.get("line", "")))
		return r
	if slot == local_slot():
		_caption(&"warband_shout", String(r["shout"]), String(WarBandData.doc().get("speaker", "You")), true)
	for a: Dictionary in r.get("acks", []):
		_bark(slot, String(a["id"]), String(a["line"]))
	if bool(r.get("rallied", false)):
		_on_rally(slot)
	for k: String in bodies.keys():
		var bd: Dictionary = bodies[k]
		if int(bd["slot"]) == slot:
			bd["target_id"] = ""
	return r


func hire(slot: int, kind: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = hire_q36(slot, kind)
	ValleyLife.QE("valley_war_band.hire", _qt)
	return _qr


func hire_q36(slot: int, kind: String) -> Dictionary:
	var b := band()
	if b == null:
		return {"ok": false, "error": "no session"}
	var lead := leader(slot)
	var r := b.submit(slot, &"warband_hire", {"kind": kind}, lead.actor_id if lead != null else 0)
	if bool(r.get("ok", false)):
		var m: Dictionary = r["member"]
		_spawn_body(slot, m, _yard_pos() + Vector3(1.5, 0.0, 0.0), 0.0)
		_bark(slot, String(m["id"]), WarBandData.pick(WarBandData.barks("joined"), b.world_seed, slot * 1000 + int(m["num"]), 1, 0))
		if slot == local_slot():
			_toast(String(r.get("line", "")))
	return r


func muster_companions(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = muster_companions_q36(slot)
	ValleyLife.QE("valley_war_band.muster_companions", _qt)
	return _qr


func muster_companions_q36(slot: int) -> Dictionary:
	var b := band()
	if b == null:
		return {"ok": false, "error": "no session"}
	var r := b.submit(slot, &"warband_muster", {})
	if bool(r.get("ok", false)) and slot == local_slot():
		for m: Dictionary in r.get("added", []):
			_toast(WarBandData.caption("joined") % String(m["name"]))
	return r


## The muster card's "Pay the wages you owe": the band's warband_pay command.
## Pays what is owed, or with `ahead_days` > 0 that many days of the band's wages ahead (the one purse).
func pay_wages(slot: int, ahead_days: int = 0) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = pay_wages_q36(slot, ahead_days)
	ValleyLife.QE("valley_war_band.pay_wages", _qt)
	return _qr


func pay_wages_q36(slot: int, ahead_days: int = 0) -> Dictionary:
	var b := band()
	if b == null:
		return {"ok": false, "error": "no session"}
	var lead := leader(slot)
	var r := b.submit(slot, &"warband_pay", {"ahead_days": ahead_days} if ahead_days > 0 else {}, lead.actor_id if lead != null else 0)
	if slot == local_slot() and String(r.get("line", "")) != "":
		_toast(String(r["line"]))
	return r


func dismiss(slot: int, member_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = dismiss_q36(slot, member_id)
	ValleyLife.QE("valley_war_band.dismiss", _qt)
	return _qr


func dismiss_q36(slot: int, member_id: String) -> Dictionary:
	var b := band()
	return b.submit(slot, &"warband_dismiss", {"member": member_id}) if b != null else {"ok": false}


# ------------------------------------------------------------------ input (the local slot; a child hears it first)

func _unhandled_input(event: InputEvent) -> void:
	var _qt := ValleyLife.QB()
	_unhandled_input_q36(event)
	ValleyLife.QE("valley_war_band._unhandled_input", _qt)


func _unhandled_input_q36(event: InputEvent) -> void:
	if host == null or not is_inside_tree():
		return
	if host.has_method(&"is_automated_mode") and bool(host.call(&"is_automated_mode")):
		return
	if host.has_method(&"_is_any_modal_open") and bool(host.call(&"_is_any_modal_open")):
		return
	if bool(host.get(&"_in_dungeon")):
		return
	var slot := local_slot()
	for act: StringName in ACTIONS:
		if InputMap.has_action(act) and event.is_action_pressed(act, false, true):
			# cloud SK act (tactics.act_line): in a battle the line hears him too; with no band of his own, the line alone.
			var line := ValleyBattle.of(host).line_order(slot, String(ACTIONS[act]))
			if not line or (band() != null and not band().members(slot).is_empty()):
				shout(slot, String(ACTIONS[act]))
			get_viewport().set_input_as_handled()
			return
	if InputMap.has_action(&"interact") and event.is_action_pressed(&"interact", false, true) and near_muster(slot):
		open_muster_card(slot)
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ every frame

## LivingValley._process: one line. Tests drive `tick` themselves with auto_tick off.
func frame(dt: float) -> void:
	var _qt := ValleyLife.QB()
	frame_q36(dt)
	ValleyLife.QE("valley_war_band.frame", _qt)


func frame_q36(dt: float) -> void:
	if auto_tick:
		tick(dt)
	if host != null:
		ValleyBattle.of(host).frame(dt)            # lane M: the instanced battle (its trigger and its field)
	if host != null and ThemeTown.runs("musters"):
		ValleySellswords.of(host).frame(dt)        # the sellsword company's camp by the yard (contracts)
		ValleyMusterField.of(host).frame(dt)       # the realm's host gathering at the muster field
	if host != null and ThemeTown.runs("war"):
		ValleyWarCampaign.of(host).frame(dt)       # cloud U: the war as the player meets it (march, news, terms)
		ValleyService.of(host).frame(dt)           # cloud U enlist: serving in a realm's host for a wage


func tick(dt: float) -> void:
	var _qt := ValleyLife.QB()
	tick_q36(dt)
	ValleyLife.QE("valley_war_band.tick", _qt)


func tick_q36(dt: float) -> void:
	var b := band()
	if b == null:
		return
	_bind_encounters()
	_settle_wages(b)
	var step := clampf(dt, 0.0, 0.1)
	sim_time += step
	_frame += 1
	var in_dungeon := bool(host.get(&"_in_dungeon")) if host != null else false
	var keep: Dictionary = {}
	for slot: int in b.slots():
		for m: Dictionary in b.members(slot):
			keep["%d:%s" % [slot, String(m["id"])]] = true
		if not in_dungeon:
			_tick_slot(b, slot, step)
	for k: String in bodies.keys():
		var bd: Dictionary = bodies[k]
		if keep.has(k) or (float(bd.get("corpse_t", -1.0)) > 0.0 and not in_dungeon):
			if not keep.has(k):
				_tick_corpse(bd, step)
			continue
		_free_body(k)
	for k: String in bodies.keys():
		var a := (bodies[k] as Dictionary).get("actor") as EncounterActor
		if a != null and is_instance_valid(a):
			a.visible = not in_dungeon
	_hud_acc += step
	if _hud_acc >= 0.2:
		_hud_acc = 0.0
		_update_hud(b)
	_sync_prompt()              # every frame: the words never lag the key (ValleyKeyGate.put_words)


func _foes() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _foes_q36()
	ValleyLife.QE("valley_war_band._foes", _qt)
	return _qr


func _foes_q36() -> Array:
	var enc := _enc()
	if enc == null:
		return []
	var out: Array = []
	for r_v: Variant in enc.get_lock_on_candidates(0, false):
		var r: Dictionary = r_v
		if bool(r.get("valid", false)) and String(r.get("kind", "")) in HOSTILE_KINDS and not bool(r.get("friendly", false)):
			out.append(r)
	return out


func _tick_slot(b: WarBand, slot: int, dt: float) -> void:
	var _qt := ValleyLife.QB()
	_tick_slot_q36(b, slot, dt)
	ValleyLife.QE("valley_war_band._tick_slot", _qt)


func _tick_slot_q36(b: WarBand, slot: int, dt: float) -> void:
	var lead := leader(slot)
	var live := b.living(slot)
	if lead == null:
		return
	var lp := lead.global_position
	var lyaw := lead.rotation.y
	var order := b.order_of(slot)
	var foes := _foes()
	var routed := b.is_routed(slot)
	var shown := String(_morale_seen.get(slot, "steady"))
	var now_state := b.morale_state(slot)
	if now_state != shown:
		_morale_seen[slot] = now_state
		if now_state == "routed":
			_on_rout(slot)
		elif shown == "routed":
			_on_rally(slot)
	# Calm: no hostile that is up and angry near the leader for a while is a rest (campfire_rest), once per calm.
	var near_foe := false
	for f: Dictionary in foes:
		if bool(f.get("aggro", false)) and _flat(lp, f["pos"]) <= float(WarBandData.morale().get("calm_radius_m", 25.0)):
			near_foe = true
			break
	_calm_t[slot] = 0.0 if near_foe else float(_calm_t.get(slot, 0.0)) + dt
	if not near_foe and now_state != "steady" and float(_calm_t[slot]) >= float(WarBandData.morale().get("calm_rest_s", 8.0)):
		_calm_t[slot] = 0.0
		b.morale_restore(slot, String(WarBandData.morale().get("rest", "campfire_rest")))
	var n := live.size()
	var spots := _spots(b, slot, order, n, lp, lyaw)
	var allies: Array = []
	for i in n:
		var m: Dictionary = live[i]
		var key := "%d:%s" % [slot, String(m["id"])]
		if not bodies.has(key):
			_spawn_body(slot, m, spots[i][0], float(spots[i][1]))
		allies.append(bodies[key])
	for i in n:
		var bd: Dictionary = allies[i]
		var lod_far := _flat(bd["pos"], lp) > LOD_M
		bd["acc"] = float(bd.get("acc", 0.0)) + dt
		if lod_far and float(bd["acc"]) < LOD_STEP_S:
			continue
		var sdt := float(bd["acc"])
		bd["acc"] = 0.0
		_tick_member(b, slot, bd, live[i], spots[i], sdt, foes, allies, lp, order, routed)


## Each living member's place for the order: [Vector3 on the ground, yaw].
func _spots(b: WarBand, slot: int, order: String, n: int, lp: Vector3, lyaw: float) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _spots_q36(b, slot, order, n, lp, lyaw)
	ValleyLife.QE("valley_war_band._spots", _qt)
	return _qr


func _spots_q36(b: WarBand, slot: int, order: String, n: int, lp: Vector3, lyaw: float) -> Array:
	var out: Array = []
	var taken: Array[Vector2] = []
	var anchor := lp
	var yaw := lyaw
	var key := order
	if order == "hold":
		anchor = b.hold_point(slot)
		yaw = b.hold_yaw(slot)
	var fm := WarBandData.formation(key)
	var side_m := ValleyBandView.place_f("side_m", 1.6) if order == "follow" else 0.0
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	for i in n:
		var p := anchor
		if order == "fall_back":
			var per := maxi(1, int(fm.get("per_ring", 6)))
			var ring := i / per
			var ang := float(i % per) / float(per) * TAU + float(ring) * 0.5 + yaw
			var r := float(fm.get("ring_m", 2.2)) + float(ring) * float(fm.get("ring_step_m", 1.3))
			p = anchor + Vector3(sin(ang), 0.0, cos(ang)) * r
		else:
			var per := maxi(1, int(fm.get("per_rank", 4)))
			var rank := i / per
			var in_rank := mini(per, n - rank * per)
			var file := i % per
			var lateral := (float(file) - float(in_rank - 1) * 0.5) * float(fm.get("file_m", 1.7))
			if order == "follow":                  # lane N review: behind and to the side, never in the hero's line
				lateral = (1.0 if file % 2 == 0 else -1.0) * (side_m + float(file / 2) * float(fm.get("file_m", 1.7)))
			var back := float(fm.get("first_rank_m", 2.6)) + float(rank) * float(fm.get("rank_m", 1.9))
			if order == "hold":
				back = float(rank) * float(fm.get("rank_m", 1.4))
			p = anchor - fwd * back + right * lateral
		var there := WalkRound.room(Vector2(p.x, p.z), taken, WarBandData.fight_f("apart_m", 1.1))
		taken.append(there)
		p = Vector3(there.x, p.y, there.y)
		p.y = _ground(p.x, p.z, anchor.y)
		out.append([p, yaw])
	var view := ValleyBandView.find(host) if order == "follow" and slot == local_slot() else null
	if view != null:                                # lane N review: aside from the one met (camera and hero lines)
		view.place_spots(self, slot, b.living(slot), out, lp)
		for e: Array in out:
			var q: Vector3 = e[0]
			e[0] = Vector3(q.x, _ground(q.x, q.z, anchor.y), q.z)
	return out


## A foe that is up and angry within the calm radius of the leader.
static func _foe_up(foes: Array, lp: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _foe_up_q36(foes, lp)
	ValleyLife.QE("valley_war_band._foe_up", _qt)
	return _qr


static func _foe_up_q36(foes: Array, lp: Vector3) -> bool:
	for f: Dictionary in foes:
		if bool(f.get("aggro", false)) and _flat(lp, f["pos"]) <= float(WarBandData.morale().get("calm_radius_m", 25.0)):
			return true
	return false


func _pick_target(bd: Dictionary, spot: Vector3, foes: Array, lp: Vector3, order: String, routed: bool) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _pick_target_q36(bd, spot, foes, lp, order, routed)
	ValleyLife.QE("valley_war_band._pick_target", _qt)
	return _qr


func _pick_target_q36(bd: Dictionary, spot: Vector3, foes: Array, lp: Vector3, order: String, routed: bool) -> Dictionary:
	if routed:
		return {}
	var pos: Vector3 = bd["pos"]
	var cur := String(bd.get("target_id", ""))
	var best: Dictionary = {}
	var best_d := INF
	for f: Dictionary in foes:
		var fp: Vector3 = f["pos"]
		var d := _flat(pos, fp)
		var ok := false
		match order:
			"charge":
				ok = _flat(lp, fp) <= WarBandData.fight_f("charge_m", 45.0)
			"follow":
				ok = bool(f.get("aggro", false)) and d <= WarBandData.fight_f("engage_m", 9.0) and _flat(lp, fp) <= WarBandData.fight_f("leash_m", 16.0)
				if String(f["id"]) == cur:
					ok = bool(f.get("aggro", false)) and _flat(lp, fp) <= WarBandData.fight_f("leash_m", 16.0)
			"hold":
				ok = _flat(spot, fp) <= WarBandData.fight_f("hold_engage_m", 4.5)
			"fall_back":
				ok = d <= WarBandData.fight_f("fall_back_engage_m", 2.2)
		if not ok:
			continue
		if String(f["id"]) == cur:
			d -= 2.0                                 # stick with the one already fought
		if d < best_d:
			best_d = d
			best = f
	return best


func _tick_member(b: WarBand, slot: int, bd: Dictionary, m: Dictionary, spot: Array, dt: float, foes: Array, allies: Array,
		lp: Vector3, order: String, routed: bool) -> void:
	var _qt := ValleyLife.QB()
	_tick_member_q36(b, slot, bd, m, spot, dt, foes, allies, lp, order, routed)
	ValleyLife.QE("valley_war_band._tick_member", _qt)


func _tick_member_q36(b: WarBand, slot: int, bd: Dictionary, m: Dictionary, spot: Array, dt: float, foes: Array, allies: Array,
		lp: Vector3, order: String, routed: bool) -> void:
	var actor := bd.get("actor") as EncounterActor
	if actor == null or not is_instance_valid(actor):
		return
	var pos: Vector3 = bd["pos"]
	var yaw := float(bd["yaw"])
	var speed := float(m["move_speed"])
	var moved := 0.0
	m["hp"] = maxf(0.0, actor.hp)
	# Down or dead (the enemy's blow came through RigActor.receive_hit on this body). Every fall since the morning makes
	# the next blade's blow likelier to be the last one (cloud X: a friend knocked down five times never died).
	actor.fall_wear = float(WarBand.falls_today(m, _tick_now())) * WarBandData.fight_f("fall_wear_overkill", 15.0)
	if actor.dead:
		_member_fell(b, slot, bd, m, "dead")
		return
	if actor.is_down():
		if not bool(m["down"]):
			b.member_downed(slot, String(m["id"]))
			if b.count_fall(slot, String(m["id"]), _tick_now()) == int(WarBandData.fight_f("last_fall_warned_at", 2.0)) and slot == local_slot():
				_toast(WarBandData.caption("badly_hurt") % String(m["name"]))
			fall_log.append({"slot": slot, "member": String(m["id"]), "how": "downed"})
			_bark(slot, String(m["id"]), WarBandData.pick(WarBandData.barks("downed"), b.world_seed, slot * 1000 + int(m["num"]), fall_log.size(), 0))
			bd["down_t"] = 0.0
		bd["down_t"] = float(bd.get("down_t", 0.0)) + dt
		actor.move_speed_now = 0.0
		actor.targets = []
		actor.encounter_tick(dt)
		# cloud SK: the leader's medicine for the band (getup_for): sooner up, and with more of their health.
		var sk_up := getup_for(LoreSk.book(_session()), slot)
		if float(bd["down_t"]) >= float(sk_up["after_s"]):
			actor.stand_up(pos, yaw)
			actor.collision_layer = 0
			actor.vitals.max_hp = float(m["max_hp"])
			actor.vitals.hp = float(m["max_hp"]) * float(sk_up["hp_frac"])
			m["down"] = false
			bd["down_t"] = 0.0
			_bark(slot, String(m["id"]), WarBandData.pick(WarBandData.barks("stand_up"), b.world_seed, slot * 1000 + int(m["num"]), 3, 0))
		return
	var spot_p: Vector3 = spot[0]
	var spot_yaw := float(spot[1])
	bd["cooldown"] = maxf(0.0, float(bd.get("cooldown", 0.0)) - dt)
	var tgt := _pick_target(bd, spot_p, foes, lp, order, routed)
	bd["target_id"] = String(tgt.get("id", ""))
	var state := "form"
	var low := false
	var fs := actor.fsm.state
	var attacking := actor.fsm.is_attack()
	if routed:
		state = "rout"
		# Run from the nearest hostile (toward the leader's far side when none is near).
		var nearest: Dictionary = {}
		var nd := INF
		for f: Dictionary in foes:
			var d := _flat(pos, f["pos"])
			if d < nd:
				nd = d
				nearest = f
		var away := Vector3.ZERO
		if not nearest.is_empty() and nd < 30.0:
			var fp: Vector3 = nearest["pos"]
			away = Vector3(pos.x - fp.x, 0.0, pos.z - fp.z)
		elif _flat(pos, lp) > 6.0:
			away = Vector3(lp.x - pos.x, 0.0, lp.z - pos.z)
		if away.length() > 0.05 and not attacking:
			var dir := away.normalized()
			var go := _gather(bd, dir * speed * WarBandData.fight_f("run_speed_mult", 1.45), dt)
			pos += go * dt
			moved = go.length()
			yaw = PathWalk.turn(yaw, atan2(dir.x, dir.z), dt, 8.0)
	elif not tgt.is_empty():
		state = "engage"
		var fp: Vector3 = tgt["pos"]
		var to := Vector3(fp.x - pos.x, 0.0, fp.z - pos.z)
		var d := to.length()
		var dir := to / d if d > 0.01 else Vector3(sin(yaw), 0.0, cos(yaw))
		var round_foe := WalkRound.of(bd)
		var by := round_foe.aim(Vector2(pos.x, pos.z), Vector2(fp.x, fp.z), dt)
		if round_foe.bent and d > 1.5:
			dir = Vector3(by.x - pos.x, 0.0, by.y - pos.z).normalized()
		var reach := actor.reach_m() + float(tgt.get("radius", 0.45))
		if not attacking:
			yaw = lerp_angle(yaw, atan2(dir.x, dir.z), clampf(10.0 * dt, 0.0, 1.0))
		# Off the mark and up to reach at their own ease: the pace falls with the last strides, it is not cut off.
		var short := maxf(0.0, d - (reach - 0.35))
		var near := not attacking and d > reach - 0.15
		var go := _gather(bd, dir * minf(speed * (WarBandData.fight_f("run_speed_mult", 1.45) if d > 3.0 else 1.0), 0.5 + short * 4.0) if near else Vector3.ZERO, dt)
		pos += go.limit_length(short / maxf(dt, 0.001)) * dt
		moved = go.length()
		if not near and not attacking and float(bd["cooldown"]) <= 0.0 and fs in [ActionFSM.State.IDLE, ActionFSM.State.BLOCK]:
			_begin_swing(b, slot, bd, m)
	else:
		var to_s := Vector3(spot_p.x - pos.x, 0.0, spot_p.z - pos.z)
		var d := to_s.length()
		if d > WarBandData.fight_f("teleport_m", 60.0):
			pos = spot_p                             # the leader travelled: the band catches up off-screen
			d = 0.0
		# They keep pace with their place in the line: its own speed and what they are short of it, eased. (At one set
		# speed until they were there, and then none, they stopped and started behind a walking leader.)
		var most := speed * (WarBandData.fight_f("run_speed_mult", 1.45) if d > WarBandData.fight_f("catch_up_m", 6.0) else 1.0)
		var lead := leader(slot)                 # cloud SK: riding.band_pace_mult, the band closes up on a rider
		most *= band_pace(_sk_book(), slot, lead != null and is_instance_valid(lead.carrier) and lead.carrier is HorseBody)
		var sv: Vector3 = bd.get("spot_v", Vector3.ZERO)
		var sw: Vector3 = bd.get("spot_was", spot_p)
		if dt > 0.0:
			sv = sv.lerp((Vector3(spot_p.x - sw.x, 0.0, spot_p.z - sw.z) / dt).limit_length(most), 1.0 - exp(-6.0 * dt))
		bd["spot_v"] = sv
		bd["spot_was"] = spot_p
		# Cloud X: when he goes low they go low, once they are up with him; who is behind runs up first.
		low = order == "follow" and lead != null and lead.crouched and not planted_band_upright and _flat(pos, lp) <= WarBandData.fight_f("crouch_with_m", 7.0)
		if low:
			most = minf(most, RigActor.CROUCH * WarBandData.fight_f("crouch_catch_up", 1.35))
		var go: Vector3 = bd.get("go", Vector3.ZERO)
		var want := Vector3.ZERO if attacking or (d < 0.35 and sv.length() < 0.25 and go.length() < 0.2) else (sv + to_s * 1.8).limit_length(most)
		var round_it := WalkRound.of(bd)
		var by := round_it.aim(Vector2(pos.x, pos.z), Vector2(spot_p.x, spot_p.z), dt)
		if round_it.bent and want != Vector3.ZERO:
			want = Vector3(by.x - pos.x, 0.0, by.y - pos.z).normalized() * maxf(want.length(), speed * 0.8)
		go = go.move_toward(want, (7.0 if not round_it.bent else 14.0) * dt)
		pos += go * dt
		moved = go.length()
		if moved > 0.3:
			yaw = PathWalk.turn(yaw, atan2(go.x, go.z), dt)
		else:
			yaw = PathWalk.turn(yaw, spot_yaw, dt, 4.0)
		bd["go"] = go
	# Keep apart from each other (never stacked in one place) and off the leader.
	var apart := WarBandData.fight_f("apart_m", 1.1)
	for o_v: Variant in allies:
		var o: Dictionary = o_v
		if o == bd:
			continue
		var gap := Vector3(pos.x - (o["pos"] as Vector3).x, 0.0, pos.z - (o["pos"] as Vector3).z)
		var gl := gap.length()
		if gl < apart and gl > 0.001:
			pos += gap / gl * (apart - gl) * 0.5
	var lg := Vector3(pos.x - lp.x, 0.0, pos.z - lp.z)
	if lg.length() < 1.0 and lg.length() > 0.001:
		pos = Vector3(lp.x, pos.y, lp.z) + lg.normalized() * 1.0
	var kept := WalkRound.of(bd)._clear_of(Vector2((bd["pos"] as Vector3).x, (bd["pos"] as Vector3).z), Vector2(pos.x, pos.z), dt) if WalkRound.on else Vector2(pos.x, pos.z)
	pos = Vector3(kept.x, pos.y, kept.y)
	pos.y = PathWalk.climb((bd["pos"] as Vector3).y, _ground(pos.x, pos.z, pos.y), moved, dt)
	bd["pos"] = pos
	bd["yaw"] = yaw
	bd["state"] = state
	actor.place(pos, yaw)
	actor.targets = []                               # a member's blow is resolved by the encounter's rules, not the sweep
	actor.move_speed_now = moved
	actor._crouch(low)
	actor.anim.crouch = actor.crouched
	actor.overlay = _overlay(state)
	# With no foe about and a leader at peace, blades are put away, in a camp that holds its ground as well; they come out when
	# the leader's does or a foe is up, near the leader or near where they stand.
	var lead_body := leader(slot)
	var calm_now := state == "form" and not _foe_up(foes, lp) and not _foe_up(foes, pos) and (lead_body == null or not lead_body.anim.ready)
	actor.at_peace(calm_now)
	var shielded := String(m["shield"]) != "" and state != "rout" and not actor.fsm.is_attack()
	actor.anim.shield_raised = shielded and ((order == "hold" and not calm_now) or state == "engage")
	# P1 perf: a member walking in formation (no swing, no stagger) is posed every other frame, alternating across the
	# band; one fighting, struck or swinging is posed every frame.
	var pose_dt := float(bd.get("pose_acc", 0.0)) + dt
	var calm := state == "form" and not actor.fsm.is_attack() and actor.fsm.state in [ActionFSM.State.IDLE, ActionFSM.State.BLOCK]
	if calm and pose_dt < CALM_POSE_S and (int(bd["row_slot"]) + _frame) % 2 == 1:
		bd["pose_acc"] = pose_dt
		return
	bd["pose_acc"] = 0.0
	var step := actor.encounter_tick(pose_dt)
	if step != Vector3.ZERO:
		bd["pos"] = WalkRound.of(bd).next(pos, actor.global_position, 0.0)
		actor.global_position = bd["pos"]
	# The blow lands on the first ACTIVE frame of the swing.
	if actor.fsm.state == ActionFSM.State.ACTIVE and not bool(bd.get("swing_done", true)):
		bd["swing_done"] = true
		_resolve_swing(b, slot, bd, m)


## A member's own pace, eased toward `want` (m/s): nobody is at a run, or stock still, from one frame to the next.
static func _gather(bd: Dictionary, want: Vector3, dt: float) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _gather_q36(bd, want, dt)
	ValleyLife.QE("valley_war_band._gather", _qt)
	return _qr


static func _gather_q36(bd: Dictionary, want: Vector3, dt: float) -> Vector3:
	var go: Vector3 = (bd.get("go", Vector3.ZERO) as Vector3).move_toward(want, 9.0 * dt)
	bd["go"] = go
	return go


func _begin_swing(b: WarBand, slot: int, bd: Dictionary, m: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_begin_swing_q36(b, slot, bd, m)
	ValleyLife.QE("valley_war_band._begin_swing", _qt)


func _begin_swing_q36(b: WarBand, slot: int, bd: Dictionary, m: Dictionary) -> void:
	var actor := bd["actor"] as EncounterActor
	var heavy := actor.family == &"heavy"
	var n := int(bd.get("swings", 0)) + 1
	var spec := {"id": "warband_cut", "windup_s": WarBandData.fight_f("windup_s", 0.55) * (1.25 if heavy else 1.0),
		"active_s": WarBandData.fight_f("active_s", 0.16), "recover_s": WarBandData.fight_f("recover_s", 0.5) * (1.3 if heavy else 1.0),
		"dir": "overhead" if heavy else ("right" if (n & 1) == 1 else "left"), "heavy": heavy, "damage": 0.0, "poise": 0.0,
		"guard_break": heavy, "kind": &"swing", "seg": &"", "ranged": false}
	if not actor.begin(spec):
		return
	bd["swings"] = n
	bd["swing_done"] = false
	var cd: Array = WarBandData.fight().get("cooldown_s", [1.0, 1.7])
	var c := RealmRng.draw_float_range(b.world_seed, slot * 1000 + int(m["num"]) + 1, WarBand.STREAM_FIGHT, n, 0, float(cd[0]), float(cd[1]))
	if b.morale_state(slot) == "wavering":
		c *= float(WarBandData.morale().get("wavering_cooldown_mult", 1.5))
	# cloud SK: the leader's cutthroats strike sooner at a foe turned on him (short.band_flank_rate, scope band).
	var enc := _enc()
	var t_slot := int(enc.get_target_status(String(bd.get("target_id", ""))).get("target_slot", -1)) if enc != null else -1
	c /= flank_rate(_sk_book(), slot, t_slot)
	bd["cooldown"] = c + float(spec["windup_s"])


func _resolve_swing(b: WarBand, slot: int, bd: Dictionary, m: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_resolve_swing_q36(b, slot, bd, m)
	ValleyLife.QE("valley_war_band._resolve_swing", _qt)


func _resolve_swing_q36(b: WarBand, slot: int, bd: Dictionary, m: Dictionary) -> void:
	var enc := _enc()
	var tid := String(bd.get("target_id", ""))
	if enc == null or tid == "":
		return
	var actor := bd["actor"] as EncounterActor
	var yaw := float(bd["yaw"])
	# cloud SK: the leader's drill for this member's weapon family ("<family>.band_damage_mult", scope band; any family).
	var drill := band_drill_mult(host, slot, String(actor.family))
	bd["drill_mult"] = drill
	var res := enc.apply_ally_melee_hit(tid, {
		"damage": float(m["attack_damage"]) * drill, "armor_pierce": float(m["armor_pierce"]), "poise_damage": float(m["poise_damage"]),
		"guard_break": actor.family == &"heavy", "heavy": actor.family == &"heavy",
		"from": bd["pos"], "dir": Vector3(sin(yaw), 0.0, cos(yaw)),
		"reach_m": actor.reach_m() + WarBandData.fight_f("reach_slack_m", 0.35), "arc_deg": WarBandData.fight_f("arc_deg", 110.0),
		"row_slot": WarBand.row_slot(slot, int(m["num"])),
		"credit": {"slot": slot, "member": String(m["id"]), "name": String(m["name"]), "source": String(m["source"])},
	})
	bd["last_result"] = res


## cloud SK: how much harder the leader's drill makes a band member fighting with `kit_family` (WeaponKit family:
## blade, heavy, blunt, polearm, short, ...) hit: SkillBook.fx("<skill family>.band_damage_mult", "band"). 1 = none.
static func band_drill_mult(p_host: Object, slot: int, kit_family: String) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = band_drill_mult_q36(p_host, slot, kit_family)
	ValleyLife.QE("valley_war_band.band_drill_mult", _qt)
	return _qr


static func band_drill_mult_q36(p_host: Object, slot: int, kit_family: String) -> float:
	return SkWeaponFx.family_fx(p_host, slot, SkWeaponFx.family_of(p_host, kit_family), ".band_damage_mult", "band")


func _overlay(state: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _overlay_q36(state)
	ValleyLife.QE("valley_war_band._overlay", _qt)
	return _qr


func _overlay_q36(state: String) -> Dictionary:
	var D := PI / 180.0
	if state == "rout":
		return {&"torso": Vector3(18.0, 0.0, 0.0) * D, &"head": Vector3(8.0, 0.0, 0.0) * D}
	return {}


# ------------------------------------------------------------------ hits, kills and deeds

func _on_player_hit(hit: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_on_player_hit_q36(hit)
	ValleyLife.QE("valley_war_band._on_player_hit", _qt)


func _on_player_hit_q36(hit: Dictionary) -> void:
	_note_damage(String(hit.get("target_id", "")), float(hit.get("damage", 0.0)), "p:%d" % local_slot())


func _note_damage(tid: String, dmg: float, who: String) -> void:
	var _qt := ValleyLife.QB()
	_note_damage_q36(tid, dmg, who)
	ValleyLife.QE("valley_war_band._note_damage", _qt)


func _note_damage_q36(tid: String, dmg: float, who: String) -> void:
	if tid == "" or dmg <= 0.0:
		return
	var arr: Array = _damage.get(tid, [])
	arr.append([sim_time, dmg, who])
	var win := WarBandData.fight_f("damage_share_window_s", 60.0)
	while not arr.is_empty() and sim_time - float(arr[0][0]) > win:
		arr.pop_front()
	_damage[tid] = arr


## The others who did >= damage_share_frac of the damage on `tid` in the window (SIM_CONTRACT 10.2 DamageShare).
func damage_shares(tid: String, killer: String) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = damage_shares_q36(tid, killer)
	ValleyLife.QE("valley_war_band.damage_shares", _qt)
	return _qr


func damage_shares_q36(tid: String, killer: String) -> Array:
	var per := {}
	var total := 0.0
	var win := WarBandData.fight_f("damage_share_window_s", 60.0)
	for e: Array in _damage.get(tid, []):
		if sim_time - float(e[0]) <= win:
			per[String(e[2])] = float(per.get(String(e[2]), 0.0)) + float(e[1])
			total += float(e[1])
	var out: Array = []
	for w: String in per:
		if w != killer and total > 0.0 and float(per[w]) / total >= WarBandData.fight_f("damage_share_frac", 0.3):
			out.append(w)
	out.sort()
	return out


func _on_ally_hit(hit: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_on_ally_hit_q36(hit)
	ValleyLife.QE("valley_war_band._on_ally_hit", _qt)


func _on_ally_hit_q36(hit: Dictionary) -> void:
	var cr: Dictionary = hit.get("credit", {})
	var slot := int(cr.get("slot", -1))
	var mid := String(cr.get("member", ""))
	var who := "m:%d:%s" % [slot, mid]
	_note_damage(String(hit.get("target_id", "")), float(hit.get("damage", 0.0)), who)
	if not bool(hit.get("defeated", false)):
		return
	var b := band()
	if b == null or slot < 0:
		return
	var m := b.member(slot, mid)
	var tid := String(hit.get("target_id", ""))
	var shares := damage_shares(tid, who)
	var dl := _deeds_ledger()
	var captain := tid == ValleyDeeds.CAPTAIN_KEY and dl != null and bool(dl.call(&"captain_alive"))
	var d := _record_kill(slot, m, hit, shares)
	kill_log.append({"slot": slot, "member": mid, "target_id": tid, "target_kind": String(hit.get("target_kind", "")),
		"deed": d, "shares": shares})
	b.member_kill(slot, mid)
	if captain:
		_captain_deed(slot, mid, int(d.get("store_agent", member_person(slot, m))), hit.get("spark_pos", Vector3.ZERO))
	if not m.is_empty():
		_bark(slot, mid, WarBandData.pick(WarBandData.barks("kill"), b.world_seed, slot * 1000 + int(m["num"]), kill_log.size(), 0))


## The crag captain fell to a member: the M4 captain deed for the leader's slot, the member its agent
## (ValleyDeeds.band_slew_captain); the local player's presenter refreshes the atlas and autosaves as for his own kill.
func _captain_deed(slot: int, mid: String, agent: int, at: Vector3) -> void:
	var _qt := ValleyLife.QB()
	_captain_deed_q36(slot, mid, agent, at)
	ValleyLife.QE("valley_war_band._captain_deed", _qt)


func _captain_deed_q36(slot: int, mid: String, agent: int, at: Vector3) -> void:
	var dl := _deeds_ledger()
	if dl == null:
		return
	var rec: Dictionary = dl.call(&"band_slew_captain", slot, agent, at, mid)
	if slot == local_slot() and host != null and host.has_method(&"_deeds_presenter"):
		var pres: Variant = host.call(&"_deeds_presenter")
		if pres != null and (pres as Object).has_method(&"on_band_deed"):
			(pres as Object).call(&"on_band_deed", rec)


func _store() -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _store_q36()
	ValleyLife.QE("valley_war_band._store", _qt)
	return _qr


func _store_q36() -> Object:
	var s := _session()
	var dl: Variant = s.get(&"deeds") if s != null else null
	if dl == null:
		return null
	var st: Variant = (dl as Object).get(&"store")
	return st as Object if st != null else null


func _deeds_ledger() -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _deeds_ledger_q36()
	ValleyLife.QE("valley_war_band._deeds_ledger", _qt)
	return _qr


func _deeds_ledger_q36() -> Object:
	var s := _session()
	var dl: Variant = s.get(&"deeds") if s != null else null
	return dl as Object if dl != null else null


## The member's Person in the valley's store (made on first need, keyed "warband:<slot>:<member>").
func member_person(slot: int, m: Dictionary) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = member_person_q36(slot, m)
	ValleyLife.QE("valley_war_band.member_person", _qt)
	return _qr


func member_person_q36(slot: int, m: Dictionary) -> int:
	var dl := _deeds_ledger()
	if dl == null or m.is_empty():
		return 0
	var st: Object = dl.call(&"ensure")
	if st == null:
		return 0
	var key := StringName("warband:%d:%s" % [slot, String(m["id"])])
	var pid := int(st.call(&"person_by_key", key))
	if ValleyFriends.is_resident(String(m["id"])):         # one of the town's own is themselves
		pid = int(m.get("person_id", 0)) if (st.get(&"persons") as Dictionary).has(int(m.get("person_id", 0))) else pid
	if pid == 0:
		var nm := String(m["name"])
		pid = int(st.call(&"add_person", {"name": nm, "first": nm.split(" ")[0], "sex": "x", "role": "role.guard",
			"traits": [0, 0, 0, 0, 0, 0, 0, 0], "wealth": 5, "key": key, "location": int(st.get(&"venue")),
			"flags": E.P_ALIVE | E.P_PERMANENT | E.P_COMPANION}))   # one of the band, not a notable
	var b := bodies.get("%d:%s" % [slot, String(m["id"])], {}) as Dictionary
	if b.has("actor") and is_instance_valid(b["actor"]):
		_person_of_actor[(b["actor"] as RigActor).actor_id] = pid
	return pid


func _victim_person(tid: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _victim_person_q36(tid)
	ValleyLife.QE("valley_war_band._victim_person", _qt)
	return _qr


func _victim_person_q36(tid: String) -> int:
	if tid.begins_with(ValleyBattle.ID_PREFIX) and host != null:
		var vb := host.get_node_or_null(ValleyBattle.NODE_NAME)
		return int(vb.call(&"soldier_person", tid)) if vb != null else 0
	var dl := _deeds_ledger()
	if dl == null or not (tid in ValleyDeeds.BANDIT_KEYS):
		return 0
	dl.call(&"ensure")
	return int(dl.call(&"person_by_key", tid))


func _who_person(slot: int, who: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _who_person_q36(slot, who)
	ValleyLife.QE("valley_war_band._who_person", _qt)
	return _qr


func _who_person_q36(slot: int, who: String) -> int:
	var dl := _deeds_ledger()
	if dl == null:
		return 0
	if who.begins_with("p:"):
		return int(dl.call(&"join_slot", int(who.substr(2))))
	var parts := who.split(":")
	if parts.size() >= 3:
		var b := band()
		var m := b.member(int(parts[1]), ":".join(parts.slice(2))) if b != null else {}
		return member_person(int(parts[1]), m)
	return 0


## The Kill deed of an allied kill (SIM_CONTRACT 10.1): agent = the member's Person, target = the victim's, the
## others with >= 30 % of the damage as instruments (DamageShare). Emitted through the band's CombatDeeds, whose sink
## journals it into Belorgard's store (the same Chronicle-shaped inbox the hero's Kill goes to).
func _record_kill(slot: int, m: Dictionary, hit: Dictionary, shares: Array) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _record_kill_q36(slot, m, hit, shares)
	ValleyLife.QE("valley_war_band._record_kill", _qt)
	return _qr


func _record_kill_q36(slot: int, m: Dictionary, hit: Dictionary, shares: Array) -> Dictionary:
	var tid := String(hit.get("target_id", ""))
	var agent := member_person(slot, m)
	var victim := _victim_person(tid)
	var inst: Array = []
	for w: String in shares:
		var p := _who_person(slot, w)
		if p != 0 and p != agent:
			inst.append(p)
	var at: Vector3 = hit.get("spark_pos", Vector3.ZERO)
	var wit := _witnesses(agent, victim, at)
	deeds.default_slot = slot
	var kind := String(hit.get("target_kind", ""))
	return deeds.emit(CombatDeeds.KILL, agent, [victim] if victim != 0 else [], at, {
		"subkind": StringName(kind if kind != "bandit" or tid != ValleyDeeds.CAPTAIN_KEY else "bandit_captain"),
		"instruments": inst, "attribution": &"DamageShare" if not inst.is_empty() else &"Direct",
		"magnitude": 0.8, "payload": [0, CombatDeeds.FLAG_SELF_DEFENCE], "witnesses": wit})


func _witnesses(agent: int, victim: int, at: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _witnesses_q36(agent, victim, at)
	ValleyLife.QE("valley_war_band._witnesses", _qt)
	return _qr


func _witnesses_q36(agent: int, victim: int, at: Vector3) -> Array:
	var st := _store()
	if st == null or host == null or not host.has_method(&"_deeds_presenter"):
		return []
	var pres: Variant = host.call(&"_deeds_presenter")
	if pres == null:
		return []
	var obs: Array = (pres as Object).call(&"observers")
	return CrimeWitness.witnesses(st, agent, victim, at, obs, Callable(), "")


## CombatDeeds sink: a deed of the band's (or done to it) into Belorgard's store. Ids that are bodies are mapped to
## their Persons (members by key; the crag bandits by their combat keys); deeds with nobody known as agent are kept
## in `deeds.records` only.
func _deed_to_store(d: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_deed_to_store_q36(d)
	ValleyLife.QE("valley_war_band._deed_to_store", _qt)


func _deed_to_store_q36(d: Dictionary) -> void:
	var dl := _deeds_ledger()
	var st := _store()
	if dl == null or st == null or int(d.get("kind", 0)) != CombatDeeds.KILL:
		return                                       # Assault/Defeat on a body stay in deeds.records (the sim's are the kills)
	var agent := _map_actor(int(d.get("agent", 0)))
	if agent == 0:
		return
	var targets: Array = []
	for t: Variant in d.get("targets", []):
		var tp := _map_actor(int(t))
		if tp != 0:
			targets.append(tp)
	if targets.is_empty():
		return                                       # a wolf: no Person to have killed (the hero's wolf kills are not journaled either)
	var place := int(st.call(&"place_by_key", &"crag")) if String(d.get("subkind", "")) != "soldier" else 0
	if place == 0:
		place = int(st.get(&"venue"))
	var rec := {"kind": String(CombatDeeds.NAMES.get(int(d["kind"]), "Kill")), "subkind": String(d.get("subkind", "")), "agent": agent, "targets": targets,
		"place": place, "magnitude": float(d.get("magnitude", 1.0)), "payload": d.get("payload", [0, 0]),
		"witnesses": d.get("witnesses", []), "trace": int(d.get("trace", 1)),
		"attribution": 4 if StringName(d.get("attribution", &"Direct")) == &"DamageShare" else 0,
		"instruments": d.get("instruments", []), "slot": int(d.get("slot", 0)), "bubble_seq": int(d.get("bubble_seq", 0))}
	st.call(&"submit_deed", rec)
	st.call(&"advance_ticks", 0)
	d["store_agent"] = agent
	d["store_targets"] = targets
	if int(d["kind"]) == CombatDeeds.KILL and not targets.is_empty():
		var victim := int(targets[0])
		var persons: Dictionary = st.get(&"persons")
		if persons.has(victim):
			# The victim is dead in the store, as ValleyDeeds.bandit_slain leaves him.
			persons[victim].death_tick = int(st.get(&"tick"))
			persons[victim].flags = int(persons[victim].flags) & ~E.P_ALIVE
			st.call(&"_touch", "persons", victim)
	var barks: Variant = dl.get(&"barks")
	if barks != null and (barks as Object).has_method(&"on_deed"):
		(barks as Object).call(&"on_deed", rec)


func _map_actor(id: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _map_actor_q36(id)
	ValleyLife.QE("valley_war_band._map_actor", _qt)
	return _qr


func _map_actor_q36(id: int) -> int:
	if id == 0:
		return 0
	if _person_of_actor.has(id):
		return int(_person_of_actor[id])
	var st := _store()
	if st != null and (st.get(&"persons") as Dictionary).has(id):
		return id                                    # already a Person id (an allied kill names Persons)
	for k: String in bodies:
		var bd: Dictionary = bodies[k]
		var a := bd.get("actor") as RigActor
		if a != null and is_instance_valid(a) and a.actor_id == id:
			var b := band()
			return member_person(int(bd["slot"]), b.member(int(bd["slot"]), String(bd["id"])) if b != null else {})
	for k: String in ValleyDeeds.BANDIT_KEYS:
		if AiData.key_id(k) == id:
			var p := _victim_person(k)
			_person_of_actor[id] = p
			return p
	return 0


## cloud SK: how a downed member of `slot`'s band gets up with the leader's medicine perks (band scope):
## {after_s: downed_get_up_s x medicine.getup_s_mult, hp_frac: get_up_hp_frac + medicine.getup_hp_add (at most 0.9)}.
static func getup_for(bk: SkillBook, slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = getup_for_q36(bk, slot)
	ValleyLife.QE("valley_war_band.getup_for", _qt)
	return _qr


static func getup_for_q36(bk: SkillBook, slot: int) -> Dictionary:
	return {"after_s": WarBandData.fight_f("downed_get_up_s", 12.0) * LoreSk.fx(bk, slot, "medicine.getup_s_mult", 1.0, "band"),
		"hp_frac": minf(0.9, WarBandData.fight_f("get_up_hp_frac", 0.35) + LoreSk.fx(bk, slot, "medicine.getup_hp_add", 0.0, "band"))}


## cloud SK act (medicine.act_dress): the fallen member of `slot`'s band nearest `at` within `reach_m`, {} when none.
func downed_near(slot: int, at: Vector3, reach_m: float) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = downed_near_q36(slot, at, reach_m)
	ValleyLife.QE("valley_war_band.downed_near", _qt)
	return _qr


func downed_near_q36(slot: int, at: Vector3, reach_m: float) -> Dictionary:
	var b := band()
	var best := {}
	var best_d := reach_m
	for m: Dictionary in (b.members(slot) if b != null else []):
		var bd: Dictionary = bodies.get("%d:%s" % [slot, String(m["id"])], {})
		if bool(m.get("down", false)) and bd.get("pos") is Vector3 and _flat(bd["pos"], at) <= best_d:
			best_d = _flat(bd["pos"], at)
			best = m
	return best


## cloud SK act: he has lain long enough: _tick_member stands him up on its next tick, by its own rule.
func stand_member(slot: int, member_id: String) -> void:
	var _qt := ValleyLife.QB()
	stand_member_q36(slot, member_id)
	ValleyLife.QE("valley_war_band.stand_member", _qt)


func stand_member_q36(slot: int, member_id: String) -> void:
	var bd: Dictionary = bodies.get("%d:%s" % [slot, member_id], {})
	if not bd.is_empty():
		bd["down_t"] = 1.0e6


func _member_fell(b: WarBand, slot: int, bd: Dictionary, m: Dictionary, how: String) -> void:
	var _qt := ValleyLife.QB()
	_member_fell_q36(b, slot, bd, m, how)
	ValleyLife.QE("valley_war_band._member_fell", _qt)


func _member_fell_q36(b: WarBand, slot: int, bd: Dictionary, m: Dictionary, how: String) -> void:
	var mid := String(m["id"])
	fall_log.append({"slot": slot, "member": mid, "how": how, "name": String(m["name"])})
	member_person(slot, m)
	_bark(slot, mid, WarBandData.pick(WarBandData.barks("fallen"), b.world_seed, slot * 1000 + int(m["num"]), fall_log.size(), 0))
	if slot == local_slot():
		_toast(WarBandData.caption("fallen") % String(m["name"]))
	bd["corpse_t"] = CORPSE_S
	var estate := Callable()
	if String(m["source"]) == "companion":
		# B2 companions: a companion who falls in the field is gone (CompanionParty's defeat: dead under the
		# player.companion_death knob, else downed and recovering); the valley's companion life voices it.
		var s := _session()
		var pr: Variant = s.get(&"progression") if s != null else null
		if pr != null and (pr as Object).get(&"companion_party") != null:
			var cpp := (pr as Object).get(&"companion_party") as CompanionParty
			var ch: Variant = s.get(&"chronicle")
			var tk := maxi(0, int((ch as Object).call(&"get_tick"))) if ch != null else 0
			var fell := cpp.resolve_companion_defeat(slot, String(m["companion_id"]), tk, true)
			if not bool(fell.get("ok", false)):
				cpp.dismiss_companion(slot, String(m["companion_id"]), "fell_in_battle")
			elif bool(fell.get("died", false)) and estate_fn.is_valid():
				estate = estate_fn.bind(s, slot, String(m["companion_id"]), tk)      # cloud X: the house they leave behind
	b.member_died(slot, mid)
	if estate.is_valid():
		estate.call()                     # after the death stands written, not before it


## The body goes on the next tick (dead ones after CORPSE_S). A departure the player did not order at the card is
## written in the slot's journal, so a member who deserted, fell or whose contract ran out at night is read later.
const LEFT_WORDS := {"deserted": "deserted the band: wages unpaid", "fell": "fell in the fight",
	"served": "went back to the company: the contract is served", "walked": "walked off: the company went unpaid",
	"company_broke": "went home: the company broke"}


func _on_member_left(slot: int, m: Dictionary, why: String) -> void:
	var _qt := ValleyLife.QB()
	_on_member_left_q36(slot, m, why)
	ValleyLife.QE("valley_war_band._on_member_left", _qt)


func _on_member_left_q36(slot: int, m: Dictionary, why: String) -> void:
	if why == "dismissed" or why == "contract_broken":     # the player's own act at the card or the camp
		return
	var s := _session()
	var sf: Variant = s.get(&"surfaces") if s != null else null
	if sf == null or not (sf as Object).call(&"has_player", slot):
		return
	var nm := String(m.get("name", "A retainer"))
	(sf as Object).call(&"submit", slot, &"add_journal", {"kind": &"warband", "title": "%s left your war band" % nm,
		"body": "%s %s." % [nm, String(LEFT_WORDS.get(why, "left the band (%s)" % why.replace("_", " ")))]})
	(sf as Object).call(&"flush")


func _on_rout(slot: int) -> void:
	var _qt := ValleyLife.QB()
	_on_rout_q36(slot)
	ValleyLife.QE("valley_war_band._on_rout", _qt)


func _on_rout_q36(slot: int) -> void:
	var b := band()
	if slot == local_slot():
		_caption(&"warband_rout", WarBandData.caption("rout"), "", false)
	var n := 0
	for m: Dictionary in b.living(slot):
		if n >= 2:
			break
		_bark(slot, String(m["id"]), WarBandData.pick(WarBandData.barks("rout"), b.world_seed, slot * 1000 + int(m["num"]), int(sim_time * 10.0), 0))
		n += 1


func _on_rally(slot: int) -> void:
	var _qt := ValleyLife.QB()
	_on_rally_q36(slot)
	ValleyLife.QE("valley_war_band._on_rally", _qt)


func _on_rally_q36(slot: int) -> void:
	var b := band()
	if slot == local_slot():
		_caption(&"warband_rally", WarBandData.caption("rally"), "", false)
	for m: Dictionary in b.living(slot):
		_bark(slot, String(m["id"]), WarBandData.pick(WarBandData.barks("rally"), b.world_seed, slot * 1000 + int(m["num"]), int(sim_time * 10.0), 0))
		break


# ------------------------------------------------------------------ bodies

func _spawn_body(slot: int, m: Dictionary, at: Vector3, yaw: float) -> void:
	var _qt := ValleyLife.QB()
	_spawn_body_q36(slot, m, at, yaw)
	ValleyLife.QE("valley_war_band._spawn_body", _qt)


func _spawn_body_q36(slot: int, m: Dictionary, at: Vector3, yaw: float) -> void:
	var key := "%d:%s" % [slot, String(m["id"])]
	if bodies.has(key):
		return
	if _style == null:
		_style = ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	var seed_i := int(m.get("look_seed", 0))
	var pr: Variant = _session().get(&"progression") if _session() != null else null
	var own := ValleyFriends.look_in((pr as Object).get(&"companion_party") as CompanionParty if pr != null else null, String(m["id"]))
	var look: NpcLook = NpcAssembler.look_for(own if not own.is_empty() else ({
		"person_seed": seed_i, "lineage_seed": seed_i / 3, "culture": &"hearthfolk", "role": StringName(String(m.get("role", "guard"))),
		"gear_kit": StringName(String(m.get("gear_kit", "watch"))), "wealth": &"common",
		"sex": &"f" if (seed_i & 3) == 1 else &"m", "age_band": &"adult",
	} if ValleyCompanionLife.look_of(String(m["id"])).is_empty() else {"person_seed": seed_i, "lineage_seed": seed_i / 3,
		"culture": &"hearthfolk", "wealth": &"common", "age_band": &"adult"}.merged(ValleyCompanionLife.look_of(String(m["id"])), true)), {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "low"})
	var actor := EncounterActor.new()
	actor.name = "WarBand_%d_%s" % [slot, String(m["id"])]
	actor.set_meta(&"sex", String(ValleyCompanionLife.look_of(String(m["id"])).get("sex", "f" if (seed_i & 3) == 1 else "m")))   # his voice (cloud AU)
	actor.encounter_id = String(m["id"])
	add_child(actor)
	actor.setup_fighter(NpcAssembler.build_rig_desc(look), _style, String(m["archetype"]), String(m["tier"]), String(m["shield"]),
		AiData.key_id("warband:%d:%s" % [slot, String(m["id"])]))
	actor.collision_layer = 0                        # placed like the encounter's fighters; never in the hero's way
	actor.set_meta(&"warband_member", String(m["id"]))
	actor.set_meta(&"warband_slot", slot)
	actor.deeds = deeds
	var p := at
	p.y = _ground(p.x, p.z, at.y)
	actor.place(p, yaw)
	actor.at_peace(true, true)                       # he joins as he waited; the next step says whether there is a foe
	actor.vitals.max_hp = float(m["max_hp"])
	actor.vitals.hp = maxf(1.0, float(m["hp"]))
	if bool(m.get("down", false)):
		m["down"] = false
	bodies[key] = {"key": key, "slot": slot, "id": String(m["id"]), "actor": actor, "pos": p, "yaw": yaw, "state": "form",
		"target_id": "", "cooldown": 0.6, "swing_done": true, "swings": 0, "acc": 0.0, "corpse_t": -1.0,
		"row_slot": WarBand.row_slot(slot, int(m["num"]))}


func _tick_corpse(bd: Dictionary, dt: float) -> void:
	var _qt := ValleyLife.QB()
	_tick_corpse_q36(bd, dt)
	ValleyLife.QE("valley_war_band._tick_corpse", _qt)


func _tick_corpse_q36(bd: Dictionary, dt: float) -> void:
	bd["corpse_t"] = float(bd["corpse_t"]) - dt
	var a := bd.get("actor") as EncounterActor
	if a != null and is_instance_valid(a):
		a.targets = []
		a.move_speed_now = 0.0
		if float(bd["corpse_t"]) > CORPSE_S - 3.0:
			a.encounter_tick(dt)
	if float(bd["corpse_t"]) <= 0.0:
		_free_body(String(bd["key"]))


## A journey was loaded over this one: its people stand up anew from the loaded band. The bodies of the journey left behind
## carried their wounds and deaths over (a companion killed just before F9 lay there dead, and so died again in the
## journey that still had him).
func forget_bodies() -> void:
	var _qt := ValleyLife.QB()
	forget_bodies_q36()
	ValleyLife.QE("valley_war_band.forget_bodies", _qt)


func forget_bodies_q36() -> void:
	for k: String in bodies.keys():
		_free_body(k)


func _free_body(key: String) -> void:
	var _qt := ValleyLife.QB()
	_free_body_q36(key)
	ValleyLife.QE("valley_war_band._free_body", _qt)


func _free_body_q36(key: String) -> void:
	var bd: Dictionary = bodies.get(key, {})
	bodies.erase(key)
	var a: Variant = bd.get("actor")
	if a != null and is_instance_valid(a):
		(a as Node).queue_free()


func body_of(slot: int, member_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = body_of_q36(slot, member_id)
	ValleyLife.QE("valley_war_band.body_of", _qt)
	return _qr


func body_of_q36(slot: int, member_id: String) -> Dictionary:
	return bodies.get("%d:%s" % [slot, member_id], {})


## B2 companions: the member's body stands at `at` now (a companion recruited where they stood comes from there, not
## from the yard). True when a body exists afterwards.
func spawn_member_at(slot: int, member_id: String, at: Vector3, yaw: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = spawn_member_at_q36(slot, member_id, at, yaw)
	ValleyLife.QE("valley_war_band.spawn_member_at", _qt)
	return _qr


func spawn_member_at_q36(slot: int, member_id: String, at: Vector3, yaw: float) -> bool:
	var b := band()
	var m := b.member(slot, member_id) if b != null else {}
	if m.is_empty():
		return false
	var key := "%d:%s" % [slot, member_id]
	if bodies.has(key):
		var bd: Dictionary = bodies[key]
		var a := bd.get("actor") as EncounterActor
		if a != null and is_instance_valid(a):
			var p := Vector3(at.x, _ground(at.x, at.z, at.y), at.z)
			a.place(p, yaw)
			bd["pos"] = p
			bd["yaw"] = yaw
		return true
	_spawn_body(slot, m, at, yaw)
	return bodies.has(key)


## B2 companions: the member's body is built again where it stands, from the member's (changed) kit: a weapon handed
## over shows in the hand and swings as its family does.
func refit_body(slot: int, member_id: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = refit_body_q36(slot, member_id)
	ValleyLife.QE("valley_war_band.refit_body", _qt)
	return _qr


func refit_body_q36(slot: int, member_id: String) -> bool:
	var bd := body_of(slot, member_id)
	var at: Vector3 = bd.get("pos", Vector3.INF)
	var yaw := float(bd.get("yaw", 0.0))
	if bd.is_empty() or not at.is_finite():
		return false
	_free_body(String(bd["key"]))
	return spawn_member_at(slot, member_id, at, yaw)


## B2 companions: hands the member's body over to the caller (a companion walking out of the band walks away rather
## than vanishing). The body stays a child of this node; the caller moves it and frees it.
func detach_body(slot: int, member_id: String) -> EncounterActor:
	var _qt := ValleyLife.QB()
	var _qr: EncounterActor = detach_body_q36(slot, member_id)
	ValleyLife.QE("valley_war_band.detach_body", _qt)
	return _qr


func detach_body_q36(slot: int, member_id: String) -> EncounterActor:
	var key := "%d:%s" % [slot, member_id]
	var bd: Dictionary = bodies.get(key, {})
	bodies.erase(key)
	var a := bd.get("actor") as EncounterActor
	return a if a != null and is_instance_valid(a) else null


## ValleyCombatEncounters.ally_rows_fn: every member who is on the field as a target row (spec 5.2's rows), with
## his own row slot so the enemies' attack tokens and grudges are his.
func encounter_rows() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = encounter_rows_q36()
	ValleyLife.QE("valley_war_band.encounter_rows", _qt)
	return _qr


func encounter_rows_q36() -> Array:
	var out: Array = []
	if host != null and bool(host.get(&"_in_dungeon")):
		return out
	for k: String in bodies:
		var bd: Dictionary = bodies[k]
		var a := bd.get("actor") as EncounterActor
		if a == null or not is_instance_valid(a) or a.dead or float(bd.get("corpse_t", -1.0)) > 0.0:
			continue
		out.append({"slot": int(bd["row_slot"]), "actor": a, "pos": a.global_position, "sprinting": false,
			"gait": "run" if a.move_speed_now > 3.6 else ("walk" if a.move_speed_now > 0.1 else ""),
			"untouchable": false, "down": a.is_down(), "proxy": false, "ally": true, "band_slot": int(bd["slot"])})
	return out


func _ground(x: float, z: float, fallback: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _ground_q36(x, z, fallback)
	ValleyLife.QE("valley_war_band._ground", _qt)
	return _qr


func _ground_q36(x: float, z: float, fallback: float) -> float:
	var w: Variant = host.get(&"world") if host != null else null
	if w != null and is_instance_valid(w) and (w as Object).has_method(&"ground_y_at"):
		return float((w as Object).call(&"stand_y_at" if (w as Object).has_method(&"stand_y_at") else &"ground_y_at", x, z))   # (ice bears them too: cloud SK magic)
	return fallback


static func _flat(a: Vector3, b: Vector3) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _flat_q36(a, b)
	ValleyLife.QE("valley_war_band._flat", _qt)
	return _qr


static func _flat_q36(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# ------------------------------------------------------------------ words: caption, barks, toasts

func _caption(cue: StringName, text: String, speaker: String, dialogue: bool) -> void:
	var _qt := ValleyLife.QB()
	_caption_q36(cue, text, speaker, dialogue)
	ValleyLife.QE("valley_war_band._caption", _qt)


func _caption_q36(cue: StringName, text: String, speaker: String, dialogue: bool) -> void:
	if text == "":
		return
	caption_log.append(text)
	var cs: Variant = host.get(&"caption_strip") if host != null else null
	if cs != null and is_instance_valid(cs) and (cs as Object).has_method(&"push_caption"):
		(cs as Object).call(&"push_caption", cue, text, SoundBank.BUS_VOICE, speaker, dialogue)


func _bark(slot: int, member_id: String, line: String) -> void:
	var _qt := ValleyLife.QB()
	_bark_q36(slot, member_id, line)
	ValleyLife.QE("valley_war_band._bark", _qt)


func _bark_q36(slot: int, member_id: String, line: String) -> void:
	if line == "":
		return
	bark_log.append({"slot": slot, "member": member_id, "line": line})
	var bd := body_of(slot, member_id)
	var a := bd.get("actor") as EncounterActor
	if a == null or not is_instance_valid(a) or not is_inside_tree() or slot != local_slot():
		return
	BarkLabel.spawn(self, a.global_position + Vector3(0.0, a.figure_height, 0.0), line, 2.6, 30, a.actor_id)
	WorldSound.utter(self, {"key": member_id, "sex": String(a.get_meta(&"sex", "")), "node": weakref(a)}, line, a.global_position + Vector3.UP * 1.55, true)   # cloud AU


func _toast(line: String) -> void:
	var _qt := ValleyLife.QB()
	_toast_q36(line)
	ValleyLife.QE("valley_war_band._toast", _qt)


func _toast_q36(line: String) -> void:
	if line == "":
		return
	caption_log.append(line)
	var h: Variant = host.get(&"hud") if host != null else null
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", line)


# ------------------------------------------------------------------ the numbers (P3): the band panel

func hud_text(slot: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = hud_text_q36(slot)
	ValleyLife.QE("valley_war_band.hud_text", _qt)
	return _qr


func hud_text_q36(slot: int) -> String:
	var b := band()
	if b == null or b.living(slot).is_empty():
		return ""
	var s := b.summary(slot)
	var lines: Array = ["War band %d/%d  %s  Morale %s %d" % [int(s["members"]), int(s["cap"]), String(s["hud_order"]),
		String(s["morale_state"]).capitalize(), int(s["morale"])]]
	if int(s.get("wages_day", 0)) > 0 or int(s.get("owed", 0)) > 0:
		lines[0] = String(lines[0]) + "  Wages %d a day%s" % [int(s["wages_day"]), ("  OWED %d" % int(s["owed"])) if int(s["owed"]) > 0 else ""]
	var ct := SellswordContract.contract(b, slot)
	if not ct.is_empty():
		lines.append("  Contract: %s until day %d" % [String(SellswordContract.company(String(ct.company)).get("name", "")), int(ct.end_day)])
	for e: Dictionary in s["list"]:
		var tag := "down" if bool(e["down"]) else "%d/%d" % [ceili(float(e["hp"])), roundi(float(e["max_hp"]))]
		if bool(s["routed"]) and not bool(e["down"]):
			tag += " fleeing"
		lines.append("  %s %s" % [String(e["name"]), tag])
	return "\n".join(PackedStringArray(lines))


func _update_hud(_b: WarBand) -> void:
	var _qt := ValleyLife.QB()
	_update_hud_q36(_b)
	ValleyLife.QE("valley_war_band._update_hud", _qt)


func _update_hud_q36(_b: WarBand) -> void:
	var txt := hud_text(local_slot())
	last_hud_text = txt
	# Lane N review: the numbers line is a debug line (debug_numbers); the player's panel is ValleyBandView's words.
	if not hud_visible or not debug_numbers or DisplayServer.get_name() == "headless":
		if _hud_label != null:
			_hud_label.visible = false
		return
	if _hud_layer == null:
		_hud_layer = CanvasLayer.new()
		_hud_layer.name = "WarBandPanel"
		_hud_layer.layer = 5
		add_child(_hud_layer)
		_hud_label = Label.new()
		_hud_label.name = "WarBandLines"
		_hud_label.position = Vector2(18.0, 190.0)
		_hud_label.add_theme_font_override(&"font", UiSkin.load_font(UiSkin.FONT_BODY_SEMIBOLD))     # the HUD's own hand
		_hud_label.add_theme_font_size_override(&"font_size", 19)
		_hud_label.add_theme_constant_override(&"line_spacing", -2)
		_hud_label.add_theme_color_override(&"font_color", Color(0.96, 0.92, 0.82))
		_hud_label.add_theme_color_override(&"font_outline_color", Color(0.05, 0.04, 0.03, 0.9))
		_hud_label.add_theme_constant_override(&"outline_size", 6)
		_hud_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hud_layer.add_child(_hud_label)
	_hud_label.text = txt
	_hud_label.visible = txt != ""


# ------------------------------------------------------------------ the muster at the training yard

var _yard_at := Vector3.INF        # the yard of the ground it was read from (asked for every frame by the prompts)
var _yard_ground := 0


func _yard_pos() -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _yard_pos_q36()
	ValleyLife.QE("valley_war_band._yard_pos", _qt)
	return _qr


func _yard_pos_q36() -> Vector3:
	var w: Variant = host.get(&"world") if host != null else null
	if w != null and is_instance_valid(w) and (w as Object).has_method(&"get_combat_anchors"):
		var ls: Variant = (w as Object).get(&"landscape")
		var id := (ls as Object).get_instance_id() if ls is Object else 0
		if id != 0 and id == _yard_ground:
			return _yard_at
		var anc: Dictionary = (w as Object).call(&"get_combat_anchors")
		var ty: Dictionary = anc.get("village_training_yard", {})
		if ty.get("center") is Vector3:
			_yard_at = (ty["center"] as Vector3) + MUSTER_OFFSET
			_yard_ground = id
			return _yard_at
	return YARD_FALLBACK + MUSTER_OFFSET


func near_muster(slot: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = near_muster_q36(slot)
	ValleyLife.QE("valley_war_band.near_muster", _qt)
	return _qr


func near_muster_q36(slot: int) -> bool:
	var lead := leader(slot)
	if lead == null or _flat(lead.global_position, _yard_pos()) > float(WarBandData.muster().get("reach_m", 2.2)):
		return false
	if ValleyKeyGate.yields(host, _flat(lead.global_position, _yard_pos()), "soldiers"):   # cloud Z: one press, one owner
		return false
	var enc := _enc()
	var fwd := Vector3(sin(lead.rotation.y), 0.0, cos(lead.rotation.y))
	return enc == null or enc.get_nearest_interactable(lead.global_position, fwd).is_empty()


func _sync_prompt() -> void:
	var _qt := ValleyLife.QB()
	_sync_prompt_q36()
	ValleyLife.QE("valley_war_band._sync_prompt", _qt)


func _sync_prompt_q36() -> void:
	var slot := local_slot()
	var txt := ("[@interact] %s" % String(WarBandData.muster().get("prompt", "Hire swords"))) if near_muster(slot) and not _card_open() else ""
	_prompt_owned = ValleyKeyGate.put_words(host, txt, last_prompt, _prompt_owned)
	last_prompt = txt


func _card_open() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _card_open_q36()
	ValleyLife.QE("valley_war_band._card_open", _qt)
	return _qr


func _card_open_q36() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


func muster_choices(slot: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = muster_choices_q36(slot)
	ValleyLife.QE("valley_war_band.muster_choices", _qt)
	return _qr


func muster_choices_q36(slot: int) -> Array:
	var b := band()
	var out: Array = []
	if b == null:
		return out
	var mu := WarBandData.muster()
	var coin := _purse_coin(slot)
	var full := b.living(slot).size() >= b.cap_for(slot)
	var rail := b.offers(slot)
	for k_v: Variant in WarBandData.retainer_kinds():
		var k: Dictionary = k_v
		var cost := b.hire_cost(slot, k)   # cloud SK: the slot's leadership perk
		out.append({"id": "hire:" + String(k["id"]), "text": String(mu.get("hire_text", "Hire %s, %s (%d copper)")) % [
			String(rail[String(k["id"])]), String(k.get("title", "")), cost],
			"hint": (WarBandData.caption("full") % b.cap_for(slot)) if full else ("Your purse holds %d copper." % coin),
			"enabled": not full and coin >= cost})
	var waiting := 0
	for c: Dictionary in _companions(slot):
		if b.member(slot, String(c.get("companion_id", ""))).is_empty():
			waiting += 1
	if waiting > 0:
		out.append({"id": "muster", "text": String(mu.get("companions_text", "Call your companions")), "hint": "%d waiting" % waiting, "enabled": not full})
	var live: Array = []
	for m: Dictionary in b.living(slot):
		if String(m.get("source", "")) != SellswordContract.SOURCE:     # a company leaves whole, at its camp
			live.append(m)
	if not live.is_empty():
		var last: Dictionary = live[live.size() - 1]
		out.append({"id": "dismiss:" + String(last["id"]), "text": String(mu.get("dismiss_text", "Send %s home")) % String(last["name"]), "hint": "", "enabled": true})
	var due := b.owed(slot)
	var per := b.wages_per_day(slot)
	if due > 0:
		out.append({"id": "pay", "text": String(mu.get("pay_text", "Pay the wages you owe (%d copper)")) % due,
			"hint": String(mu.get("pay_hint", "%d a day; desert after %d days")) % [per, int(WarBand.wages_doc().get("desert_after_days", 3))],
			"enabled": coin > 0})
	elif per > 0:      # nothing owed: the band's wages can be paid ahead from the purse, up to a week
		var ahead_days := b.paid_ahead(slot) / per
		var days := maxi(0, b.max_ahead_days() - ahead_days)
		out.append({"id": "pay_ahead", "text": String(mu.get("pay_ahead_text", "Pay the band's wages ahead (%d copper for %d days)")) % [per * maxi(1, days), maxi(1, days)],
			"hint": String(mu.get("pay_ahead_hint", "%d a day; paid ahead for %d of %d days")) % [per, ahead_days, b.max_ahead_days()],
			"enabled": days > 0 and coin >= per * days})
	var mh := march_choice(slot)
	if not mh.is_empty():
		out.append(mh)
	out.append({"id": "leave", "text": String(mu.get("leave_text", "Leave")), "hint": "", "enabled": true})
	return out


## Lane M instanced battle: "March with the levy" while the valley realm's host is in the field (ValleyBattle.march_with;
## when it meets an enemy host the battle is instanced around the player). {} when the realm has no host out.
func march_choice(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = march_choice_q36(slot)
	ValleyLife.QE("valley_war_band.march_choice", _qt)
	return _qr


func march_choice_q36(slot: int) -> Dictionary:
	var s := _session()
	if s == null or s.get(&"chronicle") == null or host == null:
		return {}
	var vb := ValleyBattle.of(host)
	var rb := vb.realm_battle()
	var sid := rb.slot_settlement(slot)
	var owner := 0
	for st_v: Variant in s.chronicle.call(&"get_settlements"):
		if int((st_v as Dictionary)["id"]) == sid:
			owner = int((st_v as Dictionary).get("owner", 0))
	var realm: Dictionary = {}
	for r_v: Variant in s.chronicle.call(&"get_realms"):
		if int((r_v as Dictionary)["id"]) == owner:
			realm = r_v
	var aid := int(realm.get("army", 0))
	var host_row: Dictionary = rb.armies().get(aid, {})
	if host_row.is_empty():
		return {}
	if int(vb.marching.get(slot, 0)) == aid:
		return {"id": "march:0", "text": "Stay in the valley (you march with the host of %s)" % String(realm.get("name", "the realm")),
			"hint": "", "enabled": true}
	return {"id": "march:%d" % aid, "text": "March with the levy of %s (%s under %s)" % [String(realm.get("name", "the realm")),
		RealmWatch._num(int(host_row.get("troops", 0))), RealmWatch._leader_name(host_row)],
		"hint": "When the host meets the enemy, you and your band stand in its line.", "enabled": true}


func open_muster_card(slot: int, notice: Dictionary = {}) -> void:
	var _qt := ValleyLife.QB()
	open_muster_card_q36(slot, notice)
	ValleyLife.QE("valley_war_band.open_muster_card", _qt)


func open_muster_card_q36(slot: int, notice: Dictionary = {}) -> void:
	_card_slot = slot
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "MusterCard"
		add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	_card.bind(host.get(&"hud_orchestrator"), slot)
	var b := band()
	var mu := WarBandData.muster()
	_card.present({"title": String(mu.get("title", "Muster")), "subtitle": String(mu.get("subtitle", "")), "body": String(mu.get("body", "")),
		"facts": [{"k": "Band", "v": "%d of %d" % [b.living(slot).size(), b.cap_for(slot)]}, {"k": "Purse", "v": "%d copper" % _purse_coin(slot)},
			{"k": "Wages", "v": "%d copper a day, paid at dawn%s" % [b.wages_per_day(slot), (" (%d copper paid ahead)" % b.paid_ahead(slot)) if b.paid_ahead(slot) > 0 else ""]},
			{"k": "Owed", "v": "%d copper" % b.owed(slot)}],
		"notice": notice, "choices": muster_choices(slot), "show_hints": true, "realm_material": "forge_iron"})
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func choose(slot: int, choice_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = choose_q36(slot, choice_id)
	ValleyLife.QE("valley_war_band.choose", _qt)
	return _qr


func choose_q36(slot: int, choice_id: String) -> Dictionary:
	if choice_id.begins_with("hire:"):
		return hire(slot, choice_id.substr(5))
	if choice_id == "muster":
		return muster_companions(slot)
	if choice_id == "pay":
		return pay_wages(slot)
	if choice_id == "pay_ahead":
		var bb := band()
		var per := bb.wages_per_day(slot) if bb != null else 0
		return pay_wages(slot, bb.max_ahead_days() - bb.paid_ahead(slot) / per if per > 0 else 0)
	if choice_id.begins_with("dismiss:"):
		var r := dismiss(slot, choice_id.substr(8))
		return r
	if choice_id.begins_with("march:") and host != null:
		var aid := int(choice_id.substr(6))
		ValleyBattle.of(host).march_with(slot, aid)
		var mb := band()
		if mb != null:
			mb.ensure_slot(slot)["march_army"] = aid        # kept with the band (saved); ValleyMusterField restores it
		return {"ok": true, "line": "You fall in with the host." if aid != 0 else "You stay in the valley."}
	return {"ok": false}


func _on_card_choice(choice_id: String) -> void:
	var _qt := ValleyLife.QB()
	_on_card_choice_q36(choice_id)
	ValleyLife.QE("valley_war_band._on_card_choice", _qt)


func _on_card_choice_q36(choice_id: String) -> void:
	if choice_id == "leave" or choice_id == "":
		_card.dismiss()
		return
	var r := choose(_card_slot, choice_id)
	var line := String(r.get("line", ""))
	if line == "" and String(r.get("error", "")) == "short":
		line = WarBandData.caption("short") % ["a retainer", int(r.get("cost", 0)), int(r.get("purse", 0))]
	open_muster_card(_card_slot, {"title": String(WarBandData.muster().get("title", "")), "text": line})


func _on_card_dismissed() -> void:
	var _qt := ValleyLife.QB()
	_on_card_dismissed_q36()
	ValleyLife.QE("valley_war_band._on_card_dismissed", _qt)


func _on_card_dismissed_q36() -> void:
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


# ------------------------------------------------------------------ cloud SK: the leader's finesse

func _sk_book() -> SkillBook:
	var _qt := ValleyLife.QB()
	var _qr: SkillBook = _sk_book_q36()
	ValleyLife.QE("valley_war_band._sk_book", _qt)
	return _qr


func _sk_book_q36() -> SkillBook:
	var s := _session()
	return SkillBook.of(s) if s != null else null


## How much sooner a member strikes again at a foe whose target is the leader (`target_slot` == `slot`):
## short.band_flank_rate at scope band; 1 otherwise, or with no book.
static func flank_rate(b: SkillBook, slot: int, target_slot: int) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = flank_rate_q36(b, slot, target_slot)
	ValleyLife.QE("valley_war_band.flank_rate", _qt)
	return _qr


static func flank_rate_q36(b: SkillBook, slot: int, target_slot: int) -> float:
	if b == null or target_slot != slot:
		return 1.0
	return maxf(1.0, b.fx(slot, "short.band_flank_rate", "band"))


## The band's follow pace while the leader rides: riding.band_pace_mult at scope band; 1 on foot, or with no book.
static func band_pace(b: SkillBook, slot: int, leader_riding: bool) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = band_pace_q36(b, slot, leader_riding)
	ValleyLife.QE("valley_war_band.band_pace", _qt)
	return _qr


static func band_pace_q36(b: SkillBook, slot: int, leader_riding: bool) -> float:
	if b == null or not leader_riding:
		return 1.0
	return maxf(1.0, b.fx(slot, "riding.band_pace_mult", "band"))
