extends SceneTree
## Cloud Y part 1 (WD): the wild encounter director, headless and pure. The world's facts decide who is met (war ->
## deserters and the watch; famine near -> refugees; night at a crossroads -> the dead; beasts only where
## data/monsters puts them), the pacing holds its mean and bounds (quiet stretches, no repeats in the short memory,
## rate 0 = none, rate 3 denser but bounded), and the same seed walks the same road. Every check re-runs against a
## planted fault (a broken doc or broken facts) and must catch it.
##
## Run: godot --headless --path game --script res://tests/wild/test_wild_director.gd

const D := preload("res://world/wild/wild_encounter_director.gd")

var checks := 0
var fails := 0


class BareValley extends Node:
	var local_slot := 0
	var session: Object = null


func _initialize() -> void:
	_run()
	print("WILD DIRECTOR: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## The planted fault must make the same assertion false.
func _fault(id: String, caught: bool, what: String, detail := "") -> void:
	_gate(id + "f", caught, "planted fault caught: " + what, detail)


static func _quiet_world() -> Dictionary:
	return {"on_road": 1.0, "in_town": 0.0, "road_arterial": 1.0, "season_summer": 1.0, "caravans_transit": 0.5,
		"patrol_strength": 0.5, "home_unrest": 0.1}


func _run() -> void:
	var d := D.doc()
	_gate("WD0", not d.is_empty() and (d.get("kinds", {}) as Dictionary).size() >= 10, "the encounter table loads with at least ten kinds",
		str((d.get("kinds", {}) as Dictionary).keys()))
	_war(d)
	_famine(d)
	_ghost(d)
	_beasts(d)
	_memory(d)
	_quiet(d)
	_rates(d)
	_determinism(d)
	_hooks(d)
	_odds()
	_hour(d)
	_country(d)
	_travel(d)
	_quiet_play(d)


# ------------------------------------------------------------------ the world decides who

func _war(d: Dictionary) -> void:
	var peace := _quiet_world()
	var war := peace.duplicate()
	war["war"] = 1.0
	war["armies_near"] = 1.0
	var wp := D.weights(d, peace)
	var ww := D.weights(d, war)
	_gate("WD1", float(wp["deserters"]) == 0.0 and float(ww["deserters"]) > 0.5 and float(ww["patrol"]) > float(wp["patrol"]),
		"war and armies near bring deserters and more of the watch", "deserters %.2f -> %.2f, patrol %.2f -> %.2f" % [wp["deserters"], ww["deserters"], wp["patrol"], ww["patrol"]])
	var bad := d.duplicate(true)
	((bad["kinds"]["deserters"] as Dictionary)["weight"] as Dictionary)["need"] = []
	((bad["kinds"]["deserters"] as Dictionary)["weight"] as Dictionary)["base"] = 0.4
	_fault("WD1", float(D.weights(bad, peace)["deserters"]) > 0.0, "a table that lets deserters walk in peace is seen")
	# A ward boon on the slot (ValleyPlaces' scaling hook) makes highwaymen rarer and is never the hook staged.
	var ward := [{"kind": "highwaymen", "mult": 0.35, "weight": 0.0, "source": "places", "ref": "boon"},
		{"kind": "highwaymen", "weight": 0.5, "source": "villains", "ref": "chief"}]
	var w0 := D.weights(d, peace, [ward[1]])
	var w1 := D.weights(d, peace, ward)
	_gate("WD1w", float(w0["highwaymen"]) > 0.0 and is_equal_approx(float(w1["highwaymen"]), float(w0["highwaymen"]) * 0.35)
		and String(D.hook_for("highwaymen", ward).get("source", "")) == "villains",
		"a ward boon scales the road's hostile kinds after every add; the scaling hook is never staged", "%.2f -> %.2f" % [w0["highwaymen"], w1["highwaymen"]])
	_fault("WD1w", not is_equal_approx(float(D.weights(d, peace, [ward[1], {"kind": "highwaymen", "weight": 0.0, "source": "places"}])["highwaymen"]), float(w1["highwaymen"])),
		"a ward that only adds (no mult) would leave highwaymen as likely")


func _famine(d: Dictionary) -> void:
	var calm := _quiet_world()
	var hungry := calm.duplicate()
	hungry["famine_near"] = 1.0
	var w0 := D.weights(d, calm)
	var w1 := D.weights(d, hungry)
	_gate("WD2", float(w0["refugees"]) == 0.0 and float(w1["refugees"]) >= 0.9, "famine near fills the road with refugees",
		"%.2f -> %.2f" % [w0["refugees"], w1["refugees"]])
	var typo := calm.duplicate()
	typo["famine_nearby"] = 1.0                     # the fact under a wrong name: no refugees, and the check sees it
	_fault("WD2", float(D.weights(d, typo)["refugees"]) < 0.9, "a misnamed famine fact does not pass as famine")


func _ghost(d: Dictionary) -> void:
	var base := _quiet_world()
	base["spirits_near"] = 1.0
	var day_x := base.duplicate()
	day_x["crossroads"] = 1.0
	var night_road := base.duplicate()
	night_road["night"] = 1.0
	var night_x := night_road.duplicate()
	night_x["crossroads"] = 1.0
	var g_day := float(D.weights(d, day_x)["ghost"])
	var g_road := float(D.weights(d, night_road)["ghost"])
	var g_x := float(D.weights(d, night_x)["ghost"])
	_gate("WD3", g_day == 0.0 and g_road == 0.0 and g_x > 0.5, "the dead wait only at a crossroads by night",
		"day x %.2f, night road %.2f, night x %.2f" % [g_day, g_road, g_x])
	var ctx_day := {"biomes": ["temperate_meadow"], "lair_pois": [], "night": false, "season": "autumn"}
	var ctx_night := ctx_day.duplicate()
	ctx_night["night"] = true
	var filt: Dictionary = d["kinds"]["ghost"]["cast"]["monster"]
	var pd := D.monster_pool(filt, ctx_day)
	var pn := D.monster_pool(filt, ctx_night)
	var names: Array = pn.map(func(e: Array) -> String: return String(e[0]))
	_gate("WD3b", pd.is_empty() and "black_dog" in names and "barrow_wight" in names, "by night the meadow's dead are the black dog and the barrow wight (species.json)",
		str(names))
	_fault("WD3b", not D.monster_pool(filt, ctx_night).is_empty() and D.monster_pool({"families": ["spirit"]}, ctx_day).size() < pn.size(),
		"the day pool is not the night pool")


func _beasts(d: Dictionary) -> void:
	var filt: Dictionary = d["kinds"]["beast_on_kill"]["cast"]["monster"]
	var meadow := {"biomes": ["temperate_meadow"], "lair_pois": [], "night": false, "season": "summer"}
	var deep := {"biomes": ["deepwood", "temperate_meadow"], "lair_pois": [], "night": false, "season": "summer"}
	var den := {"biomes": ["temperate_meadow"], "lair_pois": ["wolf_den"], "night": false, "season": "summer"}
	var deep_night := deep.duplicate()
	deep_night["night"] = true
	var winter := deep.duplicate()
	winter["season"] = "winter"
	var n_meadow := D.monster_pool(filt, meadow).map(func(e: Array) -> String: return String(e[0]))
	var n_deep := D.monster_pool(filt, deep).map(func(e: Array) -> String: return String(e[0]))
	var n_den := D.monster_pool(filt, den).map(func(e: Array) -> String: return String(e[0]))
	var n_night := D.monster_pool(filt, deep_night).map(func(e: Array) -> String: return String(e[0]))
	_gate("WD4", n_meadow.is_empty() and "wolf" in n_deep and not ("werewolf" in n_deep) and "werewolf" in n_night and n_den == ["wolf"],
		"beasts come from the road's biome and the lairs near (open meadow: none; deepwood: wolves, by night werewolves; a wolf den: wolves)",
		"meadow %s deep %s night %s den %s" % [n_meadow, n_deep, n_night, n_den])
	var w_sum := D.pool_weight(D.monster_pool(filt, deep))
	var w_win := D.pool_weight(D.monster_pool(filt, winter))
	_gate("WD4b", w_win > w_sum, "winter packs weigh more (ecology.json)", "%.1f -> %.1f" % [w_sum, w_win])
	var c := D.cast(d, "beast_on_kill", deep, 7, 0, 3)
	_gate("WD4c", String(c.get("species", "")) in n_deep and int(c["count"]) >= 1 and int(c["count"]) <= 3, "the cast is drawn from that pool", str(c))
	var no_beasts := _quiet_world()
	no_beasts["beasts_near"] = 0.0
	var some := no_beasts.duplicate()
	some["beasts_near"] = 1.0
	_gate("WD4d", float(D.weights(d, no_beasts)["beast_on_kill"]) == 0.0 and float(D.weights(d, some)["beast_on_kill"]) > 0.0,
		"no species to cast, no beast on the road (no flat table)")
	var desert := D.monster_pool(filt, {"biomes": ["desert_erg"], "lair_pois": [], "night": false, "season": "summer"}).map(func(e: Array) -> String: return String(e[0]))
	_fault("WD4", not ("wolf" in desert), "a desert road holds no wolves", str(desert))


# ------------------------------------------------------------------ pacing

## Walks `metres` of road in check_m steps under `facts`, drawing as WildEncounters does. Returns the encounters.
func _walk(d: Dictionary, facts: Dictionary, metres: float, rate: float, seed: int, mem_n := -1) -> Array:
	var p := D.pacing(d)
	var cm := float(p["check_m"])
	var st := {"walked_m": 0.0, "now_min": 0.0, "last_m": 0.0, "last_min": 0.0, "checks": 0, "memory": []}
	var keep := int(p["memory"]) if mem_n < 0 else mem_n
	var out: Array = []
	while float(st["walked_m"]) < metres:
		st["walked_m"] = float(st["walked_m"]) + cm
		st["now_min"] = float(st["now_min"]) + cm / 5.0          # walking pace: about 5 m a game minute
		var r := D.draw(d, facts, [], st, rate, seed, 0)
		st["checks"] = int(st["checks"]) + 1
		if String(r["kind"]) == "":
			continue
		out.append({"kind": r["kind"], "at": st["walked_m"], "gap": float(st["walked_m"]) - float(st["last_m"])})
		var mem: Array = st["memory"]
		mem.append(r["kind"])
		while mem.size() > keep:
			mem.pop_front()
		st["last_m"] = st["walked_m"]
		st["last_min"] = st["now_min"]
	return out


static func _busy_world() -> Dictionary:
	var f := _quiet_world()
	for k: String in ["war", "armies_near", "famine_near", "beasts_near", "lairs_near", "bandit_lairs_near", "fame"]:
		f[k] = 1.0
	return f


static func _repeats(encs: Array, window: int) -> int:
	var n := 0
	for i in encs.size():
		for j in range(maxi(0, i - window), i):
			if encs[j]["kind"] == encs[i]["kind"]:
				n += 1
	return n


func _memory(d: Dictionary) -> void:
	var encs := _walk(d, _busy_world(), 60000.0, 1.0, 11)
	var mem := int(D.pacing(d)["memory"])
	_gate("WD5", encs.size() > 100 and _repeats(encs, mem) == 0, "no kind comes back within the last %d met (over %d encounters)" % [mem, encs.size()])
	_fault("WD5", _repeats(_walk(d, _busy_world(), 60000.0, 1.0, 11, 0), mem) > 0, "with no memory the same kinds repeat")
	var ws := D.weights(d, _busy_world(), [], ["highwaymen"])
	_gate("WD5b", float(ws["highwaymen"]) == 0.0 and float(D.weights(d, _busy_world())["highwaymen"]) > 0.0, "a kind in memory is not drawn")


func _quiet(d: Dictionary) -> void:
	var q := D.quiet_bounds(d, 1.0)
	var encs := _walk(d, _busy_world(), 30000.0, 1.0, 5)
	var min_gap := INF
	for e: Dictionary in encs:
		min_gap = minf(min_gap, float(e["gap"]))
	_gate("WD6", min_gap >= float(q["m"]), "a quiet stretch of %.0f m follows every encounter" % float(q["m"]), "shortest gap %.0f m" % min_gap)
	var st := {"walked_m": 100.0, "now_min": 500.0, "last_m": 0.0, "last_min": 0.0, "checks": 3}
	_gate("WD6b", String(D.due(d, st, 1.0, 5, 0)["reason"]) == "quiet", "100 m after an encounter the road stays quiet")
	var st2 := {"walked_m": 400.0, "now_min": 5.0, "last_m": 0.0, "last_min": 0.0, "checks": 3}
	_gate("WD6c", String(D.due(d, st2, 1.0, 5, 0)["reason"]) == "quiet", "and so it does within %.0f game minutes, however far you run" % float(q["min"]))
	var bad := d.duplicate(true)
	bad["pacing"]["quiet_m"] = 0.0
	bad["pacing"]["floor_m"] = 0.0
	bad["pacing"]["quiet_min"] = 0.0
	bad["pacing"]["floor_min"] = 0.0
	var bad_min := INF
	for e2: Dictionary in _walk(bad, _busy_world(), 30000.0, 1.0, 5):
		bad_min = minf(bad_min, float(e2["gap"]))
	_fault("WD6", bad_min < float(q["m"]), "a table with no quiet stretch is seen", "shortest gap %.0f m" % bad_min)


func _rates(d: Dictionary) -> void:
	var w := _busy_world()
	var n0 := _walk(d, w, 20000.0, 0.0, 9).size()
	var e1 := _walk(d, w, 20000.0, 1.0, 9)
	var e3 := _walk(d, w, 20000.0, 3.0, 9)
	_gate("WD7", n0 == 0, "encounter rate 0: nothing on the road", "%d" % n0)
	var floor_m := float(D.pacing(d)["floor_m"])
	var min3 := INF
	for e: Dictionary in e3:
		min3 = minf(min3, float(e["gap"]))
	_gate("WD7b", e3.size() > e1.size() * 2 and min3 >= floor_m and float(e3.size()) <= 20000.0 / floor_m,
		"rate 3 is denser than 1 but never closer than %.0f m" % floor_m, "rate1 %d rate3 %d shortest %.0f m" % [e1.size(), e3.size(), min3])
	var mean1 := 20000.0 / maxf(1.0, float(e1.size()))
	var want1 := D.mean_gap_m(d, 1.0)
	_gate("WD7c", absf(mean1 - want1) / want1 < 0.25, "the mean gap at rate 1 is the named mean (%.0f m)" % want1, "walked %.0f m" % mean1)
	_gate("WD7d", D.mean_gap_m(d, 0.0) == INF and D.clamp_rate(9.0) == 3.0 and D.clamp_rate(-1.0) == 0.0, "the rate is bounded 0..3")
	_fault("WD7", _walk(d, w, 20000.0, 0.5, 9).size() > 0, "a rate above 0 does draw")


func _determinism(d: Dictionary) -> void:
	var a := _walk(d, _busy_world(), 10000.0, 1.0, 21)
	var b := _walk(d, _busy_world(), 10000.0, 1.0, 21)
	var c := _walk(d, _busy_world(), 10000.0, 1.0, 22)
	_gate("WD8", str(a) == str(b) and a.size() > 10, "the same seed walks the same road", "%d encounters" % a.size())
	_fault("WD8", str(a) != str(c), "another seed walks another road")


func _hooks(d: Dictionary) -> void:
	var f := _quiet_world()
	var base := float(D.weights(d, f)["highwaymen"])
	var hooks := [{"kind": "highwaymen", "weight": 2.0, "source": "villains", "ref": "v1", "facts": {"chief": "Odo Varn"}},
		{"kind": "sky_whales", "weight": 3.0, "source": "villains"}]
	var ws := D.weights(d, f, hooks)
	_gate("WD9", absf(float(ws["highwaymen"]) - base - 2.0) < 0.001 and not ws.has("sky_whales") and String(D.hook_for("highwaymen", hooks).get("ref", "")) == "v1",
		"a provider's hook adds its weight to the kind it names (an unknown kind is left to its provider)")
	_fault("WD9", float(D.weights(d, f, hooks, ["highwaymen"])["highwaymen"]) == 0.0, "memory wins over a hook")


func _odds() -> void:
	var hi := D.odds_of({"base": 0.9, "fame": 1.0}, {"fame_raw": 500.0}, 1)
	var lo := D.odds_of({"base": 0.1, "count": -1.0}, {}, 6)
	_gate("WD10", hi == 0.95 and lo == 0.05, "odds are never sure and never hopeless", "%.2f %.2f" % [hi, lo])
	_gate("WD10b", D.amount({"pct": 0.12, "min": 6, "max": 60}, 130) == 16 and D.amount({"pct": 0.12, "min": 6, "max": 60}, 0) == 6
		and D.amount({"pct": 0.12, "min": 6, "max": 60}, 10000) == 60, "the toll follows the purse within its bounds")
	_fault("WD10", D.odds_of({"base": 0.5}, {}, 0) == 0.5, "odds without terms are their base")


# ------------------------------------------------------------------ no kind again within an hour of play

## Walks `metres` as _walk does with a play clock: `mps` metres a real second, so each check is check_m / mps seconds of
## play. Returns the encounters with their play second.
func _walk_played(d: Dictionary, facts: Dictionary, metres: float, rate: float, seed: int, mps: float) -> Array:
	var p := D.pacing(d)
	var cm := float(p["check_m"])
	var st := {"walked_m": 0.0, "now_min": 0.0, "last_m": 0.0, "last_min": 0.0, "checks": 0, "memory": [], "recent": {}, "play_s": 0.0}
	var out: Array = []
	while float(st["walked_m"]) < metres:
		st["walked_m"] = float(st["walked_m"]) + cm
		st["now_min"] = float(st["now_min"]) + cm / 5.0
		st["play_s"] = float(st["play_s"]) + cm / mps
		var r := D.draw(d, facts, [], st, rate, seed, 0)
		st["checks"] = int(st["checks"]) + 1
		if String(r["kind"]) == "":
			continue
		out.append({"kind": r["kind"], "play_s": st["play_s"]})
		var mem: Array = st["memory"]
		mem.append(r["kind"])
		while mem.size() > int(p["memory"]):
			mem.pop_front()
		(st["recent"] as Dictionary)[String(r["kind"])] = st["play_s"]
		st["last_m"] = st["walked_m"]
		st["last_min"] = st["now_min"]
		st["last_play_s"] = st["play_s"]
	return out


## Pairs of the same kind met less than `window_s` of play apart.
static func _repeats_within(encs: Array, window_s: float) -> int:
	var n := 0
	for i in encs.size():
		for j in range(0, i):
			if encs[j]["kind"] == encs[i]["kind"] and float(encs[i]["play_s"]) - float(encs[j]["play_s"]) < window_s:
				n += 1
	return n


func _hour(d: Dictionary) -> void:
	var p := D.pacing(d)
	var win_min := float(p.get("repeat_window_play_min", 0.0))
	var win_s := win_min * 60.0
	_gate("WD13", win_min >= 60.0, "the no-repeat window is an hour of play or more (pacing.repeat_window_play_min %.0f)" % win_min)
	# barred(): the short memory, and a kind met 10 min of play ago; not one met 61 min ago.
	var rec := {"pilgrims": 1000.0, "patrol": 1000.0 - 51.0 * 60.0}
	var b := D.barred(p, ["duel"], rec, 1000.0 + 600.0)
	_gate("WD13b", "duel" in b and "pilgrims" in b and not ("patrol" in b), "a kind met within the hour is barred, one met over an hour ago is not", str(b))
	var p0 := p.duplicate()
	p0["repeat_window_play_min"] = 0.0
	_fault("WD13b", not ("pilgrims" in D.barred(p0, ["duel"], rec, 1600.0)), "with no window only the short memory bars")
	# A busy road walked at a run (5 m a second of play, rate 3: an encounter every minute or two) for three hours.
	var encs := _walk_played(d, _busy_world(), 5.0 * 3.0 * 3600.0, 3.0, 11, 5.0)
	var reps := _repeats_within(encs, win_s)
	_gate("WD13c", encs.size() >= 12 and reps == 0, "no kind comes back within %.0f min of play (%d encounters in 3 h at rate 3)" % [win_min, encs.size()], "repeats %d" % reps)
	var d0 := d.duplicate(true)
	d0["pacing"]["repeat_window_play_min"] = 0.0
	var reps0 := _repeats_within(_walk_played(d0, _busy_world(), 5.0 * 3.0 * 3600.0, 3.0, 11, 5.0), win_s)
	_fault("WD13c", reps0 > 0, "with the window off the same kinds come back within the hour", "repeats %d" % reps0)
	# After the hour they may come back: the road is not emptied for good.
	var kinds_after := {}
	for e: Dictionary in encs:
		kinds_after[e["kind"]] = int(kinds_after.get(e["kind"], 0)) + 1
	var again := 0
	for k: Variant in kinds_after:
		again += 1 if int(kinds_after[k]) > 1 else 0
	_gate("WD13d", again > 0, "past the hour a kind can be met again (the window does not empty the road)", str(kinds_after))
	# The log: stamps on remember, keeps them over a save, and an old save (without them) loads with nothing barred.
	var lg := WildEncounterLog.new()
	lg.add_play(0, 0.5)
	for _i in 120:
		lg.add_play(0, 1.0)
	lg.remember(0, "pilgrims", p)
	lg.add_play(0, 600.0)                         # one frame counts a second at most
	lg.slot(0)["last_play_s"] = 120.5
	var saved := JSON.parse_string(JSON.stringify(lg.to_dict(0))) as Dictionary
	var lg2 := WildEncounterLog.new()
	var ok2 := bool(lg2.from_dict(0, saved)["ok"])
	var old := saved.duplicate(true)
	old.erase("play_ms")
	old.erase("recent_ms")
	old["memory"] = []
	var lg3 := WildEncounterLog.new()
	var ok3 := bool(lg3.from_dict(0, old)["ok"])
	_gate("WD13e", ok2 and absf(lg2.play_s(0) - 121.5) < 0.01 and "pilgrims" in lg2.barred(0, p) and ok3 and lg3.play_s(0) == 0.0
		and lg3.barred(0, p).is_empty(), "the play clock and the stamps survive a save; an old save loads with nothing barred",
		"play %.2f barred %s old ok %s" % [lg2.play_s(0), str(lg2.barred(0, p)), ok3])
	_gate("WD13f", absf(float(lg2.slot(0)["last_play_s"]) - 120.5) < 0.01 and float(lg3.slot(0)["last_play_s"]) >= 0.0,
		"the play-time quiet stretch survives a save (a load is not a way to meet someone sooner)")
	var no_last := saved.duplicate(true)
	no_last.erase("last_play_ms")
	var lg5 := WildEncounterLog.new()
	lg5.from_dict(0, no_last)
	_fault("WD13f", float(lg5.slot(0)["last_play_s"]) == 0.0, "a save without it starts the road as if nobody had just been met")
	var cut := saved.duplicate(true)
	cut.erase("recent_ms")
	cut["memory"] = []
	var lg4 := WildEncounterLog.new()
	lg4.from_dict(0, cut)
	_fault("WD13e", not ("pilgrims" in lg4.barred(0, p)), "a save without the stamps forgets the hour")


# ------------------------------------------------------------------ the country: facts by position

func _country(d: Dictionary) -> void:
	var base := {"on_road": true, "klass": "arterial", "road": "", "in_town": false}
	var near := base.duplicate()
	near.merge({"country": true, "biome": "taiga", "town_sid": 0, "town_m": 10.0})
	var far := base.duplicate()
	far.merge({"country": true, "biome": "taiga", "town_sid": 0, "town_m": 900.0})
	var clock := {"hour": 12.0, "now_min": 720.0}
	var fn: Dictionary = WildWorldRead.read(null, 0, near, clock, {}, d)["facts"]
	var ff: Dictionary = WildWorldRead.read(null, 0, far, clock, {}, d)["facts"]
	var fv: Dictionary = WildWorldRead.read(null, 0, base, clock, {}, d)["facts"]
	var ctx_far: Dictionary = WildWorldRead.read(null, 0, far, clock, {}, d)["ctx"]
	_gate("WD15", float(fn["near_town"]) > 0.9 and float(fn["far_from_town"]) == 0.0 and float(ff["far_from_town"]) == 1.0
		and float(ff["near_town"]) == 0.0 and (ctx_far["biomes"] as Array) == ["taiga"] and float(ff.get("biome_taiga", 0.0)) == 1.0,
		"the country's facts: near a town / far from every town, and the biome of the ground itself",
		"near %s far %s biomes %s" % [str([fn["near_town"], fn["far_from_town"]]), str([ff["near_town"], ff["far_from_town"]]), str(ctx_far["biomes"])])
	var wn := D.weights(d, fn)
	var wf := D.weights(d, ff)
	var near_kinds := ["patrol", "pilgrims", "broken_cart"]
	var far_kinds := ["ghost", "deserters", "beast_on_kill"]
	var ok := true
	var why: Array = []
	for k: String in near_kinds:
		if not (float(wn[k]) > float(wf[k])):
			ok = false
			why.append(k)
	var fw := _busy_world()
	fw.merge({"night": 1.0, "crossroads": 1.0, "spirits_near": 1.0}, true)
	var fwn := fw.duplicate()
	fwn["near_town"] = 1.0
	var fwf := fw.duplicate()
	fwf["far_from_town"] = 1.0
	for k2: String in far_kinds:
		if not (float(D.weights(d, fwf)[k2]) > float(D.weights(d, fwn)[k2])):
			ok = false
			why.append(k2)
	_gate("WD15b", ok, "near a town patrols, pilgrims and carts weigh more; far out the dead, deserters and beasts", str(why))
	var stripped := fv.duplicate()
	stripped.erase("near_town")
	stripped.erase("far_from_town")
	var same := str(D.weights(d, fv)) == str(D.weights(d, stripped))
	_gate("WD15c", float(fv["near_town"]) == 0.0 and float(fv["far_from_town"]) == 0.0 and not fv.has("biome_taiga") and same,
		"the valley (region off) reads neither fact: its weights are as before")
	var bad := d.duplicate(true)
	for k4: String in near_kinds:
		(bad["kinds"][k4]["weight"]["add"] as Dictionary).erase("near_town")
	var bw := D.weights(bad, fn)
	var bwf := D.weights(bad, ff)
	var caught := false
	for k5: String in near_kinds:
		caught = caught or not (float(bw[k5]) > float(bwf[k5]))
	_fault("WD15b", caught, "a table without the near_town weights makes no difference near a town")


# ------------------------------------------------------------------ fast travel draws from the same director

func _boot(rate: float) -> ValleySession:
	var s := ValleySession.new()
	var res := s.boot({"seed": 7, "preset": "old_empire", "jump_in_year": 2, "threads": 2, "player_slots": [0],
		"config_overrides": {"travel.encounter_rate": rate}})
	if not bool(res.get("ok", false)):
		s.release()
		return null
	return s


func _trips(s: ValleySession, n: int) -> Array:
	var home := s.active_settlement_id
	var other := 0
	var sids: Array = []
	for st: Dictionary in s.chronicle.call(&"get_settlements"):
		sids.append(int(st.id))
	sids.sort()
	for sid: int in sids:
		if sid != home:
			other = sid
			break
	var out: Array = []
	for i in n:
		var dest := other if i % 2 == 0 else home
		var r := s.travel_to_settlement(0, dest, {"gait": "walk"})
		out.append(r)
	return out


func _travel(d: Dictionary) -> void:
	var s := _boot(3.0)
	if s == null:
		_gate("WD11", false, "a session boots for fast travel")
		return
	var trips := _trips(s, 20)
	var kinds: Array = []
	var ok := true
	for r: Dictionary in trips:
		ok = ok and bool(r.get("ok", false))
		var k := String(r.get("encounter", "none"))
		if k != "none":
			kinds.append(k)
			ok = ok and (d["kinds"] as Dictionary).has(k) and String((r["trip"] as Dictionary).get("encounter_text", "")) != ""
	var logged: Array = WildEncounterLog.of(s).entries(0).filter(func(e: Dictionary) -> bool: return String(e.get("where", "")) == "travel")
	var mem := int(D.pacing(d)["memory"])
	var reps := 0
	for i in kinds.size():
		for j in range(maxi(0, i - mem), i):
			if kinds[j] == kinds[i]:
				reps += 1
	_gate("WD11", ok and kinds.size() >= 2 and logged.size() == kinds.size() and reps == 0,
		"fast travel meets the director's kinds (with a text), logged for the slot, none repeated in memory", str(kinds))
	var uniq := {}
	for k: Variant in kinds:
		uniq[k] = true
	_gate("WD14", uniq.size() == kinds.size(), "twenty trips in a row (minutes of play) never meet a kind twice", str(kinds))
	s.release()
	var s0 := _boot(0.0)
	var none := true
	for r0: Dictionary in _trips(s0, 4):
		none = none and String(r0.get("encounter", "none")) == "none"
	_gate("WD12", none and WildEncounterLog.of(s0).entries(0).is_empty(), "rate 0: fast travel meets nobody")
	_fault("WD12", not kinds.is_empty(), "rate 3 does meet someone", str(kinds.size()))
	s0.release()


## COUNTRY.md: on foot at a sprint the road met someone about once a minute. The play-time stretch keeps it nearer one
## meeting in three minutes at rate 1 (no two closer than quiet_play_s of play).
func _quiet_play(d: Dictionary) -> void:
	var facts := {"on_road": 1.0}
	var q := D.quiet_bounds(d, 1.0)
	var encs := _walk_played(d, facts, 12000.0, 1.0, 11, 6.0)
	var gap := _min_gap(encs)
	_gate("WD16", float(q["play_s"]) >= 120.0 and encs.size() >= 3 and gap >= float(q["play_s"]) - 0.01,
		"at rate 1 two meetings are at least %.0f s of play apart (%d in 12 km at 6 m/s, closest %.0f s)" % [float(q["play_s"]), encs.size(), gap])
	var d0 := d.duplicate(true)
	(d0["pacing"] as Dictionary)["quiet_play_s"] = 0.0
	(d0["pacing"] as Dictionary)["floor_play_s"] = 0.0
	var encs0 := _walk_played(d0, facts, 12000.0, 1.0, 11, 6.0)
	_fault("WD16", _min_gap(encs0) < float(q["play_s"]), "with no play-time stretch meetings come closer than that",
		"closest %.0f s, %d meetings" % [_min_gap(encs0), encs0.size()])

	# WD18: a den near the road sends its own beasts, by their name.
	var enc := WildEncounters.new()
	var hk := {"kind": "beast_on_kill", "weight": 2.0, "ref": "x", "facts": {"species": "dire_boar", "beasts": "great boars", "den": "the wallow"}}
	var c18 := D.cast_hook({"count": 2, "species": "wolf", "monster": "wolf", "tribe": ""}, hk)
	var nobody := BareValley.new()                   # a valley without a session: the words need none
	var v18: Dictionary = enc._vars(nobody, "beast_on_kill", (d["kinds"] as Dictionary)["beast_on_kill"], c18, {"world": {}, "facts": {}, "ctx": {}}, hk)
	nobody.free()
	_gate("WD18", String(c18["species"]) == "dire_boar" and String(v18["species"]) == String(D.species_words("dire_boar")["name"]) and not String(v18["species"]).contains("_")
		and String(D.cast_hook({"species": "bandit"}, hk)["species"]) == "bandit", "a den's hook casts the den's own species, told by its name", str(v18["species"]))
	_fault("WD18", String(D.cast_hook({"species": "wolf", "monster": "wolf"}, {"facts": {"species": "no_such"}})["species"]) == "wolf", "an unknown species in a hook is ignored")
	# WD17: a find or a town just left holds the road quiet for a while, then lets go; rate 3 shortens it.
	var st17 := {"walked_m": 5000.0, "last_m": 0.0, "now_min": 5000.0, "last_min": 0.0, "play_s": 1000.0, "last_play_s": 0.0, "checks": 0}
	var hold := D.hold_s(d, "place", 1.0)
	var lg17 := WildEncounterLog.new()
	lg17.add_play(0, 1.0)
	lg17.hold(0, hold)
	var held := st17.duplicate()
	held["hold_until_s"] = 1000.0 + hold - 1.0
	var over := st17.duplicate()
	over["hold_until_s"] = 999.0
	var far := {"walked_m": 5000.0, "last_m": 0.0, "now_min": 5000.0, "last_min": 0.0}
	var eager := far.merged({"eager": 3.0})
	_gate("WD17b", is_equal_approx(float(D.due(d, eager, 1.0, 7, 0)["p"]), minf(3.0 * float(D.due(d, far, 1.0, 7, 0)["p"]), float(d["pacing"]["max_check_p"])))
		and not bool(D.due(d, eager.merged({"walked_m": 10.0}, true), 1.0, 7, 0)["due"]) and D.calm(d, "hold_ahead_m", 1.0) >= 300.0 and is_equal_approx(D.calm(d, "hold_ahead_m", 2.0) * 2.0, D.calm(d, "hold_ahead_m", 1.0)) and D.calm(d, "hold_words_s", 3.0) == 0.0,
		"the wide country's checks are more eager, never past the quiet stretch; the holds about a town fade on a denser journey", "p %.2f" % float(D.due(d, eager, 1.0, 7, 0)["p"]))
	_gate("WD17", hold >= 45.0 and D.hold_s(d, "town", 1.0) >= 30.0 and is_equal_approx(D.hold_s(d, "place", 3.0), hold / 3.0)
		and String(D.due(d, held, 1.0, 11, 0)["reason"]) == "quiet" and String(D.due(d, over, 1.0, 11, 0)["reason"]) != "quiet"
		and is_equal_approx(float(lg17.slot(0)["hold_until_s"]), 1.0 + hold),
		"after a find nobody is met for %.0f s of play, then the road is open again" % hold)
	held.erase("hold_until_s")
	_fault("WD17", String(D.due(d, held, 1.0, 11, 0)["reason"]) != "quiet", "without the hold the next check may bring someone at once")


static func _min_gap(encs: Array) -> float:
	var g := INF
	for i in range(1, encs.size()):
		g = minf(g, float(encs[i]["play_s"]) - float(encs[i - 1]["play_s"]))
	return g
