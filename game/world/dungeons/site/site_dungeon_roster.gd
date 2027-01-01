class_name SiteDungeonRoster
extends RefCounted
## The bridge from the world's dungeon sites to site dungeon plans (docs/slice/site-dungeons/STORY.md, "Roster"):
##   from_region_plan(region_plan, knobs)   region plan sites -> DungeonRoster specs -> SiteDungeonRecord.from_roster_spec
##   from_atlas(atlas, knobs)                Chronicle world records (docs/prod/worldgen/RECORDS.md: settlements, realms,
##                                           POI/dungeon sites) with the kingdom culture and the nearest settlement
##   from_chronicle(chronicle, knobs)        the live world: Chronicle's own get_sites("dungeon") + get_sites("lair")
##                                           rows (realm-poi-site/1) through from_chronicle_sites
##   from_chronicle_sites(source, sites, knobs)
##                                           the same, the near settlement's SiteDescriptor read from Chronicle
##                                           (`get_site_descriptor_json`) or from captured JSON, its history events
##                                           mapped to the dungeon's era layers (<= 2) and history
## Each returns {format, version, source, plans_by_site_id, slots_by_site_id, near_by_site_id, records_by_site_id,
## errors, digest}. A dungeon's slot is the reserved slots (DungeonRoster's `reserved_slots`: slot 0 is the Hollowbone
## Barrow) plus its index among the sites in id order, the same rule DungeonRoster uses, so a site's slot never
## depends on a site after it. The near settlement's reasons (its founding reason, state flags and history) raise the
## matching dungeon reasons (theme table `near_reasons`). Pure data; every draw is the plan's own (SiteRng).

const FORMAT := "realm-site-dungeon-roster"
const SiteMade := preload("res://world/dungeons/site/site_made.gd")
const SiteDeal := preload("res://world/dungeons/site/site_deal.gd")
const VERSION := 1
## Chronicle site roles that are dungeons (SIM_CONTRACT 6.9 site roles; RECORDS.md section 4).
const DUNGEON_ROLES := ["dungeon", "lair"]
## Chronicle event kind tokens (sites.cpp event_kind_token) that left a mark a later visitor can read, and the breach
## cause each becomes (site_rules / planner breach causes). Order is priority when several are known.
const HISTORY_BREACH := [
	["sacked", "delving"], ["settlement_captured", "rebuild"], ["building_burned", "collapse"],
	["fire_started", "collapse"], ["site_cleared", "delving"], ["threat_escalated", "delving"],
	["rebuilt", "rebuild"], ["famine", "delving"], ["missing_presumed_dead", "collapse"],
]
## Near-settlement events that reach a dungeon nearby (a town's own fires and rebuilds do not).
const NEAR_MARKS := ["sacked", "settlement_captured", "famine", "missing_presumed_dead", "threat_escalated", "site_cleared"]
## A key for the builder era's offset draw when Chronicle has no founding row for the site.
const K_BUILDER_AGE := 0x5E01
## Chronicle's live site rows (RECORDS.md section 4): their `since` is the year the place was made, `year` the world's
## year when read, `occupant` who holds it now (theme table `occupant_faction` maps it to a dungeon faction).
const LIVE_SCHEMA := "realm-poi-site/1"
const K_RUIN_FREQ := 0x5E02

var knob_content_ruin_frequency: float = 1.0


func apply_knobs(overrides: Dictionary) -> Dictionary:
	knob_content_ruin_frequency = resolve_ruin_frequency(overrides)
	return {
		"ok": true,
		"content.ruin_frequency": knob_content_ruin_frequency,
	}


static func resolve_ruin_frequency(overrides: Dictionary = {}) -> float:
	if overrides.is_empty():
		return 1.0
	var raw: Variant = overrides.get("content.ruin_frequency", overrides.get("ruin_frequency", 1.0))
	if (raw is float or raw is int) and not (raw is bool) and is_finite(float(raw)):
		return clampf(float(raw), 0.0, 3.0)
	return 1.0


static func _is_optional_ruin_site(site: Dictionary) -> bool:
	if bool(site.get("required", false)) or bool(site.get("essential", false)):
		return false
	if bool(site.get("optional", false)) or bool(site.get("ruin", false)) or bool(site.get("abandoned", false)):
		return true
	var orig := String(site.get("origin", "")).to_lower()
	var poi := String(site.get("poi", "")).to_lower()
	if ("ruin" in orig) or ("abandoned" in orig) or ("ruin" in poi) or ("abandoned" in poi):
		return true
	return String(site.get("kind", "dungeon")).to_lower() == "dungeon"


