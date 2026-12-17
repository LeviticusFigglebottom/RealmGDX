class_name HamletResidents
extends RefCounted
## Populates a stamped Chronicle hamlet with its deterministic households and Chronicle notable persons
## using Track VILLAGERS (`NpcAssembler`).
##
## Design & invariants:
##   - Every occupied Chronicle dwelling (`owner != 0`, standing/rebuilt, not abandoned) produces a family
##     whose members ALL share `lineage_seed = owner` (the 64-bit Chronicle Household EntityId) so families
##     visibly resemble each other (`family_distance` strictly closer within families than between strangers).
##   - Surviving households across two histories of the same settlement (CTL vs IGN fire) keep the EXACT same
##     Chronicle `owner` IDs and `person_seed`s, while fire survivors reflect post-fire wear / scars.
##   - Living Chronicle notables with `residence == settlement_id` (from `SiteSource.from_chronicle`) are
##     included with their exact Chronicle `id`, `name`, `role`, `age`, and 8-trait vector.
##   - Pure deterministic function of `(hamlet, opts)`: zero singletons, zero unseeded global RNG.

const WEALTH_NAMES := [&"poor", &"common", &"wealthy", &"noble"]
const COTTAGE_ROLES := [&"farmer", &"baker", &"artisan", &"woodcutter", &"hunter", &"healer", &"bard", &"fisher"]
const SPOUSE_ROLES := [&"baker", &"artisan", &"farmer", &"healer", &"merchant"]
const FEMALE_HINTS := ["thora", "brana", "maud", "aelf", "alda", "astrid", "bryn", "dora", "edda", "elena",
		"freya", "gwen", "helga", "hilda", "ingrid", "mira", "nora", "olga", "runa", "signe", "vera"]
const WOUND_BURN_SCARS := 1 << 9


class _ResDraw extends RefCounted:
	var _seed: int
	var _stream: int

	func _init(entity_seed: int, stream: int = RealmRng.STREAM_CNT_NPC_LOOK) -> void:
		_seed = entity_seed
		_stream = stream

	func chance(stream_name: StringName, p: float, n := 0) -> bool:
		return RealmRng.draw_chance(0, _seed, _stream, RealmRng.hash_string(String(stream_name)), n, p)

	func pick(stream_name: StringName, items: Array, n := 0) -> Variant:
		return RealmRng.pick_from(items, 0, _seed, _stream, RealmRng.hash_string(String(stream_name)), n)


