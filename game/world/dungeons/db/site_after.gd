class_name SiteAfter
extends RefCounted
## Life after a site dungeon (docs/cloud/db/AFTER.md): the pure model. When the player clears a site (or fights in it
## and leaves it half done) the place does not stand frozen: over the following days it moves along a small state
## machine chosen by its kind, its region and who lives near:
##   entered  -> reinforced                      (left half done: the survivors call friends and fill the gaps)
##   cleared  -> looted | resettled | guarded | haunted | retaken | quiet
##   looted   -> retaken | resettled | quiet
##   resettled -> retaken | guarded,  quiet -> retaken | resettled
##   reinforced, haunted, retaken: hostile, they wait for the player; clearing them again sends the site back to
##   cleared, `secured` (the town takes heart: the friendly outcomes weigh secured_bonus times more next time).
## Rules and caps: data/dungeons/db/after_rules.json (core, no theme words). Who comes, with what weight, per kind:
## data/themes/<theme>/dungeons/after.json (a kind it does not name uses its default tables). Everything here is a
## pure function of (rows, site contexts, day, world seed): draws on RealmRng STREAM_TRV_NEWS keyed by the site id,
## the day and the row's generation; no node, no session, no global RNG. SiteAfterLive is the glue to the session.
##
## A row (one per site where something happened), whole numbers and strings only (canonical in the save):
##   {state, since (day it entered the state), gen (changes the world made), who (text.who key), faction (who holds
##    it after a change of hands; "" = the plan's own), occ (the generation the occupants were planned at),
##    clears (times the player cleared it), secured (0/1), prev (the state before)}

const RULES_REL := "dungeons/db/after_rules.json"
const THEME_SUB := "dungeons/after.json"
const CONDS := ["reward_left", "unburied", "near_town", "big"]
const FRIENDLY := ["resettled", "guarded"]
const ROW_INTS := ["since", "gen", "occ", "clears", "secured"]
const ROW_STRS := ["state", "who", "faction", "prev"]
const OCC_KEY := 0xAF7E      # SiteRng key of an overlay's occupant plan (forked by the row's occ)

static var _rules_cache: Dictionary = {}
static var _theme_cache: Dictionary = {}
static var _theme_cache_id := ""


static func rules() -> Dictionary:
	if _rules_cache.is_empty():
		var v: Variant = DataRoot.load_json(RULES_REL)
		_rules_cache = v if v is Dictionary else {}
	return _rules_cache


static func theme() -> Dictionary:
	if _theme_cache.is_empty() or _theme_cache_id != ThemeData.active_id():
		var v: Variant = ThemeData.load_json(THEME_SUB)
		_theme_cache = v if v is Dictionary else {}
		_theme_cache_id = ThemeData.active_id()
	return _theme_cache


static func cap(key: String, R: Dictionary = {}) -> float:
	var RR := R if not R.is_empty() else rules()
	return float((RR.get("caps", {}) as Dictionary).get(key, 0))


static func is_hostile(state: String, R: Dictionary = {}) -> bool:
	var RR := R if not R.is_empty() else rules()
	return bool(((RR.get("states", {}) as Dictionary).get(state, {}) as Dictionary).get("hostile", false))


static func new_row(state: String, day: int) -> Dictionary:
	return {state = state, since = day, gen = 0, who = "", faction = "", occ = 0, clears = 0, secured = 0, prev = ""}


## The transition table of `kind` in `state`: the kind's own when the theme names one, else the default's.
static func table(kind: String, state: String, T: Dictionary = {}) -> Array:
	var TT := T if not T.is_empty() else theme()
	var k: Dictionary = (TT.get("kinds", {}) as Dictionary).get(kind, {})
	if k.get(state) is Array:
		return k[state]
	var d: Variant = (TT.get("default", {}) as Dictionary).get(state, [])
	return d if d is Array else []


