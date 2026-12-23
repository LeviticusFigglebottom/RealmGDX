class_name SiteSize
extends RefCounted
## The size of a site dungeon, readable from outside (cloud DB "kinds and sizes", docs/cloud/db/KINDS.md): a band
## from the smallest den (one or two chambers past the mouth, a few minutes) through a hold and a delve to a deep
## delve of many levels (hours). Bands are core data (data/dungeons/site_rules.json `size_bands`: the tiers each
## spans, the den's own rules, the minutes a first visit takes); their names and the mouth's line are theme text
## (site_text.json `sizes`, kinds' `a_name`); a kind's share of dens is theme data (kinds.json `sizes.den`).
##   SiteSize.band_of(record, K, tier, RU, R)  the band the planner gives a site (a den only at tier 1, by the kind's
##                                             share, on the plan's own SiteRng fork; a record's `size` wins)
##   SiteSize.rules(RU, band, tier)            the tier row the planner and the lint use (the den's own for a den)
##   SiteSize.band(plan)                       a plan's band ("" plans written before bands: from its tier)
##   SiteSize.mouth_line(plan) / label(plan)   what the mouth's prompt and the entry banner say of kind and size
##   SiteSize.entrance_scale(plan, data)       how much bigger or smaller the entrance piece stands for its band
## Pure; no theme nouns (ids only).

const DEN := "den"
const TEXT_SUB := "dungeons/site_text.json"


static func bands(RU: Dictionary) -> Dictionary:
	return RU.get("size_bands", {}) as Dictionary


## The band a depth tier falls in (the first non-den band whose tiers span it).
static func band_of_tier(RU: Dictionary, tier: int) -> String:
	var B := bands(RU)
	for b: Variant in B.get("order", []):
		var id := String(b)
		if id == DEN:
			continue
		var t: Array = (B.get(id, {}) as Dictionary).get("tiers", [])
		if t.size() == 2 and tier >= int(t[0]) and tier <= int(t[1]):
			return id
	return ""


## The band of a site to plan. `R` is a fork the caller gives (drawn from only when the kind has a den share).
static func band_of(record: Dictionary, K: Dictionary, tier: int, RU: Dictionary, R: SiteRng) -> String:
	var B := bands(RU)
	var want := String(record.get("size", ""))
	if want != "" and B.has(want):
		return want
	var share := float((K.get("sizes", {}) as Dictionary).get(DEN, 0.0))
	var den_tiers: Array = (B.get(DEN, {}) as Dictionary).get("tiers", [])
	if share > 0.0 and den_tiers.size() == 2 and tier >= int(den_tiers[0]) and tier <= int(den_tiers[1]) and R.chance(share):
		return DEN
	return band_of_tier(RU, tier)


## The tier row of `band` at `tier`: a den's own rules over tier 1's (so a key it leaves out keeps tier 1's), else the
## tier's row of site_rules.json.
static func rules(RU: Dictionary, band: String, tier: int) -> Dictionary:
	var TR: Dictionary = ((RU.get("tiers", {}) as Dictionary).get(str(clampi(tier, 1, 6)), {}) as Dictionary).duplicate(true)
	var own: Dictionary = (bands(RU).get(band, {}) as Dictionary).get("rules", {})
	for k: String in own.keys():
		TR[k] = own[k]
	return TR


## The plan's band; a plan from before bands reads by its tier.
static func band(plan: Dictionary, RU: Dictionary = {}) -> String:
	var b := String(plan.get("size", ""))
	if b != "":
		return b
	return band_of_tier(RU if not RU.is_empty() else SiteDungeonPlanner.rules(), int(plan.get("tier", 1)))


## The band's layout override ({} when the band keeps the kind's own style): a den is one short trail of chambers.
static func layout(RU: Dictionary, band: String) -> Dictionary:
	var B: Dictionary = bands(RU).get(band, {})
	if String(B.get("style", "")) == "":
		return {}
	return {style = String(B.style), variants = B.get("variants", {})}


## Minutes a careful first visit takes, [lo, hi] ([] when the band has none).
static func minutes(plan: Dictionary, RU: Dictionary = {}) -> Array:
	var R2 := RU if not RU.is_empty() else SiteDungeonPlanner.rules()
	return (bands(R2).get(band(plan, R2), {}) as Dictionary).get("minutes", [])


# ------------------------------------------------------------------ words (theme text)

static func _text() -> Dictionary:
	return SiteDungeonStory.text()


## The band's name ("den", "deep delve"), from the theme.
static func band_name(plan: Dictionary) -> String:
	var S: Dictionary = (_text().get("sizes", {}) as Dictionary).get(band(plan), {})
	return String(S.get("name", ""))


## The kind with its article ("an ice cavern"), from the theme; "" when it has none.
static func kind_name(plan: Dictionary) -> String:
	var KT: Dictionary = (_text().get("kinds", {}) as Dictionary).get(String(plan.get("kind", "")), {})
	return String(KT.get("a_name", ""))


