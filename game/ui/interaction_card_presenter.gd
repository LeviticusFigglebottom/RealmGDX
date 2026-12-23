class_name InteractionCardPresenter
extends Node
## Puts one world system's question on the shared right-side interaction card (res://ui/interaction_card.gd).
##
## A station, a road encounter, a wilderness site and the waystone each own one presenter. When the scene's
## WorldHudOrchestrator is bound the presenter shows through the orchestrator's single card (so the HUD hides, the
## cursor frees and Esc closes it as for every other window of that slot). With no orchestrator (a system run on
## its own in a test or a tool) it hosts a card of its own on a CanvasLayer.
##
##     var card := InteractionCardPresenter.new()
##     add_child(card)
##     card.bind(orchestrator, slot)
##     card.choice_selected.connect(_on_choice)
##     card.dismissed.connect(_on_left)
##     card.present({title = ..., body = ..., choices = [...]})
##
## Per-instance, per player slot; no singletons. The cursor goes through MouseCaptureOwner.

signal choice_selected(id: String)
## The player left the card, or another system took it over.
signal dismissed

const CardT := preload("res://ui/interaction_card.gd")
const FALLBACK_LAYER := 28

var player_slot: int = 0
var _orch: Object = null
var _own_layer: CanvasLayer = null
var _own_card: Control = null
var _open: bool = false
var _ids: Array[String] = []     # the choices this presenter's card has


func _exit_tree() -> void:
	if _open:
		_open = false
		if _uses_orchestrator() and _orch.get(&"interaction_card_owner") == self:
			_orch.call(&"close_interaction_card")
		elif _own_card != null:
			MouseCaptureOwner.hold(self, &"interaction_card", false, player_slot)


func bind(orchestrator: Object, slot: int = 0) -> void:
	player_slot = slot
	if orchestrator == _orch:
		return
	_disconnect_orch()
	_orch = orchestrator if (orchestrator != null and is_instance_valid(orchestrator) and orchestrator.has_method(&"open_interaction_card")) else null
	if _orch != null:
		_orch.connect(&"interaction_card_choice", _on_orch_choice)
		_orch.connect(&"interaction_card_toggled", _on_orch_toggled)
		if _orch.has_signal(&"interaction_card_owner_changed"):
			_orch.connect(&"interaction_card_owner_changed", _on_orch_owner_changed)


func _disconnect_orch() -> void:
	if _orch == null or not is_instance_valid(_orch):
		_orch = null
		return
	for pair: Array in [[&"interaction_card_choice", _on_orch_choice], [&"interaction_card_toggled", _on_orch_toggled], [&"interaction_card_owner_changed", _on_orch_owner_changed]]:
		if _orch.has_signal(pair[0]) and _orch.is_connected(pair[0], pair[1]):
			_orch.disconnect(pair[0], pair[1])
	_orch = null


func _uses_orchestrator() -> bool:
	return _orch != null and is_instance_valid(_orch)


## Shows `spec` (see InteractionCard.configure_card). Calling it again while open refreshes the card in place.
func present(spec: Dictionary) -> Dictionary:
	_ids.clear()
	for ch: Variant in (spec.get("choices", []) as Array):
		if ch is Dictionary:
			_ids.append(String((ch as Dictionary).get("id", "")))
	if _uses_orchestrator():
		var with_owner := spec.duplicate()
		with_owner["owner"] = self
		var res: Dictionary = _orch.call(&"open_interaction_card", with_owner)
		_open = bool(res.get("ok", false))
		return res
	_ensure_own_card()
	_own_card.call(&"configure_card", spec)
	_own_card.call(&"open")
	if not _open:
		MouseCaptureOwner.hold(self, &"interaction_card", true, player_slot)
	_open = true
	return {"ok": true, "open": true, "rect": _own_card.call(&"card_rect")}


func dismiss() -> void:
	if not _open:
		return
	_open = false
	if _uses_orchestrator():
		if _orch.get(&"interaction_card_owner") == self:
			_orch.call(&"close_interaction_card")
	elif _own_card != null and is_instance_valid(_own_card):
		_own_card.call(&"close")
		MouseCaptureOwner.hold(self, &"interaction_card", false, player_slot)


func is_open() -> bool:
	return _open


## The card being shown on (the orchestrator's, or this presenter's own). Null before the first `present`.
func card() -> Control:
	if _uses_orchestrator():
		return _orch.get(&"interaction_card") as Control
	return _own_card


func choice_button_at(index: int) -> Button:
	var c := card()
	return c.call(&"choice_button_at", index) as Button if (c != null and is_instance_valid(c)) else null


func rect() -> Rect2:
	var c := card()
	return c.call(&"card_rect") as Rect2 if (c != null and is_instance_valid(c) and _open) else Rect2()


func is_upright() -> bool:
	var c := card()
	return c == null or not is_instance_valid(c) or _subtree_upright(c)


static func _subtree_upright(node: Node) -> bool:
	if node is Control and not is_zero_approx((node as Control).rotation):
		return false
	for ch in node.get_children():
		if not _subtree_upright(ch):
			return false
	return true


func _ensure_own_card() -> void:
	if _own_card != null and is_instance_valid(_own_card):
		return
	_own_layer = CanvasLayer.new()
	_own_layer.name = "InteractionCardLayer"
	_own_layer.layer = FALLBACK_LAYER
	add_child(_own_layer)
	_own_card = CardT.new()
	_own_layer.add_child(_own_card)
	_own_card.connect(&"choice_selected", func(id: String) -> void:
		if _open:
			choice_selected.emit(id))
	_own_card.connect(&"dismissed", func() -> void:
		if _open:
			_open = false
			MouseCaptureOwner.hold(self, &"interaction_card", false, player_slot)
			dismissed.emit())


func _on_orch_choice(slot: int, id: String) -> void:
	# One press reaches every presenter in turn. When the answer to it opened another's card (a courthouse's row brings up the
	# court), that one was open by the time the same press came to it, and took "go before the court" for a plea.
	if _open and slot == player_slot and _orch.get(&"interaction_card_owner") == self and (_ids.has(id) or _ids.is_empty() or id == "leave"):
		choice_selected.emit(id)


func _on_orch_toggled(slot: int, is_open_now: bool) -> void:
	if _open and slot == player_slot and not is_open_now:
		_open = false
		dismissed.emit()


func _on_orch_owner_changed(slot: int, previous_owner: Object, _new_owner: Object) -> void:
	if _open and slot == player_slot and previous_owner == self:
		_open = false
		dismissed.emit()
