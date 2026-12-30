extends SceneTree
## The one hole a player falls into in the Sunken Vault is the collapsed floor of cell B2. A real body, driven by the keys a
## player has (forward, jump, E and where he looks), falls through it and has to come up again:
##   VW1  he falls through B2's floor and stands in the drains, alive
##   VW2  from there he walks up over the fallen floor, without one jump, and stands in B2 again; so he does with the great axe
##        in hand and in third person
##   VW3  past that heap he walks along the drain, from its east end to the chapel's channel and back
##   VW6  the two stairs of the level below, the servants' and the cellar's: no tread higher than RISER, room for a head all the way
## Told, not judged, until the drains are a real way (the arches in them are as low as he is tall):
##   VW4  up the servants' stair, the secret door opened from behind, through the wardrobe into the Gilded Room
##   VW5  through the smugglers' door from its far side, the cellar and the hatch, behind the bar
## Plant (must go red): `-- plant=heap`: the hole without the fallen floor.
## Run: godot --headless --path game --script res://scenes/dungeon/tests/test_vault_way_up.gd

const S := 1.0 / 16.0
const RISER := 4                         # cells: a quarter of a metre, as on every stair below
var LO := Vector2i(196, 330)         # the part of the level both ways lie in (x, z)
var HI := Vector2i(545, 690)
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var d: Node
var hero: RigActor
var pc: PlayerController
var cfg: DungeonSceneConfig
var pass_n := 0
var fail_n := 0
var _floors := {}
var _open := {}
var _jumps := 0
var _doors_used: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String) -> void:
	pass_n += 1 if cond else 0
	fail_n += 0 if cond else 1
	print("  [%s] %s %s" % ["PASS" if cond else "FAIL", id, what])


func _cell(p: Vector3) -> Vector3i:
	var v := p / cfg.voxel_scale - cfg.voxel_offset
	return Vector3i(floori(v.x), roundi(v.y), floori(v.z))


func _world(c: Vector3i) -> Vector3:
	return (Vector3(c) + Vector3(0.5, 0.0, 0.5) + cfg.voxel_offset) * cfg.voxel_scale


## Floors of a column with room for a body over them: [first open cell, open cells above it end].
func _floors_at(c: Vector2i) -> Array:
	if _floors.has(c):
		return _floors[c]
	var out: Array = []
	var clear := 0
	for y in range(160, -1, -1):
		if d.dungeon_solid_v(Vector3i(c.x, y, c.y)):
			if clear >= 26:                      # (RigActor.HEIGHT)
				out.append([y + 1, y + clear])
			clear = 0
		else:
			clear += 1
	_floors[c] = out
	return out


## A body has room with its feet at p: open in a ring of its own radius, but for a step or a tread.
func _room(p: Vector3i) -> bool:
	if _open.has(p):
		return _open[p]
	var ok := true
	for o: Vector2i in [Vector2i(5, 0), Vector2i(-5, 0), Vector2i(0, 5), Vector2i(0, -5), Vector2i(4, 4), Vector2i(-4, 4), Vector2i(4, -4), Vector2i(-4, -4)]:
		var hit := false
		for f: Array in _floors_at(Vector2i(p.x, p.z) + o):
			if int(f[0]) <= p.y + 6 and int(f[1]) >= p.y + 25:
				hit = true
				break
		if not hit:
			ok = false
			break
	_open[p] = ok
	return ok


## The shortest way from `from` to a cell `there` accepts, never through a cell `not_by` accepts. Doors count as open.
func _way(from: Vector3i, there: Callable, not_by: Callable, rise: int) -> Array[Vector3i]:
	var came := {from: from}
	var q: Array[Vector3i] = [from]
	var h := 0
	while h < q.size():
		var p := q[h]
		h += 1
		if there.call(p):
			var out: Array[Vector3i] = [p]
			while came[p] != p:
				p = came[p]
				out.append(p)
			out.reverse()
			return out
		for o: Vector2i in DIRS:
			var c := Vector2i(p.x, p.z) + o
			if c.x < LO.x or c.y < LO.y or c.x >= HI.x or c.y >= HI.y:
				continue
			for f: Array in _floors_at(c):
				var n := Vector3i(c.x, f[0], c.y)
				if n.y - p.y > rise or p.y - n.y > maxi(rise, 5) or came.has(n) or not_by.call(n) or not _room(n):
					continue
				came[n] = p
				q.append(n)
	return []