## What is read at the mouth: the kind and the size in one line ("an ice cavern; a delve, three levels down, an
## hour and more"). "" when the theme has no words for it.
static func mouth_line(plan: Dictionary) -> String:
	var T := _text()
	var S: Dictionary = (T.get("sizes", {}) as Dictionary).get(band(plan), {})
	var line := String(S.get("mouth", ""))
	var kn := kind_name(plan)
	if line == "" or kn == "":
		return ""
	var levels := (plan.get("levels", []) as Array).size()
	var rooms := 0
	for L: Variant in plan.get("levels", []):
		rooms += ((L as Dictionary).get("rooms", {}) as Dictionary).size()
	var nums: Array = T.get("numbers", [])
	var lw := String(nums[levels]) if levels < nums.size() else str(levels)
	var cw := String(nums[maxi(rooms - 1, 1)]) if maxi(rooms - 1, 1) < nums.size() else str(rooms - 1)
	var form: Dictionary = T.get("size_line", {})
	var out := String(form.get("join", "{kind}; {size}")).replace("{kind}", kn).replace("{size}", line)
	out = out.replace("{levels}", lw).replace("{chambers}", cw)
	out = out.replace("{level_s}", String(form.get("plural", "s")) if levels != 1 else "")
	out = out.replace("{chamber_s}", String(form.get("plural", "s")) if rooms - 1 != 1 else "")
	return out


## The short label the entry banner carries ("Ice cavern, a delve").
static func label(plan: Dictionary) -> String:
	var kn := kind_name(plan)
	var bn := band_name(plan)
	if kn == "" or bn == "":
		return ""
	var form: Dictionary = _text().get("size_line", {})
	var out := String(form.get("label", "{kind}, a {band}")).replace("{kind}", kn).replace("{band}", bn)
	return out.substr(0, 1).to_upper() + out.substr(1)


## The mouth line of the site dungeon in slot `slot` of `site_dungeons` (ValleySiteDungeons; "" when none): what the
## mouth's interact prompt adds after the place's name.
static func mouth_line_for_slot(site_dungeons: Object, slot: int) -> String:
	if site_dungeons == null or slot <= 0 or not site_dungeons.has_method(&"site_for_slot"):
		return ""
	var site: Dictionary = site_dungeons.call(&"site_for_slot", slot)
	return mouth_line(site.get("plan", {})) if not site.is_empty() else ""


## The entrance piece's scale for the plan's band (entrances.json `sizes.<band>`; 1.0 when none).
static func entrance_scale(plan: Dictionary, entrance_data: Dictionary) -> float:
	var b := String(plan.get("size", ""))
	if b == "":
		return 1.0
	return clampf(float((entrance_data.get("sizes", {}) as Dictionary).get(b, 1.0)), 0.5, 1.5)


## Waymark stones the entrance piece sets beside its approach for the plan's band (entrances.json `marks`), 0..4.
static func entrance_marks(plan: Dictionary, entrance_data: Dictionary) -> int:
	var b := String(plan.get("size", ""))
	return clampi(int((entrance_data.get("marks", {}) as Dictionary).get(b, 0)), 0, 4)


## Lint: every band of site_rules has a name and a mouth line in the theme text, and every kind of `kinds` an
## `a_name`. Returns the misses ([] = clean).
static func lint(RU: Dictionary, kinds: Dictionary, T: Dictionary) -> Array[String]:
	var miss: Array[String] = []
	var B := bands(RU)
	var order: Array = B.get("order", [])
	if order.is_empty() or not order.has(DEN):
		miss.append("bands:order")
	for b: Variant in order:
		if not B.has(String(b)):
			miss.append("band:%s" % String(b))
		var S: Dictionary = (T.get("sizes", {}) as Dictionary).get(String(b), {})
		if String(S.get("name", "")) == "" or String(S.get("mouth", "")) == "":
			miss.append("size_text:%s" % String(b))
	var den_rules: Dictionary = (B.get(DEN, {}) as Dictionary).get("rules", {})
	if int(den_rules.get("levels", 0)) != 1 or (den_rules.get("rooms", []) as Array).size() != 2 or int((den_rules.get("rooms", [0, 0]) as Array)[1]) > 4:      # (a den is seen through in a few minutes)
		miss.append("den:rules")
	for k: Variant in (kinds.get("kinds", {}) as Dictionary).keys():
		if String(((T.get("kinds", {}) as Dictionary).get(String(k), {}) as Dictionary).get("a_name", "")) == "":
			miss.append("a_name:%s" % String(k))
		var den := float(((kinds.kinds[k] as Dictionary).get("sizes", {}) as Dictionary).get(DEN, 0.0))
		if den < 0.0 or den > 0.8:
			miss.append("den_share:%s" % String(k))
	return miss