## Scales optional abandoned-ruin dungeon site entries under `content.ruin_frequency` (`[0.0, 3.0]`).
## At default `1.0`, returns `sites` unchanged (100% bit-identical to pre-knob rosters).
## At `0.0`, suppresses optional abandoned-ruin entries; above `1.0`, deterministically expands
## discovered ruin entries via `RealmRng` (`STREAM_CNT_DUNGEON_PLAN`).
static func apply_ruin_frequency(sites: Array, overrides: Dictionary = {}, seed_val: int = 1) -> Array:
	var freq := resolve_ruin_frequency(overrides)
	if is_equal_approx(freq, 1.0):
		return sites.duplicate(true)
	var base_list: Array = []
	for sv: Variant in sites:
		if sv is Dictionary:
			base_list.append((sv as Dictionary).duplicate(true))
	if base_list.is_empty():
		return base_list

	if freq < 1.0:
		var kept: Array = []
		for idx in base_list.size():
			var s: Dictionary = base_list[idx]
			if not _is_optional_ruin_site(s):
				kept.append(s)
				continue
			if freq <= 0.0:
				continue
			var sid := str(s.get("id", "site_%d" % idx))
			var roll := RealmRng.draw_float01(seed_val, RealmRng.hash_string(sid), RealmRng.STREAM_CNT_DUNGEON_PLAN, K_RUIN_FREQ, idx)
			if roll < freq:
				kept.append(s)
		return kept

	# freq > 1.0: keep all base sites and deterministically add discovered abandoned-ruin sites.
	var ruin_pool: Array = []
	for s: Dictionary in base_list:
		if _is_optional_ruin_site(s):
			ruin_pool.append(s)
	if ruin_pool.is_empty():
		ruin_pool = base_list.duplicate()
	var extra_count := int(floor(float(ruin_pool.size()) * (freq - 1.0)))
	if extra_count <= 0 and freq >= 1.5:
		extra_count = 1
	var out_list: Array = base_list.duplicate(true)
	var used_ids := {}
	for s: Dictionary in out_list:
		used_ids[str(s.get("id", ""))] = true
	for k in extra_count:
		var src: Dictionary = (ruin_pool[k % ruin_pool.size()] as Dictionary).duplicate(true)
		var base_id := str(src.get("id", "site"))
		var new_id := "%s_ruin_%d" % [base_id, k + 1]
		var guard := 1
		while used_ids.has(new_id):
			guard += 1
			new_id = "%s_ruin_%d" % [base_id, k + guard]
		used_ids[new_id] = true
		var base_seed := int(src.get("plan_seed", src.get("seed", seed_val)))
		var derived_seed := int(RealmRng.draw_u64(seed_val, base_seed ^ RealmRng.hash_string(new_id), RealmRng.STREAM_CNT_DUNGEON_PLAN, K_RUIN_FREQ, k + 1) & 0x7FFFFFFF)
		src["id"] = new_id
		src["seed"] = derived_seed
		if src.has("plan_seed"):
			src["plan_seed"] = derived_seed
		if src.has("pos") and src["pos"] is Vector2:
			var dx := RealmRng.draw_int_range(seed_val, derived_seed, RealmRng.STREAM_CNT_DUNGEON_PLAN, K_RUIN_FREQ + 1, k, -140, 140)
			var dz := RealmRng.draw_int_range(seed_val, derived_seed, RealmRng.STREAM_CNT_DUNGEON_PLAN, K_RUIN_FREQ + 2, k, -140, 140)
			src["pos"] = (src["pos"] as Vector2) + Vector2(float(dx), float(dz))
		else:
			var dx2 := RealmRng.draw_int_range(seed_val, derived_seed, RealmRng.STREAM_CNT_DUNGEON_PLAN, K_RUIN_FREQ + 1, k, -140, 140)
			var dz2 := RealmRng.draw_int_range(seed_val, derived_seed, RealmRng.STREAM_CNT_DUNGEON_PLAN, K_RUIN_FREQ + 2, k, -140, 140)
			src["x"] = float(src.get("x", 0.0)) + float(dx2)
			src["z"] = float(src.get("z", 0.0)) + float(dz2)
		src["ruin"] = true
		src["optional"] = true
		out_list.append(src)
	return out_list


static func _out(source: String) -> Dictionary:
	return {format = FORMAT, version = VERSION, source = source, plans_by_site_id = {}, slots_by_site_id = {},
		near_by_site_id = {}, records_by_site_id = {}, errors = [], digest = ""}


static func _reserved() -> int:
	return int(DungeonRoster.load_kinds().get("reserved_slots", 1))


# ------------------------------------------------------------------ region plan

