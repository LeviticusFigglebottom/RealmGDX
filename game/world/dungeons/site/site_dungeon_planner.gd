class_name SiteDungeonPlanner
extends RefCounted
## Site dungeon planner: one frozen SiteDungeonRecord + the resolved `dungeon.*` knobs -> one site dungeon plan
## (docs/slice/site-dungeons/PLAN_FORMAT.md). It chooses the kind (from the POI, the origin story and the biome
## family), its builder and breach era layers (<= 2, GAME_PLAN 4.11) and the faction living there now; sizes it by the
## depth tier (5-room den to a 60+ room complex), splits it into levels by `dungeon.depth`, lays each level out with the
## kind's style (SiteLayouts), names every room's purpose, runs the mission layer (SiteMission), places occupant
## packs, and writes the story hooks. Pure data: no nodes, no voxels; the plan carries its own seed and never reads
## a world seed. Core code: no theme nouns; the kinds and their purposes come from data/themes/<theme>/dungeons/.

const FORMAT := "realm-site-dungeon"
const VERSION := 1
const RULES_REL := "dungeons/site_rules.json"
const THEME_KINDS_SUB := "dungeons/kinds.json"   # in the active theme (ThemeData)

const K_KIND := 1
const K_ERA := 2
const K_FACTION := 3
const K_SIZE := 4
const K_MISSION := 5
const K_PURPOSE := 6
const K_OCCUPANTS := 7
const K_STORY := 8
const K_BAND := 9          # cloud DB: the size band (a den at tier 1, by the kind's share; SiteSize)
const K_LEVEL := 100

static var _rules_cache: Dictionary = {}
static var _theme_cache: Dictionary = {}
static var _theme_cache_id := ""
static var _theme_lock := Mutex.new()     # a level is built on a worker while another is planned
static var _family_cache: Dictionary = {}
static var _family_lock := Mutex.new()


static func rules() -> Dictionary:
	_theme_lock.lock()
	if _rules_cache.is_empty():
		var v: Variant = DataRoot.load_json(RULES_REL)
		_rules_cache = v if v is Dictionary else {}
	var out := _rules_cache
	_theme_lock.unlock()
	return out


static func theme_kinds(rel := "") -> Dictionary:
	if rel != "":
		var v2: Variant = DataRoot.load_json(rel)
		return v2 if v2 is Dictionary else {}
	_theme_lock.lock()
	if _theme_cache.is_empty() or _theme_cache_id != ThemeData.active_id():
		var v: Variant = ThemeData.load_json(THEME_KINDS_SUB)
		_theme_cache = v if v is Dictionary else {}
		_theme_cache_id = ThemeData.active_id()
	var kinds := _theme_cache
	_theme_lock.unlock()
	return kinds


## The light and air of dungeon kind `kind` (themes/.../moods.json: ambient, fog, vfog, fill, lights, tints, air), {} when
## it has none. Read through the builder's locked cache: a level is built on a worker.
static func mood(kind: String) -> Dictionary:
	var v: Variant = SiteDungeonBuilder.data(ThemeData.resolve_rel("dungeons/moods.json"))
	if not (v is Dictionary):
		return {}
	return ((v as Dictionary).get("kinds", {}) as Dictionary).get(kind, {})


## The common look of each kind of light (moods.json `common_lights`: [colour, energy, range m]).
static func mood_lights() -> Dictionary:
	return mood_table("common_lights")


## A table of moods.json by name (`common_lights`, `glows`: palette groups the dressing adds), {} when it has none.
static func mood_table(key: String) -> Dictionary:
	var v: Variant = SiteDungeonBuilder.data(ThemeData.resolve_rel("dungeons/moods.json"))
	return (v as Dictionary).get(key, {}) if v is Dictionary else {}


