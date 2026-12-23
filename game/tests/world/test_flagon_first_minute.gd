extends SceneTree
## prod-first-look: the Sunken Flagon's first minute, headless, in the inn itself.
##   FF01  one HUD: the vitals and the weapon sockets are the valley's (HeroPlates), as faint as there while nothing is
##         spent, without words beside the bars; no spell bar until magic is in use
##   FF02  a change of school shows the spell bar, and it goes again by itself
##   FF03  at most two stage directions at a time; none of them over a talk
##   FF04  everybody in the room, spoken to, turns the face itself to within a three-quarter view of the lens
##   FF05  the first frame: nothing stands close before the lens, the room lies open ahead, there is light on the hero's back
##   FF06  built behind play (staged), the room is dressed the same
##   FF07  the hero comes in on clear floor, not inside a table
##   godot --headless --path game --script res://tests/world/test_flagon_first_minute.gd

const VH := preload("res://scenes/valley/valley_hud.gd")
const GAZE_MAX := 27.0          # deg between where a face really looks and the lens

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(gid: String, cond: bool, title: String, detail: Variant = "") -> void:
	print("  [%s] [%s] %s -- %s" % ["PASS" if cond else "FAIL", gid, title, str(detail)])
	if cond:
		_passed += 1
	else:
		_failed += 1


