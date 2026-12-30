extends SceneTree
## Every swing of a sword cost a frame of 90 to 140 ms: the body was posed some 65 times a tick, 36 of them to choose the leading edge
## anew twice a tick, up to 32 to go through the blade's way step by step though nobody stood near it (RigActor._sweep_substeps).
##   SC1  between two places of a weapon it is never further aside than RigActor.aside says (every arm, blow and stretch of the way)
##   SC2  a swing in the air poses the body a few times a tick, and chooses its edge once
##   SC3  the same blows at the same people, set anywhere about him, on their feet and lying, one and two at a time: the same are struck,
##        at the same moment, in the same place, as when every step of the way is gone through
##   SC4  the same for the valley's fighters (EncounterActor, who sweep by themselves), and a blow into the air costs them as little
##   SC5  a two-edged blade does not turn over in a cut: never by more than a quarter from one tick to the next (it did up to three times in
##        a cut from the left), and an edge leads: within EDGE_DEG of the way the tip goes at that moment
## `--planted`: SC5 with half a turn in the middle of the plan, SC1 with no room aside, SC2 as it was, SC3 and SC4 with a way asked too narrowly: each must fail.
##   godot --headless --fixed-fps 60 --path game --script res://tests/world/test_swing_cost.gd [-- --planted]

const ARMS := ["arming_sword", "rondel_dagger", "flanged_mace", "ash_spear", "great_dane_axe", "fist"]
const DIRS: Array[StringName] = [&"right", &"left", &"overhead", &"thrust"]

const EDGE_DEG := 45.0       # (the row prints what it is; the corner in the keys at the cut's middle is the worst of it)

var fails := 0
var planted := false
var arena: RigArena


func ok(id: String, good: bool, t: String) -> void:
	print("[%s] %s %s" % ["PASS" if good else "FAIL", id, t])
	fails += int(not good)


func _initialize() -> void:
	planted = OS.get_cmdline_user_args().has("--planted")
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _f(n: int) -> void:
	for i in n:
		await physics_frame


func _hero(arm: String, view: StringName) -> RigActor:
	var pc := RigWorld.spawn_player(arena, arena.ground(96, 96, 0.5), PI, arena.mat, arena.glow)
	pc.actor.actor_id = 1
	pc.set_view(view)
	var lo := WeaponLoadoutController.new(0)
	lo.clear_loadout()
	if arm != "fist":
		lo.equip_slot(1, arm)
		lo.select_slot(1)
	SceneGear.arm(pc.actor, null, lo)
	if CombatProfiles.has_archetype(arm):
		CombatProfiles.bind(pc.actor.fsm, arm, view)
	if (pc.actor.weapon == null) != (arm == "fist"):
		ok("SC0", false, "%s is not in his hand" % arm)
	return pc.actor


func _clear() -> void:
	for c: Node in arena.get_children():
		if c is RigActor or c is VoxelRig:
			c.queue_free()
	await _f(2)


