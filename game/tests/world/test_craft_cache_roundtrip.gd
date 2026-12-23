extends SceneTree
## Craft cache round trip (lane ci3): a building read back from the disk caches must be the building grown fresh,
## so a player's second launch shows the same valley as the first. VoxelCraftJob keeps two caches in user://cache:
## craft_<key>.bin (the grown volume; mesh and collision rebuilt from it) and craftpf_<key>.bin (the finished prefab,
## mesh surfaces and all, written on a worker after the overworld reads a miss back).
##
## For a cottage, an M4 building and a prop of the valley's site plan: grow fresh (their cache files removed, the
## shipped cache off), then read through the volume cache, then write the finished-prefab cache the way
## VoxelOverworld does (write_pf_caches + wait_pf_writes) and read through it. Per key, the collision faces, the
## metadata and every surface the game merges must match the fresh prefab (CraftJob.prefab_digest).
##
## The finished-prefab cache drops the mesher's tangents (PF_SLOTS has none). That is only safe while nothing reads
## them: the voxel shader names no TANGENT / BINORMAL / NORMAL_MAP, and the fresh mesh carries no slot beyond
## PF_SLOTS but the tangents. Both are checked here; if either changes, the cache must keep the new slot.
##
## Planted faults: a moved collision vertex, a recoloured surface, a lost light and a dropped surface each written
## through the real cache writer and read back must be caught; a shader using TANGENT and a mesh with a CUSTOM0
## slot must be flagged.
##   godot --headless --path game --script res://tests/world/test_craft_cache_roundtrip.gd

const LandscapeT := preload("res://scenes/valley/valley_landscape_builder.gd")
const CraftJobT := preload("res://world/grammar/voxel_craft_job.gd")
const VOXEL_SHADER := "res://shaders/voxel.gdshader"
const PLANT_PATH := "user://cache/craftpf_planted_fault_roundtrip.bin"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(label: String, cond: bool, detail := "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" - " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s%s" % [label, (" - " + detail) if detail != "" else ""])


func _job(sites: Array) -> CraftJobT:
	M4BiomeData.clear_cache()
	CottageGrammar.reset_cache()
	var j := CraftJobT.new()
	j.start(sites)
	j.wait()
	return j


## Keys whose prefab in `b` differs from the one in `a` (by digest).
static func _diff_keys(a: CraftJobT, b: CraftJobT, deep := true) -> Array:
	var out: Array = []
	for i in a.keys.size():
		var bi := b.keys.find(a.keys[i])
		if bi < 0 or CraftJobT.prefab_digest(a.built[i], deep) != CraftJobT.prefab_digest(b.built[bi], deep):
			out.append(a.keys[i])
	return out


## True when a shader source reads tangent-space data, which the finished-prefab cache does not keep.
static func shader_needs_tangents(src: String) -> bool:
	for w: String in ["TANGENT", "BINORMAL", "NORMAL_MAP"]:
		if src.contains(w):
			return true
	return false


## The mesh slots a surface carries that the finished-prefab cache would drop, other than the tangents.
static func dropped_slots(arrays: Array) -> Array:
	var out: Array = []
	for s in arrays.size():
		if arrays[s] != null and s not in CraftJobT.PF_SLOTS and s != Mesh.ARRAY_TANGENT:
			out.append(s)
	return out


## Writes `pf` (with `surfs`) through the real prefab-cache writer and reads it back.
static func _through_cache(key: String, pf: Dictionary, surfs: Array) -> Dictionary:
	CraftJobT._pf_write(PLANT_PATH, key, pf, surfs)
	var back := CraftJobT.pf_read(PLANT_PATH)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PLANT_PATH))
	return back


static func _old_mesh_verts(pf: Dictionary) -> int:
	var n := 0
	var msh: ArrayMesh = pf.get("mesh")
	if msh != null:
		for si in msh.get_surface_count():
			n += msh.surface_get_array_len(si)
	return n


