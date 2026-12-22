extends SceneTree
## P3 combat-feel round five: the goblin pack fights fair until the hero gets greedy (DungeonBestiary, data:
## encounter_tuning.json barrow.species.goblin_tribe).
##   R1  Against a hero who stands and watches, no goblin begins a blow from outside the arc his guard covers.
##   R2  ... and no two wind up at once.
##   R3  Every goblin comes out of its burrow and gets its turn within 25 s.
##   R4  greed_swings blows in a row make him greedy; a guard ends it.
##   R5  Against a hero who never stops swinging, a fifth more blows begin, and some overlap or come from outside his guard.
##   R6  No blow goes through a wall, from either side (planted: without the wall both land).
##   R7  A foe behind a post steps round it to a clear line.
##   R8  A hero who stands in a foe's chest: it gives ground to a sword's length (planted: with _keep_off undone it stays).
##   R9  A body between the lens and its hero fades to a ghost; one beyond him, and any seen from his own eyes, does not.
## Run: godot --headless --path game --script res://world/dungeons/tests/test_pack_rules.gd

const Rig := preload("res://world/dungeons/tests/ws8b_barrow_rig.gd")
const DT := 1.0 / 60.0
const GUARD_DEG := 60.0

var _pass := 0
var _fail := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, got := "") -> void:
	print("  [%s] [%s] %s -- %s" % ["PASS" if ok else "FAIL", id, what, got])
	if ok:
		_pass += 1
	else:
		_fail += 1


func _run() -> void:
	print("=== PACK RULES ===")
	var main := Rig.build(42)
	var fair := _watch(main, false, 25.0)
	_ok("R1", int(fair.begun) >= 6 and int(fair.outside) == 0, "No blow begins outside the guard of a hero who watches", str(fair))
	_ok("R2", int(fair.together) == 0, "One winds up at a time", "%d overlaps" % fair.together)
	_ok("R3", int(fair.who) == int(fair.goblins), "Every goblin gets its turn", "%d of %d" % [fair.who, fair.goblins])
	var greedy := _watch(main, true, 25.0)
	_ok("R5", int(greedy.begun) >= int(fair.begun) * 1.2 and int(greedy.outside) + int(greedy.together) >= 1, "A hero who never stops swinging is set upon: more blows, and some together or from outside his guard", "%d blows against %d; %s" % [greedy.begun, fair.begun, str(greedy)])

	var holder := Node3D.new()
	root.add_child(holder)
	var best := Rig.bestiary(holder, main, false)
	var hero := Rig.hero(holder, 0, 2502)
	var t := EncounterTuning.species("goblin_tribe")
	var limit := int(t.get("greed_swings", 0))
	var at := 0
	for blow in range(1, 8):
		hero.fsm.swing_id += 1
		hero.fsm.state = ActionFSM.State.ACTIVE
		best.sim_time += 0.4
		if best._is_greedy(hero, t) and at == 0:
			at = blow
	hero.fsm.state = ActionFSM.State.BLOCK
	best.sim_time += DT
	var after := best._is_greedy(hero, t)
	_ok("R4", limit > 0 and at == limit and not after, "Greed sets in at blow greed_swings and a guard ends it", "at blow %d of %d, after a guard %s" % [at, limit, str(after)])
	holder.free()
	_walls_and_room(main)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_pass, _pass + _fail, _fail])
	quit(1 if _fail > 0 else 0)


