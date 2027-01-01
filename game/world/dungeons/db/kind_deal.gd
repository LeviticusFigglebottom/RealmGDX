class_name KindDeal
extends RefCounted
## What kinds of place a world has (the lead, 1 January 2027: yes, in number 5). A mouth's ground allows several kinds (kinds.json `poi_kind`) and
## each mouth drew its own without asking the others: in twelve worlds of twelve mouths seven of the 28 kinds stood nowhere, and with them
## their lords. In a journey of country number FROM on, where the ground leaves a choice, a kind that does not stand in this world yet goes
## before one that does, and the rare one has more of a chance than its weight (its root). Ground that allows one kind only keeps it: what
## stands on no ground here (sewer, siege tunnel, ziggurat, lava depth) needs a ground first (WORLDGEN).
## Asked after LordHalls and SiteMade, whose places keep what they are, and before LordDeal. SiteMouths.heads and SiteDungeonRoster ask alike.

const FROM := LordDeal.FROM
const KEY := 0x1D8B

static var planted_nobody := false       # (test: every mouth draws for itself, as before)


static func choose(rows: Array, region_plan: Dictionary, country: int) -> void:
	if country < FROM or planted_nobody:
		return
	var world_seed := int(region_plan.get("seed", 0))
	var home := SiteDungeonRoster.SiteMade._home(region_plan)
	var at := {}
	for s: Variant in region_plan.get("sites", []):
		if s is Dictionary and (s as Dictionary).get("pos") is Vector2:
			at[String((s as Dictionary).get("id", ""))] = ((s as Dictionary).pos as Vector2).distance_to(home)
	var by_hand := SitePreset.choose(rows.map(func(r: Array) -> Dictionary: return r[0]), world_seed)
	var stands := {}
	var free: Array = []
	for r: Array in rows:
		var rec: Dictionary = r[0]
		var laid := String(rec.get("preset", by_hand.get(String(rec.site_id), "")))
		var may := allowed(rec) if laid == "" and not bool(rec.get("first", false)) and String(rec.get("lord", "")) == "" and String(rec.get("kind", "")) == "" else {}
		if may.size() > 1:
			free.append([float(at.get(String(rec.site_id), INF)), String(rec.site_id), rec, may])
			continue
		var kind := String(SitePreset.doc(laid).get("kind", "")) if laid != "" else ""
		stands[kind if kind != "" else SiteDungeonRoster.kind_of(rec)] = true
	free.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]) or float(a[0]) == float(b[0]) and String(a[1]) < String(b[1]))
	for f: Array in free:
		var rec2: Dictionary = f[2]
		var own := SiteDungeonRoster.kind_of(rec2)
		var w := {}
		for k: String in (f[3] as Dictionary):
			if not stands.has(k):
				w[k] = sqrt(float(f[3][k]))
		var kind2 := SiteRng.new(int(rec2.seed), KEY).pick_w(w) if not w.is_empty() else own
		if kind2 != own:
			rec2["kind"] = kind2
		stands[kind2] = true


## The kinds the ground of `rec` allows, kind -> weight: what its land all but rules out (a tenth and less) is left out, and what asks for a
## harder place than this (kinds.json `min_tier`, `tier_min`).
static func allowed(rec: Dictionary) -> Dictionary:
	var TH := SiteDungeonPlanner.theme_kinds()
	var kinds: Dictionary = TH.get("kinds", {})
	var fam := String(rec.get("family", ""))
	if fam == "":
		fam = SiteDungeonPlanner.biome_family(String(rec.get("biome", "")))
	var bias: Dictionary = (TH.get("family_kind_bias", {}) as Dictionary).get(fam, {})
	var out := {}
	var draws: Dictionary = (TH.get("poi_kind", {}) as Dictionary).get(String(rec.get("poi", "")), {})
	for k: String in draws:
		var K: Dictionary = kinds.get(k, {})
		var tier := int(rec.get("tier", 1))
		if not K.is_empty() and float(draws[k]) > 0.0 and float(bias.get(k, 1.0)) > 0.1 and tier >= int(K.get("min_tier", 1)) and tier >= int(K.get("tier_min", 1)):
			out[k] = float(draws[k]) * float(bias.get(k, 1.0))
	return out
