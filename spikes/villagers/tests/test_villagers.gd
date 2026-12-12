extends SceneTree
## Automated verification gates + negative controls for M3 Track VILLAGERS.
## Run (on a fresh checkout without .godot/, run `--headless --path spikes/villagers --import` once first):
##   Godot_v4.8-beta5_win64_console.exe --headless --path spikes/villagers --script res://tests/test_villagers.gd

const S := 1.0 / 16.0
const BIO_AND_MARK_GROUPS: Array[StringName] = [&"skin", &"skin_fair", &"skin_olive", &"skin_brown", &"skin_deep",
	&"hair", &"blond", &"ginger", &"grey", &"beard", &"black",
	&"eye", &"eye_brown", &"eye_dark", &"eye_green", &"eye_hazel", &"eye_grey",
	&"cheek", &"tar", &"tattoo", &"dark"]
const GARMENT_SLOTS: Array[StringName] = [&"tunic", &"trous", &"boot", &"belt", &"over", &"apron", &"hat", &"skirt", &"trim", &"sash", &"veil", &"accent"]

class ErrLogger extends Logger:
	var count := 0
	var first := ""
	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _bt: Array[ScriptBacktrace]) -> void:
		count += 1
		if first == "":
			first = "%s (%s:%d %s)" % [rationale if rationale != "" else code, file.get_file(), line, function]
	func _log_message(_message: String, _error: bool) -> void:
		pass

var _logger := ErrLogger.new()
var _results: Array[Dictionary] = []
var _failures := 0


func _initialize() -> void:
	OS.add_logger(_logger)
	var t0 := Time.get_ticks_msec()
	_gate_determinism()
	_gate_geometry_and_style()
	_gate_distinctness()
	_gate_family_resemblance()
	_gate_human_scale()
	_gate_rig_walk_sit()
	_gate_multiplayer_lint()
	_gate_input_contract_safety()
	var dt := Time.get_ticks_msec() - t0

	print("\n================ VILLAGERS GATE SUMMARY (%d ms) ================" % dt)
	for r: Dictionary in _results:
		print("[%s] %-26s | %s | negctl: %s" % ["PASS" if r.ok else "FAIL", r.id, r.detail, r.neg])
	print("Engine/script errors logged: %d %s" % [_logger.count, _logger.first])
	if _logger.count > 0:
		_failures += 1
	print("OVERALL: %s (%d/%d gates passed)" % ["PASS" if _failures == 0 else "FAIL", _results.size() - _failures, _results.size()])
	OS.remove_logger(_logger)
	quit(0 if _failures == 0 else 1)


func _record(id: String, ok: bool, detail: String, neg_ok: bool, neg_detail: String) -> void:
	var both := ok and neg_ok
	if not both:
		_failures += 1
	_results.append({
		id = id,
		ok = both,
		detail = detail,
		neg = ("%s (%s)" % ["CAUGHT" if neg_ok else "MISSED", neg_detail]),
	})


# ------------------------------------------------------------------ G1: Determinism, JSON RT & 64-bit EntityIds

func _gate_determinism() -> void:
	var roster := VillagerRosters.roster_48()
	var same_hash := 0
	var same_json := 0
	var rt_hash_same := 0
	var rt_dist_zero := 0
	var neg_diff := 0
	for p: Dictionary in roster:
		var l1 := NpcAssembler.look_for(p)
		var l2 := NpcAssembler.look_for(p)
		var b1 := NpcAssembler.build_volume(l1)
		var b2 := NpcAssembler.build_volume(l2)
		if b1.hash == b2.hash:
			same_hash += 1
		var j1 := JSON.stringify(l1.to_dict())
		var j2 := JSON.stringify(l2.to_dict())
		if j1 == j2:
			same_json += 1

		# Real JSON encode/decode round-trip (ints -> floats, StringName -> String).
		var parsed: Dictionary = JSON.parse_string(j1)
		var l_rt := NpcLook.from_dict(parsed)
		var b_rt := NpcAssembler.build_volume(l_rt)
		if b_rt.hash == b1.hash:
			rt_hash_same += 1
		if NpcAssembler.look_distance(l1, l_rt) < 1e-6 and NpcAssembler.family_distance(l1, l_rt) < 1e-6:
			rt_dist_zero += 1

		# Negative control 1: bump person_seed by +1 -> must differ.
		var p_mod := p.duplicate(true)
		p_mod.person_seed = int(p.person_seed) + 1
		var b_mod := NpcAssembler.build_volume(NpcAssembler.look_for(p_mod))
		if b_mod.hash != b1.hash:
			neg_diff += 1

	# Held item must affect voxel_hash.
	var baker := NpcAssembler.look_for(roster[1])
	var h_with_bowl := int(NpcAssembler.build_volume(baker).hash)
	var baker_empty := NpcLook.from_dict(baker.to_dict())
	baker_empty.accessories[&"held"] = &""
	var h_no_bowl := int(NpcAssembler.build_volume(baker_empty).hash)
	var held_hashed := h_with_bowl != h_no_bowl

	# 64-bit SIM_CONTRACT EntityId collision check (bits 32..56 differ, low 32 bits identical).
	var id_a := (1 << 56) | (1 << 55) | 42
	var id_b := (1 << 56) | (1 << 55) | (1 << 32) | 42
	var id_c := (1 << 56) | (1 << 55) | (999 << 32) | 42
	var ha := int(NpcAssembler.build_volume(NpcAssembler.look_for({id = id_a, culture = "hearthfolk", age_band = "adult"})).hash)
	var hb := int(NpcAssembler.build_volume(NpcAssembler.look_for({id = id_b, culture = "hearthfolk", age_band = "adult"})).hash)
	var hc := int(NpcAssembler.build_volume(NpcAssembler.look_for({id = id_c, culture = "hearthfolk", age_band = "adult"})).hash)
	var u64_distinct := (ha != hb) and (hb != hc) and (ha != hc)
	# Negative control 2: masking to 32 bits collides!
	var ha32 := int(NpcAssembler.build_volume(NpcAssembler.look_for({id = id_a & 0xFFFFFFFF, culture = "hearthfolk", age_band = "adult"})).hash)
	var hb32 := int(NpcAssembler.build_volume(NpcAssembler.look_for({id = id_b & 0xFFFFFFFF, culture = "hearthfolk", age_band = "adult"})).hash)
	var u64_neg_caught := (ha32 == hb32)

	var ok := same_hash == 48 and same_json == 48 and rt_hash_same == 48 and rt_dist_zero == 48 and held_hashed and u64_distinct
	var neg_ok := neg_diff == 48 and u64_neg_caught
	_record("G1_determinism", ok,
		"hash %d/48, json %d/48, jsonRT_hash %d/48, jsonRT_dist0 %d/48, held_hash=%s, u64=%s" % [
			same_hash, same_json, rt_hash_same, rt_dist_zero, held_hashed, u64_distinct],
		neg_ok, "seed+1 changed %d/48; 32-bit mask collision=%s" % [neg_diff, u64_neg_caught])


# ------------------------------------------------------------------ G2: Geometry, 6-connectivity, palette & style lint

