extends SceneTree
## Lane c-config gate: every knob the schema marks `reach: chronicle` changes the Chronicle the journey grows from.
## For each one, two Chronicles are grown from the same seed and preset, one with the knob's default and one with a
## far value (the edge of its tried range, or another option), and run for YEARS years. The two must differ in what
## the player can read: settlements (names, sizes, rulers), realms, notables, caravans, prices or the count of
## Chronicle events. The KNOB table itself is left out, so a knob nothing draws on cannot pass by its own text.
## A third part checks the hamlet's SiteSource: the journey's rule sets now grow the hamlet's Chronicle too.
##   godot --headless --path game --script res://tests/config_live/test_config_chronicle_reach.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const JK := preload("res://core/journey_knobs.gd")
const YEARS := 20
const SEED := 7

## Context-gated Chronicle knobs whose C++ branches require a specific world generator, preset, or scale
## to exercise (still compared against the exact same context with the knob left at default).
const CONTEXT_OVERRIDES := {
	"world.river_density": {"preset": "old_empire", "base": {"world.generator": "v2"}},
	"world.lake_density": {"preset": "old_empire", "base": {"world.generator": "v2"}},
	"world.wilderness_share": {"preset": "old_empire", "base": {"world.generator": "v2"}},
	"politics.diplomacy_rate": {"preset": "old_empire", "base": {"world.generator": "v2"}},
	"politics.government_mix": {"preset": "old_empire", "base": {"world.generator": "v2"}},
	"politics.revolt_response": {"preset": "old_empire", "base": {"world.generator": "v2"}},
	"politics.colony_founding": {"preset": "frontier_colonies", "base": {}},
	"combat.autoresolve_variance": {"preset": "shattered_provinces", "base": {"politics.war_frequency": "constant"}},
	"perf.notable_budget": {"preset": "old_empire", "base": {"people.notable_density": 3.0}},
}