func _walls_and_room(main: Dictionary) -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var best := Rig.bestiary(holder, main, false)
	var hero := Rig.hero(holder, 0, 2503)
	var plan: DungeonGrammar.Plan = main.built.plan
	var r: Dictionary = plan.rooms[plan.lairs["goblin_tribe"]]
	var mid := Vector3((r.lo.x + r.hi.x) / 2, r.floor_y, (r.lo.z + r.hi.z) / 2)
	var rec: Dictionary = best.occupants.filter(func(o: Dictionary) -> bool: return String(o.species) == "goblin_tribe")[0]
	Rig.freeze_others(best, [String(rec.id)])
	var foe := mid + Vector3(18, 0, 0)
	hero.global_position = best.cell_to_world(mid)
	hero.face_yaw = PI / 2.0
	hero.rotation.y = hero.face_yaw
	rec.cell = foe
	rec.awake = true
	var stone := VoxelVolume.new()
	stone.create((main.built.volume as VoxelVolume).get_size())
	var had := best._walls
	best._walls = stone
	var mv := {"reach_m": 1.2, "arc_deg": 120.0, "damage": 1.0, "damage_mult": 1.0}
	var open_foe := String(best._blow(rec, hero, 1.0).get("result", ""))
	var open_hit := bool(best.apply_player_melee_hit(hero.global_position, Vector3.RIGHT, mv, hero.global_position).get("hit", false))
	for z in range(-3, 4):
		for y in 32:
			stone.set_voxel(int(mid.x) + 9, int(mid.y) + y, int(mid.z) + z, 1)
	var post_foe := String(best._blow(rec, hero, 1.0).get("result", ""))
	var post_hit := bool(best.apply_player_melee_hit(hero.global_position, Vector3.RIGHT, mv, hero.global_position).get("hit", false))
	_ok("R6", open_foe != "missed" and open_hit and post_foe == "missed" and not post_hit, "A wall between them stops both blows; without it both land",
		"open: %s, %s; walled: %s, %s" % [open_foe, open_hit, post_foe, post_hit])
	rec.reel_t = 0.0
	rec.hold_t = 0.0
	for i in 40:
		if not best._step_round(rec, Rig.rows(hero)):
			break
	_ok("R7", not best.wall_between(rec.cell, best.world_to_cell(hero.global_position)), "It steps round the post", "to %s from %s" % [rec.cell, foe])
	best._walls = had
	rec.cell = mid + Vector3(8, 0, 0)
	rec.reel_t = 0.0
	rec.hold_t = 0.0
	var gap0 := best.cell_to_world(rec.cell).distance_to(hero.global_position)
	for i in 20:
		best._keep_off(Rig.rows(hero), 0.1)
	var gap1 := best.cell_to_world(rec.cell).distance_to(hero.global_position)
	var want := best.PLAYER_RADIUS_M + best._girth(rec, hero.global_position) + 0.7
	_ok("R8", gap0 < want and gap1 >= want, "It gives ground to a sword's length", "%.2f m, then %.2f m of %.2f" % [gap0, gap1, want])
	var cam := Camera3D.new()
	holder.add_child(cam)
	cam.current = true
	best._rows = Rig.rows(hero)
	cam.global_position = hero.global_position + Vector3(-3.3, 1.9, 0.0)
	var between := best._ghost(rec, hero.global_position + Vector3(-1.5, 0.0, 0.1), 0.0)
	var beyond := best._ghost(rec, hero.global_position + Vector3(1.4, 0.0, 0.0), 0.0)
	cam.global_position = hero.global_position + Vector3(0.0, 1.5, 0.0)
	var own_eyes := best._ghost(rec, hero.global_position + Vector3(1.0, 0.0, 0.0), 0.0)
	_ok("R9", between > 0.6 and beyond == 0.0 and own_eyes == 0.0, "Only a body that covers the hero fades", "between %.2f, beyond %.2f, his own eyes %.2f" % [between, beyond, own_eyes])
	holder.free()


## The pack against a hero at the middle of the warren for `secs`: he faces +z all the while, unhurt.
func _watch(main: Dictionary, swinging: bool, secs: float) -> Dictionary:
	var holder := Node3D.new()
	root.add_child(holder)
	var best := Rig.bestiary(holder, main, false)
	var hero := Rig.hero(holder, 0, 2501)
	var plan: DungeonGrammar.Plan = main.built.plan
	var r: Dictionary = plan.rooms[plan.lairs["goblin_tribe"]]
	hero.global_position = best.cell_to_world(Vector3((r.lo.x + r.hi.x) / 2, r.floor_y, (r.lo.z + r.hi.z) / 2))
	var pack: Array = best.occupants.filter(func(o: Dictionary) -> bool: return String(o.species) == "goblin_tribe")
	Rig.freeze_others(best, pack.map(func(o: Dictionary) -> String: return String(o.id)))
	var up := {}
	var out := {"begun": 0, "outside": 0, "together": 0, "who": 0, "goblins": pack.size(), "worst_deg": 0.0}
	var who := {}
	for i in int(secs / DT):
		hero.fsm.state = ActionFSM.State.ACTIVE if swinging else ActionFSM.State.IDLE
		if swinging and i % 36 == 0:
			hero.fsm.swing_id += 1
		hero.hp = 100.0
		hero.vitals.hp = 100.0
		best.tick_combat(DT, Rig.rows(hero))
		var now := 0
		for o: Dictionary in pack:
			var winding := (o.ai as MonsterAI).state == &"telegraph"
			now += int(winding)
			if winding and not up.get(o.id, false):
				out.begun += 1
				who[o.id] = true
				var to := best.cell_to_world(o.cell) - hero.global_position
				var off := absf(rad_to_deg(angle_difference(hero.rotation.y, atan2(to.x, to.z))))
				out.worst_deg = snappedf(maxf(out.worst_deg, off), 1.0)
				out.outside += int(off > GUARD_DEG)
				out.together += int(now > 1)
			up[o.id] = winding
	out.who = who.size()
	holder.free()
	return out