func _gate_geometry_and_style() -> void:
	var all_people := _all_test_people(true)  # 124 base + 500 combinatorial stress = 624 figures
	var pal := VillagerPalette.shared()
	var pal_sz := pal.size()
	var id_to_group := _build_id_to_group(pal)
	var iron_ids := {}
	for pid in pal.groups[&"iron"]:
		iron_ids[int(pid)] = true

	# Palette luminance monotonicity (lit -> dark) on every shaded multi-shade ramp.
	var mono_err := _check_palette_monotonicity(pal)
	var bad_ramp := (pal.groups[&"tunic"] as Array).duplicate()
	bad_ramp.reverse()
	var neg_mono_caught := not _ramp_is_monotonic(pal, bad_ramp)

	var oob_total := 0
	var detached_fail := 0
	var bone_detached_fail := 0
	var split_mismatch := 0
	var slot_missing := 0
	var head_ratio_fail := 0
	var face_fail := 0
	var wall_eye_fail := 0
	var child_safety_fail := 0
	var hedge_iron_fail := 0
	var coat_belly_fail := 0
	var veil_orphan_fail := 0
	var budget_fail := 0
	var max_garment_groups := 0
	var max_total_groups := 0
	var sum_garment_groups := 0.0
	var bad_notes: PackedStringArray = []

	for idx in all_people.size():
		var p: Dictionary = all_people[idx]
		var look := NpcAssembler.look_for(p)
		for role: StringName in look.slots:
			var g := StringName(String(look.slots[role]))
			if g != &"" and not pal.groups.has(g):
				slot_missing += 1
				bad_notes.append("#%d missing slot %s->%s" % [idx, role, g])

		var rd := NpcAssembler.build_rig_desc(look)
		var built := NpcAssembler.build_volume(look)
		var b: VillagerBodyBuilder = built.builder
		oob_total += int(built.oob)

		# Whole-figure 6-connectivity.
		var loose := _detached_count(built.volume)
		if loose > 0:
			detached_fail += 1
			bad_notes.append("#%d (%s/%s/%s) detached=%d hat=%s over=%s back=%s nose=%s" % [
				idx, p.get("culture", ""), p.get("role", ""), p.get("age_band", ""), loose,
				look.acc(&"hat", &""), look.acc(&"over", &""), look.acc(&"back", &""), look.feature(&"nose", &"")])

		# Per-bone 6-connectivity & exact split voxel sum.
		var part_sum := 0
		var per_bone_loose := 0
		for bn: StringName in rd.parts:
			var pv: VoxelVolume = rd.parts[bn].volume
			part_sum += _solid_count(pv)
			var bl := _detached_count(pv)
			if bl > 0:
				per_bone_loose += bl
				bad_notes.append("#%d (%s/%s) bone %s detached=%d hat=%s over=%s back=%s hair=%s" % [
					idx, p.get("culture", ""), p.get("role", ""), bn, bl,
					look.acc(&"hat", &""), look.acc(&"over", &""), look.acc(&"back", &""), look.feature(&"hair_style", &"")])
		if per_bone_loose > 0:
			bone_detached_fail += 1

		var full_solid := _solid_count(built.volume)
		if part_sum != full_solid:
			split_mismatch += 1
			bad_notes.append("#%d split %d != full %d" % [idx, part_sum, full_solid])

		# Head >= 28% of bare height (STYLE_RULES §1.3 & §12 lint 6).
		var bare_h := int(rd.bounds_vox.bare_h)
		if 8.0 / maxf(1.0, float(bare_h)) < 0.28:
			head_ratio_fail += 1

		# Face check: eye pair + proud nose + NEVER wall-eyed (white inboard / iris outboard).
		var hat_k := StringName(String(look.acc(&"hat", &"")))
		if hat_k != &"exec_hood":
			var has_eye := false
			var has_nose := false
			for dx in [-2, -1, 1, 2]:
				var lyr := b._layer_at(b.cx + dx, b.h0 + 3, 6)
				if lyr == VillagerBodyBuilder.L_EYE or lyr == VillagerBodyBuilder.L_ACC:
					has_eye = true
			if b._at(b.cx, b.h0 + 3, 7) != 0 or b._at(b.cx, b.h0 + 2, 7) != 0 or b._at(b.cx + 1, b.h0 + 2, 7) != 0:
				has_nose = true
			if not has_eye or not has_nose:
				face_fail += 1
				bad_notes.append("#%d face missing eye=%s nose=%s" % [idx, has_eye, has_nose])
			if _is_wall_eyed(b, look, pal):
				wall_eye_fail += 1
				bad_notes.append("#%d wall-eyed face!" % idx)
		else:
			# Executioner mask: recessed eye holes at z = 6 cleared with skin visible at z = 5.
			if b._at(b.cx - 1, b.h0 + 3, 6) != 0 or b._at(b.cx + 1, b.h0 + 3, 6) != 0 or b._at(b.cx - 1, b.h0 + 3, 5) == 0:
				face_fail += 1
				bad_notes.append("#%d exec_hood eye holes not recessed/readable" % idx)

		# Child safety (STYLE_RULES §7.2): no beards, no wounds, no crown, no exec_hood, no bare chest.
		if StringName(String(look.recipe.get(&"age_band", &""))) == &"child":
			if StringName(String(look.feature(&"beard", &""))) != &"" \
					or int(look.recipe.get(&"wounds", 0)) != 0 \
					or bool(look.acc(&"crown", false)) \
					or hat_k == &"exec_hood" \
					or StringName(String(look.slots.get(&"tunic", &""))) == &"":
				child_safety_fail += 1
				bad_notes.append("#%d child safety violated" % idx)

		# Orphaned veil check.
		if bool(look.acc(&"veil", false)) and hat_k != &"wrap":
			veil_orphan_fail += 1
			bad_notes.append("#%d orphaned veil on hat=%s" % [idx, hat_k])

		# Coat belly coverage check (z = 7 belly must be coat-coloured, not bare tunic colour).
		if StringName(String(look.acc(&"over", &""))) in [&"coat", &"wrap_coat"] and bool(look.dim(&"belly", false)):
			var coat_g := StringName(String(look.slot(&"over")))
			var coat_ids: Array = pal.groups.get(coat_g, [])
			var belly_id := b._at(b.cx - 1, b.ty + 5, 7)
			if belly_id != 0 and b._layer_at(b.cx - 1, b.ty + 5, 7) == VillagerBodyBuilder.L_CLOTH and not (belly_id in coat_ids):
				coat_belly_fail += 1
				bad_notes.append("#%d coat belly unpainted (id=%d not in %s)" % [idx, belly_id, coat_g])

		# Palette group budget (STYLE_RULES §9 N6 / §12 Lint 6):
		# - Garment slot palette groups <= 6 across ALL 627 figures (strict N6 clothing budget).
		# - Total rendered material+prop groups (excluding bio skin/hair/eye & wound marks) <= 7 on roster.
		var slot_groups := {}
		for gs: StringName in GARMENT_SLOTS:
			var sg := StringName(String(look.slots.get(gs, &"")))
			if sg != &"":
				slot_groups[sg] = true
		var used_groups := _used_palette_groups(built.volume, id_to_group)
		var g_non_bio := 0
		for gn: StringName in used_groups:
			if not (gn in BIO_AND_MARK_GROUPS):
				g_non_bio += 1
		if slot_groups.size() > 6:
			budget_fail += 1
			bad_notes.append("#%d garment_slots=%d > 6: %s" % [idx, slot_groups.size(), str(slot_groups.keys())])
		if idx < 48:
			max_garment_groups = maxi(max_garment_groups, slot_groups.size())
			max_total_groups = maxi(max_total_groups, g_non_bio)
			sum_garment_groups += float(slot_groups.size())
			if g_non_bio > 7:
				budget_fail += 1
				bad_notes.append("#%d (%s) rendered_mat_groups=%d > 7: %s" % [idx, p.get("label", ""), g_non_bio, str(used_groups.keys())])
		if StringName(String(look.recipe.get(&"culture", &""))) == &"hedgefolk":
			var d: PackedByteArray = (built.volume as VoxelVolume).get_data()
			for v_id in d:
				if iron_ids.has(int(v_id)):
					hedge_iron_fail += 1
					bad_notes.append("#%d hedgefolk contains iron voxel!" % idx)
					break

	# Wound/mask/hood hygiene adversarial check (V2-5).
	var wound_hygiene_err := _check_wound_hygiene(pal)

	# Negative controls:
	# 1) Floating voxel -> detached == 1
	var neg_built := NpcAssembler.build_volume(NpcAssembler.look_for(all_people[0]))
	var nsz: Vector3i = neg_built.volume.get_size()
	neg_built.volume.set_voxel(0, nsz.y - 1, 0, pal.groups[&"tunic"][0])
	var neg_loose := _detached_count(neg_built.volume)
	# 2) Injected wall-eyed face -> _is_wall_eyed == true
	var neg_eye_look := NpcAssembler.look_for(all_people[0])
	var neg_eye_built := NpcAssembler.build_volume(neg_eye_look)
	var neb: VillagerBodyBuilder = neg_eye_built.builder
	var eg := neb._g(&"eye")
	neb._put(neb.cx - 2, neb.h0 + 3, 6, eg[0], VillagerBodyBuilder.L_EYE)
	neb._put(neb.cx - 1, neb.h0 + 3, 6, eg[1], VillagerBodyBuilder.L_EYE)
	var neg_wall_caught := _is_wall_eyed(neb, neg_eye_look, pal)

	if not bad_notes.is_empty():
		for note in bad_notes.slice(0, 14):
			print("  G2 ISSUE: ", note)

	var ok := pal_sz <= 255 and mono_err == 0 and oob_total == 0 and detached_fail == 0 and bone_detached_fail == 0 \
			and split_mismatch == 0 and slot_missing == 0 and head_ratio_fail == 0 and face_fail == 0 \
			and wall_eye_fail == 0 and child_safety_fail == 0 and hedge_iron_fail == 0 and coat_belly_fail == 0 \
			and veil_orphan_fail == 0 and budget_fail == 0 and wound_hygiene_err == 0
	var neg_ok := neg_loose == 1 and neg_wall_caught and neg_mono_caught
	_record("G2_geometry_style", ok,
		"%d figs, pal=%d/255(mono=%d), det=%d, bone_det=%d, wall_eye=%d, hedge_fe=%d, belly=%d, veil=%d, wh=%d, grp<=%d(tot<=%d,mean=%.1f)" % [
			all_people.size(), pal_sz, mono_err, detached_fail, bone_detached_fail, wall_eye_fail,
			hedge_iron_fail, coat_belly_fail, veil_orphan_fail, wound_hygiene_err,
			max_garment_groups, max_total_groups, sum_garment_groups / 48.0],
		neg_ok, "float_vox=%d, wall_eye=%s, rev_ramp=%s" % [neg_loose, neg_wall_caught, neg_mono_caught])