## Chronicle knobs that act only while a player slot is joined (SIM_CONTRACT §20: decrees, taxes, the live cadence,
## caravan hazards). Each is grown with a player (old_empire, or `preset`): the world runs to JOIN_YEARS, slot 0 joins
## the first settlement of the realm with the most officials and nobles, as one of them (the New Journey's adopted
## notable; `adopt` false: the journey's own newcomer, sworn to the realm), does
## `act` once (a decree by Chronicle.submit_directive kind, or a tax paid / refused by Chronicle.submit_tax), and the
## world runs `days` more. Both worlds take the same steps; only the knob differs. `base` as in CONTEXT_OVERRIDES.
const JOIN_YEARS := 2
## Wars need many realms: these scenarios grow shattered_provinces, whose realms are at war by year 2.
const WARS := {"politics.war_frequency": "constant", "time.live_politics_days": 1}
const WAR_PRESET := "shattered_provinces"
const LIVE := {"time.live_politics_days": 1}
const PLAYER_KNOBS := {
	"politics.directive_days": {"act": "directive", "kind": 1, "days": 120},
	"politics.directive_tax_raise": {"act": "directive", "kind": 1, "days": 75},
	"politics.directive_tax_lower": {"act": "directive", "kind": 2, "days": 75},
	"politics.directive_unrest_raise": {"act": "directive", "kind": 1, "days": 40},
	"politics.directive_unrest_lower": {"act": "directive", "kind": 2, "days": 40},
	"politics.directive_peace_bonus": {"act": "directive", "kind": 3, "days": 150, "base": {"politics.war_frequency": "constant"}, "preset": WAR_PRESET},
	"politics.directive_muster_levy": {"act": "directive", "kind": 4, "days": 20},
	"politics.directive_wall_cost": {"act": "directive", "kind": 5, "days": 20},
	"politics.directive_wall_max": {"act": "directive", "kind": 5, "days": 240},
	"politics.directive_min_fame": {"act": "directive", "kind": 1, "days": 75, "adopt": false},
	"politics.tax_cp_per_coin": {"act": "tax", "outcome": 0, "days": 10},
	"politics.tax_refuse_unrest": {"act": "tax", "outcome": 2, "days": 1},
	"politics.tax_refuse_opinion": {"act": "tax", "outcome": 2, "days": 1},
	"economy.caravan_weather_delay": {"act": "", "days": 90},
	"economy.caravan_war_delay": {"act": "", "days": 180, "base": WARS, "preset": WAR_PRESET},
	"economy.caravan_raid_rate": {"act": "", "days": 90},
	"politics.army_speed": {"act": "", "days": 180, "base": WARS, "preset": WAR_PRESET},
	"politics.siege_rate": {"act": "", "days": 240, "base": WARS, "preset": WAR_PRESET},
	"time.live_politics_days": {"act": "", "days": 120, "base": {"politics.war_frequency": "constant"}, "preset": WAR_PRESET},
	"politics.live_war_boost": {"act": "", "days": 90},
	"politics.live_peace_boost": {"act": "", "days": 240, "base": WARS, "preset": WAR_PRESET},
	# A ruler's war (cloud U): slot 0 is the ruler of the realm with the most towns and declares war on the neighbour the
	# war table names first; after `days` it takes its tribute (kind 8) unless `terms` is false.
	"politics.war_upkeep": {"act": "war", "days": 3},
	"politics.war_feed_days": {"act": "war", "days": 3},
	"politics.war_white_peace_days": {"act": "war", "days": 1},
	"politics.war_march_hour": {"act": "war", "days": 2},
	"politics.war_tribute_share": {"act": "war", "days": 3},
	"politics.war_answer_max": {"act": "war", "days": 2},
	"politics.war_answer_fear": {"act": "war", "days": 2},
	"politics.war_siege_days": {"act": "war", "days": 14, "terms": false},
	"politics.war_levy_floor_share": {"act": "war", "days": 1},
	"politics.war_league_max": {"act": "league", "days": 1, "base": {"politics.model": "living"}},
	"politics.court_initiative": {"act": "court", "days": 720, "base": {"politics.model": "living"}},
	"politics.court_subjects": {"act": "serve", "days": 1800, "base": {"politics.model": "living"}},
	# The salts of streams that draw only while a player is joined: monsters (the live passes' lair draws) and travel
	# (caravan hazards on the road).
	"rng.salt.mon": {"act": "", "days": 180, "base": LIVE},
	"rng.salt.trv": {"act": "", "days": 180, "base": LIVE},
}


