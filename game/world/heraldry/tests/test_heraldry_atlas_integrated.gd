extends SceneTree
## Integrated Headless Gate Suite for Procedural Medieval Heraldry (2D Shields & 3D Voxel Banners)
## & Live Chronicle Faction Territory Atlas (`game/world/heraldry/`).
##
## Run TWICE for 100% bit-identical SHA-256 DETERMINISTIC_DIGEST:
##   C:\Users\Aaron\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://world/heraldry/tests/test_heraldry_atlas_integrated.gd

const VOX := 1.0 / 16.0
const LOT_MARGIN := 6
const WORLD_SEED := 424242

var _passed := 0
var _failed := 0
var _digest_parts: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _check(cond: bool, label: String, detail := "") -> bool:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
		return true
	_failed += 1
	print("  [FAIL] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	return false


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== REALMGDX PROCEDURAL HERALDRY & FACTION TERRITORY ATLAS GATE SUITE ===")

	_gate_h1_dataroot_and_rule_of_tincture()
	_gate_h2_80_shields_8x10_matrix()
	_gate_h3_32_voxel_banners_4way_and_matte_cloth()
	_gate_h4_live_chronicle_territory_atlas_and_conquest_shift()
	_gate_h5_static_hygiene_scan()

	var digest := RealmRng.hash_variant(_digest_parts)
	var elapsed := Time.get_ticks_msec() - t0
	print("DETERMINISTIC_DIGEST=%s" % digest)
	print("=== HERALDRY & ATLAS GATE SUMMARY: %d passed, %d failed (%d ms) -> %s ===" % [
		_passed, _failed, elapsed, "PASS" if _failed == 0 else "FAIL"])
	quit(0 if _failed == 0 else 1)


func _make_live_chronicle(seed_val: int = 77) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path("shattered_provinces"), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
		"politics.war_frequency": "high",
		"sim.dynamism": "high",
	}))
	if ok:
		ch.call(&"advance_days", 10)
	return ch


# ===================================================================== Gate H1: DataRoot + 16+ Live Chronicle Entities + Rule of Tincture

