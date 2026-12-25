extends SceneTree
## A shot goes through a shrub and stops at a trunk (RangedArrowProjectile.shot_ray, meta `shots_pass`). In the valley:
##   SP1  for every bush on SHRUBS, those of other lands too (made as their pages make them): the plant's own boxes, marked, between the shooter and a foe
##        (a young oak's; a bush of leaves and canes has none and stops nobody): an arrow and a bolt strike the foe, the crosshair rests on him, the aim assist's line is free
##   SP2  planted: boxes over all that is drawn of it, without the mark, stop the shot
##   SP3  the trunk of an old oak, a pine and a birch stops it
##   SP5  wood that lies inside a marked box (an apple tree) stops the shot, beside it the shot goes on
##   SP4  the plants that stand in the valley: no box of a shrub hangs on a body without the mark, nor another plant's on one with it, and no bush of leaves has a box
## Run: godot --headless --path game --script res://combat/tests/test_shots_and_shrubs.gd

const Bank := preload("res://world/foliage/voxel_flora_bank.gd")
const SHRUBS: Array[String] = ["hazel", "hawthorn", "holly", "briar", "oak_young", "thicket", "juniper_low", "gorse", "maquis", "bay_shrub", "creosote_bush", "thornbush", "witch_bramble"]
const TRUNKS: Array[String] = ["oak_old", "pine_a", "birch_a"]
const FloraSet := preload("res://world/foliage/biome_flora_set.gd")
const UP_M := 400.0             # over the valley, where nothing else stands

var _lands: RefCounted = null    # BiomeFloraSet
var passes := 0
var fails := 0


func _init() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	if cond:
		passes += 1
	else:
		fails += 1
	print("  [%s] %s" % ["PASS" if cond else "FAIL", what])


func _plant(boxes: Array, at: Vector3, marked: bool) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	if marked:
		b.set_meta(RangedArrowProjectile.SHOTS_PASS, true)
	for bx: Array in boxes:
		var cs := CollisionShape3D.new()
		cs.shape = Bank.shape_of(bx[1], Bank.is_round(bx), Bank.corners_of(bx))
		cs.transform = Transform3D(Bank.lie_of(bx), bx[0])
		b.add_child(cs)
	b.position = at
	return b


func _foe(at: Vector3) -> StaticBody3D:
	var b := _plant([[Vector3(0, 0.9, 0), Vector3(0.6, 1.8, 0.6)]], at, false)
	b.collision_layer = 1 << 4
	return b


## What an arrow (or a bolt) from `muzzle` through `at` strikes.
func _fly(host: Node3D, muzzle: Vector3, at: Vector3, bolt: bool) -> Object:
	var speed := 34.0 if bolt else 58.0
	var g := 1.2 if bolt else 9.8
	var p := RangedArrowProjectile.create_launched(muzzle, AimSolver.launch_velocity(muzzle, at, speed, g), "spell_bolt" if bolt else "arrow", "steel", 20.0, 0.2, 1)
	p.gravity = g
	p.set_physics_process(false)
	host.add_child(p)
	var space := host.get_world_3d().direct_space_state
	var met: Object = null
	for _i in 120:
		if p.step_ballistic(1.0 / 60.0, space):
			met = p.last_hit_info.get("collider")
			break
	p.queue_free()
	return met


