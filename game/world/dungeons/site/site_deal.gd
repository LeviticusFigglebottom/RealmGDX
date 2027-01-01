extends RefCounted
## No two places of one country alike (the owner, 1 January 2027). Every kind of place had one lord, so that a country with four barrows
## had four barrow kings, each with the same moment before him and the same way to end it without the sword. In a journey of country number FROM on
##   the kinds   a mouth that may lead to several kinds of place leads to one the country has fewer of, once there are MANY of its first draw
##   the lords   each place has, of those who live in such a place (bosses.json `kinds`, whose halls are measured for it: test_lord_roofs,
##               test_lord_rooms; and judge.json `others`), the one the country has met least; its dwellers are of his following
##   the greats  each place has its own great room (judge.json `greats`), one of its kind's own or one that what befell the place left in it
##               (`lent`: miners broke into the barrow, outlaws wintered in the hold), the one the country has met least; the moment told of
##               is what stands in that room. No two places share lord and great room: SiteDeal.clash counts it.
## The first of a kind keeps the lord the kind is known for, where nobody else has him. What was called (LordHalls), made (SiteMade) or laid out by
## hand (SitePreset) keeps what it is. Marks the records `kind`, `deal`, `faction` and `great`; asked after all those, in SiteDungeonRoster and in
## SiteMouths alike, so that the mouth and what lies below it are one. Pure; the order of the rows decides, no draw of any other is touched.

const FROM := 5                          # RegionSwitch: older journeys keep every lord
const MANY := 2
const Moments := preload("res://world/dungeons/db/site_moments.gd")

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
	Moments.choose(open)
	var greats := {}                          # room -> how many places have it
	var both := {}                            # lord|room -> how many
	for r: Array in rows:
		if not open.has(r[0]) and String((r[0] as Dictionary).get("lord", "")) == "":      # laid out by hand: it has its kind's own
			var own := greats_of(SiteDungeonRoster.kind_of(r[0]))
			if not own.is_empty():
				greats[own[0].room] = int(greats.get(own[0].room, 0)) + 1
				var b := "%s|%s" % [SiteJudge.row(SiteDungeonRoster.kind_of(r[0])).get("boss", ""), own[0].room]
				both[b] = int(both.get(b, 0)) + 1
	for rec: Dictionary in open:
		var k := SiteDungeonRoster.kind_of(rec)
		var great := {}
		if String(SiteDungeonPlanner.head(rec).size) != SiteSize.DEN:
			for g: Dictionary in greats_of(k):
				if great.is_empty() or int(greats.get(g.room, 0)) < int(greats.get(great.room, 0)):
					great = g
		if not great.is_empty():
			greats[great.room] = int(greats.get(great.room, 0)) + 1
		rec["great"] = great
		var best := ""
		var side := ""
		var cost := 0
		for who: String in who_may(k):
			var f := following(who, k, String(rec.get("faction", "")))
			var c := int(lords.get(who, 0)) + 100 * int(both.get("%s|%s" % [who, great.get("room", "")], 0))
			if f == "-" or best != "" and c >= cost:
				continue
			best = who
			side = f
			cost = c
		if best == "":
			continue
		lords[best] = int(lords.get(best, 0)) + 1
		var bg := "%s|%s" % [best, great.get("room", "")]
		both[bg] = int(both.get(bg, 0)) + 1
		if best != String(SiteJudge.row(k).get("boss", "")):
			rec["deal"] = best
			if side != "":
				rec["faction"] = side


## The great rooms a place of `kind` may have: [{room, of (the kind whose room it is), why (what befell the place; "" for its own)}],
## its own first.
static func greats_of(kind: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p: String in (((SiteDungeonPlanner.theme_kinds().kinds as Dictionary).get(kind, {}) as Dictionary).get("purposes", {}) as Dictionary).get("set_piece", []):
		out.append({room = p, of = kind, why = ""})
	for g: Dictionary in (SiteJudge.data().get("lent", {}) as Dictionary).get(kind, []):
		out.append({room = String(g.room), of = String(g.of), why = String(g.why)})
	return out


## The great room dealt to `rec` comes into the plan (after the rooms have their purposes): the first of its set pieces is that room.
static func lay_great(p: Dictionary, rec: Dictionary) -> void:
	if not rec.has("great"):
		return
	var g: Dictionary = rec.great
	var sp: Array = (p.mission as Dictionary).get("set_pieces", [])
	if g.is_empty() or sp.is_empty():
		p.mission["signs"] = true            # (no great room: what one hears of its lord instead)
		return
	var r := SiteMission.room(p, String((sp[0] as Dictionary).room))
	r.purpose = String(g.room)
	r["great_of"] = String(g.of)
	p.mission["great"] = {room = String(sp[0].room), purpose = String(g.room), of = String(g.of), why = String(g.why)}


## What a player would tell of a place: its lord, its moment, and the other way to end it. Two places of one country with one of these
## between them are alike.
static func tells(p: Dictionary) -> String:
	var m: Dictionary = p.mission
	return "%s|%s|%s" % [DbBossBook.pick(p).get("id", ""), (m.get("moment", {}) as Dictionary).get("type", ""), (m.get("choice", {}) as Dictionary).get("ending", "")]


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
