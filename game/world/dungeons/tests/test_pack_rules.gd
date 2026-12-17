extends SceneTree
## P3 combat-feel round five: the goblin pack fights fair until the hero gets greedy (DungeonBestiary, data:
## encounter_tuning.json barrow.species.goblin_tribe).
##   R1  Against a hero who stands and watches, no goblin begins a blow from outside the arc his guard covers.
##   R2  ... and no two wind up at once.
##   R3  Every goblin comes out of its burrow and gets its turn within 25 s.
##   R4  greed_swings blows in a row make him greedy; a guard ends it.
##   R5  Against a hero who never stops swinging, a fifth more blows begin, and some overlap or come from outside his guard.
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
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_pass, _pass + _fail, _fail])
	quit(1 if _fail > 0 else 0)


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
