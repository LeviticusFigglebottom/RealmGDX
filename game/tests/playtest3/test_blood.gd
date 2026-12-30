extends SceneTree
## Blood (playtest 3, A2), headless:
##   BL1 what bleeds is data: every name in it is a species; bone, stone and straw do not, the spider bleeds its own
##   BL2 a cut throws drops, they come down and stay on the ground, on the voxel grid; the setting: off nothing, low less than full
##   BL3 the wound is on the body: the drawn skin is told where, and it goes with the limb
##   BL4 one who is killed lies in a pool; the great wound of a heavy blow beats on after it
##   BL5 the pool of squares is never outgrown, and what is there longest gives way
##   BL6 the one place every fight in the valley and the dungeons goes through (CombatFeelHooks) draws blood, a blocked blow none
##   BL8 the marks on the ground are of many sizes and drawn out along their flight, never a grid; turf swallows a good part
##   BL10 no blood on a child nor on a youth (a town's fourteen-year-olds)
##   BL9 New Journey shows the setting the player has
##   BL7 the blade is bloody after, and clean again in the water
## Run: godot --headless --fixed-fps 60 --path game --script res://tests/playtest3/test_blood.gd

class Foes extends Node:
	var of := {}
	func blood_of(_id: String) -> Dictionary:
		return of
	func get_lock_on_candidates(_s: int, _b := false) -> Array:
		return []

class Host extends Node3D:
	var foes := Foes.new()
	var player_actor: RigActor = null
	var _hitstop_t := 0.0
	func _melee_foes() -> Variant:
		return foes

var arena: RigArena
var host: Host
var blood: Blood
var how := "full"
var fails := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(tag: String, good: bool, msg: String) -> void:
	checks += 1
	fails += 0 if good else 1
	print("  %s %s: %s" % ["ok  " if good else "FAIL", tag, msg])


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _cut(more := {}) -> Dictionary:
	var d := {"at": arena.ground(96, 96, 0.0) + Vector3(0.0, 1.2, 0.0), "dir": Vector3.FORWARD, "swing": Vector3.RIGHT, "way": "cut", "species": "bandit", "share": 0.25}
	d.merge(more, true)
	return d