func _ways() -> void:
	var worst := 0.0
	var over := 0
	var asked := 0
	var at := ""
	for arm: String in ARMS:
		var p := _hero(arm, &"tp")
		await _f(10)
		for dir: StringName in DIRS:
			for heavy: bool in [false, true]:
				p.vitals.stamina = p.vitals.max_stamina
				p.command(&"attack_press", {"dir": dir})
				if not heavy:
					p.command(&"attack_release")
				for i in 110:
					if heavy and i == 45:
						p.command(&"attack_release")
					await physics_frame
					if p.fsm.state == ActionFSM.State.ACTIVE:
						break
				if p.fsm.state != ActionFSM.State.ACTIVE:
					continue
				var c := p.style.clip(p.fsm.clip)
				var a0 := float(c.active[0])
				var a1 := float(c.active[1])
				for part: float in [RigActor.TICK_PART, 0.25, 0.12, 0.05]:       # the longest tick it is asked for, a common one, a few steps
					var len := (a1 - a0) * part
					for k in 5:
						var t0 := lerpf(a0, a1 - len, k / 4.0)
						p._pose_at(t0)
						var from := p.weapon_segment()
						p._pose_at(t0 + len)
						var to := p.weapon_segment()
						var room := 0.0 if planted else RigActor.swings_aside(from, to)
						for j in range(1, 8):
							p._pose_at(t0 + len * j / 8.0)
							var seg := p.weapon_segment()
							for e in 2:
								var d := Geometry3D.get_closest_point_to_segment(seg[e], from[e], to[e]).distance_to(seg[e])
								asked += 1
								over += int(d > room)
								if d > room:
									print("     over: %s %s %s, %.2f of the cut from %.3f, %.3f m aside where %.3f m is allowed" % [arm, dir, "heavy" if heavy else "light", part, t0, d, room])
								if d > worst:
									worst = d
									at = "%s %s %s, %.2f of the cut, %.2f m aside where %.2f m is allowed" % [arm, dir, "heavy" if heavy else "light", part, d, room]
				for i in 120:
					await physics_frame
					if not p.fsm.is_attack():
						break
		await _clear()
	ok("SC1", asked > 5000 and over == 0, "%d places asked, %d further aside than allowed; furthest: %s" % [asked, over, at])


func _air() -> void:
	RigActor.way_known = not planted
	RigActor.edge_once = not planted
	for arm: String in ["arming_sword", "rondel_dagger", "ash_spear"]:
		var p := _hero(arm, &"tp")
		await _f(12)
		for dir: StringName in [&"right", &"left", &"overhead"]:
			p.vitals.stamina = p.vitals.max_stamina
			p.command(&"attack_press", {"dir": dir})
			p.command(&"attack_release")
			var live := 0
			var per: Array[int] = []
			for i in 110:
				var had := p.poses_made
				await physics_frame
				if p.fsm.state == ActionFSM.State.ACTIVE:
					live += 1
				if p.poses_made > had:
					per.append(p.poses_made - had)
				if live > 0 and not p.fsm.is_attack():
					break
			per.sort()
			var most := per[-1] if not per.is_empty() else 0
			var next := per[-2] if per.size() > 1 else 0
			# one tick holds the plan (18 poses, 24 for a haft); no other more than the few that end the way
			ok("SC2", live > 0 and most <= 32 and next <= 8, "%s %s: %d live ticks, poses a tick %s" % [arm, dir, live, per])
		await _clear()
	RigActor.way_known = true
	RigActor.edge_once = true


func _edge_kept() -> void:
	for arm: String in ["arming_sword", "rondel_dagger"]:
		var turned := 0.0
		var off := 0.0
		var sum := 0.0
		var n := 0
		var turns := 0
		var cuts := 0
		for view: StringName in [&"tp", &"fp"]:
			var p := _hero(arm, view)
			await _f(12)                                  # (his hand is still on the way from the hilt)
			for dir: StringName in [&"right", &"left", &"overhead"]:
				for heavy: bool in [false, true]:
					p.vitals.stamina = p.vitals.max_stamina
					p.command(&"attack_press", {"dir": dir})
					if not heavy:
						p.command(&"attack_release")
					var z := Vector3.ZERO
					var began := false
					var plant := planted
					for i in 130:
						if heavy and i == 45:
							p.command(&"attack_release")
						await physics_frame
						var live := p.fsm.state == ActionFSM.State.ACTIVE
						if plant and live:
							plant = false
							for k in range(6, RigActor.HAFT_STEPS):
								p._haft_plan[k] += PI
						if began and not p.fsm.is_attack():
							break
						began = began or p.fsm.is_attack()
						var b := p.weapon.global_transform.basis.orthonormalized()
						if z != Vector3.ZERO and p.fsm.is_attack():
							var by := rad_to_deg((z - b.y * z.dot(b.y)).angle_to(b.z))
							turned = maxf(turned, by)
							turns += int(by > 90.0)
							if live:
								# (the travel at this very moment: between two ticks it turns by up to 50 degrees)
								var ct := p.fsm.clip_t
								var act: Array = p.style.clip(p.fsm.clip).active       # (not over the corner where the coil ends)
								p._pose_at(minf(maxf(ct, float(act[0])) + 0.003, float(act[1])))
								var way := (p.weapon.get_node("Tip") as Node3D).global_position
								p._pose_at(clampf(ct - 0.003, float(act[0]), float(act[1]) - 0.003))
								way -= (p.weapon.get_node("Tip") as Node3D).global_position
								p._pose_at(ct)
								way -= b.y * way.dot(b.y)
								var d := rad_to_deg(b.z.angle_to(way))
								d = minf(d, 180.0 - d)
								off = maxf(off, d)
								sum += d
								n += 1
						z = b.z
					cuts += 1
			await _clear()
		ok("SC5", cuts == 12 and n > 20 and turns == 0 and off <= EDGE_DEG, "%s, %d cuts: turned over %d times, by %.0f degrees in a tick at the most; the edge %.1f degrees off its way on the average, %.0f at the most (%d ticks)" % [arm, cuts, turns, turned, sum / maxi(n, 1), off, n])


