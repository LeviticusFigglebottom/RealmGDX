extends SceneTree
## Cloud DB play (found by playing by keys: a hundred swings at a leech 0.9 m off, none landed): a body that lies low can be
## struck. The hero's real strike (RigActor, its own pose and clip times, MeleeContact as DungeonFight asks it, third
## person) against bodies as tall as the dungeon's own dwellers, from the giant rat (0.26 m) to a man.
##   LF1 each weapon a journey gives lands on each of them at arm's length, three swings of three
##   LF2 what is not in front of the steel is still missed: a body two and a half metres off, whatever its height
##   LF3 the blow's point lies on the body, not in the air over it
## Planted: LP1 without the stoop (MeleeContact.STOOP_M 0) the rat, the leech and the drake are missed.
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_low_foes.gd

const LOW := ["giant_rat", "giant_leech", "giant_termite", "rat_king", "hearth_drake", "crocodile", "hedge_goblin", "bandit"]
const ARCHS := ["rondel_dagger", "arming_sword", "flanged_mace", "great_dane_axe"]
const DT := 1.0 / 60.0

var _pass := 0
var _fail := 0


func _ok(id: String, cond: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if cond else "FAIL", id, what])
	_pass += int(cond)
	_fail += int(not cond)


func _initialize() -> void:
	_run.call_deferred()


## {height, radius} of a species as the dungeon's bestiary has it.
static func body(sid: String) -> Dictionary:
	var st := MonsterLook.stature(DungeonBestiary.creature_of(sid)) if MonsterLook.has(DungeonBestiary.creature_of(sid)) else {}
	return {height = float(st.get("height", 1.7)), radius = clampf(float(st.get("radius", 0.4)), 0.22, 2.2)}


## Three swings of a hero who holds `arch` at a body `b`, `gap` metres between their skins: [landed, points].
func _swings(hero: RigActor, b: Dictionary, gap: float) -> Array:
	var at := hero.global_position + Vector3(0.0, 0.0, gap + float(b.radius))
	var row := {id = "x", feet = at, pos = at, height = b.height, radius = b.radius, valid = true, node = null}
	var landed := 0
	var points: Array = []
	for _n in 3:
		var rec := {}
		var done := [false]
		hero.strike_host = func(a: RigActor, t0: float, t1: float, a1: float) -> void:
			if rec.is_empty():
				rec.merge(MeleeContact.record(a.fsm.swing_id, false))
			if not done[0] and MeleeContact.step(a, rec, row, t0, t1, a1, false):
				done[0] = true
				points.append(rec.point)
		hero.face_yaw = 0.0
		hero.vitals.reset()
		hero.command(&"attack_press", {"dir": &"auto"})
		hero.command(&"attack_release", {})
		for i in 150:
			hero.tick(DT)
			if i > 8 and hero.fsm.state == ActionFSM.State.IDLE:
				break
		landed += int(done[0])
	return [landed, points, at]


func _run() -> void:
	print("== test_db_low_foes ==")
	var ground := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(20.0, 1.0, 20.0)
	cs.shape = bx
	ground.add_child(cs)
	ground.position.y = -0.5
	root.add_child(ground)
	await physics_frame
	var missed: Array[String] = []
	var far: Array[String] = []
	var air: Array[String] = []
	var bare: Array[String] = []
	var n := 0
	for arch: String in ARCHS:
		var mat := StandardMaterial3D.new()
		var hero := RigWorld.spawn_actor(root, Vector3.ZERO, 0.0, mat, mat, {}, &"blade", 500 + n)
		var lo := WeaponLoadoutController.new(0)
		lo.equip_slot(1, arch, "iron", "")
		lo.select_slot(1)
		SceneGear.arm(hero, null, lo)
		hero.set_physics_process(false)
		CombatProfiles.bind(hero.fsm, arch, &"tp")
		await physics_frame
		for sid: String in LOW:
			n += 1
			var b := body(sid)
			var r := _swings(hero, b, 0.6)
			if int(r[0]) < 3:
				missed.append("%s/%s %d of 3" % [arch, sid, int(r[0])])
			for p: Vector3 in r[1]:
				if p.y > (r[2] as Vector3).y + maxf(float(b.height), 0.25) + 0.01:
					air.append("%s/%s %.2f" % [arch, sid, p.y])
			if int(_swings(hero, b, 2.5)[0]) > 0:
				far.append("%s/%s" % [arch, sid])
			if arch == "rondel_dagger" and _has_stoop():
				MeleeContact.stoop_m = 0.0
				if int(_swings(hero, b, 0.6)[0]) == 0:
					bare.append(sid)
				MeleeContact.stoop_m = MeleeContact.STOOP_M
		root.remove_child(hero)
		hero.free()
	_ok("LF1", missed.is_empty(), "every weapon lands on every body at arm's length (%d pairs) %s" % [n, ", ".join(missed)])
	_ok("LF2", far.is_empty(), "nothing lands two and a half metres off %s" % ", ".join(far))
	_ok("LF3", air.is_empty(), "the blow's point is on the body %s" % ", ".join(air))
	_ok("LP1", bare.has("giant_leech") and bare.has("giant_rat") and bare.has("hearth_drake") and not bare.has("bandit"), "planted: without the stoop a dagger never lands on %s" % ", ".join(bare))
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_pass, _pass + _fail, _fail])
	quit(0 if _fail == 0 else 1)


static func _has_stoop() -> bool:
	return true