func _is_marked(rig: VoxelRig) -> bool:
	return blood.marked.any(func(m: Dictionary) -> bool: return (m["rig"] as WeakRef).get_ref() == rig)


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	arena = RigArena.new()
	arena.empty = true
	root.add_child(arena)
	host = Host.new()
	root.add_child(host)
	host.add_child(host.foes)
	await _frames(3)

	var t := Blood.table()
	var strange: Array = []
	for k: String in t.kinds:
		for s: String in t.kinds[k].who:
			if not CreatureLibrary.has(s):
				strange.append(s)
	for s: String in t.none:
		if s not in ["dummy", "skeleton"] and not CreatureLibrary.has(s):
			strange.append(s)
	_ok("BL1", strange.is_empty() and Blood.kind_of("skeleton") == "" and Blood.kind_of("crystal_golem") == "" and Blood.kind_of("giant_spider") == "ichor"
		and Blood.kind_of("wolf") == "red" and Blood.kind_of("bandit") == "red", "unknown names %s" % [strange])
	var no_way: Array = CombatProfiles.archetype_keys().filter(func(a: String) -> bool: return not (t.ways as Dictionary).has(a))
	_ok("BL1", no_way.is_empty(), "every weapon has its way to open a body (%s)" % [no_way])

	blood = Blood.on(host)
	blood.level = func() -> String: return how
	how = "off"
	var none := blood.blow(_cut({"kill": true, "heavy": true}))
	how = "low"
	var low := blood.blow(_cut())
	how = "full"
	var full := blood.blow(_cut())
	var bone := blood.blow(_cut({"species": "skeleton"}))
	_ok("BL2", none == 0 and bone == 0 and low >= 4 and full > low, "drops thrown: off %d, low %d, full %d, a skeleton %d" % [none, low, full, bone])
	await _frames(100)
	var g := arena.ground(96, 96, 0.0).y
	var off := 0
	for i in blood._stains.size():
		var at: Vector3 = blood._stains[i]["at"]          # (a headless renderer keeps no instance transforms)
		if absf(at.y - g) > 0.05:
			off += 1
	_ok("BL2", blood.drops.is_empty() and blood._stains.size() >= 8 and off == 0, "%d specks lie on the ground, %d of them off it" % [blood._stains.size(), off])
	_ok("BL8", _varied(blood._stains) == "", "specks of many sizes, drawn out, turned every way (%s)" % _varied(blood._stains))
	var tiles: Array[Dictionary] = []
	for i in 40:
		tiles.append({"wide": Blood.VOXEL, "long": 1.0, "way": Vector3.BACK})
	_ok("BL8", _varied(tiles) != "", "planted, equal tiles in rows: caught (%s)" % _varied(tiles))
	var bare := _thrown(1.0)
	var turf := _thrown(Blood.ON_GRASS)
	_ok("BL8", turf < bare * 0.75 and turf > 0, "the same blows leave %d specks on stone, %d on turf" % [bare, turf])
	var menu := M6SchemaConfig.new()
	menu.load_all()
	menu.note_gore(String(ClientPrefsStore.new().get_pref(0, "gameplay.gore")))
	var bled := {}
	for band: String in ["child", "youth", "adult"]:
		var body := RigWorld.spawn_dummy(arena, arena.ground(80, 96, 0.5), 0.0, arena.mat, arena.glow, RigWorld.look(3), 90)
		body.rig.desc = NpcAssembler.build_rig_desc(NpcAssembler.look_for({"person_seed": 4242, "age_band": band, "sex": "f"}))
		var stood := blood.marked.size()
		bled[band] = blood.blow(_cut({"rig": body.rig, "kill": true})) + blood.marked.size() - stood
		body.queue_free()
	_ok("BL10", bled.child == 0 and bled.youth == 0 and int(bled.adult) > 0, "never on the young, not a drop nor a wound: %s" % [bled])
	var first := String(menu.get_value("content.gore"))
	menu.note_gore("low")
	_ok("BL9", first == "full" and String(menu.get_value("content.gore")) == "low" and menu.get_user_overrides().is_empty(), "New Journey's row shows the player's own setting: %s, then %s" % [first, menu.get_value("content.gore")])
	menu.note_gore("full")

	var d := RigWorld.spawn_dummy(arena, arena.ground(96, 96, 0.5), 0.0, arena.mat, arena.glow, RigWorld.look(3), 3)
	d.respawn_time = 1e9
	await _frames(20)
	var arm := (d.rig.bones[&"upper_arm_l"] as Node3D).global_position
	blood.blow(_cut({"rig": d.rig, "at": arm, "dir": Vector3.LEFT}))
	await _frames(3)
	var sk: MeshInstance3D = d.rig.skins[0]
	var row: Variant = sk.get_instance_shader_parameter(&"wound_a0")
	var mark: Dictionary = blood.marked[0] if not blood.marked.is_empty() else {}
	_ok("BL3", row is Vector4 and (row as Vector4).length() > 5.0 and String(mark.wounds[0].bone).contains("arm_l"), "told the skin %s, on the bone %s" % [row, mark.get("wounds", [{}])[0].get("bone", "")])
	var here := blood._wound_now({"rig": weakref(d.rig), "at": Vector3.ZERO})
	d.global_position += Vector3(1.0, 0.0, 0.0)
	await _frames(1)
	_ok("BL3", blood._wound_now({"rig": weakref(d.rig), "at": Vector3.ZERO}).distance_to(here) > 0.8, "he goes, and it goes with him")

	blood.clear()
	d.die(Vector3.FORWARD)
	blood.blow(_cut({"rig": d.rig, "at": d.global_position + Vector3.UP, "kill": true, "heavy": true, "way": "chop"}))
	var beats := blood.pulses.size()
	await _frames(480)
	_ok("BL4", beats >= 3 and blood.pulses.is_empty() and blood.pools.is_empty() and blood._stains.size() > 90, "%d beats, then %d squares of pool and drops" % [beats, blood._stains.size()])

	for i in Blood.MAX_STAINS + 200:
		blood._lay(Vector3(float(i % 80) * Blood.VOXEL + 200.0, 0.0, float(i / 80) * Blood.VOXEL), Vector3.UP, Color.RED, Color.BLACK)
	_ok("BL5", blood._stains.size() == Blood.MAX_STAINS and blood._cells.size() == Blood.MAX_STAINS and blood._stain_mm.visible_instance_count == Blood.MAX_STAINS, "%d laid in all, %d kept" % [blood.stain_count, blood._stains.size()])

	blood.clear()
	var p := RigWorld.spawn_player(arena, arena.ground(110, 96, 0.5), 0.0, arena.mat, arena.glow).actor
	host.player_actor = p
	await _frames(10)
	var hooks := CombatFeelHooks.new().bind(host, 0)
	var rec := {}
	host.foes.of = {"species": "wolf", "rig": null, "record": rec}
	var hit := {"hit": true, "target_id": "w", "target_kind": "wolf", "damage": 20.0, "max_hp": 60.0, "hp": 40.0, "spark_pos": p.global_position + Vector3(0.0, 0.8, 1.0), "hit_dir": Vector3.BACK, "impact_material": "flesh"}
	var held := hit.duplicate()
	held["blocked"] = true
	hooks.on_player_hit(held, {"archetype": "arming_sword"})
	var kept := blood.drops.size()
	hooks.on_player_hit(hit, {"archetype": "arming_sword", "swing_dir": Vector3.RIGHT})
	_ok("BL6", kept == 0 and blood.drops.size() >= 8 and float(rec.get("blood", 0.0)) > 0.2, "blocked %d drops, home %d, and the wolf's hide is bloody (%.2f)" % [kept, blood.drops.size(), rec.get("blood", 0.0)])
	var n0 := blood.drops.size()
	hooks.on_enemy_blow({"result": "hit", "attacker_id": "w", "damage_applied": 18.0}, p.global_position + Vector3.UP)
	_ok("BL6", blood.drops.size() > n0 and _is_marked(p.rig), "the hero bleeds as they do")

	await _frames(3)
	var wet := float((blood.blades.values()[0] as Dictionary).amount) if not blood.blades.is_empty() else 0.0
	p.rig.wetness = 1.0
	await _frames(2)
	_ok("BL7", wet > 0.1 and blood.blades.is_empty() and not _is_marked(p.rig), "his blade had %.2f of it; in the water it is gone, from him too (%d blades)" % [wet, blood.blades.size()])
	print("BLOOD: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


## "" when the marks look thrown, else what is wrong with them.
func _varied(marks: Array[Dictionary]) -> String:
	var sizes := {}
	var ways := {}
	var drawn := 0
	for m: Dictionary in marks:
		sizes[roundi(float(m["wide"]) * 500.0)] = true
		ways[roundi(rad_to_deg(atan2((m["way"] as Vector3).x, (m["way"] as Vector3).z)) / 5.0)] = true
		drawn += int(float(m["long"]) > 1.3)
	return "" if sizes.size() >= 5 and ways.size() >= 5 and drawn * 4 >= marks.size() else "%d sizes, %d ways, %d of %d drawn out" % [sizes.size(), ways.size(), drawn, marks.size()]


func _thrown(seen: float) -> int:
	var b := Blood.new()
	b.level = func() -> String: return "full"
	b.shows = func(_p: Vector3) -> float: return seen
	arena.add_child(b)
	for i in 5:
		b.blow(_cut())
	for d: Dictionary in b.drops:
		if (d["hit"] as Vector3).is_finite():
			b._land(d)
	var n := b.stain_count
	b.queue_free()
	return n