static func populate(hamlet: Dictionary, opts := {}) -> Dictionary:
	var site: Dictionary = hamlet.get("site", {})
	var placed: Array = hamlet.get("placed", [])
	var raw_bldgs: Array = site.get("buildings", [])
	var site_cult_sn: StringName = CultureDress.resolve_id(String(HamletPlanAdapter.culture_id(site.get("culture", 0))))
	# The scene may name the settlement's people (opts.culture: the culture the session, the talk and the HUD use, the
	# valley's own people). Then every household without its own authored culture string is of that people, so the
	# hamlet's residents dress from the same culture data as the valley's (data/cultures/<id>.json dress tiers).
	var people_override := String(opts.get("culture", "")).strip_edges()
	if people_override != "":
		site_cult_sn = CultureDress.resolve_id(people_override)
	var site_biome := StringName(String(site.get("biome", "temperate_meadow")))
	var site_wealth := clampi(int(site.get("wealth_tier", 1)), 0, 3)
	var gore_mode := String(opts.get("gore", "low"))
	var variety := float(opts.get("variety", 1.0))

	# 1. Identify occupied standing/rebuilt dwellings with Chronicle household owners.
	var occupied: Array[Dictionary] = []
	for i in placed.size():
		var rec: Dictionary = placed[i]
		var btype := String(rec.get("type", ""))
		if btype in ["well", "wayside_shrine", "barn"]:
			continue
		var st: Dictionary = rec.get("state", {})
		var kind: StringName = st.get("kind", &"standing")
		if kind in [&"ruin", &"cleared"] or bool(st.get("abandoned", false)):
			continue
		if rec.get("info", {}).is_empty():
			continue
		var raw_b: Dictionary = raw_bldgs[i] if i < raw_bldgs.size() else {}
		var owner_id := int(raw_b.get("owner", 0))
		if owner_id == 0:
			# Fallback for synthetic test descriptors without Chronicle household IDs.
			owner_id = (2 << 56) | (1000 + int(rec.slot))
		var bed_cap := _building_bed_capacity(rec)
		var has_usable_upper := (rec.info.get("floors", []) as Array).size() >= 2 and not (rec.info.get("stair_links", []) as Array).is_empty()
		occupied.append({
			rec = rec,
			raw = raw_b,
			slot = int(rec.slot),
			owner_id = owner_id,
			rebuilt = (kind == &"rebuilt" or bool(st.get("scorched", false))),
			storeys = 2 if has_usable_upper else 1,
			bed_cap = bed_cap,
		})
	occupied.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.slot) < int(b.slot))

	# 2. Gather living Chronicle notable persons residing in this settlement (safe when "notables" absent!).
	var raw_notables: Array = []
	var site_notables: Variant = site.get("notables", [])
	if site_notables is Array:
		for np: Variant in site_notables:
			if np is Dictionary:
				raw_notables.append(np)
	raw_notables.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("id", 0)) < int(b.get("id", 0)))

	# 3. Determine family sizes to match Chronicle `site.population` (each occupied household gets >= 2 kin,
	#    respecting actual built bed capacity so every occupied dwelling has bed_cap >= resident_count!).
	var target_pop := int(site.get("population", occupied.size() * 3))
	var hh_target := maxi(occupied.size() * 2, target_pop - raw_notables.size())
	var hh_sizes: Array[int] = []
	var assigned_per_slot := {}
	var next_member_idx := {}
	if not occupied.is_empty():
		hh_sizes.resize(occupied.size())
		var base_sz := maxi(2, hh_target / occupied.size())
		var rem := maxi(0, hh_target - base_sz * occupied.size())
		for i in occupied.size():
			var cap := maxi(2, int(occupied[i].bed_cap))
			var sz_i := mini(base_sz, cap)
			hh_sizes[i] = sz_i
			rem += base_sz - sz_i
		# Assign extra members deterministically to dwellings with the most remaining bed spare capacity first.
		var order: Array[int] = []
		for i in occupied.size():
			order.append(i)
		order.sort_custom(func(a: int, b: int) -> bool:
			var ca := int(occupied[a].bed_cap) - hh_sizes[a]
			var cb := int(occupied[b].bed_cap) - hh_sizes[b]
			if ca != cb:
				return ca > cb
			var sa := int(occupied[a].storeys)
			var sb := int(occupied[b].storeys)
			if sa != sb:
				return sa > sb
			return int(occupied[a].owner_id) < int(occupied[b].owner_id))
		var guard := 0
		while rem > 0 and guard < 256:
			guard += 1
			var placed_any := false
			for idx_o: int in order:
				if rem <= 0:
					break
				if hh_sizes[idx_o] < int(occupied[idx_o].bed_cap):
					hh_sizes[idx_o] += 1
					rem -= 1
					placed_any = true
			if not placed_any:
				# Fallback if Chronicle target_pop exceeds total built beds: distribute evenly.
				hh_sizes[order[guard % order.size()]] += 1
				rem -= 1
		for i in occupied.size():
			var sl := int(occupied[i].slot)
			assigned_per_slot[sl] = hh_sizes[i]
			next_member_idx[sl] = hh_sizes[i]

	var residents: Array[Dictionary] = []
	var families: Array[Dictionary] = []
	var notables: Array[Dictionary] = []

	# 4. Materialize every household family via NpcAssembler (shared lineage_seed = Chronicle household EntityId!).
	for hi in occupied.size():
		var occ: Dictionary = occupied[hi]
		var rec: Dictionary = occ.rec
		var raw_b: Dictionary = occ.raw
		var plan: BuildingPlan = rec.plan
		var hh_id: int = int(occ.owner_id)
		var hrng := _ResDraw.new(hh_id)
		var sc_raw: Variant = raw_b.get("style_culture", site.get("culture", 0))
		var b_cult := CultureDress.resolve_id(String(HamletPlanAdapter.culture_id(sc_raw)))
		if people_override != "" and not (raw_b.get("style_culture", null) is String):
			b_cult = site_cult_sn
		var b_wealth := clampi(CottageGrammar.plan_wealth(plan) if plan != null else site_wealth, 0, 3)
		var wealth_sn: StringName = WEALTH_NAMES[b_wealth]
		var head_role := _household_role(rec, plan, hrng, site_biome)
		var head_sex := &"m" if hrng.chance(&"head_sex", 0.55) else &"f"
		var head_is_elder := hrng.chance(&"head_elder", 0.16)
		var spouse_sex := &"f" if head_sex == &"m" else &"m"
		var n_mem := hh_sizes[hi]
		var fam_members: Array[Dictionary] = []
		var is_rebuilt := bool(occ.rebuilt)
		var has_upper := int(occ.storeys) >= 2

		for mi in n_mem:
			var pseed := _person_seed(hh_id, mi + 1)
			var mrng := _ResDraw.new(pseed)
			var age_band: StringName
			var sex: StringName
			var role: StringName
			var kin_label: String
			if mi == 0:
				age_band = &"elder" if head_is_elder else &"adult"
				sex = head_sex
				role = head_role
				kin_label = "head"
			elif mi == 1:
				age_band = &"elder" if (head_is_elder and hrng.chance(&"sp_elder", 0.6)) else &"adult"
				sex = spouse_sex
				role = _spouse_role(head_role, mrng)
				kin_label = "spouse"
			elif mi == 2:
				age_band = &"youth" if mrng.chance(&"m2_youth", 0.55) else &"child"
				sex = &"m" if mrng.chance(&"m2_sex", 0.5) else &"f"
				role = head_role if age_band == &"youth" else &"commoner"
				kin_label = "youth" if age_band == &"youth" else "child"
			elif mi == 3:
				age_band = &"child" if mrng.chance(&"m3_child", 0.72) else &"elder"
				sex = &"m" if mrng.chance(&"m3_sex", 0.5) else &"f"
				role = &"commoner" if age_band == &"child" else head_role
				kin_label = "child" if age_band == &"child" else "elder"
			else:
				age_band = &"child"
				sex = &"m" if mrng.chance(&"mk_sex", 0.5) else &"f"
				role = &"commoner"
				kin_label = "child"

			# Fire survivors in rebuilt dwellings carry realistic weathered clothing & occasional adult burn scar.
			var cond_val := 180 if is_rebuilt else (245 if b_wealth >= 2 else 220)
			var wounds := 0
			if is_rebuilt and age_band != &"child" and mi == 0 and mrng.chance(&"fire_scar", 0.65):
				wounds |= WOUND_BURN_SCARS

			var person := {
				person_seed = pseed,
				lineage_seed = hh_id,
				culture = b_cult,
				sex = sex,
				age_band = age_band,
				role = role,
				wealth = wealth_sn,
				wounds = wounds,
				condition = cond_val,
			}
			var ctx := {culture = b_cult, wealth = wealth_sn, variety = variety, gore = gore_mode}
			var look := NpcAssembler.look_for(person, ctx)
			var built := NpcAssembler.build_volume(look)
			var look_dict := look.to_dict()
			var look_json := JSON.stringify(look_dict)
			# Assign at least member 0 (or 1) to the upper floor of every multi-storey house so stairs are used daily!
			var home_floor := 1 if (has_upper and (mi == 0 or mi == 2)) else 0
			var entry := {
				resident_id = "hh%d_m%d" % [hh_id & 0xFFFFFFFF, mi],
				name = "House %d %s" % [occ.slot, kin_label.capitalize()],
				is_notable = false,
				household_id = hh_id,
				family_index = hi,
				member_index = mi,
				kin_label = kin_label,
				home_slot = int(occ.slot),
				home_floor = home_floor,
				culture = b_cult,
				role = role,
				age_band = age_band,
				sex = sex,
				wealth = wealth_sn,
				person = person,
				look = look,
				look_dict = look_dict,
				look_json = look_json,
				voxel_hash = int(built.hash),
				height_vox = int(look.body.get("height_vox", 26)),
				width_vox = int(look.body.get("width_vox", 11)),
				detached = int(_count_detached_fast(built.volume)),
			}
			residents.append(entry)
			fam_members.append(entry)

		families.append({
			household_id = hh_id,
			slot = int(occ.slot),
			culture = b_cult,
			rebuilt = is_rebuilt,
			members = fam_members,
		})

	# 5. Materialize living Chronicle notables (exact Chronicle id, name, role, age, traits).
	#    Home each notable in an occupied dwelling with spare bed capacity (unique member_index so they NEVER
	#    collide with household kin!), or on all-abandoned ghost towns pick a real standing slot instead of hardcoded 1.
	var fallback_slot := 0
	for rec: Dictionary in placed:
		var st_f: Dictionary = rec.get("state", {})
		if st_f.get("kind", &"standing") != &"cleared" and not rec.get("info", {}).is_empty():
			if String(rec.get("type", "")) in ["wayside_shrine", "cottage", "farmstead", "longhouse", "townhouse", "well"]:
				fallback_slot = int(rec.slot)
				if String(rec.get("type", "")) != "well":
					break
	for ni in raw_notables.size():
		var np: Dictionary = raw_notables[ni]
		var pid := int(np.get("id", 90000 + ni))
		var pname := String(np.get("name", "Notable %d" % ni))
		var prole := StringName(String(np.get("role", "commoner")).to_lower())
		var page := int(np.get("age", 35))
		var age_band := _age_band(page)
		var psex := _guess_sex(pname, pid)
		var pwealth: StringName = WEALTH_NAMES[clampi(site_wealth + (1 if prole in [&"priest", &"noble", &"official"] else 0), 0, 3)]
		var home_slot := fallback_slot
		var home_storeys := 1
		if not occupied.is_empty():
			var best_oi := -1
			var best_spare := -999
			for oi in occupied.size():
				var osl := int(occupied[oi].slot)
				var spare := int(occupied[oi].bed_cap) - int(assigned_per_slot.get(osl, 0))
				var cand_score := spare * 10 + (int(occupied[oi].storeys) * 2)
				if best_oi < 0 or cand_score > best_spare:
					best_spare = cand_score
					best_oi = oi
			home_slot = int(occupied[best_oi].slot)
			home_storeys = int(occupied[best_oi].storeys)
		var m_idx := int(next_member_idx.get(home_slot, ni))
		next_member_idx[home_slot] = m_idx + 1
		assigned_per_slot[home_slot] = int(assigned_per_slot.get(home_slot, 0)) + 1
		var person := {
			person_seed = pid,
			lineage_seed = pid,
			culture = site_cult_sn,
			sex = psex,
			age_band = age_band,
			role = prole,
			wealth = pwealth,
			traits = np.get("traits", []),
			wounds = 0,
			condition = 235 if site_wealth >= 2 else 195,
		}
		var ctx := {culture = site_cult_sn, wealth = pwealth, variety = variety, gore = gore_mode}
		var look := NpcAssembler.look_for(person, ctx)
		var built := NpcAssembler.build_volume(look)
		var look_dict := look.to_dict()
		var look_json := JSON.stringify(look_dict)
		var entry := {
			resident_id = "notable_%d" % pid,
			chronicle_id = pid,
			name = pname,
			is_notable = true,
			household_id = 0,
			family_index = -1,
			member_index = m_idx,
			kin_label = "notable",
			home_slot = home_slot,
			home_floor = 1 if (home_storeys >= 2 and (m_idx % 2 == 1)) else 0,
			culture = site_cult_sn,
			role = prole,
			age_band = age_band,
			sex = psex,
			wealth = pwealth,
			person = person,
			look = look,
			look_dict = look_dict,
			look_json = look_json,
			voxel_hash = int(built.hash),
			height_vox = int(look.body.get("height_vox", 26)),
			width_vox = int(look.body.get("width_vox", 11)),
			detached = int(_count_detached_fast(built.volume)),
		}
		residents.append(entry)
		notables.append(entry)

	# 6. Compute family resemblance & distinctness metrics across the hamlet's actual residents.
	var stats := _compute_stats(residents, families, notables)
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	for r: Dictionary in residents:
		hc.update(("%s|%d|%d|%s\n" % [r.resident_id, int(r.home_slot), int(r.voxel_hash), String(r.look_json)]).to_utf8_buffer())
	var digest := hc.finish()
	var h64 := digest.decode_s64(0)

	return {
		residents = residents,
		families = families,
		notables = notables,
		culture = site_cult_sn,
		hash = h64,
		sha256 = digest.hex_encode(),
		stats = stats,
	}