## A plant's own boxes: the valley's, or for a bush that does not grow here what the page of its land would make of it.
func _boxes(bank: Bank, kind: String, room := false) -> Array:
	var its := bank.spans_for(kind) if room else bank.boxes_for(kind)
	if not its.is_empty():
		return its
	if _lands == null:
		_lands = FloraSet.new()
	if not (_lands.get(&"variants") as Dictionary).has(kind):
		return []
	var lv: Array = _lands.call(&"fine_levels", kind)
	if lv.is_empty():
		return []
	return Bank.boxes_of(lv[1]["arrays"], 5) if room or lv.size() > 2 else Bank.for_shots(kind, Bank.Fine.solids(lv[0]["arrays"], String((_lands.get(&"variants") as Dictionary)[kind]["form"])))


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	var lv := (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 1
	lv.enable_autosave = false
	root.add_child(lv)
	for _i in 30:
		await process_frame
	var bank: Bank = lv.world.overworld.bank
	var host := Node3D.new()
	lv.world.add_child(host)
	var none: Array[RID] = []
	var n := 0
	for kind: String in SHRUBS + SHRUBS + TRUNKS:
		var marked := n < SHRUBS.size()
		var shrub := n < SHRUBS.size() * 2
		var at := Vector3(n * 20.0, UP_M, 0.0)
		n += 1
		var boxes := _boxes(bank, kind, shrub and not marked).filter(func(bx: Array) -> bool: return shrub or not Bank.lets_through(bx))
		var bare_bush := marked and kind != "oak_young"
		if boxes.is_empty() != bare_bush:
			_ok(false, "SP1 %s has %d boxes" % [kind, boxes.size()])
			continue
		if boxes.is_empty() and not bare_bush:
			_ok(false, "SP1 the bank has boxes for " + kind)
			continue
		var plant := _plant(boxes, at, marked)
		var foe := _foe(at + Vector3(0, 0, 5.0))
		host.add_child(plant)
		host.add_child(foe)
		await physics_frame
		await physics_frame
		var space := host.get_world_3d().direct_space_state
		# through the middle of its box nearest to breast height
		var mid: Vector3 = Vector3(0, 0.6, 0) if boxes.is_empty() else (boxes[0] as Array)[0]
		for bx: Array in boxes:
			if absf((bx[0] as Vector3).y - 1.0) - (bx[1] as Vector3).y * 0.5 < absf(mid.y - 1.0) - 0.2 and absf((bx[0] as Vector3).y - 1.0) < absf(mid.y - 1.0):
				mid = bx[0]
		foe.position.x = at.x + mid.x
		foe.position.y = at.y + mid.y - 0.9
		await physics_frame
		await physics_frame
		var from := at + Vector3(mid.x, mid.y, -6.0)
		var to := foe.position + Vector3(0, 0.9, 0)
		var bare := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
		var arrow := _fly(host, from, to, false)
		var bolt := _fly(host, from, to, true)
		var aim: Object = AimSolver.aim_point(space, from, Vector3(0, 0, 1), none).collider
		var line := LockOnTargeter._shot_reaches(space, from, to, none)
		if marked:
			_ok(bare.is_empty() == bare_bush and arrow == foe and bolt == foe and aim == foe and line, "SP1 %s: its box stands in the way (%s), arrow %s and bolt %s strike the foe behind, the crosshair is on him %s, the assist's line is free %s" % [
				kind, not bare.is_empty(), arrow == foe, bolt == foe, aim == foe, line])
		else:
			_ok(arrow == plant and bolt == plant and aim == plant and not line, "%s %s: it stops arrow %s, bolt %s, crosshair %s and the assist's line %s" % [
				"SP2 planted, without the mark," if shrub else "SP3 the trunk of", kind, arrow == plant, bolt == plant, aim == plant, not line])
		plant.free()
		foe.free()
	# wood inside a marked box
	var wide := _plant([[Vector3(0, 1.0, 0), Vector3(3.0, 2.0, 3.0)]], Vector3(-40.0, UP_M, 0.0), true)
	var wood := _plant([[Vector3(0, 1.0, 0), Vector3(0.4, 2.0, 0.4)]], Vector3(-40.0, UP_M, 0.0), false)
	var behind := _foe(Vector3(-39.0, UP_M, 5.0))
	for b: Node3D in [wide, wood, behind]:
		host.add_child(b)
	await physics_frame
	await physics_frame
	var eye := Vector3(-40.0, UP_M + 1.0, -6.0)
	var struck := _fly(host, eye, eye + Vector3(0, 0, 6.0), false)
	var aimed: Object = AimSolver.aim_point(host.get_world_3d().direct_space_state, eye, Vector3(0, 0, 1), none).collider
	var side := _fly(host, eye + Vector3(1.0, 0, 0), eye + Vector3(1.0, 0, 11.0), false)
	_ok(struck == wood and aimed == wood and side == behind, "SP5 wood inside a marked box stops the arrow (%s) and the crosshair (%s); beside the wood the arrow goes on to the foe (%s)" % [struck == wood, aimed == wood, side == behind])
	await _standing(lv, bank)
	root.remove_child(lv)
	lv.free()
	await process_frame
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)


## SP4: the shapes that stand in the valley, told by their proportions.
func _standing(lv: LivingValley, bank: Bank) -> void:
	var of := {}
	var names := bank.boxes.keys()
	if is_instance_valid(bank.region):
		for v2: String in (bank.region.get(&"boxes") as Dictionary):
			if not names.has(v2):
				names.append(v2)
	for v: String in names:
		for bx: Array in bank.boxes_for(v):
			var z: Vector3 = bx[1]
			var key := "%d|%d" % [roundi(z.x / z.y * 2000.0), roundi(z.z / z.y * 2000.0)]
			var who := v if v in SHRUBS or not Bank.lets_through(bx) else ""      # (of a tree what stops a shot; its crown may be marked)
			of[key] = "" if of.has(key) and of[key] != who else who          # two plants of one proportion: not judged
	var right := {}
	var wrong := {}
	var through := {}
	await physics_frame
	var space := lv.world.get_world_3d().direct_space_state
	for node: Node in lv.world.find_children("Flora_*", "StaticBody3D", true, false):
		var b := node as StaticBody3D
		var marked := b.has_meta(RangedArrowProjectile.SHOTS_PASS)
		for o: int in b.get_shape_owners():
			if b.shape_owner_get_shape_count(o) == 0:
				continue
			var z := Bank.size_of(b.shape_owner_get_shape(o, 0))
			var v := String(of.get("%d|%d" % [roundi(z.x / z.y * 2000.0), roundi(z.z / z.y * 2000.0)], ""))
			if v == "":
				continue
			var tally := right if marked == (v in SHRUBS) else wrong
			tally[v] = int(tally.get(v, 0)) + 1
			if marked and v in SHRUBS and not through.has(v):
				var c := b.global_transform * b.shape_owner_get_transform(o).origin
				var q := PhysicsRayQueryParameters3D.create(c + Vector3(0, 0, 3), c - Vector3(0, 0, 3), 1)
				var plain := space.intersect_ray(q)
				if not plain.is_empty() and plain.collider == b:
					var past := RangedArrowProjectile.shot_ray(space, q)
					through[v] = past.is_empty() or not (past.collider as Object).has_meta(RangedArrowProjectile.SHOTS_PASS)
	var bodied := SHRUBS.filter(func(k: String) -> bool: return k != "oak_young" and right.has(k))
	_ok(wrong.is_empty() and right.has("rocks") and bodied.is_empty() and lv.world.overworld.shrub_at.size() > 50, "SP4 of the plants that stand in the valley none is marked that should not be: %s; bushes with a box: %s; %d bushes stand without one" % [wrong, bodied, lv.world.overworld.shrub_at.size()])
	_ok(not through.values().has(false), "SP4 a shot goes through the young oaks that stand there, walking meets them: %s" % [through])