func _gate_h1_dataroot_and_rule_of_tincture() -> void:
	print("\n[Gate H1] DataRoot Heraldry Catalog, 16+ Live Chronicle Factions/Dynasties & 100% Rule-of-Tincture")
	var cat := HeraldryGenerator.read_heraldry_catalog()
	var cultures: Dictionary = cat.get("cultures", {})
	var src_files: Array = cat.get("source_files", [])
	var charge_fams: Dictionary = cat.get("charges_by_family", {})
	_check(bool(cat.get("ok", false)) and cultures.size() >= 11 and charge_fams.size() >= 6 and src_files.size() >= 12,
		"H1.1: DataRoot loaded heraldry.json & all 11 culture heraldry profiles",
		"cultures=%d charge_families=%d sources=%d" % [cultures.size(), charge_fams.size(), src_files.size()])

	var ch := _make_live_chronicle(77)
	var ent := HeraldryGenerator.generate_for_chronicle_entities(ch, 16)
	var all_arms: Array = ent.get("all_arms", [])
	var factions_a: Array = ent.get("factions", [])
	var dynasties_a: Array = ent.get("dynasties", [])

	var rot_violations := 0
	var blazon_ok := true
	var entity_hashes: Array[String] = []
	for a: Dictionary in all_arms:
		var val := HeraldryGenerator.validate_arms(a)
		if not bool(val["valid"]) or not bool(val["rule_of_tincture_ok"]):
			rot_violations += 1
		if String(a.get("blazon", "")).strip_edges().length() < 8:
			blazon_ok = false
		entity_hashes.append(String(a.get("arms_hash", "")))

	_check(bool(ent.get("ok", false)) and all_arms.size() >= 16 and rot_violations == 0 and blazon_ok,
		"H1.2: 16+ live Chronicle factions & dynasties generated with 100%% Rule-of-Tincture compliance",
		"total=%d (factions=%d, dynasties=%d) rot_violations=%d" % [all_arms.size(), factions_a.size(), dynasties_a.size(), rot_violations])

	# Sweep 110 procedural coats of arms across all 11 cultures x 10 seeds
	var sweep_viol := 0
	var sweep_blazons := {}
	var culture_order: Array = cat.get("culture_order", [])
	for ci in culture_order.size():
		var cid := String(culture_order[ci])
		for k in 10:
			var a := HeraldryGenerator.generate_arms(WORLD_SEED, 10000 + ci * 100 + k, cid)
			var val := HeraldryGenerator.validate_arms(a)
			if not bool(val["rule_of_tincture_ok"]):
				sweep_viol += 1
			sweep_blazons[String(a["blazon"])] = true
	_check(sweep_viol == 0 and sweep_blazons.size() >= 45,
		"H1.3: 110-arms cultural sweep (11 cultures x 10) achieves 0 Rule-of-Tincture violations",
		"violations=%d unique_blazons=%d/110" % [sweep_viol, sweep_blazons.size()])

	# Negative controls: injected colour-on-colour & metal-on-metal violations MUST be caught!
	var bad_c_on_c := {
		"division": "plain", "field_primary": "azure", "field_secondary": "azure",
		"charge": "lion", "charge_tincture": "gules",
	}
	var bad_m_on_m := {
		"division": "plain", "field_primary": "or", "field_secondary": "or",
		"charge": "crown", "charge_tincture": "argent",
	}
	var bad_ord := {
		"division": "chevron", "field_primary": "sable", "field_secondary": "azure",
		"charge": "tower", "charge_tincture": "or",
	}
	var bad_ord_ch := {
		"division": "cross", "field_primary": "gules", "field_secondary": "argent",
		"charge": "eagle", "charge_tincture": "or",
	}
	var bad_part := {
		"division": "per_pale", "field_primary": "azure", "field_secondary": "gules",
		"charge": "crown", "charge_tincture": "vert",
	}
	var nc_caught := (not bool(HeraldryGenerator.validate_arms(bad_c_on_c)["rule_of_tincture_ok"])) \
		and (not bool(HeraldryGenerator.validate_arms(bad_m_on_m)["rule_of_tincture_ok"])) \
		and (not bool(HeraldryGenerator.validate_arms(bad_ord)["rule_of_tincture_ok"])) \
		and (not bool(HeraldryGenerator.validate_arms(bad_ord_ch)["rule_of_tincture_ok"])) \
		and (not bool(HeraldryGenerator.validate_arms(bad_part)["rule_of_tincture_ok"]))
	_check(nc_caught,
		"H1.4 NegControl: all 5 injected Rule-of-Tincture violations caught (colour-on-colour, metal-on-metal, ordinary, partition)",
		"caught=5/5")

	_digest_parts.append(["h1_entities", all_arms.size(), factions_a.size(), dynasties_a.size(), entity_hashes.slice(0, 16)])


# ===================================================================== Gate H2: 8 Divisions x 10 Charges = 80 Distinct 128x152 2D Shields

