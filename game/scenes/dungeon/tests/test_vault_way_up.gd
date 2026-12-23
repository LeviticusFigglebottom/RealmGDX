extends SceneTree
## The one hole a player falls into in the Sunken Vault is the collapsed floor of cell B2. A real body, driven by the keys a
## player has (forward, jump, E and where he looks), falls through it and has to come up again:
##   VW0  landed on the stone arch under that hole, he hops out again: both views, sword and shield or great axe, five places
##   VW1  he falls through B2's floor and stands in the drains, alive
##   VW2  up the servants' stair, the secret door opened from behind, through the wardrobe: he stands in the Gilded Room
##   VW3  and, fallen again, through the smugglers' door from its far side, the cellar and the hatch: he stands behind the bar
## Neither way may need a key. The ways themselves are found in the voxels (rises to 8 cells: he walks up 4 and jumps 10).
## Plants (must go red): `-- plant=secret` | `-- plant=smugglers`: that door is locked.
## Run: godot --headless --path game --script res://scenes/dungeon/tests/test_vault_way_up.gd

const S := 1.0 / 16.0
const RISE := 8
const LO := Vector2i(196, 330)         # the part of the level both ways lie in (x, z)
const HI := Vector2i(545, 690)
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
const DROP := Vector2(342.6, 354.0)      # where a body fits down between the arch and the hole's east edge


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
			if clear >= 27:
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
			if int(f[0]) <= p.y + 6 and int(f[1]) >= p.y + 26:
				hit = true
				break
		if not hit:
			ok = false
			break
	_open[p] = ok
	return ok


## The shortest way from `from` to a cell `there` accepts, never through a cell `not_by` accepts. Doors count as open.
func _way(from: Vector3i, there: Callable, not_by: Callable) -> Array[Vector3i]:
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
				if n.y - p.y > RISE or p.y - n.y > RISE or came.has(n) or not_by.call(n) or not _room(n):
					continue
				came[n] = p
				q.append(n)
	var a := Vector3i(999, 999, 999)
	var z := Vector3i.ZERO
	for p: Vector3i in came:
		a = a.min(p)
		z = z.max(p)
	print("     no way: %d cells reached from %s, between %s and %s" % [came.size(), from, a, z])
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


## Walks the way with the keys. "" when he arrived, else where and why he did not.
func _walk(way: Array[Vector3i]) -> String:
	var i := 0
	var best_at := 0
	var tried := {}
	var t := 0
	while i < way.size() - 1:
		t += 1
		if t > 60 * 150:
			_go(false)
			return "not there after 150 s, at cell %s, way point %d of %d %s" % [_cell(hero.global_position), i, way.size(), way[i]]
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
		var aim := way[mini(i + 4, way.size() - 1)]
		_face(_world(aim))
		_go(true)
		var rise := 0
		for k in range(i, mini(i + 8, way.size())):
			rise = maxi(rise, way[k].y - _cell(at).y)
		if (rise > 4 or t - best_at > 90) and hero.is_on_floor() and t % 20 == 0:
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


## Into the hole on his own feet, from the floor of B2. Where he stands then, or (-1, -1, -1).
func _fall() -> Vector3i:
	var hole: Dictionary = DungeonBuilder.FLOOR_HOLE
	var mid := Vector2(hole.lo.x + 6.0, (hole.lo.z + hole.hi.z) * 0.5)      # one of the drain's arches crosses under the hole at lo.x + 12: whoever runs may land on it and get across
	var spot := Vector3i(-1, -1, -1)
	var near := INF
	for x in range(hole.lo.x - 24, hole.hi.x + 24):
		for z in range(hole.lo.z - 10, hole.hi.z + 24):
			var far := Vector2(x - mid.x, z - mid.y).length()
			if far < 12.0 or far > near or x >= hole.lo.x:             # from the west
				continue
			for f: Array in _floors_at(Vector2i(x, z)):
				var c := Vector3i(x, f[0], z)
				if c.y >= DungeonBuilder.FY and c.y <= DungeonBuilder.FY + 3 and _room(c) and (x < hole.lo.x or x >= hole.hi.x or z >= hole.hi.z or z < hole.lo.z):
					near = far
					spot = c
	if spot.x < 0:
		return spot
	hero.global_position = _world(spot) + Vector3.UP * 0.05
	hero.velocity = Vector3.ZERO
	for _k in 20:
		await physics_frame
	print("     beside the hole at cell %s, on the floor %s" % [_cell(hero.global_position), hero.is_on_floor()])
	var on := _world(Vector3i(int(mid.x), 48, int(mid.y))) - hero.global_position
	for t in 60 * 12:
		var at := hero.global_position / S - cfg.voxel_offset
		if hero.is_on_floor() and at.y < 46.0:
			# on the arch under the hole: along it to where the broken floor stands furthest back, then off its east side
			_face(hero.global_position + (Vector3(0.0, 0.0, DROP.y - at.z) if absf(DROP.y - at.z) > 0.4 and at.x < 338.5 else Vector3(DROP.x - at.x, 0.0, DROP.y - at.z)))
		else:
			_face(hero.global_position + on)
		_go(at.y > 47.5 or hero.is_on_floor())
		await physics_frame
		if t % 60 == 0:
			print("     falling: %d at %s floor %s" % [t, at, hero.is_on_floor()])
		if at.y < 20.0 and hero.is_on_floor():
			break
	_go(false)
	for _k in 60:
		await physics_frame
	return _cell(hero.global_position)