## The biome's family from data/biomes/<id>.json ("" when unknown).
static func biome_family(biome: String) -> String:
	if biome == "":
		return ""
	_family_lock.lock()
	var have: Variant = _family_cache.get(biome)
	_family_lock.unlock()
	if have is String:
		return have
	var v: Variant = DataRoot.load_json("biomes/%s.json" % biome)
	var family := String((v as Dictionary).get("family", "")) if v is Dictionary else ""
	_family_lock.lock()
	_family_cache[biome] = family
	_family_lock.unlock()
	return family


const TRIES := 16           # drawings of one site before the best of them is taken as it is;
const TRIES_SMALL := 36     # more for a small one: it has fewer rooms to lay a second way through, and a drawing costs little

## Plans one site, and draws its rooms again until it stands on the floor of content (SiteContent: what is hidden, the finds, a
## choice of way). Kind, people, history and size stay the same from one drawing to the next.
static func plan(record: Dictionary, knobs: Dictionary, p_rules: Dictionary = {}, theme: Dictionary = {}) -> Dictionary:
	var best := {}
	var least := 1 << 20
	var far := INF
	for t in (TRIES_SMALL if int(record.get("tier", 1)) <= 2 else TRIES) * (4 if LordHalls.called(record) else 1):
		var p := _draw(record, knobs, p_rules, theme, t)
		if String(p.get("preset", "")) != "" or (p.get("levels", []) as Array).is_empty():
			return p
		var have := SiteContent.built_in(p)
		if float(knobs.get("loop_ratio", 0.3)) <= 0.0:      # who asked for no ways round gets none
			have.erase("ways")
			have.erase("bare")
		var lacks := SiteContent.lacks(p, have).size() + (0 if LordHalls.stands(p, record) else 100)      # (his hall before all, where a lord was called)
		if lacks > least:
			continue
		var round := SiteContent.longest_round(p)      # of two that lack as little, the one whose ways round are nearer
		if lacks < least or round < far:
			least = lacks
			far = round
			best = p
		if lacks == 0 and round <= SiteContent.round_m():
			break
	return best


## The entrance piece of a site: the place's own where it has one (kinds.json `poi_entrance`: a sinkhole is a pit whatever lives in
## it) and the theme can build it, else its kind's.
static func entrance_of(TH: Dictionary, kind: String, poi: String) -> String:
	var own := String((TH.get("poi_entrance", {}) as Dictionary).get(poi, ""))
	if own != "" and (SiteDungeonEntrance.data().get("entrances", {}) as Dictionary).has(own):
		return own
	return String(((TH.get("kinds", {}) as Dictionary).get(kind, {}) as Dictionary).get("entrance", ""))


## What a site will be, by the draws `_draw` begins with and nothing laid out: {kind, size, tier, family, culture (its builders'
## or ""), entrance}. The mouth in the country is built by it (SiteMouths).
static func head(record: Dictionary) -> Dictionary:
	var RU := rules()
	var TH := theme_kinds()
	var family := String(record.get("family", ""))
	if family == "":
		family = biome_family(String(record.biome))
	if String(record.get("preset", "")) != "":
		var D := SitePreset.doc(String(record.preset))
		if (TH.kinds as Dictionary).has(String(D.get("kind", ""))):
			var pt := clampi(int(D.get("tier", 1)), 1, 6)
			return {kind = String(D.kind), size = String(D.get("size", SiteSize.band_of_tier(RU, pt))), tier = pt, family = family,
				culture = SiteDungeonEntrance.builder_culture(D), entrance = entrance_of(TH, String(D.kind), String(record.get("poi", "")))}
	var R := SiteRng.new(int(record.seed), 0x51D3)
	var kind := choose_kind(record, family, TH, R.fork(K_KIND))
	var K: Dictionary = (TH.kinds as Dictionary)[kind]
	R = R.fork(RealmRng.hash_string(kind) & 0x7fffffff)
	var tier := clampi(int(record.tier), 1, 6)
	var e := {era_layers = [], kind = kind, tier = tier}
	var size := SiteSize.band_of(record, K, tier, RU, R.fork(K_BAND))
	_eras(e, record, K, {"era_layers": 1}, R.fork(K_ERA))      # (its builders are the first draw)
	return {kind = kind, size = size, tier = tier, family = family, culture = SiteDungeonEntrance.builder_culture(e), entrance = entrance_of(TH, kind, String(record.poi))}