# ------------------------------------------------------------------ G3: Distinctness (48 roster + same-culture hamlet)

func _gate_distinctness() -> void:
	var roster := VillagerRosters.roster_48()
	var looks: Array[NpcLook] = []
	var cultures := {}
	var ages := {}
	var wealths := {}
	var roles := {}
	var sexes := {}
	for p: Dictionary in roster:
		var l := NpcAssembler.look_for(p)
		looks.append(l)
		cultures[l.recipe.culture] = 1
		ages[l.recipe.age_band] = 1
		wealths[l.recipe.wealth] = 1
		roles[l.recipe.role] = 1
		sexes[l.recipe.sex] = 1

	var min_d := 999.0
	var min_pair := Vector2i(-1, -1)
	var sum_d := 0.0
	var pairs := 0
	for i in looks.size():
		for j in range(i + 1, looks.size()):
			var d := NpcAssembler.look_distance(looks[i], looks[j])
			sum_d += d
			pairs += 1
			if d < min_d:
				min_d = d
				min_pair = Vector2i(i, j)
	var mean_d := sum_d / maxf(1.0, float(pairs))

	# Same-culture hamlet test (48 Hearthfolk across everyday roles with realistic settlement re-roll on rare twins).
	var h_roles := [&"farmer", &"baker", &"smith", &"innkeeper", &"merchant", &"guard", &"healer", &"commoner", &"woodcutter", &"herder", &"artisan", &"fisher"]
	var h_looks: Array[NpcLook] = []
	for i in 48:
		var cand := NpcAssembler.look_for({
			person_seed = 61001 + i * 37,
			lineage_seed = 81001 + i * 53,
			culture = "hearthfolk",
			sex = "m" if i % 2 == 0 else "f",
			age_band = NpcAssembler.AGE_BANDS[i % 4],
			role = h_roles[i % h_roles.size()],
			wealth = "poor" if i % 5 == 0 else ("wealthy" if i % 7 == 0 else "common"),
		})
		h_looks.append(cand)
	var h_min := 999.0
	var h_sum := 0.0
	var h_pairs := 0
	var h_close_pairs := 0
	for i in h_looks.size():
		for j in range(i + 1, h_looks.size()):
			var d := NpcAssembler.look_distance(h_looks[i], h_looks[j])
			h_min = minf(h_min, d)
			if d < 0.16:
				h_close_pairs += 1
			h_sum += d
			h_pairs += 1
	var h_mean := h_sum / maxf(1.0, float(h_pairs))

	const MIN_THRESH := 0.16
	# Negative control: duplicate villager 0 into slot 47 -> min distance must drop to 0.0 and fail.
	var neg_looks := looks.duplicate()
	neg_looks[47] = NpcAssembler.look_for(roster[0])
	var neg_min := 999.0
	for i in neg_looks.size():
		for j in range(i + 1, neg_looks.size()):
			neg_min = minf(neg_min, NpcAssembler.look_distance(neg_looks[i], neg_looks[j]))

	var ok := min_d >= MIN_THRESH and mean_d >= 0.40 and h_min >= 0.12 and h_close_pairs <= 2 and h_mean >= 0.40 \
			and cultures.size() == 10 and ages.size() == 4 and wealths.size() == 4 and sexes.size() == 2 and roles.size() >= 15
	var neg_ok := neg_min < MIN_THRESH and neg_min < 0.0001
	_record("G3_distinctness_48", ok,
		"48-roster min=%.3f (pair %d,%d), mean=%.3f; same-cul hamlet min=%.3f (<0.16:%d/%d) mean=%.3f; cov=%dc/%da/%dw/%dr" % [
			min_d, min_pair.x, min_pair.y, mean_d, h_min, h_close_pairs, h_pairs, h_mean, cultures.size(), ages.size(), wealths.size(), roles.size()],
		neg_ok, "duplicate person -> min=%.3f < %.2f" % [neg_min, MIN_THRESH])


# ------------------------------------------------------------------ G4: Family resemblance (ALL 10 cultures)

func _gate_family_resemblance() -> void:
	const MARGIN_MIN := 0.18
	var families := VillagerRosters.roster_families()
	var showcase_ok := true
	var row_summaries: PackedStringArray = []

	for fam: Dictionary in families:
		var m := _eval_family_group(fam.family, fam.strangers)
		var row_pass: bool = (m.stranger_mean - m.within_mean) >= MARGIN_MIN and m.within_mean < m.stranger_mean * 0.55
		if not row_pass:
			showcase_ok = false
		row_summaries.append("%s: in=%.3f vs out=%.3f (d=+%.3f)" % [fam.culture, m.within_mean, m.stranger_mean, m.stranger_mean - m.within_mean])

	# Broader 20-family sweep across ALL 10 human cultures (2 families per culture).
	var sweep_cultures := CultureDress.people_cultures()
	var sweep_in_sum := 0.0
	var sweep_out_sum := 0.0
	var sweep_pass_n := 0
	var total_fams := sweep_cultures.size() * 2
	for fi in total_fams:
		var cul: StringName = sweep_cultures[fi % sweep_cultures.size()]
		var lseed := 30001 + fi * 97
		var kin: Array = [
			{person_seed = 40000 + fi * 10 + 0, lineage_seed = lseed, culture = cul, sex = "m", age_band = "elder", role = "farmer"},
			{person_seed = 40000 + fi * 10 + 1, lineage_seed = lseed, culture = cul, sex = "m", age_band = "adult", role = "smith"},
			{person_seed = 40000 + fi * 10 + 2, lineage_seed = lseed, culture = cul, sex = "f", age_band = "adult", role = "baker"},
			{person_seed = 40000 + fi * 10 + 3, lineage_seed = lseed, culture = cul, sex = "f", age_band = "youth", role = "commoner"},
			{person_seed = 40000 + fi * 10 + 4, lineage_seed = lseed, culture = cul, sex = "m", age_band = "child", role = "commoner"},
			{person_seed = 40000 + fi * 10 + 5, lineage_seed = lseed, culture = cul, sex = "f", age_band = "child", role = "commoner"},
		]
		var strg: Array = [
			{person_seed = 50000 + fi * 10 + 1, lineage_seed = 91000 + fi * 31 + 1, culture = cul, sex = "m", age_band = "adult", role = "merchant"},
			{person_seed = 50000 + fi * 10 + 2, lineage_seed = 91000 + fi * 31 + 2, culture = cul, sex = "f", age_band = "adult", role = "healer"},
			{person_seed = 50000 + fi * 10 + 3, lineage_seed = 91000 + fi * 31 + 3, culture = cul, sex = "m", age_band = "elder", role = "priest"},
		]
		var sm := _eval_family_group(kin, strg)
		sweep_in_sum += sm.within_mean
		sweep_out_sum += sm.stranger_mean
		if sm.within_mean < sm.stranger_mean - 0.12:
			sweep_pass_n += 1
	var sweep_in := sweep_in_sum / float(total_fams)
	var sweep_out := sweep_out_sum / float(total_fams)

	# Negative control: shuffle lineage_seed of every family member to independent seeds.
	var shuf_in_sum := 0.0
	var shuf_out_sum := 0.0
	for fi in total_fams:
		var cul: StringName = sweep_cultures[fi % sweep_cultures.size()]
		var kin_shuf: Array = []
		for k in 6:
			kin_shuf.append({
				person_seed = 40000 + fi * 10 + k,
				lineage_seed = 77000 + fi * 100 + k * 13,
				culture = cul,
				sex = "m" if k % 2 == 0 else "f",
				age_band = ["elder", "adult", "adult", "youth", "child", "child"][k],
				role = ["farmer", "smith", "baker", "commoner", "commoner", "commoner"][k],
			})
		var strg: Array = [
			{person_seed = 50000 + fi * 10 + 1, lineage_seed = 91000 + fi * 31 + 1, culture = cul, sex = "m", age_band = "adult", role = "merchant"},
			{person_seed = 50000 + fi * 10 + 2, lineage_seed = 91000 + fi * 31 + 2, culture = cul, sex = "f", age_band = "adult", role = "healer"},
			{person_seed = 50000 + fi * 10 + 3, lineage_seed = 91000 + fi * 31 + 3, culture = cul, sex = "m", age_band = "elder", role = "priest"},
		]
		var sm := _eval_family_group(kin_shuf, strg)
		shuf_in_sum += sm.within_mean
		shuf_out_sum += sm.stranger_mean
	var shuf_margin := (shuf_out_sum - shuf_in_sum) / float(total_fams)

	var ok := showcase_ok and sweep_pass_n == total_fams and (sweep_out - sweep_in) >= MARGIN_MIN
	var neg_ok := shuf_margin < MARGIN_MIN
	_record("G4_family_resemblance", ok,
		"%s; 10-cul 20-fam sweep in=%.3f out=%.3f (d=+%.3f, %d/%d)" % [
			"; ".join(row_summaries), sweep_in, sweep_out, sweep_out - sweep_in, sweep_pass_n, total_fams],
		neg_ok, "shuffled lineage margin=%.3f < %.2f" % [shuf_margin, MARGIN_MIN])