## From the arch under the hole: he runs at the edge until it stops him, then jumps with the ordinary key. "out", "down" or where he is.
func _hop(z: float, dir: Vector3) -> String:
	hero.global_position = (Vector3(337.0, 40.1, z) + cfg.voxel_offset) * S
	hero.velocity = Vector3.ZERO
	_go(false)
	for _k in 30:
		await physics_frame
	for t in 60 * 5:
		_face(hero.global_position + dir)
		_go(true)
		if t >= 60 and t % 40 == 0:
			Input.action_press(&"jump")
		elif t % 40 == 3:
			Input.action_release(&"jump")
		await physics_frame
		var at := hero.global_position / S - cfg.voxel_offset
		if hero.is_on_floor() and (at.y > 46.5 or at.y < 20.0):
			_go(false)
			Input.action_release(&"jump")
			return "out" if at.y > 46.5 else "down"
	_go(false)
	return "held at %s" % (hero.global_position / S - cfg.voxel_offset)


func _hops() -> void:
	d.vault_loadout.fill_test_arms()
	for arms: Array in [[1, "sword and shield"], [2, "great axe"]]:
		d.vault_loadout.select_slot(arms[0])
		d._vault_equip_active()
		for view: StringName in [&"fp", &"tp"]:
			pc.set_view(view)
			var row := ""
			var held := 0
			var outs := 0
			for z: float in [348.5, 353.5, 358.0, 364.5, 371.5]:
				for dir: Vector3 in [Vector3.LEFT, Vector3.RIGHT]:
					var end := await _hop(z, dir)
					row += " %d%s:%s" % [int(z), "W" if dir.x < 0.0 else "E", end]
					held += 1 if end.begins_with("held") else 0
					outs += 1 if end == "out" else 0
			_ok("VW0", held == 0 and outs >= 5, "off the arch, %s, %s view (in hand: %s):%s" % [arms[1], view, d.vault_loadout.get_active_loadout().get("archetype"), row])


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


func _run() -> void:
	print("=== test_vault_way_up ===")
	var args := OS.get_cmdline_user_args()
	HeroLook.set_creator_for_slot(0, CreatorRules.default_creator())
	d = load("res://scenes/dungeon/dungeon.tscn").instantiate()
	d.set("player_session_override", 1)
	root.add_child(d)
	for _i in 90:
		await physics_frame
	hero = d.vault_hero
	pc = d.vault_hero_pc
	pc.force_captured_input_for_test = true
	cfg = d._ensure_scene_config()
	for door: DungeonDoor in d._doors:
		var h := _cell(door.handle_position())
		var which := "secret" if h.z > 650 else ("smugglers" if h.x > 350 and h.x < 368 and h.z > 470 and h.z < 500 else "")
		if which != "":
			print("     the %s door: cell %s, open %s, locked %s" % [which, h, door.is_open, door.locked])
			if args.has("plant=" + which):
				door.locked = true

	await _hops()
	var ways: Array = [
		["VW2", "up the servants' stair and through the secret door", "the Gilded Room",
			func(c: Vector3i) -> bool: return c.y >= 104 and c.y <= 112 and c.z < 638 and c.x < 274,
			func(c: Vector3i) -> bool: return c.y < 40 and c.x < 364 and c.z > 380],
		["VW3", "through the smugglers' door and the hatch", "the floor behind the bar",
			func(c: Vector3i) -> bool: return c.y >= DungeonBuilder.FY and c.y < DungeonBuilder.FY + 8 and c.z > 512 and c.x < 345,
			func(c: Vector3i) -> bool: return c.z > 570 and c.x < 400],
	]
	for w: Array in ways:
		var life: float = hero.vitals.hp if hero.vitals != null and &"hp" in hero.vitals else -1.0
		var fell := await _fall()
		var after: float = hero.vitals.hp if hero.vitals != null and &"hp" in hero.vitals else -1.0
		if w[0] == "VW2":
			_ok("VW1", fell.y >= 4 and fell.y <= 12 and hero.is_on_floor() and not hero.is_down(), "through B2's floor he comes to stand in the drains, cell %s, life %.0f of %.0f before" % [fell, after, life])
		_jumps = 0
		_doors_used.clear()
		var way := _way(_on_floor_cell(fell), w[3], w[4])
		if way.is_empty():
			_ok(w[0], false, "%s: no way in the voxels from cell %s" % [w[1], fell])
			continue
		var steep := 0
		for k in range(1, way.size()):
			steep += 1 if way[k].y - way[k - 1].y > 4 else 0
		print("     the way %s: %.0f m, %d rises over 4 cells" % [w[1], way.size() * S, steep])
		var why := await _walk(way)
		var end := _cell(hero.global_position)
		_ok(w[0], why == "" and w[3].call(Vector3i(end.x, end.y, end.z)) and hero.is_on_floor() and _doors_used.size() >= 1,
			"%s he comes to %s: cell %s, %d jumps, doors: %s%s" % [w[1], w[2], end, _jumps, str(_doors_used), "" if why == "" else " -- NOT: " + why])
	print("SUMMARY test_vault_way_up: %d passed, %d failed" % [pass_n, fail_n])
	HeroLook.clear_slots()
	quit(0 if fail_n == 0 else 1)
