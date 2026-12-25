class_name ValleyGear
extends Node
## Items lane: the owning slot's things in the Living Valley scene. The ledger is the truth (PlayerGear's rules); this node
## makes the scene agree with it whenever its revision changes: what is in the hands, what is on the body, the quick bar
## in the HUD. It also carries out what a quick key asks of the body (eat, drink, bind, ready a spell), lays dropped
## things on the ground, and lets the player search the fallen. One per scene, for the scene's own player slot.

const HEAP_REACH_M := 1.9
const CHEST_SIDE_M := 1.9
const CHEST_BACK_M := 0.55
const SPELLS: Array[String] = ["Flame", "Tide", "Storm"]

var host: Node                      # LivingValley
var slot := 0
var gear: PlayerGear
var _rev := -1
var _hand_sig := ""
var _look_sig := ""
var _want_look := {}
var _heap_nodes := {}               # container id -> Node3D
var _heap_rev := -1
var _chest_pos := Vector3.INF
var last_press := {}


func bind(p_host: Node, p_slot: int) -> ValleyGear:
	var _qt := ValleyLife.QB()
	var _qr: ValleyGear = bind_q39(p_host, p_slot)
	ValleyLife.QE("valley_gear.bind", _qt)
	return _qr


func bind_q39(p_host: Node, p_slot: int) -> ValleyGear:
	host = p_host
	slot = p_slot
	name = "ValleyGear"
	gear = PlayerGear.of(host.get("session"), slot)
	sync(false)
	return self


func ledger() -> ItemLedger:
	var _qt := ValleyLife.QB()
	var _qr: ItemLedger = ledger_q39()
	ValleyLife.QE("valley_gear.ledger", _qt)
	return _qr


func ledger_q39() -> ItemLedger:
	return gear.ledger if gear != null else null


## A load or a travel may have brought another ledger: this node always speaks for the session's own.
func _rebind() -> void:
	var _qt := ValleyLife.QB()
	_rebind_q39()
	ValleyLife.QE("valley_gear._rebind", _qt)


func _rebind_q39() -> void:
	var s: Object = host.get("session")
	var m9: Object = s.get("m9_world") if s != null else null
	var led: ItemLedger = m9.get("item_ledger") as ItemLedger if m9 != null else null
	if led != null and not led.now_fn.is_valid():
		led.now_fn = Callable(s, &"_current_chronicle_tick")     # cloud W: the pages ask how a dish keeps
	if led != null and (gear == null or gear.ledger != led):
		gear = PlayerGear.of(s, slot)
		_rev = -1
		_heap_rev = -1
		_hand_sig = ""
		_look_sig = ""


## Looks at the ledger again. `now` false only fills the loadout controller (the body does not exist yet).
func sync(now := true, sfx := false) -> void:
	var _qt := ValleyLife.QB()
	sync_q39(now, sfx)
	ValleyLife.QE("valley_gear.sync", _qt)


func sync_q39(now := true, sfx := false) -> void:
	_rebind()
	if gear == null or not gear.active():
		return
	_rev = gear.ledger.revision
	var lo: WeaponLoadoutController = host.get("weapon_loadout")
	gear.sync_loadout(lo)
	if not now:
		return
	var sig := _hand_signature()
	if sig != _hand_sig:
		_hand_sig = sig
		host.call(&"_apply_active_weapon_loadout_to_player", sfx)
	else:
		host.call(&"_sync_hud_weapon_bar")
	_hang_arms()
	var look := WornLook.signature(gear)
	if look != _look_sig:
		_look_sig = look
		_want_look = WornLook.kit_of(gear)
		_tell_armour_sim()
	var actor: RigActor = host.get("player_actor")
	if actor != null and is_instance_valid(actor):
		actor.armour_turn = _armour_turn


var _arms_sig := ""


## The weapons he keeps to hand hang on him: of those on his quick keys the first short one at the hip and the first long one
## on the back, and the empty scabbard of the sword he has drawn.
func _hang_arms() -> void:
	var _qt := ValleyLife.QB()
	_hang_arms_q39()
	ValleyLife.QE("valley_gear._hang_arms", _qt)


func _hang_arms_q39() -> void:
	var actor: RigActor = host.get("player_actor")
	if actor == null or not is_instance_valid(actor) or actor.rig == null:
		return
	var held := gear.in_hand()
	var rows: Array[ItemModel] = []
	for c in range(1, ItemLedger.QUICK_CELLS + 1):
		var it := gear.item(int(gear.quick(c).get("item_id", 0)))
		if it != null and it != held and GearCatalog.kind(it) == &"weapon" and String(it.condition.get("state", "")) != "broken" and GearCatalog.archetype_of(it) != WeaponLoadoutController.UNARMED:
			rows.append(it)
	var sig := "%d|%s|%d" % [held.item_id if held != null else 0, ",".join(rows.map(func(i: ItemModel) -> String: return str(i.item_id))), actor.rig.get_instance_id()]
	if sig == _arms_sig:
		return
	_arms_sig = sig
	var away: Array = rows.map(func(i: ItemModel) -> Node3D:
		var v := GearCatalog.weapon_view(i)
		return WeaponMeshFactory.build_item(String(v["model"]), String(v["archetype"]), String(v["material_tier"])))
	var hung := ArmsWorn.hang(actor.rig, away, actor.weapon)
	var pc: PlayerController = host.get("player_ctrl")
	if pc != null and is_instance_valid(pc) and pc.cameras:
		for n in hung:
			PlayerController._layer_all(n, PlayerController.FP_HIDE_LAYER)


