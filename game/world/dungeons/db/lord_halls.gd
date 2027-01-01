class_name LordHalls
extends RefCounted
## Where in the world the lords' fights stand (the lead, 30 December 2026: at least one pillar troll in every new world, within a day's
## ride of a town). A journey of country number FROM on has one place that is called his: the nearest mine, cave or den to a village that
## may be his. It is laid out by the same planner, with a hall wide and high enough for him, his body in it, and the four pillars.
## No place of an older journey is asked, and no other place of a new one: they come out voxel for voxel as they did (test_db_lord_halls).
##   choose(rows, country, world_seed)   marks the row's record: `lord` = "pillar_troll", and its kind, so that the mouth and the plan agree
##   geo(record, geo) / kind(record, K, id, geo)   the measures of his hall, for the level it is on
##   fits(record)   and every other lord of such a journey has a roof he can raise his arm under (site_rules geometry.lord_fit)
##   call_in(plan, record)   his body in place of the one drawn
##   furnish(plan, record)   the pieces; false when the hall came out too narrow (SiteDungeonPlanner.plan then prefers another try)

const FROM := 3                          # RegionSwitch: the first country number whose journeys have them
const LORD := "pillar_troll"              # theme-lint: ok (the id of his row in bosses.json)
const BODY := "cave_troll"               # theme-lint: ok (the data's own body of that lord; bosses.json pillar_troll `bodies`)
const TIERS := [1, 3]
const HALL := 300                        # voxels: no narrower (18.75 m)
const HALF := [154, 168]
const CEIL := 94                         # with the pillar over his shoulder he is 5.8 m high (lord_tops.json `carries`)
const HIGH := 144                       # of a level of that place: his hall may lie on its upper floor (128 is the rule)
const GAP := 144
const HIGHEST := 160                      # ... and with an arch over that

const ARCH := 14                         # what a vault or a dome may take from the height at the sides

static var planted_nobody := false       # (test: nobody is called)
static var planted_low := false          # (test: the halls are as high as they ever were)


static func choose(rows: Array, country: int, world_seed: int) -> void:
	if country < FROM or planted_nobody:
		return
	var kinds: Array = DbBossBook.def_of(LORD).get("kinds", [])
	var draws: Dictionary = SiteDungeonPlanner.theme_kinds().get("poi_kind", {})
	var by_hand := SitePreset.choose(rows.map(func(r: Array) -> Dictionary: return r[0]), world_seed)      # (those keep what was laid out for them, but where a world has no other cave)
	var best: Dictionary = {}
	var cost := INF
	for r: Array in rows:
		var rec: Dictionary = r[0]
		if bool(rec.get("first", false)) or (r[2] as Dictionary).is_empty():
			continue
		var tier := int(rec.get("tier", 1))
		var kind := String(rec.get("kind", ""))
		if kind == "":
			kind = SiteDungeonRoster.kind_of(rec)
		var drawn := kinds.has(kind)
		if not drawn:                        # a mouth that might have led to one of his kinds, in a world where none does
			kind = ""
			var may: Dictionary = draws.get(String(rec.get("poi", "")), {})
			for k: String in may:
				if kinds.has(k) and (kind == "" or float(may[k]) > float(may[kind]) or float(may[k]) == float(may[kind]) and k < kind):
					kind = k
			if kind == "":
				continue
		# near a village before all; a place too deep for a first great fight only where there is no other
		var c := float((r[2] as Dictionary).get("way_m", 0.0)) + (0.0 if tier >= int(TIERS[0]) and tier <= int(TIERS[1]) else 1.0e5 * absf(tier - 2.0)) + (0.0 if drawn else 1.0e7) + (1.0e8 if by_hand.has(String(rec.site_id)) else 0.0)
		if c < cost or c == cost and String(rec.site_id) < String((best.get("rec", {}) as Dictionary).get("site_id", "~")):
			cost = c
			best = {rec = rec, kind = kind}
	if not best.is_empty():
		(best.rec as Dictionary)["lord"] = LORD
		(best.rec as Dictionary)["kind"] = best.kind
		if by_hand.has(String(best.rec.site_id)):
			(best.rec as Dictionary)["in_place_of"] = String(by_hand[String(best.rec.site_id)])      # (it may turn up at another mouth of that world)
	_choose_hers(rows, by_hand)