static func _copy_surfaces(surfs: Array) -> Array:
	var out: Array = []
	for sf: Array in surfs:
		out.append([(sf[0] as Array).duplicate(true), sf[1]])
	return out


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	print("=== CRAFT CACHE ROUND TRIP ===")
	var land := LandscapeT.new()
	land.prepare(1, &"temperate_meadow", false)
	var picks := {"cottage": null, "m4": null, "prop": null}
	for st: Dictionary in land.site_plan.sites:
		var kind := String(st["kind"])
		var typ := String(st["type"])
		if kind == "prop" and picks["prop"] == null and CraftJobT.style_tag(st) == "":
			picks["prop"] = st
		elif kind == "structure" and CraftJobT.style_tag(st) == "" and not (StringName(typ) in M5StructureBuilder.ALL_TYPES) \
				and typ not in CraftJobT.Craft.PEN_STRUCTURES:
			if typ == "cottage" and picks["cottage"] == null:
				picks["cottage"] = st
			elif typ != "cottage" and picks["m4"] == null:
				picks["m4"] = st
	var sites: Array = []
	for k: String in picks:
		if picks[k] != null:
			sites.append(picks[k])
	_ok("site_plan_has_a_cottage_an_m4_building_and_a_prop", sites.size() == 3, str(sites.map(
		func(s: Dictionary) -> String: return CraftJobT.key_of(s))))
	if sites.size() != 3:
		_finish()
		return

	# Fresh: no volume or finished-prefab file for these keys, no shipped copy.
	var probe := CraftJobT.new()
	probe._src_hash = CraftJobT._sources_hash()
	_ok("cache_enabled", probe._src_hash != "", "sources hash (REALM_NO_FIELD_CACHE unset, scripts readable)")
	if probe._src_hash == "":
		_finish()
		return
	for st: Dictionary in sites:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(probe._pf_path(CraftJobT.key_of(st))))
		if String(st["kind"]) == "structure":
			DirAccess.remove_absolute(ProjectSettings.globalize_path(probe._cache_path(String(st["type"]),
				int(st["seed"]), CraftJobT.style_tag(st))))
	var had_shipped := OS.get_environment("REALM_NO_SHIPPED_CACHE")
	OS.set_environment("REALM_NO_SHIPPED_CACHE", "1")
	var t0 := Time.get_ticks_msec()
	var fresh := _job(sites)
	_ok("fresh_grows_everything", fresh.cache_hits == 0 and fresh.pf_hits == 0,
		"%d prefabs in %d ms, %d volume hits, %d prefab hits" % [fresh.keys.size(), Time.get_ticks_msec() - t0,
		fresh.cache_hits, fresh.pf_hits])

	# Through the volume cache (craft_<key>.bin, written by the fresh job).
	var vol := _job(sites)
	_ok("volume_cache_serves_both_buildings", vol.cache_hits == 2 and vol.pf_hits == 0,
		"%d volume hits, %d prefab hits" % [vol.cache_hits, vol.pf_hits])
	var d1 := _diff_keys(fresh, vol)
	_ok("volume_cache_prefabs_equal_fresh", d1.is_empty(), "differing: %s" % str(d1))

	# Through the finished-prefab cache, written as VoxelOverworld._build_dressing writes it.
	var items: Array = []
	for i in fresh.keys.size():
		items.append([i, CraftJobT.prefab_surfaces(fresh.built[i])])
	fresh.write_pf_caches(items)
	fresh.wait_pf_writes()
	var pfj := _job(sites)
	if had_shipped == "":
		OS.set_environment("REALM_NO_SHIPPED_CACHE", "")
	_ok("prefab_cache_serves_all_three", pfj.pf_hits == 3, "%d prefab hits" % pfj.pf_hits)
	var d2 := _diff_keys(fresh, pfj)
	_ok("prefab_cache_prefabs_equal_fresh", d2.is_empty(), "differing: %s" % str(d2))
	var d3 := _diff_keys(fresh, pfj, false) + _diff_keys(fresh, vol, false)
	_ok("shallow_digest_agrees_across_cache_paths", d3.is_empty(), "differing: %s" % str(d3))
	# The valley load stress's old signature counted vertices from pf["mesh"] only: a prefab-cache hit has none, so
	# the same prefabs signed differently once a round switched cache paths (the full profile's hammer failure).
	var old_fresh := 0
	var old_pf := 0
	for i in fresh.keys.size():
		old_fresh += _old_mesh_verts(fresh.built[i])
		old_pf += _old_mesh_verts(pfj.built[pfj.keys.find(fresh.keys[i])])
	_ok("old_signature_mistook_a_cache_hit_for_a_change", old_fresh > 0 and old_pf == 0,
		"mesh vertices fresh=%d prefab-cache=%d" % [old_fresh, old_pf])
	# Field by field, so a digest bug cannot hide a difference.
	var field_bad: Array = []
	for i in fresh.keys.size():
		var a: Dictionary = fresh.built[i]
		var b: Dictionary = pfj.built[pfj.keys.find(fresh.keys[i])]
		if (a.get("col") as PackedVector3Array) != (b.get("col") as PackedVector3Array):
			field_bad.append("%s col" % fresh.keys[i])
		if a.get("size") != b.get("size"):
			field_bad.append("%s size" % fresh.keys[i])
		var sa := CraftJobT.prefab_surfaces(a)
		var sb := CraftJobT.prefab_surfaces(b)
		if sa.size() != sb.size():
			field_bad.append("%s surface count" % fresh.keys[i])
			continue
		for s in sa.size():
			for slot: int in CraftJobT.PF_SLOTS:
				if (sa[s][0] as Array)[slot] != (sb[s][0] as Array)[slot]:
					field_bad.append("%s surface %d slot %d" % [fresh.keys[i], s, slot])
	_ok("prefab_cache_fields_equal_fresh", field_bad.is_empty(), "differing: %s" % str(field_bad))

	# What the finished-prefab cache drops must stay unread.
	var src := FileAccess.get_file_as_string(VOXEL_SHADER)
	_ok("voxel_shader_reads_no_tangents", src.length() > 0 and not shader_needs_tangents(src), VOXEL_SHADER)
	var extra: Array = []
	for i in fresh.keys.size():
		for sf: Array in CraftJobT.prefab_surfaces(fresh.built[i]):
			for s: int in dropped_slots(sf[0]):
				if s not in extra:
					extra.append(s)
	_ok("fresh_mesh_has_no_slot_the_cache_drops", extra.is_empty(), "slots %s" % str(extra))

	# Planted faults, each through the real writer and reader.
	var ki := 0
	for i in fresh.keys.size():
		if String(fresh.keys[i]).begins_with("structure|"):
			ki = i
			break
	var key := String(fresh.keys[ki])
	var base_pf: Dictionary = fresh.built[ki]
	var base_surfs := CraftJobT.prefab_surfaces(base_pf)
	var want := CraftJobT.prefab_digest(base_pf)
	var same_back := _through_cache(key, base_pf, base_surfs)
	_ok("plant_control_unchanged_reads_back_equal", not same_back.is_empty()
		and CraftJobT.prefab_digest(same_back) == want)

	var moved := base_pf.duplicate()
	var col: PackedVector3Array = (base_pf["col"] as PackedVector3Array).duplicate()
	col[0] = col[0] + Vector3(0.0, 0.1, 0.0)
	moved["col"] = col
	_ok("plant_moved_collision_vertex_caught", CraftJobT.prefab_digest(_through_cache(key, moved, base_surfs)) != want)

	var recol := _copy_surfaces(base_surfs)
	var cols: PackedColorArray = (recol[0][0] as Array)[Mesh.ARRAY_COLOR]
	cols[0] = Color(cols[0].r, cols[0].g, cols[0].b * 0.5, cols[0].a)
	(recol[0][0] as Array)[Mesh.ARRAY_COLOR] = cols
	_ok("plant_recoloured_surface_caught", CraftJobT.prefab_digest(_through_cache(key, base_pf, recol)) != want)

	var lost := base_pf.duplicate(true)
	lost["lights"] = []
	lost["size"] = (base_pf["size"] as Vector3) + Vector3(1, 0, 0)
	_ok("plant_lost_light_and_size_caught", CraftJobT.prefab_digest(_through_cache(key, lost, base_surfs)) != want)

	var fewer := base_surfs.slice(0, base_surfs.size() - 1)
	var fewer_back := _through_cache(key, base_pf, fewer)
	_ok("plant_dropped_surface_caught", CraftJobT.prefab_digest(fewer_back) != want
		and CraftJobT.prefab_digest(fewer_back, false) != CraftJobT.prefab_digest(base_pf, false))

	_ok("plant_tangent_shader_flagged", shader_needs_tangents("void fragment() { NORMAL_MAP = vec3(0.5); }")
		and shader_needs_tangents("void vertex() { vec3 t = TANGENT; }"))
	var custom: Array = (base_surfs[0][0] as Array).duplicate()
	custom[Mesh.ARRAY_CUSTOM0] = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	_ok("plant_custom_slot_flagged", dropped_slots(custom) == [Mesh.ARRAY_CUSTOM0])
	_finish()


func _finish() -> void:
	print("CRAFT_CACHE_ROUNDTRIP %s passed=%d failed=%d" % ["ALL_PASS" if _failed == 0 else "FAIL", _passed, _failed])
	quit(0 if _failed == 0 else 1)
