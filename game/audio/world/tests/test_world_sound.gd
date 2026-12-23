extends SceneTree
## WorldSound and SoundFacts: the rays tell a room from a field, the layers are called, a manifest beside sounds.json is
## taken in without touching the pinned catalogue.  godot --headless --path game --script res://audio/world/tests/test_world_sound.gd

var _fails := 0
var _n := 0


func _check(ok: bool, what: String) -> void:
	_n += 1
	if not ok:
		_fails += 1
		print("FAIL ", what)


class Host extends Node3D:                 # as much of LivingValley as SoundFacts asks for
	var player_actor: Node3D = null
	var _in_dungeon := false
	var _last_near_hearth := false
	func _wild_foes() -> Object: return null
	func site_dungeon_slot_here() -> int: return -1


class Layer extends Node:
	var ticks := 0
	func setup(_ws: WorldSound) -> void: pass
	func tick(_dt: float, _f: SoundFacts) -> void: ticks += 1


func _wall(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	b.position = at
	return b


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var host := Host.new()
	root.add_child(host)
	var body := Node3D.new()
	host.add_child(body)
	host.player_actor = body
	for w: Array in [[Vector3(3, 2, 0), Vector3(0.4, 4, 6)], [Vector3(-3, 2, 0), Vector3(0.4, 4, 6)], [Vector3(0, 2, 3), Vector3(6, 4, 0.4)],
			[Vector3(0, 2, -3), Vector3(6, 4, 0.4)], [Vector3(0, 4.2, 0), Vector3(6.4, 0.4, 6.4)]]:
		host.add_child(_wall(w[0], w[1]))
	await physics_frame
	await physics_frame
	var f := SoundFacts.new(0)
	for k in 5:
		f.read(host, 0.2)
	_check(f.roof > 0.9 and f.walls > 0.9 and f.place == SoundFacts.INSIDE and f.room_m < 6.0, "a closed room is inside: %s" % f.row())
	body.position = Vector3(200, 0, 0)
	f.read(host, 0.2)
	_check(f.roof == 0.0 and f.walls == 0.0 and f.place == SoundFacts.OPEN, "set down in a field: every ray is new at once: %s" % f.row())
	host._in_dungeon = true
	f.read(host, 0.2)
	_check(f.place == SoundFacts.DUNGEON and f.dungeon_kind == "barrow" and f.rain == 0.0, "under ground")
	# Planted fault: a room whose roof is on another layer is no room.
	host._in_dungeon = false
	body.position = Vector3.ZERO
	(host.get_child(host.get_child_count() - 1) as StaticBody3D).collision_layer = 2
	await physics_frame
	await physics_frame
	f.read(host, 0.2)
	_check(f.place != SoundFacts.INSIDE, "planted: without its roof the room is not inside")
	_check(SoundFacts.night_of(12.0) == 0.0 and SoundFacts.night_of(1.0) == 1.0 and SoundFacts.night_of(24.5) == 1.0, "night")

	var ws := WorldSound.new()
	var l := Layer.new()
	ws.add_child(l)
	ws.layers[&"places"] = l
	for k in 10:
		ws.step(0.02)
	_check(l.ticks == 10, "a layer is called every frame")
	ws.free()

	var bank := SoundBank.new()
	bank.setup()
	var had := bank.entry_count()
	_check(bank.add_manifest("res://audio/mount_sounds.json") == 20 and bank.entry_count() == had + 20, "a manifest beside sounds.json is taken in")
	_check(bank.existing_manifest_count() == 146 and bank.request_manifest_count() == 0, "the pinned catalogue is as it was")
	_check(bank.add_manifest("res://audio/no_such.json") == 0, "a manifest that is not there adds nothing")
	bank.free()
	host.free()
	await process_frame
	print("WORLD SOUND: %d checks, %d failed" % [_n, _fails])
	quit(1 if _fails > 0 else 0)