## Who holds the place of `record`, by the draw `_draw` makes (the faction's id).
static func holder_of(record: Dictionary) -> String:
	var TH := theme_kinds()
	if String(record.get("faction", "")) != "" and (TH.factions as Dictionary).has(String(record.faction)):
		return String(record.faction)
	var family := String(record.get("family", ""))
	if family == "":
		family = biome_family(String(record.biome))
	var R := SiteRng.new(int(record.seed), 0x51D3)
	var kind := choose_kind(record, family, TH, R.fork(K_KIND))
	R = R.fork(RealmRng.hash_string(kind) & 0x7fffffff)
	return String(R.fork(K_FACTION).pick_w(((TH.kinds as Dictionary)[kind] as Dictionary).get("factions", {})))


## One drawing of a site. `knobs` as DungeonRoster.resolve_knobs gives them. `theme` defaults to the fantasy kinds.
static func _draw(record: Dictionary, knobs: Dictionary, p_rules: Dictionary, theme: Dictionary, again: int) -> Dictionary:
	var RU: Dictionary = p_rules if not p_rules.is_empty() else rules()
	var TH: Dictionary = theme if not theme.is_empty() else theme_kinds()
	if String(record.get("preset", "")) != "":          # a dungeon laid out by hand (SitePreset): the same plan, authored
		var laid := SitePreset.plan(record, knobs, RU, TH)
		if not laid.is_empty():
			return laid
	var seed := int(record.seed)
	var R := SiteRng.new(seed, 0x51D3)
	var family := String(record.get("family", ""))
	if family == "":
		family = biome_family(String(record.biome))
	var kind := choose_kind(record, family, TH, R.fork(K_KIND))
	var K: Dictionary = LordHalls.kind(record, (TH.kinds as Dictionary)[kind], kind, RU.geometry)
	R = R.fork(RealmRng.hash_string(kind) & 0x7fffffff)
	var tier := clampi(int(record.tier), 1, 6)
	var TR: Dictionary = (RU.tiers as Dictionary)[str(tier)]
	var band := SiteSize.band_of(record, K, tier, RU, R.fork(K_BAND))
	var den := band == SiteSize.DEN
	if den:
		TR = SiteSize.rules(RU, band, tier)
	var danger := float(record.danger)
	if danger < 0.0:
		danger = float((RU.tier_rules.danger_from_tier as Array)[tier - 1])
	var amb: Dictionary = ((RU.ambience_by_family as Dictionary).get(family, RU.ambience_by_family.temperate) as Dictionary).duplicate()
	amb.merge(K.get("ambience", {}), true)      # what a kind keeps to in any land (a mount that is dry in the rain)

	var p := {
		format = FORMAT, version = VERSION, site_id = String(record.site_id), seed = seed, kind = kind,
		style = String(K.style), poi = String(record.poi), origin_story = String(K.get("origin_story", record.origin_story)),
		tier = tier, size = band, danger = danger, biome = String(record.biome), family = family, ambience = amb,
		entrance_piece = entrance_of(TH, kind, "" if bool(record.get("first", false)) else String(record.poi)), era_layers = [], faction = "", knobs = knobs.duplicate(true),
		levels = [], links = [], mission = {}, occupants = {}, story = {}, stats = {}, digest = "",
	}
	_eras(p, record, K, knobs, R.fork(K_ERA))
	p.faction = String(record.faction) if String(record.faction) != "" and (TH.factions as Dictionary).has(String(record.faction)) \
		else R.fork(K_FACTION).pick_w(K.get("factions", {}))

	# size: rooms from the tier, levels from the tier clamped into dungeon.depth, storeys for the stacked kinds
	if again > 0:                    # another drawing: other rooms, the same place
		R = R.fork(9000 + again)
	var RS := R.fork(K_SIZE)
	var total := maxi(5, int(round(RS.ir(TR.rooms) * float(K.get("room_scale", 1.0)))))
	var depth: Array = knobs.get("depth", [1, 3])
	var levels := clampi(int(TR.levels), int(depth[0]), int(depth[1]))
	var storeys := maxi(1, int(K.get("storeys_per_level", 1)))
	var ends := K.has("last_style") and not den and int(depth[1]) > 1      # a kind that ends in a place of its own has a way to it
	if ends:
		levels = maxi(levels, 2)
	if den:                  # a den: the mouth and one or two chambers, one level, no stair (site_rules size_bands)
		total = RS.ir(TR.rooms)
		levels = 1
		storeys = 1
	var nlev := levels * storeys
	var min_per := 2 if storeys > 1 or den else 4
	total = maxi(total, nlev * min_per)
	var per := _split_rooms(total, nlev, min_per, RS, storeys > 1)
	var loop_ratio := float(knobs.get("loop_ratio", 0.3))
	# history in the rock: a breach era (a later delving, a collapse, a flood, a squatters' rebuild) turns one middle
	# level into the breaching hand's own structure: miners' drifts under a barrow, natural cave where a hold fell in.
	var breach_level := -1
	var breach_kind := ""
	for e: Dictionary in p.era_layers:
		if String(e.era) == "breach" and nlev >= 3 and storeys == 1:
			var bk: Dictionary = (TH.get("breach_kind", {}) as Dictionary).get(String(e.get("cause", "")), {})
			breach_kind = String(bk.get(String(amb.get("fluid", "")), bk.get("default", "")))
			if breach_kind != "" and (TH.kinds as Dictionary).has(breach_kind) and breach_kind != kind:
				breach_level = R.fork(K_ERA + 50).i(1, nlev - 2)
				e["level"] = breach_level
				e["kind"] = breach_kind
	for i in nlev:
		var lk := kind
		var layer := "builder"
		if i == breach_level:
			lk = breach_kind
			layer = "breach"
		var LK: Dictionary = LordHalls.kind(record, (TH.kinds as Dictionary)[lk], lk, RU.geometry)
		var st := String(LK.get("last_style", LK.style)) if ends and i == nlev - 1 else String(LK.style)      # (a dragon's lair ends in its roost)
		var ctx := {style = st, level = i, n = int(per[i]), kind = LK, geo = LordHalls.geo(record, RU.geometry), first = i == 0,
			last = i == nlev - 1, rng = R.fork(K_LEVEL + i), loop_ratio = loop_ratio, second_way = not den and loop_ratio > 0.0,
			variants = variant_weights(RU, LK) if st == String(LK.style) else {}}
		var over := SiteSize.layout(RU, band)
		if not over.is_empty() and st == String(LK.style):
			ctx.style = String(over.style)
			ctx.variants = over.variants
		var lay := SiteLayouts.build(ctx)
		lay["index"] = i
		lay["kind"] = lk
		lay["style"] = String(ctx.style)
		lay["layer"] = layer
		(p.levels as Array).append(lay)
	# links: the surface to the first entry, each level's way down to the next level's entry
	(p.links as Array).append({id = "K00", from_level = -1, from_room = "", to_level = 0, to_room = String(p.levels[0].entry),
		kind = "surface", oneway = false, shortcut = false})
	for i in range(nlev - 1):
		var a: Dictionary = p.levels[i]
		var b: Dictionary = p.levels[i + 1]
		var lk := String(K.get("links", "stair"))
		(p.links as Array).append({id = "K%02d" % (p.links as Array).size(), from_level = i, from_room = String(a.exit_down),
			to_level = i + 1, to_room = String(b.entry), kind = lk, oneway = false, shortcut = false})
		if String(b.entry) != "":
			var er: Dictionary = b.rooms[b.entry]
			if String(er.role) != "boss":
				er.role = "stair_up" if String(er.role) in ["entrance", "room", "junction"] else String(er.role)

	SiteMission.apply(p, K, TR, knobs, R.fork(K_MISSION))
	for L: Dictionary in p.levels:
		L.edges = (L.edges as Array).filter(func(e: Dictionary) -> bool: return String(e.kind) != "walled")
	_purposes(p, K, R.fork(K_PURPOSE), TH)
	_occupants(p, K, TH, R.fork(K_OCCUPANTS), RU)
	LordHalls.call_in(p, record)
	if record.has("other_lord"):
		p["other_lord"] = String(record.other_lord)      # (LordDeal: his kind's own lives elsewhere in this world)
	SiteJudge.apply(p, {}, TH)   # cloud DB play judge: the kind's own boss, its moment, choice and way out (JUDGE.md)
	p["rev"] = SitePuzzles.REV   # cloud DB: which riddles it has is said by this mark; a kept plan without one keeps those it had
	SiteOwn.give(p, seed)
	_story(p, record, K, R.fork(K_STORY))
	p.stats = stats(p)
	LordHalls.furnish(p, record)
	SitePosts.apply(p)   # cloud DB posts: a price, a held room, a fire, what a den asks (POSTS.md)
	p.digest = digest(p)
	return p