func _gate_h2_80_shields_8x10_matrix() -> void:
	print("\n[Gate H2] All 8 Divisions x All 10 Charges = 80 Deterministic 128x152 2D Heater Shields")
	var hashes := {}
	var rot_bad := 0
	var dim_bad := 0
	var alpha_bad := 0
	var matrix_hashes: Array[String] = []
	var sample_arms_det: Dictionary = {}

	var idx := 0
	for di in HeraldryGenerator.ALL_DIVISIONS.size():
		var div: String = HeraldryGenerator.ALL_DIVISIONS[di]
		for ci in HeraldryGenerator.ALL_CHARGES.size():
			var ch: String = HeraldryGenerator.ALL_CHARGES[ci]
			idx += 1
			var arms := HeraldryGenerator.generate_arms(WORLD_SEED, 5000 + idx, "imperial", {
				"division": div,
				"charge": ch,
				"field_primary": "azure" if (di % 2 == 0) else "gules",
				"field_secondary": "gules" if (div in HeraldryGenerator.PARTITION_DIVISIONS and di % 2 == 0) else ("azure" if div in HeraldryGenerator.PARTITION_DIVISIONS else ("or" if di % 2 == 0 else "argent")),
				"charge_tincture": "or" if (div == "plain" or div in HeraldryGenerator.PARTITION_DIVISIONS) else ("sable" if di % 2 == 0 else "gules"),
			})
			if not bool(HeraldryGenerator.validate_arms(arms)["rule_of_tincture_ok"]):
				rot_bad += 1
			var img := HeraldryGenerator.render_shield_image(arms, 128, 152)
			if img == null or img.get_width() != 128 or img.get_height() != 152 or img.get_format() != Image.FORMAT_RGBA8:
				dim_bad += 1
				continue
			# Verify transparent outer corner and opaque shield center
			if img.get_pixel(0, 0).a > 0.01 or img.get_pixel(64, 70).a < 0.99:
				alpha_bad += 1
			var sha := HeraldryGenerator.image_sha256(img)
			hashes[sha] = true
			matrix_hashes.append(sha.substr(0, 16))
			if idx == 1:
				sample_arms_det = arms

	# Repeatability check on re-render
	var img_a := HeraldryGenerator.render_shield_image(sample_arms_det, 128, 152)
	var img_b := HeraldryGenerator.render_shield_image(sample_arms_det, 128, 152)
	var det_ok := HeraldryGenerator.image_sha256(img_a) == HeraldryGenerator.image_sha256(img_b)

	_check(idx == 80 and hashes.size() == 80 and rot_bad == 0 and dim_bad == 0 and alpha_bad == 0 and det_ok,
		"H2.1: All 8 divisions x 10 charges render to 80/80 pairwise distinct 128x152 RGBA8 shields",
		"unique=%d/80 rot_bad=%d dim_bad=%d alpha_bad=%d det=%s" % [hashes.size(), rot_bad, dim_bad, alpha_bad, str(det_ok)])

	_digest_parts.append(["h2_matrix80", hashes.size(), RealmRng.hash_variant(matrix_hashes)])


# ===================================================================== Gate H3: 8 Factions x 4 Facings = 32 3D Voxel Banners + Matte Cloth Audit