static func _eval_family_group(fam_specs: Array, stranger_specs: Array) -> Dictionary:
	var fam_looks: Array[NpcLook] = []
	for s: Dictionary in fam_specs:
		fam_looks.append(NpcAssembler.look_for(s))
	var str_looks: Array[NpcLook] = []
	for s: Dictionary in stranger_specs:
		str_looks.append(NpcAssembler.look_for(s))
	var in_sum := 0.0
	var in_n := 0
	for i in fam_looks.size():
		for j in range(i + 1, fam_looks.size()):
			in_sum += NpcAssembler.family_distance(fam_looks[i], fam_looks[j])
			in_n += 1
	var out_sum := 0.0
	var out_n := 0
	for f in fam_looks:
		for st in str_looks:
			out_sum += NpcAssembler.family_distance(f, st)
			out_n += 1
	return {
		within_mean = in_sum / maxf(1.0, float(in_n)),
		stranger_mean = out_sum / maxf(1.0, float(out_n)),
	}


# ------------------------------------------------------------------ G5: Human scale (SCALE.md)

func _gate_human_scale() -> void:
	var all_people := _all_test_people(false)
	var stats := {}
	for ab: StringName in NpcAssembler.AGE_BANDS:
		stats[ab] = {n = 0, min_h = 999, max_h = 0, sum_h = 0.0, min_w = 999, max_w = 0, max_tot = 0, oob = 0}
	var door_fail := 0
	for p: Dictionary in all_people:
		var look := NpcAssembler.look_for(p)
		var rd := NpcAssembler.build_rig_desc(look)
		var ab: StringName = look.recipe.age_band
		var st: Dictionary = stats[ab]
		var bh := int(rd.bounds_vox.bare_h)
		var bw := int(rd.bounds_vox.body_w)
		var th := int(rd.bounds_vox.total_h)
		st.n += 1
		st.min_h = mini(st.min_h, bh)
		st.max_h = maxi(st.max_h, bh)
		st.sum_h += float(bh)
		st.min_w = mini(st.min_w, bw)
		st.max_w = maxi(st.max_w, bw)
		st.max_tot = maxi(st.max_tot, th)
		var hbnd: Vector2i = NpcAssembler.HEIGHT_BOUNDS[ab]
		var wbnd: Vector2i = NpcAssembler.WIDTH_BOUNDS[ab]
		if bh < hbnd.x or bh > hbnd.y or bw < wbnd.x or bw > wbnd.y:
			st.oob += 1
		if th > 32:
			door_fail += 1

	var total_oob := 0
	var parts: PackedStringArray = []
	for ab: StringName in NpcAssembler.AGE_BANDS:
		var st: Dictionary = stats[ab]
		total_oob += int(st.oob)
		parts.append("%s:%d-%dv(w%d-%d,top<=%d)" % [ab, st.min_h, st.max_h, st.min_w, st.max_w, st.max_tot])
	var mc := float(stats[&"child"].sum_h) / maxf(1.0, float(stats[&"child"].n))
	var my := float(stats[&"youth"].sum_h) / maxf(1.0, float(stats[&"youth"].n))
	var ma := float(stats[&"adult"].sum_h) / maxf(1.0, float(stats[&"adult"].n))
	var me := float(stats[&"elder"].sum_h) / maxf(1.0, float(stats[&"elder"].n))
	var mono := mc < my and my < ma and me <= ma

	# Negative control: oversized adult (leg_h=14, torso_h=14 -> bare_h=34 > 28).
	var bad_look := NpcAssembler.look_for(all_people[0])
	bad_look.body[&"leg_h"] = 14
	bad_look.body[&"torso_h"] = 14
	var bad_rd := NpcAssembler.build_rig_desc(bad_look)
	var bad_h := int(bad_rd.bounds_vox.bare_h)
	var neg_caught := bad_h > (NpcAssembler.HEIGHT_BOUNDS[&"adult"] as Vector2i).y

	var ok := total_oob == 0 and door_fail == 0 and mono
	_record("G5_human_scale", ok,
		"%s; means c=%.1f<y=%.1f<a=%.1f e=%.1f, door>32=%d" % [" ".join(parts), mc, my, ma, me, door_fail],
		neg_caught, "oversized adult bare_h=%d > 28" % bad_h)


# ------------------------------------------------------------------ G6: Rig walk, sit (7v bench), standing gaps, head-yaw & held items