## The rooms of the dungeon split over its levels, unevenly (each level weighted 0.75..1.3; a tower's ground storey
## more) so no two levels, and no two seeds, cut the same; every level keeps at least `min_per`.
static func _split_rooms(total: int, nlev: int, min_per: int, R: SiteRng, wide_base := false) -> Array:
	var w: Array = []
	var sw := 0.0
	for i in nlev:
		var x := 0.75 + R.f() * 0.55
		if wide_base and i == 0:
			x *= 1.7             # a tower's ground storey is its widest: gate, guard rooms, stores
		w.append(x)
		sw += x
	var per: Array = []
	var given := 0
	for i in nlev:
		var k := maxi(min_per, int(floor(total * float(w[i]) / sw)))
		per.append(k)
		given += k
	var i := 0
	while given < total:
		per[i % nlev] = int(per[i % nlev]) + 1
		given += 1
		i += 1
	return per


## The structural variants of a level's layout style: site_rules.json styles.<style>.variants, overridden per kind
## by the theme's `variants` ({} = the style's one plan).
static func variant_weights(RU: Dictionary, LK: Dictionary) -> Dictionary:
	var st: Dictionary = (RU.get("styles", {}) as Dictionary).get(String(LK.get("style", "")), {})
	var w: Dictionary = (st.get("variants", {}) as Dictionary).duplicate()
	var over: Variant = LK.get("variants", null)
	if over is Dictionary:
		for k: String in (over as Dictionary).keys():
			w[k] = float(over[k])
	return w


