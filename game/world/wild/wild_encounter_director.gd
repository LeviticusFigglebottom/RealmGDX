class_name WildEncounterDirector
extends RefCounted
## Cloud Y part 1: what the road holds next. Pure and deterministic (RealmRng on TRV_Encounter, keyed by the world
## seed, the player slot and the slot's check counter): the same seed, the same walk and the same world give the same
## encounters. It reads no scene and no session; WildWorldRead gives it the facts and WildEncounters places what it
## draws. All words and numbers are data: data/surfacing/wild_encounters.json.
##
## The loop (docs/VISION.md 2.1):
##   mean    about one encounter per mean_gap_m(rate) metres walked outside Belorgard: a quiet stretch of
##           quiet_m / rate metres AND quiet_min / rate game minutes after the last one, then a check every check_m
##           metres that comes up with p = rate * check_m / extra_m (capped at max_check_p). At rate 1 that is
##           150 m + about 150 m = about 300 m between encounters.
##   loop    each encounter resets the stretch, and its kind goes into the slot's short memory (the last `memory`
##           kinds are not drawn again) and is stamped on the slot's play clock (no kind again within
##           repeat_window_play_min minutes of play: barred()), so after a burst the road falls quiet and the next one
##           is something else.
##           What the player did feeds back as facts (paid tolls draw more toll-takers, killed outlaws fewer, robbed
##           travellers bring the watch), and the world's own state (war, famine, lairs) pushes weights, never the
##           pacing: a war changes WHO you meet, not how often.
##   bounds  rate 0 = none; rate is clamped to 0..3; the quiet stretch never drops below floor_m / floor_min at
##           any rate; p never above max_check_p; one live encounter per slot (WildEncounters).
## A kind with no weight (no war -> no deserters; no species to cast -> no beast) is never drawn: there is no flat
## fallback table.

const DOC_PATH := "surfacing/wild_encounters.json"
const SPECIES_PATH := "monsters/species.json"
const STREAM := RealmRng.STREAM_TRV_ENCOUNTER
## Salts that keep the director's draws apart from the fast-travel roll on the same stream (which keys by settlement).
const SALT_DUE := 0x57494C44        # "WILD"
const SALT_PICK := 0x5049434B       # "PICK"
const SALT_CAST := 0x43415354       # "CAST"
const SALT_ODDS := 0x4F444453       # "ODDS"
## The highest encounter_rate the setting accepts (data/config knob travel.encounter_rate, 0..3).
const RATE_MAX := 3.0
## Monster seasons (data/monsters/ecology.json daily_and_seasonal): winter packs are larger and bolder.
const WINTER_PACK_MULT := 1.5

static var _doc_cache: Dictionary = {}
static var _species_cache: Dictionary = {}
static var _names_cache: Dictionary = {}


static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _doc_cache.is_empty():
		var d: Variant = DataRoot.load_json(DOC_PATH)
		_doc_cache = d if d is Dictionary else {}
		var own := WildEvening.doc()                  # each world's own meeting: same shape, no weight (WildEvening draws it)
		for part: String in ["kinds", "looks"]:
			if _doc_cache.get(part) is Dictionary:
				(_doc_cache[part] as Dictionary).merge(own.get(part, {}) as Dictionary)
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd doc:51")
	return _doc_cache


static func species_doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _species_cache.is_empty():
		var d: Variant = DataRoot.load_json(SPECIES_PATH)
		_species_cache = ((d as Dictionary).get("species", {}) as Dictionary) if d is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd species_doc:58")
	return _species_cache