func _initialize() -> void:
	var u = U.new("config_chronicle_reach")
	var schema: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DataRoot.schema_path()))
	var defs := {}
	for kd: Dictionary in schema.get("knobs", []):
		defs[String(kd["key"])] = kd
	var base_cache := {}
	var base := _grow_ctx("old_empire", {}, base_cache)
	u.check(not base.is_empty(), "the default Chronicle grows", "")
	if base.is_empty():
		quit(u.finish())
		return
	var tried := 0
	var same: Array[String] = []
	for key: String in defs:
		var kd: Dictionary = defs[key]
		if String(kd.get("reach", "")) != "chronicle":
			continue
		if String(kd.get("type", "")) == "macro":
			continue                          # a macro is a menu slider; its writes are checked as their own knobs
		var alts := far_values(kd)
		if alts.is_empty():
			u.check(false, "%s has a far value to try" % key, kd.get("default"))
			continue
		tried += 1
		var ctx: Dictionary = CONTEXT_OVERRIDES.get(key, {"preset": "old_empire", "base": {}})
		var preset := String(ctx["preset"])
		var base_ov: Dictionary = ctx["base"]
		var sc: Dictionary = PLAYER_KNOBS.get(key, {})
		if not sc.is_empty():
			base_ov = sc.get("base", {})
		if not sc.is_empty():
			preset = String(sc.get("preset", "old_empire"))
		var ctx_base := _grow_ctx(preset, base_ov, base_cache) if sc.is_empty() else _grow_player(JK.chronicle_sets(base_ov), preset, sc)
		var hit: Variant = null
		for alt: Variant in alts:
			var merged := base_ov.duplicate()
			merged[key] = alt
			var fp := _grow(JK.chronicle_sets(merged), preset) if sc.is_empty() else _grow_player(JK.chronicle_sets(merged), preset, sc)
			if not fp.is_empty() and fp != ctx_base:
				hit = alt
				break
		if hit == null:
			same.append(key)
		u.check(hit != null, "%s: %s against %s grows a different Chronicle" % [key, str(hit if hit != null else alts), str(kd.get("default"))])
	print("chronicle reach: %d knobs tried, %d unchanged: %s" % [tried, same.size(), str(same)])
	u.check(tried >= 40, "the chronicle tier is not empty", tried)

	# Hamlet: SiteSource grows its Chronicle with the journey's sets (JourneyKnobs.chronicle_sets).
	var h0 := SiteSource.from_chronicle({preset = "old_empire", seed = 3, settlement = 4, years = 8, threads = 2})
	var h1 := SiteSource.from_chronicle({preset = "old_empire", seed = 3, settlement = 4, years = 8, threads = 2,
		sets = JK.chronicle_sets({"settlement.growth_rate": 2.5, "economy.starting_wealth": 2.5, "people.notable_density": 2.0})})
	var hs := SiteSource.from_chronicle({preset = "old_empire", seed = 3, settlement = 4, years = 8, threads = 2, sets = {}})
	u.check(not h0.is_empty() and String(h0.get("json", "")) == String(hs.get("json", "")),
		"the hamlet with no journey rules is the hamlet it always was", "")
	u.check(not h1.is_empty() and String(h1.get("json", "")) != String(h0.get("json", "")),
		"the hamlet grown under the journey's rules is a different place", [h0.get("name", ""), h1.get("name", "")])
	quit(u.finish())


func _grow_ctx(preset: String, base_ov: Dictionary, cache: Dictionary) -> String:
	var ckey := preset + "|" + JSON.stringify(base_ov)
	if cache.has(ckey):
		return String(cache[ckey])
	var fp := _grow(JK.chronicle_sets(base_ov), preset)
	cache[ckey] = fp
	return fp


## A Chronicle grown with `sets` (key -> JSON text) for YEARS years, as the text of what a player can read of it.
func _grow(sets: Dictionary, preset: String = "old_empire") -> String:
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.set_threads(2)
	if not bool(ch.create_with(DataRoot.preset_path(preset), SEED, DataRoot.schema_path(), sets)):
		print("create_with failed: ", ch.get_error(), " ", str(sets))
		return ""
	ch.run_years(YEARS)
	return _read(ch)