## Spawn one resident's rigged VoxelRig into a 3D scene using NpcAssembler.spawn().
static func spawn_resident(res_entry: Dictionary, parent: Node, world_pos: Vector3, yaw := 0.0,
		opts := {}) -> Node3D:
	var rig := NpcAssembler.spawn(res_entry.look, parent, opts)
	rig.name = String(res_entry.resident_id)
	rig.position = world_pos
	rig.rotation.y = yaw
	return rig


## Spawn one physical resident (HamletNpcActor / CharacterBody3D on ACTOR_LAYER) with schedule walking + N1 make-way.
static func spawn_physical_resident(world: HamletWorld, res_entry: Dictionary, schedule_plan: Dictionary,
		parent: Node, style: RigStyle, mat: Material, glow: Material, day_t := 0.22,
		day_rate := 0.0) -> HamletNpcActor:
	var actor := HamletNpcActor.new()
	parent.add_child(actor)
	actor.configure_resident(world, res_entry, schedule_plan, style, mat, glow, day_t, day_rate)
	if world != null:
		world.add_npc_body(actor)
	return actor


static func _person_seed(hh_id: int, member_ordinal: int) -> int:
	var key := "realm_hh:%d:m:%d" % [hh_id, member_ordinal]
	return HamletRealizer.fnv64(key.to_utf8_buffer()) & 0x7FFFFFFFFFFFFFFF


