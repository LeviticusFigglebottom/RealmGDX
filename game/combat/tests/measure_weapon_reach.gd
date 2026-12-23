extends SceneTree
## Measures what each weapon's swing really covers, on the hero's own rig with the voxel weapon in hand.
## For each of the 12 archetypes it equips the hero as the valley does (family by hands, the moveset's stance,
## the third-person profile), plays every swing direction light and heavy through the real ActionFSM and
## RigAnimator, and on each ACTIVE physics frame records the weapon's Tip in the hero's own frame
## (x = his left, z = forward, origin between the feet).
##   tip_len_m   fist to Tip along the weapon
##   reach_m     farthest the Tip gets from the hero's axis, flat, during ACTIVE, inside AIM_DEG of straight ahead: the
##               reach a player judges his distance by, and the number data/combat/profiles.json must match (P07). Cuts
##               only (right, left, overhead)
##   thrust_reach_m  the same for the thrusts, light and heavy: a lunge carries the point much further than a cut does
##   side_reach_m  the same outside AIM_DEG: how far the cut swings out beside him. Information only; whether something
##               there is hit is decided by the edge's own contact (game/combat/feel/melee_contact.gd)
##   fwd_m       farthest the Tip gets straight ahead (z) during ACTIVE
##   arc_deg     [min, max] bearing of the Tip from straight ahead while it is at least 60% of reach_m out
##               (+ = the hero's left)
## The numbers in data/combat/profiles.json (reach_m, thrust_reach_m, arc_deg) are set from this table.
## Run: godot --headless --fixed-fps 60 --path game --script res://combat/tests/measure_weapon_reach.gd [-- out=<json>]

const DIRS: Array[StringName] = [&"right", &"left", &"overhead", &"thrust"]

const AIM_DEG := 30.0
const STEPS := 8                  # points filled in between two frames: at 40 m/s the Tip moves 0.6 m a frame

