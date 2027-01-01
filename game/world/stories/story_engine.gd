class_name StoryEngine
extends RefCounted
## Cloud MQ part 1: the story engine (docs/cloud/mq/STORIES.md). Long quest lines with acts, branches, clocks,
## failure that goes on, and a cast drawn from the living world (StoryCast). Lines are data
## (data/stories/lines/<id>.json, schema "realm-story-line/1"); this file is the pure, deterministic model that runs
## them. ValleyStories (the ValleyLife provider "stories") reads the Chronicle into a snapshot, puts the cast where the
## player meets them, shows the cards and applies the effects this model hands back.
##
## Pure: nothing here reads the scene or the Chronicle. The same snapshots and the same choices give the same state
## (randomness only through RealmRng keyed by world seed, line, slot, day; STREAM_QST_TWIST for checks).
##
## A line run (per player slot) moves through stages. A stage is a meeting: a cast member at an anchor of the valley
## (data/stories/stories.json "anchors"), a short scene and choices. A choice may cost coin (shown before it is
## taken), need something learned earlier (vars), set vars, carry effects, move to another stage or end the line in
## one of its endings. A stage may run a clock: if the player does nothing for so many days the story moves on
## without them (to a worse stage, never to a dead end: failure goes on). A stage may wait some days before its
## meeting is offered (a march, a week in camp).
##
## The living world answers (VISION 2.1: regulated, disruptable, bounded): every day each run checks its cast and its
## world against the snapshot. A cast person dead -> the line's adapt rule (go to a stage, end, or recast; default
## recast by the same rule, else the line's "orphan" ending); the valley's town fallen, a war begun or peace made with
## the cast enemy, the realm's ruler changed -> the line's adapt rule if it has one. Bounded: MAX_ACTIVE runs per slot,
## one lead offered at a time (LEAD_GAP_DAYS apart, REST_DAYS after an end), history and songs capped, the shared mood and price terms clamped.
##
## A line of the town itself (cloud PR, data/stories/lines/halls.json): "requires" ["guild_town"] offers it only where a
## council or a free city rules and the guilds are many; its lead may be posted on the notice board (lead.notice), and what
## nobody took up comes out by itself (lead.settles {days, end}); "sets" are casts of words of which this world has one
## (the two guilds and what they fight over); "town_talk" lets the townsfolk speak of it (town_facts, TownWorld).
##
## Lasting changes (endings) are shared world state: marks (key -> value, read by the other systems and the cast's
## words), the town's mood term (TownPressure "story"), the market's price term, the songs the inn sings, and the
## Chronicle effects the provider submits (deeds, deaths, trait nudges, plots).
##
## Saved as LAIR (mixed; docs/SAVES.md): section 255 the shared marks, endings and songs; each slot's section its runs.

const SUB_NAME := "stories"
const SCHEMA_VERSION := 1
const WORDS_PATH := "stories/stories.json"
const LINES_DIR := "stories/lines"
const LINE_SCHEMA := "realm-story-line/1"
const TICKS_PER_DAY := 1440

const MAX_ACTIVE := 3            # lines a slot may carry at once (never a crowd of leads)
const AFTER_DAYS := 7            # a week after an ending somebody who lives with it has a word for the player ("after")
const AFTER_LASTS_DAYS := 21     # and is there for three weeks; then the moment has passed
const MORNING_DAYS := 1          # the morning after an ending somebody comes because of it ("morning": the world's own stories)
const MORNING_LASTS_DAYS := 3   # and is there for three days
const TOWN_DAYS := 12            # so long after an ending the town has a word about it in its own talk (one a day, each once)
const NIGHT_ENDS := 5.0           # until then it is still the night of the day before, for whoever is to go along
const MEET_HOUR := 9.0           # who goes along with a line's people is there at this hour, where the meeting keeps none
const HOOK_DAYS := 12           # so long after somebody has begun to ask for him the town talks of the trouble ("hook")
const MONTH_DAYS := 28           # from four weeks after an ending on, for as long again, somebody says how it has turned out ("month"), once
const GOES_ON_GAP := 60          # of the matters he refused, one comes out without him in so many days ("lead": "goes_on")
const GROWN_DAYS := 20           # so long after a small matter he ended a great line may begin because of it ("lead": "grows")
const LATER_DAYS := 360          # a year after an ending its "later" words are heard as talk
const LEAD_GAP_DAYS := 2         # after a lead is taken up or turned down the next waits this long
const REST_DAYS := 7             # and after a great line has ended no other comes by itself for a week (PR's sixty days: all eight were over on day 32)
const MAX_HISTORY := 40          # choices kept per run
const MAX_NOTES := 6             # recent world notes per run (the card's "since we last spoke")
const MAX_ENDINGS := 64          # shared record of endings
const MAX_SONGS := 12
const MAX_CATCHUP_DAYS := 400
const SHORT_MAX := 52            # letters of a "short", the one line the journal's list shows of a rumour, notice or proclamation ...
const SHORT_NAME := 8            # ... where each {name} counts as this many
const TASK_MAX := 60             # letters of a stage's "task", the deed its goal line names (the plate holds title, task, place and hour)
const MOOD_CAP := 30             # the town's story mood term stays within +-MOOD_CAP
const PRICE_CAP_BP := 2500       # the market's story price term stays within +-25%
const TALK_DAYS := 20            # how long the townsfolk speak of a settled matter of the town ("town_talk")
const STAGES_MIN := 8
const STAGES_MAX := 12
const ALONG_DAYS_MAX := 1         # who goes along is never gone longer than that behind one card (the lead, 30 December)
const HALTS_MAX := 3              # evenings on the way ("halt": true) a line may have beside its stages
const ENDINGS_MIN := 3
const PACK_STAGES_MIN := 2       # a mod's story may be short (V177)
const SEASON_STAGES_MIN := 3     # a short line of the world's own matters ("season"): three to five steps, two endings or more
const SEASON_STAGES_MAX := 5
const SEASON_ENDINGS_MIN := 2
const FAMILIES: Array[String] = ["court", "neighbour", "town", "own"]
const SEASON_FROM := 20          # from this day of the journey one of them is always open, as long as the world gives a cause
const SEASON_AGAIN_DAYS := 60    # none comes a second time sooner
const OWN_FROM := 22             # his own first month comes back from this day,
const OWN_GAP_DAYS := 10         # and no oftener than this
const OWN_MET := 2               # only somebody he has had to do with on two days or more
const OWN_KEPT := 24
const LONG_AGO := -100000        # the day a journey began whose save does not say: nothing in it waits for a day
const GROWS_OF: Array[String] = ["plea", "village", "errand"]      # the small matters a great line may come of (ValleyStories.done_by)
const BUILTIN_ENDS: Array[String] = ["refused", "left"]
const RUN_STATES: Array[String] = ["lead", "active", "done", "left", "refused"]
## Effects this model applies itself; every other kind is handed to the provider (purse, deed, kill, nudge,
## bounty, rumour, notice, proclaim, pin, plot, fight).
const PURE_EFFECTS: Array[String] = ["mark", "mood", "price", "song", "renown", "var"]
const WORLD_EFFECTS: Array[String] = ["purse", "deed", "kill", "nudge", "bounty", "rumour", "notice", "proclaim", "pin", "plot", "fight", "item", "seat", "standing", "expose", "village"]  # theme-lint: ok (story data keys, Chronicle role tokens and the UI skin id, not words shown)
const WHEN_KINDS: Array[String] = ["dead", "town_fallen", "war", "peace", "ruler_changed"]
const BUILTIN_ARGS: Array[String] = ["home", "realm", "you", "days", "cost", "village", "cause", "far"]
## The village a line's people go out to (ValleyStories.out_village, at every sync), "" without a country.
static var village := ""
## The first hour of a new journey (AUDIT1_ORDERS item 7): game minutes from the slot's first day in the stories
## during which no lead is offered (only a line whose lead says "first_hour": the first lead of "Your own past")
## until the player has asked (ask(): "Anyone need a hand?" at the Flagon). 2880 game minutes = one real hour at
## the default 30-minute day (AtmosphereRig.DEFAULT_DAY_LENGTH_MIN). A slot loaded from a save made before this
## rule has no quiet hour.
const FIRST_HOUR_MIN := 2880

var day := -1
var seed_v := 0
var marks: Dictionary = {}        # shared lasting world marks, "line.key" -> value
var endings: Array = []           # shared [{line, ending, day, slot, names}]
var songs: Array = []             # shared [{line, ending, day}] newest first
var mood := 0                     # shared town mood term (sum of endings' "mood")
var price_bp := 0                 # shared market price term in basis points
var good_bp: Dictionary = {}      # the same for one good: {good: basis points}
var names: Dictionary = {}        # {home, realm}: the snapshot's names (for words)
var slots: Dictionary = {}        # slot -> {runs: {line: run}, lead: line id or "", next_lead_day, renown, outbox: [], you,
                                  #          quiet_until (game minute; -1 not begun), asked}
var seasons_on := true             # tests: false = nothing but the great lines, as before the second month
var now_min := -1                 # the game clock (Chronicle tick: minutes) as of the last snapshot; -1 unknown
var market_every := 7             # the town keeps market every so many days,
var market_at := 6                # on the days that leave this remainder (snapshot "market": ValleyClock.is_market_day)
var session: Object = null        # set by register(); never read by the pure model

static var _words: Dictionary = {}
static var _lines: Dictionary = {}       # op_lint: static ok, the main thread's alone (a worker's own `ready` only shares StoryEngine.ready's name)
static var _line_order: Array[String] = []       # op_lint: static ok, as _lines
static var refused: Dictionary = {}       # op_lint: static ok, as _lines. A pack's broken line -> what is wrong with it


# ------------------------------------------------------------------ registry (GameSession subsystem)

static func register(p_session: Object) -> StoryEngine:
	var gs: Object = p_session.get(&"game_session") as Object if p_session != null else null
	if gs == null:
		return null
	var cur: Object = gs.call(&"get_subsystem", SUB_NAME)
	if cur is StoryEngine:
		(cur as StoryEngine).session = p_session
		return cur as StoryEngine
	var e := StoryEngine.new()
	e.session = p_session
	e.holds = func(s: int) -> bool: return OrientationLine.holds(e.session, s)
	gs.call(&"register_subsystem", SUB_NAME, e)
	return e


static func of(p_session: Object) -> StoryEngine:
	var gs: Object = p_session.get(&"game_session") as Object if p_session != null else null
	if gs == null:
		return null
	var cur: Object = gs.call(&"get_subsystem", SUB_NAME)
	return cur as StoryEngine if cur is StoryEngine else register(p_session)


# ------------------------------------------------------------------ data

static func words() -> Dictionary:
	_cache_lock.lock()
	_theme_fresh_locked()
	if _words.is_empty():
		var raw: Variant = DataRoot.load_json(WORDS_PATH)
		_words = themed(raw, WORDS_PATH) if raw is Dictionary else {}
	var out := _words
	_cache_lock.unlock()
	return out


static func word(path: String, args: Dictionary = {}) -> String:
	var cur: Variant = words()
	for part in path.split("."):
		if not (cur is Dictionary):
			return path
		cur = (cur as Dictionary).get(part, null)
	return String(cur).format(args) if cur is String else path


## Not "reload": from outside that name is the script's own (Script.reload), which does nothing while an engine is alive.
static func forget() -> void:
	_cache_lock.lock()
	_drop_locked()
	_cache_lock.unlock()


static func _drop_locked() -> void:
	_words = {}
	_lines = {}
	_line_order = []


## Every line in data/stories/lines, by id: the game's own and those of the packs that are on. A file that does not parse
## or has the wrong schema is skipped here and reported by validate_all(); a pack's line with anything wrong in it is
## left out whole, and the log says what (`refused`).
static func lines() -> Dictionary:
	_cache_lock.lock()
	_theme_fresh_locked()
	if _lines.is_empty():
		var files: Array[String] = []
		for f: String in DataPacks.files_at(DataRoot.path(LINES_DIR)):
			if f.ends_with(".json"):
				files.append(f)
		files.sort()
		refused.clear()
		for f: String in files:
			var raw: Variant = DataRoot.load_json(LINES_DIR.path_join(f))
			if raw is Dictionary and String((raw as Dictionary).get("schema", "")) == LINE_SCHEMA:
				var id := String((raw as Dictionary).get("id", ""))
				var wrong := validate_line(raw, true) if is_packs(f) else ([] as Array[String])
				if not wrong.is_empty():
					refused[id] = wrong
					push_warning("StoryEngine: the story in %s of \"%s\" is left out: %s" % [LINES_DIR.path_join(f), String(DataPacks.layer_with(LINES_DIR.path_join(f)).get("title", "")), "; ".join(PackedStringArray(wrong.slice(0, 4)))])
					continue
				if id != "" and not _lines.has(id):
					_lines[id] = themed(raw, LINES_DIR.path_join(f))
					_line_order.append(id)
	var out := _lines
	_cache_lock.unlock()
	return out


## Whether the line file `f` is a pack's own (not the game's, changed or not).
static func is_packs(f: String) -> bool:
	return DataPacks.has_overlay(LINES_DIR.path_join(f)) and not FileAccess.file_exists(DataRoot.path(LINES_DIR.path_join(f)))


## Whether the line is there now: a story a mod brought sleeps while the mod is off, and goes on when it is on again.
static func is_here(line_id: String) -> bool:
	return lines().has(line_id)


# ------------------------------------------------------------------ theme words (docs/cloud/mq/STORIES.md "Theme words")

## Fields of a line whose strings are words (shown text); everything else in a line is structure and never re-worded.
const WORD_FIELDS: Array[String] = ["objective", "title", "summary", "label", "prompt", "body", "task", "journal", "text", "short", "hint", "result", "later", "later_short", "note", "town", "abroad", "look", "prop", "won", "lost", "call", "why", "begin", "steps", "say", "month", "reason", "matter"]

## Keys under which every string is a word: the args of a line, and why he goes on, by where he comes from ("because").
const FREE_KEYS: Array[String] = ["args", "because"]

const NO_CROWN: Array[String] = ["free_city", "council", "theocracy", "colony"]      # theme-lint: ok (the Chronicle's kinds of rule, not words shown)
static var planted_any_rule := false       # tests: as it was, the Crown was played in a free city
static var planted_old_call := false       # tests: as it was, the levy went on calling after the peace
static var planted_stands_still := false   # tests: as it was, whatever he refused never happened
static var planted_mute_fight := false      # tests: as it was, a fight ended in the same words everywhere
static var planted_by_list := false         # tests: as it was, the next great line came by its number, whatever he had done
static var planted_untold_end := false      # tests: as it was, a story the world ended was over without a word
static var _words_theme := ""
static var _cache_lock := Mutex.new()      # words(), lines(), forget(): a worker may ask for a word while the main thread does


## The cached words and lines follow the active theme: a theme change drops them so they are read again.
static func _theme_fresh_locked() -> void:
	if _words_theme != ThemeData.active_id():
		_drop_locked()
		_words_theme = ThemeData.active_id()


## `base` (stories.json or a line, at `sub` under data/) with the active theme's words over it: the theme's copy at
## data/themes/<active>/<sub> holds only words, keyed like the base (choices, effects and adapt rules by id, index
## and "when"); a word it leaves out stays the base's. The default theme, or a theme with no such file: `base`.
static func themed(base: Dictionary, sub: String) -> Dictionary:
	if ThemeData.active_id() == ThemeData.DEFAULT_ID:
		return base
	var top: Variant = DataRoot.load_json(ThemeData.rel(sub))
	return over_words(base, top, "", sub == WORDS_PATH) if top is Dictionary else base


## `top`'s words over `base` (new containers where something changed). In a line only strings under WORD_FIELDS keys
## and "args" change; in the shared words (`free`) any string or name list does. Structure is never taken from `top`.
static func over_words(base: Variant, top: Variant, key: String, free: bool) -> Variant:
	if base is Dictionary and top is Dictionary:
		var d: Dictionary = (base as Dictionary).duplicate()
		for k: Variant in top:
			if d.has(k):
				d[k] = over_words(d[k], top[k], String(k), free or String(k) in FREE_KEYS)
		return d
	if base is Array and top is Dictionary:
		var a: Array = (base as Array).duplicate()
		for i in a.size():
			var ek := str(i)
			if a[i] is Dictionary:
				ek = String((a[i] as Dictionary).get("id", (a[i] as Dictionary).get("when", ek)))
			if (top as Dictionary).has(ek):
				a[i] = over_words(a[i], top[ek], key, free)
		return a
	if free and base is Array and top is Array and not (top as Array).is_empty() and (top as Array).all(func(x: Variant) -> bool: return x is String):
		return (top as Array).duplicate()
	if base is String and top is String and (free or key in WORD_FIELDS):
		return top
	return base


