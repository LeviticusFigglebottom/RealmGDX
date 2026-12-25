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
	var zzt := Time.get_ticks_usec()
	if p_host == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd find:45")
	var n := p_host.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd find:46")
	return n as ValleySaddle if n is ValleySaddle else null


static func of(p_host: Node) -> ValleySaddle:
	var zzt := Time.get_ticks_usec()
	var have := find(p_host)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd of:51")
	if have != null:
		return have
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd of:53")
	var n := ValleySaddle.new()
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd of:54")
	n.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd of:55")
	n.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd of:56")
	p_host.add_child(n)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd of:57")
	return n


func _slot() -> int:
	var zzt := Time.get_ticks_usec()
	return int(host.get("local_slot")) if host != null else 0


func _session() -> ValleySession:
	var zzt := Time.get_ticks_usec()
	var s: Variant = host.get("session") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _session:66")
	return s as ValleySession if s is ValleySession else null


func _actor(slot: int) -> RigActor:
	var zzt := Time.get_ticks_usec()
	if host == null or slot != _slot():
		return null
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _actor:72")
	var a: Variant = host.get("player_actor")
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _actor:73")
	return a as RigActor if (a is RigActor and is_instance_valid(a)) else null


func _mounts() -> ValleyMounts:
	var zzt := Time.get_ticks_usec()
	var n := host.get_node_or_null(ValleyMounts.NODE_NAME) if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _mounts:78")
	return n as ValleyMounts if n is ValleyMounts else null


func _horse(slot: int) -> HorseBody:
	var zzt := Time.get_ticks_usec()
	var vm := _mounts()
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _horse:83")
	if vm == null or vm.terrain == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _horse:85")
	return vm.body(slot, String(vm.riding.get(slot, vm.active_horse(slot))))


func build() -> void:
	var zzt := Time.get_ticks_usec()
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd build:90")
	var ad := ValleyWaterSave.adapter_of(sess) if sess != null else null
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd build:91")
	if ad != null:
		ad.capture_gear = Callable(self, &"capture_slot")
		if ad.load_seq != _seen_load:
			_seen_load = ad.load_seq
			var r: Variant = ad.take_restored(_slot(), "gear")
			apply_restored(_slot(), r as Dictionary if r is Dictionary else {})
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd build:97")
	_apply_gear(_slot())


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _exit_tree:102")
	var ad := ValleyWaterSave.adapter_of(sess) if sess != null else null
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _exit_tree:103")
	if ad != null:
		ad.capture_gear = Callable()
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _exit_tree:105")
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _exit_tree:107")
	for k: Variant in _hit_cb.keys():
		var o := instance_from_id(int(k))
		if o is RigActor and (o as RigActor).hit_taken.is_connected(_hit_cb[k]):
			(o as RigActor).hit_taken.disconnect(_hit_cb[k])
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _exit_tree:111")
	_hit_cb.clear()


# ------------------------------------------------------------------ gear