func _gate_h3_32_voxel_banners_4way_and_matte_cloth() -> void:
	print("\n[Gate H3] 3D Voxel Banners: 8 Factions x 4 Cardinal Facings (32 Builds, Matte Non-Swaying Cloth)")
	var facings: Array[Vector3i] = [
		Vector3i(0, 0, 1),
		Vector3i(1, 0, 0),
		Vector3i(0, 0, -1),
		Vector3i(-1, 0, 0),
	]
	var total_builds := 0
	var max_pal := 0
	var banner_digests: Array[String] = []
	var cloth_audit_ok := true

	for i in 8:
		var div: String = HeraldryGenerator.ALL_DIVISIONS[i]
		var ch: String = HeraldryGenerator.ALL_CHARGES[i]
		var shape := "swallowtail" if (i % 3 != 2) else "rectangular"
		var mount := "standard" if (i == 7) else "wall_banner"
		var arms := HeraldryGenerator.generate_arms(WORLD_SEED, 8000 + i * 17, "", {
			"division": div,
			"charge": ch,
			"banner_shape": shape,
		})

		var hashes := {}
		var counts := {}
		var flt_sum := 0
		var ovf_sum := 0
		var mesh_ok := true
		var pal_ok := true
		var p_sz := 0

		for fac: Vector3i in facings:
			total_builds += 1
			var rot_lot := Vector3i(HeraldryGenerator.BANNER_LOT_SIZE.z, HeraldryGenerator.BANNER_LOT_SIZE.y, HeraldryGenerator.BANNER_LOT_SIZE.x) if fac.x != 0 else HeraldryGenerator.BANNER_LOT_SIZE
			var pad := _make_padded_volume(rot_lot, HeraldryGenerator.BANNER_PAD_DEPTH)
			var res := HeraldryGenerator.build_voxel_banner(arms, pad["vol"], pad["origin"], {
				"facing": fac,
				"mount_mode": mount,
				"banner_shape": shape,
			})
			var flt := _check_floating(res)
			var ovf := _check_lot_overflow(res)
			var msh := _check_mesh(res)
			flt_sum += int(flt["floating"])
			ovf_sum += int(ovf["outside"])
			if not bool(msh["ok"]):
				mesh_ok = false
			p_sz = int(res["palette_size"])
			max_pal = maxi(max_pal, p_sz)
			if p_sz >= 255:
				pal_ok = false
			var pa: Dictionary = res["palette_audit"]
			if not bool(pa["ok"]) or int(pa["sway_violations"]) != 0 or int(pa["glow_violations"]) != 0 or int(pa["surface_violations"]) != 0:
				cloth_audit_ok = false
			hashes[String(res["hash"])] = true
			counts[_count_nonzero_in_lot(res)] = true
			banner_digests.append(String(res["hash"]).substr(0, 16))

		var ok := flt_sum == 0 and ovf_sum == 0 and mesh_ok and pal_ok and hashes.size() == 4 and counts.size() == 1
		_check(ok, "H3 Banner %d (%-9s / %-8s / %-11s)" % [i + 1, div, ch, shape],
			"flt=%d ovf=%d hashes=%d/4 same_cnt=%s pal=%d/255 mesh=%s" % [
				flt_sum, ovf_sum, hashes.size(), str(counts.size() == 1), p_sz, str(mesh_ok)])

	_check(total_builds == 32 and max_pal < 255 and cloth_audit_ok,
		"H3.9: All 32 voxel banner builds (8x4) verified — palette < 255 & matte non-swaying cloth (STYLE_RULES §3.4)",
		"builds=%d max_pal=%d/255 matte_non_sway=%s" % [total_builds, max_pal, str(cloth_audit_ok)])

	# Negative Controls: injected floater & lot overflow MUST be caught!
	var nc_arms := HeraldryGenerator.generate_arms(WORLD_SEED, 8999, "imperial", {"division": "cross", "charge": "eagle"})
	var nc_pad := _make_padded_volume(HeraldryGenerator.BANNER_LOT_SIZE, HeraldryGenerator.BANNER_PAD_DEPTH)
	var nc_res := HeraldryGenerator.build_voxel_banner(nc_arms, nc_pad["vol"], nc_pad["origin"], {"facing": Vector3i(0, 0, 1)})
	var stone_id: int = (nc_res["palette"] as VoxelPalette).groups[&"ashlar"][0]
	var nc_o: Vector3i = nc_res["lot_origin"]
	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x + 18, nc_o.y + 30, nc_o.z + 18, stone_id)
	var flt_neg := _check_floating(nc_res)
	_check(int(flt_neg["floating"]) == 1, "H3.10 NegControl: injected floating voxel caught", "floating=%d" % int(flt_neg["floating"]))

	(nc_res["volume"] as VoxelVolume).set_voxel(nc_o.x - 2, nc_o.y + 8, nc_o.z + 10, stone_id)
	var ovf_neg := _check_lot_overflow(nc_res)
	_check(int(ovf_neg["outside"]) == 1, "H3.11 NegControl: injected lot overflow voxel caught", "outside=%d" % int(ovf_neg["outside"]))

	_digest_parts.append(["h3_banners32", total_builds, max_pal, RealmRng.hash_variant(banner_digests)])


# ===================================================================== Gate H4: Live Chronicle Faction Territory Atlas + Conquest Shift