## The causes a line names (StoryCauses): a season has a family and one or more, a waiting line its days and its causes.
static func _check_causes(def: Dictionary, id: String, errs: Array[String]) -> void:
	var lists := {}
	if def.has("season"):
		var se: Dictionary = def["season"] if def["season"] is Dictionary else {}
		if not (String(se.get("family", "")) in FAMILIES):
			errs.append("%s: season of an unknown family %s" % [id, String(se.get("family", ""))])
		lists["season"] = se.get("causes", [])
	var lead: Dictionary = def.get("lead", {})
	if lead.has("waits"):
		var wa: Dictionary = lead["waits"] if lead["waits"] is Dictionary else {}
		if int(wa.get("day", 0)) < 1 or int(wa.get("last", 0)) <= int(wa.get("day", 0)):
			errs.append("%s: waits for no day, or its last is before its first" % id)
		lists["waits"] = wa.get("causes", [])
		for k: String in ["early", "late"]:
			if wa.has(k):
				lists["waits " + k] = wa[k]
	for k: String in lists:
		if not (lists[k] is Array) or (lists[k] as Array).is_empty() or (lists[k] as Array).any(func(c: Variant) -> bool: return not StoryCauses.known(str(c))):
			errs.append("%s: %s names no cause, or one that StoryCauses does not know: %s" % [id, k, str(lists[k])])


## Tests only: adds (or replaces) a line definition in memory, as if it were a data file.
static func inject(def: Dictionary) -> void:
	lines()
	var id := String(def.get("id", ""))
	if id == "":
		return
	if not _lines.has(id):
		_line_order.append(id)
	_lines[id] = def


static func line_ids() -> Array[String]:
	lines()
	return _line_order.duplicate()


static func line(id: String) -> Dictionary:
	return lines().get(id, {})


static func anchors() -> Dictionary:
	return words().get("anchors", {})


# ------------------------------------------------------------------ validation (pure; the data check and the tests)

