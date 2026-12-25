extends SceneTree
## Writes the shipped blueprints' proofs (RoomBlueprints.SUMS_SUB): validates every blueprint in full and keeps the digest
## of each that passed. Run it after changing a blueprint, a prop or data/dungeons/play_space.json (test_room_blueprints
## says when it is stale). About a minute.
##   godot --headless --path game --script res://world/dungeons/tools/write_blueprint_sums.gd


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var sums := RoomBlueprints.prove_all()
	var path := ProjectSettings.globalize_path(DataRoot.path(ThemeData.rel(RoomBlueprints.SUMS_SUB)))
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		printerr("cannot write %s" % path)
		quit(1)
		return
	f.store_string(JSON.stringify({"format": "realm-blueprint-sums", "schema_version": 1,
		"doc": "Digests of the room blueprints that passed RoomBlueprints.validate with their props and the play space. Written by game/world/dungeons/tools/write_blueprint_sums.gd; never edit by hand.", "sums": sums}, " ", false) + "\n")
	f.close()
	print("wrote %d proofs" % sums.size())
	quit(0)