## The bands that may move into an empty site of `kind` held by `faction`: the kind's factions (kinds.json) when it
## has them, else after.json's newcomers for it, else its default_newcomers; less the band that was there; only
## bands the theme can field (`known`: kinds.json factions). {} when none.
static func newcomers(kind: String, faction: String, kind_factions: Dictionary, known: Dictionary, T: Dictionary = {}) -> Dictionary:
	var TT := T if not T.is_empty() else theme()
	var pool: Dictionary = kind_factions
	if pool.is_empty():
		pool = ((TT.get("kinds", {}) as Dictionary).get(kind, {}) as Dictionary).get("newcomers", {})
	if pool.is_empty():
		pool = TT.get("default_newcomers", {})
	var out := {}
	for f: Variant in pool.keys():
		if String(f) != faction and known.has(String(f)) and float(pool[f]) > 0.0:
			out[String(f)] = float(pool[f])
	return out


## True when a row may move on `day`: its state moves on its own (chance > 0), it has been in it min_days (and the
## cool-down since its last change), and it has not changed max_gen times already.
static func eligible(row: Dictionary, day: int, R: Dictionary = {}) -> bool:
	var RR := R if not R.is_empty() else rules()
	var st: Dictionary = (RR.get("states", {}) as Dictionary).get(String(row.get("state", "")), {})
	if float(st.get("chance", 0.0)) <= 0.0:
		return false
	if int(row.get("gen", 0)) >= int(cap("max_gen", RR)):
		return false
	var wait := int(st.get("min_days", 0))
	if int(row.get("gen", 0)) > 0:
		wait = maxi(wait, int(cap("cooldown_days", RR)))
	return day - int(row.get("since", day)) >= wait


static func _cond(c: String, ctx: Dictionary) -> bool:
	return c == "" or bool(ctx.get(c, false))


## The weighted options of a row on its table: conditions met, hostile ones dropped when the world already holds
## max_hostile hostile sites, a change of hands only when someone can move in, friendly ones weighed up once the
## player has secured the site. [{to, w, who}]
static func options(row: Dictionary, ctx: Dictionary, hostile_full: bool, R: Dictionary = {}, T: Dictionary = {}) -> Array:
	var RR := R if not R.is_empty() else rules()
	var out: Array = []
	for e_v: Variant in table(String(ctx.get("kind", "")), String(row.get("state", "")), T):
		if not (e_v is Dictionary):
			continue
		var e: Dictionary = e_v
		var to := String(e.get("to", ""))
		if not (RR.get("states", {}) as Dictionary).has(to) or not _cond(String(e.get("if", "")), ctx):
			continue
		if hostile_full and is_hostile(to, RR):
			continue
		if to == "retaken" and (ctx.get("newcomers", {}) as Dictionary).is_empty():
			continue
		if to == "haunted" and not bool(ctx.get("haunt_ok", false)):
			continue
		if to == "reinforced" and String(ctx.get("faction", "")) == "":
			continue
		var w := float(e.get("w", 0.0))
		if int(row.get("secured", 0)) != 0 and to in FRIENDLY:
			w *= cap("secured_bonus", RR)
		if w > 0.0:
			out.append({to = to, w = w, who = String(e.get("who", ""))})
	return out


static func _ent(site_id: String) -> int:
	return RealmRng.hash_string("site_after|" + site_id)