## Every dungeon site of a region plan (docs/slice/region/PLAN_FORMAT.md section 8) planned. The near settlement is
## the hamlet nearest the site (its Chronicle settlement id, name and culture).
static func _planner_knobs(knobs: Dictionary) -> Dictionary:
	if not knobs.has("content.ruin_frequency") and not knobs.has("ruin_frequency"):
		return knobs
	var clean := knobs.duplicate(true)
	clean.erase("content.ruin_frequency")
	clean.erase("ruin_frequency")
	return clean


static func from_region_plan(region_plan: Dictionary, knobs: Dictionary, kinds: Dictionary = {}, overrides: Dictionary = {}) -> Dictionary:
	var out := _out("region_plan")
	var K := kinds if not kinds.is_empty() else DungeonRoster.load_kinds()
	var eff_ov := overrides if not overrides.is_empty() else knobs
	var plan_knobs := _planner_knobs(knobs)
	var freq := resolve_ruin_frequency(eff_ov)
	var raw_sites: Array = region_plan.get("sites", [])
	var eff_sites: Array = raw_sites if is_equal_approx(freq, 1.0) else apply_ruin_frequency(raw_sites, eff_ov, int(region_plan.get("seed", 0)))
	var roster := DungeonRoster.plan(eff_sites, int(region_plan.get("seed", 0)), plan_knobs, K)
	(out.errors as Array).append_array(roster.get("errors", []))
	var rows := rows_of(region_plan, roster)
	LordHalls.choose(rows, int(region_plan.get("country_rev", RegionSwitch.number())), int(region_plan.get("seed", 0)))
	SiteMade.choose(rows, region_plan, int(region_plan.get("country_rev", RegionSwitch.number())))
	SiteDeal.choose(rows, int(region_plan.get("country_rev", RegionSwitch.number())), int(region_plan.get("seed", 0)))
	SiteWaysOut.choose(rows, int(region_plan.get("country_rev", RegionSwitch.number())))
	_add_all(out, rows, plan_knobs, int(region_plan.get("seed", 0)))
	out.digest = digest(out)
	return out


## The rows a region plan's dungeons are planned from: [record, slot, near] for every spec of `roster`. Also asked by
## SiteMouths.heads, which has to know what lies behind a mouth before it is planned.
##
## A site of a journey of the first country (`first`, RegionDesign.plan_for) is the kind of dungeon it was in the game of 24 December 2026
## (0e1889845), also while nobody has been in it: he may have been told of it. FIRST_KINDS: what each mouth
## of that country may lead to, every one of them, so that no later draw reaches it.
const FIRST_KINDS := {"ruined_tower": {"spire": 3, "ruin_hideout": 2, "oubliette": 1.5, "vault_library": 1, "cult_shrine": 0.5, "crypt": 0.5},      # theme-lint: ok (ids of the data as they were on 24 December: a kept journey's own)
	"abandoned_mine": {"mine": 4, "delve_hold": 1, "siege_tunnel": 1},      # theme-lint: ok (ids of that day's data)
	"cave_mouth": {"cave": 4, "warren": 2, "lair": 1, "beast_nest": 1.5, "fey_hollow": 1, "insect_hive": 0.5, "ice_cavern": 0.3, "smugglers_cove": 0.3},      # theme-lint: ok (ids of that day's data)
	"monster_lair": {"lair": 3, "warren": 2, "cave": 1, "beast_nest": 3, "insect_hive": 2, "dragon_roost": 0.6},      # theme-lint: ok (ids of that day's data)
	"ice_cave": {"ice_cavern": 5, "cave": 1, "lair": 1},      # theme-lint: ok (ids of that day's data)
	"buried_city": {"sewer": 2, "ruin_hideout": 1, "catacomb": 1, "vault_library": 1.5, "crypt": 1, "siege_tunnel": 1, "oubliette": 0.5},      # theme-lint: ok (ids of that day's data)
	"lava_tube": {"lava_depth": 3, "cave": 1, "dragon_roost": 0.5},      # theme-lint: ok (ids of that day's data)
	"sinkhole": {"flooded_depth": 2, "cave": 2, "insect_hive": 0.7, "fey_hollow": 0.5, "smugglers_cove": 0.3},      # theme-lint: ok (ids of that day's data)
	"sunken_temple": {"sunken_temple": 2, "cult_shrine": 1},      # theme-lint: ok (ids of that day's data)
	"overgrown_ziggurat": {"sunken_temple": 2, "catacomb": 1, "cult_shrine": 1.5, "crypt": 0.5},      # theme-lint: ok (ids of that day's data)
	"haunted_manor": {"haunted_manor": 5, "ruin_hideout": 1, "catacomb": 0.5, "crypt": 0.5, "oubliette": 0.5}}      # theme-lint: ok (ids of that day's data)

static var keeps_first := true   # (a test plants false)