func _key(action: StringName) -> void:
	for down: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		Input.parse_input_event(ev)
		for _i in 3:
			await physics_frame


func _face(to: Vector3) -> void:
	var v := to - hero.global_position
	if Vector2(v.x, v.z).length() > 0.02:
		pc.cam_yaw = atan2(-v.x, -v.z)


func _go(on: bool) -> void:
	if on:
		Input.action_press(&"move_forward")
	else:
		Input.action_release(&"move_forward")


## A shut door on the way in front of him, within an arm's reach.
func _shut_door_ahead(way: Array[Vector3i], i: int) -> DungeonDoor:
	for door: DungeonDoor in d._doors:
		if door.is_open or door.handle_position().distance_to(hero.global_position + Vector3.UP * 0.9) > 1.7:
			continue
		var mid := door.handle_position()
		for k in range(i, mini(i + 26, way.size())):
			var w := _world(way[k])
			if Vector2(w.x - mid.x, w.z - mid.z).length() < 0.3 and absf(w.y - mid.y) < 1.6:
				return door
	return null


const OFF := "off the way"


## A blow has thrown him off it: half a metre and more from every point he could be at now, or as far under it. On he would only push at
## the flank of the stair he fell from; whoever sees where he stands looks for the way from there.
func _off_the_way(way: Array[Vector3i], i: int) -> bool:
	for k in range(maxi(0, i - 4), mini(i + 24, way.size())):
		var w := _world(way[k])
		if Vector2(w.x - hero.global_position.x, w.z - hero.global_position.z).length() < 0.5 and absf(w.y - hero.global_position.y) < 0.4:
			return false
	return true


## Walks the way with the keys. "" when he arrived, else where and why he did not.
func _walk(way: Array[Vector3i], may_jump: bool, patience_s: int) -> String:
	var i := 0
	var best_at := 0
	var tried := {}
	var t := 0
	while i < way.size() - 1:
		t += 1
		if t > 60 * patience_s:
			_go(false)
			return "not there after %d s, at cell %s, way point %d of %d %s" % [patience_s, _cell(hero.global_position), i, way.size(), way[i]]
		if hero.is_down():
			_go(false)
			return "he is down at cell %s" % _cell(hero.global_position)
		var door := _shut_door_ahead(way, i)
		if door != null:
			_go(false)
			var name := "%s door" % ["secret" if _cell(door.handle_position()).z > 650 else "smugglers'"]
			if int(tried.get(door, 0)) >= 3:
				return "the %s does not open for him from this side (locked: %s) at cell %s" % [name, door.locked, _cell(hero.global_position)]
			tried[door] = int(tried.get(door, 0)) + 1
			_face(door.handle_position())
			for _k in 12:
				await physics_frame
				await process_frame
			var offered: bool = d._door_in_reach() == door
			await _key(&"interact")
			for _k in 90:
				await physics_frame
			print("     E at a door %s, cell %s: offered %s, open %s, locked %s, prompt '%s'" % [door.handle_position(), _cell(hero.global_position), offered, door.is_open, door.locked, d._vault_prompt_words()])
			if door.is_open:
				_doors_used.append("%s, by E from cell %s" % [door.handle_position(), _cell(hero.global_position)])
			continue
		var at := hero.global_position
		for k in range(mini(i + 24, way.size() - 1), i, -1):              # the furthest way point he has come to
			var w := _world(way[k])
			if Vector2(w.x - at.x, w.z - at.z).length() < 0.2 and absf(w.y - at.y) < 0.35:
				i = k
				best_at = t
				break
		if t - best_at > 20 and hero.is_on_floor() and _off_the_way(way, i):
			_go(false)
			return OFF
		var aim := way[mini(i + 4, way.size() - 1)]
		_face(_world(aim))
		_go(true)
		var rise := 0
		for k in range(i, mini(i + 8, way.size())):
			rise = maxi(rise, way[k].y - _cell(at).y)
		if may_jump and (rise > 4 or t - best_at > 90) and hero.is_on_floor() and t % 20 == 0:
			Input.action_press(&"jump")
			_jumps += 1
			await physics_frame
			await physics_frame
			Input.action_release(&"jump")
		await physics_frame
	_go(false)
	for _k in 40:
		await physics_frame
	return ""