## One day of the world: every eligible row rolls its state's chance; at most changes_per_day of those that pass
## change (in an order drawn from the day, so the cap favours no site), each by its table. Mutates `rows`; returns
## the changes [{site_id, from, to, who, faction, gen}] in the order they happened. `ctxs`: site_id -> context
## (SiteAfterLive.context): {kind, faction, newcomers, haunt_ok, reward_left, unburied, near_town, big}.
static func step_day(rows: Dictionary, ctxs: Dictionary, day: int, wseed: int, R: Dictionary = {}, T: Dictionary = {}) -> Array:
	var RR := R if not R.is_empty() else rules()
	var TT := T if not T.is_empty() else theme()
	var ids: Array = rows.keys()
	ids.sort()
	var hostile_n := 0
	for id: Variant in ids:
		if is_hostile(String((rows[id] as Dictionary).get("state", "")), RR):
			hostile_n += 1
	var cand: Array = []
	for id: Variant in ids:
		var row: Dictionary = rows[id]
		if not ctxs.has(id) or not eligible(row, day, RR):
			continue
		var ch := float(((RR.states as Dictionary).get(String(row.state), {}) as Dictionary).get("chance", 0.0))
		if RealmRng.draw_f01(wseed, _ent(String(id)), RealmRng.STREAM_TRV_NEWS, day, 1 + int(row.get("gen", 0))) < ch:
			cand.append([RealmRng.hash_string("%s|%d" % [String(id), day]), String(id)])
	cand.sort()
	var changes: Array = []
	var cap_n := int(cap("changes_per_day", RR))
	for c: Array in cand:
		if changes.size() >= cap_n:
			break
		var id := String(c[1])
		var row: Dictionary = rows[id]
		var ctx: Dictionary = ctxs[id]
		var opts := options(row, ctx, hostile_n >= int(cap("max_hostile", RR)), RR, TT)
		if opts.is_empty():
			continue
		var ws: Array = []
		for o: Dictionary in opts:
			ws.append(float(o.w))
		var pick := RealmRng.pick_weighted(ws, wseed, _ent(id), RealmRng.STREAM_TRV_NEWS, day, 50 + int(row.get("gen", 0)))
		var o: Dictionary = opts[maxi(pick, 0)]
		var ch := apply(row, String(o.to), String(o.who), ctx, day, wseed, RR, TT)
		ch["site_id"] = id
		if is_hostile(String(o.to), RR):
			hostile_n += 1
		changes.append(ch)
	return changes


## Moves `row` to `to` on `day` (a change the world made): who comes, who holds it now. Returns {from, to, who,
## faction, gen}.
static func apply(row: Dictionary, to: String, who: String, ctx: Dictionary, day: int, wseed: int, R: Dictionary = {}, T: Dictionary = {}) -> Dictionary:
	var TT := T if not T.is_empty() else theme()
	var from := String(row.get("state", ""))
	row.prev = from
	row.state = to
	row.since = day
	row.gen = int(row.get("gen", 0)) + 1
	row.who = who
	match to:
		"retaken":
			var pool: Dictionary = ctx.get("newcomers", {})
			var ks: Array = pool.keys()
			ks.sort()
			var ws: Array = []
			for k: Variant in ks:
				ws.append(float(pool[k]))
			var i := RealmRng.pick_weighted(ws, wseed, _ent(String(ctx.get("site_id", ""))), RealmRng.STREAM_TRV_NEWS, day, 90 + int(row.gen))
			row.faction = String(ks[maxi(i, 0)]) if not ks.is_empty() else String(ctx.get("faction", ""))
			row.occ = int(row.gen)
		"haunted":
			row.faction = String(TT.get("haunt_faction", ""))
			row.occ = int(row.gen)
	return {from = from, to = to, who = who, faction = String(row.get("faction", "")), gen = int(row.gen)}


## The player fought in `site_id` and left a pack dead, the place not cleared: a row "entered" (or its clock reset).
## Only a site with no row yet, or one still "entered", counts. True when a row was made or refreshed.
static func on_entered(rows: Dictionary, site_id: String, day: int) -> bool:
	if site_id == "":
		return false
	if not rows.has(site_id):
		rows[site_id] = new_row("entered", day)
		return true
	var row: Dictionary = rows[site_id]
	if String(row.state) != "entered":
		return false
	row.since = day
	return true


