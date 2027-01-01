extends RefCounted
## Puts an older system's modal on the shared interaction card (res://ui/interaction_card.gd), so an inn table, a hamlet
## stall and a vault mechanism are asked about in the same place, type and material as every station in the valley.
## The system keeps its own panel (its state, its buttons, its tests); while the card is up that panel is not drawn.
##
##   ModalCard.present(_modal_layer, _modal_panel, {title, body, facts, notice, choices}, on_choice, on_leave)
##
## `on_choice` is called with the choice id, `on_leave` when the player steps away. Headless runs keep the old panel
## unless `force` is set (test_modal_card.gd): their tests read it. Per parent; no singletons, no player state.

const InteractionCardT := preload("res://ui/interaction_card.gd")
const PlayerText := preload("res://ui/kit/player_text.gd")
const NODE_NAME := "ModalCard"

static var force := false


static func active() -> bool:
	return force or DisplayServer.get_name() != "headless"


static func of(parent: Node) -> Control:
	return parent.get_node_or_null(NODE_NAME) as Control if parent != null else null


static func present(parent: Node, old_panel: Control, spec: Dictionary, on_choice: Callable, on_leave: Callable) -> void:
	if parent == null or not active():
		return
	var card := of(parent)
	if card == null:
		card = InteractionCardT.new()
		parent.add_child(card)
		card.name = NODE_NAME
		card.choice_selected.connect(func(id: String) -> void: on_choice.call(id))
		card.dismissed.connect(func() -> void: on_leave.call())
		parent.connect(&"visibility_changed", _follow.bind(parent, card))
	if old_panel != null:
		old_panel.visible = false
		for sib: Node in parent.get_children():
			if sib is ColorRect:                 # the old panel's own dimmer; the card brings its scrim
				(sib as ColorRect).visible = false
	var s := spec.duplicate(true)
	s["show_hints"] = true
	if not s.has("realm_material"):
		s["realm_material"] = "manuscript"
	s["text_scale"] = PlayerText.of(parent)       # the player's text size, in the hamlet, the inn and the Vault too
	card.call(&"configure_card", s)
	_follow(parent, card)


## The card is up exactly while its parent is shown (a hidden card must not answer the back key).
static func _follow(parent: Node, card: Control) -> void:
	if not is_instance_valid(card):
		return
	var on: bool = bool(parent.get(&"visible"))
	if on and not card.visible:
		card.call(&"open")
	elif not on and card.visible:
		card.call(&"close")


## "1. Read the bills" -> "Read the bills": the card numbers its rows itself.
static func unnumbered(text: String) -> String:
	return RegEx.create_from_string("^\\s*\\d+[.)]\\s*").sub(text, "")


## "Broadsword: 62%\nBowstring: waxed" as facts [{k, v}]; a line without a colon keeps an empty key.
static func facts_of(text: String) -> Array:
	var out: Array = []
	for ln: String in text.split("\n", false):
		var at := ln.find(": ")
		if at > 0 and at < 28:
			out.append({"k": ln.left(at), "v": ln.substr(at + 2)})
		elif ln.strip_edges() != "":
			out.append({"k": "", "v": ln.strip_edges()})
	return out
