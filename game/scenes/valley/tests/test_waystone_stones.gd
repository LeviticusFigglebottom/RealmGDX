extends SceneTree
## polish-r4 gates (docs/slice/polish-r4/README.md): the valley's five waystones on grounded standing stones in the
## DEFAULT game (no legacy kiosk switch), on the real Living Valley scene, headless:
##   DATA    each waystone's stone is in data/ai/voxel_props.json and merges into ONE mesh surface whose lowest point
##           is its ground origin;
##   GROUND  every stone stands on the terrain: its bottom within 0.1 m of the ground under its origin and use point,
##           no terrain under its footprint lower than its bottom (nothing floats);
##   CLEAR   by the road (its use point on the verge), off the carriageway, clear of buildings, residents' places,
##           water and trees; 6 m or more from every WS7 re-hosted mechanic and the props lane's props, and from the
##           other stones;
##   HUB     the pillar hub's record for each waystone is on its stone (world_pos = the stone, grounded, on_stone);
##   OPEN    standing before each stone and pressing interact (action_context_interact, through
##           ValleyEconomyBinding.REHOSTS kind "waystone") speaks that waystone:
##           receipt, NoticeFeed line, the interaction card; the card's choice opens the codex at its chapter;
##   DEAD    the old kiosk spots answer nothing;
##   DRAW    built with visuals: 5 MeshInstance3D, 5 surfaces, no shadow casters (5 draw calls in all);
##   KIOSK   no kiosk pole is shown (the hub is hidden and builds no kiosk mesh);
##   LEGACY  under show_legacy_kiosk_props the stones come down and the records go back to the kiosks; off again,
##           the stones come back.
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/tests/test_waystone_stones.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const CHAPTERS := {
	"grand_guild_post": WorldCodexModel.CHAPTER_CRAFTWORKS,
	"civic_cathedral_board": WorldCodexModel.CHAPTER_LIVELIHOODS,
	"admiralty_wayfarer_post": WorldCodexModel.CHAPTER_ALMANAC,
	"assize_exchequer_pillar": WorldCodexModel.CHAPTER_INSTITUTIONS,
	"apothecary_physick_post": WorldCodexModel.CHAPTER_LIVELIHOODS,
}

var _passed := 0
var _failed := 0
var _tmp: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" — " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" — " + detail) if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _temp_dir(tag: String) -> String:
	var base := OS.get_user_data_dir().path_join("test_waystone_stones_" + tag)
	_rm(base)
	DirAccess.make_dir_recursive_absolute(base)
	_tmp.append(base)
	return base


static func _rm(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var it := d.get_next()
	while it != "":
		if it != "." and it != "..":
			var full := path.path_join(it)
			if d.current_is_dir():
				_rm(full)
			else:
				DirAccess.remove_absolute(full)
		it = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _run() -> void:
	print("== polish-r4: the waystones on grounded standing stones (default game) ==")
	_gate_data()
	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	var sc: LivingValley = ps.instantiate() as LivingValley
	sc.autosave_root = _temp_dir("saves")
	sc.prefs_dir = _temp_dir("prefs")
	sc.enable_autosave = false
	root.add_child(sc)
	await _frames(3)
	var st := ValleyWaystoneStones.find(sc)
	_ok("GROUND", "the default game raises the stones", st != null and not sc.show_legacy_kiosk_props)
	if st != null:
		_gate_ground(sc, st)
		_gate_hub(sc, st)
		await _gate_open(sc, st)
		await _gate_dead(sc)
		_gate_draw(sc)
		_ok("KIOSK", "no kiosk pole is shown (hub hidden, no kiosk mesh built)",
			not sc.pillar_hub.visible and sc.pillar_hub._visual_nodes.is_empty())
		await _gate_legacy(sc)
	sc.prepare_for_teardown()
	sc.queue_free()
	await _frames(4)
	AiVoxelModels.clear_cache()
	_ok("ORPHANS", "no orphan nodes after the valley is freed",
		int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) == 0,
		"orphans=%d" % int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
	for d: String in _tmp:
		_rm(d)
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)


# ------------------------------------------------------------------ DATA