static func rows_of(region_plan: Dictionary, roster: Dictionary) -> Array:
	# asked of the country, not of the site: a journey with more ruins than usual has some that its plan does not list (apply_ruin_frequency)
	var first: bool = keeps_first and (region_plan.get("sites", []) as Array).any(func(s: Variant) -> bool: return s is Dictionary and bool((s as Dictionary).get("first", false)))
	var hamlets: Array = region_plan.get("hamlets", [])
	var hub_culture := ""
	for h: Variant in hamlets:
		if h is Dictionary and bool((h as Dictionary).get("hub", false)):
			hub_culture = String((h as Dictionary).get("culture", ""))
	var rows: Array = []
	for spec: Dictionary in roster.get("specs", []):
		var near_h := _nearest_hamlet(hamlets, spec.get("pos", Vector2.ZERO))
		var culture := String(near_h.get("culture", ""))
		if culture == "":
			culture = hub_culture
		var rec := SiteDungeonRecord.from_roster_spec(spec, culture)
		var near := {}
		if not near_h.is_empty():
			var sid := int(near_h.get("settlement_id", 0))
			near = {settlement = str(sid) if sid != 0 else String(near_h.get("id", "")), settlement_id = sid,
				name = String(near_h.get("name", "")), culture = culture, tier = str(near_h.get("tier", "")),
				reasons = near_reasons({kind_id = String(near_h.get("kind", ""))}, [])}
		rec.near = near
		if not near.is_empty() and int(region_plan.get("country_rev", RegionSwitch.number())) >= LordHalls.FROM:
			rec["fits"] = true                # cloud DB: its lords' halls are made for them (LordHalls)
			near["way_m"] = roundf((spec.get("pos", Vector2.ZERO) as Vector2).distance_to(near_h.get("pos", Vector2.ZERO) if near_h.get("pos") is Vector2 else Vector2.ZERO))
		if first:
			rec["first"] = true
			rec["kind"] = kind_of(rec, FIRST_KINDS)
		rows.append([rec, int(spec.slot), near])
	_by_way(rows, region_plan)
	return rows


const WAY_MIX := 1.5                # the draw that keeps the order from being a staircase: a tier 2 may lie nearer than a tier 1

## Writes on every site of a region plan how far it lies from home by road and trail (`way_m`): what _by_way deals by.
static func tell_ways(plan: Dictionary) -> void:
	var ways := {}
	for r: Dictionary in plan.get("roads", []):
		for e: Array in [[r["from"], r["to"]], [r["to"], r["from"]]]:
			(ways.get_or_add(String(e[0]), []) as Array).append([String(e[1]), float(r["length_m"])])
	var far := {}
	var open: Array[String] = []
	for h: Dictionary in plan.get("hamlets", []):
		if bool(h.get("hub", false)):
			far[String(h["node"])] = 0.0
			open.append(String(h["node"]))
	while not open.is_empty():
		var at: String = open.pop_front()
		for w: Array in ways.get(at, []):
			var m := float(far[at]) + float(w[1])
			if m < float(far.get(w[0], INF)):
				far[w[0]] = m
				if not open.has(w[0]):
					open.append(w[0])
	for s: Dictionary in plan.get("sites", []):
		if far.has(String(s.get("node", ""))):
			s["way_m"] = float(far[String(s["node"])])


## The same tiers the sites drew, dealt by their way from home: the easy ones near, the deep ones far, a little mixed. A plan without
## ways (every journey before number 5) keeps each site's own draw. `way_rank` and `way_of` are what SitePreset.choose asks.
static func _by_way(rows: Array, region_plan: Dictionary) -> void:
	var way := {}
	for s: Variant in region_plan.get("sites", []):
		if s is Dictionary and (s as Dictionary).has("way_m"):
			way[String(s.get("id", ""))] = float(s["way_m"])
	if way.is_empty():
		return
	var by: Array = rows.map(func(r: Array) -> Dictionary: return r[0])
	by.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var wa := float(way.get(String(a.site_id), 1.0e9))
		var wb := float(way.get(String(b.site_id), 1.0e9))
		return wa < wb or wa == wb and String(a.site_id) < String(b.site_id))
	var tiers: Array = by.map(func(r2: Dictionary) -> Vector2: return Vector2(float(r2.tier) + SiteRng.new(int(r2.seed), 0x3A17).f() * WAY_MIX, float(r2.tier)))
	tiers.sort()
	for i in by.size():
		by[i]["tier"] = int((tiers[i] as Vector2).y)
		by[i]["way_rank"] = i
		by[i]["way_of"] = by.size()


