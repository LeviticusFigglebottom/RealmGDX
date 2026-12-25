extends "res://tools/visual_audit/capture_contact_sheet.gd"
## Weapon art frames from the live valley: every weapon and shield in the hero's hand, third person, close on the
## grip and first person, in one windowed run.
##   godot --path game --script res://tools/visual_audit/weapon_frames.gd -- out=<dir> [kits=arming_sword+heater_shield,ash_spear]
##        [views=tp,far,grip,grip2,fp,talk] [tier=steel] [tag=<suffix>] [vol=<volumes.json>] [hour=12] [block=1]
##   vol= reads another export (gear_grids.py export --per-metre 64 --out FILE) to compare voxel sizes; several
##   (comma separated) are shot one after another, tagged by file name.
## tp: 3 m; far: the play camera behind the shoulder; talk: 1.7 m; grip: the holding hand from both sides; fp: first person.

const ALL_KITS := "arming_sword+heater_shield,arming_sword+buckler,arming_sword+kite_shield,bastard_longsword,falchion,battle_axe,great_dane_axe,flanged_mace,lucerne_warhammer,ash_spear,halberd,rondel_dagger,recurve_bow,spell_staff"

var _kits := ALL_KITS
var _views := "tp,grip,fp"
var _tiers := "steel"
var _tag := ""
var _vols: Array[String] = []
var _shot_hour := 12
var _block := false


func _initialize() -> void:
	_only.append("weapons")
	_res_filter.append(Vector2i(1920, 1080))
	for a: String in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		match kv[0]:
			"kits": _kits = kv[1]
			"views": _views = kv[1]
			"tier": _tiers = kv[1]
			"tag": _tag = "_" + kv[1]
			"hour": _shot_hour = int(kv[1])
			"block": _block = kv[1] == "1"
			"vol": _vols.assign(Array(kv[1].split(",", false)))
	super()


func _crop(name: String, r: Rect2i) -> void:
	MouseCaptureOwner.of_tree(self).set_reason(&"capture_tool", root, true)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image().get_region(r)
	_note("%s %s/%s.png" % ["saved" if img.save_png("%s/%s.png" % [_out, name]) == OK else "FAILED", _out, name])


func _valley_shots() -> void:
	await _set_hour(_shot_hour)
	await _place(POSE_SPOT.x, POSE_SPOT.y, Vector2(POSE_SPOT.x + 14.0, POSE_SPOT.y - 0.9))
	if _vols.is_empty():
		await _all_kits(_tag)
		return
	for v: String in _vols:
		VoxelGear.clear_cache()
		VoxelGear.data_path = v
		await _all_kits("_" + v.get_file().get_basename() + _tag)


func _all_kits(tag: String) -> void:
	for tier: String in _tiers.split(",", false):
		for kit: String in _kits.split(",", false):
			# bow/kite_shield: the bow with a kite shield in the other slot (carried slung on the back)
			var carry := kit.get_slice("/", 1) if kit.contains("/") else ""
			var p := kit.get_slice("/", 0).split("+")
			var shield := p[1] if p.size() > 1 else ""
			var slot := 1 if shield != "" else 2
			if carry != "":
				_lv.call("action_equip_weapon_in_slot", 3 - slot, "arming_sword", "steel", carry)
			else:
				_lv.call("action_equip_weapon_in_slot", 3 - slot, "flanged_mace", "steel", "")
			_lv.call("action_select_weapon_slot", 3 - slot)
			_lv.call("action_equip_weapon_in_slot", slot, p[0], tier, shield)
			_lv.call("action_select_weapon_slot", slot)
			await _seconds(0.7)
			await _one(kit.replace("+", "_").replace("/", "_carry_") + ("" if tier == "steel" else "_" + tier) + tag, p[0], shield)


func _one(name: String, arch: String, shield: String) -> void:
	var pc: Variant = _pc()
	var fsm: Variant = _actor().get("fsm")
	if _block:
		fsm.call("set_block", true)
		await _seconds(0.5)
	for v: String in _views.split(",", false):
		match v:
			"tp":
				await _orbit_cam(-0.6, 2.9)
				await _crop("tp_" + name, Rect2i(420, 40, 1080, 1000))
			"tpb":
				await _orbit_cam(0.6, 2.9)
				await _crop("tpb_" + name, Rect2i(420, 40, 1080, 1000))
			"talk":
				await _orbit_cam(-0.45, 1.75, 1.35, 1.0)
				await _crop("talk_" + name, Rect2i(300, 0, 1320, 1080))
			"far":
				await _orbit_cam(PI - 0.35, 4.4, 1.9, 1.15)
				await _crop("far_" + name, Rect2i(560, 240, 800, 720))
			"grip", "grip2":
				await _grip_cam(1.0 if v == "grip" else -1.0, shield != "" or arch == "recurve_bow")
				await _crop(v + "_" + name, Rect2i(460, 40, 1000, 1000))
			"fp":
				pc.set("camera_override", false)
				pc.call("set_view", &"fp")
				pc.set("cam_pitch", -0.06)
				await _seconds(0.8)
				_note("fp %s: %s" % [name, _vm_cover()])
				await _crop("fp_" + name, Rect2i(0, 0, 1920, 1080))
				if arch == "recurve_bow":
					fsm.call("begin_attack", &"right", true)
					await _seconds(1.6)
					await _crop("fp_drawn_" + name, Rect2i(0, 0, 1920, 1080))
					pc.call("set_view", &"tp")
					await _orbit_cam(-1.35, 2.9)
					await _crop("tp_drawn_" + name, Rect2i(420, 40, 1080, 1000))
					fsm.call("feint")
					await _seconds(0.3)
					fsm.call("set_block", false)
					_lv.call("_set_bow_rig_draw", 0.0)
					_actor().get("anim").set("bow_draw_weight", 0.0)
				pc.call("set_view", &"tp")
				await _seconds(0.3)
	if _block:
		fsm.call("set_block", false)


## Close on the hand that holds it (the left one for a bow or a shield's straps when `left`).
func _grip_cam(side: float, _left: bool) -> void:
	var a := _actor()
	var pc: Variant = _pc()
	var cam := pc.get("cam") as Camera3D
	if not _cam_local_saved:
		_cam_local = cam.transform
		_cam_local_saved = true
	pc.set("camera_override", true)
	var rig := a.get("rig") as VoxelRig
	var left := rig.held(&"weapon_l") != null and rig.held(&"weapon_r") == null
	for s: StringName in rig.sockets:
		for c in (rig.sockets[s] as Node3D).get_children():
			if c.has_method(&"set_draw_amount"):
				left = true
	var at := (rig.sockets[&"weapon_l" if left else &"weapon_r"] as Node3D).global_position
	var fy := float(a.get("face_yaw")) - (0.95 if side > 0.0 else 2.1) * (-1.0 if left else 1.0)
	var eye := at + Vector3(sin(fy), 0.22, cos(fy)) * 0.95
	cam.global_transform = Transform3D(Basis.IDENTITY, eye).looking_at(at, Vector3.UP)
	cam.make_current()
	await _frames(6)