static func _targets(def: Dictionary, stage: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for c_v: Variant in stage.get("choices", []):
		var c: Dictionary = c_v
		for k: String in ["next", "win", "lose"]:
			if c.has(k):
				out.append(String(c[k]))
		var chk: Dictionary = c.get("check", {})
		for k: String in ["win", "lose"]:
			if chk.has(k):
				out.append(String(chk[k]))
		var fight: Dictionary = c.get("fight", {})
		for k: String in ["win", "lose"]:
			if fight.has(k):
				out.append(String(fight[k]))
	var clock: Dictionary = stage.get("clock", {})
	if clock.has("next"):
		out.append(String(clock["next"]))
	return out


static func _adapt_targets(def: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for a_v: Variant in def.get("adapt", []):
		var a: Dictionary = a_v
		if a.has("goto"):
			out.append(String(a["goto"]))
		if a.has("end"):
			out.append("end:" + String(a["end"]))
	if def.has("orphan"):
		out.append("end:" + String(def["orphan"]))
	return out


## Letters of a "short" as the list shows it, before the names are known: each {name} counts SHORT_NAME.
static func short_length(text: String) -> int:
	var n := text.length()
	for ph: String in _placeholders(text):
		n += text.count("{%s}" % ph) * (SHORT_NAME - ph.length() - 2)
	return n


static func _placeholders(text: String) -> Array[String]:
	var out: Array[String] = []
	var i := text.find("{")
	while i >= 0:
		var j := text.find("}", i)
		if j < 0:
			break
		out.append(text.substr(i + 1, j - i - 1))
		i = text.find("{", j)
	return out


## Every problem with one line definition, as readable strings ([] = sound). Checks the schema, 8-12 stages, three
## or more endings besides refusal, every target known, every stage reachable from the start, every ending reachable,
## no stage that cannot reach an ending, every speaker a role, every anchor known, every placeholder a role or a
## built-in word, adapt rules and clocks well formed, a way to refuse at the lead and to leave later.
## `short`: a pack's story, which may have few stages and one ending; everything else is asked of it too.
static func validate_line(def: Dictionary, short := false) -> Array[String]:
	var errs: Array[String] = []
	var id := String(def.get("id", ""))
	if String(def.get("schema", "")) != LINE_SCHEMA:
		errs.append("%s: schema is not %s" % [id, LINE_SCHEMA])
	if id == "":
		errs.append("?: no id")
	for k: String in ["title", "summary", "start", "orphan"]:
		if String(def.get(k, "")) == "":
			errs.append("%s: no %s" % [id, k])
	var stages: Dictionary = def.get("stages", {})
	var ends: Dictionary = def.get("endings", {})
	var roles: Dictionary = def.get("roles", {})
	var anc := anchors()
	var season := def.has("season")
	var fewest := PACK_STAGES_MIN if short else (SEASON_STAGES_MIN if season else STAGES_MIN)
	var most := SEASON_STAGES_MAX if season else STAGES_MAX
	_check_causes(def, id, errs)
	var halts := stages.values().filter(func(x: Variant) -> bool: return x is Dictionary and bool((x as Dictionary).get("halt", false))).size()
	if stages.size() - halts < fewest or stages.size() - halts > most or halts > HALTS_MAX:
		errs.append("%s: %d stages and %d halts (want %d-%d, and %d halts at most)" % [id, stages.size() - halts, halts, fewest, most, HALTS_MAX])
	var real_ends := 0
	for e: String in ends.keys():
		if not (e in BUILTIN_ENDS):
			real_ends += 1
	var ends_min := 1 if short else (SEASON_ENDINGS_MIN if season else ENDINGS_MIN)
	if real_ends < ends_min:
		errs.append("%s: %d endings (want %d or more)" % [id, real_ends, ends_min])
	if not stages.has(String(def.get("start", ""))):
		errs.append("%s: start stage %s missing" % [id, String(def.get("start", ""))])
	if not ends.has(String(def.get("orphan", ""))):
		errs.append("%s: orphan ending %s missing" % [id, String(def.get("orphan", ""))])
	var known_args: Array[String] = BUILTIN_ARGS.duplicate()
	for r: String in roles.keys():
		known_args.append(r)
		var spec: Dictionary = roles[r]
		var rule := String(spec.get("rule", ""))
		if not StoryCast.PERSON_RULES.has(rule) and not StoryCast.PLACE_RULES.has(rule) and not rule.begins_with("figure:") and rule != "past" and rule != StoryCast.RULER_BEFORE and not rule.trim_prefix("cause:") in (["who", "other", "realm", "other_realm", "place"] if rule.begins_with("cause:") else []):
			errs.append("%s: role %s has unknown rule %s" % [id, r, rule])
	for k: String in (def.get("args", {}) as Dictionary).keys():
		known_args.append(k)
	var sets: Array = def.get("sets", [])
	if not sets.is_empty():
		known_args.append("good")
	for i in sets.size():
		var sa: Dictionary = (sets[i] as Dictionary).get("args", {})
		if String((sets[i] as Dictionary).get("id", "")) == "" or sa.is_empty():
			errs.append("%s: set %d has no id or no args" % [id, i])
		for k: String in sa:
			if i == 0:
				known_args.append(k)
		if i > 0 and sa.keys().any(func(k: Variant) -> bool: return not ((sets[0] as Dictionary).get("args", {}) as Dictionary).has(k)) \
				or sa.size() != ((sets[0] as Dictionary).get("args", {}) as Dictionary).size():
			errs.append("%s: set %d names other words than the first" % [id, i])
	var check_text := func(where: String, t: String) -> void:
		for ph: String in _placeholders(t):
			if not (ph in known_args):
				errs.append("%s: %s uses {%s}, not a role or known word" % [id, where, ph])
			if (ph in ["realm", "enemy"] or String((StoryCast.PLACE_RULES.get(String((roles.get(ph, {}) as Dictionary).get("rule", "")), {}) as Dictionary).get("kind", "")) == "realm") and RegEx.create_from_string("(?i)\\b(the|an?|this|that) \\{%s\\}" % ph).search(t) != null:
				errs.append("%s: %s says an article before {%s}, which brings its own (\"the the\")" % [id, where, ph])
	var check_target := func(where: String, t: String) -> void:
		if t.begins_with("end:"):
			var en := t.substr(4)
			if not ends.has(en) and not (en in BUILTIN_ENDS):
				errs.append("%s: %s ends in unknown %s" % [id, where, en])
		elif not stages.has(t):
			errs.append("%s: %s goes to unknown stage %s" % [id, where, t])
	for r: String in roles:
		for row: Dictionary in (roles[r] as Dictionary).get("about", []):
			var where := "role %s about %s" % [r, str(row.get("id", "?"))]
			check_text.call(where, String(row.get("say", "")))
			if String(row.get("id", "")) == "" or String(row.get("say", "")) == "" or not anc.has(String(row.get("at", ""))) or int(row.get("every", 0)) < 1 \
					or float(row.get("from", 24)) >= float(row.get("to", 0)) or row.has("end") and not ends.has(String(row["end"])) \
					or ["after", "until"].any(func(k: String) -> bool: return row.has(k) and not stages.has(String(row[k]))):
				errs.append("%s: %s lacks a place, an hour, a word, or names no step or end" % [id, where])
	var check_effects := func(where: String, effs: Variant) -> void:
		if not (effs is Array):
			errs.append("%s: %s effects is not a list" % [id, where])
			return
		for ef_v: Variant in effs:
			var ef: Dictionary = ef_v if ef_v is Dictionary else {}
			var kind := String(ef.get("do", ""))
			if not (kind in PURE_EFFECTS) and not (kind in WORLD_EFFECTS):
				errs.append("%s: %s has unknown effect %s" % [id, where, kind])
			for k: String in ["on", "role"]:
				if ef.has(k) and not roles.has(String(ef[k])):
					errs.append("%s: %s effect %s names unknown role %s" % [id, where, kind, String(ef[k])])
			for k: String in ["text", "short", "good"]:
				if ef.has(k):
					check_text.call(where, String(ef[k]))
			if short_length(String(ef.get("short", ""))) > SHORT_MAX:
				errs.append("%s: %s effect %s has a short over %d letters" % [id, where, kind, SHORT_MAX])
	var refusable := false
	for sid: String in stages.keys():
		var st: Dictionary = stages[sid]
		var where := "stage %s" % sid
		if st.has("hours"):
			var hk: Variant = st["hours"]
			var sp: Dictionary = span(String(hk)) if hk is String else {}
			var fr := float(sp.get("from", -1))
			var to := float(sp.get("to", -1))
			if sp.is_empty() or String(sp.get("when", "")) == "" or fr < 0.0 or fr >= 24.0 or to < 0.0 or to > 24.0:
				errs.append("%s: %s hours %s is not a span of stories.json hours" % [id, where, str(hk)])
		if not anc.has(String(st.get("at", ""))):
			errs.append("%s: %s at unknown anchor %s" % [id, where, String(st.get("at", ""))])
		if not roles.has(String(st.get("who", ""))):
			errs.append("%s: %s speaker %s is not a role" % [id, where, String(st.get("who", ""))])
		for k: String in ["title", "body", "journal"]:
			if String(st.get(k, "")) == "":
				errs.append("%s: %s has no %s" % [id, where, k])
			check_text.call(where, String(st.get(k, "")))
		for way: String in (st.get("because", {}) as Dictionary):
			check_text.call(where, String(st["because"][way]))
			if way != "adapt" and not leads_to(stages, way, sid):
				errs.append("%s: %s has a reason for a way that does not lead there: %s" % [id, where, way])
		var task := String(st.get("task", ""))
		var speaks := not StoryCast.PLACE_RULES.has(String((roles.get(String(st.get("who", "")), {}) as Dictionary).get("rule", "")))
		if (task == "" and not short) or task.length() > TASK_MAX:
			errs.append("%s: %s has no task, or one over %d characters (what he is to do there, for the goal line)" % [id, where, TASK_MAX])
		elif task != "" and speaks and not task.contains("{%s}" % String(st.get("who", ""))):
			errs.append("%s: %s task does not name whom he meets" % [id, where])
		check_text.call(where, task)
		var choices: Array = st.get("choices", [])
		if choices.is_empty():
			errs.append("%s: %s has no choices" % [id, where])
		var seen := {}
		var can_leave := false
		for c_v: Variant in choices:
			var c: Dictionary = c_v
			var cid := String(c.get("id", ""))
			if cid == "" or seen.has(cid):
				errs.append("%s: %s has an empty or repeated choice id %s" % [id, where, cid])
			seen[cid] = true
			if String(c.get("text", "")) == "":
				errs.append("%s: %s choice %s has no text" % [id, where, cid])
			check_text.call(where, String(c.get("text", "")))
			check_text.call(where, String(c.get("hint", "")))
			check_text.call(where, String(c.get("result", "")))
			var n_targets := 0
			for k: String in ["next"]:
				if c.has(k):
					n_targets += 1
					check_target.call("%s choice %s" % [where, cid], String(c[k]))
			for part: String in ["check", "fight"]:
				if c.has(part):
					n_targets += 1
					var p: Dictionary = c[part]
					for k: String in ["win", "lose"]:
						if not p.has(k):
							errs.append("%s: %s choice %s %s has no %s" % [id, where, cid, part, k])
						else:
							check_target.call("%s choice %s" % [where, cid], String(p[k]))
					if part in ["check", "fight"]:
						for k: String in ["won", "lost"]:
							check_text.call("%s choice %s %s" % [where, cid, k], String(p.get(k, "")))
						if part == "check" and String(c.get("result", "")) == "" and (String(p.get("won", "")) == "" or String(p.get("lost", "")) == ""):
							errs.append("%s: %s choice %s: the dice say nothing (a result, or won and lost)" % [id, where, cid])
					if part == "fight" and not roles.has(String(p.get("role", ""))):
						errs.append("%s: %s choice %s fights unknown role" % [id, where, cid])
			if c.has("hands"):
				var h: Dictionary = c["hands"] if c["hands"] is Dictionary else {}
				var steps: Array = h.get("steps", []) if h.get("steps") is Array else []
				if not anc.has(String(h.get("at", ""))) or int(h.get("n", 0)) < 1 or steps.size() != int(h.get("n", 0)) or String(h.get("model", "")) == "":
					errs.append("%s: %s choice %s: work by hand wants a known at, a model, and a word for each of its n pieces" % [id, where, cid])
				if not c.has("next") or int(c.get("cost", 0)) > 0 or bool(c.get("stay", false)):
					errs.append("%s: %s choice %s: work by hand goes to a next, costs nothing and is no dice" % [id, where, cid])
				for hk0: String in ["prompt", "why", "begin"]:
					if String(h.get(hk0, "")) == "":
						errs.append("%s: %s choice %s: work by hand has no %s" % [id, where, cid, hk0])
					check_text.call(where, String(h.get(hk0, "")))
				for x: Variant in steps:
					check_text.call(where, str(x))
			if n_targets != 1 and not bool(c.get("stay", false)):
				errs.append("%s: %s choice %s needs exactly one of next/check/fight (or stay)" % [id, where, cid])
			if String(c.get("next", "")) in ["end:refused", "end:left"]:
				can_leave = true
			check_effects.call("%s choice %s" % [where, cid], c.get("effects", []))
		for g: Variant in st.get("sight", []):
			if not (g is Dictionary) or String((g as Dictionary).get("prop", "")) == "" or not ((g as Dictionary).get("off") is Array) or ((g as Dictionary)["off"] as Array).size() != 2:
				errs.append("%s: %s shows a thing without a prop or a place" % [id, where])
		if sid == String(def.get("start", "")):
			refusable = can_leave
		if st.has("along"):
			var al: Dictionary = st["along"] if st["along"] is Dictionary else {}
			for k: String in ["text", "note"]:
				if String(al.get(k, "")) == "":
					errs.append("%s: %s along has no %s" % [id, where, k])
				check_text.call("%s along" % where, String(al.get(k, "")))
			if (int(st.get("wait_days", 0)) <= 0 and String(st.get("hours", "")) == "") or bool(span(String(st.get("hours", ""))).get("market_day", false)):
				errs.append("%s: %s has an along and nothing to wait for" % [id, where])
			if int(st.get("wait_days", 0)) > ALONG_DAYS_MAX:
				errs.append("%s: %s has an along of %d days behind one card (want %d: put a halt between)" % [id, where, int(st["wait_days"]), ALONG_DAYS_MAX])
		if bool(st.get("halt", false)) and (not st.has("along") or (st.get("clock", {}) as Dictionary).is_empty()):
			errs.append("%s: %s is a halt and wants an along and a clock (they go on without him)" % [id, where])
		var clock: Dictionary = st.get("clock", {})
		if not clock.is_empty():
			if int(clock.get("days", 0)) <= 0:
				errs.append("%s: %s clock has no days" % [id, where])
			check_target.call("%s clock" % where, String(clock.get("next", "")))
			check_text.call(where, String(clock.get("text", "")))
			check_effects.call("%s clock" % where, clock.get("effects", []))
	if not refusable:
		errs.append("%s: the first stage offers no way to refuse (end:refused)" % id)
	var lead_spec: Variant = def.get("lead", {})
	for g: Variant in (lead_spec as Dictionary).get("grows", []) if lead_spec is Dictionary else []:
		if not (g is Dictionary) or not (String((g as Dictionary).get("of", "")).get_slice(":", 0) in GROWS_OF) or String((g as Dictionary).get("say", "")) == "":
			errs.append("%s: the lead grows out of nothing known, or nobody says so" % id)
			continue
		check_text.call("lead grows", String(g["say"]).replace("{there}", "").replace("{whom}", ""))
	if lead_spec is Dictionary and (lead_spec as Dictionary).has("first_hour"):
		if not ((lead_spec as Dictionary)["first_hour"] is bool):
			errs.append("%s: lead first_hour is not true/false" % id)
		elif bool((lead_spec as Dictionary)["first_hour"]) and (stages.get(String(def.get("start", "")), {}) as Dictionary).has("hours"):
			errs.append("%s: a first-hour lead's start stage keeps hours" % id)
		var nt: Dictionary = (lead_spec as Dictionary).get("notice", {})
		for k: String in ["title", "text", "objective"]:
			if not nt.is_empty() and String(nt.get(k, "")) == "":
				errs.append("%s: the lead's notice has no %s" % [id, k])
			check_text.call("lead notice", String(nt.get(k, "")))
		var stl: Dictionary = (lead_spec as Dictionary).get("settles", {})
		if not stl.is_empty():
			if int(stl.get("days", 0)) <= 0:
				errs.append("%s: the lead settles in no days" % id)
			check_target.call("lead settles", "end:" + String(stl.get("end", "")))
	var gon: Dictionary = (lead_spec as Dictionary).get("goes_on", {}) if lead_spec is Dictionary else {}
	if not gon.is_empty() and (int(gon.get("days", 0)) <= 0 or not ends.has(String(gon.get("end", "")))):
		errs.append("%s: refused, it goes on in no days or to no end" % id)
	for en: String in ends.keys():
		var e: Dictionary = ends[en]
		for k: String in ["title", "text"]:
			if String(e.get(k, "")) == "":
				errs.append("%s: ending %s has no %s" % [id, en, k])
			check_text.call("ending %s" % en, String(e.get(k, "")))
		for k: String in ["later", "later_short"]:
			check_text.call("ending %s" % en, String(e.get(k, "")))
		if short_length(String(e.get("later_short", ""))) > SHORT_MAX:
			errs.append("%s: ending %s has a later_short over %d letters" % [id, en, SHORT_MAX])
		for wk: String in WORDS:                       # who has a word for him about it: the morning after (the world's own stories), a week on
			if wk == "morning" and not e.has(wk) and not own_world(def):
				continue
			var af: Dictionary = e.get(wk, {})
			if not anc.has(String(af.get("at", ""))) or not roles.has(String(af.get("who", ""))):
				errs.append("%s: ending %s has no %s with a known at and who (a word about it)" % [id, en, wk])
			for k: String in ["title", "body"]:
				if String(af.get(k, "")) == "":
					errs.append("%s: ending %s %s has no %s" % [id, en, wk, k])
				check_text.call("ending %s %s" % [en, wk], String(af.get(k, "")))
		var says: Array = e.get("town", []) if e.get("town") is Array else []
		if own_world(def) and says.size() < 2:
			errs.append("%s: ending %s has town words for one alone (two people speak of it on the day after)" % [id, en])
		if says.is_empty() or says.any(func(x: Variant) -> bool: return not (x is String) or String(x) == "" or String(x).length() > 140):
			errs.append("%s: ending %s has no town words, or one over 140 characters (what people say of it)" % [id, en])
		for x: Variant in says:
			check_text.call("ending %s town" % en, String(x))
		for x: Variant in e.get("abroad", []):
			if not (x is String) or String(x) == "" or String(x).length() > 180:
				errs.append("%s: ending %s has an empty word for the other places, or one over 180 characters" % [id, en])
			check_text.call("ending %s abroad" % en, String(x))
		if String(e.get("month", "")).length() > 140:
			errs.append("%s: ending %s: the word a month later is over 140 characters" % [id, en])
		check_text.call("ending %s month" % en, String(e.get("month", "")))
		var dc: Dictionary = e.get("decree", {})
		if not dc.is_empty() and (RealmLaws.template(String(dc.get("law", ""))).is_empty() or not roles.has(String(dc.get("in_name_of", ""))) or String(dc.get("reason", "")) == ""):
			errs.append("%s: ending %s gives a law nobody knows, in nobody's name, or without a reason" % [id, en])
		check_text.call("ending %s decree" % en, String(dc.get("reason", "")))
		var mk: Dictionary = e.get("mark", {})
		if not anc.has(String(mk.get("at", ""))) or not (mk.get("off") is Array) or (mk["off"] as Array).size() != 2 or String(mk.get("prop", "")) == "":
			errs.append("%s: ending %s leaves no mark with a known at, an off and a prop (something to see)" % [id, en])
		for k: String in ["prompt", "title", "look"]:
			if String(mk.get(k, "")) == "":
				errs.append("%s: ending %s mark has no %s" % [id, en, k])
			check_text.call("ending %s mark" % en, String(mk.get(k, "")))
		check_effects.call("ending %s" % en, e.get("effects", []))
	var hk: Dictionary = def.get("hook", {}) if def.get("hook") is Dictionary else {}
	if not bool((def.get("lead", {}) as Dictionary).get("first_hour", false)):      # that one stands at the Flagon's door on the first evening
		if String(hk.get("call", "")) == "" or (String(hk.get("call", "")).length() > 30 and not bool(hk.get("told", false))):
			errs.append("%s: hook has no call, or one over 30 characters (called out when he comes by; the strip holds 48 with the name)" % id)
		if not (hk.get("town") is Array) or (hk["town"] as Array).size() < 2:
			errs.append("%s: hook has not two town words (what people say of the trouble before he has met it)" % id)
	check_text.call("hook call", String(hk.get("call", "")))
	for x: Variant in hk.get("town", []):
		if String(x).length() > 160:
			errs.append("%s: a hook's town words are over 160 characters" % id)
		check_text.call("hook town", String(x))
	for a_v: Variant in def.get("adapt", []):
		var a: Dictionary = a_v
		var w := String(a.get("when", ""))
		var head := w.split(":")[0]
		if not (head in WHEN_KINDS):
			errs.append("%s: adapt when %s unknown" % [id, w])
		if head == "dead" and not roles.has(w.substr(5)):
			errs.append("%s: adapt %s names unknown role" % [id, w])
		var n_do := int(a.has("goto")) + int(a.has("end")) + int(a.has("recast")) + int(a.has("note"))
		if n_do == 0:
			errs.append("%s: adapt %s does nothing" % [id, w])
		for ns: Variant in a.get("not_at", []):
			if not stages.has(String(ns)):
				errs.append("%s: adapt %s not_at names no stage %s" % [id, w, str(ns)])
		if a.has("goto"):
			check_target.call("adapt %s" % w, String(a["goto"]))
		if a.has("end"):
			check_target.call("adapt %s" % w, "end:" + String(a["end"]))
		check_text.call("adapt %s" % w, String(a.get("note", "")))
		check_effects.call("adapt %s" % w, a.get("effects", []))
	# reachability: every stage from the start; every ending from some stage; every stage can reach an ending
	if stages.has(String(def.get("start", ""))):
		var reach := {String(def["start"]): true}
		var queue: Array[String] = [String(def["start"])]
		var ends_hit := {}
		while not queue.is_empty():
			var s: String = queue.pop_front()
			for t: String in _targets(def, stages[s]):
				if t.begins_with("end:"):
					ends_hit[t.substr(4)] = true
				elif stages.has(t) and not reach.has(t):
					reach[t] = true
					queue.append(t)
		var by_itself := String(((def.get("lead", {}) as Dictionary).get("settles", {}) as Dictionary).get("end", "")) if def.get("lead", {}) is Dictionary else ""
		if by_itself != "":
			ends_hit[by_itself] = true
		for t: String in _adapt_targets(def):
			if t.begins_with("end:"):
				ends_hit[t.substr(4)] = true
		for sid: String in stages.keys():
			if not reach.has(sid):
				errs.append("%s: stage %s cannot be reached from the start" % [id, sid])
		for en: String in ends.keys():
			if not ends_hit.has(en):
				errs.append("%s: ending %s is never reached" % [id, en])
		# backwards: which stages reach an ending
		var good := {}
		var changed := true
		while changed:
			changed = false
			for sid: String in stages.keys():
				if good.has(sid):
					continue
				for t: String in _targets(def, stages[sid]):
					if t.begins_with("end:") or good.has(t):
						good[sid] = true
						changed = true
						break
		for sid: String in stages.keys():
			if not good.has(sid):
				errs.append("%s: stage %s can never reach an ending" % [id, sid])
	return errs


## Every line and every problem: {ok, lines: n, errors: [..]}. Also catches files that do not parse.
static func validate_all() -> Dictionary:
	forget()
	var errs: Array[String] = []
	var dir := DataRoot.path(LINES_DIR)
	var da := DirAccess.open(dir)
	var n := 0
	if da == null:
		errs.append("no %s" % dir)
	else:
		for f: String in da.get_files():
			if not f.ends_with(".json"):
				continue
			var raw: Variant = DataRoot.load_json(LINES_DIR.path_join(f))
			if not (raw is Dictionary):
				errs.append("%s: does not parse" % f)
				continue
			n += 1
			errs.append_array(validate_line(raw))
	return {"ok": errs.is_empty(), "lines": n, "errors": errs}


# ------------------------------------------------------------------ slots and runs

func _slot(s: int) -> Dictionary:
	if not slots.has(s):
		slots[s] = {"runs": {}, "lead": "", "next_lead_day": -1, "renown": 0, "outbox": [], "you": "", "quiet_until": -1, "asked": false, "born": -1, "people_then": 0, "met": {}, "own": [], "wishes": {}}
	return slots[s]


func run_of(s: int, line_id: String) -> Dictionary:
	return (_slot(s)["runs"] as Dictionary).get(line_id, {})


func runs(s: int) -> Dictionary:
	return _slot(s)["runs"]


func active_count(s: int) -> int:
	var n := 0
	for r: Dictionary in (_slot(s)["runs"] as Dictionary).values():
		if String(r.get("state", "")) == "active" and is_here(String(r.get("line", ""))):
			n += 1
	return n


func set_player_name(s: int, nm: String) -> void:
	_slot(s)["you"] = nm


## The words a run's texts are formatted with: every role's name, the town, the realm, the player, extra args.
func args_of(s: int, run: Dictionary) -> Dictionary:
	var a := {"home": String(names.get("home", "")), "realm": String(names.get("realm", "")), "you": String(_slot(s).get("you", "")), "village": village_name()}
	var def := line(String(run.get("line", "")))
	for k: String in (def.get("args", {}) as Dictionary).keys():
		a[k] = String((def["args"] as Dictionary)[k])
	a.merge(set_args(run), true)
	for r: String in (run.get("cast", {}) as Dictionary).keys():
		a[r] = String(((run["cast"] as Dictionary)[r] as Dictionary).get("name", ""))
	a["cause"] = String(run.get("cause_text", ""))
	a["far"] = String(run.get("far", ""))
	if a["you"] == "":
		a["you"] = word("you")
	return a


## The words of the run's own set ({} for a line without sets).
static func set_args(run: Dictionary) -> Dictionary:
	var sets: Array = line(String(run.get("line", ""))).get("sets", [])
	if sets.is_empty():
		return {}
	var got: Dictionary = sets[posmod(int(run.get("set", 0)), sets.size())]
	return (got.get("args", {}) as Dictionary).merged({"good": String(got.get("good", ""))})      # the good's id is no word: a theme leaves it


func fmt(s: int, run: Dictionary, text: String, extra: Dictionary = {}) -> String:
	var a := args_of(s, run)
	a.merge(extra, true)
	return begin_well(text, a).format(a)


## `text` with each name that opens a sentence written large: "Levy's called. {enemy} wants the road" must not read
## "Levy's called. the Empire wants the road" (realms and places are cast as "the ...").
static func begin_well(text: String, args: Dictionary) -> String:
	var i := text.find("{")
	while i >= 0:
		var j := text.find("}", i)
		if j < 0:
			break
		var nm := str(args.get(text.substr(i + 1, j - i - 1), ""))
		var before := text.substr(0, i).rstrip("\"'")                 # an opening quote belongs to the sentence
		var opens := before.strip_edges() == "" or (before.ends_with(" ") or before.ends_with("\n")) and before.strip_edges().right(1) in [".", "!", "?"] \
			or (before.ends_with(" ") and before.strip_edges().right(2) in [".\"", "?\"", "!\"", ".'", "?'", "!'"])
		if nm != "" and opens and nm.left(1) != nm.left(1).to_upper():
			var big := nm.left(1).to_upper() + nm.substr(1)
			text = text.substr(0, i) + big + text.substr(j + 1)
			j = i + big.length() - 1
		i = text.find("{", j)
	return text


# ------------------------------------------------------------------ casting and the world each run watches

func cast_line(snap: Dictionary, line_id: String, cause: Dictionary = {}) -> Dictionary:
	var def := line(line_id)
	var cast := {}
	var taken := {}
	StoryCast.names_taken(snap, {}, taken)
	var role_ids: Array = (def.get("roles", {}) as Dictionary).keys()
	role_ids.sort()
	var by_cause: Array = role_ids.filter(func(r: String) -> bool: return String(def["roles"][r].get("rule", "")).begins_with("cause:"))
	for r: String in by_cause + role_ids.filter(func(r: String) -> bool: return not (r in by_cause)):       # whom it is about first: nobody else may be cast as them
		var spec: Dictionary = (def["roles"] as Dictionary)[r]
		var e := StoryCauses.cast(snap, cause, String(spec["rule"]).trim_prefix("cause:"), taken) if r in by_cause else {}
		if e.is_empty():
			e = StoryCast.cast_role(snap, line_id, r, spec, taken)
		e["role"] = r
		if String(spec.get("rule", "")) == "past":
			e = _past_entry(snap, line_id, r)
		cast[r] = e
		if String(e.get("kind", "")) == "person":
			taken[int(e["ref"])] = true
		StoryCast.names_taken(snap, {r: e}, taken)
	return cast


## "Your own past": the person the player was, from the creator's chosen life (snap.past).
func _past_entry(snap: Dictionary, line_id: String, role: String) -> Dictionary:
	var past: Dictionary = snap.get("past", {})
	var key := String(past.get("family", ""))
	var pid := int(past.get("partner_id", 0))
	if (snap.get("missing", {}) as Dictionary).has(pid):
		pid = 0                          # not to be found: somebody else of that life comes
	# play: nobody who rules a realm pulls a traveller aside at a tavern door over an old debt; the life's own figure does
	var rules := (snap.get("realms", []) as Array).any(func(r: Variant) -> bool: return pid != 0 and int((r as Dictionary).get("leader", 0)) == pid)
	if pid != 0 and not rules and StoryCast.alive(snap, pid):
		var pe := StoryCast._person_entry(StoryCast.notable(snap, pid), "past")
		pe["past"] = key
		return pe
	var e := StoryCast.figure(int(snap.get("seed", 0)), line_id, role, "past_" + key if key != "" else "townsfolk")
	e["rule"] = "past"
	e["past"] = key
	return e


func _watch_state(snap: Dictionary, cast: Dictionary) -> Dictionary:
	var ours := int(snap.get("realm", 0))
	var enemy := 0
	for e: Dictionary in cast.values():
		if String(e.get("rule", "")) in ["enemy_realm", "realm_at_odds"]:
			enemy = int(e.get("ref", 0))
	var home := StoryCast.settlement(snap, int(snap.get("home", 0)))
	return {"realm": ours, "enemy": enemy, "at_war": StoryCast.at_war(snap, ours, enemy),
		"ruler": int(StoryCast.realm_row(snap, ours).get("leader", 0)), "owner": int(home.get("owner", 0)),
		"fallen": int(home.get("ruined", 0)) != 0}


## Is a line offered in this world? Its "requires" list must all hold (tokens: war, peace, realm, enemy, dungeon...).
static func requires_met(snap: Dictionary, def: Dictionary) -> bool:
	var ours := int(snap.get("realm", 0))
	for t_v: Variant in def.get("requires", []):
		match String(t_v):
			"realm":
				if StoryCast.realm_row(snap, ours).is_empty():
					return false
			"crowned":                      # somebody wears a crown here: no free city, council, priests' rule or colony
				if String(StoryCast.realm_row(snap, ours).get("government", "")) in NO_CROWN and not planted_any_rule:
					return false
			"enemy":
				if StoryCast.enemy_realm(snap) == 0:
					return false
			"war":
				if not StoryCast.at_war(snap, ours, StoryCast.enemy_realm(snap)):
					return false
			"guild_town":                   # a council or a free city, and many guilds (rules, never a preset's name)  # theme-lint: ok (a rule's level or an id of the story data, not a word shown)
				if int(snap.get("guilds", 2)) < 3 or not VillainRoll.trade_rule(StoryCast.realm_row(snap, ours)):  # theme-lint: ok (a rule's level or an id of the story data, not a word shown)
					return false
			"vast_realm":                   # one realm holds half the towns or more, and no council or colony (TownWorld's `vast`)
				if _rule_of(snap, ours) != "vast":
					return false
			"young_town":                   # nobody over them, or a colony far from one
				if not _rule_of(snap, ours) in ["none", "colony"]:
					return false
			"feuding_land":                 # many small lords, and none of them large (TownWorld's `feuding`)
				if _rule_of(snap, ours) != "feuding":
					return false
			"hungry_land":                  # the roads are walked by night (TownWorld.is_hungry), whoever rules
				if not bool(snap.get("hungry", false)):
					return false
			_:
				return false
	return true


## What kind of rule the walked town stands under (TownWorld.facts `rule`), from the snapshot's realms.
## "hungry" goes before all of them, as in the square (towns/sights.json): a town has one story of its own, not two.
static func _rule_of(snap: Dictionary, ours: int) -> String:
	if bool(snap.get("hungry", false)):
		return "hungry"
	var all := (snap.get("realms", []) as Array).filter(func(r: Variant) -> bool:
		return r is Dictionary and bool((r as Dictionary).get("alive", true)) and int((r as Dictionary).get("settlements", 0)) > 0)
	var held := 0
	for r: Dictionary in all:
		held += int(r["settlements"])
	return String(TownWorld.facts(all.size(), StoryCast.realm_row(snap, ours), held, snap.get("rules", {}), all)["rule"])


# ------------------------------------------------------------------ the day

## Brings the model up to the snapshot's day. Returns the days stepped (bounded by MAX_CATCHUP_DAYS).
func advance(snap: Dictionary) -> int:
	_drop_missing(snap)
	seed_v = int(snap.get("seed", seed_v))
	names = {"home": String(snap.get("home_name", "")), "realm": String(snap.get("realm_name", ""))}
	StoryCast.index(snap)
	_dead.clear()
	for s_v: Variant in slots:
		for run: Dictionary in runs(int(s_v)).values():
			for p: Dictionary in (run.get("cast", {}) as Dictionary).values():
				if String(p.get("kind", "")) == "person" and not StoryCast.alive(snap, int(p.get("ref", 0))):
					_dead[int(p["ref"])] = true
	var to := int(snap.get("day", 0))
	var prev := now_min
	see_clock(snap)
	if day < 0:
		day = to
		step_day(snap, to)
		return 1
	var n := 0
	var from := maxi(day + 1, to - MAX_CATCHUP_DAYS + 1)
	for d in range(from, to + 1):
		step_day(snap, d)
		n += 1
	day = maxi(day, to)
	_wake(snap, prev)
	return n


## Reads the game clock from a snapshot: the minute of the day from snap.tick on snap.day (a snapshot without a tick
## leaves the clock unknown: every hour fits). A slot that has not begun its first hour begins it now.
func see_clock(snap: Dictionary) -> void:
	if snap.get("market") is Array:
		market_every = maxi(1, int(snap["market"][0]))
		market_at = posmod(int(snap["market"][1]), market_every)
	if not snap.has("tick"):
		return
	now_min = int(snap.get("day", 0)) * TICKS_PER_DAY + posmod(int(snap["tick"]), TICKS_PER_DAY)
	for s_v: Variant in slots.keys():
		var sl: Dictionary = slots[s_v]
		if int(sl.get("quiet_until", -1)) < 0:
			sl["quiet_until"] = now_min + FIRST_HOUR_MIN


## A lead one of whose people the board has gone missing since is taken back: nobody asks for him who cannot be found. The slots.
func _drop_missing(snap: Dictionary) -> Array:
	var out: Array = []
	var gone: Dictionary = snap.get("missing", {})
	for s_v: Variant in slots.keys() if not gone.is_empty() else []:
		var cur := String((slots[s_v] as Dictionary).get("lead", ""))
		var cast: Dictionary = run_of(int(s_v), cur).get("cast", {}) if cur != "" else {}
		if cast.values().any(func(p: Dictionary) -> bool: return String(p.get("kind", "")) == "person" and gone.has(int(p.get("ref", 0)))):
			runs(int(s_v)).erase(cur)
			slots[s_v]["lead"] = ""
			out.append(s_v)
	return out


## The clock moved within the day (the provider's poll between day rollovers): a slot whose first hour has just ended
## is offered its lead now rather than at the next dawn.
func see_hour(snap: Dictionary) -> void:
	for s_v: Variant in _drop_missing(snap):
		StoryCast.index(snap)
		_offer_lead(snap, int(s_v), day)
	var prev := now_min
	see_clock(snap)
	_wake(snap, prev)


func _wake(snap: Dictionary, prev: int) -> void:
	if day < 0 or now_min < 0:
		return
	var slot_ids: Array = slots.keys()
	slot_ids.sort()
	for s_v: Variant in slot_ids:
		var sl: Dictionary = slots[s_v]
		var q := int(sl.get("quiet_until", -1))
		if bool(sl.get("asked", false)) or q < 0 or prev >= q or now_min < q:
			continue
		StoryCast.index(snap)
		_offer_lead(snap, int(s_v), day)


## The hour of the day (0..24) on the game clock, or -1.0 when unknown.
func hour() -> float:
	return float(posmod(now_min, TICKS_PER_DAY)) / 60.0 if now_min >= 0 else -1.0


## (slot) -> bool: is there something of his own he has to see to first (OrientationLine.holds_others, which says why)? Then no
## great line asks for him, not even one that may in the first hour, until he asks for work himself. Set by `register`.
var holds := Callable()

func held(s: int) -> bool:
	return holds.is_valid() and not bool(_slot(s).get("asked", false)) and bool(holds.call(s))


## May line `lid` not come to him yet? (Whoever came while he let his first line lie stays where they are, though he takes it up again.)
static var planted_called_away := false     # tests: they are gone the moment he speaks with Marta

func hushed(s: int, lid: String, at := -1) -> bool:
	return held(s) and (planted_called_away or not bool(run_of(s, lid).get("came", false))) or (quiet(s, at) and not bool((line(lid).get("lead", {}) as Dictionary).get("first_hour", false)))


## Is slot s still in its first hour, not having asked? (at game minute `at`; default now)
func quiet(s: int, at := -1) -> bool:
	var sl := _slot(s)
	var t := at if at >= 0 else now_min
	if bool(sl.get("asked", false)) or t < 0:
		return false
	var q := int(sl.get("quiet_until", -1))
	return q < 0 or t < q


## The player asked for work ("Anyone need a hand?"): the first hour's quiet is over for this slot, and a lead is
## offered now if none is (asking opts in, so LEAD_GAP_DAYS does not hold it back; MAX_ACTIVE still does). Returns
## the lead's line id ("" when nothing is offered).
func ask(s: int, snap: Dictionary) -> String:
	var sl := _slot(s)
	sl["asked"] = true
	if snap.is_empty():
		return String(sl.get("lead", ""))
	see_clock(snap)
	StoryCast.index(snap)
	var keep := int(sl.get("next_lead_day", -1))
	sl["next_lead_day"] = mini(keep, maxi(day, 0))
	_asking = true
	_offer_lead(snap, s, maxi(day, 0))
	_asking = false
	if String(sl.get("lead", "")) == "":
		sl["next_lead_day"] = keep
	return String(sl.get("lead", ""))


## Asked again while the lead named last still stands untouched, she names another instead: that lead goes back among those
## not offered yet (nothing is refused), and comes round again after the others. `_named` and `_passed` are of the evening, not of
## the save: after a load the first question names the standing lead once more.
var _named: Dictionary = {}              # slot -> the lead named last
var _passed: Dictionary = {}             # slot -> [leads named and left aside], until all have been


func ask_again(s: int, snap: Dictionary) -> String:
	var sl := _slot(s)
	var cur := String(sl.get("lead", ""))
	if not snap.is_empty() and cur != "" and String(_named.get(s, "")) == cur and String(run_of(s, cur).get("state", "")) == "lead":
		var passed: Array = _passed.get(s, [])
		passed.append(cur)
		_passed[s] = passed
		runs(s).erase(cur)
		sl["lead"] = ""
	_named[s] = ask(s, snap)
	return String(_named[s])


## The named spans of the day a stage may keep ("hours": "night"): stories.json "hours" {from, to, when}; to < from
## wraps midnight.
static func hours_spans() -> Dictionary:
	return words().get("hours", {})


static func span(span_id: String) -> Dictionary:
	var sp: Variant = hours_spans().get(span_id, {})
	return sp if sp is Dictionary else {}


static func hour_in(span_id: String, h: float) -> bool:
	var sp := span(span_id)
	if sp.is_empty() or h < 0.0:
		return true
	var a := float(sp.get("from", 0.0))
	var b := float(sp.get("to", 24.0))
	return (h >= a and h < b) if a <= b else (h >= a or h < b)


## Game minutes until the stage's hours begin (0 when they fit now, or it keeps none, or the clock is unknown).
func minutes_to_hours(st: Dictionary) -> int:
	var hk := String(st.get("hours", ""))
	if hk == "" or now_min < 0 or hour_in(hk, hour()):
		return 0
	var a := int(round(float(span(hk).get("from", 0.0)) * 60.0))
	return posmod(a - posmod(now_min, TICKS_PER_DAY), TICKS_PER_DAY)


## Where a stage's meeting is, with its hours: "the mill, after dark".
static func village_name() -> String:
	return village if village != "" else word("out_village")


static func where_name(anchor_id: String) -> String:
	return word("anchors.%s.name" % anchor_id, {"village": village_name()})


static func where_of(st: Dictionary) -> String:
	var w := where_name(String(st.get("at", "")))
	var hk := String(st.get("hours", ""))
	if hk == "":
		return w
	return word("where_when", {"where": w, "when": String(span(hk).get("when", hk))})


## The deed of a stage in plain words, with who it is done with: "ask Old Fennick who is missing". A pack's stage may have none.
func task_of(s: int, run: Dictionary) -> String:
	var st := stage_of(run)
	var t := String(st.get("task", ""))
	return fmt(s, run, t if t != "" else word("task_any", {"who": "{%s}" % String(st.get("who", ""))}))


## Why he goes to the present meeting: by the answer that led there ("because": {"g6/fight": ..., "g6": ...}), else the stage's own sentence.
func why_of(run: Dictionary) -> String:
	var st := stage_of(run)
	var by: Dictionary = st.get("because", {})
	var from := String(run.get("from", ""))
	return String(by.get(from, by.get(from.get_slice("/", 0), st.get("journal", ""))))


## Does the way "<stage>" or "<stage>/<answer>" (a fight: won, lost; too long: clock) lead to `sid`?
static func leads_to(stages: Dictionary, way: String, sid: String) -> bool:
	var st: Dictionary = stages.get(way.get_slice("/", 0), {})
	var how := way.get_slice("/", 1) if way.contains("/") else ""
	var to: Array = [["clock", (st.get("clock", {}) as Dictionary).get("next", "")]]
	for c: Dictionary in st.get("choices", []):
		var ck: Dictionary = c.get("check", {})
		var fg: Dictionary = c.get("fight", {})
		to.append_array([[c["id"], c.get("next", "")], [c["id"], ck.get("win", "")], [c["id"], ck.get("lose", "")], ["won", fg.get("win", "")], ["lost", fg.get("lose", "")]])
	return to.any(func(t: Array) -> bool: return String(t[1]) == sid and (how == "" or how == String(t[0])))


## Where that is and at what hour, said to somebody who is to go there: "on the green, by day", "by the watch fire, day or night",
## "on the south road, after dark, in 3 days" (`days` to wait).
static func spot_of(st: Dictionary, days := 0) -> String:
	var at := String(st.get("at", ""))
	var out := word("anchors.%s.spot" % at, {"village": village_name()}) if (anchors().get(at, {}) as Dictionary).has("spot") else where_name(at)
	var hk := String(st.get("hours", ""))
	if hk != "":
		out = word("where_when", {"where": out, "when": String(span(hk).get("when", hk))})
	if days > 0:
		return out + (word("when.one") if days == 1 else word("when.many", {"days": days}))
	return out + (word("when.always") if hk == "" else "")


## The goal line of a meeting: the deed, the place, the hour; then why.
static func goal_words(title: String, task: String, spot: String, why: String) -> String:
	return word("journal.line", {"title": title, "task": task, "spot": spot, "why": why})


## One day for every slot: the world's answer first (cast deaths, the town, war and peace), then clocks, then leads.
func step_day(snap: Dictionary, d: int) -> void:
	day = d
	var slot_ids: Array = slots.keys()
	slot_ids.sort()
	for s_v: Variant in slot_ids:
		var s := int(s_v)
		if int(_slot(s).get("born", LONG_AGO)) == -1:
			slots[s]["born"] = d
			slots[s]["people_then"] = int(StoryCast.settlement(snap, int(snap.get("home", 0))).get("population", 0))
		_learn(s, snap)
		snap["people_then"] = int(slots[s].get("people_then", 0))
		var ids: Array = (runs(s)).keys()
		ids.sort()
		for lid: String in ids:
			var run: Dictionary = runs(s)[lid]
			if not is_here(lid):
				if String(run.get("state", "")) == "lead":
					runs(s).erase(lid)
				continue
			if String(run.get("state", "")) == "done":
				_step_after(snap, s, run, d)
			_goes_on(snap, s, run, d)
			if not (String(run.get("state", "")) in ["lead", "active"]):
				continue
			_watch(snap, s, run, d)
			var alone: Dictionary = (line(lid).get("lead", {}) as Dictionary).get("settles", {}) if _untouched(run) else {}
			if not alone.is_empty() and d >= int(run.get("started", d)) + int(alone["days"]):
				_finish(s, run, String(alone["end"]), d)        # nobody took it up, or only off the board: it came out without the player
			if String(run.get("state", "")) == "active":
				_tick_clock(s, run, d)
		_offer_lead(snap, s, d)


## He said no, or put it aside: where the writer says so ("lead": "goes_on": {days, end}) the matter comes out after so many days all the same, by
## those who are left in it, with everything that end does to the town. Not when one of them has died or the realm has another ruler: then the
## Chronicle has settled it already.
func _goes_on(snap: Dictionary, s: int, run: Dictionary, d: int) -> void:
	var on: Dictionary = (line(String(run["line"])).get("lead", {}) as Dictionary).get("goes_on", {})
	if on.is_empty() or planted_stands_still or not (String(run.get("state", "")) in BUILTIN_ENDS) or d < int(run.get("ended", d)) + int(on["days"]):
		return
	if runs(s).values().any(func(o: Dictionary) -> bool: return int(o.get("without_him", 0)) == 1 and d - int(o.get("ended", d)) < GOES_ON_GAP):
		return                                       # one thing at a time goes wrong without him
	if int((run.get("world", {}) as Dictionary).get("ruler", 0)) != int(_watch_state(snap, run["cast"])["ruler"]) or (run["cast"] as Dictionary).values().any(func(p: Dictionary) -> bool: return String(p.get("kind", "")) == "person" and not StoryCast.alive(snap, int(p.get("ref", 0)))):
		return
	_finish(s, run, String(on["end"]), d)
	run["without_him"] = 1


## The words somebody has for him when a line is over, in the order they come: run[word] is "" (not yet), waiting, met, passed.
const WORDS: Array[String] = ["morning", "after"]
const WORD_FROM := {"morning": MORNING_DAYS, "after": AFTER_DAYS}
const WORD_LASTS := {"morning": MORNING_LASTS_DAYS, "after": AFTER_LASTS_DAYS}


## The ending's block for one of WORDS: {at, who, title, body}; {} when the ending has none.
static func after_of(run: Dictionary, which := "after") -> Dictionary:
	var e: Dictionary = (line(String(run.get("line", ""))).get("endings", {}) as Dictionary).get(String(run.get("ending", "")), {})
	return e.get(which, {})


## Which of WORDS somebody is waiting with now, "" for none.
static func word_waiting(run: Dictionary) -> String:
	for w: String in WORDS if String(run.get("state", "")) == "done" else ([] as Array[String]):
		if String(run.get(w, "")) == "waiting":
			return w
	return ""


## A line that has ended: the morning after and again a week on one of its cast waits with a word about it (WORDS); a
## speaker who has died in between has none. A year on its "later" words go round as talk.
func _step_after(snap: Dictionary, s: int, run: Dictionary, d: int) -> void:
	var since := d - int(run.get("ended", d))
	for w: String in WORDS:
		var how := String(run.get(w, ""))
		var over: bool = since >= int(WORD_FROM[w]) + int(WORD_LASTS[w])
		if how == "" and since >= int(WORD_FROM[w]):
			var who: Dictionary = (run["cast"] as Dictionary).get(String(after_of(run, w).get("who", "")), {})
			var gone := who.is_empty() or (String(who.get("kind", "")) == "person" and not StoryCast.alive(snap, int(who.get("ref", 0))))
			run[w] = "passed" if gone or over else "waiting"
		elif how == "waiting" and over:
			run[w] = "passed"
	if since >= LATER_DAYS and not bool(run.get("later_told", false)):
		run["later_told"] = true
		var en: Dictionary = (line(String(run["line"])).get("endings", {}) as Dictionary).get(String(run.get("ending", "")), {})
		if String(en.get("later", "")) != "":
			var said := {"text": String(en["later"])}
			if String(en.get("later_short", "")) != "":
				said["short"] = String(en["later_short"])
			_queue(s, run, [{"do": "rumour"}.merged(said), {"do": "notice"}.merged(said)], d)


## The player has heard the word somebody had for them after the ending: which of WORDS it was, "" when nobody waits.
func meet_after(s: int, line_id: String) -> String:
	var run := run_of(s, line_id)
	var w := word_waiting(run)
	if w != "":
		run[w] = "met"
	return w


# ------------------------------------------------------------------ what the town makes of it

## What somebody of the town says to slot `s` today about a line that has ended: from the day after, for TOWN_DAYS, one line
## a day, each once. `speaker` never speaks of himself, and nobody speaks of one who has died since as if he lived.
## {line, n, text} or {}; town_told() keeps that it was said.
func town_line(s: int, snap: Dictionary, speaker := "") -> Dictionary:
	var best := {}
	var newest := -1
	for lid: String in runs(s).keys():
		var run: Dictionary = runs(s)[lid]
		var own := own_world(line(lid))           # the world's own story, ended before everybody: spoken of the same day, by more than one
		if int(run.get("town_day", -1)) == day and not own:
			return {}
		var ended := int(run.get("ended", day))
		var wait := 0 if own and String(stage_of(run).get("hours", "")) == "day" else 1
		var turned := String((((line(lid).get("endings", {}) as Dictionary).get(String(run.get("ending", "")), {})) as Dictionary).get("month", ""))
		if String(run.get("state", "")) == "done" and turned != "" and not bool(run.get("month_told", false)) and day - ended >= MONTH_DAYS and day - ended < MONTH_DAYS * 2 and ended > newest:
			var said := fmt(s, run, turned)
			if (speaker == "" or not said.contains(speaker)) and _still_so(snap, run, (line(lid)["endings"] as Dictionary)[String(run["ending"])], turned):
				best = {"line": lid, "n": -1, "text": said, "month": true}
				newest = ended
			continue
		if String(run.get("state", "")) != "done" or day - ended < wait or day - ended > TOWN_DAYS or ended <= newest:
			continue
		var en: Dictionary = (line(lid).get("endings", {}) as Dictionary).get(String(run.get("ending", "")), {})
		var says: Array = en.get("town", [])
		for n in range(int(run.get("town_n", 0)), says.size()):
			var text := fmt(s, run, String(says[n]))
			if (speaker != "" and text.contains(speaker)) or not _still_so(snap, run, en, String(says[n])):
				continue
			best = {"line": lid, "n": n, "text": text}
			newest = ended
			break
	return best if not best.is_empty() else _hook_line(s, snap, speaker)


## What the other places of the country have heard of a line that ended in his town ("abroad"): from the day after, for TALK_DAYS,
## said once in each place, by the first he speaks with there. "" when there is nothing; the engine keeps where it was said.
func abroad_line(s: int, place: String) -> String:
	for lid: String in runs(s).keys():
		var run: Dictionary = runs(s)[lid]
		var since := day - int(run.get("ended", day))
		var says: Array = ((line(lid).get("endings", {}) as Dictionary).get(String(run.get("ending", "")), {}) as Dictionary).get("abroad", [])
		if String(run.get("state", "")) != "done" or since < 1 or since > TALK_DAYS or says.is_empty():
			continue
		var told: Array = run.get("abroad", [])
		if place in told:
			continue
		run["abroad"] = told + [place]
		return fmt(s, run, String(says[told.size() % says.size()]))
	return ""


## Before he has met the one who asks for him, people of the town talk of the trouble itself ("hook": "town"): so a line comes to
## him in a greeting and not only as a mark on the map. Not in the first hour's quiet.
func _hook_line(s: int, snap: Dictionary, speaker: String) -> Dictionary:
	for lid: String in runs(s).keys():
		var run: Dictionary = runs(s)[lid]
		if String(run.get("state", "")) != "lead" or held(s) or quiet(s) or day - int(run.get("started", day)) > HOOK_DAYS:
			continue
		var says: Array = (line(lid).get("hook", {}) as Dictionary).get("town", [])
		for n in range(int(run.get("hook_n", 0)), says.size()):
			var text := fmt(s, run, String(says[n]))
			if (speaker != "" and text.contains(speaker)) or not _still_so(snap, run, {}, String(says[n])):
				continue
			return {"line": lid, "n": n, "text": text, "hook": true}
	return {}


## What the one who asks for him calls out the first time he comes by ("hook": "call"); "" when it has been called, or for a
## line he has taken up.
func call_line(s: int, line_id: String) -> String:
	var run := run_of(s, line_id)
	if String(run.get("state", "")) != "lead" or bool(run.get("called", false)):
		return ""
	return fmt(s, run, String((line(line_id).get("hook", {}) as Dictionary).get("call", "")))


func called(s: int, line_id: String) -> void:
	var run := run_of(s, line_id)
	if not run.is_empty():
		run["called"] = true


func town_told(s: int, t: Dictionary) -> void:
	var run := run_of(s, String(t.get("line", "")))
	if not run.is_empty():
		if bool(t.get("month", false)):
			run["month_told"] = true
		else:
			run["hook_n" if bool(t.get("hook", false)) else "town_n"] = int(t["n"]) + 1
		run["town_day"] = day


## Does everybody `text` names still live, but for those the ending itself killed?
static func _still_so(snap: Dictionary, run: Dictionary, en: Dictionary, text: String) -> bool:
	var dead := {}
	for ef: Dictionary in en.get("effects", []):
		if String(ef.get("do", "")) == "kill":
			dead[String(ef.get("on", ""))] = true
	for r: Variant in en.get("gone", []):               # the ending came of their death
		dead[String(r)] = true
	for r: String in _placeholders(text):
		var who: Dictionary = (run.get("cast", {}) as Dictionary).get(r, {})
		if String(who.get("kind", "")) == "person" and not dead.has(r) and not StoryCast.alive(snap, int(who.get("ref", 0))):
			return false
	return true


## What the endings have left to be seen, for good: [{line, ending, at, off, prop, prompt, title, look}], the last ending of
## each line (from the shared record, so it stands for everybody and through a save).
func marks_left() -> Array:
	var out: Array = []
	var seen := {}
	for e: Dictionary in endings:
		var lid := String(e["line"])
		var mk: Dictionary = ((line(lid).get("endings", {}) as Dictionary).get(String(e["ending"]), {}) as Dictionary).get("mark", {})
		if seen.has(lid) or mk.is_empty():
			continue
		seen[lid] = true
		var a := {"home": String(names.get("home", "")), "realm": String(names.get("realm", "")), "you": String(_slot(int(e.get("slot", 0))).get("you", "")) if slots.has(int(e.get("slot", 0))) else ""}
		if a["you"] == "":
			a["you"] = word("you")
		a.merge(line(lid).get("args", {}), true)
		a.merge(set_args(e), true)                         # which of the line's casts of words this world had
		a.merge(e.get("names", {}), true)
		var m := {"line": lid, "ending": String(e["ending"]), "at": String(mk["at"]), "off": mk["off"], "prop": String(mk["prop"])}
		for k: String in ["prompt", "title", "look"]:
			m[k] = begin_well(String(mk[k]), a).format(a)
		out.append(m)
	return out


## Has a great line slot `s` today: taken up, spoken or ended today, its next meeting due today, or a word about its end?
## (OneVoice: on such a day the town's quarrels and the roads leave him alone.)
func story_day(s: int) -> bool:
	for run: Dictionary in runs(s).values():
		var h: Array = run.get("history", [])
		match String(run.get("state", "")):
			"active":
				if int(run.get("started", -1)) == day or (not h.is_empty() and int(h[-1][0]) == day) \
						or int(run.get("stage_day", -1)) >= 0 and due_day(run) == day:
					return true
			"done":
				if int(run.get("ended", -1)) == day or WORDS.any(func(w: String) -> bool:
						return int(run.get("ended", -1)) + int(WORD_FROM[w]) == day and String(run.get(w, "")) in ["waiting", "met"]):
					return true
	return false


## Ensures a slot exists (the provider calls it for the local slot before the first advance).
func join(s: int) -> void:
	_slot(s)


func _watch(snap: Dictionary, s: int, run: Dictionary, d: int) -> void:
	var def := line(String(run["line"]))
	var cast: Dictionary = run["cast"]
	var events: Array[String] = []
	var role_ids: Array = cast.keys()
	role_ids.sort()
	for r: String in role_ids:
		var e: Dictionary = cast[r]
		if String(e.get("kind", "")) == "person" and not StoryCast.alive(snap, int(e.get("ref", 0))):
			events.append("dead:" + r)
	var now := _watch_state(snap, cast)
	var was: Dictionary = run.get("world", {})
	if (bool(now["fallen"]) and not bool(was.get("fallen", false))) or (int(was.get("owner", 0)) != 0 and int(now["owner"]) != int(was.get("owner", 0))):
		events.append("town_fallen")
	if int(now["enemy"]) != 0 and int(now["enemy"]) == int(was.get("enemy", 0)):
		if bool(now["at_war"]) and not bool(was.get("at_war", false)):
			events.append("war")
		elif not bool(now["at_war"]) and bool(was.get("at_war", false)):
			events.append("peace")
	if int(was.get("ruler", 0)) != 0 and int(now["ruler"]) != int(was.get("ruler", 0)):
		events.append("ruler_changed")
	run["world"] = now
	for ev: String in events:
		if not (String(run.get("state", "")) in ["lead", "active"]):
			return
		_answer(snap, s, run, def, ev, d)


## The line's rule for one world event, else the default (a dead cast member is recast by the same rule; if the
## line forbids it or nobody fits, the line ends in its orphan ending).
func _answer(snap: Dictionary, s: int, run: Dictionary, def: Dictionary, ev: String, d: int) -> void:
	var rule := {}
	for a_v: Variant in def.get("adapt", []):
		var a: Dictionary = a_v
		if String(a.get("when", "")) == ev:
			rule = a
			break
	var lead := String(run.get("state", "")) == "lead"
	if ev.begins_with("dead:"):
		var role := ev.substr(5)
		var old_name := String(((run["cast"] as Dictionary).get(role, {}) as Dictionary).get("name", ""))
		if lead or rule.is_empty() or rule.has("recast"):
			var spec: Dictionary = (def.get("roles", {}) as Dictionary).get(role, {})
			var taken := {}
			for e: Dictionary in (run["cast"] as Dictionary).values():
				if String(e.get("kind", "")) == "person":
					taken[int(e["ref"])] = true
			StoryCast.names_taken(snap, run["cast"], taken)
			var ne := StoryCast.cast_role(snap, String(run["line"]), role, spec, taken)
			if not bool(spec.get("no_recast", false)) and String(ne.get("kind", "")) != "" and String(ne.get("name", "")) != old_name:
				(run["cast"] as Dictionary)[role] = ne
				if not lead:
					_note(s, run, d, word("notes.recast", {"old": old_name, "new": String(ne.get("name", "")), "role": String(spec.get("label", role))}))
					if rule.has("effects"):
						_queue(s, run, rule["effects"], d)
				return
			if lead:
				_close(s, run, "refused", d, false)
				return
			_note(s, run, d, word("notes.dead", {"old": old_name}))
			_finish(s, run, String(def.get("orphan", "")), d)
			run["untold"] = int(not planted_untold_end)
			return
	if lead:
		# a lead that has not been taken up only re-reads the world
		return
	if rule.is_empty():
		return
	if rule.has("note"):
		_note(s, run, d, fmt(s, run, String(rule["note"])))
	if rule.has("effects"):
		_queue(s, run, rule["effects"], d)
	if String(run.get("stage", "")) in (rule.get("not_at", []) as Array):
		return                                   # past the point where it would send him ("not_at": [stages]): it is only told
	if rule.has("goto"):
		_enter(s, run, String(rule["goto"]), d)
		run["from"] = "adapt"                  # the world sent him, no answer of his
	elif rule.has("end"):
		if not rule.has("note") and String(rule.get("when", "")) == "town_fallen":
			_note(s, run, d, word("notes.fallen", {"home": String(names.get("home", ""))}))
		var his := String(run.get("state", "")) == "active"
		_finish(s, run, String(rule["end"]), d)
		if his and not planted_untold_end:
			run["untold"] = 1                    # the world ended it while he was elsewhere: he is told, and of what


func _tick_clock(s: int, run: Dictionary, d: int) -> void:
	var due := int(run.get("clock_due", -1))
	if due < 0 or d < due:
		return
	var st := stage_of(run)
	var clock: Dictionary = st.get("clock", {})
	if clock.is_empty():
		run["clock_due"] = -1
		return
	_note(s, run, d, fmt(s, run, String(clock.get("text", ""))))
	_queue(s, run, clock.get("effects", []), d)
	_hist(run, d, String(run["stage"]), "clock")
	var his := String(run.get("state", "")) == "active"
	_go(s, run, String(clock["next"]), d)
	if his and String(run["state"]) == "done":
		run["untold"] = 1                        # it ended without him: he hears of it once (ValleyStories._tell_him)


## A line he had taken up that ended while he was elsewhere, not yet told to him: {} or its run.
func untold(s: int) -> Dictionary:
	for run: Dictionary in ((slots.get(s, {}) as Dictionary).get("runs", {}) as Dictionary).values():
		if int(run.get("untold", 0)) != 0:
			return run
	return {}


## What the clock's own words were as it ran out (the last thing noted of it).
static func last_note(run: Dictionary) -> String:
	var n: Array = run.get("notes", [])
	return String((n.back() as Dictionary).get("text", "")) if not n.is_empty() else ""


## A line of the town that hangs on the board beside whatever lead a person has for him ("lead": "beside", cloud PR): it takes
## nobody's turn, holds no lead back, puts no mark on the map and calls to nobody until he takes it up.
static func beside(line_id: String) -> bool:
	return bool((line(line_id).get("lead", {}) as Dictionary).get("beside", false))


## The world's own story: it settles within days, with him or without ("lead": "settles"), so its third day must not be empty:
## every ending has its morning after, and two people who speak of it.
static func own_world(def: Dictionary) -> bool:
	return (def.get("lead", {}) as Dictionary).has("settles")


# ------------------------------------------------------------------ the second month

## What he did to whom, from the snapshot (`own`: the provider reads it out of the notices he ended), each once; the newest kept.
func _learn(s: int, snap: Dictionary) -> void:
	var own: Array = _slot(s).get_or_add("own", [])
	for o: Dictionary in (snap.get("own", {}) as Dictionary).get(s, []):
		if not own.any(func(x: Dictionary) -> bool: return String(x["key"]) == String(o["key"])):
			own.append(o.merged({"used": false}))
			saw(s, int(o["id"]), int(o["day"]))
	while own.size() > OWN_KEPT:
		own.pop_front()


## He has had to do with `pid` on this day (a talk, a notice): days are counted, not words.
func saw(s: int, pid: int, on := -1) -> void:
	if pid == 0:
		return
	var met: Dictionary = _slot(s).get_or_add("met", {})
	var d := on if on >= 0 else day
	var row: Array = met.get(str(pid), [0, -1])
	if int(row[1]) != d:
		met[str(pid)] = [int(row[0]) + 1, maxi(d, int(row[1]))]


## The rows of his past that may come back now: not yet used, and he has met the person on two days or more. The oldest first.
func own_rows(s: int) -> Array:
	var met: Dictionary = _slot(s).get("met", {})
	return (_slot(s).get("own", []) as Array).filter(func(o: Dictionary) -> bool: return not bool(o["used"]) and int((met.get(str(int(o["id"])), [0, -1]) as Array)[0]) >= OWN_MET)


func journey_day(s: int, d: int) -> int:
	return d - int(_slot(s).get("born", LONG_AGO))


static func family_of(line_id: String) -> String:
	return String((line(line_id).get("season", {}) as Dictionary).get("family", ""))


## Why a great line that waits ("lead": {"waits": {day, last, causes, early, late}}) may begin today: the cause, {"id": ""} when it needs
## none, {} when it must wait still. After its last day whatever holds serves, and nothing if nothing does: no line is lost.
func may_begin(snap: Dictionary, s: int, def: Dictionary, d: int) -> Dictionary:
	var wa: Dictionary = (def.get("lead", {}) as Dictionary).get("waits", {})
	if wa.is_empty() or int(_slot(s).get("born", LONG_AGO)) == LONG_AGO:
		return {"id": ""}
	var early := StoryCauses.best(snap, wa.get("early", []))
	if not early.is_empty():
		return early
	var jd := journey_day(s, d)
	if jd < int(wa["day"]):
		return {}
	var c := StoryCauses.best(snap, wa["causes"], [], StoryCauses.WITHIN_DAYS if jd < int(wa["last"]) else StoryCauses.NEWS_DAYS)
	if c.is_empty() and jd >= int(wa["last"]):                # ("late": states of the world that will do when nothing has happened)
		c = StoryCauses.best(snap, wa.get("late", []))
		if c.is_empty():
			return {"id": ""}
	return c


## The world's own matter that opens today: {line, cause}, {} when one is open, or none has a cause. Never the family of the last,
## never one of the last sixty days (a second time running only where no other family has a cause, and then for another cause), his own past from day 22 and at most every ten days; an event before a state, the nearer first.
func season_due(snap: Dictionary, s: int, d: int) -> Dictionary:
	if not seasons_on or journey_day(s, d) < SEASON_FROM:
		return {}
	var last := ""
	var last_cause := ""
	var last_day := LONG_AGO
	var last_own := LONG_AGO
	for lid: String in runs(s):
		var fam := family_of(lid)
		if fam == "":
			continue
		var r: Dictionary = runs(s)[lid]
		if String(r.get("state", "")) in ["lead", "active"]:
			return {}
		var began := int(r.get("started", LONG_AGO))
		if began > last_day:
			last_day = began
			last = fam
			last_cause = String(r.get("cause", ""))
		if fam == "own":
			last_own = maxi(last_own, began)
	var out := {}
	var same := {}
	for lid: String in line_ids():
		var fam := family_of(lid)
		if fam == "" or not requires_met(snap, line(lid)):
			continue
		if fam == "own" and (journey_day(s, d) < OWN_FROM or d - last_own < OWN_GAP_DAYS):
			continue
		var old := run_of(s, lid)
		if not old.is_empty() and d - int(old.get("started", LONG_AGO)) < SEASON_AGAIN_DAYS:
			continue
		var c := StoryCauses.best(snap, (line(lid)["season"] as Dictionary)["causes"], own_rows(s), StoryCauses.WITHIN_DAYS)
		if c.is_empty():
			continue
		if fam == last:
			if String(c["id"]) == last_cause:
				c = StoryCauses.best(snap, ((line(lid)["season"] as Dictionary)["causes"] as Array).filter(func(x: String) -> bool: return x != last_cause), own_rows(s))
			if not c.is_empty() and (same.is_empty() or StoryCauses._before(c, same["cause"])):
				same = {"line": lid, "cause": c}
			continue
		if out.is_empty() or fam == "own" and family_of(String(out["line"])) != "own" and int((out["cause"] as Dictionary)["event"]) == 0 \
				or StoryCauses._before(c, out["cause"]) and family_of(String(out["line"])) != "own":
			out = {"line": lid, "cause": c}
	return out if not out.is_empty() else same


func _offer_lead(snap: Dictionary, s: int, d: int) -> void:
	for lid: String in line_ids():
		if beside(lid) and run_of(s, lid).is_empty() and requires_met(snap, line(lid)):
			_begin_run(snap, s, lid, d)
	var sl := _slot(s)
	var cur := String(sl.get("lead", ""))
	if cur != "" and not planted_old_call and String(run_of(s, cur).get("state", "")) == "lead" and not requires_met(snap, line(cur)):
		runs(s).erase(cur)               # what it was about is over before he said yes (a peace): nobody asks for him any more, and it may come another time
		cur = ""
		sl["lead"] = ""
	if cur != "" and String(run_of(s, cur).get("state", "")) == "lead":
		if family_of(cur) != "" or run_of(s, cur).has("grew") or bool(run_of(s, cur).get("called", false)) or _grown(snap, s, cur, d).is_empty() and not line_ids().any(func(l: String) -> bool: return run_of(s, l).is_empty() and _may_come(snap, s, l, d) and not _grown(snap, s, l, d).is_empty()):
			return
		runs(s).erase(cur)               # nobody has spoken to him of it yet: what he has done himself goes first, and this one waits its turn
	sl["lead"] = ""
	if active_count(s) >= MAX_ACTIVE or d < int(sl.get("next_lead_day", -1)):
		return
	if held(s):
		return
	var due := season_due(snap, s, d) if not rest_week(s, d) else {}      # (a week after a great line even a small matter waits; beside one that is open it may come)
	if not due.is_empty():
		runs(s).erase(String(due["line"]))       # it came once, sixty days ago or more, with others
		_begin_run(snap, s, String(due["line"]), d, due["cause"])
		sl["lead"] = String(due["line"])
		for o: Dictionary in sl.get("own", []):
			if ((due["cause"] as Dictionary).get("own", {}) as Dictionary).get("key", "") == o["key"]:
				o["used"] = true
		return
	var why := {}
	var best := ""
	var best_p := 1 << 30
	var at_rest := rests(s, d)
	for lid: String in line_ids():
		if at_rest and _grown(snap, s, lid, d).is_empty():
			continue
		if not run_of(s, lid).is_empty() or beside(lid) or family_of(lid) != "" or lid in (_passed.get(s, []) as Array):
			continue
		if not _may_come(snap, s, lid, d):
			continue
		var of_his := not _grown(snap, s, lid, d).is_empty()
		var may := may_begin(snap, s, line(lid), d)
		if may.is_empty() and of_his:
			may = {"id": ""}                     # it comes of what he did himself, and needs no other cause
		if may.is_empty():
			continue
		var p := int((line(lid).get("lead", {}) as Dictionary).get("priority", 50)) - (1000 if of_his else 0)
		if p < best_p:
			best_p = p
			best = lid
			why = may
	if best == "" and not (_passed.get(s, []) as Array).is_empty():
		_passed.erase(s)                 # all have been named: the first of them comes round again
		_offer_lead(snap, s, d)
		return
	if best == "":
		return
	var grew := _grown(snap, s, best, d)
	_begin_run(snap, s, best, d, why)
	sl["lead"] = best
	if not grew.is_empty():
		run_of(s, best)["grew"] = grew


static var planted_no_rest := false       # tests: as it was, the next great line came two days after any other
var _asking := false                      # he has just asked for work himself: then nothing is held back for a rest


## Does the town leave him in peace with great matters: while one is his, and for a week after one has ended? (What grows out of something he
## did himself comes all the same, and so does whatever he asks for. A small one of his own past is no great matter.)
func rests(s: int, d: int) -> bool:
	if _asking or planted_no_rest:
		return false
	for run: Dictionary in runs(s).values():
		var lid := String(run.get("line", ""))
		if _great(lid) and String(run.get("state", "")) == "active":
			return true
	return rest_week(s, d)


## The week after a great line has ended.
func rest_week(s: int, d: int) -> bool:
	return not _asking and not planted_no_rest and runs(s).values().any(func(run: Dictionary) -> bool:
		return _great(String(run.get("line", ""))) and String(run.get("state", "")) == "done" and d - int(run.get("ended", -1000)) < REST_DAYS)


## A great line, which has the town's peace before and after it: not the world's own story, not one of his own past, and none of the small
## matters of the second month ("season").
static func _great(lid: String) -> bool:
	return not beside(lid) and family_of(lid) == "" and int(line(lid).get("scale", 1)) >= 1


func _may_come(snap: Dictionary, s: int, lid: String, d: int) -> bool:
	var at := d * TICKS_PER_DAY + posmod(now_min, TICKS_PER_DAY) if now_min >= 0 else -1
	return requires_met(snap, line(lid)) and not hushed(s, lid, at) and not beside(lid)


## The small matter he ended himself that line `lid` comes of ("lead": "grows": [{of, ends, say}]), the latest one: {n, there, whom}; {} for
## none. `snap["done"]` (ValleyStories.done_by): slot -> [{of: "plea:threat", end, day, there, whom}].
func _grown(snap: Dictionary, s: int, lid: String, d: int) -> Dictionary:
	var out := {}
	var newest := -1
	var rows: Array = (line(lid).get("lead", {}) as Dictionary).get("grows", [])
	for done: Dictionary in ((snap.get("done", {}) as Dictionary).get(s, []) as Array if not planted_by_list else []):
		var since := d - int(done["day"])
		if since < 0 or since > GROWN_DAYS or int(done["day"]) <= newest:
			continue
		for n in rows.size():
			if String(rows[n]["of"]) == String(done["of"]) and (not rows[n].has("ends") or String(done["end"]) in (rows[n]["ends"] as Array)):
				newest = int(done["day"])
				out = {"n": n, "there": String(done["there"]), "whom": String(done["whom"])}
				break
	return out


## Why him: what the one who asks says of the small matter before anything else. "" for a line that came by itself, and after the first meeting.
func why_him(s: int, run: Dictionary) -> String:
	var g: Dictionary = run.get("grew", {})
	var rows: Array = (line(String(run.get("line", ""))).get("lead", {}) as Dictionary).get("grows", [])
	if g.is_empty() or int(g["n"]) >= rows.size() or String(run.get("stage", "")) != String(line(String(run["line"])).get("start", "")):
		return ""
	return fmt(s, run, String(rows[int(g["n"])]["say"]), {"there": g["there"], "whom": g["whom"]})


func _begin_run(snap: Dictionary, s: int, best: String, d: int, cause: Dictionary = {}) -> void:
	var def := line(best)
	var cast := cast_line(snap, best, cause)
	var past: Dictionary = snap.get("past", {})
	var vars := {"past": String(past.get("preset", "")), "tie": String(past.get("tie", "")), "family": String(past.get("family", ""))}
	var run := {"line": best, "state": "lead", "stage": String(def["start"]), "cast": cast, "vars": vars, "started": d, "stage_day": d,
		"set": posmod(RealmRng.hash_string("%d:%s:set" % [seed_v, best]), maxi(1, (def.get("sets", []) as Array).size())),
		"clock_due": -1, "history": [], "ending": "", "notes": [], "world": _watch_state(snap, cast), "seen": d}
	if String(cause.get("id", "")) != "":
		run["cause"] = String(cause["id"])                # why it begins now, said by the one who asks (args {cause}; the card's first page)
		run["cause_text"] = StoryCauses.said(snap, cause)
		run["far"] = StoryCauses.far_name(snap, cause)     # {far}: where the others come from
	runs(s)[best] = run


# ------------------------------------------------------------------ stages

func stage_of(run: Dictionary) -> Dictionary:
	return (line(String(run.get("line", ""))).get("stages", {}) as Dictionary).get(String(run.get("stage", "")), {})


## The day this run's meeting is offered: its wait over, and for a stage whose hours are the market's ("hours": "market") the
## market day from then on. Missed, it is the next one's.
func due_day(run: Dictionary) -> int:
	var st := stage_of(run)
	var d := int(run.get("stage_day", 0)) + int(st.get("wait_days", 0))
	if int(st.get("from_taken", 0)) > 0 and not (run.get("history", []) as Array).is_empty():      # a day that was named when he took it up ("on the third dusk")
		d = maxi(d, int(run["history"][0][0]) + int(st["from_taken"]))
	var sp := span(String(st.get("hours", "")))
	if not bool(sp.get("market_day", false)):
		return d
	d = maxi(d, day)
	if d == day and hour() >= float(sp.get("to", 24.0)):
		d += 1
	return d + posmod(market_at - d, market_every)


## Is this run's current meeting offered today? (active or lead, and its wait is over)
func ready(run: Dictionary) -> bool:
	if not (String(run.get("state", "")) in ["lead", "active"]):
		return false
	var st := stage_of(run)
	if st.is_empty():
		return false
	if day < due_day(run):
		return false
	return minutes_to_hours(st) == 0


## The work he has said he will do with his own hands (a choice's `hands`): it with {choice, done}, {} for none. The stage waits for it;
## when the world moves the line on meanwhile, the work is over.
static func hands_of(run: Dictionary) -> Dictionary:
	var h: Dictionary = run.get("hands", {})
	if h.is_empty() or String(run.get("state", "")) != "active" or String(h["stage"]) != String(run.get("stage", "")):
		return {}
	for c: Dictionary in ((line(String(run["line"])).get("stages", {}) as Dictionary).get(String(run["stage"]), {}) as Dictionary).get("choices", []):
		if String(c.get("id", "")) == String(h["choice"]) and c.has("hands"):
			return (c["hands"] as Dictionary).merged({"choice": String(h["choice"]), "done": int(h["done"])})
	return {}


## Where the run has him go next: to its work, else to its meeting.
func next_at(run: Dictionary) -> String:
	return String(hands_of(run).get("at", stage_of(run).get("at", "")))


## One piece of that work done: {say, over: what the choice came to (as choose), {} before the last piece}. {} when there is none.
func lend_a_hand(s: int, line_id: String) -> Dictionary:
	var run := run_of(s, line_id)
	var h := hands_of(run)
	if h.is_empty():
		return {}
	var n := int(h["done"])
	(run["hands"] as Dictionary)["done"] = n + 1
	var out := {"say": fmt(s, run, String((h["steps"] as Array)[n])), "over": {}}
	if n + 1 >= int(h["n"]):
		out["over"] = choose(s, line_id, String(h["choice"]), {"hands_done": true})
	return out


## Game minutes until a run's meeting is offered (its days, then its hours; a day meeting: from the hour he would be there,
## MEET_HOUR), 0 when it is now. What "along" passes.
func minutes_to_meeting(run: Dictionary) -> int:
	if now_min < 0 or ready(run):
		return 0
	var st := stage_of(run)
	var from := MEET_HOUR if String(st.get("hours", "")) == "" else float(span(String(st["hours"])).get("from", MEET_HOUR)) + 0.25
	var d := due_day(run)
	return maxi(d * TICKS_PER_DAY + int(from * 60.0) - now_min, minutes_to_hours(st))


## The meetings offered to a slot today: [{line, stage, at, who: cast entry, lead}] (one lead at most).
func meetings(s: int) -> Array:
	var out: Array = []
	var ids: Array = runs(s).keys()
	ids.sort()
	# what he has agreed to comes first: two at one place share it, and a new asker must not stand before the one he is to meet
	ids = ids.filter(func(l: String) -> bool: return String(runs(s)[l].get("state", "")) != "lead") + ids.filter(func(l: String) -> bool: return String(runs(s)[l].get("state", "")) == "lead")
	for lid: String in ids:
		var run: Dictionary = runs(s)[lid]
		if not ready(run):
			continue
		if String(run["state"]) == "lead" and beside(lid):
			continue                         # it hangs on the board: he meets them when he has taken it down
		if String(run["state"]) == "lead" and hushed(s, lid):
			continue
		var st := stage_of(run)
		out.append({"line": lid, "stage": String(run["stage"]), "at": String(st.get("at", "")), "who": (run["cast"] as Dictionary).get(String(st.get("who", "")), {}),
			"role": String(st.get("who", "")), "lead": String(run["state"]) == "lead"})
	# a word about something that is over never takes the place of a meeting he has agreed to, but goes before one who only asks for
	# him: that one stands there until he has an answer, and behind him nobody ever came to say the word
	var agreed := out.filter(func(m: Dictionary) -> bool: return not bool(m["lead"]))
	var asks := out.filter(func(m: Dictionary) -> bool: return bool(m["lead"]))
	for lid: String in ids:
		var run: Dictionary = runs(s)[lid]
		if word_waiting(run) != "":
			var af := after_of(run, word_waiting(run))
			agreed.append({"line": lid, "stage": String(run["stage"]), "at": String(af.get("at", "")), "who": (run["cast"] as Dictionary).get(String(af.get("who", "")), {}),
				"role": String(af.get("who", "")), "lead": false, "after": true})
	return agreed + asks


## How long the people of an ended line are still met about the town, and how many of them stand about at one time.
const ABOUT_DAYS := 60
const ABOUT_MAX := 2
static var planted_only_at_marks := false      # tests: as it was, the king and his hand stood where the line wanted them and nowhere else
var _dead := {}                                 # persons of a cast who are no more, by id (advance; not saved)


## The people of his open lines, and of those that ended not long ago, who are about the town at this hour on business of their own
## (a role's "about" rows: at, from, to, every so many days; `after` a step he has been at, `until` one, or after an `end`):
## [{line, role, at, who, say}]. Never one whom a meeting waits for, and never at a meeting's place.
func about(s: int) -> Array:
	var out: Array = []
	if now_min < 0 or planted_only_at_marks or held(s):
		return out
	var busy := {}
	for m: Dictionary in meetings(s):
		busy[String(m["at"])] = true
		busy["who:" + String((m["who"] as Dictionary).get("name", ""))] = true
	var ids: Array = runs(s).keys()
	ids.sort()
	for lid: String in ids:
		var run: Dictionary = runs(s)[lid]
		var over := String(run.get("state", "")) == "done"
		if not over and String(run.get("state", "")) != "active" or over and day - int(run.get("ended", -1000)) > ABOUT_DAYS:
			continue
		var been := (run.get("history", []) as Array).map(func(h: Array) -> String: return String(h[1]))
		var roles: Dictionary = line(lid).get("roles", {})
		for r: String in roles:
			var who: Dictionary = (run["cast"] as Dictionary).get(r, {})
			if who.is_empty() or busy.has("who:" + String(who.get("name", ""))) or String(who.get("kind", "")) == "person" and _dead.has(int(who.get("ref", 0))):
				continue
			for row: Dictionary in (roles[r] as Dictionary).get("about", []):
				if String(row.get("end", "")) != (String(run.get("ending", "")) if over else ""):
					continue
				if row.has("after") and not been.has(row["after"]) or row.has("until") and (been.has(row["until"]) or String(run["stage"]) == String(row["until"])):
					continue
				# whose day it is goes by role too, so that not all of them come on the same one
				if posmod(day + hash(r) % 7, int(row["every"])) == 0 and hour() >= float(row["from"]) and hour() < float(row["to"]) and not busy.has(String(row["at"])):
					busy[String(row["at"])] = true
					out.append({"line": lid, "role": r, "at": String(row["at"]), "who": who, "say": fmt(s, run, String(row["say"])), "about": true})
				break
			if out.size() >= ABOUT_MAX:
				return out
	return out


func _enter(s: int, run: Dictionary, sid: String, d: int) -> void:
	run["stage"] = sid
	run["stage_day"] = d
	var st := stage_of(run)
	if st.has("along") and st.has("hours") and int(st.get("wait_days", 0)) > 0 and now_min >= 0 and now_min / TICKS_PER_DAY == d and hour() < NIGHT_ENDS:
		run["stage_day"] = d - 1             # agreed in the small hours: "tomorrow" is the morning he is waiting for, not the one after it
	var clock: Dictionary = st.get("clock", {})
	run["clock_due"] = due_day(run) + int(clock.get("days", 0)) if not clock.is_empty() else -1
	if int(clock.get("from_taken", 0)) > 0 and not (run.get("history", []) as Array).is_empty():
		run["clock_due"] = maxi(due_day(run), int(run["history"][0][0]) + int(clock["from_taken"]))      # the day that was named, however long he was under way
	if bool(st.get("halt", false)) and int(st.get("wait_days", 0)) == 0 and now_min >= 0 and hour() >= float(span(String(st.get("hours", ""))).get("to", 24.0)):
		run["clock_due"] = int(run["clock_due"]) + 1          # its evening is over for today: the next one is still his


func _go(s: int, run: Dictionary, target: String, d: int) -> void:
	run.erase("hands")
	var h: Array = run.get("history", [])
	run["from"] = "%s/%s" % [h.back()[1], h.back()[2]] if not h.is_empty() else ""      # _hist wrote it just before
	if target.begins_with("end:"):
		var en := target.substr(4)
		if en in BUILTIN_ENDS:
			_close(s, run, en, d, true)
		else:
			_finish(s, run, en, d)
	else:
		_enter(s, run, target, d)


func _hist(run: Dictionary, d: int, stage: String, choice: String) -> void:
	var h: Array = run["history"]
	h.append([d, stage, choice])
	if h.size() > MAX_HISTORY:
		h.remove_at(0)


func _note(_s: int, run: Dictionary, d: int, text: String) -> void:
	if text == "":
		return
	var n: Array = run["notes"]
	n.append({"day": d, "text": text})
	if n.size() > MAX_NOTES:
		n.remove_at(0)


## Effects a clock or the world fired while the player was elsewhere: the provider drains and applies them.
func _queue(s: int, run: Dictionary, effects: Variant, d: int) -> void:
	if not (effects is Array) or (effects as Array).is_empty():
		return
	var world := _apply_pure(s, run, effects)
	if not world.is_empty():
		(_slot(s)["outbox"] as Array).append({"line": String(run["line"]), "day": d, "effects": world, "cast": (run["cast"] as Dictionary).duplicate(true)})


func drain(s: int) -> Array:
	var out: Array = (_slot(s)["outbox"] as Array).duplicate(true)
	(_slot(s)["outbox"] as Array).clear()
	return out


## Applies the effects this model owns and returns the rest (with their role resolved to a cast entry).
func _apply_pure(s: int, run: Dictionary, effects: Array) -> Array:
	var out: Array = []
	var lid := String(run.get("line", ""))
	for ef_v: Variant in effects:
		var ef: Dictionary = (ef_v as Dictionary).duplicate(true)
		match String(ef.get("do", "")):
			"mark":
				marks[String(ef.get("key", lid))] = ef.get("value", true)
			"mood":
				mood = clampi(mood + int(ef.get("by", 0)), -MOOD_CAP, MOOD_CAP)
			"price" when ef.has("good"):
				var g := String(ef["good"]).format(args_of(s, run))      # an id, not a word: fmt would write it large
				good_bp[g] = clampi(int(good_bp.get(g, 0)) + int(ef.get("by", 0)), -PRICE_CAP_BP, PRICE_CAP_BP)
			"price":
				price_bp = clampi(price_bp + int(ef.get("by", 0)), -PRICE_CAP_BP, PRICE_CAP_BP)
			"song":
				songs.push_front({"line": lid, "text": fmt(s, run, String(ef.get("text", ""))), "day": day})
				if songs.size() > MAX_SONGS:
					songs.resize(MAX_SONGS)
			"renown":
				_slot(s)["renown"] = int(_slot(s)["renown"]) + int(ef.get("by", 0))
			"var":
				(run["vars"] as Dictionary).merge(ef.get("set", {}), true)
				for k: String in (ef.get("add", {}) as Dictionary).keys():   # a counter: fragments found, men raised
					(run["vars"] as Dictionary)[k] = int((run["vars"] as Dictionary).get(k, 0)) + int(ef["add"][k])
			_:
				for k: String in ["on", "role"]:
					if ef.has(k):
						ef["cast"] = ((run.get("cast", {}) as Dictionary).get(String(ef[k]), {}) as Dictionary).duplicate()
				for k: String in ["text", "short"]:
					if ef.has(k):
						ef[k] = fmt(s, run, String(ef[k]))
				out.append(ef)
	return out


func _close(s: int, run: Dictionary, how: String, d: int, by_player: bool) -> void:
	run["state"] = how
	run["ending"] = how
	run["clock_due"] = -1
	run["ended"] = d
	var sl := _slot(s)
	if String(sl.get("lead", "")) == String(run["line"]):
		sl["lead"] = ""
	if not beside(String(run["line"])):
		sl["next_lead_day"] = d + LEAD_GAP_DAYS
	if by_player:
		_hist(run, d, String(run["stage"]), how)


## The line ends in one of its endings: the ending's effects (marks, mood, songs, and the world effects queued for
## the provider), the shared record, and the next lead after a pause.
func _finish(s: int, run: Dictionary, en: String, d: int) -> void:
	var def := line(String(run["line"]))
	var e: Dictionary = (def.get("endings", {}) as Dictionary).get(en, {})
	run["state"] = "done"
	run["ending"] = en
	run["clock_due"] = -1
	run["ended"] = d
	_queue(s, run, e.get("effects", []), d)
	var nm := {}
	for r: String in (run["cast"] as Dictionary).keys():
		nm[r] = String(((run["cast"] as Dictionary)[r] as Dictionary).get("name", ""))
	endings.push_front({"line": String(run["line"]), "ending": en, "day": d, "slot": s, "names": nm, "set": int(run.get("set", 0))})
	if endings.size() > MAX_ENDINGS:
		endings.resize(MAX_ENDINGS)
	marks["%s.ending" % String(run["line"])] = en
	var sl := _slot(s)
	if not beside(String(run["line"])):
		sl["next_lead_day"] = d + LEAD_GAP_DAYS
	if String(sl.get("lead", "")) == String(run["line"]):
		sl["lead"] = ""


# ------------------------------------------------------------------ choices

## Does the slot meet a choice's needs? Returns "" or the reason key (purse, var, alive, dead, renown, mark).
func unmet(s: int, run: Dictionary, c: Dictionary, ctx: Dictionary) -> String:
	var cost := int(c.get("cost", 0))
	if cost > 0 and int(ctx.get("purse", 0)) < cost:  # theme-lint: ok (story data keys, Chronicle role tokens and the UI skin id, not words shown)
		return "purse"  # theme-lint: ok (story data keys, Chronicle role tokens and the UI skin id, not words shown)
	var needs: Dictionary = c.get("needs", {})
	var vars: Dictionary = run.get("vars", {})
	for k: String in (needs.get("var", {}) as Dictionary).keys():
		if vars.get(k, null) != (needs["var"] as Dictionary)[k]:
			return "var"
	for k: String in (needs.get("var_min", {}) as Dictionary).keys():
		if int(vars.get(k, 0)) < int((needs["var_min"] as Dictionary)[k]):
			return "var"
	for k: String in (needs.get("not_var", {}) as Dictionary).keys():
		if vars.get(k, null) == (needs["not_var"] as Dictionary)[k]:
			return "var"
	if needs.has("renown") and int(_slot(s).get("renown", 0)) < int(needs["renown"]):
		return "renown"
	for k: String in (needs.get("mark", {}) as Dictionary).keys():
		if marks.get(k, null) != (needs["mark"] as Dictionary)[k]:
			return "mark"
	if needs.has("purse") and int(ctx.get("purse", 0)) < int(needs["purse"]):  # theme-lint: ok (story data keys, Chronicle role tokens and the UI skin id, not words shown)
		return "purse"  # theme-lint: ok (story data keys, Chronicle role tokens and the UI skin id, not words shown)
	return ""


## The choices a slot sees at the run's current stage: [{id, text, hint, enabled, why, cost}] (hidden ones left out).
func choices_of(s: int, run: Dictionary, ctx: Dictionary) -> Array:
	var out: Array = []
	for c_v: Variant in stage_of(run).get("choices", []):
		var c: Dictionary = c_v
		var why := unmet(s, run, c, ctx)
		if why != "" and bool(c.get("hidden", false)) and why != "purse":  # theme-lint: ok (story data keys, Chronicle role tokens and the UI skin id, not words shown)
			continue
		var cost := int(c.get("cost", 0))
		var hint := fmt(s, run, String(c.get("hint", "")), {"cost": cost})
		if cost > 0:
			hint = (hint + " " if hint != "" else "") + word("costs", {"cost": cost})
		if c.has("check"):
			hint = (hint + " " if hint != "" else "") + word("odds", {"odds": "%d%%" % int(round(odds(run, c["check"]) * 100.0))})
		out.append({"id": String(c["id"]), "text": fmt(s, run, String(c.get("text", "")), {"cost": cost}), "hint": hint,
			"enabled": why == "", "why": why, "cost": cost, "harm": harms(c)})
	return out


## Whether a choice is a crime or a cruelty: the writer says so (`harm`), or its own deed is a harmful one.
static func harms(c: Dictionary) -> bool:
	if bool(c.get("harm", false)):
		return true
	for ef: Variant in (c.get("effects", []) as Array):
		if ef is Dictionary and String((ef as Dictionary).get("do", "")) == "deed" and DeedJudge.is_harmful(StringName(String((ef as Dictionary).get("kind", "")).capitalize())):
			return true
	return false


## The odds of a check: base + per-var weights, clamped 0.05..0.95.
func odds(run: Dictionary, chk: Dictionary) -> float:
	var p := float(chk.get("base", 0.5))
	var vars: Dictionary = run.get("vars", {})
	for k: String in (chk.get("vars", {}) as Dictionary).keys():
		p += float((chk["vars"] as Dictionary)[k]) * float(vars.get(k, 0))
	return clampf(p, 0.05, 0.95)


## The player takes a choice at a run's current stage. ctx: {purse}. Returns {ok, why, text, effects (for the
## provider to apply, cost first), next, ending, fight}. A choice the stage does not offer, a run not ready, or an
## unmet need is refused and changes nothing.
func choose(s: int, line_id: String, choice_id: String, ctx: Dictionary = {}) -> Dictionary:
	var run := run_of(s, line_id)
	var by_hand := bool(ctx.get("hands_done", false)) and not hands_of(run).is_empty()      # the last piece may fall after the hour he agreed to it in
	if run.is_empty() or not (ready(run) or by_hand):
		return {"ok": false, "why": "not_ready"}
	var c := {}
	for c_v: Variant in stage_of(run).get("choices", []):
		if String((c_v as Dictionary).get("id", "")) == choice_id:
			c = c_v
	if c.is_empty():
		return {"ok": false, "why": "bad_choice"}
	var why := unmet(s, run, c, ctx)
	if why != "":
		return {"ok": false, "why": why}
	var d := day
	var stage_id := String(run["stage"])
	var lead := String(run["state"]) == "lead"
	var target := String(c.get("next", ""))
	var res := {"ok": true, "why": "", "line": line_id, "stage": stage_id, "choice": choice_id, "effects": [], "fight": {}}
	if lead and target != "end:refused" and not bool(c.get("stay", false)):
		run["state"] = "active"
		run["started"] = d
		var sl := _slot(s)
		if String(sl.get("lead", "")) == line_id:
			sl["lead"] = ""
		if not beside(line_id):
			sl["next_lead_day"] = d + LEAD_GAP_DAYS
	if c.has("hands") and bool(ctx.get("by_hand", false)):          # said, and now to be done (without the word, as for the bots, it passes on the card)
		if String(hands_of(run).get("choice", "")) != choice_id:     # said twice, it is not begun twice
			run["hands"] = {"stage": stage_id, "choice": choice_id, "done": 0}
		return res.merged({"hands": true, "text": fmt(s, run, String((c["hands"] as Dictionary)["begin"])), "next": "", "state": String(run["state"]), "ending": ""})
	if c.has("check"):
		var chk: Dictionary = c["check"]
		var p := odds(run, chk)
		var h := RealmRng.hash_string("%s:%s:%s" % [line_id, stage_id, choice_id]) & 0x7fffffff
		var won := RealmRng.draw_chance(seed_v, h, RealmRng.STREAM_QST_TWIST, d, s, p)
		if ctx.has("force_check"):        # bots and tests only: play a chosen side of the draw
			won = bool(ctx["force_check"])
		target = String(chk["win"] if won else chk["lose"])
		res["won"] = won
		res["odds"] = p
	if c.has("fight"):
		var f: Dictionary = (c["fight"] as Dictionary).duplicate(true)
		f["cast"] = ((run["cast"] as Dictionary).get(String(f.get("role", "")), {}) as Dictionary).duplicate()
		run["fight"] = {"choice": choice_id, "stage": stage_id, "win": String(f["win"]), "lose": String(f["lose"])}
		res["fight"] = f
		target = ""
	var effs: Array = []
	if int(c.get("cost", 0)) > 0:
		effs.append({"do": "purse", "by": -int(c["cost"])})  # theme-lint: ok (story data keys, Chronicle role tokens and the UI skin id, not words shown)
	effs.append_array(c.get("effects", []))
	(run["vars"] as Dictionary).merge(c.get("set", {}), true)
	res["effects"] = _apply_pure(s, run, effs)
	res["text"] = fmt(s, run, String(c.get("result", "")), {"cost": int(c.get("cost", 0))})
	if c.has("check"):                    # which way it went is said there and then
		var fell := fmt(s, run, String((c["check"] as Dictionary).get("won" if bool(res["won"]) else "lost", "")))
		res["text"] = " ".join([String(res["text"]), fell].filter(func(x: String) -> bool: return x != ""))
	_hist(run, d, stage_id, choice_id)
	if target != "" and not bool(c.get("stay", false)):
		_go(s, run, target, d)
	res["next"] = target
	res["state"] = String(run["state"])
	res["ending"] = String(run.get("ending", ""))
	if String(run["state"]) == "done":
		res["effects"].append_array(drain_line(s, line_id))
	return res


## The fight a choice started was won or lost: the run moves on.
func fight_over(s: int, line_id: String, won: bool) -> Dictionary:
	var run := run_of(s, line_id)
	var f: Dictionary = run.get("fight", {})
	if run.is_empty() or f.is_empty():
		return {"ok": false, "why": "no_fight"}
	run.erase("fight")
	_hist(run, day, String(f["stage"]), "won" if won else "lost")
	var said := ""                                # the writer's own word for how it went: why he was let live, what the other did then
	for c: Dictionary in (stage_of(run).get("choices", []) as Array if String(run["stage"]) == String(f["stage"]) else []):
		if String(c["id"]) == String(f["choice"]):
			said = fmt(s, run, String((c.get("fight", {}) as Dictionary).get("won" if won else "lost", "")))
	if said == "" or planted_mute_fight:
		said = word("fight.won" if won else "fight.lost")
	_note(s, run, day, said)
	_go(s, run, String(f["win"] if won else f["lose"]), day)
	if String(run["state"]) == "done":
		run["untold"] = 1                        # no card was open as the last blow fell: how it ended is told to him once
	var effs := drain_line(s, line_id) if String(run["state"]) == "done" else []
	return {"ok": true, "won": won, "text": said, "state": String(run["state"]), "ending": String(run.get("ending", "")), "effects": effs}


## Takes the queued world effects of one line out of the outbox (an ending reached by a choice is applied at once).
func drain_line(s: int, line_id: String) -> Array:
	var keep: Array = []
	var out: Array = []
	for o: Dictionary in (_slot(s)["outbox"] as Array):
		if String(o.get("line", "")) == line_id:
			out.append_array(o.get("effects", []))
		else:
			keep.append(o)
	_slot(s)["outbox"] = keep
	return out


## The player puts a line down (the journal's "leave this"): it closes as "left"; nothing nags.
func leave(s: int, line_id: String) -> Dictionary:
	var run := run_of(s, line_id)
	if run.is_empty() or not (String(run.get("state", "")) in ["lead", "active"]):
		return {"ok": false, "why": "not_open"}
	_close(s, run, "refused" if String(run["state"]) == "lead" else "left", day, true)
	return {"ok": true, "state": String(run["state"])}


# ------------------------------------------------------------------ the town's own matter: the board and the talk

## The leads and open lines of a slot that hang on the notice board (lead.notice): [{line, title, offer, objective, days, taken}].
func board(s: int) -> Array:
	var out: Array = []
	var ids: Array = runs(s).keys()
	ids.sort()
	for lid: String in ids:
		var run: Dictionary = runs(s)[lid]
		var lead: Dictionary = line(lid).get("lead", {})
		var nt: Dictionary = lead.get("notice", {})
		if nt.is_empty() or not (String(run.get("state", "")) in ["lead", "active"]):
			continue
		out.append({"line": lid, "title": fmt(s, run, String(nt["title"])), "offer": fmt(s, run, String(nt["text"] if _untouched(run) else why_of(run))), "objective": fmt(s, run, String(nt["objective"])),
			"matter": fmt(s, run, String(nt.get("matter", ""))) if _untouched(run) else "", "days": maxi(0, days_open(run)), "taken": String(run["state"]) == "active"})
	return out


## The days this line still waits for the player: the stage's own clock, or before the first meeting the day it settles without
## him (lead.settles); -1 where nothing presses.
func days_open(run: Dictionary) -> int:
	var by := int(run.get("clock_due", -1))
	var alone := int(((line(String(run["line"])).get("lead", {}) as Dictionary).get("settles", {}) as Dictionary).get("days", 0)) if _untouched(run) else 0
	if alone > 0:
		var gone := int(run.get("started", day)) + alone
		by = mini(by, gone) if by >= 0 else gone
	return maxi(0, by - day) if by >= 0 else -1


## A lead, or a line taken off the board whose first meeting has not been had yet.
static func _untouched(run: Dictionary) -> bool:
	return String(run.get("state", "")) == "lead" or (String(run.get("state", "")) == "active" and String(run.get("stage", "")) == String(line(String(run["line"])).get("start", "")))


## Has he himself had a say in it? What a clock did, or the town settled after his "not today", is none of his journal's.
static func answered(run: Dictionary) -> bool:
	var stages: Dictionary = line(String(run.get("line", ""))).get("stages", {})
	return (run.get("history", []) as Array).any(func(h: Array) -> bool:
		return ((stages.get(String(h[1]), {}) as Dictionary).get("choices", []) as Array).any(func(c: Dictionary) -> bool: return String(c["id"]) == String(h[2]) and not bool(c.get("stay", false))))


## The player takes a posted lead off the board: the line is open and its first meeting still to come. False when none waits.
func take_up(s: int, line_id: String) -> bool:
	var run := run_of(s, line_id)
	if String(run.get("state", "")) != "lead" or ((line(line_id).get("lead", {}) as Dictionary).get("notice", {}) as Dictionary).is_empty():
		return false
	run["state"] = "active"
	run["started"] = day
	var sl := _slot(s)
	if String(sl.get("lead", "")) == line_id:
		sl["lead"] = ""
	if not beside(line_id):
		sl["next_lead_day"] = day + LEAD_GAP_DAYS
	_hist(run, day, String(run["stage"]), "board")
	_enter(s, run, String(run["stage"]), day)
	return true


## What the whole town knows of a matter of its own (a line with "town_talk"): {quarrel: open | settled, quarrel_a, quarrel_b,
## quarrel_over, quarrel_end}, the first slot's that has one; {} without one, and TALK_DAYS after it was settled.
func town_facts() -> Dictionary:
	var slot_ids: Array = slots.keys()
	slot_ids.sort()
	for s_v: Variant in slot_ids:
		for lid: String in line_ids():
			var run: Dictionary = (((slots[s_v] as Dictionary)["runs"]) as Dictionary).get(lid, {})
			if run.is_empty() or not bool(line(lid).get("town_talk", false)):
				continue
			var st := String(run.get("state", ""))
			var open := st in ["lead", "active"]
			if not open and (st != "done" or day - int(run.get("ended", day)) > TALK_DAYS):
				continue
			var a := args_of(int(s_v), run)
			return {"quarrel": "open" if open else "settled", "quarrel_a": String(a.get("guild_a", "")), "quarrel_b": String(a.get("guild_b", "")),  # theme-lint: ok (a rule's level or an id of the story data, not a word shown)
				"quarrel_over": String(a.get("matter", "")), "quarrel_end": "" if open else String(run.get("ending", ""))}
	return {}


# ------------------------------------------------------------------ the journal

## One entry per line the slot has met: {line, title, who, where, why, state, stage, clock_days, ending, ending_text,
## notes}. Who and where are the current meeting's; why is the stage's journal line.
func journal(s: int) -> Array:
	var out: Array = []
	var ids: Array = runs(s).keys()
	ids.sort()
	for lid: String in ids:
		var run: Dictionary = runs(s)[lid]
		var def := line(lid)
		if String(run["state"]) == "lead" and beside(lid):
			continue                         # on the board, and nowhere else yet
		if def.is_empty():
			if String(run["state"]) == "active":
				out.append({"line": lid, "title": lid, "state": "asleep", "stage": String(run["stage"]), "who": "", "where": "", "why": word("asleep"), "clock_days": -1})
			continue
		var st := stage_of(run)
		var who: Dictionary = (run["cast"] as Dictionary).get(String(st.get("who", "")), {})
		var e := {"line": lid, "title": String(def.get("title", lid)), "state": String(run["state"]), "stage": String(run["stage"]),
			"act": int(st.get("act", 1)), "who": String(who.get("name", "")), "where": where_of(st), "hours": String(st.get("hours", "")),
			"cause_text": String(run.get("cause_text", "")),      # why it began when it did: the journal page's first line
			"word_from": StoryWishes.word_from(run),              # over, and somebody has a word for him: {name, where, sid, pos}
			"task": task_of(s, run), "spot": spot_of(st, maxi(0, due_day(run) - day)),
			"why": fmt(s, run, why_of(run)), "clock_days": days_open(run),
			"scale": int(def.get("scale", 1)), "sent": String(run.get("from", "")) == "adapt" or String(run.get("from", "")).ends_with("/clock"),
			"waiting_days": maxi(0, due_day(run) - day), "ending": String(run.get("ending", "")), "notes": (run.get("notes", []) as Array).duplicate(true)}
		var work := hands_of(run)
		if not work.is_empty():                                  # his own work is what comes next
			e["task"] = word("hands_why", {"why": fmt(s, run, String(work["why"])), "done": int(work["done"]), "all": int(work["n"])})
			e["where"] = where_name(String(work["at"]))
			e["spot"] = spot_of({"at": work["at"]})
		var en: Dictionary = (def.get("endings", {}) as Dictionary).get(String(run.get("ending", "")), {})
		if not en.is_empty():
			e["ending_title"] = fmt(s, run, String(en.get("title", "")))
			e["ending_text"] = fmt(s, run, String(en.get("text", "")))
		out.append(e)
	return out


## The law an ending has laid on the realm ("decree": {"law", "in_name_of", "reason"}), the newest: {tag, ruler, reason}; {} for none. RealmLawBook
## asks, and keeps it as long as that ruler rules.
func decree() -> Dictionary:
	for e: Dictionary in endings:
		var dc: Dictionary = ((line(String(e["line"])).get("endings", {}) as Dictionary).get(String(e["ending"]), {}) as Dictionary).get("decree", {})
		if not dc.is_empty():
			var a := {"home": String(names.get("home", "")), "realm": String(names.get("realm", ""))}
			a.merge(e.get("names", {}), true)
			return {"tag": String(dc["law"]), "ruler": String((e.get("names", {}) as Dictionary).get(String(dc["in_name_of"]), "")), "reason": begin_well(String(dc["reason"]), a).format(a)}
	return {}


## What the world looks like after the stories (the bots' "a year later" and the doc): marks, mood, price, songs.
func world_report() -> Dictionary:
	return {"marks": marks.duplicate(true), "mood": mood, "price_bp": price_bp, "good_bp": good_bp.duplicate(), "songs": songs.size(), "endings": endings.size()}


# ------------------------------------------------------------------ save (LAIR, mixed; docs/SAVES.md)

func save_chunk_tag() -> String:
	return "LAIR"


func save_chunk_scope() -> String:
	return "mixed"


func on_join_slot(slot_i: int, _person_id: int = 0, _tick: int = 0) -> void:
	_slot(slot_i)


func on_leave_slot(slot_i: int) -> void:
	slots.erase(slot_i)


func save_shared_dict() -> Dictionary:
	return RealmRng.encode_json_safe({"schema_version": SCHEMA_VERSION, "day": day, "seed": seed_v, "marks": marks.duplicate(true),
		"endings": endings.duplicate(true), "songs": songs.duplicate(true), "mood": mood, "price_bp": price_bp, "good_bp": good_bp.duplicate(), "names": names.duplicate(), "now_min": now_min}, false)


func load_shared_dict(d_in: Variant) -> Dictionary:
	var dec: Dictionary = RealmRng.decode_json_safe_checked(d_in) if d_in is Dictionary else {"ok": false}
	var d: Variant = dec["value"] if bool(dec.get("ok", false)) else (d_in if d_in is Dictionary else null)
	if not (d is Dictionary) or int((d as Dictionary).get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "LAIR.stories: bad schema"}
	var dd: Dictionary = d
	day = int(dd.get("day", -1))
	seed_v = int(dd.get("seed", 0))
	marks = (dd.get("marks", {}) as Dictionary).duplicate(true)
	endings = (dd.get("endings", []) as Array).duplicate(true)
	for e: Variant in endings:
		if e is Dictionary:
			(e as Dictionary)["day"] = int((e as Dictionary).get("day", 0))
			(e as Dictionary)["slot"] = int((e as Dictionary).get("slot", 0))
			if (e as Dictionary).has("set"):
				e["set"] = int(e["set"])
	songs = (dd.get("songs", []) as Array).duplicate(true)
	for sg: Variant in songs:
		if sg is Dictionary:
			(sg as Dictionary)["day"] = int((sg as Dictionary).get("day", 0))
	mood = clampi(int(dd.get("mood", 0)), -MOOD_CAP, MOOD_CAP)
	price_bp = clampi(int(dd.get("price_bp", 0)), -PRICE_CAP_BP, PRICE_CAP_BP)
	good_bp = {}
	for g: Variant in (dd.get("good_bp", {}) as Dictionary):         # absent in an older save: no good has a price of its own
		good_bp[String(g)] = clampi(int(dd["good_bp"][g]), -PRICE_CAP_BP, PRICE_CAP_BP)
	names = (dd.get("names", {}) as Dictionary).duplicate()
	now_min = int(dd.get("now_min", -1))
	return {"ok": true, "error": ""}


func to_dict(slot_i: int = -1) -> Dictionary:
	if slot_i < 0 or not slots.has(slot_i):
		return {}
	var sl: Dictionary = slots[slot_i]
	return RealmRng.encode_json_safe({"schema_version": SCHEMA_VERSION, "runs": (sl["runs"] as Dictionary).duplicate(true), "lead": String(sl["lead"]),
		"next_lead_day": int(sl["next_lead_day"]), "renown": int(sl["renown"]), "outbox": (sl["outbox"] as Array).duplicate(true), "you": String(sl.get("you", "")),
		"quiet_until": int(sl.get("quiet_until", -1)), "asked": bool(sl.get("asked", false)),
		"born": int(sl.get("born", LONG_AGO)), "people_then": int(sl.get("people_then", 0)), "met": (sl.get("met", {}) as Dictionary).duplicate(true), "own": (sl.get("own", []) as Array).duplicate(true), "wishes": (sl.get("wishes", {}) as Dictionary).duplicate(true),
		"year": (sl.get("year", {}) as Dictionary).duplicate(true)}, false)


const _RUN_INTS: Array[String] = ["started", "stage_day", "clock_due", "ended", "seen", "town_n", "town_day", "hook_n", "set", "untold", "without_him"]


func from_dict(slot_v: Variant, d_in: Variant = null) -> Dictionary:
	if not (slot_v is int):
		return {"ok": false, "error": "LAIR.stories needs a slot"}
	var s := int(slot_v)
	if not (d_in is Dictionary):
		return {"ok": false, "error": "LAIR[%d].stories is not a Dictionary" % s}
	if (d_in as Dictionary).is_empty():
		slots.erase(s)
		return {"ok": true, "error": ""}
	var dec: Dictionary = RealmRng.decode_json_safe_checked(d_in)
	var dd: Dictionary = dec["value"] if bool(dec.get("ok", false)) and dec["value"] is Dictionary else d_in
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "LAIR[%d].stories: bad schema" % s}
	var rs := {}
	for k: Variant in (dd.get("runs", {}) as Dictionary).keys():
		var r: Dictionary = ((dd["runs"] as Dictionary)[k] as Dictionary).duplicate(true)
		var lid := String(k)
		if not (String(r.get("state", "")) in RUN_STATES):
			return {"ok": false, "error": "LAIR[%d].stories: bad state for %s" % [s, lid]}
		var def := line(lid)
		if def.is_empty():
			return {"ok": false, "error": "LAIR[%d].stories: unknown line %s" % [s, lid]}
		if String(r.get("state", "")) in ["lead", "active"] and not (def.get("stages", {}) as Dictionary).has(String(r.get("stage", ""))):
			return {"ok": false, "error": "LAIR[%d].stories: unknown stage %s in %s" % [s, String(r.get("stage", "")), lid]}
		for f: String in _RUN_INTS:
			if r.has(f):
				r[f] = int(r[f])
		if r.get("grew") is Dictionary:
			r["grew"]["n"] = int((r["grew"] as Dictionary).get("n", 0))
		for role: Variant in (r.get("cast", {}) as Dictionary).keys():
			var ce: Dictionary = (r["cast"] as Dictionary)[role]
			ce["ref"] = int(ce.get("ref", 0))
		if r.has("hands"):
			r["hands"]["done"] = int(r["hands"]["done"])
		var w: Dictionary = r.get("world", {})
		for f: String in ["realm", "enemy", "ruler", "owner"]:
			if w.has(f):
				w[f] = int(w[f])
		var h: Array = []
		for e: Variant in r.get("history", []):
			var row: Array = e
			h.append([int(row[0]), String(row[1]), String(row[2])])
		r["history"] = h
		for n: Variant in r.get("notes", []):
			(n as Dictionary)["day"] = int((n as Dictionary).get("day", 0))
		rs[lid] = r
	var ob: Array = (dd.get("outbox", []) as Array).duplicate(true)
	for o: Variant in ob:
		(o as Dictionary)["day"] = int((o as Dictionary).get("day", 0))
	slots[s] = {"runs": rs, "lead": String(dd.get("lead", "")), "next_lead_day": int(dd.get("next_lead_day", -1)),
		"renown": int(dd.get("renown", 0)), "outbox": ob, "you": String(dd.get("you", "")),
		"quiet_until": int(dd.get("quiet_until", 0)), "asked": bool(dd.get("asked", false)),   # a save before the first-hour rule: no quiet
		"born": int(dd.get("born", LONG_AGO)), "people_then": int(dd.get("people_then", 0)), "met": {}, "own": [], "wishes": {}}      # and one before the second month waits for no day
	for k: String in (dd.get("met", {}) as Dictionary):
		slots[s]["met"][k] = [int(dd["met"][k][0]), int(dd["met"][k][1])]
	if not (dd.get("year", {}) as Dictionary).is_empty():                  # what of the town's own news he has been told (TownYear)
		slots[s]["year"] = {"told": (dd["year"].get("told", []) as Array).map(func(x: Variant) -> String: return str(x)), "day": int(dd["year"].get("day", -1))}
	for k: String in (dd.get("wishes", {}) as Dictionary):
		if k in StoryWishes.IDS:                                    # (one that is no longer offered is forgotten)
			slots[s]["wishes"][k] = (dd["wishes"][k] as Dictionary).duplicate(true)
			slots[s]["wishes"][k]["price"] = int(dd["wishes"][k]["price"])
			slots[s]["wishes"][k]["told_tick"] = int(dd["wishes"][k]["told_tick"])
	for o: Dictionary in dd.get("own", []):
		var row := o.duplicate()
		row["id"] = int(o["id"])
		row["day"] = int(o["day"])
		(slots[s]["own"] as Array).append(row)
	return {"ok": true, "error": ""}


## A digest of the whole state (determinism and save checks).
func digest() -> String:
	var ps: Dictionary = {}
	for s: Variant in slots.keys():
		ps[str(s)] = to_dict(int(s))
	return RealmRng.canonical_json({"w": save_shared_dict(), "s": ps}).sha256_text()
