extends SceneTree
## Cloud Y (EV): each of the six worlds has one road meeting that only it has (docs/cloud/y/EVENINGS.md). Pure, headless:
## the rules pick it, no two worlds share it, its words are nobody else's, it takes the place of an ordinary meeting and
## adds none, the same seed brings it at the same check, and a save from before is never owed one. Every check runs again
## on a planted fault and must catch it. Prints the before-and-after counts.
##
## Run: godot --headless --path game --script res://tests/wild/test_wild_evenings.gd   (under a minute)

const D := preload("res://world/wild/wild_encounter_director.gd")
const EV := preload("res://world/wild/wild_evening.gd")
const JK := preload("res://core/journey_knobs.gd")
const E := preload("res://people/people_enums.gd")

const WORLDS := {"old_empire": "evening_milestone", "dark_age": "evening_ember", "free_cities": "evening_bill",
	"shattered_provinces": "evening_drums", "frontier_colonies": "evening_frame", "daggerfall_classic": "evening_map"}
const SEEDS := 60
## A run of this many words found twice is a copied line.
const RUN_WORDS := 6
const STEP_S := 3.75          # a check's 15 m at walking pace
const MIN_PER_S := 0.8        # game minutes a second of play (time_scale 48)

var checks := 0
var fails := 0