static func _building_bed_capacity(rec: Dictionary) -> int:
	var cap := 0
	var pcs: Array = rec.get("info", {}).get("anchors", {}).get(&"pieces", [])
	for pc: Dictionary in pcs:
		var k := String(pc.get("kind", ""))
		if k in ["bed_double", "bed_double_side", "bed_box", "bed_bunk", "bed_pallet_double", "bed_pallet_double_side"]:
			cap += 2
		elif k in ["bed", "bed_side", "bed_pallet", "bed_pallet_side"]:
			cap += 1
	if cap > 0:
		return cap
	var plan: BuildingPlan = rec.get("plan")
	if plan != null and plan.interior is Dictionary:
		return maxi(1, int(plan.interior.get("household", 2)))
	return 2


static func _household_role(rec: Dictionary, plan: BuildingPlan, rng: _ResDraw, biome := &"temperate_meadow") -> StringName:
	var allow_fisher := CottageGrammar._is_water_biome(biome)
	var btype := String(rec.get("type", "cottage"))
	if btype in ["smithy", "smithy_house"]:
		return &"smith"
	if btype in ["shop_house", "trading_post", "general_store"]:
		return &"merchant"
	if btype in ["farmstead", "longhouse", "croft"]:
		return &"farmer" if rng.chance(&"farm_r", 0.8) else &"herder"
	if plan != null and plan.interior is Dictionary and plan.interior.has("role"):
		var ir := StringName(String(plan.interior.role))
		if ir == &"shopkeeper":
			return &"merchant"
		if ir == &"carpenter" or ir == &"weaver" or ir == &"cooper":
			return &"artisan"
		if ir == &"fisher" and not allow_fisher:
			return &"farmer"
		if ir in [&"farmer", &"smith", &"baker", &"fisher"]:
			return ir
	var roles: Array = []
	for r_opt: StringName in COTTAGE_ROLES:
		if r_opt == &"fisher" and not allow_fisher:
			continue
		roles.append(r_opt)
	return rng.pick(&"cot_role", roles)