## Into the hole on his own feet, from the floor of B2 west of it. Where he stands then.
func _fall() -> Vector3i:
	var hole: Dictionary = DungeonBuilder.FLOOR_HOLE
	hero.global_position = _world(Vector3i(hole.lo.x - 12, DungeonBuilder.FY, 349)) + Vector3.UP * 0.05
	hero.velocity = Vector3.ZERO
	for _k in 20:
		await physics_frame
	print("     beside the hole at cell %s, on the floor %s" % [_cell(hero.global_position), hero.is_on_floor()])
	for _t in 60 * 6:
		_face(hero.global_position + Vector3.RIGHT)
		_go(hero.global_position.y > (DungeonBuilder.FY - 1) * S)
		await physics_frame
		if hero.global_position.y < 30.0 * S and hero.is_on_floor():
			break
	_go(false)
	for _k in 60:
		await physics_frame
	return _cell(hero.global_position)


func _on_floor_cell(c: Vector3i) -> Vector3i:
	var best := c
	var near := INF
	for x in range(c.x - 8, c.x + 9):
		for z in range(c.z - 8, c.z + 9):
			for f: Array in _floors_at(Vector2i(x, z)):
				var n := Vector3i(x, f[0], z)
				if absi(n.y - c.y) < 5 and Vector3(n - c).length() < near and _room(n):
					near = Vector3(n - c).length()
					best = n
	return best


func _hp() -> float:
	return hero.vitals.hp if hero.vitals != null and &"hp" in hero.vitals else -1.0


## The Vault built as always, but with nothing under the hole.
func _plant_no_heap(c: DungeonSceneConfig) -> void:
	d.get_script().prefetch_generate(c)
	var pre: Dictionary = d.get_script()._gen_pre
	while not WorkerThreadPool.is_task_completed(int(pre["task"])):
		await process_frame
	var hole: Dictionary = DungeonBuilder.FLOOR_HOLE
	var b: DungeonBuilder = (pre["out"] as Array)[0]
	b.carve(Vector3i(hole.lo.x - 4, 8, 344), Vector3i(hole.hi.x + 14, 40, 376))
	b.carve(Vector3i(hole.lo.x, 40, 344), Vector3i(hole.hi.x, DungeonBuilder.FY, 376))