## A Chronicle grown with `sets` and a player (PLAYER_KNOBS scenario `sc`), as the text of what a player can read of it.
func _grow_player(sets: Dictionary, preset: String, sc: Dictionary) -> String:
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.set_threads(2)
	if not bool(ch.create_with(DataRoot.preset_path(preset), SEED, DataRoot.schema_path(), sets)):
		print("create_with failed: ", ch.get_error(), " ", str(sets))
		return ""
	ch.run_years(JOIN_YEARS)
	if String(sc.get("act", "")) == "league":        # every ruler's own war table: who would answer his call to a league
		var said := ""
		for rv: Dictionary in ch.get_realms():
			if bool(rv.get("alive", false)) and int(rv.get("leader", 0)) != 0:
				said += str(ch.war_targets(int(rv.leader)))
		return said.sha256_text()
	if String(sc.get("act", "")) == "war":
		return _grow_war(ch, sc)
	if String(sc.get("act", "")) == "serve":         # a newcomer in the smallest realm's town: which embassies come to his ruler
		var least: Dictionary = {}
		for rv: Dictionary in ch.get_realms():
			if bool(rv.get("alive", false)) and int(rv.get("leader", 0)) != 0 and (least.is_empty() or int(rv.settlements) < int(least.settlements)):
				least = rv
		ch.player_join(0, int(least.capital), 0)
		ch.advance_days(int(sc.get("days", 1800)))
		return _read(ch)
	if String(sc.get("act", "")) == "court":         # the smallest crown, played: which embassies come to it
		var low: Dictionary = {}
		for rv: Dictionary in ch.get_realms():
			if bool(rv.get("alive", false)) and int(rv.get("leader", 0)) != 0 and (low.is_empty() or int(rv.settlements) < int(low.settlements)):
				low = rv
		ch.player_join(0, int(low.capital), int(low.leader))
		ch.advance_days(int(sc.get("days", 720)))
		return _read(ch)
	# The realm with the most officials and nobles, one of them to adopt, and its first settlement.
	var count := {}
	var person := {}
	for n_v: Variant in ch.get_notables(0):
		var n: Dictionary = n_v
		if String(n.get("role", "")) in ["official", "noble"] and int(n.get("liege", 0)) != 0:
			var r := int(n["liege"])
			count[r] = int(count.get(r, 0)) + 1
			if not person.has(r) or int(n["id"]) < int(person[r]):
				person[r] = int(n["id"])
	if int(sc.get("kind", 0)) == 3:                     # a peace decree: only a realm at war may make peace
		var at_war := {}
		for rv: Variant in ch.get_realms():
			if int((rv as Dictionary).get("wars", 0)) > 0:
				at_war[int((rv as Dictionary)["id"])] = true
		for r3: int in count.keys():
			if not at_war.has(r3):
				count.erase(r3)
	var realm := 0
	for r2: int in count:
		if realm == 0 or int(count[r2]) > int(count[realm]) or (int(count[r2]) == int(count[realm]) and r2 < realm):
			realm = r2
	var town := 0
	for s_v: Variant in ch.get_settlements():
		if int((s_v as Dictionary).get("owner", 0)) == realm and (town == 0 or int((s_v as Dictionary)["id"]) < town):
			town = int((s_v as Dictionary)["id"])
	if realm == 0 or town == 0:
		print("no realm with an official to adopt")
		return ""
	# adopt false: the journey's own newcomer, sworn to the realm, whose say rests on fame alone.
	var me := int(person[realm]) if bool(sc.get("adopt", true)) else 0
	ch.player_join(0, town, me)
	ch.advance_days(1)
	if me == 0:
		var pl: Array = ch.players()
		me = int((pl[0] as Dictionary).get("person", 0)) if not pl.is_empty() else 0
	match String(sc.get("act", "")):
		"directive":
			ch.submit_directive(me, 0, int(sc["kind"]), town, 1)
		"tax":
			var refused := int(sc.get("outcome", 0)) == 2         # a refusal pays nothing (Chronicle: bad_amount otherwise)
			ch.submit_tax(me, 0, realm, 0 if refused else 1000, int(sc.get("outcome", 0)), town, 1)
	ch.advance_days(int(sc.get("days", 30)))
	# What the player's desk and the court show besides the world: the decree desk's answer for the same decree (ok or
	# its refusal), the court's opinion of the player, and any tax refusal (only outcomes, never a knob's own value).
	var desk: Dictionary = ch.directive_check(me, maxi(int(sc.get("kind", 1)), 1), town)
	var court: Dictionary = ch.realm_standing(realm, me)
	var extra := [desk.get("ok", false), desk.get("reason", ""), desk.get("active_kind", ""), court.get("ruler", 0),
		court.get("officers_mean", 0), court.get("officers", 0), ch.tax_rejections(0).size()]
	return (_read(ch) + str(extra)).sha256_text()