static func _spouse_role(head_role: StringName, rng: _ResDraw) -> StringName:
	if head_role == &"farmer":
		return &"farmer" if rng.chance(&"sp_farm", 0.5) else &"baker"
	if head_role == &"smith":
		return &"artisan"
	return rng.pick(&"sp_role", SPOUSE_ROLES)


static func _age_band(age_years: int) -> StringName:
	if age_years < 14:
		return &"child"
	if age_years < 22:
		return &"youth"
	if age_years >= 60:
		return &"elder"
	return &"adult"


static func _guess_sex(pname: String, pid: int) -> StringName:
	var first := pname.get_slice(" ", 0).to_lower()
	for hint: String in FEMALE_HINTS:
		if first == hint or first.begins_with(hint):
			return &"f"
	return &"m" if _ResDraw.new(pid).chance(&"notable_sex", 0.5) else &"f"


static func _count_detached_fast(vol: VoxelVolume) -> int:
	var sz := vol.get_size()
	var sx := sz.x
	var sy := sz.y
	var szz := sz.z
	var sxz := sx * szz
	var data := vol.get_data()
	var total := 0
	var seed_idx := -1
	for i in data.size():
		if data[i] != 0:
			total += 1
			if seed_idx < 0:
				seed_idx = i
	if total <= 1:
		return 0
	var vis := PackedByteArray()
	vis.resize(data.size())
	var q := PackedInt32Array()
	vis[seed_idx] = 1
	q.append(seed_idx)
	var head := 0
	while head < q.size():
		var idx := q[head]
		head += 1
		var y := idx / sxz
		var rem := idx - y * sxz
		var z := rem / sx
		var x := rem - z * sx
		if x > 0 and vis[idx - 1] == 0 and data[idx - 1] != 0:
			vis[idx - 1] = 1; q.append(idx - 1)
		if x + 1 < sx and vis[idx + 1] == 0 and data[idx + 1] != 0:
			vis[idx + 1] = 1; q.append(idx + 1)
		if z > 0 and vis[idx - sx] == 0 and data[idx - sx] != 0:
			vis[idx - sx] = 1; q.append(idx - sx)
		if z + 1 < szz and vis[idx + sx] == 0 and data[idx + sx] != 0:
			vis[idx + sx] = 1; q.append(idx + sx)
		if y > 0 and vis[idx - sxz] == 0 and data[idx - sxz] != 0:
			vis[idx - sxz] = 1; q.append(idx - sxz)
		if y + 1 < sy and vis[idx + sxz] == 0 and data[idx + sxz] != 0:
			vis[idx + sxz] = 1; q.append(idx + sxz)
	return total - q.size()


