extends SceneTree
## Phase 6A Verification Suite: 12-Archetype PBR Weapon Arsenal, 3 Off-Hand Shields,
## 5 Smithing Material Tiers, 42-Weapon Mapping, WeaponKit Backward Compatibility,
## WeaponTrailVfx Ribbon & Sparks, RangedArrowProjectile Ballistics & Lodge Pool,
## WeaponLoadoutController 4-Slot Registry, Zero-Orphan Teardown & Bit-Identical Digest.
##
## Run TWICE headless and assert identical P6A_WEAPONS_DIGEST:
##   Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path game --script res://combat/tests/test_overhaul_p6a_weapons.gd

const VALID_STANCES := [
	"blade_1h", "blade_2h", "heavy_2h", "polearm",
	"dagger", "bow_draw", "staff_channel", "shield_guard",
]

var _passed := 0
var _failed := 0
var _base_orphans := 0
var _digest_payload := {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _check(cond: bool, label: String, detail: String = "") -> bool:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, ("" if detail.is_empty() else " -- " + detail)])
	else:
		_failed += 1
		printerr("  [FAIL] %s%s" % [label, ("" if detail.is_empty() else " -- " + detail)])
	return cond


func _settle(n: int = 3) -> void:
	for _i in n:
		await process_frame


func _orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _run() -> void:
	print("==========================================================================")
	print("PHASE 6A -- WEAPON SMITHY, SHIELDS, TRAILS, ARROWS & LOADOUT VERIFICATION")
	print("==========================================================================")

	await _settle(2)
	_base_orphans = _orphans()

	_test_weapon_factory_archetypes_and_tiers()
	_test_shields_factory()
	_test_42_weapons_and_shields_mapping()
	_test_weapon_kit_bridge()
	_test_loadout_controller()
	_test_weapon_trail_vfx()
	await _test_ranged_arrow_projectile()
	await _test_teardown_and_digest()

	print("==========================================================================")
	print("P6A_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	print("==========================================================================")
	quit(0 if _failed == 0 else 1)


func _test_weapon_factory_archetypes_and_tiers() -> void:
	print("\n=== 1. WeaponMeshFactory: 12 Archetypes x 5 Material Tiers & Interactive Rigs ===")
	var archs := WeaponMeshFactory.list_archetypes()
	_check(archs.size() == 12, "Exactly 12 playable weapon archetypes registered", "count=%d" % archs.size())

	var stats := {}
	var all_valid := true
	var all_pbr := true
	var two_hand_grip_ok := true

	for arch: String in archs:
		var node := WeaponMeshFactory.build_weapon(arch, "steel")
		var mesh_mi := node.get_node_or_null("Mesh") as MeshInstance3D
		var base_s := node.get_node_or_null("BaseSocket") as Marker3D
		var tip_s := node.get_node_or_null("TipSocket") as Marker3D
		var base_l := node.get_node_or_null("Base") as Node3D
		var tip_l := node.get_node_or_null("Tip") as Node3D
		var tris := WeaponMeshFactory.count_node_triangles(node)
		var surfs := WeaponMeshFactory.count_node_surfaces(node)
		var seg_len := base_s.position.distance_to(tip_s.position) if (base_s != null and tip_s != null) else 0.0

		var ok_one := (
			node != null
			and mesh_mi != null and mesh_mi.mesh != null
			and base_s != null and tip_s != null
			and base_l != null and tip_l != null
			and seg_len > 0.15
			and tris >= 80
			and surfs >= 1 and mesh_mi.mesh.get_surface_count() == 1
		)
		if not ok_one:
			all_valid = false
			printerr("    invalid weapon %s: tris=%d surfs=%d seg=%.3f" % [arch, tris, surfs, seg_len])

		# Voxel gear (VOXEL_GEAR_SPEC 4, G-1): one surface, and the one shared rig material, so a weapon
		# is one draw. (Before the overhaul this asserted a smooth multi-surface triplanar PBR mesh.)
		var found_metal_pbr := true
		for mi_node: Node in _find_mesh_instances(node):
			var mi := mi_node as MeshInstance3D
			if mi.mesh == null:
				continue
			for si in mi.mesh.get_surface_count():
				if mi.mesh.surface_get_material(si) != RigBake.material():
					found_metal_pbr = false
		if not found_metal_pbr or not bool(node.get_meta(&"gear_voxel", false)):
			all_pbr = false
			printerr("    %s is not voxel gear on the shared rig material" % arch)

		if int(WeaponMeshFactory.ARCHETYPE_HANDS[arch]) >= 2:
			# The bow's second hand is on the string (StringNock), every other 2H weapon's on the haft (GripL).
			var off_hand := "StringNock" if arch == "recurve_bow" else "GripL"
			if node.get_node_or_null(off_hand) == null:
				two_hand_grip_ok = false
				printerr("    missing %s marker on 2H weapon %s" % [off_hand, arch])

		stats[arch] = {
			"tris": tris,
			"surfs": surfs,
			"seg_m": snappedf(seg_len, 0.001),
		}
		print("    weapon %-18s | tris=%4d | surfaces=%d | sweep_len=%.3f m" % [arch, tris, surfs, seg_len])
		node.free()

	_check(all_valid, "All 12 weapon archetypes build valid single-surface voxel rigs with BaseSocket/TipSocket & >=80 tris")
	_check(all_pbr, "All 12 weapon archetypes are voxel gear drawn with the one shared rig material (RigBake.material)")
	_check(two_hand_grip_ok, "All 2-handed archetypes expose an off-hand IK socket (GripL; StringNock on the bow)")

	# Verify all 5 material finish tiers + masterwork rune inlay glow
	var tiers := WeaponMeshFactory.list_material_tiers()
	var tier_albedos := {}
	var tier_ok := tiers.size() == 5
	var masterwork_has_glow := false
	var gear_mats: Array = VoxelGear.item("spell_staff").get("materials", [])
	for tier: String in tiers:
		var sw := WeaponMeshFactory.build_weapon("arming_sword", tier)
		var mi := sw.get_node("Mesh") as MeshInstance3D
		# The tier is baked into the voxels' vertex colours: record the mean colour of the mesh per tier.
		var cols: PackedColorArray = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		var sum := Color(0, 0, 0)
		for col: Color in cols:
			sum += col
		var n := maxf(float(cols.size()), 1.0)
		tier_albedos[tier] = [snappedf(sum.r / n, 0.01), snappedf(sum.g / n, 0.01), snappedf(sum.b / n, 0.01)]
		if cols.is_empty() or String(sw.get_meta(&"material_tier", "")) != tier:
			tier_ok = false
		sw.free()
	var distinct := {}
	for tier: String in tier_albedos:
		distinct[str(tier_albedos[tier])] = true
	tier_ok = tier_ok and distinct.size() == tiers.size()
	for gm: Dictionary in gear_mats:
		if bool(gm.get("glow", false)):
			masterwork_has_glow = true     # glow is a voxel material now (the staff's crystal), not a rune surface
	_check(tier_ok and masterwork_has_glow, "All 5 material tiers (iron/steel/bronze/silvered/masterwork_gilt) build with distinct voxel colours & the staff crystal is a glow material",
		"albedos=%s" % [tier_albedos])

	# Verify Recurve Bow live set_draw_amount(): the string and nocked arrow come back, the limbs change frame
	var bow := WeaponMeshFactory.build_weapon("recurve_bow", "steel") as VoxelGear.BowRig
	var nock0 := bow.nock.position
	var mesh0 := bow.mesh_inst.mesh
	bow.set_draw_amount(1.0)
	var nock1 := bow.nock.position
	var bow_ok := bow != null and nock0.distance_to(nock1) > 0.20 and bow.mesh_inst.mesh != mesh0 \
		and bow.frames.size() >= 3 and bow.arrow_node != null and bow.arrow_node.visible \
		and bow.arrow_node.position.is_equal_approx(nock1)
	_check(bow_ok, "BowRig.set_draw_amount(1.0) pulls the nocked arrow back with the string & swaps to the drawn limb frame",
		"nock=%s->%s frames=%d" % [nock0, nock1, bow.frames.size()])
	bow.free()

	# Verify Spell Staff live set_charge_amount(): the crystal's glow voxels brighten
	var staff := WeaponMeshFactory.build_weapon("spell_staff", "masterwork_gilt") as VoxelGear.StaffRig
	root.add_child(staff)
	staff.set_charge_amount(0.0)
	var e0 := float(staff.mesh_inst.get_instance_shader_parameter(&"glow_boost"))
	staff.set_charge_amount(1.0)
	var e1 := float(staff.mesh_inst.get_instance_shader_parameter(&"glow_boost"))
	var staff_ok := staff != null and e1 > e0 * 3.0
	_check(staff_ok, "StaffRig.set_charge_amount(1.0) brightens the focus crystal's glow voxels",
		"glow_boost=%.2f->%.2f" % [e0, e1])
	root.remove_child(staff)
	staff.free()

	_digest_payload["weapons"] = stats
	_digest_payload["tiers"] = tier_albedos


func _test_shields_factory() -> void:
	print("\n=== 2. Off-Hand Shields: Buckler, Kite Shield & Heater Shield ===")
	var kinds := WeaponMeshFactory.list_shields()
	_check(kinds.size() == 3, "Exactly 3 off-hand shield kinds registered", "count=%d" % kinds.size())
	var sh_stats := {}
	var all_ok := true
	for sk: String in kinds:
		var sh := WeaponMeshFactory.build_shield(sk, "steel")
		var tris := WeaponMeshFactory.count_node_triangles(sh)
		var surfs := WeaponMeshFactory.count_node_surfaces(sh)
		var ok := (
			sh.get_node_or_null("Mesh") is MeshInstance3D
			and sh.get_node_or_null("BaseSocket") is Marker3D
			and sh.get_node_or_null("TipSocket") is Marker3D
			and sh.get_node_or_null("ShieldCenter") is Marker3D
			and tris >= 80
			and surfs == 1 and bool(sh.get_meta(&"gear_voxel", false))
		)
		if not ok:
			all_ok = false
		sh_stats[sk] = {"tris": tris, "surfs": surfs}
		print("    shield %-18s | tris=%4d | surfaces=%d" % [sk, tris, surfs])
		sh.free()
	_check(all_ok, "All 3 off-hand shields build valid single-surface voxel rigs with markers & >=80 tris")
	_digest_payload["shields"] = sh_stats


func _test_42_weapons_and_shields_mapping() -> void:
	print("\n=== 3. Complete 42-Weapon (weapons.json) & 6-Shield (shields.json) Mapping ===")
	var all_weapons := WeaponLoadoutController.get_all_weapon_entries()
	_check(all_weapons.size() == 42, "Loaded all 42 weapon entries from data/combat/weapons.json", "loaded=%d" % all_weapons.size())

	var mapped_counts := {}
	var bad_ids: Array[String] = []
	for row: Dictionary in all_weapons:
		var wid := String(row.get("id", ""))
		var arch := WeaponMeshFactory.map_weapon_id_to_archetype(wid, row)
		var tier := WeaponMeshFactory.map_weapon_id_to_material_tier(wid, row)
		if not WeaponMeshFactory.is_valid_archetype(arch) or not (tier in WeaponMeshFactory.MATERIAL_TIERS):
			bad_ids.append(wid)
		else:
			mapped_counts[arch] = int(mapped_counts.get(arch, 0)) + 1
	_check(bad_ids.is_empty(), "All 42 weapons.json entries map cleanly to valid archetypes & material tiers",
		"bad=%s" % [bad_ids])

	var all_shields := WeaponLoadoutController.get_all_shield_entries()
	var bad_sh: Array[String] = []
	for srow: Dictionary in all_shields:
		var sid := String(srow.get("id", ""))
		var sk := WeaponMeshFactory.map_shield_id_to_kind(sid, srow)
		if not WeaponMeshFactory.is_valid_shield(sk):
			bad_sh.append(sid)
	_check(all_shields.size() == 6 and bad_sh.is_empty(), "All 6 shields.json entries map cleanly to valid shield kinds",
		"loaded=%d bad=%s" % [all_shields.size(), bad_sh])
	_digest_payload["mapping_counts"] = mapped_counts


func _test_weapon_kit_bridge() -> void:
	print("\n=== 4. WeaponKit Backward-Compatible Bridge ===")
	var blade := WeaponKit.make(&"blade", null, null)
	var heavy := WeaponKit.make(&"heavy", null, null)
	var b_base := (blade.get_node("Base") as Node3D).position
	var b_tip := (blade.get_node("Tip") as Node3D).position
	var h_base := (heavy.get_node("Base") as Node3D).position
	var h_tip := (heavy.get_node("Tip") as Node3D).position
	var h_gripl := (heavy.get_node("GripL") as Node3D).position

	var bridge_ok := (
		blade.get_node_or_null("Mesh") is MeshInstance3D
		and heavy.get_node_or_null("Mesh") is MeshInstance3D
		# Voxel gear at 1/16 m (VOXEL_GEAR_SPEC 4.3): the grip is the origin, the hitting segment runs up
		# +Y ahead of the fist (item space, VoxelGear), and the forward (left) hand's GripL is ahead of the rear hand (PR5). The old
		# metre-long smooth blade's exact socket numbers went with it.
		and absf(b_base.x) < 0.001 and absf(b_tip.x) < 0.001
		and b_base.y > 0.05 and b_tip.y > b_base.y + 0.3 and b_tip.y < 0.9
		and h_base.y > 0.3 and h_tip.y >= h_base.y and h_tip.distance_to(h_base) > 0.3
		and h_gripl.y > 0.1 and h_gripl.y < h_base.y and absf(h_gripl.x) < 0.001
		and WeaponKit.list_archetypes().size() == 12
		and WeaponKit.list_shields().size() == 3
	)
	_check(bridge_ok, "WeaponKit.make(&'blade'/&'heavy') keeps the socket convention (grip at origin, segment up +Y, GripL ahead) & exposes factory helpers",
		"blade %s..%s heavy %s..%s gripL %s" % [b_base, b_tip, h_base, h_tip, h_gripl])
	blade.free()
	heavy.free()

	var halberd := WeaponKit.make_archetype("halberd", "silvered")
	var heater := WeaponKit.make_shield("heater_shield", "masterwork_gilt")
	_check(
		WeaponMeshFactory.count_node_triangles(halberd) >= 100 and WeaponMeshFactory.count_node_triangles(heater) >= 100,
		"WeaponKit.make_archetype() & make_shield() build detailed voxel meshes"
	)
	halberd.free()
	heater.free()


func _test_loadout_controller() -> void:
	print("\n=== 5. WeaponLoadoutController: 4-Slot Quick-Swap & Per-Archetype Movesets ===")
	var ctrl := WeaponLoadoutController.new(0)
	_check(not ctrl.is_armed() and ctrl.build_active_weapon_node() == null and String(ctrl.get_active_moveset()["family"]) == "unarmed",
		"A new controller is empty-handed: no default weapon")
	ctrl.fill_test_arms()
	var swap_events: Array[int] = []
	ctrl.slot_changed.connect(func(sn: int, _st: Dictionary) -> void: swap_events.append(sn))

	var s1 := ctrl.select_slot(1)
	var s2 := ctrl.select_slot(2)
	var s3 := ctrl.select_slot(3)
	var s4 := ctrl.select_slot(4)
	_check(
		String(s1["archetype"]) == "arming_sword" and bool(s1["has_shield"])
		and String(s2["archetype"]) == "great_dane_axe" and not bool(s2["has_shield"])
		and String(s3["archetype"]) == "recurve_bow"
		and String(s4["archetype"]) == "spell_staff"
		and swap_events == [1, 2, 3, 4],
		"The four test arms (Sword+Shield, Dane Axe, Recurve Bow, Spell Staff) switch & emit slot_changed"
	)

	# Verify shield rejection on 2H slot & acceptance on 1H slot
	var reject_2h := not ctrl.equip_shield(2, "heater_shield")
	ctrl.equip_slot(1, "falchion", "bronze", "buckler")
	var accept_1h := String(ctrl.get_slot(1)["shield_kind"]) == "buckler" and String(ctrl.get_slot(1)["moveset"]["stance_id"]) == "shield_guard"
	_check(reject_2h and accept_1h, "Shield equip respects 1H/2H hands constraint & activates 'shield_guard' stance")

	# Verify combo progression & export/import state round-trip
	ctrl.select_slot(1)
	var c0 := ctrl.advance_combo()
	var c1 := ctrl.advance_combo()
	var c2 := ctrl.advance_combo()
	var saved := ctrl.export_state_dict()
	var ctrl2 := WeaponLoadoutController.new(1)
	ctrl2.import_state_dict(saved)
	_check(
		String(c0["name"]) != String(c1["name"]) and String(c1["name"]) != String(c2["name"])
		and ctrl2.export_state_dict() == saved,
		"Combo chain steps progress distinctly & export/import state round-trip is lossless"
	)

	# Load real sounds.json catalog to validate every archetype's swing_sfx!
	var sounds_set := {}
	if FileAccess.file_exists("res://audio/sounds.json"):
		var sj: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://audio/sounds.json"))
		if sj is Dictionary:
			for e: Dictionary in (sj as Dictionary).get("sounds", []):
				sounds_set[String(e.get("name", ""))] = true

	var profiles := {}
	var seen_stances := {}
	var all_movesets_ok := true
	for arch: String in WeaponMeshFactory.list_archetypes():
		var mp := WeaponLoadoutController.get_moveset_profile(arch)
		seen_stances[String(mp["stance_id"])] = true
		var hs := int(mp["hit_stop_ms"])
		var sfx := String(mp["swing_sfx"])
		var ok := (
			float(mp["reach_m"]) > 0.3
			and float(mp["windup_sec"]) > 0.05
			and float(mp["active_sec"]) > 0.03
			and float(mp["recovery_sec"]) > 0.05
			and float(mp["stamina_cost"]) > 0.0
			and float(mp["base_damage"]) > 0.0
			and hs >= 45 and hs <= 90
			and (mp["combo_steps"] as Array).size() >= 2
			and String(mp["stance_id"]) in VALID_STANCES
			and (sounds_set.is_empty() or sounds_set.has(sfx))
		)
		if not ok:
			all_movesets_ok = false
			printerr("    invalid moveset for %s: %s" % [arch, str(mp)])
		profiles[arch] = {
			"stance": mp["stance_id"],
			"reach": snappedf(float(mp["reach_m"]), 0.01),
			"stamina": snappedf(float(mp["stamina_cost"]), 0.1),
			"dmg": snappedf(float(mp["base_damage"]), 0.1),
			"poise": snappedf(float(mp["poise_damage"]), 0.01),
			"hit_stop_ms": hs,
			"steps": (mp["combo_steps"] as Array).size(),
		}
	# Also verify shield_guard stance
	seen_stances[String(WeaponLoadoutController.get_moveset_profile("arming_sword", "", true)["stance_id"])] = true

	_check(all_movesets_ok, "All 12 weapon moveset profiles carry valid timings, hit_stop (45-90ms), combos, stances & sounds.json SFX")
	_check(seen_stances.size() == VALID_STANCES.size(), "All 8 Phase-5 RigAnimator stances covered across loadout registry",
		"stances=%s" % [seen_stances.keys()])

	var spear_p: Dictionary = WeaponLoadoutController.get_moveset_profile("ash_spear")
	var sword_p: Dictionary = WeaponLoadoutController.get_moveset_profile("arming_sword")
	var dagger_p: Dictionary = WeaponLoadoutController.get_moveset_profile("rondel_dagger")
	var dane_p: Dictionary = WeaponLoadoutController.get_moveset_profile("great_dane_axe")

	_check(
		float(spear_p["reach_m"]) > float(sword_p["reach_m"]) and float(sword_p["reach_m"]) > float(dagger_p["reach_m"]),
		"Reach ordering holds: ash_spear (%.2fm) > arming_sword (%.2fm) > rondel_dagger (%.2fm)" % [
			float(spear_p["reach_m"]), float(sword_p["reach_m"]), float(dagger_p["reach_m"])
		]
	)
	_check(
		int(dane_p["hit_stop_ms"]) > int(dagger_p["hit_stop_ms"]) and float(dane_p["poise_damage"]) > float(dagger_p["poise_damage"]),
		"Heavy impact ordering holds: great_dane_axe (hs=%dms, poise=%.2f) > rondel_dagger (hs=%dms, poise=%.2f)" % [
			int(dane_p["hit_stop_ms"]), float(dane_p["poise_damage"]), int(dagger_p["hit_stop_ms"]), float(dagger_p["poise_damage"])
		]
	)
	_digest_payload["movesets"] = profiles


func _test_weapon_trail_vfx() -> void:
	print("\n=== 6. WeaponTrailVfx: Swept Catmull-Rom Ribbon & Pooled Clash Sparks ===")
	var sword := WeaponMeshFactory.build_weapon("arming_sword", "steel")
	var trail := WeaponTrailVfx.new()
	var attached := trail.attach_to_weapon(sword)
	_check(attached, "WeaponTrailVfx auto-discovers BaseSocket & TipSocket on built weapon")

	trail.set_trail_preset("steel")
	trail.begin_swing()
	# Simulate 18 swing arc frames (exceeding MAX_SAMPLES=14 to verify ring buffer cap!)
	for i in 18:
		var ang := lerpf(-1.1, 1.1, float(i) / 17.0)
		var b := Vector3(sin(ang) * 0.45, 1.15, cos(ang) * 0.45)
		var t := Vector3(sin(ang) * 1.35, 1.25 + sin(ang * 2.0) * 0.12, cos(ang) * 1.35)
		trail.sample_points(b, t)

	var samp_n := trail.get_sample_count()
	var vert_n := trail.get_vertex_count()
	var tri_n := trail.get_triangle_count()
	_check(
		samp_n == WeaponTrailVfx.MAX_SAMPLES and vert_n > 60 and tri_n > 60,
		"Swept Catmull-Rom ribbon enforces 14-sample ring buffer & builds smooth arc geometry",
		"samples=%d verts=%d tris=%d" % [samp_n, vert_n, tri_n]
	)

	# Fade out after end_swing()
	trail.end_swing()
	for _k in 16:
		trail.step_trail(0.02)
	_check(trail.get_sample_count() == 0 and trail.get_vertex_count() == 0, "Ribbon cleanly fades out to 0 vertices after swing ends")

	# Reset after re-sampling
	trail.begin_swing(WeaponTrailVfx.TRAIL_PRESETS["fire"])
	trail.sample_points(Vector3(0, 1, 0), Vector3(0, 1, 1))
	trail.sample_points(Vector3(0.5, 1, 0), Vector3(0.5, 1, 1))
	trail.reset()
	_check(trail.get_vertex_count() == 0 and trail.get_sample_count() == 0, "WeaponTrailVfx.reset() clears geometry & ring buffer immediately")

	# Pooled clash sparks (single MultiMeshInstance3D, 0.25s lifetime)
	var spawned := trail.spawn_clash_sparks(Vector3(1.0, 1.4, -0.5), Vector3(0.0, 0.5, 1.0), Color(1.0, 0.85, 0.48), 14, 777)
	var active_now := trail.get_active_spark_count()
	for _k in 22:
		trail.step_trail(0.02)
	var active_after := trail.get_active_spark_count()
	_check(
		spawned == 14 and active_now == 14 and active_after == 0 and trail.get_sparks_multimesh() is MultiMeshInstance3D,
		"Pooled clash sparks spawn deterministically on 1 MultiMeshInstance3D & auto-fade cleanly",
		"spawned=%d active_after=%.0f" % [spawned, float(active_after)]
	)

	_digest_payload["trail"] = {"samples": samp_n, "verts": vert_n, "tris": tri_n, "sparks": spawned}
	trail.free()
	sword.free()


func _test_ranged_arrow_projectile() -> void:
	print("\n=== 7. RangedArrowProjectile: Ballistic Arc, Anti-Tunneling Sweep & 24-Arrow Lodge Pool ===")
	RangedArrowProjectile.clear_lodged_pool(true)

	# 1) Pure deterministic ballistic gravity arc + tangent orientation alignment
	var arrow := RangedArrowProjectile.create_launched(Vector3(0.0, 2.0, 0.0), Vector3(0.0, 4.0, 28.0), "arrow", "steel", 24.0, 0.15, 42)
	var y_start := arrow.position.y
	var vy_start := arrow.velocity.y
	var dt := 1.0 / 60.0
	for _i in 30:  # 0.5 s flight
		arrow.step_ballistic(dt, null)
	var vy_expected := vy_start - RangedArrowProjectile.GRAVITY * 0.5
	var align_dot := arrow.get_forward_direction().dot(arrow.velocity.normalized())
	_check(
		absf(arrow.velocity.y - vy_expected) < 0.02 and align_dot > 0.999 and arrow.position.z > 13.5,
		"Arrow follows true 9.8 m/s^2 ballistic arc & aligns tangentially along flight velocity",
		"pos=(%.2f,%.2f,%.2f) vy=%.2f align=%.5f" % [arrow.position.x, arrow.position.y, arrow.position.z, arrow.velocity.y, align_dot]
	)
	var arc_z_snap := snappedf(arrow.position.z, 0.001)
	var arc_y_snap := snappedf(arrow.position.y, 0.001)
	arrow.free()

	# 2) Live swept physics collision against thin StaticBody3D target wall (no tunneling at 60 m/s!)
	var target_wall := StaticBody3D.new()
	target_wall.name = "TargetWoodShieldWall"
	target_wall.collision_layer = 1
	target_wall.set_meta(&"impact_material", "wood")
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.0, 4.0, 0.05)  # razor-thin 5 cm target to prove anti-tunneling sweep!
	col.shape = box
	target_wall.add_child(col)
	target_wall.position = Vector3(0.0, 2.0, 6.0)
	root.add_child(target_wall)
	await physics_frame
	await physics_frame

	var hit_received := {}
	var fast_arrow := RangedArrowProjectile.create_launched(Vector3(0.0, 2.0, 0.0), Vector3(0.0, 0.2, 60.0), "bodkin", "steel", 26.0, 0.35, 7)
	fast_arrow.impacted.connect(func(info: Dictionary) -> void: hit_received.merge(info, true))
	root.add_child(fast_arrow)
	for _f in 12:
		await physics_frame
		if not hit_received.is_empty():
			break

	var hit_ok: bool = (
		not hit_received.is_empty()
		and fast_arrow.is_lodged()
		and absf(fast_arrow.lodge_timer - RangedArrowProjectile.LODGE_DURATION_SEC) < 0.5
		and (hit_received.get("collider") as Object) == target_wall
		and String(hit_received.get("impact_material", "")) == "wood"
		and absf(float(hit_received.get("armor_pierce", 0.0)) - 0.35) < 0.001
		and hit_received.has("position") and hit_received.has("normal")
		and hit_received.has("damage") and hit_received.has("is_headshot")
	)
	_check(hit_ok, "Fast 60 m/s bodkin arrow hits thin 5 cm wall via swept raycast, emits full impacted payload & lodges for 18s",
		"lodged=%s mat=%s ap=%.2f" % [str(fast_arrow.is_lodged()), String(hit_received.get("impact_material", "")), float(hit_received.get("armor_pierce", 0.0))])

	# 3) Elemental Spell Bolt variant
	var bolt_hit := {}
	var bolt := RangedArrowProjectile.create_launched(Vector3(0.0, 2.0, 0.0), Vector3(0.0, 0.0, 40.0), "spell_bolt", "masterwork_gilt", 28.0, 0.28, 7, "fire")
	bolt.impacted.connect(func(info: Dictionary) -> void: bolt_hit.merge(info, true))
	bolt.lodge_at(Vector3(0.0, 2.0, 6.0), Vector3.FORWARD, target_wall, "wood", true)
	_check(
		not bolt_hit.is_empty() and bool(bolt_hit.get("is_headshot", false)) and float(bolt_hit.get("damage", 0.0)) > 40.0,
		"Spell bolt variant builds cleanly, emits headshot multiplier & schedules rapid dissipation"
	)

	# 4) Bounded 24-arrow deterministic ring pool
	RangedArrowProjectile.clear_lodged_pool(true)
	for idx in 32:
		var a := RangedArrowProjectile.create_launched(Vector3(float(idx) * 0.1, 1.5, 0.0), Vector3(0.0, 0.0, 30.0), "arrow", "iron")
		a.lodge_at(Vector3(float(idx) * 0.1, 1.5, 5.0), Vector3.FORWARD, null, "wood", false)
	var pool_sz := RangedArrowProjectile.get_lodged_pool_size()
	_check(pool_sz == RangedArrowProjectile.MAX_LODGED_POOL,
		"Lodged arrow ring pool enforces deterministic cap of %d arrows after 32 impacts" % RangedArrowProjectile.MAX_LODGED_POOL,
		"pool_size=%d" % pool_sz)

	RangedArrowProjectile.clear_lodged_pool(true)
	target_wall.queue_free()
	await _settle(3)

	_digest_payload["projectile"] = {
		"arc_y": arc_y_snap,
		"arc_z": arc_z_snap,
		"hit_mat": String(hit_received.get("impact_material", "")),
		"pool_cap": pool_sz,
	}


func _test_teardown_and_digest() -> void:
	print("\n=== 8. Clean Teardown (0 Leaked Orphans) & Bit-Identical SHA-256 Digest ===")
	RangedArrowProjectile.clear_lodged_pool(true)
	WeaponMeshFactory.clear_cache()
	OrganicPropMaterials.clear_cache()
	await _settle(4)

	var orphan_delta := _orphans() - _base_orphans
	_check(orphan_delta == 0, "Zero leaked orphan nodes after full arsenal, VFX & projectile teardown",
		"orphan_delta=%d" % orphan_delta)
	_digest_payload["orphan_delta"] = orphan_delta

	var digest := RealmRng.hash_variant(_digest_payload)
	_check(digest.length() == 64 and _failed == 0, "Canonical SHA-256 P6A_WEAPONS_DIGEST computed", "sha256=%s" % digest)
	print("P6A_WEAPONS_DIGEST=%s" % digest)


static func _find_mesh_instances(node: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if node is MeshInstance3D:
		out.append(node as MeshInstance3D)
	for ch in node.get_children():
		out.append_array(_find_mesh_instances(ch))
	return out
