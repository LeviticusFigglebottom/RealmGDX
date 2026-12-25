class_name ThemeKeyGate
extends Node
## The input actions the active theme's world answers (B5, generic). A theme with a town of its own lists them in
## `structures/town.json` "keys" (ThemeTown.answers_key); a press that means only actions it does not list goes no
## further, so a page or a verb nobody has made right for the theme does not open by accident. Everything passes while
## the theme lists none (the default theme), and nothing is mounted then. Reads InputMap actions only: re-bound keys and
## the pad follow. Presses are taken in _input, before any page or system reads them.

const NODE_NAME := "ThemeKeyGate"
## Tests only (the planted fault): true lets every key through.
static var planted_open := false

var stopped: Array[StringName] = []     # the actions stopped this session, newest last (tests read it)


static func mount(valley: Node) -> ThemeKeyGate:
	if valley == null or not (ThemeTown.doc().get("keys") is Array):
		return null
	var n := valley.get_node_or_null(NODE_NAME)
	if n is ThemeKeyGate:
		return n as ThemeKeyGate
	var g := ThemeKeyGate.new()
	g.name = NODE_NAME
	valley.add_child(g)
	return g


func _input(event: InputEvent) -> void:
	if planted_open or not event.is_pressed() or event is InputEventMouseMotion:
		return
	var other: StringName = &""
	for a: StringName in InputMap.get_actions():
		if event.is_action(a, true):
			if ThemeTown.answers_key(String(a)):
				return
			other = a
	if other != &"":
		if stopped.size() < 64:
			stopped.append(other)
		get_viewport().set_input_as_handled()