func fitted_set(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return MountGear.full_set(fitted.get(slot, {}) as Dictionary)


func owns_item(slot: int, item_id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return item_id == MountGear.stock(String(MountGear.item(item_id).get("slot", ""))) or ((owned.get(slot, []) as Array).has(item_id))


func can_fight(slot: int) -> bool:
	# cloud SK: riding.saddle_fight lets a trained rider fight from any saddle
	var zzt := Time.get_ticks_usec()
	return bool(MountGear.stats(fitted.get(slot, {}) as Dictionary)["saddle_combat"]) or bool(rider_tree(_book(), slot)["fight"])


func _apply_gear(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var vm := _mounts()
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _apply_gear:131")
	if vm == null or vm.terrain == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _apply_gear:133")
	for hid: String in vm.known_horses(slot):
		MountGear.apply_to(vm.body(slot, hid), fitted.get(slot, {}) as Dictionary)


## Buys `item_id` (Maud must be up, a horse owned, the purse deep enough) and fits it: {ok, error, paid}.
func buy(slot: int, item_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var it := MountGear.item(item_id)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd buy:140")
	var vm := _mounts()
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd buy:141")
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd buy:142")
	if it.is_empty():
		return {"ok": false, "error": "unknown_item"}
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd buy:144")
	if vm == null or not vm.owns_horse(slot):
		return {"ok": false, "error": "no_horse", "line": MountGear.prompt("no_horse")}
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd buy:146")
	if not vm.master_awake():
		return {"ok": false, "error": "closed", "line": MountData.line("asleep")}
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd buy:148")
	if owns_item(slot, item_id):
		return fit(slot, item_id)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd buy:150")
	var price := int(it.get("price_cp", 0))
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd buy:151")
	if sess == null or sess.surfaces == null or not sess.surfaces.has_player(slot):
		return {"ok": false, "error": "no_purse"}
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd buy:153")
	if sess.purse != null:
		sess.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd buy:155")
	if sess.surfaces.coin_of(slot) < price:
		return {"ok": false, "error": "short", "line": MountGear.prompt("short")}
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd buy:157")
	sess.surfaces.credit_coin(slot, -price)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd buy:158")
	if sess.purse != null:
		sess.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd buy:160")
	var deeds: Variant = sess.get(&"deeds")
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd buy:161")
	if deeds != null and (deeds as Object).has_method(&"reconcile_purse"):
		(deeds as Object).call(&"reconcile_purse", slot)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd buy:163")
	if not owned.has(slot):
		owned[slot] = []
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd buy:165")
	(owned[slot] as Array).append(item_id)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd buy:166")
	fit(slot, item_id)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd buy:167")
	gear_bought.emit(slot, item_id)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd buy:168")
	return {"ok": true, "error": "", "paid": price, "line": MountGear.prompt("bought").format({"item": String(it.get("name", item_id))})}


## Fits an owned (or stock) piece in its slot: {ok, error}.
func fit(slot: int, item_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var it := MountGear.item(item_id)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd fit:174")
	if it.is_empty():
		return {"ok": false, "error": "unknown_item"}
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd fit:176")
	if not owns_item(slot, item_id):
		return {"ok": false, "error": "not_owned"}
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd fit:178")
	if not fitted.has(slot):
		fitted[slot] = {}
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd fit:180")
	(fitted[slot] as Dictionary)[String(it["slot"])] = item_id
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd fit:181")
	_apply_gear(slot)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd fit:182")
	return {"ok": true, "error": "", "line": MountGear.prompt("equipped").format({"item": String(it.get("name", item_id))})}


## The stable card's row (ValleyMounts.card_choices appends it once a horse is owned).
func stable_card_row(_slot_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"id": "gear", "text": MountGear.prompt("card"), "hint": MountGear.prompt("card_hint"), "enabled": true}


## The gear card's offers: per item, "buy:<id>" (with its price) or "fit:<id>" (owned, not fitted), fitted ones shown
## disabled; then leave.
func card_choices(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd card_choices:194")
	var fs := fitted_set(slot)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd card_choices:195")
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd card_choices:196")
	var have := sess.surfaces.coin_of(slot) if (sess != null and sess.surfaces != null and sess.surfaces.has_player(slot)) else 0
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd card_choices:197")
	var vm := _mounts()
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd card_choices:198")
	var awake := vm != null and vm.master_awake()
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd card_choices:199")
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
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd card_choices:211")
	out.append({"id": "leave", "text": ScreenWords.w("valley.land.leave"), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd card_choices:212")
	return out


## The gear card's choice (the buttons call this).
func choose(slot: int, choice_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if choice_id.begins_with("buy:"):
		return buy(slot, choice_id.substr(4))
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd choose:219")
	if choice_id.begins_with("fit:"):
		return fit(slot, choice_id.substr(4))
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd choose:221")
	return {"ok": false, "error": "unknown_choice"}


func open_card(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	_card_slot = slot
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd open_card:226")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "GearCard"
		add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd open_card:232")
	_card.bind(host.get("hud_orchestrator"), slot)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd open_card:233")
	_present_card({})
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd open_card:234")
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func card_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _card != null and is_instance_valid(_card) and _card.is_open()


func _present_card(notice: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var st := MountGear.stats(fitted.get(_card_slot, {}) as Dictionary)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _present_card:244")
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
	var zzt := Time.get_ticks_usec()
	if choice_id == "leave" or choice_id == "":
		_card.dismiss()
		return
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _on_card_choice:262")
	var out := choose(_card_slot, choice_id)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _on_card_choice:263")
	_present_card({"title": MountGear.prompt("card"), "text": String(out.get("line", ""))})


func _on_card_dismissed() -> void:
	var zzt := Time.get_ticks_usec()
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


# ------------------------------------------------------------------ fighting from the saddle

## The MountedCombatSim mirror of the slot's rider and horse: registered once, gear and speed set before each use.
func _combat(slot: int, hb: HorseBody) -> MountedCombatSim:
	var zzt := Time.get_ticks_usec()
	if _mc == null:
		var sess := _session()
		_mc = MountedCombatSim.new(sess.world_seed if sess != null else 1313)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _combat:278")
	if not _mc.has_slot(slot):
		_mc.register_slot(slot, {"riding_skill": 50.0})
		_mc.register_mount(slot, "road_courser", hb.horse_name if hb != null else "", MOUNT_ID)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _combat:281")
	if not bool(_mc.get_slot_state(slot).get("mounted", false)):
		_mc.mount_up(slot, MOUNT_ID)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _combat:283")
	_mc.equip_mount_gear(slot, MOUNT_ID, "stirrups", String(MountGear.stats(fitted.get(slot, {}) as Dictionary)["stirrups"]))
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _combat:284")
	if hb != null:
		_mc.sync_mount_motion(slot, maxf(0.0, hb.speed), String(hb.gait))
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _combat:286")
	return _mc


func _foes() -> Variant:
	var zzt := Time.get_ticks_usec()
	if host != null and host.has_method(&"_melee_foes"):
		return host.call(&"_melee_foes")
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _foes:292")
	return null


## Whom he may strike from up there (SaddleFight.foes).
func _foes_near(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var foes: Variant = _foes()
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _foes_near:298")
	return (foes as Object).call(&"get_lock_on_candidates", slot, false) if foes != null else []


## A rider in a saddle he can fight from has a SaddleFight (the weapons lane's: the poses, the side, the lance, the moment the
## steel meets the man). Here are the rules it asks for: what a blow is worth at her speed, what it costs her, and what is
## told to the player. Taken away with the saddle, and when he gets down.
func _arm_rider(slot: int, a: RigActor, hb: HorseBody) -> void:
	var zzt := Time.get_ticks_usec()
	if a.saddle != null and a.saddle.hb == hb:
		return
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _arm_rider:307")
	var f := SaddleFight.new(hb, a)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _arm_rider:308")
	f.foes = _foes_near.bind(slot)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _arm_rider:309")
	f.shape_cut = _shape_cut.bind(slot)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _arm_rider:310")
	f.land_lance = _land_lance.bind(slot)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _arm_rider:311")
	f.struck.connect(_on_struck.bind(slot))
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _arm_rider:312")
	f.lance_ready.connect(func() -> void: _toast(MountGear.prompt("charge_ready")))
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _arm_rider:313")
	f.refused.connect(func(why: StringName) -> void: _toast(MountGear.prompt(String(why))))
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _arm_rider:314")
	a.saddle = f


func _weapon_id() -> String:
	var zzt := Time.get_ticks_usec()
	var lo: Variant = host.get("weapon_loadout")
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _weapon_id:319")
	return String((lo as WeaponLoadoutController).get_active_loadout().get("weapon_id", "")) if lo is WeaponLoadoutController else ""


## A cut as it begins (DungeonFight's record of it): her speed and his height are in it, and her wind.
func _shape_cut(ctx: Dictionary, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var hb := _horse(slot)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _shape_cut:325")
	if hb == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _shape_cut:327")
	var mc := _combat(slot, hb)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _shape_cut:328")
	var dir := {&"left": "LEFT", &"thrust": "THRUST"}.get(StringName(String(ctx.get("swing_dir", "right"))), "RIGHT") as String  # l10n: ok (the arc of a blow, an id)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _shape_cut:329")
	var sr := mc.resolve_mounted_swing(slot, dir, "foe", bool(ctx.get("heavy", false)), false)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _shape_cut:330")
	if not bool(sr.get("ok", false)):
		sr = mc.resolve_mounted_swing(slot, "RIGHT", "foe", false, false)  # l10n: ok (the arc of a blow, an id)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _shape_cut:332")
	var mult := float(sr.get("speed_mult", 1.0)) * float(sr.get("elevation_mult", 1.0))
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _shape_cut:333")
	mult *= float(rider_tree(_book(), slot)["dmg"])     # cloud SK: riding.mounted_dmg_mult
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _shape_cut:334")
	var mv: Dictionary = ctx["swing_mv"]
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _shape_cut:335")
	mv["dmg_mult"] = float(mv.get("dmg_mult", 1.0)) * mult
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _shape_cut:336")
	hb.stamina = maxf(0.0, hb.stamina - MountGear.rule("swing_stamina", 4.0))
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _shape_cut:337")
	_blow = {"handled": true, "ok": true, "kind": "swing", "damage_mult": snappedf(mult, 0.001), "speed_mps": snappedf(maxf(0.0, hb.speed), 0.01), "weapon_id": _weapon_id()}


## The couched lance has gone in at `speed`: the sim's worth of it, and what it takes from her.
func _land_lance(row: Dictionary, at: Vector3, speed: float, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var hb := _horse(slot)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _land_lance:343")
	var mc := _combat(slot, hb)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _land_lance:344")
	mc.sync_mount_motion(slot, speed, "gallop")          # (she has been checked by the shock already: the blow is worth the charge)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _land_lance:345")
	var cr := mc.couch_lance(slot, "lance")              # the sim knows a couched polearm as its "lance"
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _land_lance:346")
	var lr := mc.resolve_couched_lance(slot, "foe") if bool(cr.get("ok", false)) else cr
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _land_lance:347")
	var mult := float(lr.get("velocity_mult", 1.0)) if bool(lr.get("ok", false)) else 1.0
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _land_lance:348")
	mult *= float(rider_tree(_book(), slot)["dmg"])      # cloud SK: riding.mounted_dmg_mult
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _land_lance:349")
	hb.stamina = maxf(0.0, hb.stamina - MountGear.rule("charge_stamina", 10.0))
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _land_lance:350")
	charges += 1
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _land_lance:351")
	_blow = {"handled": true, "ok": true, "kind": "lance", "damage_mult": snappedf(mult, 0.001), "speed_mps": snappedf(speed, 0.01), "weapon_id": _weapon_id(),
		"lance_shattered": bool(lr.get("lance_shattered", false))}
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _land_lance:353")
	var res := (host.call(&"dungeon_fight") as DungeonFight).land_lance(slot, row, at, mult, float(lr.get("poise_impact", 26.0)))
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _land_lance:354")
	if bool(res.get("hit", false)) and not bool(res.get("blocked", false)):
		_throw_down(row, hb, String(res.get("target_id", "")), slot)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _land_lance:356")
	return res


## He goes down and out of her way, to the side of her he stood on (dead ahead: the lance's side, the right).
const CLEAR_M := 1.7                 # from the line she runs on to where he comes to lie
func _throw_down(row: Dictionary, hb: HorseBody, id: String, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var foes: Variant = host.call(&"fight_foes", slot)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _throw_down:363")
	if not (foes is Object) or not (foes as Object).has_method(&"throw_down"):
		return
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _throw_down:365")
	var f := hb.forward()
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _throw_down:366")
	var right := Vector3(-f.z, 0.0, f.x)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _throw_down:367")
	var beside := ((row.get("feet", row["point"]) as Vector3) - hb.global_position).dot(right)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _throw_down:368")
	var side := 1.0 if beside > -0.1 else -1.0
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _throw_down:369")
	(foes as Object).call(&"throw_down", id, right * side + f * 0.3, clampf(CLEAR_M - absf(beside), 0.5, CLEAR_M))


var _blow: Dictionary = {}           # the blow in hand, as begun


func _on_struck(kind: StringName, hit: Dictionary, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var hb := _horse(slot)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _on_struck:377")
	var res := _blow.duplicate() if String(_blow.get("kind", "")) == String(kind) else {"handled": true, "ok": true, "kind": String(kind), "weapon_id": _weapon_id()}
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _on_struck:378")
	_blow = {}
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _on_struck:379")
	res["hit"] = bool(hit.get("hit", false))
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _on_struck:380")
	res["target_id"] = String(hit.get("target_id", ""))
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _on_struck:381")
	res["damage"] = float(hit.get("damage", 0.0))
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _on_struck:382")
	res["horse_stamina"] = snappedf(hb.stamina, 0.1) if hb != null else 0.0
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _on_struck:383")
	strikes += 1
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _on_struck:384")
	last_strike = res
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _on_struck:385")
	struck.emit(slot, res)


## A blow on a rider who fights from the saddle may throw him (MountGear.fall_check).
func _on_rider_hit(info: Dictionary, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var vm := _mounts()
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _on_rider_hit:391")
	if vm == null or not vm.is_mounted(slot) or not can_fight(slot):
		return
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _on_rider_hit:393")
	var dmg := float(info.get("passed", info.get("damage", 0.0)))
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _on_rider_hit:394")
	var fc := MountGear.fall_check(fitted.get(slot, {}) as Dictionary, dmg, bool(info.get("heavy", false)),
		float(rider_tree(_book(), slot)["seat"]) + float(HorseStock.breed(String(vm.riding[slot])).get("seat", 0.0)))   # cloud SK: riding.seat_add; cloud WE: her breed's nerve
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _on_rider_hit:396")
	last_fall = fc
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _on_rider_hit:397")
	if not bool(fc["thrown"]):
		return
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _on_rider_hit:399")
	vm.dismount(slot, true)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _on_rider_hit:400")
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _on_rider_hit:401")
	if a != null and a.vitals != null:
		a.vitals.hp = maxf(1.0, a.vitals.hp - MountGear.rule("fall_hp", 10.0))
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _on_rider_hit:403")
	falls += 1
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _on_rider_hit:404")
	run_up[slot] = 0.0
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _on_rider_hit:405")
	_toast(MountGear.prompt("thrown"))
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _on_rider_hit:406")
	thrown.emit(slot, fc)


func _physics_process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if host == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _physics_process:412")
	var slot := _slot()
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _physics_process:413")
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _physics_process:414")
	if a != null and not _hit_cb.has(a.get_instance_id()):
		var cb := _on_rider_hit.bind(slot)
		_hit_cb[a.get_instance_id()] = cb
		a.hit_taken.connect(cb)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _physics_process:418")
	var vm := _mounts()
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _physics_process:419")
	if vm == null or not vm.is_mounted(slot):
		run_up[slot] = 0.0
		return
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _physics_process:422")
	var hb := _horse(slot)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _physics_process:423")
	if hb == null or a == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _physics_process:425")
	if can_fight(slot):
		_arm_rider(slot, a, hb)
	elif a.saddle != null:
		a.saddle.drop()
		a.saddle = null
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _physics_process:430")
	run_up[slot] = a.saddle.run_up if a.saddle != null else 0.0


func _toast(text: String) -> void:
	var zzt := Time.get_ticks_usec()
	if text == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _toast:436")
	last_toast = text
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _toast:437")
	var h: Variant = host.get("hud") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _toast:438")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", text)


# ------------------------------------------------------------------ saving

## The slot's gear (ValleyWaterSave `gear`): owned ids (sorted) and the fitted set.
func capture_slot(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ow: Array = (owned.get(slot, []) as Array).duplicate()
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd capture_slot:447")
	ow.sort()
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd capture_slot:448")
	return {"owned": ow, "fitted": (fitted.get(slot, {}) as Dictionary).duplicate(true)}


func apply_restored(slot: int, d: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	owned.erase(slot)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd apply_restored:453")
	fitted.erase(slot)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd apply_restored:454")
	var ow: Array = []
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd apply_restored:455")
	for o: Variant in (d.get("owned", []) as Array):
		if not MountGear.item(String(o)).is_empty() and not ow.has(String(o)):
			ow.append(String(o))
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd apply_restored:458")
	if not ow.is_empty():
		owned[slot] = ow
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd apply_restored:460")
	for k: Variant in (d.get("fitted", {}) as Dictionary).keys():
		var id := String((d["fitted"] as Dictionary)[k])
		if owns_item(slot, id):
			fit(slot, id)
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd apply_restored:464")
	_apply_gear(slot)


# ------------------------------------------------------------------ cloud SK: the riding tree

func _book() -> SkillBook:
	var zzt := Time.get_ticks_usec()
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd _book:471")
	return SkillBook.of(sess) if sess != null else null


## The rider's tree in the saddle: {fight (riding.saddle_fight: any saddle will do), dmg (riding.mounted_dmg_mult),
## seat (riding.seat_add, added to MountGear.fall_check's seat)}; identity with no book or no perk.
static func rider_tree(b: SkillBook, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if b == null:
		return {"fight": false, "dmg": 1.0, "seat": 0.0}
	zzt = LoadTrace.zz(zzt, "valley_saddle.gd rider_tree:479")
	return {"fight": b.fx_on(slot, "riding.saddle_fight"), "dmg": b.fx(slot, "riding.mounted_dmg_mult"),
		"seat": b.fx(slot, "riding.seat_add")}