const HERS := "dragon_roost"              # theme-lint: ok (the kind whose lord is an event for the whole country: bosses.json `region`)
const HER_TIERS := [3, 5]
const HER_WAY_M := 700.0                 # so far from a village, if it may be: seen from there and spoken of, and not at its fence

## The great dragon is met in every new journey (the lead, 30 December): where no place of it was drawn as a roost, one is hers. The best of
## the mouths that may be one, of the third tier to the fifth, and of those one at some way from a village, whose people are to speak of
## her (DbBossRegion). One laid out by hand or called the troll's stays what it is while there is any other.
static func _choose_hers(rows: Array, by_hand: Dictionary) -> void:
	var draws: Dictionary = SiteDungeonPlanner.theme_kinds().get("poi_kind", {})
	var best := {}
	var cost := INF
	for r: Array in rows:
		var rec: Dictionary = r[0]
		if bool(rec.get("first", false)) or (r[2] as Dictionary).is_empty() or called(rec):
			continue
		var tier := int(rec.get("tier", 1))
		var kind := String(rec.get("kind", ""))
		if (kind if kind != "" else SiteDungeonRoster.kind_of(rec)) == HERS and tier >= int(HER_TIERS[0]) and not by_hand.has(String(rec.site_id)):
			return                               # one was drawn: she lives there
		var may: Dictionary = draws.get(String(rec.get("poi", "")), {})
		var c := absf(float((r[2] as Dictionary).get("way_m", 0.0)) - HER_WAY_M) + (0.0 if tier >= int(HER_TIERS[0]) and tier <= int(HER_TIERS[1]) else 1.0e6 * absf(tier - 4.0)) \
			+ (0.0 if may.has(HERS) else (1.0e5 if String(rec.get("origin_story", "")) == "cave" else 1.0e7)) + (1.0e8 if by_hand.has(String(rec.site_id)) else 0.0)
		if c < cost or c == cost and String(rec.site_id) < String((best.get("site_id", "~"))):
			cost = c
			best = rec
	if best.is_empty():
		return
	best["kind"] = HERS
	best["tier"] = maxi(int(HER_TIERS[0]), int(best.get("tier", 1)))
	if by_hand.has(String(best.site_id)):
		best["in_place_of"] = String(by_hand[String(best.site_id)])


## Is the place planned as `p` a great dragon's of a new journey: a roost laid out for her, her stones in it?
static func hers(p: Dictionary) -> bool:
	return String(p.get("kind", "")) == HERS and not ((((p.get("mission", {}) as Dictionary).get("boss", {}) as Dictionary).get("lord", {}) as Dictionary).get("pieces", []) as Array).is_empty()


static func called(record: Dictionary) -> bool:
	return String(record.get("lord", "")) == LORD


## Is `record` of a journey whose halls are made for the lords in them (SiteDungeonRoster.rows_of marks its records `fits`)?
static func fits(record: Dictionary) -> bool:
	return bool(record.get("fits", false)) and not planted_low


static func geo(record: Dictionary, g: Dictionary) -> Dictionary:
	if called(record):
		return g.merged({"boss_half": HALF, "level_height": HIGHEST if fits(record) else HIGH}, true)
	if not fits(record):
		return g
	return g.merged({"level_height": HIGH, "boss_half": (g.get("lord_fit", {}) as Dictionary).get("half", g.get("boss_half", HALF))}, true)


## `lord_h` goes on to his room (SiteLayouts), and the builder keeps so much air over the floor he is fought on, however the rock swells.
static func kind(record: Dictionary, K: Dictionary, id: String, g: Dictionary) -> Dictionary:
	var out := K.merged({"boss_ceil": CEIL}, true) if called(record) else K
	if not fits(record):
		return out
	var F: Dictionary = g.get("lord_fit", {})
	var h := CEIL + 4 if called(record) else int((F.get("by_kind", {}) as Dictionary).get(id, F.get("high", 0)))
	var last := String((F.get("last_style", {}) as Dictionary).get(id, ""))
	if last != "" and not called(record):
		out = out.merged({"last_style": last}, true)
	return out.merged({"boss_ceil": maxi(int(out.get("boss_ceil", 0)), h + ARCH), "lord_h": h, "lord_more": int((F.get("more", {}) as Dictionary).get(id, 0))}, true) if h > 0 else out


