extends SceneTree
## NPC and inn-patron kits (gear/README "valley villagers, bandits and the patron wear no GearLayers kit";
## feel/README; WS10). Every Belorgard resident is built the way ValleyResidents._build_rig builds them and
## every reference inn patron the way the inn does (RigParts.patron); each must wear a GearLayers kit:
##   - residents: a kit from GearLayers.NPC_KITS (those who carry arms) or CIVIL_KITS (everyone else) with
##     at least MIN_PAINTED body voxels repainted; civilian kits add no voxels (nothing that can clip);
##   - patrons: the working kit (shoes and a belt) painted on the figure's own parts, voxel count unchanged;
##   - draw calls: a dressed resident is still one baked mesh on the crowd's one shared material;
##   - role table: guards keep the watch kit, outlaws the outlaw kit, children never wear armour;
##   - deterministic: the same resident built twice is the same figure.
## Run: godot --headless --path game --script res://rig/tests/test_npc_kits.gd

const MIN_PAINTED := 12

var fails := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print(("    ok " if ok else "    x ") + msg)


## The look ValleyResidents._build_rig asks NpcAssembler for (world seed 1, hearthfolk).
static func _resident_look(p: Dictionary, world_seed: int) -> NpcLook:
	var lk: Dictionary = p.get("look", {}) as Dictionary
	var eid := AiData.key_id(String(p["key"]))
	return NpcAssembler.look_for({
		person_seed = world_seed * 7919 + (eid & 0xFFFFFF),
		lineage_seed = (AiData.key_id(String(p.get("home", ""))) & 0xFFFF) + 1,
		culture = &"hearthfolk",
		role = StringName(String(lk.get("role", "commoner"))),
		wealth = StringName(String(lk.get("wealth", "common"))),
		sex = StringName(String(lk.get("sex", "m"))),
		age_band = StringName(String(lk.get("age_band", "adult"))),
	}, {culture = &"hearthfolk", wealth = StringName(String(lk.get("wealth", "common"))), variety = 1.0, gore = "off"})


static func _voxels(rd: Dictionary) -> int:
	var n := 0
	for b: StringName in rd.parts:
		var v: VoxelVolume = rd.parts[b].volume
		var sz := v.get_size()
		for y in sz.y:
			for z in sz.z:
				for x in sz.x:
					if v.get_voxel(x, y, z) != 0:
						n += 1
	return n


static func _digest(rd: Dictionary) -> int:
	var h := 17
	for b: StringName in rd.parts:
		var v: VoxelVolume = rd.parts[b].volume
		var sz := v.get_size()
		for y in sz.y:
			for z in sz.z:
				for x in sz.x:
					h = (h * 31 + v.get_voxel(x, y, z)) & 0x7FFFFFFF
	return h


func _run() -> void:
	# ---------- residents ----------
	var table := ResidentScheduleTable.new(1, false)
	var kits := {}
	var bad: Array[String] = []
	var civil_added := 0
	var mat := StandardMaterial3D.new()
	var glow := StandardMaterial3D.new()
	var stage := Node3D.new()
	root.add_child(stage)
	var max_skins := 0
	var shared := true
	for p: Dictionary in table.people:
		var rd := NpcAssembler.build_rig_desc(_resident_look(p, 1))
		var kit: StringName = rd.get("gear_kit", &"")
		var painted := int(rd.get("gear_painted", 0))
		kits[kit] = int(kits.get(kit, 0)) + 1
		var dressed := (kit in GearLayers.NPC_KITS or kit in GearLayers.CIVIL_KITS) and painted >= MIN_PAINTED
		if not dressed:
			bad.append("%s (%s, kit '%s', %d painted)" % [p["key"], (p.get("look", {}) as Dictionary).get("role", "?"), kit, painted])
		if kit in GearLayers.CIVIL_KITS:
			var plain := NpcAssembler.build_volume(_resident_look(p, 1))
			var nv := 0
			var vol: VoxelVolume = plain.volume
			var sz := vol.get_size()
			for y in sz.y:
				for z in sz.z:
					for x in sz.x:
						if vol.get_voxel(x, y, z) != 0:
							nv += 1
			civil_added += absi(_voxels(rd) - nv)
		var rig := CrowdRig.from_desc(rd, mat, glow)
		stage.add_child(rig)
		max_skins = maxi(max_skins, rig.skins.size())
		for sk: MeshInstance3D in rig.skins:
			var m: Material = sk.material_override if sk.material_override != null else (sk.mesh.surface_get_material(0) if sk.mesh != null and sk.mesh.get_surface_count() > 0 else null)
			if sk.mesh != null and sk.mesh.get_surface_count() > 1:
				shared = false
			if m != null and m != mat and not (m is ShaderMaterial):
				shared = false
	print("    residents: %d, kits %s" % [table.people.size(), kits])
	check(table.people.size() >= 19, "the Belorgard table has its residents (%d)" % table.people.size())
	check(bad.is_empty(), "every resident wears a GearLayers kit with at least %d voxels painted %s" % [MIN_PAINTED, bad])
	check(civil_added == 0, "working dress repaints only: %d voxels added or lost over the civilian residents" % civil_added)
	check(max_skins <= 2 and shared, "a dressed resident is still one baked mesh (at most %d skins, the second the first-person hide layer) on one material" % max_skins)
	stage.queue_free()
	# ---------- patrons ----------
	var pbad: Array[String] = []
	for e: Array in NpcLook.patron_recipes():
		var look := NpcLook.from_patron_recipe(e[1])
		var rd := RigParts.patron(look)
		var before := _voxels(RigParts.patron(look, false))
		var painted := int(rd.get("gear_painted", 0))
		if rd.get("gear_kit", &"") != &"working" or painted < MIN_PAINTED or _voxels(rd) != before:
			pbad.append("%s (kit '%s', %d painted, %d -> %d voxels)" % [e[0], rd.get("gear_kit", &""), painted, before, _voxels(rd)])
	check(pbad.is_empty(), "every inn patron (%d) wears the working kit, repaints only %s" % [NpcLook.patron_recipes().size(), pbad])
	# ---------- role table ----------
	var guard := NpcLook.new()
	guard.recipe = {&"role": &"guard", &"wealth": &"common", &"age_band": &"adult"}
	var outlaw := NpcLook.new()
	outlaw.recipe = {&"role": &"bandit", &"age_band": &"adult"}
	var child := NpcLook.new()
	child.recipe = {&"role": &"guard", &"age_band": &"child"}
	var smith := NpcLook.new()
	smith.recipe = {&"role": &"smith", &"age_band": &"adult"}
	check(GearLayers.npc_kit_for(guard) == &"watch" and GearLayers.npc_kit_for(outlaw) == &"outlaw",
		"guards keep the watch kit, outlaws the outlaw kit (%s, %s)" % [GearLayers.npc_kit_for(guard), GearLayers.npc_kit_for(outlaw)])
	check(GearLayers.npc_kit_for(child) == &"child" and GearLayers.npc_kit_for(smith) == &"smith",
		"a child is never put in armour (%s); the smith wears the forge apron (%s)" % [GearLayers.npc_kit_for(child), GearLayers.npc_kit_for(smith)])
	# ---------- determinism ----------
	var p0: Dictionary = table.people[0]
	var d1 := _digest(NpcAssembler.build_rig_desc(_resident_look(p0, 1)))
	var d2 := _digest(NpcAssembler.build_rig_desc(_resident_look(p0, 1)))
	check(d1 == d2, "the same resident built twice is the same figure (%d)" % d1)
	await process_frame
	print("NPC KITS: %d checks, %d failed" % [checks, fails])
	quit(fails)
