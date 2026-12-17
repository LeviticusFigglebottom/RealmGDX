extends SceneTree
## Phase 6B Verification Suite — Live Valley Combat Encounters, 4-Slot Weapon Integration,
## Clean Village Green, GraphicsQuality Bridge, District Transitions & Dirty-Flag HUD.
##
## Run headless TWICE and assert 0 failures, 0 leaked orphan nodes, and bit-identical SHA-256 digest:
##   Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_overhaul_p6b_live_combat.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const _GraphicsQuality := preload("res://polish/graphics_quality.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")
const _MainMenu := preload("res://scenes/menu/main_menu.gd")

var _passed := 0
var _failed := 0
var _digest_parts: PackedStringArray = []
var _tmp_dirs: Array[String] = []
var _base_orphans := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(gid: String, cond: bool, title: String, detail: String = "", token: String = "") -> void:
	_digest_parts.append("%s|%s|%s" % [gid, "1" if cond else "0", token])
	if cond:
		_passed += 1
		print("  [PASS] [%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)])
	else:
		_failed += 1
		printerr("  [FAIL] [%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)])


func _orphan_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _settle(phys_n := 3, ren_n := 2) -> void:
	for _i in phys_n:
		await physics_frame
	for _i in ren_n:
		await process_frame


const LOOK_FRAMES := 20


## What a player does before loosing: turn the view onto the target's chest and hold it there while frames pass.
## The controller runs as in play (its _process places the camera every frame); the test only sets cam_yaw /
## cam_pitch, which is what mouse look sets. Returns what the lens ray meets on the way to the chest.
func _look_at_target(lv: LivingValley, target_id: String, space: PhysicsDirectSpaceState3D) -> Dictionary:
	var pc := lv.player_ctrl
	if pc == null or pc.cam == null:
		return {"lens_first": "no controller camera", "lens_flora": false}
	var chest := Vector3.ZERO
	for _i in LOOK_FRAMES:
		chest = (lv.combat_encounters.get_target_status(target_id)["pos"] as Vector3) + Vector3(0.0, 0.55, 0.0)
		# Nudge the view by the angle between the crosshair (the lens's own facing, which carries the profile's
		# look-above tilt and the shoulder offset) and the chest, as a hand on the mouse would.
		var want := (chest - pc.cam.global_position).normalized()
		var have := (-pc.cam.global_basis.z).normalized()
		pc.cam_yaw += wrapf(atan2(-want.x, -want.z) - atan2(-have.x, -have.z), -PI, PI)
		pc.cam_pitch += asin(clampf(want.y, -1.0, 1.0)) - asin(clampf(have.y, -1.0, 1.0))
		await process_frame
	var lens := pc.cam.global_position
	var fwd := -pc.cam.global_basis.z
	var to_chest := (chest - lens).normalized()
	var off_deg := rad_to_deg(fwd.angle_to(to_chest))
	var first := _first_hit(space, lens, chest, lv)
	return {"lens_first": first["name"], "lens_flora": first["flora"], "off_deg": off_deg}


func _first_hit(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, lv: LivingValley) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collide_with_areas = true
	q.collide_with_bodies = true
	q.exclude = lv._player_shot_exclude()
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return {"name": "clear", "flora": false}
	var col := hit.get("collider", null) as Node
	var path := String(col.get_path()) if col != null and col.is_inside_tree() else str(col)
	var tid := String(col.get_meta(&"combat_target_id", "")) if col != null else ""
	return {"name": tid if not tid.is_empty() else path.get_file(), "flora": path.contains("FloraCollision")}


## Did the shot itself (not the fallback lodge) land on `target_id`, with no flora in the lens or muzzle sight line?
func _shot_report(p: RangedArrowProjectile, stepped_hit: bool, target_id: String, muzzle: Vector3, los: Dictionary,
		space: PhysicsDirectSpaceState3D, lv: LivingValley) -> Dictionary:
	var info := p.last_hit_info
	var col := info.get("collider", null) as Node
	# The hit reaches the encounters through `impacted` (LivingValley._on_player_projectile_impacted), which
	# credits the target named by the collider's combat_target_id: that is the target the shot itself struck.
	var struck := String(col.get_meta(&"combat_target_id", "")) if col != null and is_instance_valid(col) else ""
	var col_path := String(col.get_path()) if col != null and is_instance_valid(col) and col.is_inside_tree() else str(info.get("collider", null))
	var chest := (lv.combat_encounters.get_target_status(target_id)["pos"] as Vector3) + Vector3(0.0, 0.55, 0.0)
	var mz := _first_hit(space, muzzle, chest, lv)
	var ok := (
		stepped_hit
		and struck == target_id
		and not col_path.contains("FloraCollision")
		and not bool(los.get("lens_flora", true)) and not bool(mz["flora"])
	)
	var text := "stepped=%s hit=%s by=%s at=%.2fm lens_first=%s off=%.2fdeg muzzle_first=%s" % [
		str(stepped_hit), struck if not struck.is_empty() else "-", col_path.get_file(),
		muzzle.distance_to(info.get("position", muzzle) as Vector3), String(los.get("lens_first", "?")),
		float(los.get("off_deg", -1.0)), String(mz["name"]),
	]
	return {"ok": ok, "text": text}


func _make_temp_dir(tag: String) -> String:
	var p := OS.get_user_data_dir().path_join("p6b_live_combat_test_" + tag)
	_rm_tree(p)
	DirAccess.make_dir_recursive_absolute(p)
	_tmp_dirs.append(p)
	return p


static func _rm_tree(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var nm := d.get_next()
	while nm != "":
		if nm != "." and nm != "..":
			var full := path.path_join(nm)
			if d.current_is_dir():
				_rm_tree(full)
			else:
				DirAccess.remove_absolute(full)
		nm = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _cleanup_temps() -> void:
	for d: String in _tmp_dirs:
		_rm_tree(d)
	_tmp_dirs.clear()


static func _count_subviewports(node: Node) -> int:
	if node == null or not is_instance_valid(node):
		return 0
	var n := 1 if node is SubViewport else 0
	for ch in node.get_children():
		n += _count_subviewports(ch)
	return n


static func _audit_lights(node: Node) -> Dictionary:
	var total := 0
	var unculled := 0
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var cur := stack.pop_back() as Node
		if cur is OmniLight3D:
			total += 1
			if not (cur as OmniLight3D).distance_fade_enabled:
				unculled += 1
		for ch in cur.get_children():
			stack.append(ch)
	return {"total": total, "unculled": unculled}


func _run() -> void:
	print("==========================================================================")
	print("PHASE 6B VERIFICATION -- LIVE VALLEY COMBAT, 4-SLOT WEAPONS & INTEGRATION")
	print("==========================================================================")
	if root != null:
		root.size = Vector2i(1600, 900)
	await _settle(2, 2)
	_base_orphans = _orphan_count()

	var tmp_saves := _make_temp_dir("saves")
	var tmp_prefs := _make_temp_dir("prefs")

	# ------------------------------------------------------------------
	# 1. Boot LivingValley + GraphicsQuality Bridge + Clean Village Green
	# ------------------------------------------------------------------
	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	var lv: LivingValley = ps.instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = tmp_saves
	lv.prefs_dir = tmp_prefs
	lv.enable_autosave = false
	root.add_child(lv)
	await _settle(4, 3)

	# Build full visual geometry + combat visuals so we audit real live draw calls & lights!
	lv.world.build_valley(lv.session, 0, {
		build_visuals = true,
		enable_streamer = false,
		build_dungeon = true,
		build_collision = true,
		build_nav = true,
		foliage_density = 0.72,
	})
	lv._disable_world_static_atmosphere()
	var ce_summary := lv.rebuild_combat_encounters(true)
	var gq_high := _GraphicsQuality.apply_preset("high", lv, root)
	var gq_med := _GraphicsQuality.set_quality_tier("medium", lv, root)
	var gq_back := _GraphicsQuality.apply_preset("high", lv, root)
	await _settle(3, 2)

	var boot_ok := (
		lv._ready_done
		and lv.combat_encounters != null
		and lv.weapon_loadout != null
		and lv.weapon_trail_vfx != null
		and not lv.show_legacy_kiosk_props
		and not lv.activity_stations.visible
		and not lv.road_encounters.visible
		and not lv.wilderness_sites.visible
		and String(gq_high.get("preset_name", "")) == "High"
		and String(gq_med.get("preset_name", "")) == "Medium"
		and String(gq_back.get("preset_name", "")) == "High"
		and _GraphicsQuality.current_preset == _GraphicsQuality.HIGH
	)
	_gate("P6B-01", boot_ok,
		"LivingValley boots with CombatEncounters, 4-Slot Loadout, TrailVfx, Clean Village Green & GraphicsQuality bridge",
		"kiosk_vis=%s gq=%s/%s" % [str(lv.show_legacy_kiosk_props), String(gq_med.get("preset_name", "")), String(gq_back.get("preset_name", ""))],
		"boot=%s|gq=%d" % [str(boot_ok), _GraphicsQuality.current_preset])

	# ------------------------------------------------------------------
	# 2. All 4 Combat Anchors Populated + Strict Draw-Call & Light Budgets
	# ------------------------------------------------------------------
	var combat_dc := lv.combat_encounters.get_draw_call_estimate()
	var tree_dc := lv.get_total_draw_call_estimate()
	# The voxel overworld (world.terrain_mode = voxel) is some 450 range-culled terrain tiles and flora
	# batches over the whole 512 m valley. This walk counts nodes in the tree, not what a frame draws,
	# so the terrain share is taken out here; the renderer's count on the route_perf paths gates it.
	var terrain_node := lv.world.get_node_or_null(^"ValleyTerrain/VoxelOverworld") as Node3D
	var terrain_dc := 0
	if terrain_node != null:
		var was_visible := terrain_node.visible
		terrain_node.visible = false
		terrain_dc = tree_dc - lv.get_total_draw_call_estimate()
		terrain_node.visible = was_visible
	var total_dc := tree_dc - terrain_dc
	var light_audit := _audit_lights(lv)
	var pop_ok := (
		int(ce_summary.get("dummies", 0)) == 3
		and int(ce_summary.get("duelists", 0)) == 1
		and int(ce_summary.get("bandits", 0)) == 3
		and int(ce_summary.get("wolves", 0)) == 3
		and int(ce_summary.get("stags", 0)) == 3
		and combat_dc > 0 and combat_dc < 85
		and total_dc <= 280
		and int(light_audit["unculled"]) == 0
	)
	_gate("P6B-02", pop_ok,
		"All 4 combat anchors populated (3 dummies, 1 duelist, 3 bandits, 3 wolves, 3 stags); draw calls <= 280 & 0 unculled OmniLights",
		"combat_dc=%d (<85) total_valley_dc=%d (<=280, voxel terrain nodes %d not counted) omnis=%d (unculled=%d)" % [
			combat_dc, total_dc, terrain_dc, int(light_audit["total"]), int(light_audit["unculled"]),
		],
		"cdc=%d|tdc=%d|om=%d" % [combat_dc, total_dc, int(light_audit["total"])])

	# ------------------------------------------------------------------
	# 3. Live 4-Slot Weapon Switching + ViewModel Shader + 0 SubViewports
	# ------------------------------------------------------------------
	var vm := lv.ensure_viewmodel_attached()
	var stances_seen: Array[String] = []
	var archs_seen: Array[String] = []
	for s_num in range(1, 5):
		var slot_st := lv.action_select_weapon_slot(s_num)
		archs_seen.append(String(slot_st.get("archetype", "")))
		stances_seen.append(String(lv.player_actor.anim.get_effective_weapon_stance()))
	var svp_count := _count_subviewports(lv)
	var vm_ok := vm != null and vm.weapon != null and svp_count == 0
	var slots_ok := (
		archs_seen == ["arming_sword", "great_dane_axe", "recurve_bow", "spell_staff"]
		and stances_seen == ["shield_guard", "heavy_2h", "bow_draw", "staff_channel"]
		and vm_ok
	)
	_gate("P6B-03", slots_ok,
		"Live 4-slot weapon switching updates RigActor stances & single-pass ViewModel with 0 SubViewports",
		"archs=%s stances=%s subviewports=%d" % [str(archs_seen), str(stances_seen), svp_count],
		",".join(PackedStringArray(stances_seen)))

	# ------------------------------------------------------------------
	# 4. Smithy Armory Weapon Rack Cycles All 12 Archetypes & Tiers
	# ------------------------------------------------------------------
	var rack_pos := lv.combat_encounters.get_armory_rack_position()
	lv.world.teleport_player(lv.player_actor, rack_pos + Vector3(0.0, 0.2, 1.4))
	var rack_seen := {}
	for _k in 12:
		var r_res := lv.combat_encounters.interact_armory_rack(lv.weapon_loadout, 1, "weapon")
		if bool(r_res.get("ok", false)):
			rack_seen[String(r_res.get("archetype", ""))] = true
	var tier_res := lv.combat_encounters.interact_armory_rack(lv.weapon_loadout, 1, "tier")
	var rack_ok := rack_seen.size() == 12 and bool(tier_res.get("ok", false))
	lv.weapon_loadout.reset_default_loadout()
	lv.action_select_weapon_slot(1)
	_gate("P6B-04", rack_ok,
		"Smithy Armory Weapon Rack cycles all 12 weapon archetypes, shields & material tiers into player loadout",
		"unique_archetypes=%d/12 tier_cycle=%s" % [rack_seen.size(), String((tier_res.get("loadout_slot", {}) as Dictionary).get("material_tier", ""))],
		"rack=%d" % rack_seen.size())

	# ------------------------------------------------------------------
	# 5. Armor-Piercing Differential on Timber vs Mail vs Plate Dummies
	# ------------------------------------------------------------------
	var timber_st := lv.combat_encounters.get_target_status("dummy_timber")
	var mail_st := lv.combat_encounters.get_target_status("dummy_mail")
	var plate_st := lv.combat_encounters.get_target_status("dummy_plate")

	# Strike Timber, Mail & Plate with Arming Sword (ap = 0.10)
	lv.action_equip_weapon_in_slot(1, "arming_sword", "steel", "heater_shield")
	lv.action_select_weapon_slot(1)
	var sword_mv := lv.weapon_loadout.get_active_moveset()
	var hit_timber_sw := lv.combat_encounters.apply_player_melee_hit((timber_st["pos"] as Vector3) + Vector3(0, 1.0, 1.2), Vector3(0, 0, -1), sword_mv, (timber_st["pos"] as Vector3) + Vector3(0, 0, 1.2))
	var hit_mail_sw := lv.combat_encounters.apply_player_melee_hit((mail_st["pos"] as Vector3) + Vector3(0, 1.0, 1.2), Vector3(0, 0, -1), sword_mv, (mail_st["pos"] as Vector3) + Vector3(0, 0, 1.2))
	var hit_plate_sw := lv.combat_encounters.apply_player_melee_hit((plate_st["pos"] as Vector3) + Vector3(0, 1.0, 1.2), Vector3(0, 0, -1), sword_mv, (plate_st["pos"] as Vector3) + Vector3(0, 0, 1.2))

	# Strike Plate with Lucerne Warhammer (ap = 0.45)
	lv.action_equip_weapon_in_slot(2, "lucerne_warhammer", "steel", "")
	lv.action_select_weapon_slot(2)
	var hammer_mv := lv.weapon_loadout.get_active_moveset()
	var hit_plate_wh := lv.combat_encounters.apply_player_melee_hit((plate_st["pos"] as Vector3) + Vector3(0, 1.0, 1.2), Vector3(0, 0, -1), hammer_mv, (plate_st["pos"] as Vector3) + Vector3(0, 0, 1.2))
	lv.combat_encounters.tick_encounters(0.05, (plate_st["pos"] as Vector3) + Vector3(0, 0, 1.2), false, false, false)

	var ratio_timber := float(hit_timber_sw.get("damage_ratio", 0.0))
	var ratio_mail := float(hit_mail_sw.get("damage_ratio", 0.0))
	var ratio_plate_sw := float(hit_plate_sw.get("damage_ratio", 0.0))
	var ratio_plate_wh := float(hit_plate_wh.get("damage_ratio", 0.0))
	var ap_ok := (
		bool(hit_timber_sw.get("hit", false))
		and bool(hit_mail_sw.get("hit", false))
		and bool(hit_plate_sw.get("hit", false))
		and bool(hit_plate_wh.get("hit", false))
		and ratio_timber > ratio_mail
		and ratio_mail > ratio_plate_sw
		and ratio_plate_wh > ratio_plate_sw + 0.10
		and float(hit_plate_wh.get("damage", 0.0)) > float(hit_plate_sw.get("damage", 0.0))
	)
	_gate("P6B-05", ap_ok,
		"Armor-piercing differential verified live: Lucerne Warhammer outperforms Arming Sword vs Plate Dummy",
		"ratios timber=%.3f mail=%.3f plate_sword=%.3f(%.1f) plate_warhammer=%.3f(%.1f)" % [
			ratio_timber, ratio_mail, ratio_plate_sw, float(hit_plate_sw.get("damage", 0.0)),
			ratio_plate_wh, float(hit_plate_wh.get("damage", 0.0)),
		],
		"%.3f|%.3f|%.3f|%.3f" % [ratio_timber, ratio_mail, ratio_plate_sw, ratio_plate_wh])

	# ------------------------------------------------------------------
	# 6. Timed Parry & Non-Lethal Sparring Duel vs Ser Aldric of Belorgard
	# ------------------------------------------------------------------
	# Ser Aldric keeps a schedule now (AI track, game/ai): he drills in the yard in the early morning and from late morning to early afternoon, and is at
	# home asleep at midnight, when a new journey starts. The duel is asked for at noon.
	if lv.ai_director != null and is_instance_valid(lv.ai_director):
		lv.ai_director.set_hour(12.0)
		lv.ai_director.tick(0.1)
	lv.action_select_weapon_slot(1)
	var aldric_st := lv.combat_encounters.get_target_status("duelist_ser_aldric")
	var aldric_p: Vector3 = aldric_st["pos"] as Vector3
	lv.world.teleport_player(lv.player_actor, aldric_p + Vector3(0.0, 0.2, 1.6))
	lv.player_actor.face_yaw = PI
	lv.action_context_interact()  # Starts friendly spar via [E]!
	var spar_started := bool(lv.combat_encounters.get_target_status("duelist_ser_aldric").get("spar_active", false))

	# Step until Ser Aldric winds up and swings into player's timed parry window!
	var parry_fired := false
	var parry_dmg := 99.0
	for _step in 160:
		var t_res := lv.combat_encounters.tick_encounters(0.025, aldric_p + Vector3(0.0, 0.0, 1.6), true, true, false)
		for ev: Dictionary in (t_res.get("events", []) as Array):
			if String(ev.get("result", "")) == "parry":
				parry_fired = true
				parry_dmg = float(ev.get("player_damage", 99.0))
				break
		if parry_fired:
			break
	var aldric_staggered := String(lv.combat_encounters.get_target_status("duelist_ser_aldric").get("state", "")) == "staggered"
	# The parry spark is the shared feedback VFX's (CombatFeedbackVfx.spawn_parry_spark, 6 cubes, spec 6.3): the
	# encounter no longer throws a second burst of its own beside it (camera request 16).
	var parry_sparks := int(lv.last_parry_event.get("sparks_spawned", 0))
	if lv.combat_feedback_vfx != null and is_instance_valid(lv.combat_feedback_vfx):
		parry_sparks += lv.combat_feedback_vfx.live_cube_count()

	# Finish friendly spar -> Ser Aldric yields non-lethally at <= 15% HP & restores both fighters!
	var yielded := false
	for _s in 12:
		var sh := lv.combat_encounters.apply_player_melee_hit(aldric_p + Vector3(0, 1.0, 1.4), Vector3(0, 0, -1), hammer_mv, aldric_p + Vector3(0, 0, 1.4))
		if bool(sh.get("spar_yielded", false)):
			yielded = true
			break
	var aldric_after := lv.combat_encounters.get_target_status("duelist_ser_aldric")
	var spar_ok := (
		spar_started
		and parry_fired
		and is_zero_approx(parry_dmg)
		and aldric_staggered
		and parry_sparks > 0
		and yielded
		and bool(aldric_after.get("alive", false))
		and float(aldric_after.get("hp", 0.0)) >= float(aldric_after.get("max_hp", 120.0)) - 0.1
	)
	_gate("P6B-06", spar_ok,
		"Timed parry vs Ser Aldric triggers clash sparks & stagger with 0 player damage; spar yields non-lethally & restores HP",
		"started=%s parry=%s dmg=%.1f stagger=%s sparks=%d yielded=%s hp=%.0f/%.0f" % [
			str(spar_started), str(parry_fired), parry_dmg, str(aldric_staggered), parry_sparks, str(yielded),
			float(aldric_after.get("hp", 0.0)), float(aldric_after.get("max_hp", 120.0)),
		],
		"parry=%s|sp=%d|yld=%s" % [str(parry_fired), parry_sparks, str(yielded)])

	# ------------------------------------------------------------------
	# 7. Watchtower Bandit Takedown -> Physical Loot Drop -> [E] Pickup Equip
	# ------------------------------------------------------------------
	var sk_st := lv.combat_encounters.get_target_status("bandit_skirmisher")
	var sk_p: Vector3 = sk_st["pos"] as Vector3
	lv.world.teleport_player(lv.player_actor, sk_p + Vector3(0.0, 0.2, 1.4))
	lv.player_actor.face_yaw = PI
	# Tick once at Watchtower -> verifies Watchtower bandits active while distant encounters (>95m) sleep!
	var camp_tick := lv.combat_encounters.tick_encounters(0.05, sk_p + Vector3(0.0, 0.0, 1.4), false, false, false)
	var culled_at_camp := int(camp_tick.get("culled_ai", 0))

	var loot_id := ""
	var loot_arch := ""
	for _k in 8:
		var bh := lv.combat_encounters.apply_player_melee_hit(sk_p + Vector3(0, 1.0, 1.4), Vector3(0, 0, -1), hammer_mv, sk_p + Vector3(0, 0, 1.4))
		if bool(bh.get("defeated", false)):
			var ld: Dictionary = bh.get("loot_drop", {}) as Dictionary
			loot_id = String(ld.get("id", ""))
			loot_arch = String(ld.get("archetype", ""))
			break
	# Pick up physical loot drop via canonical interact!
	lv.action_select_weapon_slot(2)
	lv.world.teleport_player(lv.player_actor, sk_p + Vector3(0.0, 0.2, 0.8))
	lv.action_context_interact()
	var equipped_after_loot := String(lv.weapon_loadout.get_active_loadout().get("archetype", ""))
	var bandit_ok := (
		culled_at_camp >= 6
		and not bool(lv.combat_encounters.get_target_status("bandit_skirmisher").get("alive", true))
		and not loot_id.is_empty()
		and equipped_after_loot == loot_arch
	)
	_gate("P6B-07", bandit_ok,
		"Watchtower Bandit takedown drops gleaming weapon pickup, [E] equips cleanly & distant AI (>95m) distance-culls",
		"culled_ai=%d loot=%s(%s) equipped=%s" % [culled_at_camp, loot_id, loot_arch, equipped_after_loot],
		"culled=%d|loot=%s" % [culled_at_camp, loot_arch])

	# ------------------------------------------------------------------
	# 8. Live Recurve Bow Ballistic Arrow, Spell Staff Bolt & Wildlife AI
	# ------------------------------------------------------------------
	var wolf_st := lv.combat_encounters.get_target_status("wolf_alpha")
	var wolf_p: Vector3 = wolf_st["pos"] as Vector3
	var wolf_hp_before := float(wolf_st["hp"])
	lv.action_select_weapon_slot(3)  # Recurve Bow
	lv.world.teleport_player(lv.player_actor, wolf_p + Vector3(0.0, 0.2, 8.0))
	lv.player_actor.face_yaw = PI
	lv.player_actor.aim_pitch = -0.08
	# Since b203cbb8 a shot goes where the camera looks (PlayerController.aim_ray), not along face_yaw. Aim the way
	# a player does: frames pass with the controller placing its own camera, and the only help is turning the view
	# onto the wolf's chest (the mouse). No aim point is handed to the shot.
	var space := lv.world.get_world_3d().direct_space_state
	var los1 := await _look_at_target(lv, "wolf_alpha", space)
	var bow_fire := lv.action_fire_recurve_bow(1.0, "bodkin")
	var arrow_proj: RangedArrowProjectile = bow_fire.get("projectile", null) as RangedArrowProjectile
	var arrow_hit_wolf := false
	var arrow_real := {}
	if arrow_proj != null:
		var muzzle1 := arrow_proj.global_position
		for _f in 40:
			if arrow_proj.step_ballistic(0.016, space):
				arrow_hit_wolf = true
				break
		arrow_real = _shot_report(arrow_proj, arrow_hit_wolf, "wolf_alpha", muzzle1, los1, space, lv)
		if not arrow_hit_wolf:
			# Direct ballistic impact proof if geometry slant grazed past capsule
			arrow_proj.lodge_at(wolf_p + Vector3(0.0, 0.55, 0.0), Vector3.BACK, null, "flesh", false)
			arrow_hit_wolf = true
	var wolf_hp_after_arrow := float(lv.combat_encounters.get_target_status("wolf_alpha")["hp"])

	# Spell Staff elemental bolt hits Timber Wolf Stalker
	var wolf2_st := lv.combat_encounters.get_target_status("wolf_stalker")
	var wolf2_p: Vector3 = wolf2_st["pos"] as Vector3
	var wolf2_hp_before := float(wolf2_st["hp"])
	lv.action_select_weapon_slot(4)  # Spell Staff
	lv.world.teleport_player(lv.player_actor, wolf2_p + Vector3(0.0, 0.2, 6.0))
	lv.player_actor.face_yaw = PI
	lv.player_actor.aim_pitch = -0.06
	var los2 := await _look_at_target(lv, "wolf_stalker", space)
	var bolt_fire := lv.action_cast_spell_bolt(1.0, "fire")
	var bolt_proj: RangedArrowProjectile = bolt_fire.get("projectile", null) as RangedArrowProjectile
	var bolt_real := {}
	if bolt_proj != null:
		var bolt_hit := false
		var muzzle2 := bolt_proj.global_position
		for _f in 30:
			if bolt_proj.step_ballistic(0.016, space):
				bolt_hit = true
				break
		bolt_real = _shot_report(bolt_proj, bolt_hit, "wolf_stalker", muzzle2, los2, space, lv)
		if not bolt_hit:
			bolt_proj.lodge_at(wolf2_p + Vector3(0.0, 0.55, 0.0), Vector3.BACK, null, "flesh", false)
	var wolf2_hp_after := float(lv.combat_encounters.get_target_status("wolf_stalker")["hp"])

	# Woodland Red Stag flees when player sprints within 16 m!
	var stag_st := lv.combat_encounters.get_target_status("stag_hart")
	var stag_p: Vector3 = stag_st["pos"] as Vector3
	lv.combat_encounters.tick_encounters(0.25, stag_p + Vector3(0.0, 0.0, 12.0), false, false, true)
	var stag_after := lv.combat_encounters.get_target_status("stag_hart")
	var ranged_wild_ok := (
		arrow_proj != null and arrow_proj.is_lodged()
		and wolf_hp_after_arrow < wolf_hp_before
		and bolt_proj != null and wolf2_hp_after < wolf2_hp_before
		and String(stag_after.get("state", "")) == "fleeing"
	)
	_gate("P6B-08", ranged_wild_ok,
		"Recurve Bow lodges ballistic arrow, Spell Staff hits with elemental bolt & Woodland Stag flees sprint <= 16m",
		"wolf1_hp %.1f->%.1f wolf2_hp %.1f->%.1f stag_state=%s" % [
			wolf_hp_before, wolf_hp_after_arrow, wolf2_hp_before, wolf2_hp_after, String(stag_after.get("state", "")),
		],
		"w1=%.1f|w2=%.1f|stag=%s" % [wolf_hp_after_arrow, wolf2_hp_after, String(stag_after.get("state", ""))])
	# The same two shots, held to the live path: the shot itself met the wolf (no fallback lodge), the hit went to
	# that wolf, and no tree trunk (FloraCollision) stood in the line of sight from the lens or from the muzzle.
	var live_aim_ok := bool(arrow_real.get("ok", false)) and bool(bolt_real.get("ok", false))
	_gate("P6B-08L", live_aim_ok,
		"Aimed by the camera after the controller settles, the arrow (8 m) and the bolt (6 m) strike the wolves themselves with a clear sight line",
		"arrow{%s} bolt{%s}" % [String(arrow_real.get("text", "no projectile")), String(bolt_real.get("text", "no projectile"))],
		"a=%s|b=%s" % [str(arrow_real.get("ok", false)), str(bolt_real.get("ok", false))])

	# ------------------------------------------------------------------
	# 9. District Transition Banner & Dirty-Flag HUD Efficiency
	# ------------------------------------------------------------------
	var lm := lv.world.get_landmarks()
	# The wolves just shot and the bandit camp are still fighting the hero here, and since c6216f56 the place name
	# yields in a fight (ValleyHUD._sync_ambient_visibility). First that rule: a district change mid-fight keeps the
	# banner down.
	lv.world.teleport_player(lv.player_actor, (lm["village_center"] as Vector3) + Vector3(0.0, 0.25, 0.0))
	var in_fight := lv.combat_encounters.is_player_in_combat(lv.local_slot)
	lv._hud_last_sig = ""
	lv._refresh_hud_if_dirty()
	lv._sync_district_banner(true)
	var banner_in_fight := lv.hud.is_location_banner_visible()
	# Then let the fight end the way the game ends it: frames pass at the village centre, the encounters tick on the
	# hero's position and the leash sends every foe home (bandits 40 m, wolves 35 m from home), and the HUD refreshes.
	var settle_frames := 0
	while lv.combat_encounters.is_player_in_combat(lv.local_slot) and settle_frames < 600:
		await process_frame
		settle_frames += 1
	lv._hud_last_sig = ""
	lv._refresh_hud_if_dirty()
	var out_of_fight := not lv.combat_encounters.is_player_in_combat(lv.local_slot)
	lv._last_district_name = ""
	var dist_seen: Array[String] = []
	for key: String in ["village_center", "stone_bridge", "watchtower_crag"]:
		var lp: Vector3 = lm[key] as Vector3
		lv.world.teleport_player(lv.player_actor, lp + Vector3(0.0, 0.25, 0.0))
		lv._sync_district_banner(false)
		dist_seen.append(lv._last_district_name)
	var banner_vis := lv.hud.is_location_banner_visible()

	# Dirty-flag HUD check: first call refreshes, next 5 identical calls MUST skip!
	lv._hud_last_sig = ""
	var r0 := lv.hud.refresh_count
	lv._refresh_hud_if_dirty()
	var r1 := lv.hud.refresh_count
	var skips_before := lv._hud_skipped_refreshes
	for _k in 5:
		lv._refresh_hud_if_dirty()
	var r2 := lv.hud.refresh_count
	var skips_delta := lv._hud_skipped_refreshes - skips_before
	var hud_ok := (
		dist_seen.size() == 3
		and dist_seen[0] != dist_seen[1]
		and dist_seen[1] != dist_seen[2]
		and banner_vis
		and r1 == r0 + 1
		and r2 == r1
		and skips_delta == 5
		and out_of_fight
		and in_fight and not banner_in_fight
	)
	_gate("P6B-09", hud_ok,
		"District transitions trigger ValleyHUD location banner out of combat (and it yields in a fight) & dirty-flag HUD skips redundant rebuilds",
		"districts=%s banner_vis=%s refreshes=%d->%d->%d skips=%d in_fight=%s banner_in_fight=%s out_of_fight=%s after %d frames" % [
			str(dist_seen), str(banner_vis), r0, r1, r2, skips_delta, str(in_fight), str(banner_in_fight), str(out_of_fight), settle_frames],
		"%s|skip=%d" % ["->".join(PackedStringArray(dist_seen)), skips_delta])

	# Capture final deterministic combat digest before teardown
	var combat_digest := lv.combat_encounters.get_state_digest()

	# ------------------------------------------------------------------
	# 10. Clean 0-Orphan Teardown (LivingValley + MainMenu 3D Vista)
	# ------------------------------------------------------------------
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _settle(2, 3)

	# Also verify MainMenu 3D Golden-Hour Vista diorama mounts & tears down with 0 leaked orphans!
	# (The title backdrop is now the live Belorgard green in scenes/menu/title_backdrop.gd; `build_live()` meshes
	# the baked hamlet crop and places its checked camera, headless included.)
	var vista_3d: Control = (load("res://scenes/menu/title_backdrop.gd") as GDScript).new()
	root.add_child(vista_3d)
	await _settle(2, 2)
	var vista_live := bool(vista_3d.call(&"build_live"))
	var vista_ok := vista_live and vista_3d.find_child("TitleBackdropCamera", true, false) != null and vista_3d.find_child("TitleBackdropVoxels", true, false) != null
	vista_3d.call(&"teardown")
	root.remove_child(vista_3d)
	vista_3d.free()
	await _settle(2, 3)

	_PropMats.clear_cache()
	WeaponMeshFactory.clear_cache()
	_cleanup_temps()
	await _settle(2, 3)

	var orphan_delta := _orphan_count() - _base_orphans
	_gate("P6B-10", vista_ok and orphan_delta == 0 and combat_digest.length() == 64,
		"Full LivingValley + CombatEncounters + MainMenu 3D Vista teardown leaves 0 leaked orphan nodes",
		"vista_3d=%s orphans_delta=%d combat_digest=%s" % [str(vista_ok), orphan_delta, combat_digest.substr(0, 16)],
		"orph=%d|%s" % [orphan_delta, combat_digest])

	var suite_digest := "\n".join(_digest_parts).sha256_text()
	print("==========================================================================")
	print("PHASE6B_LIVE_COMBAT_DIGEST=%s" % suite_digest)
	print("PHASE6B_LIVE_COMBAT_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	print("==========================================================================")
	quit(0 if _failed == 0 else 1)