func _gate_data() -> void:
	var placed: Dictionary = AiVoxelModels.doc().get("placed", {})
	for spec: Dictionary in ValleyWaystoneStones.STONE_SPECS:
		var id := String(spec["id"])
		var parts := ValleyGroundedProps.parts_of(id)
		var me := AiVoxelModels.merged(parts)
		var low := me.get_aabb().position.y if me != null else INF
		var tall := me.get_aabb().size.y if me != null else 0.0
		_ok("DATA", "%s: one model, one merged surface, lowest point on its ground, %.2f m tall" % [id, tall],
			placed.has(id) and parts.size() == 1 and me != null and me.get_surface_count() == 1 and absf(low) <= 0.01
			and tall >= 1.7 and tall <= 2.3, "surfaces=%d low=%.3f" % [me.get_surface_count() if me != null else 0, low])


# ------------------------------------------------------------------ GROUND / CLEAR

func _gate_ground(sc: LivingValley, st: ValleyWaystoneStones) -> void:
	var f := sc.world.landscape.voxel_field
	_ok("GROUND", "all 5 stones are placed", st.placed.size() == 5, "placed=%s" % str(st.placed.keys()))
	var keep: Array[Vector3] = []
	for r: Dictionary in ValleyEconomyBinding.of(sc).rehost_points():
		if String(r["kind"]) != "waystone":
			keep.append(r["pos"])
	var gp := ValleyGroundedProps.of(sc)
	for k: String in gp.placed:
		keep.append((gp.placed[k] as Dictionary)["use"])
	for spec: Dictionary in ValleyWaystoneStones.STONE_SPECS:
		var id := String(spec["id"])
		var rec: Dictionary = st.placed.get(id, {})
		if rec.is_empty():
			_ok("GROUND", "%s placed" % id, false)
			continue
		var pos: Vector3 = rec["pos"]
		var use: Vector3 = rec["use"]
		var floats := 0
		var worst := 0.0
		for s: Vector3 in (rec["samples"] as Array):
			var gap := pos.y - sc.world.ground_y_at(s.x, s.z)
			worst = maxf(worst, gap)
			if gap > 0.01:
				floats += 1
		_ok("GROUND", "%s at (%.2f, %.2f, %.2f) yaw %.0f deg: bottom on the terrain, nothing floats" % [id, pos.x, pos.y, pos.z, rad_to_deg(float(rec["yaw"]))],
			absf(pos.y - sc.world.ground_y_at(pos.x, pos.z)) <= 0.1 and absf(pos.y - sc.world.ground_y_at(use.x, use.z)) <= 0.1 and floats == 0,
			"origin gap %.3f, use gap %.3f, %d floating samples (worst %.3f), moved %.1f m, level %s" % [pos.y - sc.world.ground_y_at(pos.x, pos.z),
				pos.y - sc.world.ground_y_at(use.x, use.z), floats, worst, float(rec["moved_m"]), str(rec["flat"])])
		var road_min := INF
		var blocked: Array[String] = []
		for s2: Vector3 in (rec["samples"] as Array):
			road_min = minf(road_min, f.road_edge_at(s2.x, s2.z))
			var why := st._blocked(Vector2(s2.x, s2.z), spec)
			if why != "" and why != "site":
				blocked.append(why)
		var use_edge := f.road_edge_at(use.x, use.z)
		_ok("CLEAR", "%s by the road: footprint %.1f m off the carriageway, use point %.1f m from its edge (<= %.1f), ground clear" % [id, road_min, use_edge, float(spec["road_max"])],
			road_min >= float(spec["road_min"]) and use_edge <= float(spec["road_max"]) and blocked.is_empty(), "blocked=%s" % str(blocked))
		var too_near := ""
		for kp: Vector3 in keep:
			if Vector2(kp.x - pos.x, kp.z - pos.z).length() < ValleyWaystoneStones.REHOST_KEEP_M:
				too_near += "(%.1f, %.1f) " % [kp.x, kp.z]
		_ok("CLEAR", "%s keeps %.0f m from every re-hosted mechanic and grounded prop" % [id, ValleyWaystoneStones.REHOST_KEEP_M], too_near == "", too_near)
	var near := ""
	for a: String in st.placed:
		for b: String in st.placed:
			if a < b and ((st.placed[a] as Dictionary)["pos"] as Vector3).distance_to((st.placed[b] as Dictionary)["pos"] as Vector3) < 12.0:
				near += "%s~%s " % [a, b]
	_ok("CLEAR", "no two stones within 12 m", near == "", near)


