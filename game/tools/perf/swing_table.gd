extends SceneTree
## Every swing written down: what it struck, where, when, how hard, and how the striker's whole body stood after each tick of it, with what
## the ticks cost. Two versions of the code (or `old=1`, the shortcuts off, against none) must write the same table.
##   godot --headless --fixed-fps 60 --path game --script res://tools/perf/swing_table.gd -- [table=<file>] [old=1]

const DIRS: Array[StringName] = [&"right", &"left", &"overhead", &"thrust"]
const ARMS: Array[StringName] = [&"arming_sword", &"rondel_dagger", &"flanged_mace", &"ash_spear", &"great_dane_axe", &"fist"]

var arena: RigArena
var rows: Array[String] = []
var bodies: Array[String] = []
var table := ""
var only := ""            # arms=arming_sword: that one alone
var us := {}
var off := PackedStringArray()
var edges := {}           # arm -> [live ticks, those with an edge chosen, sum of the edge's degrees off its way, worst at the fastest tick, changes of edge]
var poses := 0
var _rig: Script = load("res://actors/player/rig_actor.gd")


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("table="):
			table = a.substr(6)
		elif a.begins_with("arms="):
			only = a.substr(5)
		elif a == "old=1":
			off = PackedStringArray(["steps_known", "edge_once", "way_known"])
		elif a.begins_with("off="):               # off=way_known: that one alone as it was
			off = a.substr(4).split(",")
	for sw: String in off:
		_rig.set(sw, false)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


## `who`: "one" before him, "two" side by side, "lying" one down at his feet, "far" out of any reach, "none".
func _swing(fam: StringName, dir: StringName, heavy: bool, view: StringName, who: String) -> void:
	var pc := RigWorld.spawn_player(arena, arena.ground(96, 96, 0.5), PI, arena.mat, arena.glow)
	var p := pc.actor
	p.actor_id = 1
	pc.set_view(view)
	var lo := WeaponLoadoutController.new(0)          # armed as every scene arms him (SceneGear)
	lo.clear_loadout()
	if fam != &"fist":
		lo.equip_slot(1, String(fam))
		lo.select_slot(1)
	SceneGear.arm(p, null, lo)
	if CombatProfiles.has_archetype(String(fam)):
		CombatProfiles.bind(p.fsm, String(fam), view)
	if (p.weapon == null) != (fam == &"fist"):
		print("SWING FAIL %s is not in his hand" % fam)
	var foes: Array[NpcDummy] = []
	var spots: Array = {"one": [Vector3(0, 0, -1.05)], "two": [Vector3(-0.35, 0, -1.0), Vector3(0.45, 0, -1.05)], "lying": [Vector3(0, 0, -0.9)], "far": [Vector3(0.4, 0, -3.6)], "none": []}[who]
	for i in spots.size():
		foes.append(RigWorld.spawn_dummy(arena, p.global_position + (spots[i] as Vector3), 0.0, arena.mat, arena.glow, RigWorld.look(2 + i), 2 + i, &"", &"default", {}, 10 + i))
	await _frames(14)
	if who == "lying":
		foes[0].vitals.hp = 0.0
		foes[0].call(&"_fall", {attacker = null, family = &"blade", dtype = "cut", zone = &"torso", kind = &"swing", heavy = false, push = Vector3.ZERO, dir = Vector3.BACK, damage = 50.0}, Vector3(0, 0, -1), 0)
		await _frames(60)
	var name_ := "%s %s %s %s %s" % [fam, dir, "heavy" if heavy else "light", view, who]
	var t0 := p._clock
	p.hit_dealt.connect(func(i: Dictionary) -> void:
		var at: Vector3 = i.get("point", Vector3.ZERO)
		rows.append("%s: struck %d at %.6f clip %.8f zone %s bone %s damage %.6f heavy %s point %.7f %.7f %.7f stop %.6f" % [name_, (i.target as RigActor).actor_id, p._clock - t0, p.fsm.clip_t, i.get("zone", ""), i.get("bone", ""), float(i.get("damage", 0.0)), i.get("heavy", false), at.x, at.y, at.z, p.fsm.hitstop]))
	p.command(&"attack_press", {"dir": dir})
	if not heavy:
		p.command(&"attack_release")
	var ran := 0
	for i in 110:
		if heavy and i == 45:
			p.command(&"attack_release")
		var t := Time.get_ticks_usec()
		await physics_frame
		var cost := Time.get_ticks_usec() - t
		if p.fsm.is_attack():
			ran += 1
			var k := "%s %s" % [fam, "live" if p.fsm.state == ActionFSM.State.ACTIVE else "else"]
			var u: Array = us.get(k, [0, 0, 0])
			us[k] = [u[0] + cost, u[1] + 1, maxi(u[2], cost)]
		var seg := p.weapon_segment()
		_edge(fam, p, i == 0)
		var stands: Array = [seg, p.fsm.clip_t, p.fsm.state, p.fsm.hitstop, p.vitals.stamina]
		for b: StringName in p.rig.bones:
			stands.append((p.rig.bones[b] as Node3D).global_transform)
		if p.weapon != null:
			stands.append(p.weapon.global_transform)
		bodies.append("%s tick %d: %d" % [name_, i, hash(var_to_bytes(stands))])
		if ran > 0 and not p.fsm.is_attack():
			break
	if _cut.size() == 4 and fam != &"fist":
		var ck := "%s %s" % [fam, dir]
		cuts[ck] = (cuts.get(ck, []) as Array) + [_cut]
	rows.append("%s: over after %d ticks, foes %s" % [name_, ran, foes.map(func(f: RigActor) -> String: return "%.4f %s" % [f.vitals.hp, f.dead])])
	for c: Node in arena.get_children():
		if c is RigActor or c is VoxelRig:
			c.queue_free()
	await _frames(3)