## The war scenario on a grown Chronicle: declared, its evening and its days, what the war table and the envoy say.
func _grow_war(ch: Object, sc: Dictionary) -> String:
	var realm: Dictionary = {}
	for rv: Dictionary in ch.get_realms():
		if bool(rv.get("alive", false)) and int(rv.get("leader", 0)) != 0 and int(rv.settlements) > int(realm.get("settlements", 0)):
			realm = rv
	if realm.is_empty():
		print("no realm with a ruler")
		return ""
	var me := int(realm.leader)
	ch.player_join(0, int(realm.capital), me)
	ch.advance_days(1)
	var town := 0
	for t: Dictionary in ch.war_targets(me):
		if bool(t.get("ok", false)):
			town = int(t.settlement)
			break
	if town == 0:
		print("no neighbour to declare war on")
		return ""
	ch.submit_directive(me, 0, 6, town, 1)
	ch.run_to_tick(int(ch.get_tick()) + 60)
	var heard: Array = [_war_words(ch, me)]
	ch.advance_days(int(sc.get("days", 3)))
	heard.append(_war_words(ch, me))
	if bool(sc.get("terms", true)):
		ch.submit_directive(me, 0, 8, town, 2)
		ch.advance_days(1)
	return (_read(ch) + str(heard)).sha256_text()


## Which wars the table allows and which terms are open: yes, no and why, never a number of a knob's own.
func _war_words(ch: Object, me: int) -> Array:
	var out: Array = []
	for t: Dictionary in ch.war_targets(me):
		out.append([bool(t.get("ok", false)), String(t.get("reason", ""))])
	for w: Dictionary in ch.war_terms(me):
		for t2: Dictionary in w.get("terms", []):
			out.append([String(t2.get("token", "")), bool(t2.get("ok", false))])
	return out


## What a player can read of a Chronicle, as one hash: events, date, summary, settlements, realms, notables, caravans,
## provinces and their animals.
func _read(ch: Object) -> String:
	var provs: Array = ch.get_provinces()
	var anim_summary: Array = []
	for pv: Dictionary in provs:
		var ids: PackedInt64Array = ch.animals_at(int(pv["id"]))
		for aid: int in ids:
			var a: Dictionary = ch.animal(aid)
			anim_summary.append([int(aid), int(a.get("count", 0))])
	var parts: Array = [ch.event_count(), ch.get_date(), ch.get_summary(), ch.get_settlements(), ch.get_realms(),
		ch.get_notables(0), ch.get_active_caravans(), provs, ch.events_since(0, 0.0, false), anim_summary]
	return str(parts).sha256_text()


## Values to try against the default: both edges of the tried range, every other allowed option, a smaller or
## different set, a far integer range, a skewed weight map, another seed.
static func far_values(kd: Dictionary) -> Array:
	var t := String(kd.get("type", ""))
	var def: Variant = kd.get("default")
	var rng: Array = kd.get("supported_range", kd.get("range", []))
	var out: Array = []
	match t:
		"float", "int":
			if rng.size() == 2:
				for v: Variant in [rng[1], rng[0]]:
					if float(v) != float(def):
						out.append(int(v) if t == "int" else float(v))
		"bool":
			out.append(not bool(def))
		"enum":
			var unav: Array = kd.get("unavailable", [])
			for o: Variant in kd.get("options", []):
				if o != def and not unav.has(o):
					out.append(o)
			out.reverse()                    # the far end first
		"set":
			var opts: Array = kd.get("options", [])
			var cur: Array = def if def is Array else opts
			for o: Variant in opts:
				if cur.size() > 1 and cur.has(o):
					out.append([o])          # only this one
				elif not cur.has(o):
					out.append(cur + [o])    # this one as well
		"int_range":
			if rng.size() == 2:
				out.append([int(rng[1]), int(rng[1])])
				out.append([int(rng[0]), int(rng[0])])
		"weights":
			var dom: Array = kd.get("domain", [])
			if dom.size() >= 2:
				var d := {}
				for i in dom.size():
					d[dom[i]] = 10 if i == dom.size() - 1 else 0
				out.append(d)
		"seed":
			out.append("12345")
	return out