## The player cleared `site_id`: a new row "cleared", or a hostile row sent back to cleared and secured (the
## newcomers, the risen dead, the reinforcements cleared out). Returns {changed, from, again}.
static func on_cleared(rows: Dictionary, site_id: String, day: int, R: Dictionary = {}) -> Dictionary:
	if site_id == "":
		return {changed = false, from = "", again = false}
	if not rows.has(site_id):
		var r := new_row("cleared", day)
		r.clears = 1
		rows[site_id] = r
		return {changed = true, from = "", again = false}
	var row: Dictionary = rows[site_id]
	var from := String(row.state)
	if from == "cleared":
		return {changed = false, from = from, again = false}
	var again := is_hostile(from, R)
	row.prev = from
	row.state = "cleared"
	row.since = day
	row.clears = int(row.get("clears", 0)) + 1
	if again:
		row.secured = 1
	return {changed = true, from = from, again = again}


# ------------------------------------------------------------------ the occupants of a site that changed hands

## `plan` with its occupants as the row has them: a shallow copy (so whoever built a level from the old one can tell
## it changed) carrying `after_key`; when the row's faction is not the plan's, the packs are planned again for that
## faction (SiteDungeonPlanner's own pack rules, on a SiteRng of the plan's seed forked by the row's occ).
static func overlay_plan(plan: Dictionary, row: Dictionary, TH: Dictionary = {}) -> Dictionary:
	var p := plan.duplicate()
	p["after_key"] = key_of(row)
	var fac := String(row.get("faction", ""))
	if fac == "" or fac == String(plan.get("faction", "")):
		return p
	var THH := TH if not TH.is_empty() else SiteDungeonPlanner.theme_kinds()
	if not (THH.get("factions", {}) as Dictionary).has(fac):
		return p
	p["faction"] = fac
	var K: Dictionary = (THH.get("kinds", {}) as Dictionary).get(String(plan.get("kind", "")), {})
	SiteDungeonPlanner._occupants(p, K, THH, SiteRng.new(int(plan.get("seed", 0)), OCC_KEY).fork(int(row.get("occ", 0))))
	if SiteStage.on(plan):
		SiteDungeonPlanner._stage(p, K, THH, SiteDungeonPlanner.rules())
	return p


static func key_of(row: Dictionary) -> String:
	return "%s|%d|%d" % [String(row.get("faction", "")), int(row.get("occ", 0)), int(row.get("gen", 0))]


# ------------------------------------------------------------------ save shape

## The canonical save form of the after state ({} when no site has a row: the save keeps its old shape).
static func canon(after: Dictionary) -> Dictionary:
	var sites: Dictionary = after.get("sites", {})
	if sites.is_empty():
		return {}
	var ids: Array = sites.keys()
	ids.sort()
	var out_sites := {}
	for id: Variant in ids:
		var row: Dictionary = sites[id]
		var o := {}
		for k: String in ROW_STRS:
			o[k] = String(row.get(k, ""))
		for k: String in ROW_INTS:
			o[k] = int(row.get(k, 0))
		out_sites[String(id)] = o
	return {day = int(after.get("day", 0)), sites = out_sites}


## Reads a saved after state. {ok, after, error}: a row with an unknown state, a non-whole number or a missing
## field is refused (the save is not half read).
static func read(d: Variant, R: Dictionary = {}) -> Dictionary:
	var RR := R if not R.is_empty() else rules()
	if d == null or (d is Dictionary and (d as Dictionary).is_empty()):
		return {ok = true, after = {}, error = ""}
	if not (d is Dictionary) or not ((d as Dictionary).get("sites") is Dictionary):
		return {ok = false, after = {}, error = "after is not {day, sites}"}
	var dd: Dictionary = d
	if not _whole(dd.get("day", 0)):
		return {ok = false, after = {}, error = "after.day is not a whole number"}
	var sites := {}
	for id: Variant in (dd.sites as Dictionary).keys():
		var row: Variant = dd.sites[id]
		if not (row is Dictionary):
			return {ok = false, after = {}, error = "after.sites.%s is not a Dictionary" % String(id)}
		var r := {}
		for k: String in ROW_STRS:
			var v: Variant = (row as Dictionary).get(k, null)
			if not (v is String or v is StringName):
				return {ok = false, after = {}, error = "after.sites.%s.%s is not a string" % [String(id), k]}
			r[k] = String(v)
		for k: String in ROW_INTS:
			var v2: Variant = (row as Dictionary).get(k, null)
			if not _whole(v2):
				return {ok = false, after = {}, error = "after.sites.%s.%s is not a whole number" % [String(id), k]}
			r[k] = int(v2)
		if not (RR.get("states", {}) as Dictionary).has(String(r.state)):
			return {ok = false, after = {}, error = "after.sites.%s.state '%s' is not a state" % [String(id), String(r.state)]}
		sites[String(id)] = r
	return {ok = true, after = {day = int(dd.get("day", 0)), sites = sites}, error = ""}