## Plans every row [record, slot, near], the fitting ones as the dungeons laid out by hand (SitePreset.choose: each at
## most once, the choice at a site never depending on a later one).
static func _add_all(out: Dictionary, rows: Array, knobs: Dictionary, world_seed: int) -> void:
	var laid := SitePreset.choose(rows.map(func(r: Array) -> Dictionary: return r[0]), world_seed)
	for r: Array in rows:
		var rec: Dictionary = r[0]
		if laid.has(String(rec.site_id)):
			rec["preset"] = String(laid[String(rec.site_id)])
		_add(out, rec, int(r[1]), knobs, r[2])


static func _nearest_hamlet(hamlets: Array, pos: Variant) -> Dictionary:
	var p: Vector2 = pos if pos is Vector2 else Vector2.ZERO
	var best := {}
	var bd := INF
	for h: Variant in hamlets:
		if not (h is Dictionary):
			continue
		var hp: Variant = (h as Dictionary).get("pos", Vector2.ZERO)
		var d := p.distance_squared_to(hp if hp is Vector2 else Vector2.ZERO)
		if d < bd or (d == bd and String((h as Dictionary).get("id", "")) < String(best.get("id", ""))):
			bd = d
			best = h
	return best


# ------------------------------------------------------------------ Chronicle world records (atlas)

## `atlas`: {year?, realms: [{id, culture_id}], settlements: [{id, name, x, z, owner|realm, founding_reason, kind_id,
## culture_id, famine, besieged, ruined, unrest, fire}], sites: [{id, kind, poi, x, z, biome, realm, near, origin,
## depth_tier, threat, plan_seed|seed, history}], descriptors?: {settlement id: SiteDescriptor Dictionary}}.
## Sites whose `kind` is not a dungeon role are skipped. Settlement ids may be ints or strings.
static func from_atlas(atlas: Dictionary, knobs: Dictionary, overrides: Dictionary = {}) -> Dictionary:
	return _from_world(atlas, knobs, "atlas", overrides)


## Every dungeon and lair Chronicle placed in the live world (`chronicle`: a Chronicle or ChronicleView with
## `get_sites(kind)`), planned from Chronicle's own rows: the builders' era from the row's `since`, the breach from its
## history and its near settlement's, the faction from its `occupant`. `history_source` is "chronicle" for every row.
static func from_chronicle(chronicle: Object, knobs: Dictionary, world: Dictionary = {}, overrides: Dictionary = {}) -> Dictionary:
	return from_chronicle_sites(chronicle, live_sites(chronicle), knobs, world, overrides)


## Chronicle's dungeon and lair rows (`get_sites`), JSON-safe ints, in id order; [] without a live Chronicle.
static func live_sites(chronicle: Object) -> Array:
	var out: Array = []
	if chronicle == null or not chronicle.has_method(&"get_sites"):
		return out
	for role: String in DUNGEON_ROLES:
		var rows: Variant = chronicle.call(&"get_sites", role)
		if rows is Array:
			for row: Variant in rows:
				if row is Dictionary:
					out.append(_ints((row as Dictionary).duplicate(true)))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _id_less(a.get("id", ""), b.get("id", "")))
	return out


## The dungeon faction a live row's `occupant` names (theme kinds.json `occupant_faction`), "" when none or unknown.
static func occupant_faction(occupant: String) -> String:
	if occupant == "":
		return ""
	var TH := SiteDungeonPlanner.theme_kinds()
	var f := String((TH.get("occupant_faction", {}) as Dictionary).get(occupant, ""))
	return f if (TH.get("factions", {}) as Dictionary).has(f) else ""


## `source`: a Chronicle or ChronicleView (anything with get_site_descriptor_json(settlement_id)) or a Dictionary of
## {settlement id (String or int): SiteDescriptor JSON text | Dictionary} (a captured fixture). `sites`: Chronicle
## site rows as from_atlas takes them; `world`: optional {realms, settlements, year} for cultures and positions.
static func from_chronicle_sites(source: Variant, sites: Array, knobs: Dictionary, world: Dictionary = {}, overrides: Dictionary = {}) -> Dictionary:
	var descs := {}
	var wanted := {}
	for s: Variant in sites:
		if s is Dictionary and (s as Dictionary).has("near"):
			wanted[str((s as Dictionary).near)] = (s as Dictionary).near
	for k: String in wanted.keys():
		var d := _descriptor(source, wanted[k])
		if not d.is_empty():
			descs[k] = d
	var atlas := world.duplicate()
	atlas["sites"] = sites
	atlas["descriptors"] = descs
	var setl: Array = (atlas.get("settlements", []) as Array).duplicate()
	var known := {}
	for st: Variant in setl:
		if st is Dictionary:
			known[str((st as Dictionary).get("id", ""))] = true
	# A settlement known only by its descriptor joins the list (name, culture, founding reason).
	for k: String in descs.keys():
		if not known.has(k):
			var d: Dictionary = descs[k]
			var c: Variant = d.get("centre", [0, 0])
			setl.append({id = k, name = d.get("name", ""), x = int(c[0]) if c is Array and (c as Array).size() > 1 else 0,
				z = int(c[1]) if c is Array and (c as Array).size() > 1 else 0, founding_reason = d.get("founding_reason", ""),
				culture_id = d.get("culture_id", ""), kind_id = d.get("kind_id", ""), ruined = d.get("ruined", false),
				fire = d.get("fire_active", false)})
	atlas["settlements"] = setl
	if not atlas.has("year"):
		for d: Dictionary in descs.values():
			atlas["year"] = maxi(int(atlas.get("year", 0)), int(d.get("year", 0)))
	return _from_world(atlas, knobs, "chronicle", overrides)