## The matter-and-magic armour list (M9ArmourMaterials: fire, frost, soak, the boss fights) follows what is really worn, so
## there are not two answers to "what has he on". The outermost armour of each zone.
func _tell_armour_sim() -> void:
	var _qt := ValleyLife.QB()
	_tell_armour_sim_q39()
	ValleyLife.QE("valley_gear._tell_armour_sim", _qt)


func _tell_armour_sim_q39() -> void:
	var m9: Object = (host.get("session") as Object).get("m9_world")
	var sim: M9ArmourMaterials = m9.get("armour") as M9ArmourMaterials if m9 != null else null
	if sim == null:
		return
	if sim.has_slot(slot):
		sim.unregister_slot(slot)
	sim.register_slot(slot)
	for zone: String in ["head", "torso", "arms", "hands", "legs", "feet", "cloak"]:
		for layer: String in ["under", "mid", "over", "cloak"]:
			var s := "%s:%s" % [zone, layer]
			var it := gear.worn(s) if s in ItemLedger.EQUIP_SLOTS else null
			if it == null or GearCatalog.kind(it) != &"armour":
				continue
			var row := GearCatalog.armour_row(GearCatalog.armour_base(it))
			var con := String((it.craft_profile.get("stats", {}) as Dictionary).get("construction", (row["constructions"] as Array)[0]))
			var cls := String((it.craft_profile.get("matter_props", {}) as Dictionary).get("gear_class", "gear.ferrous" if con in ["con.plate", "con.mail", "con.scale"] else "gear.hide"))
			var cov: Dictionary = row.get("coverage", {})
			sim.equip_piece(slot, zone, con, cls, {"coverage": clampf(float(cov.get(zone, 0.3)), 0.05, 1.0),
				"condition": clampf(float(it.condition["durability_hits"]) / maxf(1.0, float(it.condition["max_durability_hits"])), 0.05, 1.0)})


## Puts what the ledger says back into the hands, even when nothing in the ledger changed.
func show_again() -> void:
	var _qt := ValleyLife.QB()
	show_again_q39()
	ValleyLife.QE("valley_gear.show_again", _qt)


func show_again_q39() -> void:
	_hand_sig = ""
	sync(true)


func _hand_signature() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _hand_signature_q39()
	ValleyLife.QE("valley_gear._hand_signature", _qt)
	return _qr


func _hand_signature_q39() -> String:
	var h := gear.in_hand()
	var o := gear.worn("off_hand")
	return "%d|%s|%d" % [h.item_id if h != null else 0, String(h.condition.get("state", "")) if h != null else "", o.item_id if o != null else 0]


func _armour_turn(zone: StringName, dtype: String) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _armour_turn_q39(zone, dtype)
	ValleyLife.QE("valley_gear._armour_turn", _qt)
	return _qr


func _armour_turn_q39(zone: StringName, dtype: String) -> float:
	return gear.turned({&"head": "head", &"arm": "arms", &"leg": "legs"}.get(zone, "torso"), dtype)


## Something other than his clothes has changed his body (BodyMarks: a scar, a thicker arm): make it again in the same ones.
func body_changed() -> void:
	var _qt := ValleyLife.QB()
	body_changed_q39()
	ValleyLife.QE("valley_gear.body_changed", _qt)


func body_changed_q39() -> void:
	_want_look = WornLook.kit_of(gear)