var _only := ""          # one archetype: its row is printed and put into the file, the rest is left as it is
var _items := PackedStringArray()   # items=<weapon ids>: their own models and numbers, printed only
var _out := "res://../docs/combat-profiles/measured_reach.json"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("items="):
			_items = a.substr(6).split(",")
		elif a.begins_with("only="):
			_only = a.substr(5)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var arena := RigArena.new()
	arena.empty = true
	root.add_child(arena)
	await _frames(2)
	var a := RigWorld.spawn_actor(arena, arena.ground(96, 96, 0.5), 0.0, arena.mat, arena.glow, GearLayers.hero_desc(), &"blade")
	await _frames(20)
	var lo := WeaponLoadoutController.new(0)
	var rows := {}
	var names: Array[String] = WeaponKit.list_archetypes() + ([WeaponLoadoutController.UNARMED] as Array[String])
	if not _items.is_empty():
		names.assign(Array(_items))
	for arch: String in names:
		if _only != "" and arch != _only:
			continue
		lo.equip_slot(1, arch, "steel", "")
		lo.select_slot(1)
		var mv := lo.get_active_moveset()
		var fam := SceneGear.family_of(lo)
		a.family = fam
		a.fsm.family = fam if fam != &"" else &"blade"
		a.anim.family = fam
		a.set_weapon_stance(StringName(String(mv.get("stance_id", "blade_1h"))))
		var w := lo.build_active_weapon_node()
		a.rig.hold(&"weapon_r", w)
		a.weapon = w
		if not _items.is_empty():
			var ld := lo.get_active_loadout()
			w = WeaponMeshFactory.build_item(WeaponMeshFactory.model_of(arch, String(ld["archetype"])), String(ld["archetype"]), "steel")
			a.rig.hold(&"weapon_r", w)
			a.weapon = w
			var key := "%s:%s" % [ld["archetype"], arch]
			CombatProfiles.bind(a.fsm, key, &"tp")
			var p := CombatProfiles.resolve(key, "tp")
			print("%s as %s; the table says reach %s, thrust %s" % [arch, ld["archetype"], p.get("reach_m"), p.get("thrust_reach_m")])
		else:
			CombatProfiles.bind(a.fsm, arch, &"tp")
		await _frames(30)
		var tip := func() -> Vector3: return a.weapon_segment()[1]      # a weapon's Tip, or the fist
		var row := {"family_rig": String(fam), "stance": String(mv.get("stance_id", "")), "tip_len_m": snappedf((w.get_node("Tip") as Node3D).position.length() if w != null else 0.12, 0.001),
			"chain": [], "swings": {}}
		for d: StringName in CombatData.simple_chain(fam):
			(row["chain"] as Array).append(String(d))
		var best := 0.0
		var best_thrust := 0.0
		var best_fwd := 0.0
		var best_side := 0.0
		var lo_b := 999.0
		var hi_b := -999.0
		for heavy: bool in [false, true]:
			for d: StringName in DIRS:
				if arch == "recurve_bow":
					continue                      # no melee swing: the bow draws and looses
				a.vitals.stamina = a.vitals.max_stamina
				a.fsm.begin_attack(d, heavy)
				var pts: Array[Vector3] = []
				var guard := 0
				while a.fsm.is_attack() and guard < 400:
					await physics_frame
					guard += 1
					if a.fsm.state == ActionFSM.State.ACTIVE:
						a.rig.sync_skin()
						pts.append(a.global_transform.affine_inverse() * (tip.call() as Vector3))
				a.fsm.release_attack()
				await _frames(24)
				var r := 0.0
				var f := 0.0
				var ahead := 0.0
				var side := 0.0
				for i in pts.size():
					var p := pts[i]
					var r1 := Vector2(p.x, p.z).length()
					r = maxf(r, r1)
					f = maxf(f, p.z)
					var b1r := atan2(p.x, p.z)
					var q := pts[maxi(i - 1, 0)]
					var r0 := Vector2(q.x, q.z).length()
					var b0r := atan2(q.x, q.z)
					for k in STEPS + 1:
						var t := float(k) / STEPS
						var rk := lerpf(r0, r1, t)
						if absf(rad_to_deg(wrapf(lerp_angle(b0r, b1r, t), -PI, PI))) <= AIM_DEG:
							ahead = maxf(ahead, rk)
						else:
							side = maxf(side, rk)
				var b0 := 999.0
				var b1 := -999.0
				for p: Vector3 in pts:
					if Vector2(p.x, p.z).length() >= r * 0.6 and p.z > 0.0:
						var b := rad_to_deg(atan2(p.x, p.z))
						b0 = minf(b0, b)
						b1 = maxf(b1, b)
				(row["swings"] as Dictionary)["%s_%s" % ["heavy" if heavy else "light", d]] = {"frames": pts.size(), "reach_m": snappedf(ahead, 0.01), "side_reach_m": snappedf(side, 0.01),
					"fwd_m": snappedf(f, 0.01), "arc_deg": [snappedf(b0, 1.0), snappedf(b1, 1.0)]}
				if d == &"thrust":
					best_thrust = maxf(best_thrust, ahead)
				elif String(d) in (row["chain"] as Array) or (heavy and d == &"overhead"):
					best = maxf(best, ahead)
					best_side = maxf(best_side, side)
					best_fwd = maxf(best_fwd, f)
					lo_b = minf(lo_b, b0)
					hi_b = maxf(hi_b, b1)
		row["reach_m"] = snappedf(best, 0.01) if best > 0.0 else null
		row["thrust_reach_m"] = snappedf(best_thrust, 0.01) if best_thrust > 0.0 else null
		row["side_reach_m"] = snappedf(best_side, 0.01) if best > 0.0 else null
		row["fwd_m"] = snappedf(best_fwd, 0.01) if best > 0.0 else null
		row["arc_deg"] = [snappedf(lo_b, 1.0), snappedf(hi_b, 1.0)] if best > 0.0 else null
		rows[arch] = row
		print("%-18s %-6s len %.2f  reach %.2f  thrust %.2f  side %.2f  fwd %.2f  arc %s  chain %s" % [arch, fam, row["tip_len_m"], best, best_thrust, best_side, best_fwd, str(row["arc_deg"]), str(row["chain"])])
		if arch == "recurve_bow":
			row["swings"] = {}
		for k: String in row["swings"]:
			print("    %-16s %s" % [k, str(row["swings"][k])])
	if not _items.is_empty():
		quit(0)
		return
	if _only != "":
		var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_out))
		(doc["archetypes"] as Dictionary)[_only] = rows[_only]
		var f1 := FileAccess.open(_out, FileAccess.WRITE)
		f1.store_string(JSON.stringify(doc, "  ") + "\n")
		f1.close()
		quit(0)
		return
	# Knockback: how far one landed blow really moves a standing dummy (RigActor path; WeaponKit.FAMILY.knock).
	var knocks := {}
	for case: Array in [["arming_sword", false], ["arming_sword", true], ["great_dane_axe", false], ["great_dane_axe", true],
			["rondel_dagger", false], ["rondel_dagger", true], ["flanged_mace", true], ["ash_spear", true]]:
		var arch2: String = case[0]
		lo.equip_slot(1, arch2, "steel", "")
		lo.select_slot(1)
		var mv2 := lo.get_active_moveset()
		var fam2: StringName = &"heavy" if int(mv2.get("hands", 1)) >= 2 else &"blade"
		a.family = fam2
		a.fsm.family = fam2
		a.anim.family = fam2
		a.set_weapon_stance(StringName(String(mv2.get("stance_id", "blade_1h"))))
		var w2 := lo.build_active_weapon_node()
		a.rig.hold(&"weapon_r", w2)
		a.weapon = w2
		a._seg_prev = []
		CombatProfiles.bind(a.fsm, arch2, &"tp")
		var stand := float((rows[arch2] as Dictionary)["reach_m"]) * 0.8
		var at := a.global_position + a.global_transform.basis.z * stand
		var dm := RigWorld.spawn_dummy(arena, at, a.rotation.y + PI, arena.mat, arena.glow, RigWorld.look(2), 2)
		dm.max_hp = 9999.0
		dm.vitals.hp = 9999.0
		await _frames(20)
		var p0 := dm.global_position
		var n0 := a.hits_log.size()
		a.vitals.stamina = a.vitals.max_stamina
		a.fsm.begin_attack(&"right", case[1])
		await _frames(150)
		var moved := Vector2(dm.global_position.x - p0.x, dm.global_position.z - p0.z).length()
		var res := String(a.hits_log[-1].result) if a.hits_log.size() > n0 else "miss"
		var key := "%s_%s" % [arch2, "heavy" if case[1] else "light"]
		knocks[key] = {"stand_off_m": snappedf(stand, 0.01), "result": res, "moved_m": snappedf(moved, 0.01), "knock_mps": float(a.hits_log[-1].knock) if a.hits_log.size() > n0 else 0.0}
		print("knock %-26s %s" % [key, str(knocks[key])])
		dm.queue_free()
		await _frames(10)
	var f2 := FileAccess.open(_out, FileAccess.WRITE)
	if f2 != null:
		f2.store_string(JSON.stringify({"doc": "game/combat/tests/measure_weapon_reach.gd: the Tip of each voxel weapon during ACTIVE frames, hero frame, metres and degrees.", "archetypes": rows, "knockback": knocks}, "  ") + "\n")
		f2.close()
	quit(0)