static func _compute_stats(residents: Array[Dictionary], families: Array[Dictionary],
		notables: Array[Dictionary]) -> Dictionary:
	var within_sum := 0.0
	var within_n := 0
	var between_sum := 0.0
	var between_n := 0
	var min_look := 1.0
	var min_stranger_look := 1.0
	var look_sum := 0.0
	var look_n := 0
	var dup_hashes := 0
	var seen_h := {}
	var detached_total := 0
	var age_counts := {child = 0, youth = 0, adult = 0, elder = 0}
	var role_counts := {}

	for i in residents.size():
		var ri: Dictionary = residents[i]
		var vh := int(ri.voxel_hash)
		if seen_h.has(vh):
			dup_hashes += 1
		seen_h[vh] = true
		detached_total += int(ri.detached)
		var ab := String(ri.age_band)
		age_counts[ab] = int(age_counts.get(ab, 0)) + 1
		var rk := String(ri.role)
		role_counts[rk] = int(role_counts.get(rk, 0)) + 1
		for j in range(i + 1, residents.size()):
			var rj: Dictionary = residents[j]
			var ld := NpcAssembler.look_distance(ri.look, rj.look)
			min_look = minf(min_look, ld)
			look_sum += ld
			look_n += 1
			if not bool(ri.is_notable) and not bool(rj.is_notable):
				var fd := NpcAssembler.family_distance(ri.look, rj.look)
				if int(ri.household_id) == int(rj.household_id):
					within_sum += fd
					within_n += 1
				else:
					between_sum += fd
					between_n += 1
					min_stranger_look = minf(min_stranger_look, ld)
			else:
				min_stranger_look = minf(min_stranger_look, ld)

	var within_mean := within_sum / float(maxi(1, within_n))
	var between_mean := between_sum / float(maxi(1, between_n))
	return {
		total_residents = residents.size(),
		family_members = residents.size() - notables.size(),
		family_count = families.size(),
		notable_count = notables.size(),
		within_family_dist = within_mean,
		between_family_dist = between_mean,
		resemblance_margin = between_mean - within_mean,
		within_pairs = within_n,
		between_pairs = between_n,
		min_look_dist = min_look if look_n > 0 else 0.0,
		min_stranger_look_dist = min_stranger_look if look_n > 0 else 0.0,
		mean_look_dist = look_sum / float(maxi(1, look_n)),
		dup_hashes = dup_hashes,
		detached_total = detached_total,
		age_counts = age_counts,
		role_counts = role_counts,
	}
