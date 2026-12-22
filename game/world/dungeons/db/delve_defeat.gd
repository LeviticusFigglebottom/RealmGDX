class_name DelveDefeat
extends RefCounted
## Defeat that becomes a story (docs/cloud/db/DIFFICULTY.md "Falling below"): what happens when the player falls in a
## site dungeon. It extends the valley's defeat (ValleyDefeat: combat.defeat_outcomes, wounds, the purse and the
## clock) rather than standing beside it: the journey's enabled outcomes choose among four stories of the place,
##   dragged_out        a companion came down after you (rescued; only with a companion in your party)
##   found_by_passerby  someone from the nearest settlement found you at the mouth, for a small price (rescued | debt)
##   robbed_at_mouth    the dwellers threw you out, lighter of purse (robbed)
##   taken_prisoner     dwellers that keep prisoners held you most of a day; you got loose (captured; theme `captors`)
## weighted by the delve setting (data/dungeons/db/delve_settings.json `defeat`). Every story sets you down at the mouth
## you went in by and is remembered: the save (SiteDungeonSave `delve_marks` / `delve_falls`), the journal, the notice
## feed and the talk of the settlement nearest the mouth (DelveRecord). Bounded: never death, at most half the purse,
## at most 14 hours. The draw is SiteRng on the site's own seed and the fall's number (raw_rng_lint clean).

const KEY := 0xFA11


## The plan of one fall. `ctx`: {enabled: Array (combat.defeat_outcomes), companion: String (a companion's name, ""
## alone), coin: int (purse, copper), falls: int (falls in this place before), site: String, near: String}.
## Returns {outcome, hours, hp, coin_taken, debt_cp, who, captors, text, journal, rumour, needs}.
static func resolve(profile: Dictionary, plan: Dictionary, ctx: Dictionary) -> Dictionary:
	var D: Dictionary = DelveSettings.doc().get("defeat", {})
	var T := DelveSettings.text()
	var sid := String(profile.get("id", DelveSettings.default_id()))
	var w: Dictionary = ((D.get("weights", {}) as Dictionary).get(sid, {}) as Dictionary).duplicate()
	var enabled: Array = ctx.get("enabled", ["robbed", "debt", "captured", "rescued"])
	var needs: Dictionary = D.get("needs", {})
	var faction := String(plan.get("faction", ""))
	var keeps := (T.get("captors", []) as Array).has(faction)
	var companion := String(ctx.get("companion", ""))
	for o: Variant in w.keys():
		var need := String(needs.get(String(o), ""))
		var ok := false
		for alt: String in need.split("|", false):
			ok = ok or enabled.has(alt)
		if not ok or (String(o) == "dragged_out" and companion == "") or (String(o) == "taken_prisoner" and not keeps):
			w[o] = 0.0
	var R := SiteRng.new(int(plan.get("seed", 0)), KEY).fork(int(ctx.get("falls", 0)))
	var outcome := ""
	var total := 0.0
	for o: Variant in w.keys():
		total += float(w[o])
	if total > 0.0:
		var keys := w.keys()
		keys.sort()
		var r := R.f() * total
		for o: Variant in keys:
			r -= float(w[o])
			if r <= 0.0 and float(w[o]) > 0.0:
				outcome = String(o)
				break
	if outcome == "":
		outcome = String(D.get("fallback", "found_by_passerby"))
	var wake: Dictionary = (D.get("wake", {}) as Dictionary).get(outcome, {})
	var coin := maxi(0, int(ctx.get("coin", 0)))   # theme-lint: ok (ValleyDefeat's plan keys)
	var debt := int(wake.get("debt_cp", 0))
	var taken := mini(coin, mini(coin / 2, int(floor(float(coin) * clampf(float(wake.get("coin_share", 0.0)), 0.0, 0.5)))) + debt)   # theme-lint: ok (ValleyDefeat's plan keys)
	var captors := String((T.get("captor_words", {}) as Dictionary).get(faction, T.get("captor_default", "")))
	var who := companion if outcome == "dragged_out" else String(T.get("passer_default", ""))
	var near := String(ctx.get("near", ""))
	var words := {who = who, site = String(ctx.get("site", "")), near = near if near != "" else String(T.get("passer_default", "")),
		captors = captors, hours = int(wake.get("hours", 0))}
	var row: Dictionary = (T.get("defeat", {}) as Dictionary).get(outcome, {})
	return {
		outcome = outcome, setting = sid,
		hours = clampi(int(wake.get("hours", 0)), 0, 14), hp = clampf(float(wake.get("hp", 0.4)), 0.1, 1.0),
		coin_taken = taken, debt_cp = debt, who = who, captors = captors,
		text = DelveSettings.fill(String(row.get("wake", "")), words),
		journal = DelveSettings.fill(String(row.get("journal", "")), words),
		rumour = DelveSettings.fill(String(row.get("rumour", "")), words),
		needs = String(needs.get(outcome, "")),
	}


## The valley's defeat plan (ValleyDefeat.resolve's shape) turned into this fall's: its outcome, hours, health and
## purse are the story's; the wound drawn by the valley's rules is kept (combat.wounds is the journey's).
static func merge(valley_plan: Dictionary, fall: Dictionary) -> Dictionary:
	var out := valley_plan.duplicate(true)
	out["outcome"] = StringName(String(fall.get("needs", "rescued")).split("|")[0])
	out["delve_outcome"] = String(fall.get("outcome", ""))
	out["hours"] = int(fall.get("hours", 0))
	out["hp"] = float(fall.get("hp", 0.4))
	out["coin_taken"] = int(fall.get("coin_taken", 0))   # theme-lint: ok (ValleyDefeat's plan keys)
	out["text"] = String(fall.get("text", ""))
	out["delve"] = fall.duplicate(true)
	return out