## The kind for a record: the record's own when the theme has it, else the POI's weights (biome family bias), else
## the origin story's, else the first kind.
static func choose_kind(record: Dictionary, family: String, TH: Dictionary, R: SiteRng) -> String:
	var kinds: Dictionary = TH.get("kinds", {})
	if kinds.has(String(record.kind)):
		return String(record.kind)
	var w: Dictionary = ((TH.get("poi_kind", {}) as Dictionary).get(String(record.poi), {}) as Dictionary).duplicate()
	if w.is_empty():
		w = ((TH.get("origin_kind", {}) as Dictionary).get(String(record.origin_story), {}) as Dictionary).duplicate()
	if w.is_empty():
		for k: String in kinds.keys():
			w[k] = 1.0
	var bias: Dictionary = (TH.get("family_kind_bias", {}) as Dictionary).get(family, {})
	for k: String in w.keys():
		w[k] = float(w[k]) * float(bias.get(k, 1.0))
		if not kinds.has(k) or int(record.tier) < int((kinds[k] as Dictionary).get("min_tier", 1)):
			w.erase(k)
	var pick := R.pick_w(w)
	# a kind may ask for a least tier (kinds.json `tier_min`: no dragon where the mouth says "well within your strength").
	# Drawn again without it, so no other site's draw is touched.
	while pick != "" and w.size() > 1 and int((kinds[pick] as Dictionary).get("tier_min", 1)) > int(record.get("tier", 1)):
		w.erase(pick)
		pick = R.pick_w(w)
	if pick == "":
		var ks := kinds.keys()
		ks.sort()
		return String(ks[0])
	return pick