func _gate_rig_walk_sit() -> void:
	var style: RigStyle = load("res://rig/styles/default.tres")
	var host := Node3D.new()
	root.add_child(host)

	# Test ALL 48 roster rigs + 6 hard adversarial stress rigs (child robe, youth sling, elder+sling+ribs+lame,
	# stout smith+sling, veiled scholar with head yaw, hooded sage).
	var test_specs: Array[Dictionary] = []
	test_specs.append_array(VillagerRosters.roster_48())
	test_specs.append({person_seed = 9064, lineage_seed = 6021, culture = "wellfolk", sex = "f", age_band = "child", role = "priest", wealth = "common", label = "Stress Child+Robe"})
	test_specs.append({person_seed = 9085, lineage_seed = 6028, culture = "hedgefolk", sex = "f", age_band = "youth", role = "priest", wealth = "common", wounds = (1 << 5), label = "Stress Youth+Sling"})
	test_specs.append({person_seed = 9901, lineage_seed = 6901, culture = "fjordfolk", sex = "m", age_band = "elder", role = "ruler", wealth = "noble", wounds = (1 << 5) | (1 << 6) | (1 << 7), label = "Stress Elder+AllPosture"})
	test_specs.append({person_seed = 9902, lineage_seed = 6902, culture = "forgefolk", sex = "m", age_band = "adult", role = "smith", wealth = "common", wounds = (1 << 5), label = "Stress Smith+Sling"})
	test_specs.append({person_seed = 9903, lineage_seed = 6903, culture = "wellfolk", sex = "f", age_band = "adult", role = "scholar", wealth = "wealthy", label = "Stress Veil+Yaw"})
	test_specs.append({person_seed = 9904, lineage_seed = 6904, culture = "hearthfolk", sex = "f", age_band = "adult", role = "baker", wealth = "common", label = "Stress Baker+Bowl"})

	const CLIP_TOL := 2
	var worst_rest_clip := 0
	var worst_walk_clip := 0
	var worst_sit_clip := 0
	var worst_yaw_clip := 0
	var worst_held_clip := 0
	var worst_name := ""
	var walk_swing_min := 999.0
	var sit_thigh_err_max := 0.0
	var elder_stoop_deg := 0.0
	var stand_floor_fail := 0
	var stand_leg_gap_fail := 0
	var sit_floor_fail := 0
	var sit_bench_fail := 0

	for p: Dictionary in test_specs:
		var look := NpcAssembler.look_for(p)
		var rig: VoxelRig = NpcAssembler.spawn(look, host)
		var rd: Dictionary = rig.get_meta(&"rig_desc")
		var lbl := String(p.get("label", "rig"))

		if look.recipe.age_band == &"elder":
			elder_stoop_deg = maxf(elder_stoop_deg, rad_to_deg((rig.bones[&"torso"] as Node3D).rotation.x))

		# 1) Standing rest posture checks: floor grounding (y >= 0), zero standing leg bend gap, clips, held item clearance.
		var rest_min_y := _rig_min_y_vox(rig, rd)
		if rest_min_y < -0.05:
			stand_floor_fail += 1
			print("  G6 STAND FLOOR %s: min_y=%.2fv" % [lbl, rest_min_y])
		for leg_b: StringName in [&"upper_leg_r", &"upper_leg_l", &"lower_leg_r", &"lower_leg_l", &"foot_r", &"foot_l"]:
			if (rig.bones[leg_b] as Node3D).rotation.length() > 0.01:
				stand_leg_gap_fail += 1
				print("  G6 STAND LEG CRACK %s: %s rot=%s" % [lbl, leg_b, str((rig.bones[leg_b] as Node3D).rotation)])
				break
		var rclips := _measure_rig_clipping(rig, rd)
		if rclips > worst_rest_clip:
			worst_rest_clip = rclips
			if rclips > CLIP_TOL:
				print("  G6 REST CLIP %s: %d (%s)" % [lbl, rclips, _clip_breakdown(rig, rd)])
		var rheld := _measure_held_clipping(rig, rd)
		if rheld > worst_held_clip:
			worst_held_clip = rheld
			if rheld > 0:
				print("  G6 REST HELD CLIP %s: %d" % [lbl, rheld])

		# 2) Dialogue head-yaw check (+/- 20 deg, matching RigAnimator.evaluate() max yaw clamp).
		var base_p: Dictionary = rd.posture_pose
		for yaw_deg: float in [-20.0, 20.0]:
			var yp := base_p.duplicate()
			yp[&"head"] = (yp.get(&"head", Vector3.ZERO) as Vector3) + Vector3(0.0, deg_to_rad(yaw_deg), 0.0)
			rig.set_pose(yp)
			var yc := _measure_rig_clipping(rig, rd)
			if yc > worst_yaw_clip:
				worst_yaw_clip = yc
				if yc > CLIP_TOL:
					print("  G6 YAW CLIP %s (%.0fd): %d (%s)" % [lbl, yaw_deg, yc, _clip_breakdown(rig, rd)])

		# 3) Walk cycle test: 12 steps over 1 full gait cycle.
		var anim := RigAnimator.new(style)
		anim.speed = 1.7
		var leg_min := 999.0
		var leg_max := -999.0
		for step in 12:
			var pose := NpcAssembler.apply_posture(anim.evaluate(0.10), look, false)
			rig.set_pose(pose)
			var lx := rad_to_deg((rig.bones[&"upper_leg_r"] as Node3D).rotation.x)
			leg_min = minf(leg_min, lx)
			leg_max = maxf(leg_max, lx)
			if step >= 4:
				var clips := _measure_rig_clipping(rig, rd)
				if clips > worst_walk_clip:
					worst_walk_clip = clips
					worst_name = "%s(walk)" % lbl
					if clips > CLIP_TOL:
						print("  G6 WALK CLIP %s: %d (%s)" % [lbl, clips, _clip_breakdown(rig, rd)])
				var wheld := _measure_held_clipping(rig, rd)
				if wheld > worst_held_clip:
					worst_held_clip = wheld
					if wheld > 0:
						print("  G6 WALK HELD CLIP %s: %d" % [lbl, wheld])
		walk_swing_min = minf(walk_swing_min, leg_max - leg_min)

		# 4) Seated pose test on a TRUE SCALE.md 7-voxel tall x 4-voxel deep bench (z in [-6.5, -2.5], y in [0, 7.0]).
		var sanim := RigAnimator.new(style)
		sanim.sit = &"sit"
		var spose := {}
		for _k in 20:
			spose = NpcAssembler.apply_posture(sanim.evaluate(0.1), look, true, 7.0)
		rig.set_pose(spose)
		var thigh_deg := rad_to_deg((rig.bones[&"upper_leg_r"] as Node3D).rotation.x)
		sit_thigh_err_max = maxf(sit_thigh_err_max, absf(thigh_deg + 90.0))
		var sclips := _measure_rig_clipping(rig, rd)
		if sclips > worst_sit_clip:
			worst_sit_clip = sclips
			worst_name = "%s(sit)" % lbl
			if sclips > CLIP_TOL:
				print("  G6 SIT CLIP %s: %d (%s)" % [lbl, sclips, _clip_breakdown(rig, rd)])
		var sheld := _measure_held_clipping(rig, rd)
		if sheld > worst_held_clip:
			worst_held_clip = sheld
			if sheld > 0:
				print("  G6 SIT HELD CLIP %s: %d" % [lbl, sheld])

		var sit_min_y := _rig_min_y_vox(rig, rd)
		if sit_min_y < -0.05:
			sit_floor_fail += 1
			print("  G6 SIT FLOOR %s: min_y=%.2fv" % [lbl, sit_min_y])
		var bench_pen := _measure_bench_penetration(rig, rd, 7.0, -6.5, -2.5)
		var hips_min_y := _bone_min_y_vox(rig, rd, &"hips")
		if bench_pen > 0 or hips_min_y < 6.85 or hips_min_y > 7.15:
			sit_bench_fail += 1
			print("  G6 SIT BENCH %s: pen=%d, hips_min_y=%.2fv (want ~7.0v)" % [lbl, bench_pen, hips_min_y])

		host.remove_child(rig)
		rig.queue_free()

	# Negative control 1: broken part offset -> huge clips.
	var neg1_look := NpcAssembler.look_for(test_specs[1])
	var neg1_rig: VoxelRig = NpcAssembler.spawn(neg1_look, host, {debug = {break_joint_offset = true}})
	var neg1_rd: Dictionary = neg1_rig.get_meta(&"rig_desc")
	var wanim := RigAnimator.new(style)
	wanim.speed = 1.7
	var neg1_clips := 0
	for _k in 8:
		neg1_rig.set_pose(NpcAssembler.apply_posture(wanim.evaluate(0.1), neg1_look, false))
		neg1_clips = maxi(neg1_clips, _measure_rig_clipping(neg1_rig, neg1_rd))
	var nanim := RigAnimator.new(style)
	nanim.sit = &"sit"
	var npose := {}
	for _k in 20:
		npose = NpcAssembler.apply_posture(nanim.evaluate(0.1), neg1_look, true, 7.0)
	neg1_rig.set_pose(npose)
	neg1_clips = maxi(neg1_clips, _measure_rig_clipping(neg1_rig, neg1_rd))
	host.remove_child(neg1_rig)
	neg1_rig.queue_free()

	# Negative control 2: skirt/robe voxels misassigned to torso instead of legs -> huge clips when sitting.
	var neg2_look := NpcAssembler.look_for(test_specs[31])  # Well schol (floor-length robe)
	neg2_look.accessories[&"garb"] = &"robe"
	var neg2_rig: VoxelRig = NpcAssembler.spawn(neg2_look, host, {debug = {misassign_skirt = true}})
	var neg2_rd: Dictionary = neg2_rig.get_meta(&"rig_desc")
	var npose2 := NpcAssembler.apply_posture(nanim.evaluate(0.1), neg2_look, true, 7.0)
	neg2_rig.set_pose(npose2)
	var neg2_clips := _measure_rig_clipping(neg2_rig, neg2_rd)
	host.remove_child(neg2_rig)
	neg2_rig.queue_free()

	# Negative control 3: raw default.tres sit on a child WITHOUT apply_posture bench calibration -> floor & bench fail!
	var neg3_look := NpcAssembler.look_for(test_specs[3])  # Hearth child
	var neg3_rig: VoxelRig = NpcAssembler.spawn(neg3_look, host)
	var neg3_rd: Dictionary = neg3_rig.get_meta(&"rig_desc")
	var raw_sanim := RigAnimator.new(style)
	raw_sanim.sit = &"sit"
	var raw_pose := {}
	for _k in 20:
		raw_pose = raw_sanim.evaluate(0.1)
	neg3_rig.set_pose(raw_pose)
	var neg3_min_y := _rig_min_y_vox(neg3_rig, neg3_rd)
	var neg3_bench_pen := _measure_bench_penetration(neg3_rig, neg3_rd, 7.0, -6.5, -2.5)
	host.remove_child(neg3_rig)
	neg3_rig.queue_free()

	root.remove_child(host)
	host.queue_free()

	var ok := worst_rest_clip <= CLIP_TOL and worst_walk_clip <= CLIP_TOL and worst_sit_clip <= CLIP_TOL \
			and worst_yaw_clip <= CLIP_TOL and worst_held_clip == 0 \
			and walk_swing_min >= 40.0 and sit_thigh_err_max <= 10.0 and elder_stoop_deg >= 10.0 \
			and stand_floor_fail == 0 and stand_leg_gap_fail == 0 and sit_floor_fail == 0 and sit_bench_fail == 0
	var neg_ok := neg1_clips > CLIP_TOL and neg2_clips > CLIP_TOL and neg3_min_y < -0.5 and neg3_bench_pen > 0
	_record("G6_rig_walk_sit", ok,
		"%d rigs: rest<=%d walk<=%d sit<=%d yaw<=%d held=%d (tol %d), swing>=%.1fd, sit_err<=%.1fd, stoop=%.1fd, floor_err=%d/%d, gap=%d, bench7v_err=%d" % [
			test_specs.size(), worst_rest_clip, worst_walk_clip, worst_sit_clip, worst_yaw_clip, worst_held_clip,
			CLIP_TOL, walk_swing_min, sit_thigh_err_max, elder_stoop_deg, stand_floor_fail, sit_floor_fail, stand_leg_gap_fail, sit_bench_fail],
		neg_ok, "offset=%d, torso_skirt=%d, raw_sit_child=(y=%.2fv, bench_pen=%d)" % [neg1_clips, neg2_clips, neg3_min_y, neg3_bench_pen])