## One blow at people standing where `rng` puts them; everything that came of it, as text. (Not the damage: its roll goes on from blow to
## blow within one run. tools/perf/swing_table.gd holds that against each other, one run old and one new.)
func _blow(arm: String, dir: StringName, view: StringName, places: Array, lying: bool) -> Array[String]:
	var out: Array[String] = []
	seed(3)
	var p := _hero(arm, view)
	var foes: Array[NpcDummy] = []
	for i in places.size():
		var at: Array = places[i]
		foes.append(RigWorld.spawn_dummy(arena, p.global_position + (at[0] as Vector3), at[1], arena.mat, arena.glow, RigWorld.look(2 + i), 2 + i, &"", &"default", {}, 10 + i))
	await _f(10)
	if lying:
		foes[0].vitals.hp = 0.0
		foes[0].call(&"_fall", {attacker = null, family = &"blade", dtype = "cut", zone = &"torso", kind = &"swing", heavy = false, push = Vector3.ZERO, dir = Vector3.BACK, damage = 50.0}, Vector3(0, 0, -1), 0)
		await _f(75)
	p.hit_dealt.connect(func(i: Dictionary) -> void:
		out.append("%d %s %s at %.7f, %s" % [(i.target as RigActor).actor_id, i.get("zone", ""), i.get("bone", ""), p.fsm.clip_t, (i.get("point", Vector3.ZERO) as Vector3).snappedf(0.0001)]))
	p.command(&"attack_press", {"dir": dir})
	p.command(&"attack_release")
	var ran := 0
	for i in 100:
		await physics_frame
		ran += int(p.fsm.is_attack())
		if ran > 0 and not p.fsm.is_attack():
			break
	out.append("%d ticks, %s" % [ran, foes.map(func(f: RigActor) -> String: return str(f.dead))])
	await _clear()
	return out


func _same() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var struck := 0
	var other: Array[String] = []
	var n := 0
	for k in 72:
		var arm: String = ARMS[k % ARMS.size()]
		var dir := DIRS[rng.randi() % 4]
		var view: StringName = &"fp" if k % 5 == 4 else &"tp"
		var lying := k % 6 == 5 or k % 9 == 2
		var places: Array = []
		for i in 1 + int(k % 3 == 0):
			var a := rng.randf_range(-1.2, 1.2)
			places.append([Vector3(sin(a), 0.0, -cos(a)) * rng.randf_range(0.6, 2.0 if arm in ["ash_spear", "great_dane_axe"] else 1.3), rng.randf() * TAU])
		RigActor.way_known = false
		var was := await _blow(arm, dir, view, places, lying)
		RigActor.way_known = true
		RigActor.wide_mult = -1.0 if planted else 1.0
		var now := await _blow(arm, dir, view, places, lying)
		RigActor.wide_mult = 1.0
		n += 1
		struck += was.size() - 1
		if was != now:
			other.append("%s %s %s: %s / %s" % [arm, dir, places, was, now])
	ok("SC3", struck > 30 and other.is_empty(), "%d blows, %d people struck, %d blows another way: %s" % [n, struck, other.size(), other.slice(0, 2)])