static func _descriptor(source: Variant, settlement_id: Variant) -> Dictionary:
	var raw: Variant = null
	if source is Object and (source as Object).has_method(&"get_site_descriptor_json"):
		raw = (source as Object).call(&"get_site_descriptor_json", _as_int(settlement_id))
	elif source is Dictionary:
		raw = (source as Dictionary).get(str(settlement_id), (source as Dictionary).get(settlement_id, null))
	if raw is Dictionary:
		return raw
	if raw is String and String(raw) != "":
		var j := JSON.new()
		if j.parse(String(raw)) == OK and j.data is Dictionary:
			return _ints(j.data)
	return {}


## JSON numbers come back as floats; whole ones become ints again (ids, years, ticks).
static func _ints(v: Variant) -> Variant:
	if v is Dictionary:
		var o := {}
		for k: Variant in (v as Dictionary).keys():
			o[k] = _ints(v[k])
		return o
	if v is Array:
		var a: Array = []
		for x: Variant in v:
			a.append(_ints(x))
		return a
	if v is float and is_finite(v) and float(v) == floorf(v) and absf(v) < 9.0e15:
		return int(v)
	return v


static func _from_world(atlas: Dictionary, knobs: Dictionary, source: String, overrides: Dictionary = {}) -> Dictionary:
	var out := _out(source)
	var eff_ov := overrides if not overrides.is_empty() else knobs
	var plan_knobs := _planner_knobs(knobs)
	var realms := {}
	for r: Variant in atlas.get("realms", []):
		if r is Dictionary:
			realms[str((r as Dictionary).get("id", ""))] = r
	var setl := {}
	var setl_list: Array = []
	for st: Variant in atlas.get("settlements", []):
		if st is Dictionary:
			setl[str((st as Dictionary).get("id", ""))] = st
			setl_list.append(st)
	var descs: Dictionary = atlas.get("descriptors", {})
	var sites: Array = []
	for s: Variant in atlas.get("sites", []):
		if s is Dictionary and String((s as Dictionary).get("kind", "dungeon")) in DUNGEON_ROLES:
			sites.append(s)
	sites.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _id_less(a.get("id", ""), b.get("id", "")))
	var ruin_freq := resolve_ruin_frequency(eff_ov)
	if not is_equal_approx(ruin_freq, 1.0):
		var seed_hint := int(atlas.get("seed", maxi(1, int(atlas.get("year", 1)))))
		sites = apply_ruin_frequency(sites, eff_ov, seed_hint)
		sites.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _id_less(a.get("id", ""), b.get("id", "")))
	var base := _reserved()
	var seen := {}
	var now_year := int(atlas.get("year", 0))
	for i in sites.size():
		var s: Dictionary = sites[i]
		var sid := str(s.get("id", ""))
		if sid == "" or seen.has(sid):
			(out.errors as Array).append("bad_site_id:%s" % sid)
			continue
		seen[sid] = true
		var near_st: Dictionary = setl.get(str(s.get("near", "")), {})
		if near_st.is_empty():
			near_st = _nearest_settlement(setl_list, s)
		var desc: Dictionary = descs.get(str(near_st.get("id", "")), {})
		var realm: Dictionary = realms.get(str(s.get("realm", "")), realms.get(str(near_st.get("owner", near_st.get("realm", ""))), {}))
		var culture := String(realm.get("culture_id", ""))
		if culture == "":
			culture = String(near_st.get("culture_id", desc.get("culture_id", "")))
		var row := s.duplicate(true)
		row["id"] = sid
		row["seed"] = int(s.get("plan_seed", s.get("seed", 0)))
		if s.has("threat") and not s.has("danger"):
			row["danger"] = clampf(float(s.threat), 0.0, 1.0)
		var rec := SiteDungeonRecord.from_atlas_site(row, culture, near_st)
		var live := String(s.get("schema", "")) == LIVE_SCHEMA
		var history: Array = []
		if live and s.has("since"):
			# Chronicle's own row says when the place was made: the builders' era, not a draw on the seed.
			history.append({kind = "founded", year = int(s.since), tick = 0, event = 0, where = "site"})
		for ev: Variant in s.get("history", []):
			if ev is Dictionary:
				history.append(_event_row(ev, "site"))
		for ev: Variant in desc.get("history", []):
			if ev is Dictionary:
				history.append(_event_row(ev, "near"))
		var year := maxi(now_year, int(s.get("year", 0))) if live else now_year
		for h: Dictionary in history:
			year = maxi(year, int(h.year))
		var near := {}
		if not near_st.is_empty():
			near = {settlement = str(near_st.get("id", "")), settlement_id = _as_int(near_st.get("id", 0)),
				name = String(near_st.get("name", desc.get("name", ""))), culture = culture,
				tier = str(near_st.get("tier", desc.get("tier", ""))), reasons = near_reasons(_merged(near_st, desc), history)}
		rec.near = near
		if live:
			rec.faction = occupant_faction(String(s.get("occupant", "")))
		if not history.is_empty():
			rec.history = history
			rec.kind = kind_of(rec)
			var KD: Dictionary = (SiteDungeonPlanner.theme_kinds().get("kinds", {}) as Dictionary).get(rec.kind, {})
			rec.era_layers = eras_from_history(history, year, culture, int(row.seed), KD, int(plan_knobs.get("era_layers", 2)))
			rec.history_source = source
		_add(out, rec, base + i, plan_knobs, near)
	out.digest = digest(out)
	return out