func _seconds(s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(s * 1000.0):
		await process_frame


func _run() -> void:
	var sc: Node = load("res://scenes/inn/inn_evening.tscn").instantiate()
	root.add_child(sc)
	await _seconds(1.0)
	_first_frame(sc)
	await _hud(sc)
	await _faces(sc)
	sc.queue_free()
	await process_frame
	await process_frame
	await _staged()
	print("FLAGON_FIRST_MINUTE_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	await process_frame
	await process_frame
	quit(1 if _failed > 0 else 0)


func _hud(sc: Node) -> void:
	var hud: CanvasLayer = sc.get("hud")
	hud.set("_loadout", WeaponLoadoutController.new(0))
	var plates: HeroPlates = hud.get("_plates")
	await _seconds(3.5)
	for _i in 600:                                    # the new weapon's name stands 2.5 s of the game's own time, more of the clock's on a slow machine
		if float(plates.get("_show_s")) <= 0.0:
			break
		await process_frame
	await _seconds(0.5)
	var spell: Control = hud.get("_spell_panel")
	var words := plates.vitals.find_children("*", "Label", true, false).size()
	_gate("FF01", is_equal_approx(plates.vitals.modulate.a, VH.CALM_VITALS_ALPHA) and plates.weapons.visible
		and is_equal_approx(plates.weapons.modulate.a, VH.CALM_WEAPONS_ALPHA) and words == 0 and spell.modulate.a == 0.0,
		"the valley's quiet HUD in the inn", "vitals %.2f weapons %.2f words %d spell bar %.2f" % [plates.vitals.modulate.a, plates.weapons.modulate.a, words, spell.modulate.a])
	sc.set("spell", 1)
	await _seconds(1.0)
	var shown := spell.modulate.a
	await _seconds(4.5)
	_gate("FF02", shown > 0.95 and spell.modulate.a == 0.0, "the spell bar comes with a change of school and goes", "%.2f then %.2f" % [shown, spell.modulate.a])
	for i in 5:
		hud.call(&"add_caption", "Mags watches you, %d." % i, "bark" if i % 2 == 0 else "tell")
	var log_lines := String((hud.get("_log") as RichTextLabel).text).split("\n", false).size()
	hud.call(&"dialogue_open", true)
	var in_talk := (hud.get("_captions") as Control).visible
	hud.call(&"dialogue_open", false)
	_gate("FF03", log_lines <= 2 and not in_talk and (hud.get("_captions") as Control).visible, "two stage directions at most, none in a talk", "%d lines" % log_lines)


func _faces(sc: Node) -> void:
	var b: Object = sc.get("bubble")
	var pc: PlayerController = sc.get("pc")
	var a := pc.actor
	var panel: DialoguePanel = sc.get("panel")
	var told := []
	var worst := 0.0
	for id: int in b.get("npcs"):
		var n: RigActor = b.get("npcs")[id]
		if not n.is_present() or n.is_down():
			continue
		var nm := String(b.get("store").call(&"first_name", id))
		var side := 1.0 if nm != "Marta" else -1.0             # she stands behind her counter: from the room
		a.global_position = n.global_position + Vector3(sin(n.rotation.y), 0.1, cos(n.rotation.y)) * Vector3(1.5, side, 1.5)
		a.velocity = Vector3.ZERO
		b.call(&"teleported", a)
		await _seconds(0.3)
		sc.call(&"send", &"dialogue_choice", {"npc": n.actor_id, "choice": "open"})
		await _seconds(1.6)
		var cam := root.get_camera_3d()
		if not panel.visible or not (cam is TalkLens):
			told.append("%s: no talk" % nm)
			worst = 180.0
			continue
		var d := cam.global_position - TalkLens.face_of(n.rig)
		var off := absf(rad_to_deg(angle_difference(TalkLens.gaze_of(n.rig), atan2(d.x, d.z))))
		worst = maxf(worst, off)
		told.append("%s %.0f" % [nm, off])
		panel.close()
		await _seconds(0.3)
	_gate("FF04", told.size() >= 7 and worst <= GAZE_MAX, "every face in the room comes round to the lens (deg off)", told)


## FF06: built behind play, as the launcher builds it (staged), the room is dressed the same: Wendel's chair stands
## beside the hearth and not before it, and the fire basket and its flame are there. (A merge once left the staged
## build with the door alone; only a picture showed it.)
func _staged() -> void:
	var sc: Node = load("res://scenes/inn/inn_evening.tscn").instantiate()
	sc.set("staged_build", true)
	root.add_child(sc)
	var t0 := Time.get_ticks_msec()
	while not bool(sc.get("build_done")) and Time.get_ticks_msec() - t0 < 180000:
		sc.call(&"build_step")              # as the launcher does: a step a frame
		await process_frame
	await _seconds(0.5)
	var Inn: GDScript = sc.get_script()
	var o := Vector3i(DungeonInn.LO.x + 26, DungeonBuilder.FY, DungeonInn.HEARTH_Z - 34)
	var before_fire := 0
	for x in range(o.x + 4, o.x + 14):
		for y in range(o.y + 6, o.y + 26):
			for z in range(o.z, o.z + 14):
				before_fire += int(_vox(sc, x, y, z) != 0)
	var at: Vector3 = Inn.get("HEARTH_FIRE_V")
	var basket := 0                                     # round nine: the mouth's soot (InnEvening._soot_the_mouth), dark rock on the jambs
	var drock: Array = (sc.get("builder") as Object).get("pal").groups[&"drock"]
	for x in range(DungeonInn.LO.x, DungeonInn.LO.x + 12):
		for y in range(DungeonBuilder.FY + 2, DungeonBuilder.FY + 20):
			for z: int in [DungeonInn.HEARTH_Z - 18, DungeonInn.HEARTH_Z + 18]:
				basket += int(drock.has(_vox(sc, x, y, z)))
	var grate := basket >= 300
	var flames := sc.find_children("*", "VoxelFlame", true, false).filter(func(f: Node) -> bool: return (f as Node3D).global_position.distance_to(sc.call(&"vpos", at)) < 0.05).size()
	var wh: Variant = sc.get("world_hud")              # its parts were steps of their own (inn.people_whud_parts)
	var hud_ok := wh == null or (bool((wh as Object).get("_built")) and (wh as Object).get("screens_host") != null)
	_gate("FF06", bool(sc.get("build_done")) and before_fire == 0 and grate and flames == 1 and hud_ok, "built behind play, the room is dressed the same",
		"built %s in %d ms; chair voxels left before the fire %d, soot on the jambs %d, flames in the firebox %d, world HUD %s (worst step %s)" % [sc.get("build_done"), Time.get_ticks_msec() - t0, before_fire, basket, flames,
			"none" if wh == null else str((wh as Object).get("build_ms")), _worst_step(sc.get("build_step_ms"))])
	sc.queue_free()
	await process_frame
	await process_frame


## A voxel of the room as it stands: the taproom is carved out of the world volume into the live MatterRegion.
func _vox(sc: Node, x: int, y: int, z: int) -> int:
	var reg: MatterRegion = sc.get("region") as MatterRegion
	if reg != null and reg.volume != null:
		var l := Vector3i(x, y, z) - reg.origin
		var sz := reg.volume.get_size()
		if l.x >= 0 and l.y >= 0 and l.z >= 0 and l.x < sz.x and l.y < sz.y and l.z < sz.z:
			return reg.volume.get_voxel(l.x, l.y, l.z)
	return (sc.get("builder").volume as VoxelVolume).get_voxel(x, y, z)


func _worst_step(ms: Variant) -> String:
	var best := ""
	var top := -1.0
	for k: Variant in (ms as Dictionary if ms is Dictionary else {}):
		if float(ms[k]) > top:
			top = float(ms[k])
			best = "%s %.0f ms" % [k, top]
	return best


## Rays over the arrival picture: what solid thing stands within 1.6 m of the lens, how the hero stands in the doorway.
func _first_frame(sc: Node) -> void:
	var pc: PlayerController = sc.get("pc")
	var cam := pc.cam
	var space := root.get_world_3d().direct_space_state
	var ty := tan(deg_to_rad(cam.fov * 0.5))
	var near := 0
	for gx in 32:
		for gy in 18:
			var d := Vector3(((gx + 0.5) / 16.0 - 1.0) * ty * 16.0 / 9.0, ((gy + 0.5) / 9.0 - 1.0) * ty, -1.0)
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + cam.global_basis * d * 1.6, 1)).is_empty():
				near += 1
	var share := near / 576.0
	var eye := pc.actor.global_position + Vector3.UP * 1.5
	# Round eight: he faces 17 degrees toward the bar (Marta and the hearth both in the first picture); the long table
	# before the bar stands 3.8 m out along that line, so "open ahead" is 3.5 m (it was 6 m straight down the room).
	var ahead := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + Vector3(sin(pc.actor.rotation.y), 0.0, cos(pc.actor.rotation.y)) * 3.5, 1))
	var lit := 0
	for s: Dictionary in (sc.get("lights") as LightPool)._sources:
		if (s.pos as Vector3).distance_to(eye) < 3.5 and (s.pos as Vector3).z < eye.z:
			lit += 1
	# Round ten: he stands a step or two into the room (the lens inside it), past one of the passage's torches; the
	# door's own fill light (not pooled, inn_evening._light_the_way_in) is on his back too, and counts while its own
	# reach (5 m) lies over him.
	var fills: Array = []
	for f: Node in sc.find_children("DoorFill*", "OmniLight3D", true, false):
		var fp := (f as Node3D).global_position
		fills.append("%.1f m%s" % [fp.distance_to(eye), "" if fp.z < eye.z else " ahead"])
		if fp.distance_to(eye) < (f as OmniLight3D).omni_range and fp.z < eye.z:     # its own reach lies over him
			lit += 1
	print("    FF05 door fills: %s" % [fills])
	# Round eight: Marta at the bar is in the first picture (her head inside the frame, in front of the lens).
	var b: Object = sc.get("bubble")
	var on := -1.0
	var hidden := ""
	if b != null and b.get("npcs") is Dictionary:
		var mid: Variant = b.get("store").call(&"person_by_key", &"marta")
		var mt: Variant = (b.get("npcs") as Dictionary).get(mid)
		if mt is Node3D:
			var head := (mt as Node3D).global_position + Vector3(0, 1.6, 0)
			if not cam.is_position_behind(head):
				on = cam.unproject_position(head).x / root.get_visible_rect().size.x
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, head, 1, [pc.actor.get_rid()]))
			if not hit.is_empty() and (hit.position as Vector3).distance_to(head) > 0.45:
				hidden = " behind something %.1f m away" % cam.global_position.distance_to(hit.position)
	var off := pc.actor.global_position.distance_to(b.get("spawn_at")) if b != null else INF
	_gate("FF07", off < 0.1 and pc.actor.is_on_floor(), "the hero comes in on clear floor, not in the furniture", "%.2f m from the arrival spot, on the floor %s" % [off, pc.actor.is_on_floor()])
	_gate("FF05", share <= 0.12 and ahead.is_empty() and lit >= 2 and on > 0.02 and on < 0.98 and hidden == "",
		"coming in: no post fills the view, the room lies open ahead, light on the hero's back, Marta in the picture",
		"near the lens %.0f %%, ahead %s, lights behind %d, Marta at %.0f %% across" % [share * 100.0, "open" if ahead.is_empty() else "%.1f m" % eye.distance_to(ahead.position), lit, on * 100.0] + hidden)
