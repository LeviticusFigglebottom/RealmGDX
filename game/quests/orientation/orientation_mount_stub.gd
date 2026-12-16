class_name OrientationMountStub
extends Node
## Stand-in for prod-mount's ValleyMounts until `claude/cloud-prod-mount` merges (docs/slice/prod-quest/MOUNT_HOOKS.md).
## Same signals and calls as prod-mount's QUEST_HOOKS.md, so the orientation has one code path. No horse model and
## no riding: walking into Harrow's Stable's yard (its stand-in anchor) opens the shared interaction card with "Buy
## Bramble", the quest's earn choice, and "Saddle Bramble" once she is yours (a mounted flag, nothing more). It saves
## nothing of its own: ValleyOrientation gives the horse back after a load when the line says she was won.
## Delete this file (and its .uid) when prod-mount merges; nothing else references it. Per player slot.

signal mount_acquired(slot: int, horse_id: String, how: String)
signal mounted(slot: int, horse_id: String)
signal dismounted(slot: int, horse_id: String)
signal quest_offer_taken(slot: int, horse_id: String)

const NODE_NAME := "OrientationMountStub"
const HORSE_ID := "bramble"
const HORSE_NAME := "Bramble"
const PRICE_CP := 150
## Stand-in use point: the paddock behind Ser Aldric's yard (world metres; the ground height is filled in).
const ANCHOR_XZ := Vector2(44.0, 10.0)
const CARD_REACH_M := 3.0

var host: Node = null
var _owned: Dictionary = {}          # slot -> true
var _riding: Dictionary = {}         # slot -> true
var _offer: Dictionary = {}          # slot -> text of the quest's earn choice
var _card: InteractionCardPresenter = null
var _card_slot := -1
var _was_near := false


static func of(valley: Node) -> OrientationMountStub:
	var n := valley.get_node_or_null(NODE_NAME)
	if n is OrientationMountStub:
		return n as OrientationMountStub
	var m := OrientationMountStub.new()
	m.name = NODE_NAME
	m.host = valley
	valley.add_child(m)
	return m


func _session() -> Object:
	return host.get(&"session") as Object if host != null else null


func owns_horse(slot: int) -> bool:
	return _owned.has(slot)


func is_mounted(slot: int) -> bool:
	return _riding.has(slot)


func price_cp(_horse_id: String = HORSE_ID) -> int:
	return PRICE_CP


func stable_anchor() -> Vector3:
	var w: Variant = host.get(&"world") if host != null else null
	var y := 0.0
	if w != null and is_instance_valid(w) and (w as Object).get(&"landscape") != null:
		y = float((w as Object).get(&"landscape").call(&"ground_y_at", ANCHOR_XZ.x, ANCHOR_XZ.y))
	return Vector3(ANCHOR_XZ.x, y, ANCHOR_XZ.y)


func stablemaster_pos() -> Vector3:
	return stable_anchor()


func horse_state(slot: int) -> Dictionary:
	return {"owned": owns_horse(slot), "horse_id": HORSE_ID if owns_horse(slot) else "", "name": HORSE_NAME,
		"state": ("ridden" if is_mounted(slot) else "stabled") if owns_horse(slot) else "none"}


func set_quest_offer(slot: int, enabled: bool, text: String = "") -> void:
	if enabled:
		_offer[slot] = text
	else:
		_offer.erase(slot)


func grant_horse(slot: int, horse_id: String = HORSE_ID, how: String = "earned") -> Dictionary:
	if _owned.has(slot):
		return {"ok": true, "horse_id": horse_id, "error": "already_owned"}
	_owned[slot] = true
	mount_acquired.emit(slot, horse_id, how)
	return {"ok": true, "horse_id": horse_id, "error": ""}


func buy_horse(slot: int, horse_id: String = HORSE_ID) -> Dictionary:
	if _owned.has(slot):
		return {"ok": false, "error": "already_owned"}
	var s := _session()
	if s == null:
		return {"ok": false, "error": "no session"}
	var purse: Object = s.get(&"purse")
	var have := int(purse.call(&"coin", slot)) if purse != null else -1
	if have < PRICE_CP:
		return {"ok": false, "error": "short", "purse": have}
	(s.get(&"surfaces") as Object).call(&"credit_coin", slot, -PRICE_CP)
	purse.call(&"reconcile", slot)
	if s.get(&"deeds") != null and (s.get(&"deeds") as Object).has_method(&"reconcile_purse"):
		(s.get(&"deeds") as Object).call(&"reconcile_purse", slot)
	_owned[slot] = true
	mount_acquired.emit(slot, horse_id, "bought")
	return {"ok": true, "paid": PRICE_CP, "purse": int(purse.call(&"coin", slot)), "error": ""}


func saddle(slot: int) -> bool:
	if not _owned.has(slot) or _riding.has(slot):
		return false
	_riding[slot] = true
	mounted.emit(slot, HORSE_ID)
	return true


func dismount(slot: int) -> bool:
	if not _riding.erase(slot):
		return false
	dismounted.emit(slot, HORSE_ID)
	return true


# ------------------------------------------------------------------ the stand-in stable card

func _process(_dt: float) -> void:
	if host == null or not bool(host.get(&"_ready_done")):
		return
	var pa: Variant = host.get(&"player_actor")
	if pa == null or not is_instance_valid(pa):
		return
	var slot := int(host.get(&"local_slot"))
	var p: Vector3 = (pa as Node3D).global_position
	var near := Vector2(p.x - ANCHOR_XZ.x, p.z - ANCHOR_XZ.y).length() <= CARD_REACH_M
	if near and not _was_near:
		open_card(slot)
	elif not near and _was_near and _card != null and _card.is_open():
		_card.dismiss()
	_was_near = near


func open_card(slot: int) -> Dictionary:
	if _card == null:
		_card = InteractionCardPresenter.new()
		_card.name = "StableCard"
		add_child(_card)
		_card.choice_selected.connect(_on_choice)
	_card.bind(host.get(&"hud_orchestrator") as Object, slot)
	_card_slot = slot
	var choices: Array = []
	if not owns_horse(slot):
		var s := _session()
		var have := int((s.get(&"purse") as Object).call(&"coin", slot)) if s != null and s.get(&"purse") != null else 0
		choices.append({"id": "buy", "text": "Buy Bramble (%d coppers)" % PRICE_CP, "enabled": have >= PRICE_CP,
			"hint": "Maud counts it twice." if have >= PRICE_CP else "Your purse holds %d coppers." % have})
		if _offer.has(slot):
			choices.append({"id": "earn", "text": String(_offer[slot]) if String(_offer[slot]) != "" else "Ask Maud how a stranger might earn her",
				"enabled": true, "hint": "Maud has heard what happened on the crag."})
	elif not is_mounted(slot):
		choices.append({"id": "saddle", "text": "Saddle Bramble", "enabled": true, "hint": "Maud leads her out beside you."})
	choices.append({"id": "leave", "text": "Leave", "enabled": true})
	var body := "Maud Harrow's stable smells of hay and liniment. A bay mare with a white blaze watches you over the half-door." \
		if not owns_horse(slot) else "Bramble shifts in her stall and blows at your sleeve."
	return _card.present({"title": "Harrow's Stable", "subtitle": "Maud Harrow, stablemaster", "body": body,
		"choices": choices, "show_hints": true, "realm_material": "forge_iron"})


func _on_choice(id: String) -> void:
	var slot := _card_slot
	match id:
		"buy":
			buy_horse(slot)
		"earn":
			quest_offer_taken.emit(slot, HORSE_ID)
		"saddle":
			saddle(slot)
	if _card != null:
		_card.dismiss()