static func _merged(st: Dictionary, desc: Dictionary) -> Dictionary:
	var m := desc.duplicate()
	for k: Variant in st.keys():
		var v: Variant = st[k]
		if m.has(k) and m[k] is String and String(m[k]) != "" and not (v is String and String(v) != ""):
			continue
		m[k] = v
	return m


static func _event_row(ev: Dictionary, where: String) -> Dictionary:
	var k := String(ev.get("kind_token", "")) if ev.get("kind_token") is String else ""
	if k == "" and ev.get("kind") is String:
		k = String(ev.kind)
	return {kind = k,
		year = int(ev.get("year", 0)), tick = int(ev.get("tick", 0)), event = ev.get("event", 0), where = where}


static func _as_int(v: Variant) -> int:
	if v is int:
		return v
	if v is float:
		return int(v)
	return String(str(v)).to_int() if String(str(v)).is_valid_int() else 0


static func _nearest_settlement(list: Array, site: Dictionary) -> Dictionary:
	var best := {}
	var bd := INF
	var sx := float(site.get("x", 0))
	var sz := float(site.get("z", 0))
	for st: Dictionary in list:
		var dx := float(st.get("x", 0)) - sx
		var dz := float(st.get("z", 0)) - sz
		var d := dx * dx + dz * dz
		if d < bd or (d == bd and _id_less(st.get("id", ""), best.get("id", ""))):
			bd = d
			best = st
	return best


## Ids in order: integers numerically, "site_2" before "site_10", else as text.
static func _id_less(a: Variant, b: Variant) -> bool:
	var sa := str(a)
	var sb := str(b)
	if sa.is_valid_int() and sb.is_valid_int():
		return sa.to_int() < sb.to_int()
	var na := sa.get_slice("_", sa.get_slice_count("_") - 1)
	var nb := sb.get_slice("_", sb.get_slice_count("_") - 1)
	if na.is_valid_int() and nb.is_valid_int() and sa.trim_suffix(na) == sb.trim_suffix(nb):
		return na.to_int() < nb.to_int()
	return sa < sb


# ------------------------------------------------------------------ history -> eras, reasons