## One blow of a fighter of the valley at `at` (RigActors stand there): what came of it, and the most poses of any tick but the dearest.
func _their_blow(arch: String, dir: StringName, heavy: bool, at: Array) -> Array:
	var out: Array[String] = []
	seed(3)
	var e := EncounterActor.new()
	arena.add_child(e)
	e.setup_fighter(RigParts.villager(RigWorld.look(5)), RigWorld.style(&"default"), arch, "steel", "", 50)
	var here := arena.ground(96, 96, 0.5)
	e.place(here, PI)
	var foes: Array[NpcDummy] = []
	for i in at.size():
		foes.append(RigWorld.spawn_dummy(arena, here + (at[i][0] as Vector3), at[i][1], arena.mat, arena.glow, RigWorld.look(2 + i), 2 + i, &"", &"default", {}, 10 + i))
		foes[i].hit_taken.connect(func(h: Dictionary) -> void:
			out.append("%d %s at %.7f, %s" % [i, h.get("zone", ""), e.fsm.clip_t, (h.get("point", Vector3.ZERO) as Vector3).snappedf(0.0001)]))
	await _f(8)
	e.targets = foes
	if not e.begin({"id": "t", "windup_s": 0.45, "active_s": 0.13, "recover_s": 0.4, "dir": dir, "heavy": heavy, "damage": 12.0, "poise": 5.0, "guard_break": false, "kind": &"swing", "seg": &""}):
		out.append("no blow")
	var per: Array[int] = []
	for i in 100:
		var had := e.poses_made
		await physics_frame
		e.encounter_tick(1.0 / 60.0)
		per.append(e.poses_made - had)
		if i > 3 and not e.fsm.is_attack():
			break
	per.sort()
	await _clear()
	return [out, per[-2], per.size()]


func _theirs() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 22
	var struck := 0
	var most := 0
	var other: Array[String] = []
	for k in 40:
		var arch: String = ["arming_sword", "ash_spear", "great_dane_axe", "flanged_mace"][k % 4]
		var at: Array = []
		for i in 1 + int(k % 3 == 0):
			var a := rng.randf_range(-1.0, 1.0)
			var far := k % 5 == 4                          # near enough to be asked for, too far to be met
			at.append([Vector3(sin(a), 0.0, -cos(a)) * (3.7 if far else rng.randf_range(0.7, 1.7)), rng.randf() * TAU])
		var dir := DIRS[rng.randi() % 3]
		RigActor.way_known = false
		var was := await _their_blow(arch, dir, k % 2 == 1, at)
		RigActor.way_known = not planted or k % 5 != 4
		RigActor.wide_mult = -1.5 if planted else 1.0
		var now := await _their_blow(arch, dir, k % 2 == 1, at)
		RigActor.wide_mult = 1.0
		struck += (was[0] as Array).size()
		if k % 5 == 4:
			most = maxi(most, now[1])
		if was[0] != now[0] or was[2] != now[2]:
			other.append("%s %s %s: %s / %s" % [arch, dir, at, was, now])
	RigActor.way_known = true
	ok("SC4", struck > 15 and other.is_empty() and most <= 8, "40 blows, %d people struck, %d blows another way; at nobody's body at most %d poses a tick: %s" % [struck, other.size(), most, other.slice(0, 2)])


func _run() -> void:
	arena = RigArena.new()
	arena.empty = true
	root.add_child(arena)
	await _f(2)
	await _ways()
	await _air()
	await _edge_kept()
	await _same()
	await _theirs()
	print("RESULT %d failed" % fails)
	quit(1 if fails > 0 else 0)