# ------------------------------------------------------------------ HUB

func _gate_hub(sc: LivingValley, st: ValleyWaystoneStones) -> void:
	var on := 0
	for spec: Dictionary in ValleyWaystoneStones.STONE_SPECS:
		var ws := sc.pillar_hub.get_waystone(String(spec["mech"]))
		var rec: Dictionary = st.placed.get(String(spec["id"]), {})
		if ws.is_empty() or rec.is_empty():
			continue
		var wp: Vector3 = ws["world_pos"]
		var kp: Vector3 = ws["kiosk_pos"]
		if bool(ws.get("on_stone", false)) and bool(ws.get("grounded", false)) and wp.is_equal_approx(rec["pos"]) and Vector2(wp.x - kp.x, wp.z - kp.z).length() > 8.0:
			on += 1
	_ok("HUB", "the hub's 5 waystone records stand on their stones (moved off the old kiosk spots)", on == 5 and sc.pillar_hub.waystone_count() == 5, "%d/5" % on)


# ------------------------------------------------------------------ OPEN / DEAD

func _gate_open(sc: LivingValley, st: ValleyWaystoneStones) -> void:
	var orch := sc.hud_orchestrator
	var nf := sc.session.notice_feed
	var opened := 0
	for spec: Dictionary in ValleyWaystoneStones.STONE_SPECS:
		var rec: Dictionary = st.placed.get(String(spec["id"]), {})
		if rec.is_empty():
			continue
		var mech := String(spec["mech"])
		var pos: Vector3 = rec["pos"]
		var use: Vector3 = rec["use"]
		# Stand 1.0 m out beyond the use point, before the cut face, on the ground there.
		var out := Vector3(use.x - pos.x, 0.0, use.z - pos.z).normalized()
		var stand := use + out * 1.0
		stand.y = sc.world.ground_y_at(stand.x, stand.z)
		sc.world.teleport_player(sc.player_actor, stand)
		sc.player_actor.global_position = stand
		# Looking at it, as a player before the stone does: the interact key goes to what the player looks at
		# (InteractPick, 4093a9e4), and since the shut-stall prompt (46e4ab76) stall_c's front 2 m behind the guild
		# stone's reading spot is a candidate too, so a hero left facing north there takes the stall, not the stone
		# (test_prop_collision's REACH gate turns the hero the same way).
		sc.player_actor.face_yaw = atan2(-out.x, -out.z)
		sc.player_actor.rotation.y = sc.player_actor.face_yaw
		sc.player_ctrl.cam_yaw = sc.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
		await _frames(1)
		sc.last_waystone_receipt.clear()
		var slot := sc.local_slot
		var jb := (nf.get_journal(slot).size() + nf.get_toasts(slot).size() + nf.get_pending_toasts(slot).size()) if nf.has_slot(slot) else 0
		sc.action_context_interact()
		await _frames(2)
		var ja := (nf.get_journal(slot).size() + nf.get_toasts(slot).size() + nf.get_pending_toasts(slot).size()) if nf.has_slot(slot) else 0
		var rc := sc.last_waystone_receipt
		var card := sc.pillar_hub.is_card_open() and not orch.is_codex_open()
		var btn := sc.pillar_hub.get_card_button(0)
		if btn != null:
			btn.pressed.emit()
			await _frames(2)
		var ch := orch.codex_screen.active_chapter if (orch.codex_screen != null and is_instance_valid(orch.codex_screen)) else ""
		var rh := ValleyEconomyBinding.of(sc).nearest_rehost(stand)
		var bound := String(rh.get("kind", "")) == "waystone" and String(rh.get("id", "")) == mech
		var good := bound and bool(rc.get("ok", false)) and String(rc.get("waystone_id", "")) == mech and ja > jb and card and orch.is_codex_open() and ch == String(CHAPTERS[mech])
		if good:
			opened += 1
		_ok("OPEN", "%s speaks from %s (stood %.1f m from the stone, pressed interact): notice, card, codex at its chapter" % [mech, String(spec["prop"]), Vector2(stand.x - pos.x, stand.z - pos.z).length()],
			good, "rehost=%s ok=%s id=%s journal+toasts %d->%d card=%s chapter=%s" % [String(rh.get("id", "")), str(rc.get("ok", false)), String(rc.get("waystone_id", "")), jb, ja, str(card), ch])
		sc.action_close_codex()
		sc.pillar_hub.close_card()
		await _frames(1)
	_ok("OPEN", "every waystone answers from its stone", opened == 5, "%d/5" % opened)


