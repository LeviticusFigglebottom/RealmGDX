extends RefCounted
## Where in the world the places SiteComposer lays out stand: in a journey of country number FROM on, one of each idea of IDEAS, at the
## mouth nearest to the journey's own village that leads to its kind. A place that was called a lord's (LordHalls) or is laid out by
## hand (SitePreset.choose) keeps what it is; so does every place of an older journey, to the voxel. Asked after LordHalls.choose,
## in SiteDungeonRoster and in SiteMouths alike, so that the mouth and what lies below it are one.
## Pure; no draw: the nearest is the nearest.

const FROM := 3                          # RegionSwitch: the first country number whose journeys have them
const IDEAS := {"bearers_fire": 1, "undermining": 1, "pumps": 1}      # idea -> which of its places (the ones looked at)

const ALWAYS := ["bearers_fire"]        # these stand in every such journey, behind another mouth where none leads to their kind

static var planted_nobody := false       # (test: none is placed)


static func choose(rows: Array, region_plan: Dictionary, country: int) -> void:
	if country < FROM or planted_nobody:
		return
	var by_hand := SitePreset.choose(rows.map(func(r: Array) -> Dictionary: return r[0]), int(region_plan.get("seed", 0)))
	var home := _home(region_plan)
	var at := {}
	for s: Variant in region_plan.get("sites", []):
		if s is Dictionary and (s as Dictionary).get("pos") is Vector2:
			at[String((s as Dictionary).get("id", ""))] = ((s as Dictionary).pos as Vector2).distance_to(home)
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
				var may: Dictionary = draws.get(String(rec.get("poi", "")), {})
				if may.has(kind):
					c += 1.0e6
				elif ALWAYS.has(idea):           # (a journey begun among other towns may have no such mouth in all its country: wizard, seed 1)
					c += 1.0e7 if may.has("crypt") else 1.0e8
				else:
					continue
			if c < cost or c == cost and sid < String(best.get("site_id", "~")):
				cost = c
				best = rec
		if not best.is_empty():
			best["preset"] = SiteComposer.id_of(idea, int(IDEAS[idea]))


## Where the journey's own village stands.
static func _home(region_plan: Dictionary) -> Vector2:
	for h: Variant in region_plan.get("hamlets", []):
		if h is Dictionary and bool((h as Dictionary).get("hub", false)) and (h as Dictionary).get("pos") is Vector2:
			return (h as Dictionary).pos
	return Vector2.ZERO