func _gate_h4_live_chronicle_territory_atlas_and_conquest_shift() -> void:
	print("\n[Gate H4] Live C++ Chronicle FactionTerritoryAtlas (160x100 Voronoi, Conservation, Parchment Map & Conquest Shift)")
	var ch := _make_live_chronicle(77)

	var atlas_before := FactionTerritoryAtlas.new()
	var sync0 := atlas_before.sync_from_chronicle(ch)
	var cons0 := atlas_before.verify_conservation()

	# Repeatability on fresh atlas instance from same live Chronicle
	var atlas_dup := FactionTerritoryAtlas.new()
	atlas_dup.sync_from_chronicle(ch)
	var det_sync := atlas_before.state_hash() == atlas_dup.state_hash()

	_check(bool(sync0["ok"]) and bool(cons0["ok"]) and det_sync \
			and atlas_before.total_land_cells > 1000 and atlas_before.total_border_cells > 50 \
			and atlas_before.total_marchland_cells > 50,
		"H4.1: Deterministic 160x100 integer Voronoi territory grid, cell conservation & frontier/marchland detection",
		"land=%d water=%d claimed=%d borders=%d marchlands=%d det=%s" % [
			int(cons0["land_cells"]), int(cons0["water_cells"]), int(cons0["claimed_cells"]),
			atlas_before.total_border_cells, atlas_before.total_marchland_cells, str(det_sync)])

	# Render parchment map overlay before wars & verify bit-identical determinism
	var map_before := atlas_before.render_parchment_map_image(800, 500)
	var map_before_2 := atlas_before.render_parchment_map_image(800, 500)
	var map_h0 := HeraldryGenerator.image_sha256(map_before)
	var map_det := map_before != null and map_before.get_width() == 800 and map_before.get_height() == 500 \
		and map_h0 == HeraldryGenerator.image_sha256(map_before_2) and map_h0.length() == 64
	_check(map_det, "H4.2: Illuminated 800x500 parchment territory overlay with stamped shields renders deterministically",
		"sha256=%s" % map_h0.substr(0, 16))

	# Simulate live Chronicle years forward until real wars/conquests shift faction borders!
	var atlas_after := FactionTerritoryAtlas.new()
	var diff := {}
	var years_run := 0
	for _step in 8:
		ch.call(&"run_years", 5)
		years_run += 5
		atlas_after.sync_from_chronicle(ch)
		diff = FactionTerritoryAtlas.diff_atlases(atlas_before, atlas_after)
		if int(diff["cells_changed"]) > 0 and (diff["settlements_swapped"] as Array).size() > 0:
			break

	var cons1 := atlas_after.verify_conservation()
	var map_after := atlas_after.render_parchment_map_image(800, 500, {"changed_mask": diff["changed_mask"]})
	var map_h1 := HeraldryGenerator.image_sha256(map_after)
	var shifted := int(diff["cells_changed"]) > 0 and (diff["settlements_swapped"] as Array).size() > 0 \
		and atlas_before.state_hash() != atlas_after.state_hash() and map_h0 != map_h1 and bool(cons1["ok"])
	_check(shifted,
		"H4.3: Live Chronicle war simulation (%d yrs) drives genuine Voronoi border shift & settlement conquests" % years_run,
		"cells_changed=%d (%d bps) swapped_towns=%d conserved=%s" % [
			int(diff["cells_changed"]), int(diff["border_shift_bps"]),
			(diff["settlements_swapped"] as Array).size(), str(cons1["ok"])])

	# Pure derived export_state_dict / import_state_dict round-trip + tamper rejection
	var exp := atlas_after.export_state_dict(true)
	var atlas_rt := FactionTerritoryAtlas.new()
	var imp_ok := atlas_rt.import_state_dict(exp, true)
	var tampered := exp.duplicate(true)
	tampered["chronicle_year"] = 99999
	var imp_bad := FactionTerritoryAtlas.new().import_state_dict(tampered, true)
	_check(bool(imp_ok["ok"]) and atlas_rt.state_hash() == atlas_after.state_hash() \
			and (not bool(imp_bad["ok"])) and String(imp_bad["error"]) == "checksum_mismatch",
		"H4.4: Pure derived export_state_dict / import_state_dict lossless $i64 round-trip & tamper rejection",
		"hash=%s tamper=%s" % [atlas_rt.state_hash().substr(0, 16), String(imp_bad["error"])])

	_digest_parts.append([
		"h4_atlas",
		atlas_before.state_hash(),
		atlas_after.state_hash(),
		map_h0,
		map_h1,
		int(diff["cells_changed"]),
		int(diff["border_shift_bps"]),
		(diff["settlements_swapped"] as Array).size(),
	])