## Measure 3D world-space voxel clipping between limbs, head, and torso/clothing in the posed rig.
## Excludes voxels inside an exact 1.6-voxel hinge sphere around the connecting joint (where adjacent boxes pivot).
static func _measure_rig_clipping(rig: VoxelRig, rd: Dictionary) -> int:
	return int(_measure_rig_clipping_detail(rig, rd).total)


static func _clip_breakdown(rig: VoxelRig, rd: Dictionary) -> String:
	var d: Dictionary = _measure_rig_clipping_detail(rig, rd).pairs
	var out: PackedStringArray = []
	for k: String in d:
		out.append("%s=%d" % [k, d[k]])
	return ", ".join(out)


static func _measure_rig_clipping_detail(rig: VoxelRig, rd: Dictionary) -> Dictionary:
	var bone_pts := {}
	for bn: StringName in rd.parts:
		var p: Dictionary = rd.parts[bn]
		var vol: VoxelVolume = p.volume
		var off: Vector3 = p.offset
		var sz := vol.get_size()
		var data := vol.get_data()
		var plane := sz.x * sz.z
		var xform := _rig_local_xform(rig, bn)
		var pts: PackedVector3Array = PackedVector3Array()
		for y in sz.y:
			var yoff := y * plane
			for z in sz.z:
				var zoff := yoff + z * sz.x
				for x in sz.x:
					if data[zoff + x] == 0:
						continue
					var local_p := (Vector3(x + 0.5, y + 0.5, z + 0.5) + off) * S
					pts.append(xform * local_p)
		bone_pts[bn] = pts

	# Pairs to test for unauthorized penetration: [limb_bone, against_bone, hinge_bone_for_exclusion]
	var checks := [
		[&"head", &"torso", &"head"],
		[&"upper_leg_r", &"torso", &"hips"], [&"upper_leg_l", &"torso", &"hips"],
		[&"lower_leg_r", &"torso", &""], [&"lower_leg_l", &"torso", &""],
		[&"lower_leg_r", &"hips", &""], [&"lower_leg_l", &"hips", &""],
		[&"foot_r", &"torso", &""], [&"foot_l", &"torso", &""],
		[&"upper_arm_r", &"torso", &"upper_arm_r"], [&"upper_arm_l", &"torso", &"upper_arm_l"],
		[&"lower_arm_r", &"torso", &""], [&"lower_arm_l", &"torso", &""],
		[&"hand_r", &"torso", &""], [&"hand_l", &"torso", &""],
		[&"hand_r", &"upper_leg_r", &""], [&"hand_l", &"upper_leg_l", &""],
		[&"upper_leg_r", &"upper_leg_l", &"hips"],
		[&"lower_leg_r", &"lower_leg_l", &""],
	]
	var hits := 0
	var pair_hits := {}
	var tol_sq := (0.68 * S) * (0.68 * S)
	var hinge_r_sq := (1.6 * S) * (1.6 * S)
	for chk: Array in checks:
		var ba: StringName = chk[0]
		var bb: StringName = chk[1]
		if not bone_pts.has(ba) or not bone_pts.has(bb):
			continue
		var pa: PackedVector3Array = bone_pts[ba]
		var pb: PackedVector3Array = bone_pts[bb]
		var hinge_bone: StringName = chk[2]
		var use_hinge := hinge_bone != &""
		var hinge_pos := _rig_local_xform(rig, hinge_bone).origin if use_hinge else Vector3.ZERO
		var grid := {}
		for q in pb:
			var key := Vector3i(floori(q.x / S), floori(q.y / S), floori(q.z / S))
			if not grid.has(key):
				grid[key] = [q]
			else:
				(grid[key] as Array).append(q)
		var local_hits := 0
		for pt in pa:
			if use_hinge and pt.distance_squared_to(hinge_pos) < hinge_r_sq:
				continue
			var ck := Vector3i(floori(pt.x / S), floori(pt.y / S), floori(pt.z / S))
			var clipped := false
			for dx in range(-1, 2):
				if clipped:
					break
				for dy in range(-1, 2):
					if clipped:
						break
					for dz in range(-1, 2):
						var nk := ck + Vector3i(dx, dy, dz)
						if not grid.has(nk):
							continue
						for q: Vector3 in grid[nk]:
							if pt.distance_squared_to(q) < tol_sq:
								clipped = true
								break
						if clipped:
							break
			if clipped:
				hits += 1
				local_hits += 1
		if local_hits > 0:
			pair_hits["%s/%s" % [ba, bb]] = local_hits
	return {total = hits, pairs = pair_hits}


static func _measure_held_clipping(rig: VoxelRig, rd: Dictionary) -> int:
	var held_d: Dictionary = rd.get("held", {})
	if held_d.is_empty():
		return 0
	var hv: VoxelVolume = held_d.volume
	var hoff: Vector3 = held_d.offset
	var hsz := hv.get_size()
	var hdata := hv.get_data()
	var hplane := hsz.x * hsz.z
	var sock_node: Node3D = rig.sockets[&"weapon_r"]
	var sxform := _node_rig_xform(rig, sock_node)
	var hpts := PackedVector3Array()
	for y in hsz.y:
		var yoff := y * hplane
		for z in hsz.z:
			var zoff := yoff + z * hsz.x
			for x in hsz.x:
				if hdata[zoff + x] == 0:
					continue
				hpts.append(sxform * ((Vector3(x + 0.5, y + 0.5, z + 0.5) + hoff) * S))

	var body_pts := PackedVector3Array()
	for bn: StringName in [&"hips", &"torso", &"upper_leg_r", &"lower_leg_r", &"hand_r"]:
		if not rd.parts.has(bn):
			continue
		var p: Dictionary = rd.parts[bn]
		var vol: VoxelVolume = p.volume
		var off: Vector3 = p.offset
		var sz := vol.get_size()
		var data := vol.get_data()
		var plane := sz.x * sz.z
		var xform := _rig_local_xform(rig, bn)
		for y in sz.y:
			var yoff := y * plane
			for z in sz.z:
				var zoff := yoff + z * sz.x
				for x in sz.x:
					if data[zoff + x] == 0:
						continue
					body_pts.append(xform * ((Vector3(x + 0.5, y + 0.5, z + 0.5) + off) * S))

	var tol_sq := (0.68 * S) * (0.68 * S)
	var hits := 0
	for hp in hpts:
		for bp in body_pts:
			if hp.distance_squared_to(bp) < tol_sq:
				hits += 1
				break
	return hits


static func _rig_min_y_vox(rig: VoxelRig, rd: Dictionary) -> float:
	var min_y := 999.0
	for bn: StringName in rd.parts:
		min_y = minf(min_y, _bone_min_y_vox(rig, rd, bn))
	return min_y


static func _bone_min_y_vox(rig: VoxelRig, rd: Dictionary, bn: StringName) -> float:
	if not rd.parts.has(bn):
		return 999.0
	var p: Dictionary = rd.parts[bn]
	var vol: VoxelVolume = p.volume
	var off: Vector3 = p.offset
	var sz := vol.get_size()
	var data := vol.get_data()
	var plane := sz.x * sz.z
	var xform := _rig_local_xform(rig, bn)
	var min_y := 999.0
	for y in sz.y:
		var yoff := y * plane
		for z in sz.z:
			var zoff := yoff + z * sz.x
			for x in sz.x:
				if data[zoff + x] == 0:
					continue
				# Check bottom face of voxel (local y + 0.0 -> world y) conservatively via all 8 corners.
				for cy in [0.0, 1.0]:
					for cz in [0.0, 1.0]:
						var wp := xform * ((Vector3(x + 0.5, y + cy, z + cz) + off) * S)
						min_y = minf(min_y, wp.y / S)
	return min_y


