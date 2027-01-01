extends "res://scenes/dungeon/tests/test_vault_way_up.gd"
## The Sunken Vault's crypt (P43) as a player meets it: the created hero with his own things, driven by the keys a player has
## (forward, jump, the mouse for where he looks), from the place the Vault sets him down.
##   VK1  from there to the hall's north wall, through the crack into the chapel, down the stair behind the pews, into the
##        crypt; the stair's line is told before either of the two has moved
##   VK2  he stands at the water's brink and lets the wight breathe at him across it, steps out of the line, and the eel lies
##        shut in the ice
##   VK3  and out again on his own feet: up the stair, through the crack, back into the hall
## Plant (must go red): `-- plant=crack`: the crack and the stair as the volume has them.
## Run: godot --headless --path game --script res://scenes/dungeon/tests/test_vault_crypt_walk.gd

const COLD := preload("res://scenes/dungeon/vault_cold_bestiary.gd")
var _stood := {}
var _body := CapsuleShape3D.new()
const CRACK := Vector3i(275, DungeonBuilder.FY, 94)


## Room for him in the stone, and nothing else standing there: the altar, the font, the Warden's figure.
func _room(p: Vector3i) -> bool:
	if not super._room(p):
		return false
	# and floor under both his feet: the shortest way back up the crypt's stair ran along the outermost voxel of its open side, and he
	# walked off it at the third tread, every time (cell (337, 16, 29), then (333, 8, 34) beside it)
	for o: Vector2i in [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3)]:
		if not _floors_at(Vector2i(p.x, p.z) + o).any(func(f: Array) -> bool: return absi(int(f[0]) - p.y) <= 6):
			return false
	if not _stood.has(p):
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = _body
		q.transform = Transform3D(Basis.IDENTITY, _world(p) + Vector3.UP * 1.0)
		q.collision_mask = hero.collision_mask
		q.exclude = [hero.get_rid()]
		_stood[p] = hero.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
	return _stood[p]


## One leg, told with its length and what kept him: true when he came there.
func _leg(what: String, there: Callable, not_by: Callable, rise := 4) -> Array:
	var j0 := _jumps
	var why := ""
	var way: Array[Vector3i] = []
	var held: Array[Vector3i] = []             # where something stood in his way that the stone does not show: he goes round it
	var off := 0
	for _try in 12:
		way = _way(_on_floor_cell(_cell(hero.global_position)), there, func(c: Vector3i) -> bool: return bool(not_by.call(c)) or held.any(func(h: Vector3i) -> bool: return Vector2(h.x - c.x, h.z - c.z).length() < 7.0), rise)
		if way.is_empty():
			return [false, "%s: no way of %d-cell rises from cell %s, held up at %s" % [what, rise, _cell(hero.global_position), str(held)]]
		why = await _walk(way, rise > 4, 12 + int(way.size() * S / 2.0))
		if why == "" or hero.is_down() or _try - off >= 5:
			break
		if why == OFF:                          # thrown off it by a blow: from where he stands now, and nothing there is in the way
			off += 1
			print("     thrown off the way, at cell %s" % _cell(hero.global_position))
			continue
		var c := _cell(hero.global_position)
		var f := Vector2(-sin(pc.cam_yaw), -cos(pc.cam_yaw)) * 8.0
		held.append(c + Vector3i(roundi(f.x), 0, roundi(f.y)))
		print("     held up at cell %s by %s" % [c, _what_is_there()])
	return [why == "", "%s: %.1f m, %d jumps, now at cell %s%s" % [what, way.size() * S, _jumps - j0, _cell(hero.global_position), "" if why == "" else " -- NOT: " + why]]