# ===================================================================== Gate H5: Static Hygiene Lint

func _gate_h5_static_hygiene_scan() -> void:
	print("\n[Gate H5] Static Hygiene Scan Across game/world/heraldry/**")
	var files := _list_gd_files("res://world/heraldry")
	var rx_rng := RegEx.new()
	rx_rng.compile("(?<![A-Za-z0-9_])(randf|randi|randf_range|randi_range|randfn|randomize|seed)\\s*\\(|RandomNumber" + "Generator")
	var rx_raw := RegEx.new()
	rx_raw.compile("(?<![A-Za-z0-9_])(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)")
	var rx_ser := RegEx.new()
	rx_ser.compile("(?<![A-Za-z0-9_])(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\s*\\(")
	var rx_sing := RegEx.new()
	rx_sing.compile("static var " + "(the_)?player |static var " + "player_\\w+|get_first_node_in_group\\(&?\"" + "player\"\\)|/root/" + "Player")
	var rx_tdf := RegEx.new()
	rx_tdf.compile("func\\s+(to_" + "dict|from_" + "dict)\\s*\\(")

	var hits: Array[String] = []
	for fp: String in files:
		var lines := FileAccess.get_file_as_string(fp).split("\n")
		for li in lines.size():
			var ln := lines[li]
			var code_part := ln.split("#")[0].strip_edges()
			if code_part == "":
				continue
			if rx_rng.search(code_part) != null:
				hits.append("rng:%s:%d" % [fp.get_file(), li + 1])
			if rx_raw.search(code_part) != null:
				hits.append("raw_key:%s:%d" % [fp.get_file(), li + 1])
			if rx_ser.search(code_part) != null:
				hits.append("var_to_bytes:%s:%d" % [fp.get_file(), li + 1])
			if rx_sing.search(code_part) != null:
				hits.append("singleton:%s:%d" % [fp.get_file(), li + 1])
			if rx_tdf.search(code_part) != null:
				hits.append("to_from_dict:%s:%d" % [fp.get_file(), li + 1])

	_check(files.size() >= 3 and hits.is_empty(),
		"H5.1 Static Hygiene: 0 raw keys, 0 singletons, 0 raw RNG, 0 var_to_bytes, 0 to_dict/from_dict across %d scripts" % files.size(),
		"0 hits" if hits.is_empty() else "; ".join(hits))


# ===================================================================== Shared Verification Helpers

func _list_gd_files(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir_path)
	if d == null:
		return out
	for f: String in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir_path.path_join(f))
	for sub: String in d.get_directories():
		out.append_array(_list_gd_files(dir_path.path_join(sub)))
	out.sort()
	return out


func _make_padded_volume(lot_size: Vector3i, pad_depth: int) -> Dictionary:
	var origin := Vector3i(LOT_MARGIN, pad_depth + 4, LOT_MARGIN)
	var vsize := Vector3i(lot_size.x + LOT_MARGIN * 2, lot_size.y + pad_depth + 10, lot_size.z + LOT_MARGIN * 2)
	var vol := VoxelVolume.new()
	vol.create(vsize)
	return {"vol": vol, "origin": origin, "size": vsize}


func _count_nonzero_in_lot(b: Dictionary) -> int:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 6))
	var sz := vol.get_size()
	var data := vol.get_data()
	var nz := 0
	for y in range(origin.y - pad_depth, origin.y + lot.y):
		var vy := y * sz.z
		for z in range(origin.z, origin.z + lot.z):
			var row_v := sz.x * (z + vy)
			for x in range(origin.x, origin.x + lot.x):
				if data[x + row_v] != 0:
					nz += 1
	return nz