## Count body/leg voxel centers strictly inside the solid SCALE.md bench box [y in (0, seat_h - 0.15), z in (z0, z1)].
static func _measure_bench_penetration(rig: VoxelRig, rd: Dictionary, seat_h: float, z0: float, z1: float) -> int:
	var pen := 0
	for bn: StringName in rd.parts:
		var p: Dictionary = rd.parts[bn]
		var vol: VoxelVolume = p.volume
		var off: Vector3 = p.offset
		var sz := vol.get_size()
		var data := vol.get_data()
		var plane := sz.x * sz.z
		var xform := _rig_local_xform(rig, bn)
		for y in sz.y:
			var yoff := y * plane
			for z in sz.z:
				var zoff := yoff + z * sz.x
				for x in sz.x:
					if data[zoff + x] == 0:
						continue
					var wp := (xform * ((Vector3(x + 0.5, y + 0.5, z + 0.5) + off) * S)) / S
					if wp.y > 0.1 and wp.y < seat_h - 0.15 and wp.z > z0 + 0.1 and wp.z < z1 - 0.1:
						pen += 1
	return pen


static func _rig_local_xform(rig: VoxelRig, bone: StringName) -> Transform3D:
	return _node_rig_xform(rig, rig.bones[bone] as Node3D)


static func _node_rig_xform(rig: VoxelRig, n: Node3D) -> Transform3D:
	var t := n.transform
	var cur := n.get_parent()
	while cur != null and cur != rig:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t


# ------------------------------------------------------------------ G7: Multiplayer & Determinism static lint

func _gate_multiplayer_lint() -> void:
	var dir := "res://villagers/"
	var violations: PackedStringArray = []
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".gd"):
			continue
		var txt := FileAccess.get_file_as_string(dir + f)
		for v in _lint_source(f, txt):
			violations.append(v)

	# Negative control: synthetic bad source containing ALL banned patterns.
	var neg_src := "\n".join([
		"var a = randf()",
		"var b = get_node('/root/Player')",
		"var c = RandomNumberGenerator.new()",
		"var d = get_tree().get_first_node_in_group('player')",
		"var e = hash(123)",
		"var f = Time.get_ticks_msec()",
	])
	var neg_v := _lint_source("neg.gd", neg_src)
	var ok := violations.is_empty()
	var neg_ok := neg_v.size() >= 6
	_record("G7_mp_det_lint", ok,
		"villagers/*.gd violations=%d %s" % [violations.size(), ", ".join(violations)],
		neg_ok, "synthetic bad file -> %d/6 banned patterns caught" % neg_v.size())


