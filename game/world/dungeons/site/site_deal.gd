extends RefCounted
## No two places of one country alike (the owner, 1 January 2027). Every kind of place had one lord, so that a country with four barrows
## had four barrow kings, each with the same moment before him and the same way to end it without the sword. In a journey of country number FROM on
##   the kinds   a mouth that may lead to several kinds of place leads to one the country has fewer of, once there are MANY of its first draw
##   the lords   each place has, of those who live in such a place (bosses.json `kinds`, whose halls are measured for it: test_lord_roofs,
##               test_lord_rooms; and judge.json `others`), the one the country has met least; its dwellers are of his following
## The first of a kind keeps the lord the kind is known for, where nobody else has him. What was called (LordHalls), made (SiteMade) or laid out by
## hand (SitePreset) keeps what it is. Marks the records `kind`, `deal` and `faction`; asked after all those, in SiteDungeonRoster and in
## SiteMouths alike, so that the mouth and what lies below it are one. Pure; the order of the rows decides, no draw of any other is touched.

const FROM := 5                          # RegionSwitch: older journeys keep every lord
const MANY := 2

static var planted_alike := false        # (test: nothing is dealt)


static func choose(rows: Array, country: int, world_seed: int) -> void:
	if country < FROM or planted_alike:
		return
	var by_hand := SitePreset.choose(rows.map(func(r: Array) -> Dictionary: return r[0]), world_seed)
	var kinds := {}
	var lords := {}
	var open: Array = []
	for r: Array in rows:
		var rec: Dictionary = r[0]
		if bool(rec.get("first", false)):
			return
		var fixed: bool = String(rec.get("lord", "")) != "" or String(rec.get("preset", "")) != "" or by_hand.has(String(rec.site_id))
		if not fixed:
			open.append(rec)
			if String(rec.get("kind", "")) == "":
				continue
		var k := SiteDungeonRoster.kind_of(rec)
		kinds[k] = int(kinds.get(k, 0)) + 1
		if fixed:
			var who := String(rec.get("lord", "")) if String(rec.get("lord", "")) != "" else String(SiteJudge.row(k).get("boss", ""))
			lords[who] = int(lords.get(who, 0)) + 1
	for rec: Dictionary in open:
		if String(rec.get("kind", "")) != "":
			continue
		var k := SiteDungeonRoster.kind_of(rec)
		if int(kinds.get(k, 0)) >= MANY:
			for other: String in may_lead_to(rec):
				if int(kinds.get(other, 0)) < int(kinds.get(k, 0)):
					k = other
			rec["kind"] = k
		kinds[k] = int(kinds.get(k, 0)) + 1
	for rec: Dictionary in open:
		var k := SiteDungeonRoster.kind_of(rec)
		var best := ""
		var side := ""
		for who: String in who_may(k):
			var f := following(who, k, String(rec.get("faction", "")))
			if f == "-" or best != "" and int(lords.get(who, 0)) >= int(lords.get(best, 0)):
				continue
			best = who
			side = f
		if best == "":
			continue
		lords[best] = int(lords.get(best, 0)) + 1
		if best != String(SiteJudge.row(k).get("boss", "")):
			rec["deal"] = best
			if side != "":
				rec["faction"] = side


## The kinds of place the mouth of `rec` leads to, the likeliest first. No second great dragon: she is called (LordHalls).
static func may_lead_to(rec: Dictionary) -> Array[String]:
	var TH := SiteDungeonPlanner.theme_kinds()
	var w: Dictionary = (TH.get("poi_kind", {}) as Dictionary).get(String(rec.get("poi", "")), {})
	var fam := String(rec.get("family", "")) if String(rec.get("family", "")) != "" else SiteDungeonPlanner.biome_family(String(rec.get("biome", "")))
	var bias: Dictionary = (TH.get("family_kind_bias", {}) as Dictionary).get(fam, {})
	var out: Array[String] = []
	for k: String in w:
		var K: Dictionary = (TH.kinds as Dictionary).get(k, {})
		if k != LordHalls.HERS and not K.is_empty() and float(w[k]) * float(bias.get(k, 1.0)) > 0.0 and int(rec.get("tier", 1)) >= maxi(int(K.get("min_tier", 1)), int(K.get("tier_min", 1))):
			out.append(k)
	out.sort_custom(func(a: String, b: String) -> bool: return float(w[a]) > float(w[b]) or float(w[a]) == float(w[b]) and a < b)
	return out


## Who may be lord in a place of `kind`, the one it is known for first.
static func who_may(kind: String) -> Array[String]:
	var out: Array[String] = []
	var own := String(SiteJudge.row(kind).get("boss", ""))
	if own == "":
		return out
	out.append(own)
	if kind == LordHalls.HERS:
		return out
	var also: Array = (SiteJudge.data().get("others", {}) as Dictionary).get(kind, [])
	for b: Dictionary in DbBossBook.data().get("bosses", []):
		var id := String(b.get("id", ""))
		if not out.has(id) and not b.has("places") and not bool(b.get("region", false)) and not (b.get("bodies", []) as Array).is_empty() and ((b.get("kinds", []) as Array).has(kind) or also.has(id)):
			out.append(id)
	return out


## Whose people live in a place of `kind` under the lord `who`: the side that is his and may live there; "" when any does; "-" when none can.
static func following(who: String, kind: String, given := "") -> String:
	var facs: Array = DbBossBook.def_of(who).get("factions", [])
	if facs.is_empty() or who == String(SiteJudge.row(kind).get("boss", "")) or given != "" and facs.has(given):
		return ""
	if given != "":                          # (Chronicle has said who lives there)
		return "-"
	var K: Dictionary = ((SiteDungeonPlanner.theme_kinds().kinds as Dictionary).get(kind, {}) as Dictionary).get("factions", {})
	var best := "-"
	for f: String in K:
		if facs.has(f) and float(K[f]) > 0.0 and (best == "-" or float(K[f]) > float(K[best])):
			best = f
	if best == "-" and ((SiteJudge.data().get("others", {}) as Dictionary).get(kind, []) as Array).has(who):
		return ""
	return best