static func _whole(v: Variant) -> bool:
	return v is int or (v is float and is_finite(float(v)) and float(v) == floorf(float(v)))


# ------------------------------------------------------------------ data lint (tests and CI)

## Problems in the rules and the theme's tables: unknown states or conditions, weights that are not positive, a
## `who` with no text, a state with no talk or mouth text, a kind of kinds.json without a usable cleared table.
## [] when clean.
static func lint(R: Dictionary = {}, T: Dictionary = {}, kinds: Array = []) -> Array:
	var RR := R if not R.is_empty() else rules()
	var TT := T if not T.is_empty() else theme()
	var errs: Array = []
	var states: Dictionary = RR.get("states", {})
	if states.is_empty():
		errs.append("rules: no states")
	for c: String in ["changes_per_day", "cooldown_days", "max_gen", "max_hostile"]:
		if cap(c, RR) <= 0.0:
			errs.append("rules: caps.%s must be > 0" % c)
	var who_text: Dictionary = ((TT.get("text", {}) as Dictionary).get("who", {}) as Dictionary)
	var st_text: Dictionary = ((TT.get("text", {}) as Dictionary).get("state", {}) as Dictionary)
	for s: Variant in states.keys():
		if not st_text.has(s):
			errs.append("theme: text.state.%s missing" % String(s))
	var tables: Array = []
	for s: Variant in (TT.get("default", {}) as Dictionary).keys():
		tables.append(["default.%s" % String(s), String(s), TT.default[s]])
	for k: Variant in (TT.get("kinds", {}) as Dictionary).keys():
		for s: Variant in (TT.kinds[k] as Dictionary).keys():
			if String(s) != "newcomers":
				tables.append(["kinds.%s.%s" % [String(k), String(s)], String(s), TT.kinds[k][s]])
	for t: Array in tables:
		if not states.has(t[1]):
			errs.append("theme: %s: '%s' is not a state" % [t[0], t[1]])
		if not (t[2] is Array):
			errs.append("theme: %s is not a list" % t[0])
			continue
		for e: Variant in t[2]:
			if not (e is Dictionary):
				errs.append("theme: %s has a row that is not an object" % t[0])
				continue
			var ed: Dictionary = e
			if not states.has(String(ed.get("to", ""))):
				errs.append("theme: %s -> '%s' is not a state" % [t[0], String(ed.get("to", ""))])
			if float(ed.get("w", 0.0)) <= 0.0:
				errs.append("theme: %s -> %s weight must be > 0" % [t[0], String(ed.get("to", ""))])
			var c := String(ed.get("if", ""))
			if c != "" and not (c in CONDS):
				errs.append("theme: %s -> %s: unknown condition '%s'" % [t[0], String(ed.get("to", "")), c])
			var w := String(ed.get("who", ""))
			if w != "" and not who_text.has(w):
				errs.append("theme: %s -> %s: who '%s' has no text" % [t[0], String(ed.get("to", "")), w])
			if String(ed.get("to", "")) in FRIENDLY and w == "":
				errs.append("theme: %s -> %s needs a who" % [t[0], String(ed.get("to", ""))])
	for k: Variant in kinds:
		var cl := table(String(k), "cleared", TT)
		var uncond := false
		for e: Variant in cl:
			if e is Dictionary and String((e as Dictionary).get("if", "")) == "":
				uncond = true
		if not uncond:
			errs.append("theme: kind %s has no cleared outcome without a condition" % String(k))
	return errs
