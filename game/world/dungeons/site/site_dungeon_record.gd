class_name SiteDungeonRecord
extends RefCounted
## The frozen input of a site dungeon plan: one row per dungeon site, normalised from whichever world layer placed
## it (a region plan site / DungeonRoster spec, an atlas DungeonSite, later a Chronicle SiteDescriptor). The record
## carries the site's own seed; the planner never reads a world seed (GAME_PLAN 3.3). History comes in as data
## (`history`: era events from the world layer); until Chronicle exports dungeon eras, the record derives at most
## two era layers from the site seed and the region's culture, and says so (`history_source`).
##
## Record: {site_id, seed, poi, origin_story, kind ("" = planner chooses), tier 1..6, danger 0..1, biome, family,
##          culture_builder, culture_now, faction ("" = planner chooses), era_layers [..], history [..],
##          near {settlement, name, reasons [..]}, history_source}

const FORMAT := "realm-site-dungeon-record"


static func blank() -> Dictionary:
	return {format = FORMAT, site_id = "", seed = 0, poi = "", origin_story = "", kind = "", tier = 1, danger = 0.0,
		biome = "", family = "", culture_builder = "", culture_now = "", faction = "", era_layers = [], history = [],
		near = {}, history_source = "none"}


## From any Dictionary carrying at least {id|site_id, seed}; unknown keys are ignored.
static func from_dict(d: Dictionary) -> Dictionary:
	var r := blank()
	r.site_id = String(d.get("site_id", d.get("id", "")))
	r.seed = int(d.get("seed", 0))
	r.poi = String(d.get("poi", ""))
	r.origin_story = String(d.get("origin_story", d.get("origin", "")))
	r.kind = String(d.get("kind", ""))
	r.tier = clampi(int(d.get("tier", d.get("depth_tier", 1))), 1, 6)
	r.danger = clampf(float(d.get("danger", -1.0)), -1.0, 1.0)
	r.biome = String(d.get("biome", ""))
	r.family = String(d.get("family", ""))
	r.culture_builder = String(d.get("culture_builder", d.get("culture", "")))
	r.culture_now = String(d.get("culture_now", ""))
	r.faction = String(d.get("faction", ""))
	r.history = (d.get("history", []) as Array).duplicate(true) if d.get("history") is Array else []
	r.era_layers = (d.get("era_layers", []) as Array).duplicate(true) if d.get("era_layers") is Array else []
	r.near = (d.get("near", {}) as Dictionary).duplicate(true) if d.get("near") is Dictionary else {}
	r.history_source = String(d.get("history_source", "chronicle" if not (r.history as Array).is_empty() else "none"))
	return r


## From a DungeonRoster spec (region plan site): tier from the roster's `depth`, origin story from its POI map.
static func from_roster_spec(spec: Dictionary, region_culture := "") -> Dictionary:
	var r := from_dict({
		site_id = spec.get("id", ""), seed = spec.get("seed", 0), poi = spec.get("poi", ""),
		origin_story = spec.get("origin_story", ""), tier = spec.get("depth_tier", spec.get("depth", 1)),
		biome = spec.get("biome", ""), culture = region_culture,
	})
	return r


## From an atlas DungeonSite (docs/prod/worldgen/RECORDS.md "Dungeon site") and, when known, its kingdom's culture.
static func from_atlas_site(site: Dictionary, kingdom_culture := "", near_settlement: Dictionary = {}) -> Dictionary:
	var r := from_dict({
		site_id = site.get("id", ""), seed = site.get("seed", 0), poi = site.get("poi", ""),
		origin_story = site.get("origin", ""), tier = site.get("depth_tier", 1), danger = site.get("danger", -1.0),
		biome = site.get("biome", ""), culture = kingdom_culture,
	})
	if not near_settlement.is_empty():
		r.near = {settlement = str(near_settlement.get("id", "")), name = str(near_settlement.get("name", "")),
			tier = str(near_settlement.get("tier", "")), reasons = []}
	return r


## A canonical one-line key of the record (for digests and caches).
static func key(r: Dictionary) -> String:
	return "%s|%d|%s|%s|%s|%d|%s|%s|%s" % [r.site_id, int(r.seed), r.poi, r.origin_story, r.kind, int(r.tier), r.biome,
		r.culture_builder, r.faction]
