extends SceneTree
## Prints the dungeon's door anchors and the inn-related anchors (integrator tool).
func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var d: Node = load("res://scenes/dungeon/dungeon.tscn").instantiate()
	root.add_child(d)
	await process_frame
	var a: Dictionary = d.builder.anchors
	for door in a.doors:
		print("door ", door.hinge, " along ", door.along, " out ", door.out, " w ", door.w, " h ", door.h, " n ", door.get("number", 0), " ", door.get("style", ""), " locked ", door.get("locked", false), " open ", door.get("open", false))
	print("innkeeper ", a.innkeeper)
	print("keys ", a.keys())
	for k in ["patrons", "skeletons", "hearth", "lamps"]:
		var v = a.get(k, [])
		print(k, " n=", v.size())
		for e in v.slice(0, 12):
			print("   ", e)
	quit()