## The body the hero spawns with already wears what he owns.
func spawn_desc(desc: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = spawn_desc_q39(desc)
	ValleyLife.QE("valley_gear.spawn_desc", _qt)
	return _qr


func spawn_desc_q39(desc: Dictionary) -> Dictionary:
	if gear == null or not gear.active():
		return desc
	desc["worn_kit"] = WornLook.kit_of(gear)
	_look_sig = WornLook.signature(gear)
	return desc


func _process(_dt: float) -> void:
	var _qt := ValleyLife.QB()
	_process_q39(_dt)
	ValleyLife.QE("valley_gear._process", _qt)


func _process_q39(_dt: float) -> void:
	if not is_instance_valid(host):
		return
	_rebind()
	if gear == null:
		return
	var thrower: RigActor = host.get("player_actor")
	if thrower != null and is_instance_valid(thrower) and thrower.fsm != null and thrower.fsm.is_attack() and thrower.throwing == thrower.fsm.swing_id:
		return                                         # his arm is still following the throw: the empty hand is filled after it
	if _next_in_hand != 0:
		var next := gear.item(_next_in_hand)
		_next_in_hand = 0
		if next != null and gear.in_hand() == null:
			gear.equip(next.item_id)
	if gear.ledger.revision != _rev:
		sync(true, true)
	if not _want_look.is_empty():
		var actor: RigActor = host.get("player_actor")
		if actor != null and is_instance_valid(actor) and WornLook.dress(actor.rig, _want_look):
			_want_look = {}
			var pc: PlayerController = host.get("player_ctrl")
			if pc != null and is_instance_valid(pc) and pc.vm != null and is_instance_valid(pc.vm):
				pc.vm.queue_free()                     # new sleeves: the view model is made again from the same body
				pc.vm = null
				host.call_deferred(&"ensure_viewmodel_attached")
	if gear.ledger.revision != _heap_rev:
		_heap_rev = gear.ledger.revision
		_sync_heaps()


# ------------------------------------------------------------------------------------------- the quick bar

func press(cell: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = press_q39(cell)
	ValleyLife.QE("valley_gear.press", _qt)
	return _qr


func press_q39(cell: int) -> Dictionary:
	if gear == null:
		return {"ok": false}
	var actor: RigActor = host.get("player_actor")
	if actor != null and is_instance_valid(actor) and actor.is_down():
		return {"ok": false, "why": "down"}
	last_press = gear.press(cell)
	match String(last_press.get("do", "")):
		"use":
			_body_uses(last_press)
		"spell":
			var i := SPELLS.find(String(last_press.get("name", "")))
			if i >= 0:
				host.call(&"action_select_spell", i)
		"":
			if gear.spells().is_empty():
				_say("Nothing on %d. Put something there from your pack." % cell)
			else:
				_say("Nothing on %d. Put a thing or a spell there from your pack; [@spell_radial] readies your next spell." % cell)
	if not bool(last_press.get("ok", false)) and String(last_press.get("error", "")) != "":
		_say(String(last_press["error"]))
	sync(true, true)
	return last_press


## The pad's use button: the first thing on the bar that feeds or mends him.
func use_first() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = use_first_q39()
	ValleyLife.QE("valley_gear.use_first", _qt)
	return _qr


func use_first_q39() -> Dictionary:
	var actor: RigActor = host.get("player_actor")
	var hurt := actor != null and is_instance_valid(actor) and actor.vitals != null and actor.vitals.hp < actor.vitals.max_hp * 0.7
	var c := QuickBar.first_use(gear, hurt)
	if c == 0:
		_say("No food or dressing on your quick bar.")
		return {"ok": false, "why": "nothing"}
	return press(c)


func use(iid: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = use_q39(iid)
	ValleyLife.QE("valley_gear.use", _qt)
	return _qr


func use_q39(iid: int) -> Dictionary:
	var r := gear.use_item(iid)
	if bool(r.get("ok", false)):
		_body_uses(r)
	elif String(r.get("error", "")) != "":
		_say(String(r["error"]))
	return r


## Food gives a little health back, a dressing or a draught more; the body shows it by the bars.
func _body_uses(r: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_body_uses_q39(r)
	ValleyLife.QE("valley_gear._body_uses", _qt)


func _body_uses_q39(r: Dictionary) -> void:
	if not bool(r.get("ok", false)):
		return
	if String(r.get("use", "")) == "read":
		if ValleyTeachers.open_book(host, SkillTeachers.book_of(String(r.get("base_id", "")))):      # cloud SK: a book that teaches a skill
			return
		ValleyMagicLife.open_tome(host, String(r.get("base_id", "")).trim_prefix("kit."), String(r.get("title", "")))      # cloud SK: a tome of magic opens at its page
		return
	var actor: RigActor = host.get("player_actor")
	if actor != null and is_instance_valid(actor) and actor.vitals != null:
		var v := actor.vitals
		var heal := float(r.get("heal", 0.0)) + float(r.get("food", 0.0)) * 0.25
		v.hp = minf(v.max_hp, v.hp + heal)
		if float(r.get("food", 0.0)) > 0.0:
			v.stamina = minf(v.max_stamina, v.stamina + float(r["food"]))
	if String(r.get("use", "")) == "light":
		_say(WeHandLight.of(host).toggle(gear.item(int(r.get("item_id", 0)))))      # cloud WE: a torch or a lantern
		return
	var words := {"eat": "You eat: %s.", "drink": "You drink: %s.", "bind": "You bind your wounds with a %s.", "whet": "You whet the edge."}
	var w := String(words.get(String(r.get("use", "")), ""))
	if w != "":
		var line := w % String(r.get("title", "")).to_lower() if w.contains("%s") else w
		if String(r.get("meal_line", "")) != "":       # cloud W: a cooked dish says what it does for him, and does it now
			line += " " + String(r["meal_line"])
			ValleyNeeds.of(host).after_meal(slot)
		_say(line)


func _say(line: String) -> void:
	var _qt := ValleyLife.QB()
	_say_q39(line)
	ValleyLife.QE("valley_gear._say", _qt)


func _say_q39(line: String) -> void:
	var h: Variant = host.get("hud")
	if line != "" and h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", line)


# ------------------------------------------------------------------------------------------- wear in the fight

## One landed blow blunts what struck it a little. A weapon that breaks is let go of.
func on_blow_landed() -> void:
	var _qt := ValleyLife.QB()
	on_blow_landed_q39()
	ValleyLife.QE("valley_gear.on_blow_landed", _qt)


func on_blow_landed_q39() -> void:
	_wear(gear.in_hand() if gear != null else null, "It breaks in your hand: %s.")


## A blow taken wears the piece it met: the shield when it was caught, else what covers the zone.
func on_blow_taken(caught: bool, zone: String) -> void:
	var _qt := ValleyLife.QB()
	on_blow_taken_q39(caught, zone)
	ValleyLife.QE("valley_gear.on_blow_taken", _qt)


func on_blow_taken_q39(caught: bool, zone: String) -> void:
	if gear == null:
		return
	if caught and gear.worn("off_hand") != null:
		_wear(gear.worn("off_hand"), "Your %s splits.")
		return
	for s: String in ["%s:over" % zone, "%s:mid" % zone, "%s:under" % zone]:
		var it := gear.worn(s) if s in ItemLedger.EQUIP_SLOTS else null
		if it != null and GearCatalog.kind(it) == &"armour":
			_wear(it, "Your %s is ruined.")
			return


func _wear(it: ItemModel, broke: String) -> void:
	var _qt := ValleyLife.QB()
	_wear_q39(it, broke)
	ValleyLife.QE("valley_gear._wear", _qt)


func _wear_q39(it: ItemModel, broke: String) -> void:
	if it == null:
		return
	var r := gear.ledger.submit_command(slot, "wear_item", {"item_id": it.item_id, "hits_lost": 1})
	if String(r.get("state", "")) == "broken" and String(r.get("prev_state", "")) != "broken":
		gear.unequip(gear.slot_of(it.item_id))
		_say(broke % it.display_name)
	elif String(r.get("state", "")) != String(r.get("prev_state", "")):
		_hand_sig = ""


const LOAN_KEY := "loan"


## What the hero lacks for a lesson, on loan: a waster, a bow, a staff. Marked as the lender's; nobody will buy them.
## `last`: what the last lesson is done with, "staff", or "throw" where a staff's work is forbidden (OrientationLine.instead).
func lend_practice_arms(lender: String, last := "staff") -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = lend_practice_arms_q39(lender, last)
	ValleyLife.QE("valley_gear.lend_practice_arms", _qt)
	return _qr


func lend_practice_arms_q39(lender: String, last := "staff") -> int:
	if gear == null:
		return 0
	var have := {"blade": false, "bow": false, "staff": last != "staff", "throw": last != "throw"}
	for it: ItemModel in gear.ledger.list_items(slot):
		if GearCatalog.kind(it) == &"weapon":
			have["throw" if it.base_id.begins_with("wpn.thrown.") else "staff" if GearCatalog.is_focus(it) else ("bow" if GearCatalog.archetype_of(it) == "recurve_bow" else "blade")] = true
	var n := 0
	for row: Array in [["blade", "wpn.blunt.club", {"name": "wooden waster", "tier": "iron"}], ["bow", "wpn.ranged.shortbow", {"name": "practice bow", "tier": "iron"}],
			["staff", "wpn.blunt.staff", {"name": "singed practice staff", "tier": "iron", "focus": true}],
			["throw", "wpn.thrown.javelin", {"name": "practice javelin", "tier": "iron"}], ["throw", "wpn.thrown.javelin", {"name": "practice javelin", "tier": "iron"}]]:
		if bool(have[row[0]]):
			continue
		var it := GearMaker.make(gear.ledger.data, String(row[1]), GearMaker.context(host.get("session"), 0, "poor", 900 + n), row[2])
		it.craft_spec[LOAN_KEY] = lender
		var r := gear.ledger.add_item(slot, it)
		gear.quick_add(int(r.get("item_id", 0)))
		n += 1
	if n > 0:
		_say("%s lends you what you lack for the lesson." % lender)
	return n


## The lender takes his arms back. Who held one of them has a weapon of his own in hand again, not bare hands.
func return_loans() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = return_loans_q39()
	ValleyLife.QE("valley_gear.return_loans", _qt)
	return _qr


func return_loans_q39() -> int:
	var n := 0
	var held_loan := gear != null and gear.in_hand() != null and gear.in_hand().craft_spec.has(LOAN_KEY)
	var lent: Array = gear.ledger.list_items(slot) if gear != null else []
	for h: Dictionary in (gear.heaps() if gear != null else []):          # what he threw or laid down goes back too
		lent.append_array(h["items"])
	lent = lent.filter(func(it: ItemModel) -> bool: return it.craft_spec.has(LOAN_KEY))
	for it: ItemModel in lent:
		held_loan = held_loan or (gear.in_hand() == null and gear.ledger.is_away(slot, it.item_id))      # it has just left his hand
		gear.ledger.remove_item(slot, it.item_id)
		n += 1
	if held_loan:
		var own := _own_weapon()
		if own != null:
			gear.equip(own.item_id)
	return n


## The weapon of his own he would reach for: the first on his quick keys, else the first in his pack that is whole.
func _own_weapon() -> ItemModel:
	var _qt := ValleyLife.QB()
	var _qr: ItemModel = _own_weapon_q39()
	ValleyLife.QE("valley_gear._own_weapon", _qt)
	return _qr


func _own_weapon_q39() -> ItemModel:
	var rows: Array[ItemModel] = []
	for c in range(1, ItemLedger.QUICK_CELLS + 1):
		rows.append(gear.item(int(gear.quick(c).get("item_id", 0))))
	rows.append_array(gear.ledger.list_items(slot))
	for it in rows:
		if it != null and GearCatalog.kind(it) == &"weapon" and not it.craft_spec.has(LOAN_KEY) \
				and String(it.condition.get("state", "sound")) != "broken" and not gear.ledger.is_away(slot, it.item_id):
			return it
	return null


## Struck from his hand: it lies at his feet until he takes it up again.
func disarmed() -> void:
	var _qt := ValleyLife.QB()
	disarmed_q39()
	ValleyLife.QE("valley_gear.disarmed", _qt)


func disarmed_q39() -> void:
	var it := gear.in_hand() if gear != null else null
	if it != null:
		drop(it.item_id)
		_say("Your %s is struck from your hand!" % it.display_name)


# ------------------------------------------------------------------------------------------- bodies, chests, shops

var _exchange: ExchangeWindow


func is_exchange_open() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_exchange_open_q39()
	ValleyLife.QE("valley_gear.is_exchange_open", _qt)
	return _qr


func is_exchange_open_q39() -> bool:
	return _exchange != null and is_instance_valid(_exchange) and not _exchange.is_queued_for_deletion()


## Goes through a fallen fighter's things: the search page, or (no screen: tests, soaks) everything at once.
func search_body(rec: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = search_body_q39(rec)
	ValleyLife.QE("valley_gear.search_body", _qt)
	return _qr


func search_body_q39(rec: Dictionary) -> Dictionary:
	var id := String(rec["id"])
	if not rec.get("body") is LootBody:
		rec["body"] = LootBody.of_drop(host.get("session"), rec)      # what is left on him stays with him
		(rec["body"] as LootBody).coin_cp = ValleyCompanionLife.loot_coin(host, slot, (rec["body"] as LootBody).coin_cp)   # X: Vespera's bond
	var b: LootBody = rec["body"]
	if DisplayServer.get_name() == "headless" or bool((host.get("session_config") as Dictionary).get("loot_without_page", false)):
		var r := b.take_all(slot)
		_done_with(id)
		r["kind"] = "loot_drop"
		_say("You take %s and %s." % [VoiceWords.money(int(r["coin_cp"])), VoiceWords.count(int(r["count"]), "thing")])
		sync(true, true)
		return r
	_open(ExchangeWindow.open_body(self, host.get("session"), slot, b, _text_scale()))
	_exchange.closed.connect(func() -> void:
		if b.empty():
			_done_with(id))
	return {"ok": true, "kind": "loot_drop", "opened": true}


func _done_with(id: String) -> void:
	var _qt := ValleyLife.QB()
	_done_with_q39(id)
	ValleyLife.QE("valley_gear._done_with", _qt)


func _done_with_q39(id: String) -> void:
	var ce: ValleyCombatEncounters = host.get("combat_encounters")
	if ce != null and is_instance_valid(ce):
		ce.pickup_loot_drop(id)


## A chest in the deep. What the player leaves in it stays in it, and it can be opened again.
func open_find(key: String, tier: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_find_q39(key, tier)
	ValleyLife.QE("valley_gear.open_find", _qt)
	return _qr


func open_find_q39(key: String, tier: int) -> Dictionary:
	return open_found("find.%s" % key, func() -> LootBody: return LootBody.dungeon_chest(host.get("session"), key, tier))


## Has this slot had the lid of that chest up before?
func has_found(id: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = has_found_q39(id)
	ValleyLife.QE("valley_gear.has_found", _qt)
	return _qr


func has_found_q39(id: String) -> bool:
	return gear != null and gear.active() and (gear.ledger.slot_state(slot)["containers"] as Dictionary).has(id)


## What this slot left in a chest it has opened.
func kept_in(id: String) -> Array[ItemModel]:
	var _qt := ValleyLife.QB()
	var _qr: Array[ItemModel] = kept_in_q39(id)
	ValleyLife.QE("valley_gear.kept_in", _qt)
	return _qr


func kept_in_q39(id: String) -> Array[ItemModel]:
	return gear.ledger.list_away(slot, id) if has_found(id) else ([] as Array[ItemModel])


func open_found(id: String, fill: Callable) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_found_q39(id, fill)
	ValleyLife.QE("valley_gear.open_found", _qt)
	return _qr


func open_found_q39(id: String, fill: Callable) -> Dictionary:
	var b := LootBody.found_chest(host.get("session"), slot, id, fill)
	if DisplayServer.get_name() == "headless" or bool((host.get("session_config") as Dictionary).get("loot_without_page", false)):
		return b.take_all(slot)
	_open(ExchangeWindow.open_body(self, host.get("session"), slot, b, _text_scale()))
	_exchange.closed.connect(func() -> void: b.take_purse(slot))
	return {"ok": true, "opened": true}


func open_shop(keeper: String, place := 0) -> ExchangeWindow:
	var _qt := ValleyLife.QB()
	var _qr: ExchangeWindow = open_shop_q39(keeper, place)
	ValleyLife.QE("valley_gear.open_shop", _qt)
	return _qr


func open_shop_q39(keeper: String, place := 0) -> ExchangeWindow:
	return _open(ExchangeWindow.open_shop(self, host.get("session"), slot, ItemTrade.open(host.get("session"), slot, keeper, place), _text_scale()))


func open_chest(place: int) -> ExchangeWindow:
	var _qt := ValleyLife.QB()
	var _qr: ExchangeWindow = open_chest_q39(place)
	ValleyLife.QE("valley_gear.open_chest", _qt)
	return _qr


func open_chest_q39(place: int) -> ExchangeWindow:
	return _open(ExchangeWindow.open_body(self, host.get("session"), slot, LootBody.home_chest(host.get("session"), slot, place), _text_scale()))


func _open(w: ExchangeWindow) -> ExchangeWindow:
	var _qt := ValleyLife.QB()
	var _qr: ExchangeWindow = _open_q39(w)
	ValleyLife.QE("valley_gear._open", _qt)
	return _qr


func _open_q39(w: ExchangeWindow) -> ExchangeWindow:
	if is_exchange_open():
		_exchange.close()
	_exchange = w
	w.closed.connect(func() -> void: host.call_deferred(&"sync_modal_input_state", true))
	host.call(&"sync_modal_input_state", true)
	return w


func _text_scale() -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _text_scale_q39()
	ValleyLife.QE("valley_gear._text_scale", _qt)
	return _qr


func _text_scale_q39() -> float:
	var h: Variant = host.get("hud")
	return float((h as Object).get("text_scale")) if h != null and is_instance_valid(h) and (h as Object).get("text_scale") != null else 1.0


# ------------------------------------------------------------------------------------------- on the ground

func drop(iid: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = drop_q39(iid)
	ValleyLife.QE("valley_gear.drop", _qt)
	return _qr


func drop_q39(iid: int) -> Dictionary:
	var actor: RigActor = host.get("player_actor")
	if actor == null or not is_instance_valid(actor) or gear == null:
		return {"ok": false}
	var at := actor.global_position + Vector3(sin(actor.face_yaw), 0.0, cos(actor.face_yaw)) * 0.8
	var heap := ""
	for h: Dictionary in gear.heaps():
		if _heap_at(h).distance_to(at) < 0.9 and (h["items"] as Array).size() < 12:
			heap = String(h["id"])
	var s: ValleySession = host.get("session")
	return gear.drop(iid, {"settlement": RealmRng.to_hex64(s.active_settlement_id) if s != null else "", "mm": [roundi(at.x * 1000.0), roundi(at.y * 1000.0), roundi(at.z * 1000.0)]}, heap)


var _flying := {}                   # heap id -> true: it is still in the air (or was thrown this moment)


## What is in his hand is thrown: it is his no longer, but it is not lost. From this moment it lies in a heap of its own at
## his feet (so a save in that second keeps it), and thrown_rests() lays it where it came down. "" = nothing to throw.
## The next like it in the pack comes to hand, on the same quick key.
func throw_in_hand() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = throw_in_hand_q39()
	ValleyLife.QE("valley_gear.throw_in_hand", _qt)
	return _qr


func throw_in_hand_q39() -> String:
	var it := gear.in_hand() if gear != null and gear.active() else null
	var actor: RigActor = host.get("player_actor")
	if it == null or actor == null:
		return ""
	var cell := gear.quick_cell_of(it.item_id)
	var r := gear.drop(it.item_id, _place(actor.global_position))
	if not bool(r.get("ok", false)):
		return ""
	var heap := String(r.get("container_id", ""))
	_flying[heap] = true
	var next := gear.next_alike(it)
	if next != null:
		if cell != 0:
			gear.set_quick(cell, {"kind": "item", "item_id": next.item_id})
		_next_in_hand = next.item_id
	return heap


var _next_in_hand := 0


func thrown_rests(heap: String, at: Vector3, turn: Basis, stuck: bool) -> void:
	var _qt := ValleyLife.QB()
	thrown_rests_q39(heap, at, turn, stuck)
	ValleyLife.QE("valley_gear.thrown_rests", _qt)


func thrown_rests_q39(heap: String, at: Vector3, turn: Basis, stuck: bool) -> void:
	_flying.erase(heap)
	if gear == null:
		return
	for it: ItemModel in gear.ledger.list_away(slot, heap):
		gear.take_up(it.item_id)
		var e := turn.get_euler()
		var place := _place(at)
		place["turn"] = [roundi(e.x * 1000.0), roundi(e.y * 1000.0), roundi(e.z * 1000.0)]
		place["stuck"] = stuck
		gear.drop(it.item_id, place)


## After a load: what lies where the ground has changed since is laid on the ground there is now (ValleyWorld.settled).
func settle_heaps(settled: Callable) -> void:
	var _qt := ValleyLife.QB()
	settle_heaps_q39(settled)
	ValleyLife.QE("valley_gear.settle_heaps", _qt)


func settle_heaps_q39(settled: Callable) -> void:
	if gear == null:
		return
	for h: Dictionary in gear.heaps():
		var at := _heap_at(h)
		if not at.is_finite():
			continue
		var to: Vector3 = settled.call(at)
		if to == at:
			continue
		var place: Dictionary = (h["place"] as Dictionary).duplicate(true)
		place["mm"] = _place(to)["mm"]
		for it: ItemModel in h["items"]:         # all up first: a heap keeps the place it was begun at
			gear.take_up(it.item_id)
		for it: ItemModel in h["items"]:
			gear.drop(it.item_id, place, String(h["id"]))


func _place(at: Vector3) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _place_q39(at)
	ValleyLife.QE("valley_gear._place", _qt)
	return _qr


func _place_q39(at: Vector3) -> Dictionary:
	var s: ValleySession = host.get("session")
	return {"settlement": RealmRng.to_hex64(s.active_settlement_id) if s != null else "", "mm": [roundi(at.x * 1000.0), roundi(at.y * 1000.0), roundi(at.z * 1000.0)]}


static func _heap_at(h: Dictionary) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _heap_at_q39(h)
	ValleyLife.QE("valley_gear._heap_at", _qt)
	return _qr


static func _heap_at_q39(h: Dictionary) -> Vector3:
	var mm: Variant = (h.get("place", {}) as Dictionary).get("mm", [])
	return Vector3(float(mm[0]), float(mm[1]), float(mm[2])) / 1000.0 if mm is Array and (mm as Array).size() == 3 else Vector3(INF, 0.0, 0.0)


func heap_near(pos: Vector3) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = heap_near_q39(pos)
	ValleyLife.QE("valley_gear.heap_near", _qt)
	return _qr


func heap_near_q39(pos: Vector3) -> Dictionary:
	var best := {}
	var best_d := HEAP_REACH_M
	for h: Dictionary in (gear.heaps() if gear != null else []):
		if _flying.has(String(h["id"])):
			continue
		var d := _heap_at(h).distance_to(pos)
		if d < best_d:
			best_d = d
			best = h
	return best


## What the interact key could use here: a heap of his own things, his chest by the inn's door.
func candidates(pos: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = candidates_q39(pos)
	ValleyLife.QE("valley_gear.candidates", _qt)
	return _qr


func candidates_q39(pos: Vector3) -> Array:
	var out: Array = []
	var h := candidate(pos)
	if not h.is_empty():
		out.append(h)
	_stand_chest()
	if _chest_pos.is_finite() and _chest_pos.distance_to(pos) < HEAP_REACH_M:
		out.append({"id": "home_chest", "kind": "home_chest", "pos": Vector3(_chest_pos.x, pos.y, _chest_pos.z), "reach": HEAP_REACH_M, "fixed": true})
	return out


## The guests' chest stands by the Flagon's door, against the wall: what a player leaves in it stays for him.
func _stand_chest() -> void:
	var _qt := ValleyLife.QB()
	_stand_chest_q39()
	ValleyLife.QE("valley_gear._stand_chest", _qt)


func _stand_chest_q39() -> void:
	if _chest_pos.is_finite():
		return
	var e: Dictionary = FlagonDoor.of(host).entry()
	if not e.get("outside") is Vector3:
		return
	var out_dir: Vector3 = e.get("out_dir", Vector3.FORWARD)
	var side := out_dir.cross(Vector3.UP).normalized()
	_chest_pos = (e["outside"] as Vector3) + side * CHEST_SIDE_M - out_dir * CHEST_BACK_M
	var world: Node3D = host.get("world")
	if DisplayServer.get_name() == "headless" or world == null:
		return
	var n := chest_mesh()
	n.name = "GuestChest"
	world.add_child(n)
	n.global_position = _chest_pos
	n.rotation.y = atan2(out_dir.x, out_dir.z)


## An oak chest with iron bands, its front to +Z, 0.9 m wide.
static func chest_mesh() -> MeshInstance3D:
	var _qt := ValleyLife.QB()
	var _qr: MeshInstance3D = chest_mesh_q39()
	ValleyLife.QE("valley_gear.chest_mesh", _qt)
	return _qr


static func chest_mesh_q39() -> MeshInstance3D:
	var size := Vector3i(28, 18, 17)
	var vol := VoxelVolume.new()
	var pal := VoxelPalette.new(&"people")
	GearLayers.register_groups(pal)
	vol.create(size)
	pal.apply_to(vol)
	var oak: Array = pal.groups[&"gear_hide"]
	var dark: Array = pal.groups[&"gear_leather"]
	var iron: Array = pal.groups[&"gear_iron"]
	for z in size.z:
		for y in size.y:
			for x in size.x:
				var lid := y >= 11
				if lid:                          # a barrel lid
					var r := Vector2((z - 8.0) / 8.4, (y - 11.0) / 6.6).length()
					if r > 1.0 or y == 11 and (z == 0 or z == size.z - 1):
						continue
				elif y == 0 and x > 2 and x < 25 and z > 2 and z < 14:
					continue                     # it stands on its feet
				var c := int(oak[(y / 3 + (x / 9)) % 3])
				if y % 4 == 3 and not lid:
					c = int(dark[1])
				if x in [3, 4, 23, 24]:
					c = int(iron[2 if (y + z) % 5 else 1])
				if y == 10:
					c = int(dark[2])
				if z == size.z - 1 and absi(x * 2 - 27) <= 3 and y >= 8 and y <= 12:
					c = int(iron[0 if y != 10 else 3])
				vol.set_voxel(x, y, z, c)
	var m := MeshInstance3D.new()
	m.mesh = vol.build_mesh(Vector2i.ZERO, Vector2i(size.x, size.z), 1.0 / 32.0, Vector3(-size.x * 0.5, 0.0, -size.z * 0.5))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.9
	m.material_override = mat
	return m


func candidate(pos: Vector3) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = candidate_q39(pos)
	ValleyLife.QE("valley_gear.candidate", _qt)
	return _qr


func candidate_q39(pos: Vector3) -> Dictionary:
	var h := heap_near(pos)
	if h.is_empty() or (h["items"] as Array).is_empty():
		return {}
	var items: Array = h["items"]
	var words := (items[0] as ItemModel).display_name if items.size() == 1 else "your things"
	var at := _heap_at(h)
	return {"id": "heap:" + String(h["id"]), "kind": "gear_heap", "ref": String(h["id"]), "pos": Vector3(at.x, pos.y, at.z),
		"reach": HEAP_REACH_M, "fixed": true, "name": words}


func take_heap(heap_id: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = take_heap_q39(heap_id)
	ValleyLife.QE("valley_gear.take_heap", _qt)
	return _qr


func take_heap_q39(heap_id: String) -> int:
	var n := 0
	for it: ItemModel in gear.ledger.list_away(slot, heap_id):
		if bool(gear.take_up(it.item_id).get("ok", false)):
			n += 1
			if GearCatalog.kind(it) == &"weapon" and gear.in_hand() == null:
				gear.equip(it.item_id)
	if n > 0:
		_say("You take up %s." % ("it" if n == 1 else "your things"))
	return n


## Dropped things lie where they fell, drawn with their own models; cloth and small things as a tied bundle.
func _sync_heaps() -> void:
	var _qt := ValleyLife.QB()
	_sync_heaps_q39()
	ValleyLife.QE("valley_gear._sync_heaps", _qt)


func _sync_heaps_q39() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var world: Node3D = host.get("world")
	if world == null or not is_instance_valid(world):
		return
	var seen := {}
	for h: Dictionary in gear.heaps():
		var id := String(h["id"])
		var sig := ",".join((h["items"] as Array).map(func(it: ItemModel) -> String: return str(it.item_id)))
		if _flying.has(id):
			continue
		seen[id] = true
		var old: Node3D = _heap_nodes.get(id, null)
		if old != null and is_instance_valid(old) and String(old.get_meta(&"sig", "")) == sig:
			continue
		if old != null and is_instance_valid(old):
			old.queue_free()
		var n := heap_node(h["items"]) if not (h["place"] as Dictionary).has("turn") else thrown_node(h["items"], h["place"])
		n.set_meta(&"sig", sig)
		world.add_child(n)
		n.global_position = _heap_at(h)
		_heap_nodes[id] = n
	for id: String in _heap_nodes.keys():
		if not seen.has(id):
			if is_instance_valid(_heap_nodes[id]):
				(_heap_nodes[id] as Node3D).queue_free()
			_heap_nodes.erase(id)


## A thrown thing as it came down: standing where it stuck, else flat on its side.
static func thrown_node(items: Array, place: Dictionary) -> Node3D:
	var _qt := ValleyLife.QB()
	var _qr: Node3D = thrown_node_q39(items, place)
	ValleyLife.QE("valley_gear.thrown_node", _qt)
	return _qr


static func thrown_node_q39(items: Array, place: Dictionary) -> Node3D:
	if items.size() != 1:
		return heap_node(items)
	var v := GearCatalog.weapon_view(items[0])
	var n := Throwing.flying(String(v["model"]), String(v["material_tier"]))
	var t: Array = place["turn"]
	n.basis = Basis.from_euler(Vector3(float(t[0]), float(t[1]), float(t[2])) / 1000.0)
	var root := Node3D.new()
	root.name = "ThrownThing"
	root.add_child(n)
	return root


## Things laid on the ground: weapons and shields flat on their sides, each a little turned from the last.
static func heap_node(items: Array) -> Node3D:
	var _qt := ValleyLife.QB()
	var _qr: Node3D = heap_node_q39(items)
	ValleyLife.QE("valley_gear.heap_node", _qt)
	return _qr


static func heap_node_q39(items: Array) -> Node3D:
	var root := Node3D.new()
	root.name = "DroppedThings"
	var loose := 0
	var laid := 0
	var boards := 0
	for i in items.size():
		var it: ItemModel = items[i]
		var n: Node3D = null
		match GearCatalog.kind(it):
			&"weapon":
				var v := GearCatalog.weapon_view(it)
				if String(v["archetype"]) != WeaponLoadoutController.UNARMED:
					n = WeaponMeshFactory.build_item(String(v["model"]), String(v["archetype"]), String(v["material_tier"]))
			&"shield":
				n = WeaponMeshFactory.build_shield_item(it.base_id, WeaponMeshFactory.map_shield_id_to_kind(it.base_id), GearCatalog.tier_of(it))
		if n == null:
			loose += 1
			continue
		var flat := Basis(Vector3.RIGHT, PI * 0.5) if GearCatalog.kind(it) == &"weapon" else Basis(Vector3.RIGHT, -PI * 0.5)
		if GearCatalog.kind(it) == &"weapon":
			flat = flat * Basis(Vector3.UP, PI * 0.5)       # the flat of the blade on the grass
		# Side by side, each to be seen: shields behind, weapons in a loose row in front of them.
		var turn := Basis(Vector3.UP, float(posmod(it.look_seed, 100)) * 0.006 - 0.3)
		var at := Vector3(0.0, 0.035, 0.0)
		if GearCatalog.kind(it) == &"weapon":
			at = Vector3(0.34 + 0.2 * float(laid), 0.035, 0.05 * float(laid % 2))
			laid += 1
		else:
			at = Vector3(-0.3, 0.035 + 0.1 * float(boards), 0.0)
			boards += 1
		n.transform = Transform3D(turn * flat, at)
		root.add_child(n)
	if loose > 0:
		root.add_child(bundle_mesh())
	return root


static func bundle_mesh() -> MeshInstance3D:
	var _qt := ValleyLife.QB()
	var _qr: MeshInstance3D = bundle_mesh_q39()
	ValleyLife.QE("valley_gear.bundle_mesh", _qt)
	return _qr


static func bundle_mesh_q39() -> MeshInstance3D:
	var vol := VoxelVolume.new()
	var pal := VoxelPalette.new(&"people")
	GearLayers.register_groups(pal)
	vol.create(Vector3i(8, 6, 7))
	pal.apply_to(vol)
	var cloth: Array = pal.groups[&"gear_undyed"]
	var cord: Array = pal.groups[&"gear_leather"]
	for z in 7:
		for y in 6:
			for x in 8:
				var d := Vector3((x - 3.5) / 3.6, (y - 2.0) / 2.6, (z - 3.0) / 3.2).length()
				if y == 5:
					if absi(x * 2 - 7) <= 1 and absi(z - 3) <= 1:
						vol.set_voxel(x, y, z, int(cloth[0]))
				elif d <= 1.0:
					vol.set_voxel(x, y, z, int(cord[1]) if y == 4 or x == 3 else int(cloth[(x + z) % 3]))
	var m := MeshInstance3D.new()
	m.name = "Bundle"
	m.mesh = vol.build_mesh(Vector2i.ZERO, Vector2i(8, 7), 1.0 / 24.0, Vector3(-4.0, 0.0, -3.5))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	m.material_override = mat
	return m