static func _eras(p: Dictionary, record: Dictionary, K: Dictionary, knobs: Dictionary, R: SiteRng) -> void:
	var max_layers := clampi(int(knobs.get("era_layers", 2)), 1, 2)
	var given: Array = record.get("era_layers", [])
	if not given.is_empty():
		for e: Variant in given:
			if e is Dictionary and (p.era_layers as Array).size() < max_layers:
				(p.era_layers as Array).append((e as Dictionary).duplicate(true))
		return
	var bw: Dictionary = (K.get("builder_cultures", {}) as Dictionary).duplicate()
	var rc := String(record.culture_builder)
	if rc != "" and bw.has(rc):
		bw[rc] = float(bw[rc]) * 4.0
	var builder := R.pick_w(bw)
	var natural := builder == ""
	(p.era_layers as Array).append({era = "builder" if not natural else "formed", culture = builder,
		years_ago = R.i(120, 900) if not natural else R.i(2000, 9000), style = String(K.style)})
	if max_layers >= 2 and R.chance(0.55):
		# a later hand broke in: a delving, a collapse, a flood or a squatters' rebuild
		var breach_w := {"delving": 2.0, "collapse": 2.0, "flood": 1.0 if float(p.ambience.moisture) > 0.4 else 0.2, "rebuild": 1.5}
		var other: Array = (K.get("builder_cultures", {}) as Dictionary).keys()
		other.erase(builder)
		other.erase("")
		other.sort()
		var by: String = R.pick(other) if not other.is_empty() and R.chance(0.6) else ""
		(p.era_layers as Array).append({era = "breach", culture = by, cause = R.pick_w(breach_w),
			years_ago = R.i(20, maxi(21, int((p.era_layers[0] as Dictionary).years_ago) - 40)), style = ""})
	p["history_source"] = String(record.get("history_source", "none")) if not (record.get("history", []) as Array).is_empty() else "derived"


static func _purposes(p: Dictionary, K0: Dictionary, R: SiteRng, TH: Dictionary = {}) -> void:
	for L: Dictionary in p.levels:
		var K: Dictionary = ((TH.get("kinds", {}) as Dictionary).get(String(L.get("kind", "")), K0) as Dictionary)
		var table: Dictionary = K.get("purposes", {})
		var queues := {}
		var ids: Array = (L.rooms as Dictionary).keys()
		ids.sort()
		for id: String in ids:
			var r: Dictionary = L.rooms[id]
			var role := String(r.role)
			var key := role
			if not table.has(key):
				key = "room" if role in ["junction", "set_piece", "side", "reward"] else "room"
			if role == "set_piece" and table.has("set_piece"):
				key = "set_piece"
			if role == "junction" and table.has("junction"):
				key = "junction"
			if role == "side" and table.has("side"):
				key = "side"
			var list: Array = table.get(key, table.get("room", ["room"]))
			if not queues.has(key) or (queues[key] as Array).is_empty():
				queues[key] = R.shuffled(list)
			r.purpose = String((queues[key] as Array).pop_back())
			var feats: Array = (K.get("features", {}) as Dictionary).get(role, (K.get("features", {}) as Dictionary).get("room", []))
			for f: String in feats:
				if R.chance(0.6):
					var has := false
					for x: Dictionary in r.features:
						if String(x.id) == f:
							has = true
					if not has:
						(r.features as Array).append({id = f})