func _gate_dead(sc: LivingValley) -> void:
	var dead := 0
	for ws: Dictionary in sc.pillar_hub.list_waystones():
		var kp: Vector3 = ws["kiosk_pos"]
		var stand := Vector3(kp.x, sc.world.ground_y_at(kp.x, kp.z), kp.z + 0.8)
		sc.world.teleport_player(sc.player_actor, stand)
		sc.player_actor.global_position = stand
		sc.last_waystone_receipt.clear()
		sc.action_context_interact()
		await _frames(1)
		if sc.last_waystone_receipt.is_empty() and not sc.pillar_hub.is_card_open():
			dead += 1
		sc.pillar_hub.close_card()
	_ok("DEAD", "the 5 old kiosk spots answer nothing", dead == 5, "%d/5" % dead)


# ------------------------------------------------------------------ DRAW

func _gate_draw(sc: LivingValley) -> void:
	# The same placement, built with visuals as the windowed game does (a second node, freed after).
	var st2 := ValleyWaystoneStones.new()
	st2.host = sc
	sc.add_child(st2)
	st2.build(sc.world, true)
	var meshes := 0
	var surfaces := 0
	var shadows := 0
	for c in st2.get_children():
		if c is MeshInstance3D:
			meshes += 1
			surfaces += (c as MeshInstance3D).mesh.get_surface_count()
			if (c as MeshInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				shadows += 1
	_ok("DRAW", "5 stones = 5 meshes, 5 surfaces, no shadow casters (5 draw calls in all)", meshes == 5 and surfaces == 5 and shadows == 0,
		"meshes=%d surfaces=%d shadows=%d" % [meshes, surfaces, shadows])
	var same := true
	var st := ValleyWaystoneStones.find(sc)
	for k: String in st.placed:
		if not ((st2.placed.get(k, {}) as Dictionary).get("pos", Vector3.INF) as Vector3).is_equal_approx((st.placed[k] as Dictionary)["pos"]):
			same = false
	_ok("DRAW", "placement is deterministic (a second build puts every stone in the same spot)", same and st2.placed.size() == 5)
	sc.remove_child(st2)
	st2.free()


# ------------------------------------------------------------------ LEGACY

func _gate_legacy(sc: LivingValley) -> void:
	sc.show_legacy_kiosk_props = true
	sc.pillar_hub.build_waystones(sc.world, false)
	await _frames(2)
	var ws := sc.pillar_hub.get_waystone("grand_guild_post")
	var gone := ValleyWaystoneStones.find(sc) == null and not bool(ws.get("on_stone", false)) \
		and (ws["world_pos"] as Vector3).is_equal_approx(ws["kiosk_pos"])
	_ok("LEGACY", "with the legacy kiosk switch the stones come down and the waystone is back at its kiosk", gone)
	sc.show_legacy_kiosk_props = false
	sc.pillar_hub.build_waystones(sc.world, false)
	await _frames(2)
	var st := ValleyWaystoneStones.find(sc)
	ws = sc.pillar_hub.get_waystone("grand_guild_post")
	_ok("LEGACY", "switched off again, the stones stand once more", st != null and st.placed.size() == 5 and bool(ws.get("on_stone", false)))