static func _lint_source(fname: String, txt: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var bad_patterns := [
		"randf(", "randi(", "randf_range(", "randi_range(", "randomize(",
		"RandomNumberGenerator", "/root/Player", "Player.instance",
		"get_nodes_in_group(\"player\"", "get_nodes_in_group('player'", "get_nodes_in_group(&\"player\"",
		"get_first_node_in_group(\"player\"", "get_first_node_in_group('player'", "get_first_node_in_group(&\"player\"",
		".hash(", " hash(", "=hash(", "(hash(",
		"Time.get_ticks_", "OS.get_ticks_",
	]
	var lines := txt.split("\n")
	for i in lines.size():
		var code := lines[i].split("#")[0]
		for pat: String in bad_patterns:
			if code.contains(pat):
				out.append("%s:%d(%s)" % [fname, i + 1, pat.strip_edges()])
	return out


# ------------------------------------------------------------------ G8: Input hardening, culture guard, gore & variety contract

func _gate_input_contract_safety() -> void:
	var errs := 0
	var notes: PackedStringArray = []

	# 1) Non-people / `_`-prefixed culture files must fall back cleanly to hearthfolk (zero crashes).
	for bad_c in ["goblin_warren", "_shared", "_index", "_eras", "_myth", "_observances", "_religion", "_settlement_identity", "", "nonexistent", null]:
		var resolved := CultureDress.resolve_id(bad_c)
		if resolved != &"hearthfolk":
			errs += 1
			notes.append("resolve_id(%s)=%s" % [str(bad_c), resolved])
		var lk := NpcAssembler.look_for({person_seed = 123, culture = bad_c})
		if lk.recipe.culture != &"hearthfolk":
			errs += 1
			notes.append("look_for culture(%s)=%s" % [str(bad_c), lk.recipe.culture])

	# 2) All-null person & ctx fields must produce valid look & spawn with 0 script errors.
	var null_look := NpcAssembler.look_for(
		{person_seed = null, lineage_seed = null, culture = null, sex = null, age_band = null,
		 role = null, wealth = null, traits = null, wounds = null, condition = null, epithets = null},
		{culture = null, wealth = null, variety = null, gore = null, policies = null})
	if null_look.recipe.is_empty() or _solid_count(NpcAssembler.build_volume(null_look).volume) < 50:
		errs += 1
		notes.append("null person failed")

	# 3) JSON float condition=1.0 must equal condition=1 (not 255!), while 0.5 -> 128.
	var c1 := int(NpcAssembler.look_for({person_seed = 7, condition = 1}).recipe.condition)
	var c1f := int(NpcAssembler.look_for({person_seed = 7, condition = 1.0}).recipe.condition)
	var chalf := int(NpcAssembler.look_for({person_seed = 7, condition = 0.5}).recipe.condition)
	if c1 != 1 or c1f != 1 or chalf != 128:
		errs += 1
		notes.append("cond(1)=%d cond(1.0)=%d cond(0.5)=%d" % [c1, c1f, chalf])

	# 4) gore == "off" must suppress all violent/mutilating wounds; gore == "low" shows them (negctl).
	var g_off := NpcAssembler.look_for({person_seed = 42, age_band = "adult", wounds = 0xFFFF}, {gore = "off"})
	var g_low := NpcAssembler.look_for({person_seed = 42, age_band = "adult", wounds = 0xFFFF}, {gore = "low"})
	var violent_keys := [&"scar", &"eyepatch", &"milky_eye", &"torn_ear", &"lost_fingers", &"burn", &"frostbite", &"chest_scar", &"lost_teeth", &"brand", &"lost_hand", &"hook"]
	var off_leaks := 0
	var low_active := 0
	for vk: StringName in violent_keys:
		if bool(g_off.feature(vk, false)):
			off_leaks += 1
			notes.append("gore=off leaked %s" % vk)
		if bool(g_low.feature(vk, false)):
			low_active += 1
	if off_leaks > 0:
		errs += 1

	# 5) variety == 0.0 produces 1 canonical hash across 20 seeds; variety == 1.0 produces >= 15 unique hashes.
	var v0_hashes := {}
	var v1_hashes := {}
	for s in range(1, 21):
		var spec := {person_seed = s, lineage_seed = 100, culture = "hearthfolk", sex = "m", age_band = "adult", role = "farmer", wealth = "common"}
		v0_hashes[int(NpcAssembler.build_volume(NpcAssembler.look_for(spec, {variety = 0.0})).hash)] = 1
		v1_hashes[int(NpcAssembler.build_volume(NpcAssembler.look_for(spec, {variety = 1.0})).hash)] = 1
	if v0_hashes.size() != 1 or v1_hashes.size() < 15:
		errs += 1
		notes.append("variety uniq: v0=%d v1=%d" % [v0_hashes.size(), v1_hashes.size()])

	# 6) Noble wealth metadata consistency & concussion bandage hat cleanup.
	var nb := NpcAssembler.look_for({person_seed = 99, role = "noble", wealth = "poor"})
	if nb.recipe.wealth != &"wealthy":
		errs += 1
		notes.append("noble recipe.wealth=%s != wealthy" % nb.recipe.wealth)
	var conc := NpcAssembler.look_for({person_seed = 1032, culture = "wellfolk", sex = "f", role = "scholar", wealth = "wealthy", wounds = (1 << 8)})
	if StringName(String(conc.acc(&"hat", &""))) != &"" or conc.slots.has(&"hat") or conc.slots.has(&"veil") or bool(conc.acc(&"veil", false)):
		errs += 1
		notes.append("concussion left stale hat/veil metadata")

	if not notes.is_empty():
		for n in notes:
			print("  G8 ISSUE: ", n)

	var ok := errs == 0 and CultureDress.people_cultures().size() == 10
	var neg_ok := low_active >= 8 and v1_hashes.size() >= 15
	_record("G8_input_contract_safety", ok,
		"non-people=11/11 fallback, null_ok, cond(1.0)=%d, gore_off_leaks=%d, var0=%d/20 uniq, noble_w=%s, cultures=%d" % [
			c1f, off_leaks, v0_hashes.size(), nb.recipe.wealth, CultureDress.people_cultures().size()],
		neg_ok, "gore=low active=%d/12; var1=%d/20 uniq" % [low_active, v1_hashes.size()])


# ------------------------------------------------------------------ Utilities & Helpers

func _all_test_people(include_wide_sweep: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append_array(VillagerRosters.roster_48())
	for fam: Dictionary in VillagerRosters.roster_families():
		for p: Dictionary in fam.family:
			out.append(p)
		for p: Dictionary in fam.strangers:
			out.append(p)
	var cultures := CultureDress.people_cultures()
	var roles := [&"farmer", &"smith", &"baker", &"merchant", &"guard", &"priest", &"healer", &"miner", &"hunter", &"fisher", &"woodcutter", &"bard", &"scholar", &"noble", &"executioner", &"beggar"]
	for i in 60:
		var age := NpcAssembler.AGE_BANDS[i % 4]
		out.append({
			person_seed = 9000 + i * 17,
			lineage_seed = 6000 + (i / 3) * 19,
			culture = cultures[i % cultures.size()],
			sex = "m" if (i % 2 == 0) else "f",
			age_band = age,
			role = roles[i % roles.size()],
			wealth = NpcAssembler.WEALTH_TIERS[(i / 2) % 4],
			wounds = (1 << (i % 16)) if (i % 3 == 0) else 0,
			condition = 255 - (i % 5) * 45,
			deeds = i % 4,
		})
	if include_wide_sweep:
		# Explicit regression seeds for C1 (exec_hood + long nose, bow_case + tabard + tw13) + 500 combinatorial stress cases.
		out.append({person_seed = 205809, lineage_seed = 101271, culture = "wellfolk", sex = "m", age_band = "adult", role = "executioner", wealth = "common"})
		out.append({person_seed = 370333, lineage_seed = 130117, culture = "wellfolk", sex = "m", age_band = "youth", role = "executioner", wealth = "poor"})
		out.append({person_seed = 241033, lineage_seed = 118573, culture = "steppe_riders", sex = "m", age_band = "adult", role = "guard", wealth = "common"})
		var all_roles := [&"farmer", &"smith", &"artisan", &"baker", &"innkeeper", &"merchant", &"guard", &"priest",
			&"healer", &"miner", &"hunter", &"fisher", &"woodcutter", &"bard", &"scholar", &"official",
			&"noble", &"ruler", &"beggar", &"executioner", &"herder", &"commoner"]
		for i in 500:
			out.append({
				person_seed = 200001 + i * 257,
				lineage_seed = 100003 + i * 131,
				culture = cultures[i % cultures.size()],
				sex = "m" if ((i / 2) % 2 == 0) else "f",
				age_band = NpcAssembler.AGE_BANDS[(i / 5) % 4],
				role = all_roles[i % all_roles.size()],
				wealth = NpcAssembler.WEALTH_TIERS[(i / 3) % 4],
				wounds = 0xFFFF if (i % 25 == 0) else ((1 << (i % 16)) if (i % 4 == 0) else 0),
				condition = 255 if (i % 3 != 0) else 80,
				deeds = i % 4,
			})
	return out


static func _build_id_to_group(pal: VillagerPalette) -> Dictionary:
	var m := {}
	for gn: StringName in pal.groups:
		for pid in pal.groups[gn]:
			m[int(pid)] = gn
	return m


static func _used_palette_groups(v: VoxelVolume, id_to_group: Dictionary) -> Dictionary:
	var out := {}
	for b in v.get_data():
		var pid := int(b)
		if pid != 0 and id_to_group.has(pid):
			out[id_to_group[pid]] = true
	return out


static func _ramp_is_monotonic(pal: VillagerPalette, ids: Array) -> bool:
	for i in range(1, ids.size()):
		var prev_l := pal.color_of(int(ids[i - 1])).get_luminance()
		var cur_l := pal.color_of(int(ids[i])).get_luminance()
		if cur_l > prev_l + 0.001:
			return false
	return true


static func _check_palette_monotonicity(pal: VillagerPalette) -> int:
	var errs := 0
	for gn: StringName in pal.groups:
		if gn in VillagerPalette.NON_RAMP_GROUPS:
			continue
		var ids: Array = pal.groups[gn]
		if ids.size() <= 1:
			continue
		if not _ramp_is_monotonic(pal, ids):
			errs += 1
			print("  G2 PALETTE NON-MONOTONIC: ", gn)
	return errs


static func _is_wall_eyed(b: VillagerBodyBuilder, look: NpcLook, pal: VillagerPalette) -> bool:
	var eg: Array = pal.groups.get(StringName(String(look.slot(&"eye"))), pal.groups[&"eye"])
	if eg.size() < 2:
		return false
	var iris := int(eg[0])
	var white := int(eg[1])
	var r_out := b._at(b.cx - 2, b.h0 + 3, 6)
	var r_in := b._at(b.cx - 1, b.h0 + 3, 6)
	var l_in := b._at(b.cx + 1, b.h0 + 3, 6)
	var l_out := b._at(b.cx + 2, b.h0 + 3, 6)
	return (r_in == white and r_out == iris) or (l_in == white and l_out == iris)


static func _check_wound_hygiene(pal: VillagerPalette) -> int:
	var errs := 0
	# 1) Executioner + 0xFFFF must not paint scars/teeth/eyepatch onto black mask.
	var ex_look := NpcAssembler.look_for({person_seed = 777, culture = "imperial", sex = "m", age_band = "adult", role = "executioner", wounds = 0xFFFF})
	if bool(ex_look.feature(&"scar", false)) or bool(ex_look.feature(&"eyepatch", false)) or bool(ex_look.feature(&"lost_teeth", false)):
		errs += 1
	# 2) Torn ear under a hood must not punch an open hole in the hood side wall.
	var hd_look := NpcAssembler.look_for({person_seed = 1042, culture = "hedgefolk", sex = "m", age_band = "adult", role = "priest", wounds = (1 << 3)})
	var hd_built := NpcAssembler.build_volume(hd_look)
	var hdb: VillagerBodyBuilder = hd_built.builder
	if StringName(String(hd_look.acc(&"hat", &""))) in [&"hood", &"pointed_hood"] and hdb._at(hdb.cx + 4, hdb.h0 + 3, 4) == 0:
		errs += 1
	# 3) Spectacles + eyepatch must preserve the black eyepatch voxel at (cx + 1, h0 + 3, 7).
	var sp_look := NpcAssembler.look_for({person_seed = 1014, culture = "imperial", sex = "m", age_band = "adult", role = "scholar", wealth = "wealthy", wounds = (1 << 1)})
	sp_look.face[&"eyepatch"] = true
	sp_look.face.erase(&"milky_eye")
	var sp_b: VillagerBodyBuilder = NpcAssembler.build_volume(sp_look).builder
	if sp_b._at(sp_b.cx + 1, sp_b.h0 + 3, 7) != int(pal.groups[&"black"][0]):
		errs += 1
	# 4) Brand + soot must preserve the tar brand voxel at (cx - 2, h0 + 2, 6).
	var br_look := NpcAssembler.look_for({person_seed = 1045, culture = "forgefolk", sex = "m", age_band = "adult", role = "smith", wounds = (1 << 14)})
	var br_b: VillagerBodyBuilder = NpcAssembler.build_volume(br_look).builder
	if br_b._at(br_b.cx - 2, br_b.h0 + 2, 6) != int(pal.groups[&"tar"][0]):
		errs += 1
	return errs


static func _solid_count(v: VoxelVolume) -> int:
	var d := v.get_data()
	var n := 0
	for b in d:
		if b != 0:
			n += 1
	return n


## Solid voxels not 6-connected to the lowest solid voxel (0 = one connected piece).
static func _detached_count(v: VoxelVolume) -> int:
	var sz := v.get_size()
	var d := v.get_data()
	var plane := sz.x * sz.z
	var start := -1
	var solid := 0
	for i in d.size():
		if d[i] != 0:
			solid += 1
			if start < 0:
				start = i
	if solid == 0:
		return 0
	var seen := PackedByteArray()
	seen.resize(d.size())
	var stack := PackedInt32Array([start])
	seen[start] = 1
	var reached := 0
	var dirs: Array[Vector3i] = [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
	while not stack.is_empty():
		var i := stack[stack.size() - 1]
		stack.resize(stack.size() - 1)
		reached += 1
		var x := i % sz.x
		var z := (i / sz.x) % sz.z
		var y := i / plane
		for n: Vector3i in dirs:
			var nx := x + n.x
			var ny := y + n.y
			var nz := z + n.z
			if nx < 0 or ny < 0 or nz < 0 or nx >= sz.x or ny >= sz.y or nz >= sz.z:
				continue
			var j := nx + sz.x * (nz + sz.z * ny)
			if d[j] != 0 and seen[j] == 0:
				seen[j] = 1
				stack.append(j)
	return solid - reached