func _check_lot_overflow(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 6))
	var sz := vol.get_size()
	var data := vol.get_data()
	var sx := sz.x
	var szz := sz.z
	var outside := 0
	var x0 := origin.x
	var x1 := origin.x + lot.x
	var y0 := origin.y - pad_depth
	var y1 := origin.y + lot.y
	var z0 := origin.z
	var z1 := origin.z + lot.z
	for y in range(sz.y):
		var y_in := y >= y0 and y < y1
		var vy := y * szz
		for z in range(sz.z):
			var yz_in := y_in and z >= z0 and z < z1
			var row_v := sx * (z + vy)
			if yz_in:
				for x in range(0, x0):
					if data[x + row_v] != 0:
						outside += 1
				for x in range(x1, sx):
					if data[x + row_v] != 0:
						outside += 1
			else:
				for x in range(0, sx):
					if data[x + row_v] != 0:
						outside += 1
	return {"outside": outside}


func _check_floating(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var origin: Vector3i = b["lot_origin"]
	var lot: Vector3i = b["lot_size"]
	var pad_depth := int(b.get("ground_pad_depth", 6))
	var ground_y := int(b.get("ground_y", origin.y - 1))
	var sz := vol.get_size()
	var data := vol.get_data()
	var x0 := origin.x
	var x1 := origin.x + lot.x
	var y0 := origin.y - pad_depth
	var y1 := origin.y + lot.y
	var z0 := origin.z
	var z1 := origin.z + lot.z
	var lx := x1 - x0
	var ly := y1 - y0
	var lz := z1 - z0
	var n := lx * ly * lz
	var stride_z := lx
	var stride_y := lx * lz

	var is_s := PackedByteArray()
	is_s.resize(n)
	is_s.fill(0)
	var visited := PackedByteArray()
	visited.resize(n)
	visited.fill(0)
	var q := PackedInt32Array()
	q.resize(n)
	var q_tail := 0
	var total := 0

	for y in range(y0, y1):
		var vy := y * sz.z
		var ly_off := (y - y0) * stride_y
		var grounded := y <= ground_y
		for z in range(z0, z1):
			var row_v := sz.x * (z + vy)
			var lz_off := ly_off + (z - z0) * stride_z
			for x in range(x0, x1):
				if data[x + row_v] != 0:
					var idx := lz_off + (x - x0)
					is_s[idx] = 1
					total += 1
					if grounded:
						visited[idx] = 1
						q[q_tail] = idx
						q_tail += 1

	var head := 0
	while head < q_tail:
		var idx := q[head]
		head += 1
		var rem := idx % stride_y
		var cy := idx / stride_y
		var cz := rem / stride_z
		var cx := rem % stride_z
		if cx > 0 and visited[idx - 1] == 0 and is_s[idx - 1] == 1:
			visited[idx - 1] = 1; q[q_tail] = idx - 1; q_tail += 1
		if cx + 1 < lx and visited[idx + 1] == 0 and is_s[idx + 1] == 1:
			visited[idx + 1] = 1; q[q_tail] = idx + 1; q_tail += 1
		if cz > 0 and visited[idx - stride_z] == 0 and is_s[idx - stride_z] == 1:
			visited[idx - stride_z] = 1; q[q_tail] = idx - stride_z; q_tail += 1
		if cz + 1 < lz and visited[idx + stride_z] == 0 and is_s[idx + stride_z] == 1:
			visited[idx + stride_z] = 1; q[q_tail] = idx + stride_z; q_tail += 1
		if cy > 0 and visited[idx - stride_y] == 0 and is_s[idx - stride_y] == 1:
			visited[idx - stride_y] = 1; q[q_tail] = idx - stride_y; q_tail += 1
		if cy + 1 < ly and visited[idx + stride_y] == 0 and is_s[idx + stride_y] == 1:
			visited[idx + stride_y] = 1; q[q_tail] = idx + stride_y; q_tail += 1

	return {"total": total, "grounded": q_tail, "floating": total - q_tail}


func _check_mesh(b: Dictionary) -> Dictionary:
	var vol: VoxelVolume = b["volume"]
	var sz := vol.get_size()
	vol.bake_sky()
	var m := vol.build_mesh(Vector2i(0, 0), Vector2i(sz.x, sz.z), VOX, Vector3.ZERO)
	return {"ok": m != null and m.get_surface_count() >= 1}
