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


static func call_in(p: Dictionary, record: Dictionary) -> void:
	var pk := DbBossBook.boss_pack(p) if called(record) else {}
	if pk.is_empty():
		return
	pk["species"] = BODY
	pk["escort"] = [0, 0]                    # (his fight is measured against him alone; what lives in the other rooms stays)
	((p.mission as Dictionary).boss as Dictionary)["lord"] = {pieces = []}


## Does `p` have the hall it was asked for?
static func stands(p: Dictionary, record: Dictionary) -> bool:
	return not called(record) or not ((((p.get("mission", {}) as Dictionary).get("boss", {}) as Dictionary).get("lord", {}) as Dictionary).get("pieces", []) as Array).is_empty()


static func furnish(p: Dictionary, record: Dictionary) -> bool:
	if not called(record):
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