## How the leading edge lies to the tip's way this tick (the nearer edge, for an arm with two).
var _tip_was := Vector3.ZERO
var _side_was := 0
var _kept := 0
var _z_was := Vector3.ZERO
var _cut := [0, 0, 0, 0]            # this cut: changes of the edge in the live part, outside of it; turns of the blade seen, the same
var cuts := {}                       # "arm dir" -> every cut's _cut
var _fast := 0.0
func _edge(fam: StringName, p: RigActor, first: bool) -> void:
	var tip_n := p.weapon.get_node_or_null("Tip") as Node3D if p.weapon != null else null
	if tip_n == null:
		return
	var tip := tip_n.global_position
	var way := tip - _tip_was
	_tip_was = tip
	if first:
		_side_was = 0
		_fast = 0.0
		_z_was = Vector3.ZERO
		_cut = [0, 0, 0, 0]
		return
	if GearHolds.edge(p.weapon) == &"two" and not GearHolds.rolls(p.weapon) and p.fsm.is_attack():
		# a change of the leading edge, by the choice kept and by the blade as it is drawn: turned more than a quarter round since the last tick
		var by := p.weapon.global_transform.basis.orthonormalized()
		var live := p.fsm.state == ActionFSM.State.ACTIVE
		var s1 := int(p.get(&"_edge_side"))
		_cut[0 if live else 1] += int(s1 != 0 and _kept != 0 and s1 != _kept)
		var z := (_z_was - by.y * _z_was.dot(by.y)).normalized() if _z_was != Vector3.ZERO else by.z
		_cut[2 if live else 3] += int(z.dot(by.z) < 0.0)
		_z_was = by.z
		_kept = s1
	else:
		_kept = 0
	if p.fsm.state != ActionFSM.State.ACTIVE or p.fsm.hitstop > 0.0 or p.fsm.dir == &"thrust" or GearHolds.edge(p.weapon) == &"none":
		return
	var b := p.weapon.global_transform.basis.orthonormalized()
	way -= b.y * way.dot(b.y)
	if way.length() < 0.02:
		return
	var deg := rad_to_deg(b.z.angle_to(way))
	if GearHolds.edge(p.weapon) == &"two":
		deg = minf(deg, 180.0 - deg)
	var e: Array = edges.get(fam, [0, 0, 0.0, 0.0, 0])
	var side := int(p.get(&"_edge_side"))
	e[0] += 1
	e[1] += int(side != 0)
	e[2] += deg
	if way.length() > _fast:
		_fast = way.length()
		e[3] = maxf(e[3], deg)
	e[4] += int(side != 0 and _side_was != 0 and side != _side_was)
	_side_was = side
	edges[fam] = e


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	arena = RigArena.new()
	arena.empty = true
	root.add_child(arena)
	await _frames(2)
	for fam: StringName in ARMS:
		if only != "" and String(fam) != only:
			continue
		for dir: StringName in DIRS:
			for heavy: bool in [false, true]:
				for view: StringName in [&"tp", &"fp"]:
					for who: String in (["one", "two", "lying", "far", "none"] if view == &"tp" else ["one"]):
						seed(3)
						await _swing(fam, dir, heavy, view, who)
	for k: String in us:
		print("SWING COST %-14s %6.0f us a tick, longest %6d (%d ticks)" % [k, float(us[k][0]) / us[k][1], us[k][2], us[k][1]])
	for k: String in cuts:
		var all: Array = cuts[k]
		var n := func(f: Callable) -> int: return all.filter(f).size()
		if n.call(func(c: Array) -> bool: return c != [0, 0, 0, 0]) > 0:
			print("SWING CUTS %-22s %3d cuts: edge changed in %d, twice or more in %d; in the live part in %d (%d times), outside %d times; blade seen to turn in %d cuts, live %d times, outside %d" % [k, all.size(),
				n.call(func(c: Array) -> bool: return c[0] + c[1] > 0), n.call(func(c: Array) -> bool: return c[0] + c[1] > 1), n.call(func(c: Array) -> bool: return c[0] > 0),
				all.reduce(func(a: int, c: Array) -> int: return a + c[0], 0), all.reduce(func(a: int, c: Array) -> int: return a + c[1], 0),
				n.call(func(c: Array) -> bool: return c[2] + c[3] > 0), all.reduce(func(a: int, c: Array) -> int: return a + c[2], 0), all.reduce(func(a: int, c: Array) -> int: return a + c[3], 0)])
	for k: StringName in edges:
		var e: Array = edges[k]
		print("SWING EDGE %-14s %4d live ticks, an edge chosen in %4d, changed in %3d; %.1f deg off its way on the average, worst at the fastest %.0f" % [k, e[0], e[1], e[4], e[2] / e[0], e[3]])
	print("SWING TABLE %d rows %d, %d bodies %d, %d struck" % [rows.size(), hash(rows), bodies.size(), hash(bodies), rows.filter(func(r: String) -> bool: return r.contains(": struck")).size()])
	if table != "":
		var f := FileAccess.open(table, FileAccess.WRITE)
		f.store_string("\n".join(rows + bodies) + "\n")
		f.close()
	arena.queue_free()
	await _frames(3)
	quit(0)
