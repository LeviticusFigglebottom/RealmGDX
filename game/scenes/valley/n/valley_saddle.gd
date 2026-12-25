class_name ValleySaddle
extends Node
## Lane N water (docs/cloud/n/reach/water.md): the horse's gear and fighting from the saddle in the Living Valley.
##   - Gear (data/ai/mount_gear.json, MountGear): saddles, bridles and barding, bought at Harrow's Stable (the stable's
##     card gains "Tack and gear" once the player owns a horse; ValleyMounts.card_choices). Bought gear is fitted at
##     once and can be swapped back to the stock piece; the fitted set changes her speed, stamina drain and turn
##     (HorseBody.gear_*) and the rider's seat. Saves with the journey (ValleyWaterSave `gear`).
##   - Fighting from the saddle needs a saddle you can fight from (the war saddle). Without one the old rule stands
##     (ValleyMounts refuses the attack and says so), so a rider in Bramble's own riding saddle plays as before.
##     With one he has a SaddleFight: he cuts to either side with the weapon in hand (its own blow times MountedCombatSim's
##     speed and height multipliers, landed when the steel meets the man), each strike costing the horse stamina; guards with
##     a shield; shoots and throws. A polearm after a run-up at the gallop comes down as a lance (MountedCombatSim.couch_lance
##     and resolve_couched_lance: what the charge is worth, a shattered lance); a blown horse will not charge. A blow on the rider may throw him (MountGear.fall_check: force against seat, no draw): he
##     lands beside her and loses a little health (never below 1). Dodge and shove stay refused in the saddle.
## One node under LivingValley (`find()` / `of()`), built from ValleyEconomyBinding.after_world_ready after the mounts.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
signal gear_bought(slot: int, item_id: String)
signal struck(slot: int, result: Dictionary)
signal thrown(slot: int, result: Dictionary)

const NODE_NAME := "ValleySaddle"
const MOUNT_ID := 41001

var host: Node = null
var owned: Dictionary = {}           # slot -> Array[String] of bought item ids
var fitted: Dictionary = {}          # slot -> {gear slot: item id}
var run_up: Dictionary = {}          # slot -> metres held at lance speed without a break
var last_strike: Dictionary = {}
var last_fall: Dictionary = {}
var strikes := 0
var charges := 0
var falls := 0
var last_toast := ""
var _mc: MountedCombatSim = null
var _hit_cb: Dictionary = {}         # actor instance id -> bound handler
var _seen_load := 0
var _card: InteractionCardPresenter = null
var _card_slot := 0


static func find(p_host: Node) -> ValleySaddle:
	var _qt := ValleyLife.QB()
	var _qr: ValleySaddle = find_q62(p_host)
	ValleyLife.QE("valley_saddle.find", _qt)
	return _qr


static func find_q62(p_host: Node) -> ValleySaddle:
	if p_host == null:
		return null
	var n := p_host.get_node_or_null(NODE_NAME)
	return n as ValleySaddle if n is ValleySaddle else null


static func of(p_host: Node) -> ValleySaddle:
	var _qt := ValleyLife.QB()
	var _qr: ValleySaddle = of_q62(p_host)
	ValleyLife.QE("valley_saddle.of", _qt)
	return _qr


static func of_q62(p_host: Node) -> ValleySaddle:
	var have := find(p_host)
	if have != null:
		return have
	var n := ValleySaddle.new()
	n.name = NODE_NAME
	n.host = p_host
	p_host.add_child(n)
	return n


func _slot() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_q62()
	ValleyLife.QE("valley_saddle._slot", _qt)
	return _qr


func _slot_q62() -> int:
	return int(host.get("local_slot")) if host != null else 0


func _session() -> ValleySession:
	var _qt := ValleyLife.QB()
	var _qr: ValleySession = _session_q62()
	ValleyLife.QE("valley_saddle._session", _qt)
	return _qr


func _session_q62() -> ValleySession:
	var s: Variant = host.get("session") if host != null else null
	return s as ValleySession if s is ValleySession else null


func _actor(slot: int) -> RigActor:
	var _qt := ValleyLife.QB()
	var _qr: RigActor = _actor_q62(slot)
	ValleyLife.QE("valley_saddle._actor", _qt)
	return _qr


