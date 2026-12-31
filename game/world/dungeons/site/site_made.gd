extends RefCounted
## Where in the world the places SiteComposer lays out stand: in a journey of country number FROM on, one of each idea of IDEAS, at the
## mouth nearest to the journey's own village that leads to its kind; the barrow, where a country has no mouth of its kind at all, at
## the best of those of INSTEAD. A place that was called a lord's (LordHalls) or is laid out by
## hand (SitePreset.choose) keeps what it is; so does every place of an older journey, to the voxel. Asked after LordHalls.choose,
## in SiteDungeonRoster and in SiteMouths alike, so that the mouth and what lies below it are one.
## Pure; no draw: the nearest is the nearest.

const FROM := 3                          # RegionSwitch: the first country number whose journeys have them
const IDEAS := {"bearers_fire": 1}      # idea -> which of its places (the ones finished and looked at; undermining and pumps wait for theirs)
## The one that stands in every new journey, and the mouths it takes, the likeliest first, where none leads to its kind. None with
## the mouth inside a body of its own: what stands over it would tell of another place.
const INSTEAD := {"bearers_fire": ["crypt", "cave_mouth", "monster_lair", "sinkhole", "ice_cave", "sacrificial_altar", "abandoned_mine", "sunken_temple"]}      # theme-lint: ok (kinds of mouth, the plan's ids)

static var planted_nobody := false       # (test: none is placed)


static func choose(rows: Array, region_plan: Dictionary, country: int) -> void:
	if country < FROM or planted_nobody:
		return
	var by_hand := SitePreset.choose(rows.map(func(r: Array) -> Dictionary: return r[0]), int(region_plan.get("seed", 0)))
	var home := _home(region_plan)
	var at := {}
	var housed := {}
	for s: Variant in region_plan.get("sites", []):
		if s is Dictionary and (s as Dictionary).get("pos") is Vector2:
			at[String((s as Dictionary).get("id", ""))] = ((s as Dictionary).pos as Vector2).distance_to(home)
			housed[String((s as Dictionary).get("id", ""))] = bool((s as Dictionary).get("in_body", false))
	var draws: Dictionary = SiteDungeonPlanner.theme_kinds().get("poi_kind", {})
	var ideas: Dictionary = SiteComposer.data().get("ideas", {})
	for idea: String in IDEAS:
		var kind := String((ideas.get(idea, {}) as Dictionary).get("kind", ""))
		if kind == "":
			continue
		var best := {}
		var cost := INF
		for r: Array in rows:
			var rec: Dictionary = r[0]
			var sid := String(rec.site_id)
			if bool(rec.get("first", false)) or by_hand.has(sid) or not at.has(sid) or String(rec.get("lord", "")) != "" or String(rec.get("kind", "")) != "" or String(rec.get("preset", "")) != "":
				continue
			# one whose mouth leads there already before one whose mouth only might
			var c := float(at[sid])
			if SiteDungeonRoster.kind_of(rec) != kind:
				if not (draws.get(String(rec.get("poi", "")), {}) as Dictionary).has(kind):
					var n := (INSTEAD.get(idea, []) as Array).find(String(rec.get("poi", "")))
					if n < 0 or housed[sid]:
						continue
					c += 1.0e6 * (n + 1)
				c += 1.0e6
			if c < cost or c == cost and sid < String(best.get("site_id", "~")):
				cost = c
				best = rec
		if not best.is_empty():
			best["preset"] = SiteComposer.id_of(idea, int(IDEAS[idea]))
			if cost >= 2.0e6:                    # (the mouth is one of its kind, as its people's word for it)
				best["kind"] = kind


## Where the journey's own village stands.
static func _home(region_plan: Dictionary) -> Vector2:
	for h: Variant in region_plan.get("hamlets", []):
		if h is Dictionary and bool((h as Dictionary).get("hub", false)) and (h as Dictionary).get("pos") is Vector2:
			return (h as Dictionary).pos
	return Vector2.ZERO