## The dungeon's era layers (<= max_layers, GAME_PLAN 4.11) from Chronicle history rows ({kind, year, where}):
## the builders (the kingdom's culture; older than the near settlement's founding, by a draw on the site's own seed
## when Chronicle has no founding row for the site), then the strongest mark history left (HISTORY_BREACH order;
## the site's own rows before its near settlement's), with its event token and year kept for the story.
static func eras_from_history(history: Array, now_year: int, culture: String, seed: int, kind_def: Dictionary = {}, max_layers := 2) -> Array:
	var R := SiteRng.new(seed, K_BUILDER_AGE)
	var founded := now_year
	for h: Dictionary in history:
		if String(h.kind) in ["colony_founded", "founded"] and String(h.where) == "site":
			founded = mini(founded, int(h.year))
	var oldest := now_year
	for h: Dictionary in history:
		oldest = mini(oldest, int(h.year))
	if founded == now_year:
		founded = oldest - R.i(60, 400)
	# The builders must be a people this kind of place is built by (kinds.json builder_cultures): the kingdom's
	# culture when it is one, else the kind's own weighted pick; a kind built by no one was formed, not built.
	var bw: Dictionary = kind_def.get("builder_cultures", {})
	var builder := culture
	if not bw.is_empty() and not (bw.has(culture) and float(bw[culture]) > 0.0):
		builder = R.pick_w(bw)
	var natural := builder == "" and (bw.is_empty() or bw.has(""))
	var layers: Array = [{era = "formed" if natural else "builder", culture = builder,
		years_ago = maxi(1, now_year - founded) * (10 if natural else 1), style = String(kind_def.get("style", ""))}]
	if max_layers >= 2:
		var pick := {}
		for where: String in ["site", "near"]:
			for pair: Array in HISTORY_BREACH:
				if not pick.is_empty():
					break
				if where == "near" and not (String(pair[0]) in NEAR_MARKS):
					continue
				for h: Dictionary in history:
					if String(h.where) == where and String(h.kind) == String(pair[0]):
						pick = {era = "breach", culture = "", cause = String(pair[1]), years_ago = maxi(1, now_year - int(h.year)),
							style = "", event = String(h.kind), year = int(h.year)}
						break
		if not pick.is_empty():
			layers.append(pick)
	return layers


## The kind the planner will choose for `rec` (the same draw: SiteDungeonPlanner.choose_kind on the plan's own
## cursor), so history-derived era layers agree with the kind of place it is.
static func kind_of(rec: Dictionary, draws := {}) -> String:
	var TH := SiteDungeonPlanner.theme_kinds()
	if not draws.is_empty():
		TH = TH.duplicate()
		TH["poi_kind"] = (TH.get("poi_kind", {}) as Dictionary).merged(draws, true)
	var fam := String(rec.get("family", ""))
	if fam == "":
		fam = SiteDungeonPlanner.biome_family(String(rec.get("biome", "")))
	return SiteDungeonPlanner.choose_kind(rec, fam, TH, SiteRng.new(int(rec.seed), 0x51D3).fork(SiteDungeonPlanner.K_KIND))


## Reason ids a settlement makes likely (theme table `near_reasons`): its founding reason, kind, state flags and the
## kind tokens of its history rows. Sorted, no repeats.
static func near_reasons(settlement: Dictionary, history: Array) -> Array:
	var NR: Dictionary = SiteDungeonStory._d(SiteDungeonStory.text(), "near_reasons")
	var keys: Array = []
	var fr_v: Variant = settlement.get("founding_reason", "")
	var fr := String(fr_v) if fr_v is String else ""
	if fr != "":
		keys.append(fr)
	var kid_v: Variant = settlement.get("kind_id", "")
	var kid := String(kid_v) if kid_v is String else ""
	if kid != "":
		keys.append("kind." + kid)
	for flag: String in ["famine", "besieged", "ruined", "fire"]:
		if bool(settlement.get(flag, false)):
			keys.append(flag)
	if float(settlement.get("unrest", 0.0)) > 0.5:
		keys.append("unrest")
	for h: Variant in history:
		if h is Dictionary:
			keys.append(String((h as Dictionary).get("kind", "")))
	var seen := {}
	for k: String in keys:
		for r: Variant in SiteDungeonStory._a(NR, k):
			seen[String(r)] = true
	var out: Array = seen.keys()
	out.sort()
	return out


# ------------------------------------------------------------------ plans, digest

static func _add(out: Dictionary, rec: Dictionary, slot: int, knobs: Dictionary, near: Dictionary) -> void:
	var sid := String(rec.site_id)
	var plan := SiteDungeonPlanner.plan(rec, knobs)
	SiteOwn.deal(plan, out.get_or_add("own_dealt", {}) as Dictionary)
	(out.plans_by_site_id as Dictionary)[sid] = plan
	(out.slots_by_site_id as Dictionary)[sid] = slot
	(out.near_by_site_id as Dictionary)[sid] = near
	(out.records_by_site_id as Dictionary)[sid] = rec


## SHA-256 over every site's slot, plan digest and near settlement, in slot order.
static func digest(out: Dictionary) -> String:
	var ids: Array = (out.get("slots_by_site_id", {}) as Dictionary).keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(out.slots_by_site_id[a]) < int(out.slots_by_site_id[b]))
	var lines := PackedStringArray()
	for id: Variant in ids:
		var p: Dictionary = out.plans_by_site_id[id]
		lines.append("%s|%d|%s|%s" % [String(id), int(out.slots_by_site_id[id]), String(p.get("digest", "")),
			String((out.near_by_site_id[id] as Dictionary).get("settlement", ""))])
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update("\n".join(lines).to_utf8_buffer())
	return ctx.finish().hex_encode()