func _run() -> void:
	print("=== test_vault_way_up ===")
	HeroLook.set_creator_for_slot(0, CreatorRules.default_creator())
	d = load("res://scenes/dungeon/dungeon.tscn").instantiate()
	d.set("player_session_override", 1)
	if OS.get_cmdline_user_args().has("plant=heap"):
		await _plant_no_heap(d._ensure_scene_config())
	root.add_child(d)
	for _i in 90:
		await physics_frame
	hero = d.vault_hero
	pc = d.vault_hero_pc
	pc.force_captured_input_for_test = true
	cfg = d._ensure_scene_config()
	var hole: Dictionary = DungeonBuilder.FLOOR_HOLE
	var up := func(c: Vector3i) -> bool: return c.y >= DungeonBuilder.FY and c.y < DungeonBuilder.FY + 4 and c.x < hole.lo.x - 8 and c.x > hole.lo.x - 40
	var nowhere := func(_c: Vector3i) -> bool: return false
	d.vault_loadout.fill_test_arms()
	for how: Array in [[1, &"fp", "sword and shield"], [2, &"tp", "great axe"]]:
		d.vault_loadout.select_slot(how[0])
		d._vault_equip_active()
		pc.set_view(how[1])
		var life := _hp()
		var fell := await _fall()
		_ok("VW1", fell.y <= 12 and fell.y >= 4 and hero.is_on_floor() and not hero.is_down(), "through B2's floor he comes to stand in the drains, cell %s, life %.0f of %.0f before" % [fell, _hp(), life])
		var way := _way(_on_floor_cell(fell), up, nowhere, 4)
		if way.is_empty():
			_ok("VW2", false, "walking up again, %s: no way of 4-cell rises from cell %s" % [how[2], fell])
			continue
		var why := await _walk(way, false, 40)
		_ok("VW2", why == "" and up.call(_cell(hero.global_position)) and hero.is_on_floor(), "he walks up over the fallen floor, %s, %s view: %.1f m, now at cell %s%s" % [how[2], how[1], way.size() * S, _cell(hero.global_position), "" if why == "" else " -- NOT: " + why])
	var east := Vector3i(360, 8, 351)
	var west := func(c: Vector3i) -> bool: return c.x < 306 and c.y < 14
	var back := func(c: Vector3i) -> bool: return c.x >= 356 and c.y < 14
	hero.global_position = _world(east) + Vector3.UP * 0.1
	for _k in 30:
		await physics_frame
	for leg: Array in [["west into the chapel's channel", west], ["east again", back]]:
		var way := _way(_on_floor_cell(_cell(hero.global_position)), leg[1], func(c: Vector3i) -> bool: return c.y > 16, 4)
		var why := await _walk(way, false, 40) if not way.is_empty() else "no way"
		_ok("VW3", why == "" and leg[1].call(_cell(hero.global_position)), "past the heap %s: %.1f m, now at cell %s%s" % [leg[0], way.size() * S, _cell(hero.global_position), "" if why == "" else " -- NOT: " + why])

	if not OS.get_cmdline_user_args().has("plant=heap"):
		for w: Array in [
			["VW4", "up the servants' stair and through the secret door",
				func(c: Vector3i) -> bool: return c.y >= 104 and c.y <= 112 and c.z < 638 and c.x < 274,
				func(c: Vector3i) -> bool: return (c.y < 40 and c.x < 364 and c.z > 380) or (c.y > 16 and c.z < 380)],
			["VW5", "through the smugglers' door and the hatch",
				func(c: Vector3i) -> bool: return c.y >= DungeonBuilder.FY and c.y < DungeonBuilder.FY + 8 and c.z > 512 and c.x < 345,
				func(c: Vector3i) -> bool: return (c.z > 570 and c.x < 400) or (c.y > 16 and c.z < 380)]]:
			hero.global_position = _world(east) + Vector3.UP * 0.1
			for _k in 30:
				await physics_frame
			_doors_used.clear()
			var way := _way(_on_floor_cell(east), w[2], w[3], 8)
			var why := await _walk(way, true, 60) if not way.is_empty() else "no way in the voxels"
			print("  [told] %s %s: %s, cell %s, doors %s" % [w[0], w[1], "he comes through" if why == "" else why, _cell(hero.global_position), _doors_used])
	for st: Array in [["the servants' stair", 372, 666, 524, 104], ["the cellar's stair", 327, 505, 448, 44]]:
		var at := int(st[4])
		var most := 0
		var head := 999
		var levels: Array[int] = []
		for z in range(int(st[2]), int(st[3]) - 1, -1):
			var f_at := []
			for f: Array in _floors_at(Vector2i(int(st[1]), z)):
				if f_at.is_empty() or absi(int(f[0]) - at) < absi(int(f_at[0]) - at):
					f_at = f
			if f_at.is_empty():
				head = 0
				continue
			if int(f_at[0]) != at:
				levels.append(int(f_at[0]))
			most = maxi(most, absi(int(f_at[0]) - at))
			head = mini(head, int(f_at[1]) - int(f_at[0]))
			at = int(f_at[0])
		_ok("VW6", most <= RISER and head >= 28 and at == 8 and levels.size() >= 9, "%s: %d treads down to %d, the highest %d cells, least headroom %d, levels %s" % [st[0], levels.size(), at, most, head, levels])
	print("  [told] how the cellar's stair is stepped into behind the bar, floors from z 530: %s" % [range(530, 500, -2).map(func(z2: int) -> Array: return [z2, _floors_at(Vector2i(327, z2)).map(func(f2: Array) -> int: return f2[0])])])
	print("SUMMARY test_vault_way_up: %d passed, %d failed" % [pass_n, fail_n])
	HeroLook.clear_slots()
	quit(0 if fail_n == 0 else 1)
