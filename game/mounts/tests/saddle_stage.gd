extends RefCounted
## A field for fighting from the saddle: the real horse, a rider with a loadout, and foes that answer the hero's own strike
## pipeline (DungeonFight, MeleeContact). Shared by test_saddle_fight.gd and tools/combat_anim/saddle_dump.gd. Headless or not.

const DT := 1.0 / 60.0


## What DungeonFight asks of a scene, for one rider.
class Host extends RefCounted:
	var actor: RigActor
	var loadout: WeaponLoadoutController
	var foes := Foes.new()

	func fight_actor(_s: int) -> RigActor: return actor
	func fight_ctrl(_s: int) -> PlayerController: return null
	func fight_loadout(_s: int) -> WeaponLoadoutController: return loadout
	func fight_foes(_s: int) -> Object: return foes
	func fight_profile(_s: int) -> String: return "tp"
	func fight_archetype(_s: int) -> String: return String(loadout.get_active_loadout().get("archetype", "arming_sword"))
	func fight_aim_ray(_s: int) -> Dictionary: return {"origin": actor.global_position + Vector3.UP * 1.4, "forward": actor.global_basis.z}
	func fight_shot_exclude(_s: int) -> Array[RID]: return []
	func fight_feel(_s: int) -> CombatFeelHooks: return null
	func fight_trail(_s: int) -> WeaponTrailVfx: return null
	func fight_weapons(_s: int) -> Array: return [null, null]
	func fight_combat_sys() -> CombatSys: return null
	func fight_audio(_s: int) -> WorldAudioBridge: return null
	func fight_hitstop(_s: int, _t: float) -> void: pass


class Foes extends RefCounted:
	var men: Array[RigActor] = []
	var hits: Array[Dictionary] = []

	func get_lock_on_candidates(_slot: int, _facing := false) -> Array:
		var out: Array = []
		for m in men:
			out.append({"id": m.name, "valid": true, "node": m, "feet": m.global_position, "point": m.global_position + Vector3.UP * 1.2, "radius": 0.4, "height": 1.75, "yaw": m.rotation.y})
		return out

	func apply_player_melee_hit(_o: Vector3, _d: Vector3, mv: Dictionary, _at: Vector3, _slot := 0) -> Dictionary:
		var r := {"hit": true, "target_id": String(mv.get("target_id", "")), "damage": 20.0 * float(mv.get("dmg_mult", 1.0)), "contact": mv.get("contact_point")}
		hits.append(r)
		return r


var root: Node
var hb: HorseBody
var rider: RigActor
var host := Host.new()
var fight: DungeonFight
var told: Array = []                  # [kind, result] of every blow SaddleFight told of
var tick_n := 0


func build(p_root: Node, weapon: String, board := "", drawn := false, at := Vector3.ZERO, ground: HorseTerrain = null) -> void:
	root = p_root
	var mat := StandardMaterial3D.new()
	hb = HorseBody.new()
	root.add_child(hb)
	hb.set_physics_process(false)
	hb.setup("bramble", ground if ground != null else HorseTerrain.new(), drawn)
	hb.place(at, 0.0)                        # facing +z
	rider = RigWorld.spawn_actor(root, at, 0.0, mat, mat, GearLayers.hero_desc(&"soldier"))
	rider.standalone = false
	rider.collision_layer = 0
	host.actor = rider
	host.loadout = WeaponLoadoutController.new(0)
	fight = DungeonFight.new(host)
	rider.strike_host = func(a: RigActor, t0: float, t1: float, a1: float) -> void: fight.on_strike(0, a, t0, t1, a1)
	arm(weapon, board)
	hb.mode = &"ridden"
	hb.rider = rider
	rider.carrier = hb
	rider.anim.ready = true
	var f := SaddleFight.new(hb, rider)
	f.foes = func() -> Array: return host.foes.get_lock_on_candidates(0)
	f.land_lance = func(row: Dictionary, at: Vector3, speed: float) -> Dictionary: return fight.land_lance(0, row, at, 1.0 + speed / 5.0, 40.0)
	f.struck.connect(func(kind: StringName, res: Dictionary) -> void: told.append([kind, res]))
	rider.saddle = f
	hb._place_rider()
	run(0.7)


func arm(weapon: String, board := "") -> void:
	var a := GearHolds.archetype(weapon)
	var mv := WeaponLoadoutController.get_moveset_profile(a, "", board != "", "steel")
	host.loadout.equip_slot(1, a, "steel", board)
	host.loadout.select_slot(1)
	var item := GearHolds.make(weapon)
	var fam: StringName = &"heavy" if int(mv.get("hands", 1)) >= 2 else &"blade"
	rider.family = fam
	rider.fsm.family = fam
	rider.anim.family = fam
	rider.set_weapon_stance(StringName(String(mv.get("stance_id", "blade_1h"))))
	rider.rig.hold(&"weapon_r", null)
	rider.rig.hold(&"weapon_l", null)
	if a == "recurve_bow" and not GearHolds.model(item) in ["crossbow", "sling"]:
		rider.rig.hold(&"weapon_l", item)
	else:
		rider.rig.hold(&"weapon_r", item)
	rider.weapon = item
	if board != "":
		rider.rig.hold(&"weapon_l", WeaponKit.make_shield(board))
	CombatProfiles.bind(rider.fsm, CombatProfiles.held_key(a, String(mv.get("weapon_id", ""))), &"tp")


func foe(at: Vector3, yaw := PI) -> RigActor:
	var mat := StandardMaterial3D.new()
	var m := RigWorld.spawn_actor(root, at, yaw, mat, mat, GearLayers.hero_desc(&"knight"))
	m.standalone = false
	m.name = "foe%d" % (host.foes.men.size() + 1)
	m._pose(m.anim.evaluate(DT))
	host.foes.men.append(m)
	return m


func clear_foes() -> void:
	for m in host.foes.men:
		m.queue_free()
	host.foes.men.clear()
	host.foes.hits.clear()
	told.clear()


func go(dir: Vector3, sprint := false) -> void:
	rider.command(&"move", {"dir": dir, "sprint": sprint, "ahead": true})


## One tick as the scene runs it: she moves, he is carried, she is drawn.
func step() -> void:
	tick_n += 1
	if not (rider.fsm.hitstop > 0.0):
		hb.tick(DT)
		hb.animate(DT)
	rider.tick(DT)


func run(secs: float, each := Callable()) -> void:
	for i in roundi(secs / DT):
		step()
		if each.is_valid() and bool(each.call()):
			return


## Up to speed along +z, with the way behind her that a charge needs.
func gallop(secs := 4.0) -> void:
	go(Vector3(0, 0, 1), true)
	run(secs)


func free_all() -> void:
	clear_foes()
	rider.carrier = null
	hb.rider = null
	rider.queue_free()
	hb.queue_free()