## Is the lord of the place planned as `p` the one who was called there?
static func has_come(p: Dictionary) -> bool:
	return ((p.get("mission", {}) as Dictionary).get("boss", {}) as Dictionary).has("lord") and String(DbBossBook.boss_pack(p).get("species", "")) == BODY


static func call_in(p: Dictionary, record: Dictionary) -> void:
	var pk := DbBossBook.boss_pack(p) if called(record) else {}
	if pk.is_empty():
		return
	pk["species"] = BODY
	pk["escort"] = [0, 0]                    # (his fight is measured against him alone; what lives in the other rooms stays)
	((p.mission as Dictionary).boss as Dictionary)["lord"] = {pieces = []}


const WATERS := ["lake", "pool", "sunken_pool"]

## What belongs to him is in his hall (site_rules geometry.lord_fit `wants`): who lives in water has some, round the floor he is fought on
## or knee-deep over it; who serves an altar sees it from there (SiteDressingRooms.his_altar).
static func _his_own(p: Dictionary) -> void:
	var pk := DbBossBook.boss_pack(p)
	if pk.is_empty():
		return
	var W: Dictionary = ((SiteDungeonPlanner.rules().geometry as Dictionary).get("lord_fit", {}) as Dictionary).get("wants", {})
	var want := String(W.get(String(DbBossBook.pick(p).get("id", "")), ""))
	var r: Dictionary = p.levels[int(pk.level)].rooms[String(pk.room)]
	if want == "" or WATERS.has(want) and String(r.shape) in ["cistern", "chasm"]:
		return
	var feats: Array = r.features
	for f: Dictionary in feats:
		if WATERS.has(want) and WATERS.has(String(f.id)) or want == String(f.id):
			return
	feats.append({id = want})


const STONES_M := 196                    # voxels from the middle: as far out as a man may stand behind them, for the body turns inside them
const STONE_HALF := 20

## A roost laid out for the great one is hers, with her stones in it: she comes through the roof (LordRoost).
static func _roost(p: Dictionary) -> void:
	var pk := DbBossBook.boss_pack(p)
	if pk.is_empty():
		return
	var r: Dictionary = p.levels[int(pk.level)].rooms[String(pk.room)]
	if not (r.get("tags", []) as Array).has("roost") or String((DbBossBook.pick(p).get("hall", {}) as Dictionary).get("play", "")) != "roost":
		return
	var boss: Dictionary = (p.mission as Dictionary).boss
	boss["lord"] = {pieces = LordPieces.bow(r, 3, STONES_M, STONE_HALF)}
	if LordPieces.violations(p).is_empty():
		pk["escort"] = [0, 0]                # (her fight is measured against her alone; what lives in the other rooms stays)
	else:
		boss.erase("lord")


## Does `p` have the hall it was asked for?
static func stands(p: Dictionary, record: Dictionary) -> bool:
	return not called(record) or not ((((p.get("mission", {}) as Dictionary).get("boss", {}) as Dictionary).get("lord", {}) as Dictionary).get("pieces", []) as Array).is_empty()


static func furnish(p: Dictionary, record: Dictionary) -> bool:
	if not called(record):
		if fits(record):
			_roost(p)
			_his_own(p)
		return true
	var pk := DbBossBook.boss_pack(p)
	if pk.is_empty() or String(DbBossBook.pick(p).get("id", "")) != LORD:
		return false
	var r: Dictionary = p.levels[int(pk.level)].rooms[String(pk.room)]
	var d: Vector3i = (r.hi as Vector3i) - (r.lo as Vector3i)
	if mini(d.x, d.z) < HALL:
		return false
	var lord: Dictionary = p.mission.boss.lord
	lord["pieces"] = LordPieces.square(r, GAP)
	if LordPieces.violations(p).is_empty():
		return true
	lord["pieces"] = []
	return false
