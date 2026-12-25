extends SceneTree
## A loading card lets go of what was pressed while it was up, and of nothing else.
##   CK1  the key he held before the card and still holds is held when it goes (a rider rides on after a hold on the road)
##   CK2  a key pressed while the card was up is let go
##   CK3  a key held before and let go under the card stays up
##   CK4  a second raise of a card that is up already forgets nothing of the first
##   godot --headless --path game --script res://tests/ui/test_card_keeps_keys.gd

var fails := 0


func _initialize() -> void:
	_go.call_deferred()


func _ok(id: String, good: bool, what: String) -> void:
	print("%s %s %s" % ["PASS" if good else "FAIL", id, what])
	fails += int(not good)


func _go() -> void:
	var veil := (load("res://ui/loading_veil.gd") as GDScript).new() as CanvasLayer
	veil.set(&"sweep_on_lower", false)
	root.add_child(veil)
	await process_frame
	for act: StringName in [&"move_forward", &"sprint", &"attack"]:      # the game's binder names them; here nobody has
		if not InputMap.has_action(act):
			InputMap.add_action(act)
	for again: bool in [false, true]:
		Input.action_press(&"move_forward")
		Input.action_press(&"sprint")
		veil.call(&"raise", "The Way Ahead")
		await process_frame
		Input.action_press(&"attack")
		_ok("CK0", Input.is_action_pressed(&"move_forward") and Input.is_action_pressed(&"sprint") and Input.is_action_pressed(&"attack"), "all three are down under the card")
		Input.action_release(&"sprint")
		if again:
			veil.call(&"raise", "The Way Ahead")
		await process_frame
		await veil.call(&"lower", 1)
		var id := "CK4" if again else "CK1"
		_ok(id, Input.is_action_pressed(&"move_forward"), "held before the card and still held: he goes on")
		_ok("CK4" if again else "CK2", not Input.is_action_pressed(&"attack"), "pressed under the card: let go")
		_ok("CK4" if again else "CK3", not Input.is_action_pressed(&"sprint"), "let go under the card: stays up")
		Input.action_release(&"move_forward")
	print("card_keeps_keys: %d failed" % fails)
	quit(fails)
