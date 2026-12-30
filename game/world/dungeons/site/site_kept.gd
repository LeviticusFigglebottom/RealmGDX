class_name SiteKept
extends RefCounted
## A dungeon somebody has been in, or has an errand to, keeps the plan it was made by: its rooms, doors, chests and foes stand
## where they stood, whatever the planner has learnt since. The save keeps, beside the site's record, {rev, plan}
## (SiteDungeonSave.kept, DUNG[255] `plans`): the plan itself, packed, so that no later planner has to know the earlier ones.
## Three cases when a world is loaded:
##   the save has the plan          it is that plan
##   a record, but no plan by it    a save of a published playtest: the planner of that one makes it (site/first: 21 December
##                                  2026, site/second: 23 December), told apart by what the session's part of the save holds
##   no record                      nobody has been there: today's planner, and the plan is kept from the first step on
## A site's plan before what has happened there since (SiteAfter lays that over it anew each time).

const REV := 3                                 # 1, 2: the planners of site/first and site/second; raise it when the planner changes
const First := preload("res://world/dungeons/site/first/first_planner.gd")
const Second := preload("res://world/dungeons/site/second/second_planner.gd")
static var planted_strange := false            # tests: a plan of a kind nobody knows any more is laid all the same
const MOST := 8 * 1024 * 1024                  # bytes a plan may unpack to


static func pack(plan: Dictionary) -> String:
	var raw := JSON.stringify(JSON.from_native(plan), "", false, true).to_utf8_buffer()
	return "%d:%s" % [raw.size(), Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_ZSTD))]


## {} when `s` is not a plan (a damaged save: the planner then makes one).
static func unpack(s: String) -> Dictionary:
	var n := s.get_slice(":", 0).to_int()
	if n <= 0 or n > MOST:
		return {}
	var raw := Marshalls.base64_to_raw(s.get_slice(":", 1)).decompress(n, FileAccess.COMPRESSION_ZSTD)
	if raw.size() != n:
		return {}
	var v: Variant = JSON.to_native(JSON.parse_string(raw.get_string_from_utf8()))
	if not (v is Dictionary) or not ((v as Dictionary).get("levels") is Array) or not ((v as Dictionary).get("mission") is Dictionary):
		return {}
	return v


## Puts the kept plans into a roster just made (ValleySession.ensure_site_dungeon_roster), and makes sure that every site with a
## record has one from now on.
static func lay(session: Object, roster: Dictionary) -> void:
	var save := SiteDungeonSave.of(session)
	var plans: Variant = roster.get("plans_by_site_id")
	if save == null or not (plans is Dictionary):
		return
	var recs: Dictionary = roster.get("records_by_site_id", {})
	var kinds: Dictionary = SiteDungeonPlanner.theme_kinds().get("kinds", {})
	var base: Dictionary = roster.get("after_base", {})
	for id: String in save.site_ids():
		if not (plans as Dictionary).has(id) or (roster.get("kept", {}) as Dictionary).has(id):
			continue
		var row: Dictionary = save.kept.get(id, {})
		var was := unpack(String(row.get("plan", ""))) if row.has("plan") else {}
		var rev := int(row.get("rev", session.get(&"site_plans_rev")))
		if was.is_empty() and rev < REV and recs.has(id):
			was = of_rev(rev, recs[id], ((plans as Dictionary)[id] as Dictionary).get("knobs", {}))
		if row.has("plan") and not was.is_empty() and not kinds.has(String(was.get("kind", ""))) and not planted_strange:
			(roster.get_or_add("kept", {}) as Dictionary)[id] = true      # its kind came with a mod that is off: today's plan stands
			if not row.has("away"):                                       # for it; the save keeps the other for when it is on again
				row["away"] = true
				save.moved[id] = true
			continue
		if row.has("away"):
			row.erase("away")
			save.moved[id] = true
		if not was.is_empty():
			base.erase(id)                      # (laid over a plan that is not this place's)
			(plans as Dictionary)[id] = was
		(roster.get_or_add("kept", {}) as Dictionary)[id] = true
		if not row.has("plan"):
			save.kept[id] = {"rev": rev if not was.is_empty() else REV, "plan": pack(was if not was.is_empty() else _bare(roster, id))}


## By the session's part of a save: which published build wrote it (the seed of the home ground came between the two).
static func rev_of(shared: Dictionary) -> int:
	return int(shared.get("site_plans_rev", 2 if shared.has("home_land_seed") else 1))


## The plan an earlier planner makes, with the two things today's builder and rules ask of a plan: the name of its size, and
## whether its rooms are narrower than a fight is wide today (`snug`).
static func of_rev(rev: int, rec: Dictionary, knobs: Dictionary) -> Dictionary:
	var p: Dictionary = First.plan(rec, knobs) if rev <= 1 else Second.plan(rec, knobs)
	p["size"] = "hold" if int(p.tier) <= 2 else ("delve" if int(p.tier) <= 4 else "deep_delve")
	if rev <= 1:
		p["snug"] = true
	return p


static func _bare(roster: Dictionary, id: String) -> Dictionary:
	return (roster.get("after_base", {}) as Dictionary).get(id, (roster.plans_by_site_id as Dictionary)[id])
