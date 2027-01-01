class_name DelveDanger
extends RefCounted
## Danger that can be read before you go in (docs/cloud/db/DIFFICULTY.md "The reading"): from a site's plan, the
## journey's delve setting and the one reading it (players going down together, their best weapon skill), how
## dangerous the place is for them and how big it is, as signs at the mouth a player sees (bones, banners, claw marks, a
## warning post) and one line for the mouth's prompt and the nearest settlement's talk.
##
##   threat = (base + per_danger x plan.danger) x (1 + per_level x (levels - 1)) x setting.danger_k x the party's growth of the packs
##            x how much worse than its tier its worst pack is (DelveNumbers.worst_pack: the words and the first room agree)
##   might  = players x (1 + best weapon skill level / skill_full)
##   band   = how many of danger.bands the ratio threat / might passes (0 well within .. 4 death waits)
##   size   = the plan's size band (SiteSize; the first band its levels and rooms fit for a plan without one)
## Pure: no nodes, no session. Words from the theme (delve_text.json); core code holds no theme nouns.


static var planted_mumbled := false        # tests: one long row, the danger last of all, as it was


static func _cap(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)


## What stands under the mouth's prompt, a row each: the danger, one sign, the size. (The prompt grows to the left: what was too long in one
## row lost its beginning off the picture.)
static func told(danger: String, mark: String, size: String) -> String:
	if planted_mumbled:
		return "%s: %s; %s" % [_cap(mark), size, danger]
	return DelveSettings.fill(String(DelveSettings.text().get("prompt_reading", "{danger}.\n{sign}.\n{size}")), {danger = _cap(danger), sign = _cap(mark), size = _cap(size)})


## {band, ratio, threat, might, size, levels, rooms, bodies, signs: [String], calm (nothing to warn of), size_row, size_line, danger_line, line, rumour,
## setting, setting_name}. `players` who go down together, `skill` the reader's best weapon skill level, `arm` how the weapon in his hand wounds.
static func reading(plan: Dictionary, profile: Dictionary, players := 1, skill := 0, site_name := "", arm := "") -> Dictionary:
	var D: Dictionary = DelveSettings.doc().get("danger", {})
	var T := DelveSettings.text()
	var levels := maxi(1, (plan.get("levels", []) as Array).size())
	var rooms := 0
	for L: Dictionary in plan.get("levels", []):
		rooms += (L.get("rooms", {}) as Dictionary).size()
	var n := clampi(players, 1, int((profile.get("party", {}) as Dictionary).get("max_players", 4)))
	var numbers := DelveNumbers.pack_mult(profile, n) / maxf(DelveNumbers.pack_mult(profile, 1), 0.01)   # the party's growth (danger_k holds the rest)
	var threat := (float(D.get("base", 0.5)) + float(D.get("per_danger", 2.5)) * clampf(float(plan.get("danger", 0.3)), 0.0, 1.0)) \
		* (1.0 + float(D.get("per_level", 0.12)) * float(levels - 1)) * float(profile.get("danger_k", 1.0)) * numbers * DelveNumbers.worst_pack(plan, arm)
	var might := float(n) * (1.0 + clampf(float(skill) / maxf(1.0, float(D.get("skill_full", 40.0))), 0.0, 1.0))
	var ratio := threat / maxf(might, 0.1)
	var band := 0
	for b: Variant in D.get("bands", []):
		if ratio > float(b):
			band += 1
	# the size is the plan's own band (SiteSize: den, hold, delve, deep delve; one source with the kinds part), its
	# words the kind and the band (SiteSize.mouth_line); a plan without a band falls back to levels and rooms
	var size := -1
	var order: Array = (SiteDungeonPlanner.rules().get("size_bands", {}) as Dictionary).get("order", [])
	if String(plan.get("size", "")) != "":
		size = order.find(String(plan.size))
	if size < 0:
		size = 0
		var sb: Array = D.get("size_bands", [])
		for i in sb.size():
			if levels <= int((sb[i] as Dictionary).get("levels", 99)) and rooms <= int((sb[i] as Dictionary).get("rooms", 9999)):
				size = i
				break
			size = i
	var ctx := {levels = levels, rooms = rooms, site = site_name}
	var size_line := SiteSize.mouth_line(plan)
	if size_line == "":
		size_line = DelveSettings.fill(_at(T.get("size_bands", []), size), ctx)
	var danger_line := _at(T.get("danger_bands_party" if n > 1 else "danger_bands", []), band)
	var signs: Array[String] = []
	var ds := _at(T.get("danger_signs", []), band)
	if ds != "":
		signs.append(ds)
	var fs := String((T.get("faction_signs", {}) as Dictionary).get(String(plan.get("faction", "")), T.get("faction_sign_default", "")))
	if fs != "":
		signs.append(fs)
	var calm := band < int(D.get("signs_from", 2))
	var sid := String(profile.get("id", ""))
	var size_row := size_line
	if not bool(profile.get("is_default", true)):
		size_row += " " + DelveSettings.fill(String(T.get("setting_word", "({name})")), {name = DelveSettings.name_of(sid)})
	var line := told(danger_line, ", ".join(signs) if planted_mumbled else fs if calm and fs != "" else ds, size_row)
	var rsize := SiteSize.label(plan)              # "an ice cavern, a delve" reads in a rumour; the mouth line is longer
	rsize = rsize.left(1).to_lower() + rsize.substr(1) if rsize != "" else size_line
	var rumour := DelveSettings.fill(String(T.get("rumour", "")), {site = site_name, size = rsize, danger_plain = _at(T.get("danger_plain", []), band)}) \
		if site_name != "" else ""
	var weak := weakness_of(plan) if rumour != "" else ""
	var weak_line := String((T.get("rumour_weak", {}) as Dictionary).get(weak, ""))
	if weak_line != "":
		rumour += " " + weak_line       # the proof bots (BOTS.md): the wrong weapon loses a fair fight, so the town tells
	return {
		band = band, ratio = snappedf(ratio, 0.001), threat = snappedf(threat, 0.001), might = snappedf(might, 0.001),
		size = size, levels = levels, rooms = rooms, bodies = DelveNumbers.bodies_top(DelveNumbers.packs_for(plan, profile, n)),
		signs = signs, calm = calm, size_row = size_row, size_line = size_line, danger_line = danger_line, line = line, rumour = rumour,
		weakness = weak, setting = sid, setting_name = DelveSettings.name_of(sid),
	}