static func _occupants(p: Dictionary, K: Dictionary, TH: Dictionary, R: SiteRng, RU: Dictionary = {}) -> void:
	var fac: Dictionary = (TH.get("factions", {}) as Dictionary).get(String(p.faction), {})
	var swap: Dictionary = (fac.get("biome_swap", {}) as Dictionary).get(String(p.family), {})
	var lists := {}
	var tier := int(p.tier)
	# cloud DB bots: a dweller no stronger than the place (site_rules tier_rules.species_tier: a role's species may be
	# at most `<role>_over` tiers above the site's; the species' own tier, else its archetype's). The proof bots found
	# tier-3 dwellers standing guard in tier-1 sites: steady players could not clear them (docs/cloud/db/BOTS.md).
	var gate: Dictionary = (RU.get("tier_rules", {}) as Dictionary).get("species_tier", {})
	for role: String in ["guard", "lair", "boss"]:
		lists[role] = swap.get(role, fac.get(role, []))
		if gate.has(role + "_over"):
			lists[role] = species_within(lists[role], tier + int(gate[role + "_over"]))
	var packs: Array = []
	var spine: Array = p.mission.get("spine", [])
	for L: Dictionary in p.levels:
		var ids: Array = (L.rooms as Dictionary).keys()
		ids.sort()
		for id: String in ids:
			var r: Dictionary = L.rooms[id]
			var role := String(r.role)
			var line := {}
			if role == "boss":
				line = {role = "boss", count = [1, 1 + (1 if tier >= 4 and not (r.tags as Array).has("roost") else 0)], escort = [tier / 2, tier / 2 + 1]}
			elif role in ["set_piece", "side"] or "set_piece" in (r.tags as Array):
				line = {role = "lair", count = [1, 1 + tier / 2]}
			elif (r.features as Array).any(func(f: Dictionary) -> bool: return String(f.id) == "spiral_stair"):
				continue                          # a stair fills the middle: nobody waits to fight in a stairwell
			elif role in ["hall", "key", "lever", "reward"] or (spine.has(id) and R.chance(0.55)):
				line = {role = "guard", count = [1 + tier / 4, 2 + tier / 3 if tier >= 3 else 2 + tier / 2]}   # cloud DB bots: a hall of three at tier 3 wore most players out
			elif role in ["room", "junction"] and R.chance(0.35):
				line = {role = "wander", count = [1, 2]}
			if line.is_empty() or (r.tags as Array).has("quiet"):
				continue                          # (a landing between two dens: SiteLayouts._roost)
			var src: Array = lists.get("guard" if String(line.role) == "wander" else line.role, [])
			if src.is_empty():
				continue
			line.species = String(R.pick(src))
			line.room = id
			line.level = int(L.index)
			# a boss keeps its own faction's guards about it, never one stock kind for every faction
			var esc: Array = lists.get("guard", [])
			line.live_species = String(R.pick(esc)) if String(line.role) == "boss" and not esc.is_empty() else String(fac.get("live", ""))
			packs.append(line)
	p.occupants = {faction = String(p.faction), packs = packs}


static var _sp_tier: Dictionary = {}
static var _sp_mutex := Mutex.new()


## The species of `list` whose tier is at most `max_tier` (data/monsters species.json `tier`, else its archetype's);
## when none is, the weakest of them (a faction is never left with nobody). Order kept, so a list nothing is cut from
## plans exactly as before.
static func species_within(list: Array, max_tier: int) -> Array:
	if list.is_empty():
		return list
	var out: Array = []
	var low := 99
	for s: Variant in list:
		low = mini(low, species_tier(String(s)))
	for s: Variant in list:
		var t := species_tier(String(s))
		if t <= max_tier or (t == low and low > max_tier):
			out.append(s)
	return out


static func species_tier(sid: String) -> int:
	_sp_mutex.lock()
	if _sp_tier.is_empty():
		var spv: Variant = DataRoot.load_json("monsters/species.json")
		var arv: Variant = DataRoot.load_json("monsters/archetypes.json")
		var sp: Dictionary = ((spv as Dictionary).get("species", spv) as Dictionary) if spv is Dictionary else {}
		var ar: Dictionary = ((arv as Dictionary).get("archetypes", arv) as Dictionary) if arv is Dictionary else {}
		for k: Variant in sp.keys():
			var row: Variant = sp[k]
			if row is Dictionary:
				var a: Variant = ar.get(String((row as Dictionary).get("archetype", "")), {})
				_sp_tier[String(k)] = int((row as Dictionary).get("tier", (a as Dictionary).get("tier", 1) if a is Dictionary else 1))
		_sp_tier["_loaded"] = 1
	var t := int(_sp_tier.get(sid, 1))
	_sp_mutex.unlock()
	return t