func _run() -> void:
	print("=== test_vault_crypt_walk ===")
	_body.radius = 0.29
	_body.height = 1.2
	LO = Vector2i(4, 2)
	HI = Vector2i(352, 302)
	HeroLook.set_creator_for_slot(0, CreatorRules.default_creator())
	d = load("res://scenes/dungeon/dungeon.tscn").instantiate()
	d.set("player_session_override", 1)
	cfg = d._ensure_scene_config()
	d.get_script().eased = not OS.get_cmdline_user_args().has("plant=crack")
	root.add_child(d)
	for _i in 120:
		await physics_frame
	hero = d.vault_hero
	pc = d.vault_hero_pc
	pc.force_captured_input_for_test = true
	var vf := d.get("vault_fight") as VaultFight
	if vf == null or vf.crypt == null:
		_ok("VK1", false, "the vault did not open with its crypt")
		_end()
		return
	var best := vf.crypt.bestiary
	var wight := best.the(COLD.WIGHT)
	var eel := best.the(COLD.EEL)
	var F := DungeonBuilder.FY
	var plates := vf.trap_points(cfg)
	var shun := func(c: Vector3i) -> bool: return plates.any(func(p: Vector2) -> bool: return p.distance_to(Vector2(c.x, c.z)) < 14.0)
	print("     set down at cell %s, health %.0f, in hand %s" % [_cell(hero.global_position), _hp(), vf.fight_archetype(0)])
	var legs: Array = []
	legs.append(await _leg("to the crack", func(c: Vector3i) -> bool: return absi(c.x - CRACK.x) < 6 and c.z < 108 and c.z > 102 and absi(c.y - F) < 5, shun))
	legs.append(await _leg("through it", func(c: Vector3i) -> bool: return absi(c.x - CRACK.x) < 12 and c.z < 82 and absi(c.y - F) < 5, shun))
	legs.append(await _leg("to the stair", func(c: Vector3i) -> bool: return c.x >= 292 and c.x < 300 and c.z > 19 and c.z < 29 and absi(c.y - F) < 5, shun))
	if not bool((legs[-1] as Array)[0]):
		for z in range(16, 90, 2):
			var l := ""
			for x in range(262, 330, 2):
				var c := "#"
				for f: Array in _floors_at(Vector2i(x, z)):
					if absi(int(f[0]) - F) < 8:
						c = "." if _room(Vector3i(x, f[0], z)) else "x"
				l += c
			print("     z%d %s" % [z, l])
	var asleep := not bool(wight.awake) and not bool(eel.awake)
	legs.append(await _leg("down it", func(c: Vector3i) -> bool: return c.x >= 336 and c.z > 19 and c.y < 16, shun))
	var told := vf.lodgers.said.has(VaultLodgers.line("crypt_clue"))
	for l: Array in legs:
		print("     %s" % l[1])
	print("     %d MB held" % (OS.get_static_memory_usage() / 1048576))
	_ok("VK1", legs.all(func(l: Array) -> bool: return bool(l[0])) and told and asleep and not hero.is_down(), "on his own feet into the crypt; told %s, both still %s; health %.0f" % [told, asleep, _hp()])
	if fail_n > 0:
		_end()
		return
	# VK2
	var brink := _on_floor_cell(Vector3i(296, 8, 80))
	var off := _on_floor_cell(Vector3i(312, 8, 56))
	var wet := func(c: Vector3i) -> bool: return best.wet.has(Vector2i(c.x, c.z))
	var to_brink := await _leg("to the water's brink", func(c: Vector3i) -> bool: return Vector2(c.x - brink.x, c.z - brink.z).length() < 6.0 and c.y < 14, wet)
	print("     %s; the eel's line told %s" % [to_brink[1], vf.lodgers.said.has(VaultLodgers.line("eel_clue"))])
	var hp0 := _hp()
	best.enemy_attack_resolved.connect(func(e: Dictionary) -> void: print("     %s %s: %s, %.0f health; he at cell %s" % [String(e.species), String(e.get("result", "")), "wet" if wet.call(_cell(hero.global_position)) else "dry", float(e.get("hp_lost", 0.0)), _cell(hero.global_position)]))
	best.cold_let_go.connect(func(_r: Dictionary, from: Vector3, to: Vector3) -> void: print("     a breath from cell %s to %s; the eel at %s, he at %s" % [_cell(from), _cell(to), Vector3i(eel.cell as Vector3), _cell(hero.global_position)]))
	var t := 0.0
	var drawn := 0.0
	var breaths := 0
	var away := off
	var least := 100.0
	while t < 90.0 and not best.caught and not hero.is_down():
		t += 1.0 / 60.0
		var gap := best.cell_to_world(Vector3(wight.cell)).distance_to(hero.global_position)
		var goal := brink
		if String(wight.special) == COLD.COLD:
			if drawn == 0.0:
				breaths += 1
				var at := Vector3(_cell(hero.global_position))         # out of its line is wherever he does not stand: from the brink to the dry
				away = brink if at.distance_to(Vector3(off)) < at.distance_to(Vector3(brink)) else off      # side and back, or he waits there for every breath
			drawn += 1.0 / 60.0
			goal = away if drawn > 0.6 else _cell(hero.global_position)       # he sees it draw, and goes
		else:
			drawn = 0.0
			if gap < 2.0 and float(wight.hold_t) <= 0.0:      # too near: he gives ground, to whichever place is farther from it
				goal = off if Vector3(off).distance_to(Vector3(wight.cell)) > Vector3(brink).distance_to(Vector3(wight.cell)) else brink
			elif gap < 2.0:
				goal = _cell(hero.global_position)
		var guard := String(wight.special) == "" and float(wight.hold_t) > 0.0 and gap < 2.2     # a plain blow is held off
		if guard:
			Input.action_press(&"block")
		else:
			Input.action_release(&"block")
		var w := _world(goal)
		var on := Vector2(w.x - hero.global_position.x, w.z - hero.global_position.z).length() > 0.2
		_face(w if on else best.cell_to_world(Vector3(wight.cell)))
		_go(on)
		if on and drawn > 0.6:                 # out of the line at a run: at a walk every breath caught him, and a long fight killed him
			Input.action_press(&"sprint")
		else:
			Input.action_release(&"sprint")
		await physics_frame
		least = minf(least, _hp())
	_go(false)
	Input.action_release(&"sprint")
	Input.action_release(&"block")
	_ok("VK2", best.caught and vf.lodgers.said.has(VaultLodgers.line("eel_caught")) and not hero.is_down(), "after %.0f s at the brink and %d breaths the eel is shut in the wight's ice; health %.0f of %.0f" % [t, breaths, _hp(), hp0])
	# VK3 asks after the way, not the fight: he climbs with his shield down and the wight at his heels, and in one run of three it
	# killed him on the stair, whatever the way was like. It stands still from here on (the crack's own fault, `plant=crack`, is found as before).
	best.hold_still = true
	var home: Array = []
	home.append(await _leg("up the stair", func(c: Vector3i) -> bool: return c.x >= 288 and c.x < 299 and c.z > 19 and c.z < 29 and absi(c.y - F) < 5, wet))
	home.append(await _leg("through the crack", func(c: Vector3i) -> bool: return absi(c.x - CRACK.x) < 14 and c.z > 102 and c.z < 110 and absi(c.y - F) < 5, shun))
	for l: Array in home:
		print("     %s" % l[1])
	_ok("VK3", home.all(func(l: Array) -> bool: return bool(l[0])) and _jumps == 0 and not hero.is_down(), "and out again into the hall, %d jumps on the whole way; health %.0f" % [_jumps, _hp()])
	_end()


## The bodies he leans on.
func _what_is_there() -> String:
	var out: Array[String] = []
	for i in hero.get_slide_collision_count():
		var c := hero.get_slide_collision(i).get_collider() as Node
		if c != null and absf(hero.get_slide_collision(i).get_normal().y) < 0.7:
			out.append("%s (cell %s)" % [d.get_path_to(c), _cell(hero.get_slide_collision(i).get_position())])
	return ", ".join(out) if not out.is_empty() else "nothing it can name"


func _end() -> void:
	print("SUMMARY test_vault_crypt_walk: %d passed, %d failed" % [pass_n, fail_n])
	HeroLook.clear_slots()
	quit(0 if fail_n == 0 else 1)