## The kind of harm the place's dwellers fear most, over its packs, the boss left out (his weakness is his own to be
## learnt): first among what any weapon does (cut, pierce, crush: weak and resist both count) when one stands WEAK_MIN
## over the worst of the other two, else another harm (heat, cold, ...) they take WEAK_OTHER times over; "" when none does.
const WEAK_MIN := 1.4
const WEAK_OTHER := 1.5
const ARMS := ["crush", "cut", "pierce"]
static var _md: MonsterData = null

static func monsters() -> MonsterData:
	if _md == null:
		var md := MonsterData.new()           # (whole before anybody sees it: a level is made on a worker)
		md.load_all()
		_md = md
	return _md


static func weakness_of(plan: Dictionary) -> String:
	monsters()
	var sum := {}
	var n := 0.0
	for pk: Dictionary in (plan.get("occupants", {}) as Dictionary).get("packs", []):
		if String(pk.get("role", "")) == "boss":
			continue
		var res: Dictionary = _md.resolve_species(String(pk.get("species", "")))
		if not bool(res.get("ok", false)):
			continue
		n += 1.0
		var m: Dictionary = res.get("matter", {})
		var took: Dictionary = (m.get("resist", {}) as Dictionary).duplicate()
		took.merge(m.get("weak", {}) as Dictionary, true)
		for dt: String in took:
			sum[dt] = float(sum.get(dt, 0.0)) + float(took[dt]) - 1.0
	if n <= 0.0:
		return ""
	var hi := ""
	var worst := INF
	for dt: String in ARMS:
		var v := 1.0 + float(sum.get(dt, 0.0)) / n
		worst = minf(worst, v)
		if hi == "" or v > 1.0 + float(sum.get(hi, 0.0)) / n:
			hi = dt
	if (1.0 + float(sum.get(hi, 0.0)) / n) >= WEAK_MIN * maxf(worst, 0.05):
		return hi
	var best := ""
	var ids := sum.keys()
	ids.sort()
	for dt: String in ids:
		if not ARMS.has(dt) and 1.0 + float(sum[dt]) / n >= WEAK_OTHER and (best == "" or float(sum[dt]) > float(sum[best])):
			best = dt
	return best


static func _at(arr: Variant, i: int) -> String:
	if not (arr is Array) or (arr as Array).is_empty():
		return ""
	return String((arr as Array)[clampi(i, 0, (arr as Array).size() - 1)])