func _initialize() -> void:
	_run()
	print("WILD EVENINGS: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _fault(id: String, caught: bool, what: String, detail := "") -> void:
	_gate(id + "f", caught, "planted fault caught: " + what, detail)


func _run() -> void:
	var own := EV.doc()
	_shape(own)
	_exclusive(own)
	_words(own)
	_never_ordinary()
	_pacing()
	_same_seed()
	_saves()
	_left_and_told()


# ------------------------------------------------------------------ the table is whole

func _shape(own: Dictionary) -> void:
	var kinds: Dictionary = own.get("kinds", {})
	var bad := _broken(kinds, own.get("looks", {}))
	_gate("EV0", kinds.size() == 6 and bad.is_empty(), "six meetings, each with four or five answers that cost or bring something", str(bad))
	var broke := kinds.duplicate(true)
	broke["evening_map"]["choices"][0]["law"] = "Gossip"
	broke["evening_map"]["choices"][1]["money"] = "+gold"
	broke["evening_bill"]["texts"]["body"] += " {nobody}"
	broke["evening_ember"]["choices"][0].erase("odds")
	_fault("EV0", _broken(broke, own.get("looks", {})).size() == 4, "a deed no store knows, a sum with no amount, a name nobody fills, an answer whose win and lose hang loose",
		str(_broken(broke, own.get("looks", {}))))


func _broken(kinds: Dictionary, looks: Dictionary) -> Array:
	var out: Array = []
	var fl := FactionLedger.new()
	for k: String in kinds.keys():
		var spec: Dictionary = kinds[k]
		var amounts: Dictionary = spec.get("amounts", {})
		var known: Array = ["road", "home", "realm", "enemy", "rival", "ruler", "place", "money"] + amounts.keys()
		if not looks.has(k):
			out.append("%s: nobody to draw" % k)
		var cs: Array = spec.get("choices", [])
		var felt := 0
		var texts: Array = (spec["texts"] as Dictionary).values()
		for c: Dictionary in cs:
			var parts: Array = [c]
			for w: String in ["win", "lose", "won"]:
				if c.has(w):
					parts.append(c[w])
			if c.has("odds") != c.has("win") or c.has("win") != c.has("lose"):
				out.append("%s.%s: odds without both ends" % [k, c["id"]])
			var moves := false
			for p: Dictionary in parts:
				for t: String in ["label", "hint", "outcome", "rumour", "echo"]:
					if p.has(t):
						texts.append(p[t])
				if p.has("money"):
					moves = true
					if not amounts.has(String(p["money"]).trim_prefix("+").trim_prefix("-")):
						out.append("%s.%s: money %s" % [k, c["id"], p["money"]])
				if p.has("law") and not (StringName(String(p["law"])) in E.DEED_KINDS):
					out.append("%s.%s: law %s" % [k, c["id"], p["law"]])
				if p.has("standing") and fl.resolve_canonical_deed(String(p["standing"])) == "" and not String(p["standing"]).begins_with("deed."):
					out.append("%s.%s: standing %s" % [k, c["id"], p["standing"]])
				for g: Variant in (p.get("goods", {}) as Dictionary).keys():
					moves = true
					if not ValleySurfaces.BASE_PRICES.has(StringName(String(g))):
						out.append("%s.%s: goods %s" % [k, c["id"], g])
				moves = moves or p.has("hp") or p.has("standing") or p.has("fight") or p.has("place")
			var told: bool = parts.any(func(p: Dictionary) -> bool: return p.has("rumour")) and parts.any(func(p: Dictionary) -> bool: return p.has("echo"))
			if String(c["id"]) != "avoid" and not told:
				out.append("%s.%s: nobody tells of it" % [k, c["id"]])
			felt += 1 if moves else 0
		if cs.size() < 4 or cs.size() > 5 or felt < 3:
			out.append("%s: %d answers, %d felt" % [k, cs.size(), felt])
		for t: Variant in texts:
			for m: RegExMatch in RegEx.create_from_string("\\{([a-z_]+)\\}").search_all(String(t)):
				if not (m.get_string(1) in known):
					out.append("%s: {%s}" % [k, m.get_string(1)])
	return out


# ------------------------------------------------------------------ only there

func _exclusive(own: Dictionary) -> void:
	var fit := {}
	for w: String in WORLDS:
		fit[w] = EV.fitting(JK.world_rules(w, {}))
	var ok: bool = WORLDS.keys().all(func(w: String) -> bool: return fit[w] == [WORLDS[w]])
	_gate("EV1", ok, "each of the six worlds' rules fit one meeting, and no other world's do", str(fit))
	var files: Array = Array(DirAccess.get_files_at(DataRoot.presets_dir())).filter(func(f: String) -> bool: return f.ends_with(".json"))
	_gate("EV1n", files.size() == WORLDS.size() and files.all(func(f: String) -> bool: return WORLDS.has(f.get_basename())), "no seventh world without one", str(files))
	var loose := own.duplicate(true)
	loose["kinds"]["evening_bill"]["world"]["when"] = [["factions.guilds", "at_least", "many"]]      # The Wide Country has many guilds too
	_fault("EV1", EV.fitting(JK.world_rules("daggerfall_classic", {}), loose).size() == 2, "a condition that fits two worlds")
	_fault("EV1h", not EV.holds(["monsters.pressur", "at_least", "low"], {}) and not EV.holds(["monsters.pressure", "at_least", "dreadful"], {"monsters.pressure": "very_high"})
		and not EV.holds(["monsters.pressure", "at_most", "dreadful"], {"monsters.pressure": "low"}), "a misspelt rule or option holds nowhere")
	# A world of his own making.
	var tame := JK.world_rules("dark_age", {"monsters.pressure": "low"})
	var both := JK.world_rules("dark_age", {"factions.guilds": "many", "politics.independents": ["city_states"]})
	var seen := {}
	var same := true
	for sd in range(1, 41):
		var k := EV.kind_for(both, sd)
		same = same and k == EV.kind_for(both, sd)
		seen[k] = true
	_gate("EV2", EV.kind_for(tame, 11) == "" and seen.size() == 2 and seen.has("evening_ember") and seen.has("evening_bill") and same,
		"a tame dark age has an ordinary first meeting; a world that is two worlds has one of the two, by its seed", str(seen.keys()))


# ------------------------------------------------------------------ nobody else's words

static func _lines(kind: Dictionary) -> Array:
	var out: Array = []
	var walk := func(v: Variant, f: Callable) -> void:
		if v is Dictionary:
			for k: Variant in v:
				if not (String(k) in ["doc", "when", "looks"]):
					f.call(v[k], f)
		elif v is Array:
			for x: Variant in v:
				f.call(x, f)
		elif v is String and (v as String).contains(" ") and not (v as String).begins_with("[@interact]"):
			out.append(v)
	walk.call(kind, walk)
	return out


static func _runs(text: String) -> Array:
	var plain := RegEx.create_from_string("[^a-z{} ]").sub(text.to_lower().replace("\n", " "), "", true)
	var w := plain.split(" ", false)
	var out: Array = []
	for i in range(0, w.size() - RUN_WORDS + 1):
		out.append(" ".join(w.slice(i, i + RUN_WORDS)))
	return out


## Runs of words found in two lines of `kinds`, or in one of them and in `others` (run -> file).
static func _copied(kinds: Dictionary, others: Dictionary) -> Array:
	var seen := {}
	var out: Array = []
	var line := 0
	for k: String in kinds:
		for t: String in _lines(kinds[k]):
			line += 1
			for r: Variant in _runs(t):
				if seen.has(r) and int(seen[r]) != line:
					out.append("%s: '%s'" % [k, r])
				elif others.has(r):
					out.append("%s: '%s' of %s" % [k, r, others[r]])
				seen[r] = line
	return out


func _words(own: Dictionary) -> void:
	var others := {}
	for f: String in ["wild_encounters.json", "onward.json", "road_life.json", "rumours.json", "villains.json", "wayside_life.json", "realm_heralds.json", "realm_collectors.json"]:
		var d: Variant = DataRoot.load_json("surfacing/" + f)
		if d is Dictionary:
			for t: String in _lines(d):
				for r: Variant in _runs(t):
					others[r] = f
	var got := _copied(own["kinds"], others)
	_gate("EV3", others.size() > 2000 and got.is_empty(), "no run of %d words stands twice, here or in the road's other tables (%d runs read)" % [RUN_WORDS, others.size()], str(got.slice(0, 6)))
	var forged: Dictionary = (own["kinds"] as Dictionary).duplicate(true)
	forged["evening_map"]["choices"][4]["outcome"] = "You wave, and " + String(D.doc()["kinds"]["refugees"]["choices"][1]["outcome"])
	forged["evening_bill"]["choices"][4]["outcome"] = forged["evening_frame"]["choices"][0]["outcome"]
	var bad := _copied(forged, others)
	_fault("EV3", bad.any(func(s: String) -> bool: return s.begins_with("evening_map")) and bad.size() > 10, "a line lifted from the refugees, and one from another world")


func _never_ordinary() -> void:
	var d := D.doc()
	var all_on := {}
	for k: String in d["kinds"]:
		for part: String in ["add", "mult"]:
			for f: Variant in ((d["kinds"][k]["weight"] as Dictionary).get(part, {}) as Dictionary):
				all_on[f] = 1.0
	all_on["in_town"] = 0.0
	var wts := D.weights(d, all_on)
	var own: Array = WORLDS.values()
	_gate("EV4", own.all(func(k: String) -> bool: return wts.has(k) and float(wts[k]) == 0.0), "the ordinary draw, fast travel and older journeys never bring them", "%d kinds weighed" % wts.size())
	var bad := d.duplicate(true)
	bad["kinds"]["evening_map"]["weight"]["base"] = 0.4
	_fault("EV4", float(D.weights(bad, all_on)["evening_map"]) > 0.0, "a weight of its own would let it into every world")


# ------------------------------------------------------------------ in the place of one, not beside

## A walk outside the walls of `seconds` of play from the journey's first minute, a check every 15 m, as
## WildEncounters.check plays it. `mode`: before (no evening) | now | beside (a planted fault: its own clock on top).
static func _walk(world: String, world_seed: int, seconds: float, mode: String, rate := 1.0) -> Array:
	var d := D.doc()
	var p := D.pacing(d)
	var st := {"walked_m": 0.0, "last_m": 0.0, "last_min": 0.0, "checks": 0, "memory": [], "recent": {}, "play_s": 0.0, "last_play_s": 0.0,
		"evening": EV.begin() if mode != "before" else {}}
	var ov := JK.world_rules(world, {})
	var facts := {"on_road": 1.0, "road_arterial": 1.0, "caravans_transit": 0.5, "patrol_strength": 0.5, "home_unrest": 0.1, "beasts_near": 0.6}
	var met: Array = []
	while float(st["play_s"]) < seconds:
		st["play_s"] = float(st["play_s"]) + STEP_S
		st["walked_m"] = float(st["walked_m"]) + 15.0
		var now := float(st["play_s"]) * MIN_PER_S
		EV.seen(st, now)
		var view := st.duplicate()
		view["now_min"] = now
		var barred := D.barred(p, st["memory"], st["recent"], float(st["play_s"]))
		var du := D.due(d, view, rate, world_seed, 0)
		var own := EV.turn(st, du, D.check_p(d, rate), ov, world_seed, barred)
		if mode == "beside" and bool(du["due"]) and not bool(own["due"]):
			own = {"due": true, "reason": "due", "kind": ""}
		var n := int(st["checks"])
		st["checks"] = n + 1
		if not bool(own["due"]):
			continue
		var kind := String(own["kind"]) if String(own["kind"]) != "" else D.pick(D.weights(d, facts, [], barred), world_seed, 0, n)
		if kind == "":
			continue
		if mode == "now" and String(own["kind"]) != "":
			EV.stands_for(st, D.pick(D.weights(d, facts, [], barred), world_seed, 0, n))
		EV.placed(st, kind)
		(st["recent"] as Dictionary)[kind] = float(st["play_s"])
		st["memory"] = ((st["memory"] as Array) + [kind]).slice(-int(p["memory"]))
		met.append({"kind": kind, "s": float(st["play_s"]), "m": float(st["walked_m"]), "gap_m": float(st["walked_m"]) - float(st["last_m"])})
		if mode != "beside" or not EV.is_own(kind):
			st["last_m"] = st["walked_m"]
			st["last_min"] = now
			st["last_play_s"] = st["play_s"]
	return met


## [meetings an evening (412 s of play, 18:00 to 23:30), meetings an hour of play over the first hour], means over SEEDS.
static func _counts(world: String, mode: String, rate := 1.0) -> Array:
	var eve := 0
	var hour := 0
	for sd in range(1, SEEDS + 1):
		var met := _walk(world, sd, 3600.0, mode, rate)
		hour += met.size()
		eve += met.filter(func(m: Dictionary) -> bool: return float(m["s"]) <= 412.5).size()
	return [float(eve) / SEEDS, float(hour) / SEEDS]


func _pacing() -> void:
	var quiet := float(D.quiet_bounds(D.doc(), 1.0)["m"])
	print("EV5 meetings, means over %d seeds:   first evening (412 s)   first hour of play (3,600 s)" % SEEDS)
	var before := 0.0
	var after := 0.0
	var first := true
	var alone := true
	var late := 0.0
	for w: String in WORLDS:
		var b := _counts(w, "before")
		var a := _counts(w, "now")
		before += float(b[1])
		after += float(a[1])
		print("     %-20s before %.2f  after %.2f         before %.2f  after %.2f" % [w, b[0], a[0], b[1], a[1]])
		for sd in range(1, SEEDS + 1):
			var met := _walk(w, sd, 3600.0, "now")
			first = first and not met.is_empty() and String(met[0]["kind"]) == WORLDS[w] and float(met[0]["gap_m"]) >= quiet
			late = maxf(late, float(met[0]["s"]))
			alone = alone and met.filter(func(m: Dictionary) -> bool: return EV.is_own(String(m["kind"]))).size() == 1
	_gate("EV5", after <= before * 1.02 and after >= before * 0.95, "the road holds as many meetings as before", "%.3f an hour before, %.3f after" % [before / 6.0, after / 6.0])
	_gate("EV5b", first and alone and late <= 412.5, "in every world and seed the first meeting is the world's own, once, past the quiet stretch and inside the first evening",
		"latest at %.0f s of play outside" % late)
	var beside := _counts("dark_age", "beside")
	var plain := _counts("dark_age", "before")
	_fault("EV5", float(beside[1]) > float(plain[1]) * 1.02, "one that comes beside the others", "%.2f against %.2f an hour" % [beside[1], plain[1]])
	_fault("EV5b", not _walk("dark_age", 11, 3600.0, "before").any(func(m: Dictionary) -> bool: return EV.is_own(String(m["kind"]))), "a road without the rule has none")
	var b3 := _counts("frontier_colonies", "before", 3.0)
	var a3 := _counts("frontier_colonies", "now", 3.0)
	_gate("EV5r", float(a3[1]) <= float(b3[1]) * 1.05 and _walk("frontier_colonies", 5, 3600.0, "now", 0.0).is_empty(), "nor at rate 3; at rate 0 the road is empty",
		"%.2f before, %.2f after" % [b3[1], a3[1]])


func _same_seed() -> void:
	var a := _walk("free_cities", 23, 3600.0, "now")
	var b := _walk("free_cities", 23, 3600.0, "now")
	_gate("EV6", str(a) == str(b), "the same seed walks the same road", "%d meetings" % a.size())
	_fault("EV6", str(a) != str(_walk("free_cities", 24, 3600.0, "now")), "another seed is another road")


# ------------------------------------------------------------------ saves

func _saves() -> void:
	var lg := WildEncounterLog.new()
	lg.begin_journey(0)
	var st := lg.slot(0)
	EV.seen(st, 900.4)
	EV.turn(st, {"due": false, "reason": "no_roll"}, 0.1, JK.world_rules("dark_age", {}), 11, [])
	var js: Variant = RealmRng.parse_json_safe(RealmRng.canonical_json(lg.to_dict(0)))["value"]
	var back := WildEncounterLog.new()
	var r := back.from_dict(0, js)
	_gate("EV7", bool(r["ok"]) and RealmRng.canonical_json(back.to_dict(0)) == RealmRng.canonical_json(lg.to_dict(0)) and int(back.slot(0)["evening"]["wait"]) == 1
		and int(back.slot(0)["evening"]["from_min"]) == 900 and bool(back.slot(0)["evening"]["due"]), "what is owed comes back from a save as it was", str(back.slot(0)["evening"]))
	_gate("EV7s", (lg.slot(1)["evening"] as Dictionary).is_empty(), "each player slot has its own")
	var old: Dictionary = (js as Dictionary).duplicate(true)
	old.erase("evening")
	var older := WildEncounterLog.new()
	older.from_dict(0, old)
	var o_st := older.slot(0)
	EV.seen(o_st, 901.0)
	var du := {"due": true, "reason": "due"}
	var got := EV.turn(o_st, du, 0.1, JK.world_rules("dark_age", {}), 11, [])
	_gate("EV8", String(got["kind"]) == "" and bool(got["due"]) and not older.to_dict(0).has("evening"), "a save from before is owed nothing: its road rolls as it did", str(got))
	_fault("EV8", bool(back.slot(0)["evening"]["due"]) and (func() -> bool:
		for _i in 20:
			if String(EV.turn(back.slot(0), {"due": false, "reason": "no_roll"}, 0.1, JK.world_rules("dark_age", {}), 11, [])["kind"]) != "":
				return true
		return false).call(), "the same save with the key is owed one")
	var late := {"evening": EV.begin()}
	EV.seen(late, 100.0)
	EV.seen(late, 100.0 + 3.0 * 1440.0)
	var still := bool(late["evening"]["due"])
	EV.seen(late, 101.0 + 3.0 * 1440.0)
	_gate("EV8w", still and not bool(late["evening"]["due"]), "kept for three days, and then no longer")


func _left_and_told() -> void:
	var st := {"evening": EV.begin()}
	EV.placed(st, "evening_map")
	var gone := not bool(st["evening"]["due"])
	EV.left(st, {"kind": "evening_map", "met": true})
	var over := not bool(st["evening"]["due"])
	EV.left(st, {"kind": "evening_map", "met": false})
	var owed := bool(st["evening"]["due"])
	var again := EV.turn(st, {"due": true, "reason": "due"}, 1.0, JK.world_rules("daggerfall_classic", {}), 3, ["evening_map"])
	_gate("EV9", gone and over and owed and String(again["kind"]) == "" and bool(again["due"]), "spoken with it is over; walked past unspoken-to it may stand there again, not within the hour")
	EV.set_echo(st, "They met him.")
	var bare := {"evening": {}}
	EV.set_echo(bare, "They met him.")
	var far := float((EV.doc()["pacing"] as Dictionary)["late_m"])
	var owes := {"evening": EV.begin(), "walked_m": far, "last_m": 0.0}
	var on_time: Dictionary = owes.duplicate(true)
	on_time["walked_m"] = far - 1.0
	var came: Dictionary = owes.duplicate(true)
	EV.placed(came, "evening_map")
	EV.left(came, {"kind": "evening_map", "met": false})
	_gate("EV11", EV.late(owes) and not EV.late(on_time) and not EV.late(came) and not EV.late({"evening": {}, "walked_m": far, "last_m": 0.0}),
		"owed for %.0f m of road it waits for no town ahead; not before, not once it has stood there, never in a journey that owes none" % far)
	_gate("EV10", EV.echo_of(st) == "They met him." and EV.echo_of(bare) == "", "what came of it waits to be told")
