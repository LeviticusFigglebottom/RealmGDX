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
	var foes: Object = null
	func _wild_foes() -> Object: return foes
	func site_dungeon_slot_here() -> int: return -1


class Lair extends RefCounted:
	var d := 10.0
	func nearest_m(_p: Vector3) -> float: return d
	func is_player_in_combat(_s: int) -> bool: return false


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
	# Under a tree: its crown is leaves, neither roof nor wall. Planted: the same box under another name is a roof.
	var crowns: Array[StaticBody3D] = []
	for w: Array in [[Vector3(400, 5, 0), Vector3(30, 1, 30)], [Vector3(404, 2, 0), Vector3(1, 8, 30)]]:
		var tree := _wall(w[0], w[1])
		tree.name = "Flora_3_%d" % crowns.size()       # as VoxelOverworld's and RegionPager's bodies are called
		host.add_child(tree)
		crowns.append(tree)
	await physics_frame
	await physics_frame
	body.position = Vector3(400, 0, 0)
	f.read(host, 0.2)
	_check(f.roof == 0.0 and f.walls == 0.0 and f.place == SoundFacts.OPEN, "under a tree one is outside: %s" % f.row())
	for tree: StaticBody3D in crowns:
		tree.name = "Barn"
		tree.set_meta(SoundFacts.NO_ROOM, true)
	for k in 5:
		f.read(host, 0.2)
	_check(f.roof == 0.0 and f.walls == 0.0, "nor under one whose name was lost: %s" % f.row())
	for tree: StaticBody3D in crowns:
		tree.remove_meta(SoundFacts.NO_ROOM)
	for k in 5:
		f.read(host, 0.2)
	_check(f.roof > 0.9 and f.walls > 0.0, "planted: a roof that is no crown closes the sky: %s" % f.row())
	_check(SoundFacts.night_of(12.0) == 0.0 and SoundFacts.night_of(1.0) == 1.0 and SoundFacts.night_of(24.5) == 1.0, "night")

	# Something hunts near him and no blow has fallen: the danger is there; far off there is none (planted: the old rule).
	var lair := Lair.new()
	host.foes = lair
	f.read(host, 0.2)
	_check(f.danger > 0.6 and not f.in_fight, "a lair ten metres off is danger without a fight: %.2f" % f.danger)
	lair.d = 200.0
	for k in 60:
		f.read(host, 0.2)
	_check(f.danger == 0.0, "planted: a lair far off, or the old rule that knew only fights, gives none: %.2f" % f.danger)
	host.foes = null

	# --- fires where they burn
	var fv := (load("res://audio/world/fires_voice.gd") as GDScript).new() as Node
	var fw := WorldSound.new()
	fw.set_process(false)
	host.add_child(fw)
	fw.add_child(fv)
	fv.setup(fw)
	var ff := SoundFacts.new(0)
	ff.fires = [Vector3(5, 0, 0), Vector3(0, 0, 9), Vector3(12, 0, 0), Vector3(90, 0, 0)] as Array[Vector3]
	for k in 200:
		fv.tick(0.02, ff)
		await process_frame
	var ats: Array = fv.burning.map(func(b: Dictionary) -> Vector3: return b["at"])
	_check(ats == [Vector3(5, 0, 0), Vector3(0, 0, 9)] and fv.burning.all(func(b: Dictionary) -> bool: return b["player"].playing), "the two nearest burn: %s" % [ats])
	var dry := (fv.burning[0]["player"] as AudioStreamPlayer3D).volume_db
	ff.rain = 1.0
	for k in 200:
		fv.tick(0.02, ff)
	_check((fv.burning[0]["player"] as AudioStreamPlayer3D).volume_db < dry - 8.0, "rain beats it down")
	ff.pos = Vector3(90, 0, 0)
	for k in 200:
		fv.tick(0.02, ff)
	_check(fv.burning.filter(func(b: Dictionary) -> bool: return b["player"].playing).size() == 1 and fv.burning.any(func(b: Dictionary) -> bool: return b["at"] == Vector3(90, 0, 0)), "he goes to another fire: only that one burns")
	ff.fires.clear()
	for k in 200:
		fv.tick(0.02, ff)
	_check(fv.burning.all(func(b: Dictionary) -> bool: return not b["player"].playing), "planted: no fire, no crackle")
	fw.free()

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