static func species_names() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _names_cache.is_empty():
		_names_cache = ThemeData.table("monsters/species.json").get("species", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd species_names:64")
	return _names_cache


static func pacing(d: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return d.get("pacing", {}) as Dictionary


static func clamp_rate(rate: float) -> float:
	var zzt := Time.get_ticks_usec()
	return clampf(rate, 0.0, RATE_MAX) if is_finite(rate) else 1.0


# ------------------------------------------------------------------ pacing (the mean, the bounds)

## The quiet stretch after an encounter at `rate`: {m, min}. Never below the floors.
static func quiet_bounds(d: Dictionary, rate: float) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var p := pacing(d)
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd quiet_bounds:80")
	var r := maxf(clamp_rate(rate), 0.001)
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd quiet_bounds:81")
	return {"m": maxf(float(p.get("floor_m", 60.0)), float(p.get("quiet_m", 150.0)) / r),
		"min": maxf(float(p.get("floor_min", 8.0)), float(p.get("quiet_min", 20.0)) / r),
		"play_s": maxf(float(p.get("floor_play_s", 0.0)), float(p.get("quiet_play_s", 0.0)) / r)}


## How long a find or a town just left holds the road quiet at `rate` (pacing.hold_<what>_s, seconds of play).
static func hold_s(d: Dictionary, what: String, rate: float) -> float:
	var zzt := Time.get_ticks_usec()
	return maxf(0.0, float(pacing(d).get("hold_%s_s" % what, 0.0))) / maxf(1.0, clamp_rate(rate))


## The holds of G137 (pacing.hold_leave_s, hold_words_s, hold_ahead_m) at `rate`: whole up to 1, none on the densest journey.
static func calm(d: Dictionary, key: String, rate: float) -> float:
	var zzt := Time.get_ticks_usec()
	return maxf(0.0, float(pacing(d).get(key, 0.0))) * clampf((RATE_MAX - clamp_rate(rate)) / (RATE_MAX - 1.0), 0.0, 1.0)


## The chance one check (every check_m walked, once the stretch is over) brings an encounter.
static func check_p(d: Dictionary, rate: float) -> float:
	var zzt := Time.get_ticks_usec()
	var p := pacing(d)
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd check_p:99")
	var r := clamp_rate(rate)
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd check_p:100")
	if r <= 0.0:
		return 0.0
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd check_p:102")
	return clampf(r * float(p.get("check_m", 15.0)) / maxf(1.0, float(p.get("extra_m", 150.0))), 0.0, float(p.get("max_check_p", 0.5)))


## The mean distance walked between encounters at `rate` (INF at rate 0): the stretch plus the expected wait.
static func mean_gap_m(d: Dictionary, rate: float) -> float:
	var zzt := Time.get_ticks_usec()
	var pp := check_p(d, rate)
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd mean_gap_m:108")
	if pp <= 0.0:
		return INF
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd mean_gap_m:110")
	return float(quiet_bounds(d, rate)["m"]) + float(pacing(d).get("check_m", 15.0)) / pp


## Whether check number st.checks brings an encounter. `st`: {walked_m, now_min, last_m, last_min, checks}.
## Returns {due, reason: rate_zero|quiet|no_roll|due, roll, p}.
static func due(d: Dictionary, st: Dictionary, rate: float, world_seed: int, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r := clamp_rate(rate)
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd due:117")
	if r <= 0.0:
		return {"due": false, "reason": "rate_zero", "roll": 1.0, "p": 0.0}
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd due:119")
	var q := quiet_bounds(d, r)
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd due:120")
	if float(st.get("walked_m", 0.0)) - float(st.get("last_m", 0.0)) < float(q["m"]) \
			or float(st.get("now_min", 0.0)) - float(st.get("last_min", 0.0)) < float(q["min"]) \
			or (st.has("play_s") and float(st["play_s"]) < float(st.get("hold_until_s", 0.0))) \
			or (st.has("play_s") and float(st["play_s"]) - float(st.get("last_play_s", 0.0)) < float(q["play_s"])):
		return {"due": false, "reason": "quiet", "roll": 1.0, "p": 0.0}
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd due:125")
	var pp := clampf(check_p(d, r) * float(st.get("eager", 1.0)), 0.0, float(pacing(d).get("max_check_p", 0.5)))
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd due:126")
	var roll := RealmRng.draw_f01(world_seed, _ent(slot, SALT_DUE), STREAM, int(st.get("checks", 0)), 0)
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd due:127")
	return {"due": roll < pp, "reason": "due" if roll < pp else "no_roll", "roll": roll, "p": pp}


## The kinds not to draw now: the short memory (the last pacing.memory met) and every kind met less than
## pacing.repeat_window_play_min minutes of play ago (`recent`: kind -> play seconds when met; `play_s`: the slot's play
## clock now). Sorted, no duplicates. A window of 0 keeps the short memory only.
static func barred(p: Dictionary, memory: Array, recent: Dictionary, play_s: float) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd barred:135")
	for k: Variant in memory:
		if not (String(k) in out):
			out.append(String(k))
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd barred:138")
	var win_s := maxf(0.0, float(p.get("repeat_window_play_min", 0.0))) * 60.0
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd barred:139")
	for k: Variant in recent.keys():
		var ago := play_s - float(recent[k])
		if ago < win_s and ago >= -1.0 and not (String(k) in out):
			out.append(String(k))
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd barred:143")
	out.sort()
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd barred:144")
	return out


static func _ent(slot: int, salt: int) -> int:
	var zzt := Time.get_ticks_usec()
	return (salt << 8) ^ (slot & 0xFF)


# ------------------------------------------------------------------ weights (the world decides who)

## Every kind's weight from `facts` (numbers 0..1), plus the hooks other providers offer, with the kinds in
## `memory` excluded. {kind: weight}, keys sorted.
static func weights(d: Dictionary, facts: Dictionary, hooks: Array = [], memory: Array = []) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var kinds: Dictionary = d.get("kinds", {})
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd weights:157")
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd weights:158")
	var names: Array = kinds.keys()
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd weights:159")
	names.sort()
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd weights:160")
	for k: String in names:
		out[k] = 0.0 if k in memory else kind_weight(kinds[k] as Dictionary, facts)
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd weights:162")
	for h_v: Variant in hooks:
		if not (h_v is Dictionary):
			continue
		var hk := String((h_v as Dictionary).get("kind", ""))
		if not out.has(hk) or hk in memory:
			continue                     # a kind this table cannot stage is left to its provider (reported, not drawn)
		out[hk] = float(out[hk]) + clampf(float((h_v as Dictionary).get("weight", 0.0)), 0.0, 3.0)
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd weights:169")
	for h_v: Variant in hooks:          # a scaling hook (a ward or an omen on the slot) multiplies, after every add
		if h_v is Dictionary and (h_v as Dictionary).has("mult") and out.has(String((h_v as Dictionary).get("kind", ""))):
			var hk := String((h_v as Dictionary)["kind"])
			out[hk] = float(out[hk]) * clampf(float((h_v as Dictionary)["mult"]), 0.0, 3.0)
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd weights:173")
	return out


static func kind_weight(spec: Dictionary, facts: Dictionary) -> float:
	var zzt := Time.get_ticks_usec()
	var w: Dictionary = spec.get("weight", {})
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd kind_weight:178")
	for n: Variant in w.get("need", []):
		if float(facts.get(String(n), 0.0)) <= 0.0:
			return 0.0
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd kind_weight:181")
	for n: Variant in w.get("never", []):
		if float(facts.get(String(n), 0.0)) > 0.0:
			return 0.0
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd kind_weight:184")
	var v := float(w.get("base", 0.0))
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd kind_weight:185")
	var add: Dictionary = w.get("add", {})
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd kind_weight:186")
	for f: Variant in add.keys():
		v += float(add[f]) * float(facts.get(String(f), 0.0))
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd kind_weight:188")
	v = maxf(0.0, v)
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd kind_weight:189")
	var mult: Dictionary = w.get("mult", {})
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd kind_weight:190")
	for f: Variant in mult.keys():
		v *= maxf(0.0, 1.0 + float(mult[f]) * float(facts.get(String(f), 0.0)))
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd kind_weight:192")
	return v


## Draws one kind from `weights` (sorted keys). "" when every weight is 0.
static func pick(wts: Dictionary, world_seed: int, slot: int, n: int) -> String:
	var zzt := Time.get_ticks_usec()
	var keys: Array = wts.keys()
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd pick:198")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd pick:199")
	var arr: Array = []
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd pick:200")
	var total := 0.0
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd pick:201")
	for k: Variant in keys:
		arr.append(float(wts[k]))
		total += float(wts[k])
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd pick:204")
	if total <= 0.0:
		return ""
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd pick:206")
	var i := RealmRng.pick_weighted(arr, world_seed, _ent(slot, SALT_PICK), STREAM, n, 0)
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd pick:207")
	return String(keys[i]) if i >= 0 and float(arr[i]) > 0.0 else ""


## One full step: due? then which kind. {kind ("" for none), reason, weights, hook}.
static func draw(d: Dictionary, facts: Dictionary, hooks: Array, st: Dictionary, rate: float, world_seed: int, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var du := due(d, st, rate, world_seed, slot)
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd draw:213")
	if not bool(du["due"]):
		return {"kind": "", "reason": String(du["reason"]), "weights": {}, "hook": {}}
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd draw:215")
	var mem: Array = barred(pacing(d), st.get("memory", []), st.get("recent", {}), float(st.get("play_s", 0.0)))
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd draw:216")
	var wts := weights(d, facts, hooks, mem)
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd draw:217")
	var k := pick(wts, world_seed, slot, int(st.get("checks", 0)))
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd draw:218")
	if k == "":
		return {"kind": "", "reason": "nothing_fits", "weights": wts, "hook": {}}
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd draw:220")
	return {"kind": k, "reason": "drawn", "weights": wts, "hook": hook_for(k, hooks)}


## The strongest hook naming `kind` (its facts fill the texts and its source hears the outcome), {} if none. A scaling
## hook ("mult") only scales and is never the one staged.
static func hook_for(kind: String, hooks: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var best: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd hook_for:227")
	for h_v: Variant in hooks:
		if h_v is Dictionary and String((h_v as Dictionary).get("kind", "")) == kind and not (h_v as Dictionary).has("mult"):
			if best.is_empty() or float((h_v as Dictionary).get("weight", 0.0)) > float(best.get("weight", 0.0)):
				best = h_v
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd hook_for:231")
	return best


# ------------------------------------------------------------------ the cast (data/monsters, never a flat table)

## Species that can be met here under `filter` ({families, prey_archetypes, night}): habitat in one of ctx.biomes
## (species.json, weight = habitat weight) or a lair of theirs near (ctx.lair_pois, +1 each), night_only species
## only at night, winter packs x WINTER_PACK_MULT. [[species, weight], ...] sorted by species id.
static func monster_pool(filter: Dictionary, ctx: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var sp := species_doc()
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd monster_pool:241")
	var fams: Array = filter.get("families", [])
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd monster_pool:242")
	var arch: Array = filter.get("prey_archetypes", [])
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd monster_pool:243")
	var biomes: Array = ctx.get("biomes", [])
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd monster_pool:244")
	var lairs: Array = ctx.get("lair_pois", [])
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd monster_pool:245")
	var night := bool(ctx.get("night", false))
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd monster_pool:246")
	var winter := String(ctx.get("season", "")) == "winter"
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd monster_pool:247")
	var keys: Array = sp.keys()
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd monster_pool:248")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd monster_pool:249")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd monster_pool:250")
	for k: String in keys:
		var s: Dictionary = sp[k]
		if not fams.is_empty() and not (String(s.get("family", "")) in fams):
			continue
		if not arch.is_empty() and not (String(s.get("archetype", "")) in arch):
			continue
		if bool(s.get("night_only", false)) and not night:
			continue
		var w := 0.0
		var hab: Dictionary = s.get("habitat", {})
		for b: Variant in biomes:
			w += float(hab.get(String(b), 0.0))
		for l: Variant in s.get("lairs", []):
			if String(l) in lairs:
				w += 1.0
		if w <= 0.0:
			continue
		if winter and String(s.get("archetype", "")) == "pack_hunter":
			w *= WINTER_PACK_MULT
		out.append([k, w])
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd monster_pool:270")
	return out


static func pool_weight(pool: Array) -> float:
	var zzt := Time.get_ticks_usec()
	var t := 0.0
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd pool_weight:275")
	for e: Variant in pool:
		t += float((e as Array)[1])
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd pool_weight:277")
	return t


static func pick_species(pool: Array, world_seed: int, slot: int, n: int) -> String:
	var zzt := Time.get_ticks_usec()
	if pool.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd pick_species:283")
	var ws: Array = []
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd pick_species:284")
	for e: Variant in pool:
		ws.append(float((e as Array)[1]))
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd pick_species:286")
	var i := RealmRng.pick_weighted(ws, world_seed, _ent(slot, SALT_CAST), STREAM, n, 1)
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd pick_species:287")
	return String((pool[i] as Array)[0])


## The species' theme name {name, plural} (the active theme's monsters/species.json), the id spelled out otherwise.
static func species_words(id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var n: Dictionary = species_names().get(id, {})
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd species_words:293")
	var nm := String(n.get("name", id.replace("_", " ").capitalize()))
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd species_words:294")
	return {"name": nm, "plural": String(n.get("plural", nm + "s"))}


## A species' tell (species.json `tells`), the first one: what you notice before contact.
static func species_tell(id: String) -> String:
	var zzt := Time.get_ticks_usec()
	var t: Array = (species_doc().get(id, {}) as Dictionary).get("tells", [])
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd species_tell:300")
	return (String(t[0]).substr(0, 1).to_upper() + String(t[0]).substr(1) + ".") if not t.is_empty() else ""


## Fills one encounter's cast: count, species, words. Deterministic from (seed, slot, n).
static func cast(d: Dictionary, kind: String, ctx: Dictionary, world_seed: int, slot: int, n: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var spec: Dictionary = (d.get("kinds", {}) as Dictionary).get(kind, {})
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd cast:306")
	var c: Dictionary = spec.get("cast", {})
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd cast:307")
	var cnt: Array = c.get("count", [1, 1])
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd cast:308")
	var out := {"count": RealmRng.draw_int_range(world_seed, _ent(slot, SALT_CAST), STREAM, n, 0, int(cnt[0]), int(cnt[1])),
		"species": String(c.get("species", "")), "tribe": String(c.get("tribe", ""))}
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd cast:310")
	for key: String in ["monster", "quarry"]:
		if c.has(key):
			var mon := pick_species(monster_pool(c[key] as Dictionary, ctx), world_seed, slot, n)
			out[key] = mon
			if key == "monster":
				out["species"] = mon
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd cast:316")
	return out


## The cast a hook asks for: a den near the road sends its own beasts, not any beast of the land. Only for kinds that
## cast a monster, and only a species that exists.
static func cast_hook(c: Dictionary, hook: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid := String((hook.get("facts", {}) as Dictionary).get("species", ""))
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd cast_hook:323")
	if c.has("monster") and species_doc().has(sid):
		c["monster"] = sid
		c["species"] = sid
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd cast_hook:326")
	return c


# ------------------------------------------------------------------ outcomes (pure parts)

## Resolves an amount spec ({pct, min, max}) against the money the player carries.
static func amount(spec: Dictionary, money: int) -> int:
	var zzt := Time.get_ticks_usec()
	return clampi(int(roundf(float(maxi(0, money)) * float(spec.get("pct", 0.0)))), int(spec.get("min", 0)), int(spec.get("max", 0)))


## The chance a choice with `odds` comes off: base + fame/infamy/skill/count terms, clamped 0.05..0.95 (no sure
## thing on the road, no hopeless one either).
static func odds_of(odds: Dictionary, facts: Dictionary, count: int) -> float:
	var zzt := Time.get_ticks_usec()
	var p := float(odds.get("base", 0.5))
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd odds_of:340")
	p += float(odds.get("fame", 0.0)) * float(facts.get("fame_raw", 0.0))
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd odds_of:341")
	p += float(odds.get("infamy", 0.0)) * float(facts.get("infamy_raw", 0.0))
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd odds_of:342")
	p += float(odds.get("skill", 0.0)) * float(facts.get("skill", 0.0))
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd odds_of:343")
	p += float(odds.get("count", 0.0)) * float(count)
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd odds_of:344")
	return clampf(p, 0.05, 0.95)


static func roll_odds(p: float, world_seed: int, slot: int, enc_id: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return RealmRng.draw_f01(world_seed, _ent(slot, SALT_ODDS), STREAM, enc_id, 0) < p


## `tpl` with {name} replaced from `vars` (the first letter of the text upper-cased).
static func fill(tpl: String, vars: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var out := tpl
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd fill:354")
	for k: Variant in vars.keys():
		out = out.replace("{%s}" % String(k), str(vars[k]))
	zzt = LoadTrace.zz(zzt, "wild_encounter_director.gd fill:356")
	return out.substr(0, 1).to_upper() + out.substr(1) if out != "" else out