func _actor_q62(slot: int) -> RigActor:
	if host == null or slot != _slot():
		return null
	var a: Variant = host.get("player_actor")
	return a as RigActor if (a is RigActor and is_instance_valid(a)) else null


func _mounts() -> ValleyMounts:
	var _qt := ValleyLife.QB()
	var _qr: ValleyMounts = _mounts_q62()
	ValleyLife.QE("valley_saddle._mounts", _qt)
	return _qr


func _mounts_q62() -> ValleyMounts:
	var n := host.get_node_or_null(ValleyMounts.NODE_NAME) if host != null else null
	return n as ValleyMounts if n is ValleyMounts else null


func _horse(slot: int) -> HorseBody:
	var _qt := ValleyLife.QB()
	var _qr: HorseBody = _horse_q62(slot)
	ValleyLife.QE("valley_saddle._horse", _qt)
	return _qr


func _horse_q62(slot: int) -> HorseBody:
	var vm := _mounts()
	if vm == null or vm.terrain == null:
		return null
	return vm.body(slot, String(vm.riding.get(slot, vm.active_horse(slot))))


func build() -> void:
	var _qt := ValleyLife.QB()
	build_q62()
	ValleyLife.QE("valley_saddle.build", _qt)


func build_q62() -> void:
	var sess := _session()
	var ad := ValleyWaterSave.adapter_of(sess) if sess != null else null
	if ad != null:
		ad.capture_gear = Callable(self, &"capture_slot")
		if ad.load_seq != _seen_load:
			_seen_load = ad.load_seq
			var r: Variant = ad.take_restored(_slot(), "gear")
			apply_restored(_slot(), r as Dictionary if r is Dictionary else {})
	_apply_gear(_slot())


func _exit_tree() -> void:
	var _qt := ValleyLife.QB()
	_exit_tree_q62()
	ValleyLife.QE("valley_saddle._exit_tree", _qt)


func _exit_tree_q62() -> void:
	var sess := _session()
	var ad := ValleyWaterSave.adapter_of(sess) if sess != null else null
	if ad != null:
		ad.capture_gear = Callable()
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	for k: Variant in _hit_cb.keys():
		var o := instance_from_id(int(k))
		if o is RigActor and (o as RigActor).hit_taken.is_connected(_hit_cb[k]):
			(o as RigActor).hit_taken.disconnect(_hit_cb[k])
	_hit_cb.clear()


# ------------------------------------------------------------------ gear

