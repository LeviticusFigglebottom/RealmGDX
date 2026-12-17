extends SceneTree
## Iteration stage: whole figures from real descriptions (heroes, kits, villagers), written out as triangles for an
## offline look (headless). godot --headless --path game --script res://rig/figure/tools/figure_stage.gd -- dump=<file>
##   set=heroes|kits|roles|ages [yaw=25] [res=4] [factor=1] [seed=1]

const HeadStage := preload("res://rig/figure/tools/head_stage.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := {"dump": "", "set": "heroes", "yaw": "25", "res": "4", "factor": "1", "seed": "1", "grip": "0", "pose": ""}
	for s: String in OS.get_cmdline_user_args():
		if s.contains("="):
			a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var ds: Array = []
	var sd := int(a.seed)
	match a.set:
		"heroes":
			for p: Dictionary in HeroLook.presets():
				ds.append(HeroLook.rig_desc(p.appearance, HeroLook.DRESSES[ds.size() % 5]))
		"kits":
			for k: StringName in GearLayers.KITS:
				ds.append(GearLayers.hero_desc(k))
			for k: StringName in [&"watch", &"sergeant", &"outlaw", &"outlaw", &"outlaw"]:
				ds.append(NpcAssembler.build_rig_desc(NpcAssembler.look_for({person_seed = sd + ds.size(), role = &"guard" if k != &"outlaw" else &"commoner", gear_kit = k, age_band = &"adult"})))
		"named", "named2":
			var cast := [[&"tavernkeep", &"f", &"adult", &"marta_quillfeather"], [&"noble", &"m", &"adult", &"ser_aldric"], [&"commoner", &"f", &"adult", &"maud_harrow"], [&"smith", &"m", &"adult", &"orin_forge"],
				[&"bandit", &"m", &"adult", &"bandit_cleaver"], [&"bandit", &"m", &"youth", &"bandit_skirmisher"], [&"bandit", &"f", &"adult", &"bandit_marksman"], [&"farmer", &"m", &"elder", &"wendel_marsh"],
				[&"guard", &"m", &"adult", &"torwald_reed"], [&"guard", &"m", &"adult", &"garren_pike"], [&"guard", &"f", &"adult", &"lyra_fenwick"], [&"priest", &"f", &"adult", &"odile_vane"],
				[&"merchant", &"f", &"adult", &"maelis_coin"], [&"scholar", &"m", &"adult", &"rowan_ash"], [&"commoner", &"f", &"elder", &"edyth_barrow"], [&"commoner", &"f", &"adult", &"vela_loom"]]
			for c: Array in (cast.slice(0, 8) if a.set == "named" else cast.slice(8)):
				ds.append(NpcAssembler.build_rig_desc(NpcAssembler.look_for({person_seed = 7919 + ds.size() * 13, role = c[0], sex = c[1], age_band = c[2], named = c[3],
					gear_kit = &"outlaw" if c[0] == &"bandit" else &""})))
		"ages":
			for ag: StringName in [&"child", &"child", &"youth", &"youth", &"adult", &"adult", &"elder", &"elder"]:
				ds.append(NpcAssembler.build_rig_desc(NpcAssembler.look_for({person_seed = sd + ds.size(), age_band = ag, sex = &"f" if ds.size() % 2 == 0 else &"m"})))
		_:
			var roles: Array = String(a.set).split(",")
			for r: String in roles:
				ds.append(NpcAssembler.build_rig_desc(NpcAssembler.look_for({person_seed = sd + ds.size() * 31, role = StringName(r), age_band = &"adult"}, {culture = StringName(a.get("culture", "hearthfolk"))})))
	var tris := PackedFloat32Array()
	for i in ds.size():
		var t0 := Time.get_ticks_usec()
		var f := FigureSculpt.new()
		if not f.plan(ds[i]):
			print("figure ", i, " not planned")
			continue
		var t1 := Time.get_ticks_usec()
		f.sculpt(int(a.res))
		f.sculptor.call(&"set_relax", int(a.get("relax", str(FigureSculpt.RELAX))))
		var t2 := Time.get_ticks_usec()
		var verts := 0
		var fold := FigureSculpt.folded(a.grip == "1", a.grip == "1")
		# unskinned meshes are bone-local, so each bone is baked alone here; the timing is of one bake of them all
		var arr_all: Array = f.sculptor.call(&"bake", PackedInt32Array(range(15)), int(a.factor), fold, true)
		verts = (arr_all[0] as PackedVector3Array).size()
		var t3 := Time.get_ticks_usec()
		for b in RigParts.BONES.size():
			if a.has("only") and not String(RigParts.BONES[b]) in String(a.only).split(","):
				continue
			var arr: Array = f.sculptor.call(&"bake", PackedInt32Array([b]), int(a.factor), fold, false)
			var x := Transform3D(Basis(Vector3.UP, deg_to_rad(float(a.yaw))), Vector3(-1.95 + 1.3 * (i % 4) if ds.size() > 4 else -1.65 + 1.1 * i, 0.0 if i >= 4 or ds.size() <= 4 else 2.0, 0))
			HeadStage.add_tris(tris, arr, x * Transform3D(Basis(), f.joints[b] / 16.0))
		print("figure %d: plan %d us, sculpt %d us, bake %d us, %d floats, %d verts" % [i, t1 - t0, t2 - t1, t3 - t2, f.ops.list.size(), verts])
	FileAccess.open(a.dump, FileAccess.WRITE).store_buffer(tris.to_byte_array())
	quit()