static func _story(p: Dictionary, record: Dictionary, K: Dictionary, R: SiteRng) -> void:
	var w: Dictionary = (K.get("reasons", {}) as Dictionary).duplicate()
	var near: Dictionary = record.get("near", {})
	for rr: Variant in near.get("reasons", []):
		if w.has(String(rr)):
			w[String(rr)] = float(w[String(rr)]) * 5.0
	var reason := R.pick_w(w)
	var boss_reward := ""
	for rw: Dictionary in p.mission.get("rewards", []):
		if bool(rw.get("boss", false)):
			boss_reward = String(rw.kind)
	p.story = {
		reason = reason, reward = boss_reward, near = String(near.get("settlement", "")),
		hooks = {notice = "dungeon.notice.%s" % reason, journal_open = "dungeon.journal.%s.open" % reason,
			journal_done = "dungeon.journal.%s.done" % reason, rumour = "dungeon.rumour.%s" % reason,
			deed_clear = "dungeon_cleared", deed_loot = "dungeon_looted"},
		text = {kind = "dungeon.kind.%s" % String(p.kind), entrance = "dungeon.entrance.%s" % String(p.entrance_piece),
			faction = "dungeon.faction.%s" % String(p.faction)},
	}


static func stats(p: Dictionary) -> Dictionary:
	var rooms := 0
	var edges := 0
	var loops := 0
	var dead := 0
	for L: Dictionary in p.levels:
		rooms += (L.rooms as Dictionary).size()
		edges += (L.edges as Array).size()
		var deg := {}
		for e: Dictionary in L.edges:
			if bool(e.loop):
				loops += 1
			deg[e.a] = int(deg.get(e.a, 0)) + 1
			deg[e.b] = int(deg.get(e.b, 0)) + 1
		for id: String in (L.rooms as Dictionary).keys():
			if int(deg.get(id, 0)) == 1:
				dead += 1
	return {rooms = rooms, levels = (p.levels as Array).size(), edges = edges, loops = loops,
		secrets = (p.mission.get("secrets", []) as Array).size(), locks = (p.mission.get("locks", []) as Array).size(),
		traps = (p.mission.get("traps", []) as Array).size(), mechanics = (p.mission.get("mechanics", []) as Array).size(),
		rewards = (p.mission.get("rewards", []) as Array).size(), dead_ends = dead,
		packs = (p.occupants.get("packs", []) as Array).size()}


## JSON-safe copy (vectors and rects become arrays, keys sorted by JSON.stringify).
static func to_json_safe(v: Variant) -> Variant:
	if v is Dictionary:
		var o := {}
		for k: Variant in (v as Dictionary).keys():
			o[String(k)] = to_json_safe((v as Dictionary)[k])
		return o
	if v is Array:
		var a: Array = []
		for x: Variant in (v as Array):
			a.append(to_json_safe(x))
		return a
	if v is Vector3i:
		var v3: Vector3i = v
		return [v3.x, v3.y, v3.z]
	if v is Vector2i:
		var v2: Vector2i = v
		return [v2.x, v2.y]
	if v is Rect2i:
		var r: Rect2i = v
		return [r.position.x, r.position.y, r.size.x, r.size.y]
	if v is float:
		return snappedf(float(v), 0.0001)
	if v is StringName:
		return String(v)
	return v


static func digest(p: Dictionary) -> String:
	var c := p.duplicate()
	c.erase("digest")
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(JSON.stringify(to_json_safe(c), "", true).to_utf8_buffer())
	return ctx.finish().hex_encode()