func fitted_set(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = fitted_set_q62(slot)
	ValleyLife.QE("valley_saddle.fitted_set", _qt)
	return _qr


func fitted_set_q62(slot: int) -> Dictionary:
	return MountGear.full_set(fitted.get(slot, {}) as Dictionary)


func owns_item(slot: int, item_id: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = owns_item_q62(slot, item_id)
	ValleyLife.QE("valley_saddle.owns_item", _qt)
	return _qr


func owns_item_q62(slot: int, item_id: String) -> bool:
	return item_id == MountGear.stock(String(MountGear.item(item_id).get("slot", ""))) or ((owned.get(slot, []) as Array).has(item_id))


func can_fight(slot: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = can_fight_q62(slot)
	ValleyLife.QE("valley_saddle.can_fight", _qt)
	return _qr


func can_fight_q62(slot: int) -> bool:
	# cloud SK: riding.saddle_fight lets a trained rider fight from any saddle
	return bool(MountGear.stats(fitted.get(slot, {}) as Dictionary)["saddle_combat"]) or bool(rider_tree(_book(), slot)["fight"])


func _apply_gear(slot: int) -> void:
	var _qt := ValleyLife.QB()
	_apply_gear_q62(slot)
	ValleyLife.QE("valley_saddle._apply_gear", _qt)


func _apply_gear_q62(slot: int) -> void:
	var vm := _mounts()
	if vm == null or vm.terrain == null:
		return
	for hid: String in vm.known_horses(slot):
		MountGear.apply_to(vm.body(slot, hid), fitted.get(slot, {}) as Dictionary)


## Buys `item_id` (Maud must be up, a horse owned, the purse deep enough) and fits it: {ok, error, paid}.
func buy(slot: int, item_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = buy_q62(slot, item_id)
	ValleyLife.QE("valley_saddle.buy", _qt)
	return _qr


func buy_q62(slot: int, item_id: String) -> Dictionary:
	var it := MountGear.item(item_id)
	var vm := _mounts()
	var sess := _session()
	if it.is_empty():
		return {"ok": false, "error": "unknown_item"}
	if vm == null or not vm.owns_horse(slot):
		return {"ok": false, "error": "no_horse", "line": MountGear.prompt("no_horse")}
	if not vm.master_awake():
		return {"ok": false, "error": "closed", "line": MountData.line("asleep")}
	if owns_item(slot, item_id):
		return fit(slot, item_id)
	var price := int(it.get("price_cp", 0))
	if sess == null or sess.surfaces == null or not sess.surfaces.has_player(slot):
		return {"ok": false, "error": "no_purse"}
	if sess.purse != null:
		sess.purse.reconcile(slot)
	if sess.surfaces.coin_of(slot) < price:
		return {"ok": false, "error": "short", "line": MountGear.prompt("short")}
	sess.surfaces.credit_coin(slot, -price)
	if sess.purse != null:
		sess.purse.reconcile(slot)
	var deeds: Variant = sess.get(&"deeds")
	if deeds != null and (deeds as Object).has_method(&"reconcile_purse"):
		(deeds as Object).call(&"reconcile_purse", slot)
	if not owned.has(slot):
		owned[slot] = []
	(owned[slot] as Array).append(item_id)
	fit(slot, item_id)
	gear_bought.emit(slot, item_id)
	return {"ok": true, "error": "", "paid": price, "line": MountGear.prompt("bought").format({"item": String(it.get("name", item_id))})}


## Fits an owned (or stock) piece in its slot: {ok, error}.
func fit(slot: int, item_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = fit_q62(slot, item_id)
	ValleyLife.QE("valley_saddle.fit", _qt)
	return _qr


func fit_q62(slot: int, item_id: String) -> Dictionary:
	var it := MountGear.item(item_id)
	if it.is_empty():
		return {"ok": false, "error": "unknown_item"}
	if not owns_item(slot, item_id):
		return {"ok": false, "error": "not_owned"}
	if not fitted.has(slot):
		fitted[slot] = {}
	(fitted[slot] as Dictionary)[String(it["slot"])] = item_id
	_apply_gear(slot)
	return {"ok": true, "error": "", "line": MountGear.prompt("equipped").format({"item": String(it.get("name", item_id))})}


## The stable card's row (ValleyMounts.card_choices appends it once a horse is owned).
func stable_card_row(_slot_id: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = stable_card_row_q62(_slot_id)
	ValleyLife.QE("valley_saddle.stable_card_row", _qt)
	return _qr


func stable_card_row_q62(_slot_id: int) -> Dictionary:
	return {"id": "gear", "text": MountGear.prompt("card"), "hint": MountGear.prompt("card_hint"), "enabled": true}


## The gear card's offers: per item, "buy:<id>" (with its price) or "fit:<id>" (owned, not fitted), fitted ones shown
## disabled; then leave.
func card_choices(slot: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = card_choices_q62(slot)
	ValleyLife.QE("valley_saddle.card_choices", _qt)
	return _qr


func card_choices_q62(slot: int) -> Array:
	var out: Array = []
	var fs := fitted_set(slot)
	var sess := _session()
	var have := sess.surfaces.coin_of(slot) if (sess != null and sess.surfaces != null and sess.surfaces.has_player(slot)) else 0
	var vm := _mounts()
	var awake := vm != null and vm.master_awake()
	for gs_v: Variant in MountGear.slots():
		for id: String in MountGear.slot_items(String(gs_v)):
			var it := MountGear.item(id)
			var nm := String(it.get("name", id))
			if String(fs.get(String(gs_v), "")) == id:
				out.append({"id": "fit:" + id, "text": nm, "hint": ScreenWords.w("valley.saddle.fitted"), "enabled": false})
			elif owns_item(slot, id):
				out.append({"id": "fit:" + id, "text": ScreenWords.w("valley.saddle.fit", {"nm": nm}), "hint": String(it.get("doc", "")), "enabled": true})
			else:
				var price := int(it.get("price_cp", 0))
				out.append({"id": "buy:" + id, "text": ScreenWords.w("valley.saddle.buy", {"nm": nm, "money": VoiceWords.money(price)}),
					"hint": MountData.line("shut_hint") if not awake else String(it.get("doc", "")), "enabled": awake and have >= price})
	out.append({"id": "leave", "text": ScreenWords.w("valley.land.leave"), "hint": "", "enabled": true})
	return out


## The gear card's choice (the buttons call this).
func choose(slot: int, choice_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = choose_q62(slot, choice_id)
	ValleyLife.QE("valley_saddle.choose", _qt)
	return _qr


func choose_q62(slot: int, choice_id: String) -> Dictionary:
	if choice_id.begins_with("buy:"):
		return buy(slot, choice_id.substr(4))
	if choice_id.begins_with("fit:"):
		return fit(slot, choice_id.substr(4))
	return {"ok": false, "error": "unknown_choice"}


func open_card(slot: int) -> void:
	var _qt := ValleyLife.QB()
	open_card_q62(slot)
	ValleyLife.QE("valley_saddle.open_card", _qt)


func open_card_q62(slot: int) -> void:
	_card_slot = slot
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "GearCard"
		add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	_card.bind(host.get("hud_orchestrator"), slot)
	_present_card({})
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func card_open() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = card_open_q62()
	ValleyLife.QE("valley_saddle.card_open", _qt)
	return _qr


func card_open_q62() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


func _present_card(notice: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_present_card_q62(notice)
	ValleyLife.QE("valley_saddle._present_card", _qt)


func _present_card_q62(notice: Dictionary) -> void:
	var st := MountGear.stats(fitted.get(_card_slot, {}) as Dictionary)
	_card.present({
		"title": String(MountData.stable().get("name", ScreenWords.w("valley.mounts.harrows_stable"))),
		"subtitle": MountGear.prompt("card"),
		"body": MountGear.prompt("card_hint"),
		"facts": [{"k": ScreenWords.w("valley.saddle.speed"), "v": "%d%%" % roundi(float(st["speed"]) * 100.0)},
			{"k": ScreenWords.w("valley.saddle.stamina_cost"), "v": "%d%%" % roundi(float(st["drain"]) * 100.0)},
			{"k": ScreenWords.w("valley.saddle.seat"), "v": "%d" % roundi(MountGear.rule("seat_base", 22.0) + float(st["seat"]))}],
		"notice": notice,
		"choices": card_choices(_card_slot),
		"show_hints": true,
		"realm_material": "forge_iron",
	})


func _on_card_choice(choice_id: String) -> void:
	var _qt := ValleyLife.QB()
	_on_card_choice_q62(choice_id)
	ValleyLife.QE("valley_saddle._on_card_choice", _qt)


func _on_card_choice_q62(choice_id: String) -> void:
	if choice_id == "leave" or choice_id == "":
		_card.dismiss()
		return
	var out := choose(_card_slot, choice_id)
	_present_card({"title": MountGear.prompt("card"), "text": String(out.get("line", ""))})


func _on_card_dismissed() -> void:
	var _qt := ValleyLife.QB()
	_on_card_dismissed_q62()
	ValleyLife.QE("valley_saddle._on_card_dismissed", _qt)


func _on_card_dismissed_q62() -> void:
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


# ------------------------------------------------------------------ fighting from the saddle

## The MountedCombatSim mirror of the slot's rider and horse: registered once, gear and speed set before each use.
func _combat(slot: int, hb: HorseBody) -> MountedCombatSim:
	var _qt := ValleyLife.QB()
	var _qr: MountedCombatSim = _combat_q62(slot, hb)
	ValleyLife.QE("valley_saddle._combat", _qt)
	return _qr


func _combat_q62(slot: int, hb: HorseBody) -> MountedCombatSim:
	if _mc == null:
		var sess := _session()
		_mc = MountedCombatSim.new(sess.world_seed if sess != null else 1313)
	if not _mc.has_slot(slot):
		_mc.register_slot(slot, {"riding_skill": 50.0})
		_mc.register_mount(slot, "road_courser", hb.horse_name if hb != null else "", MOUNT_ID)
	if not bool(_mc.get_slot_state(slot).get("mounted", false)):
		_mc.mount_up(slot, MOUNT_ID)
	_mc.equip_mount_gear(slot, MOUNT_ID, "stirrups", String(MountGear.stats(fitted.get(slot, {}) as Dictionary)["stirrups"]))
	if hb != null:
		_mc.sync_mount_motion(slot, maxf(0.0, hb.speed), String(hb.gait))
	return _mc


func _foes() -> Variant:
	var _qt := ValleyLife.QB()
	var _qr: Variant = _foes_q62()
	ValleyLife.QE("valley_saddle._foes", _qt)
	return _qr


func _foes_q62() -> Variant:
	if host != null and host.has_method(&"_melee_foes"):
		return host.call(&"_melee_foes")
	return null


## Whom he may strike from up there (SaddleFight.foes).
func _foes_near(slot: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _foes_near_q62(slot)
	ValleyLife.QE("valley_saddle._foes_near", _qt)
	return _qr


func _foes_near_q62(slot: int) -> Array:
	var foes: Variant = _foes()
	return (foes as Object).call(&"get_lock_on_candidates", slot, false) if foes != null else []


## A rider in a saddle he can fight from has a SaddleFight (the weapons lane's: the poses, the side, the lance, the moment the
## steel meets the man). Here are the rules it asks for: what a blow is worth at her speed, what it costs her, and what is
## told to the player. Taken away with the saddle, and when he gets down.
func _arm_rider(slot: int, a: RigActor, hb: HorseBody) -> void:
	var _qt := ValleyLife.QB()
	_arm_rider_q62(slot, a, hb)
	ValleyLife.QE("valley_saddle._arm_rider", _qt)


func _arm_rider_q62(slot: int, a: RigActor, hb: HorseBody) -> void:
	if a.saddle != null and a.saddle.hb == hb:
		return
	var f := SaddleFight.new(hb, a)
	f.foes = _foes_near.bind(slot)
	f.shape_cut = _shape_cut.bind(slot)
	f.land_lance = _land_lance.bind(slot)
	f.struck.connect(_on_struck.bind(slot))
	f.lance_ready.connect(func() -> void: _toast(MountGear.prompt("charge_ready")))
	f.refused.connect(func(why: StringName) -> void: _toast(MountGear.prompt(String(why))))
	a.saddle = f


func _weapon_id() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _weapon_id_q62()
	ValleyLife.QE("valley_saddle._weapon_id", _qt)
	return _qr


func _weapon_id_q62() -> String:
	var lo: Variant = host.get("weapon_loadout")
	return String((lo as WeaponLoadoutController).get_active_loadout().get("weapon_id", "")) if lo is WeaponLoadoutController else ""


## A cut as it begins (DungeonFight's record of it): her speed and his height are in it, and her wind.
func _shape_cut(ctx: Dictionary, slot: int) -> void:
	var _qt := ValleyLife.QB()
	_shape_cut_q62(ctx, slot)
	ValleyLife.QE("valley_saddle._shape_cut", _qt)


func _shape_cut_q62(ctx: Dictionary, slot: int) -> void:
	var hb := _horse(slot)
	if hb == null:
		return
	var mc := _combat(slot, hb)
	var dir := {&"left": "LEFT", &"thrust": "THRUST"}.get(StringName(String(ctx.get("swing_dir", "right"))), "RIGHT") as String  # l10n: ok (the arc of a blow, an id)
	var sr := mc.resolve_mounted_swing(slot, dir, "foe", bool(ctx.get("heavy", false)), false)
	if not bool(sr.get("ok", false)):
		sr = mc.resolve_mounted_swing(slot, "RIGHT", "foe", false, false)  # l10n: ok (the arc of a blow, an id)
	var mult := float(sr.get("speed_mult", 1.0)) * float(sr.get("elevation_mult", 1.0))
	mult *= float(rider_tree(_book(), slot)["dmg"])     # cloud SK: riding.mounted_dmg_mult
	var mv: Dictionary = ctx["swing_mv"]
	mv["dmg_mult"] = float(mv.get("dmg_mult", 1.0)) * mult
	hb.stamina = maxf(0.0, hb.stamina - MountGear.rule("swing_stamina", 4.0))
	_blow = {"handled": true, "ok": true, "kind": "swing", "damage_mult": snappedf(mult, 0.001), "speed_mps": snappedf(maxf(0.0, hb.speed), 0.01), "weapon_id": _weapon_id()}


## The couched lance has gone in at `speed`: the sim's worth of it, and what it takes from her.
func _land_lance(row: Dictionary, at: Vector3, speed: float, slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _land_lance_q62(row, at, speed, slot)
	ValleyLife.QE("valley_saddle._land_lance", _qt)
	return _qr


func _land_lance_q62(row: Dictionary, at: Vector3, speed: float, slot: int) -> Dictionary:
	var hb := _horse(slot)
	var mc := _combat(slot, hb)
	mc.sync_mount_motion(slot, speed, "gallop")          # (she has been checked by the shock already: the blow is worth the charge)
	var cr := mc.couch_lance(slot, "lance")              # the sim knows a couched polearm as its "lance"
	var lr := mc.resolve_couched_lance(slot, "foe") if bool(cr.get("ok", false)) else cr
	var mult := float(lr.get("velocity_mult", 1.0)) if bool(lr.get("ok", false)) else 1.0
	mult *= float(rider_tree(_book(), slot)["dmg"])      # cloud SK: riding.mounted_dmg_mult
	hb.stamina = maxf(0.0, hb.stamina - MountGear.rule("charge_stamina", 10.0))
	charges += 1
	_blow = {"handled": true, "ok": true, "kind": "lance", "damage_mult": snappedf(mult, 0.001), "speed_mps": snappedf(speed, 0.01), "weapon_id": _weapon_id(),
		"lance_shattered": bool(lr.get("lance_shattered", false))}
	var res := (host.call(&"dungeon_fight") as DungeonFight).land_lance(slot, row, at, mult, float(lr.get("poise_impact", 26.0)))
	if bool(res.get("hit", false)) and not bool(res.get("blocked", false)):
		_throw_down(row, hb, String(res.get("target_id", "")), slot)
	return res


## He goes down and out of her way, to the side of her he stood on (dead ahead: the lance's side, the right).
const CLEAR_M := 1.7                 # from the line she runs on to where he comes to lie
func _throw_down(row: Dictionary, hb: HorseBody, id: String, slot: int) -> void:
	var _qt := ValleyLife.QB()
	_throw_down_q62(row, hb, id, slot)
	ValleyLife.QE("valley_saddle._throw_down", _qt)


func _throw_down_q62(row: Dictionary, hb: HorseBody, id: String, slot: int) -> void:
	var foes: Variant = host.call(&"fight_foes", slot)
	if not (foes is Object) or not (foes as Object).has_method(&"throw_down"):
		return
	var f := hb.forward()
	var right := Vector3(-f.z, 0.0, f.x)
	var beside := ((row.get("feet", row["point"]) as Vector3) - hb.global_position).dot(right)
	var side := 1.0 if beside > -0.1 else -1.0
	(foes as Object).call(&"throw_down", id, right * side + f * 0.3, clampf(CLEAR_M - absf(beside), 0.5, CLEAR_M))


var _blow: Dictionary = {}           # the blow in hand, as begun


func _on_struck(kind: StringName, hit: Dictionary, slot: int) -> void:
	var _qt := ValleyLife.QB()
	_on_struck_q62(kind, hit, slot)
	ValleyLife.QE("valley_saddle._on_struck", _qt)


func _on_struck_q62(kind: StringName, hit: Dictionary, slot: int) -> void:
	var hb := _horse(slot)
	var res := _blow.duplicate() if String(_blow.get("kind", "")) == String(kind) else {"handled": true, "ok": true, "kind": String(kind), "weapon_id": _weapon_id()}
	_blow = {}
	res["hit"] = bool(hit.get("hit", false))
	res["target_id"] = String(hit.get("target_id", ""))
	res["damage"] = float(hit.get("damage", 0.0))
	res["horse_stamina"] = snappedf(hb.stamina, 0.1) if hb != null else 0.0
	strikes += 1
	last_strike = res
	struck.emit(slot, res)


## A blow on a rider who fights from the saddle may throw him (MountGear.fall_check).
func _on_rider_hit(info: Dictionary, slot: int) -> void:
	var _qt := ValleyLife.QB()
	_on_rider_hit_q62(info, slot)
	ValleyLife.QE("valley_saddle._on_rider_hit", _qt)


func _on_rider_hit_q62(info: Dictionary, slot: int) -> void:
	var vm := _mounts()
	if vm == null or not vm.is_mounted(slot) or not can_fight(slot):
		return
	var dmg := float(info.get("passed", info.get("damage", 0.0)))
	var fc := MountGear.fall_check(fitted.get(slot, {}) as Dictionary, dmg, bool(info.get("heavy", false)),
		float(rider_tree(_book(), slot)["seat"]) + float(HorseStock.breed(String(vm.riding[slot])).get("seat", 0.0)))   # cloud SK: riding.seat_add; cloud WE: her breed's nerve
	last_fall = fc
	if not bool(fc["thrown"]):
		return
	vm.dismount(slot, true)
	var a := _actor(slot)
	if a != null and a.vitals != null:
		a.vitals.hp = maxf(1.0, a.vitals.hp - MountGear.rule("fall_hp", 10.0))
	falls += 1
	run_up[slot] = 0.0
	_toast(MountGear.prompt("thrown"))
	thrown.emit(slot, fc)


func _physics_process(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_physics_process_q62(dt)
	ValleyLife.QE("valley_saddle._physics_process", _qt)


func _physics_process_q62(dt: float) -> void:
	if host == null:
		return
	var slot := _slot()
	var a := _actor(slot)
	if a != null and not _hit_cb.has(a.get_instance_id()):
		var cb := _on_rider_hit.bind(slot)
		_hit_cb[a.get_instance_id()] = cb
		a.hit_taken.connect(cb)
	var vm := _mounts()
	if vm == null or not vm.is_mounted(slot):
		run_up[slot] = 0.0
		return
	var hb := _horse(slot)
	if hb == null or a == null:
		return
	if can_fight(slot):
		_arm_rider(slot, a, hb)
	elif a.saddle != null:
		a.saddle.drop()
		a.saddle = null
	run_up[slot] = a.saddle.run_up if a.saddle != null else 0.0


func _toast(text: String) -> void:
	var _qt := ValleyLife.QB()
	_toast_q62(text)
	ValleyLife.QE("valley_saddle._toast", _qt)


func _toast_q62(text: String) -> void:
	if text == "":
		return
	last_toast = text
	var h: Variant = host.get("hud") if host != null else null
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", text)


# ------------------------------------------------------------------ saving

## The slot's gear (ValleyWaterSave `gear`): owned ids (sorted) and the fitted set.
func capture_slot(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = capture_slot_q62(slot)
	ValleyLife.QE("valley_saddle.capture_slot", _qt)
	return _qr


func capture_slot_q62(slot: int) -> Dictionary:
	var ow: Array = (owned.get(slot, []) as Array).duplicate()
	ow.sort()
	return {"owned": ow, "fitted": (fitted.get(slot, {}) as Dictionary).duplicate(true)}


func apply_restored(slot: int, d: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	apply_restored_q62(slot, d)
	ValleyLife.QE("valley_saddle.apply_restored", _qt)


func apply_restored_q62(slot: int, d: Dictionary) -> void:
	owned.erase(slot)
	fitted.erase(slot)
	var ow: Array = []
	for o: Variant in (d.get("owned", []) as Array):
		if not MountGear.item(String(o)).is_empty() and not ow.has(String(o)):
			ow.append(String(o))
	if not ow.is_empty():
		owned[slot] = ow
	for k: Variant in (d.get("fitted", {}) as Dictionary).keys():
		var id := String((d["fitted"] as Dictionary)[k])
		if owns_item(slot, id):
			fit(slot, id)
	_apply_gear(slot)


# ------------------------------------------------------------------ cloud SK: the riding tree

func _book() -> SkillBook:
	var _qt := ValleyLife.QB()
	var _qr: SkillBook = _book_q62()
	ValleyLife.QE("valley_saddle._book", _qt)
	return _qr


func _book_q62() -> SkillBook:
	var sess := _session()
	return SkillBook.of(sess) if sess != null else null


## The rider's tree in the saddle: {fight (riding.saddle_fight: any saddle will do), dmg (riding.mounted_dmg_mult),
## seat (riding.seat_add, added to MountGear.fall_check's seat)}; identity with no book or no perk.
static func rider_tree(b: SkillBook, slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = rider_tree_q62(b, slot)
	ValleyLife.QE("valley_saddle.rider_tree", _qt)
	return _qr


static func rider_tree_q62(b: SkillBook, slot: int) -> Dictionary:
	if b == null:
		return {"fight": false, "dmg": 1.0, "seat": 0.0}
	return {"fight": b.fx_on(slot, "riding.saddle_fight"), "dmg": b.fx(slot, "riding.mounted_dmg_mult"),
		"seat": b.fx(slot, "riding.seat_add")}
