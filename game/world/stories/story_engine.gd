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
## one lead offered at a time (LEAD_GAP_DAYS apart), history and songs capped, the shared mood and price terms clamped.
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
const TOWN_DAYS := 12            # so long after an ending the town has a word about it in its own talk (one a day, each once)
const MEET_HOUR := 9.0           # who goes along with a line's people is there at this hour, where the meeting keeps none
const HOOK_DAYS := 12           # so long after somebody has begun to ask for him the town talks of the trouble ("hook")
const LATER_DAYS := 360          # a year after an ending its "later" words are heard as talk
const LEAD_GAP_DAYS := 2         # after a lead is taken up or turned down the next waits this long
const MAX_HISTORY := 40          # choices kept per run
const MAX_NOTES := 6             # recent world notes per run (the card's "since we last spoke")
const MAX_ENDINGS := 64          # shared record of endings
const MAX_SONGS := 12
const MAX_CATCHUP_DAYS := 400
const MOOD_CAP := 30             # the town's story mood term stays within +-MOOD_CAP
const PRICE_CAP_BP := 2500       # the market's story price term stays within +-25%
const TALK_DAYS := 20            # how long the townsfolk speak of a settled matter of the town ("town_talk")
const STAGES_MIN := 8
const STAGES_MAX := 12
const ENDINGS_MIN := 3
const PACK_STAGES_MIN := 2       # a mod's story may be short (V177)
const BUILTIN_ENDS: Array[String] = ["refused", "left"]
const RUN_STATES: Array[String] = ["lead", "active", "done", "left", "refused"]
## Effects this model applies itself; every other kind is handed to the provider (purse, deed, kill, nudge,
## bounty, rumour, notice, proclaim, pin, plot, fight).
const PURE_EFFECTS: Array[String] = ["mark", "mood", "price", "song", "renown", "var"]
const WORLD_EFFECTS: Array[String] = ["purse", "deed", "kill", "nudge", "bounty", "rumour", "notice", "proclaim", "pin", "plot", "fight", "item", "seat", "standing", "expose"]  # theme-lint: ok (story data keys, Chronicle role tokens and the UI skin id, not words shown)
const WHEN_KINDS: Array[String] = ["dead", "town_fallen", "war", "peace", "ruler_changed"]
const BUILTIN_ARGS: Array[String] = ["home", "realm", "you", "days", "cost"]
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
	var zzt := Time.get_ticks_usec()
	var gs: Object = p_session.get(&"game_session") as Object if p_session != null else null
	zzt = LoadTrace.zz(zzt, "story_engine.gd register:104")
	if gs == null:
		return null
	zzt = LoadTrace.zz(zzt, "story_engine.gd register:106")
	var cur: Object = gs.call(&"get_subsystem", SUB_NAME)
	zzt = LoadTrace.zz(zzt, "story_engine.gd register:107")
	if cur is StoryEngine:
		(cur as StoryEngine).session = p_session
		return cur as StoryEngine
	zzt = LoadTrace.zz(zzt, "story_engine.gd register:110")
	var e := StoryEngine.new()
	zzt = LoadTrace.zz(zzt, "story_engine.gd register:111")
	e.session = p_session
	zzt = LoadTrace.zz(zzt, "story_engine.gd register:112")
	gs.call(&"register_subsystem", SUB_NAME, e)
	zzt = LoadTrace.zz(zzt, "story_engine.gd register:113")
	return e


static func of(p_session: Object) -> StoryEngine:
	var zzt := Time.get_ticks_usec()
	var gs: Object = p_session.get(&"game_session") as Object if p_session != null else null
	zzt = LoadTrace.zz(zzt, "story_engine.gd of:118")
	if gs == null:
		return null
	zzt = LoadTrace.zz(zzt, "story_engine.gd of:120")
	var cur: Object = gs.call(&"get_subsystem", SUB_NAME)
	zzt = LoadTrace.zz(zzt, "story_engine.gd of:121")
	return cur as StoryEngine if cur is StoryEngine else register(p_session)


# ------------------------------------------------------------------ data

static func words() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_cache_lock.lock()
	zzt = LoadTrace.zz(zzt, "story_engine.gd words:128")
	_theme_fresh_locked()
	zzt = LoadTrace.zz(zzt, "story_engine.gd words:129")
	if _words.is_empty():
		var raw: Variant = DataRoot.load_json(WORDS_PATH)
		_words = themed(raw, WORDS_PATH) if raw is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "story_engine.gd words:132")
	var out := _words
	zzt = LoadTrace.zz(zzt, "story_engine.gd words:133")
	_cache_lock.unlock()
	zzt = LoadTrace.zz(zzt, "story_engine.gd words:134")
	return out


static func word(path: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	var cur: Variant = words()
	zzt = LoadTrace.zz(zzt, "story_engine.gd word:139")
	for part in path.split("."):
		if not (cur is Dictionary):
			return path
		cur = (cur as Dictionary).get(part, null)
	zzt = LoadTrace.zz(zzt, "story_engine.gd word:143")
	return String(cur).format(args) if cur is String else path


## Not "reload": from outside that name is the script's own (Script.reload), which does nothing while an engine is alive.
static func forget() -> void:
	var zzt := Time.get_ticks_usec()
	_cache_lock.lock()
	zzt = LoadTrace.zz(zzt, "story_engine.gd forget:149")
	_drop_locked()
	zzt = LoadTrace.zz(zzt, "story_engine.gd forget:150")
	_cache_lock.unlock()


static func _drop_locked() -> void:
	var zzt := Time.get_ticks_usec()
	_words = {}
	zzt = LoadTrace.zz(zzt, "story_engine.gd _drop_locked:155")
	_lines = {}
	zzt = LoadTrace.zz(zzt, "story_engine.gd _drop_locked:156")
	_line_order = []


## Every line in data/stories/lines, by id: the game's own and those of the packs that are on. A file that does not parse
## or has the wrong schema is skipped here and reported by validate_all(); a pack's line with anything wrong in it is
## left out whole, and the log says what (`refused`).
static func lines() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_cache_lock.lock()
	zzt = LoadTrace.zz(zzt, "story_engine.gd lines:164")
	_theme_fresh_locked()
	zzt = LoadTrace.zz(zzt, "story_engine.gd lines:165")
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
	zzt = LoadTrace.zz(zzt, "story_engine.gd lines:184")
	var out := _lines
	zzt = LoadTrace.zz(zzt, "story_engine.gd lines:185")
	_cache_lock.unlock()
	zzt = LoadTrace.zz(zzt, "story_engine.gd lines:186")
	return out


## Whether the line file `f` is a pack's own (not the game's, changed or not).
static func is_packs(f: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return DataPacks.has_overlay(LINES_DIR.path_join(f)) and not FileAccess.file_exists(DataRoot.path(LINES_DIR.path_join(f)))


## Whether the line is there now: a story a mod brought sleeps while the mod is off, and goes on when it is on again.
static func is_here(line_id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return lines().has(line_id)


# ------------------------------------------------------------------ theme words (docs/cloud/mq/STORIES.md "Theme words")

## Fields of a line whose strings are words (shown text); everything else in a line is structure and never re-worded.
const WORD_FIELDS: Array[String] = ["objective", "title", "summary", "label", "prompt", "body", "journal", "text", "hint", "result", "later", "note", "town", "look", "prop", "won", "lost", "call"]

static var _words_theme := ""
static var _cache_lock := Mutex.new()      # words(), lines(), forget(): a worker may ask for a word while the main thread does


## The cached words and lines follow the active theme: a theme change drops them so they are read again.
static func _theme_fresh_locked() -> void:
	var zzt := Time.get_ticks_usec()
	if _words_theme != ThemeData.active_id():
		_drop_locked()
		_words_theme = ThemeData.active_id()


## `base` (stories.json or a line, at `sub` under data/) with the active theme's words over it: the theme's copy at
## data/themes/<active>/<sub> holds only words, keyed like the base (choices, effects and adapt rules by id, index
## and "when"); a word it leaves out stays the base's. The default theme, or a theme with no such file: `base`.
static func themed(base: Dictionary, sub: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if ThemeData.active_id() == ThemeData.DEFAULT_ID:
		return base
	zzt = LoadTrace.zz(zzt, "story_engine.gd themed:221")
	var top: Variant = DataRoot.load_json(ThemeData.rel(sub))
	zzt = LoadTrace.zz(zzt, "story_engine.gd themed:222")
	return over_words(base, top, "", sub == WORDS_PATH) if top is Dictionary else base


## `top`'s words over `base` (new containers where something changed). In a line only strings under WORD_FIELDS keys
## and "args" change; in the shared words (`free`) any string or name list does. Structure is never taken from `top`.
static func over_words(base: Variant, top: Variant, key: String, free: bool) -> Variant:
	var zzt := Time.get_ticks_usec()
	if base is Dictionary and top is Dictionary:
		var d: Dictionary = (base as Dictionary).duplicate()
		for k: Variant in top:
			if d.has(k):
				d[k] = over_words(d[k], top[k], String(k), free or String(k) == "args")
		return d
	zzt = LoadTrace.zz(zzt, "story_engine.gd over_words:234")
	if base is Array and top is Dictionary:
		var a: Array = (base as Array).duplicate()
		for i in a.size():
			var ek := str(i)
			if a[i] is Dictionary:
				ek = String((a[i] as Dictionary).get("id", (a[i] as Dictionary).get("when", ek)))
			if (top as Dictionary).has(ek):
				a[i] = over_words(a[i], top[ek], key, free)
		return a
	zzt = LoadTrace.zz(zzt, "story_engine.gd over_words:243")
	if free and base is Array and top is Array and not (top as Array).is_empty() and (top as Array).all(func(x: Variant) -> bool: return x is String):
		return (top as Array).duplicate()
	zzt = LoadTrace.zz(zzt, "story_engine.gd over_words:245")
	if base is String and top is String and (free or key in WORD_FIELDS):
		return top
	zzt = LoadTrace.zz(zzt, "story_engine.gd over_words:247")
	return base


## Tests only: adds (or replaces) a line definition in memory, as if it were a data file.
static func inject(def: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	lines()
	zzt = LoadTrace.zz(zzt, "story_engine.gd inject:253")
	var id := String(def.get("id", ""))
	zzt = LoadTrace.zz(zzt, "story_engine.gd inject:254")
	if id == "":
		return
	zzt = LoadTrace.zz(zzt, "story_engine.gd inject:256")
	if not _lines.has(id):
		_line_order.append(id)
	zzt = LoadTrace.zz(zzt, "story_engine.gd inject:258")
	_lines[id] = def


static func line_ids() -> Array[String]:
	var zzt := Time.get_ticks_usec()
	lines()
	zzt = LoadTrace.zz(zzt, "story_engine.gd line_ids:263")
	return _line_order.duplicate()


static func line(id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return lines().get(id, {})


static func anchors() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return words().get("anchors", {})


# ------------------------------------------------------------------ validation (pure; the data check and the tests)

static func _targets(def: Dictionary, stage: Dictionary) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "story_engine.gd _targets:278")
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
	zzt = LoadTrace.zz(zzt, "story_engine.gd _targets:291")
	var clock: Dictionary = stage.get("clock", {})
	zzt = LoadTrace.zz(zzt, "story_engine.gd _targets:292")
	if clock.has("next"):
		out.append(String(clock["next"]))
	zzt = LoadTrace.zz(zzt, "story_engine.gd _targets:294")
	return out


static func _adapt_targets(def: Dictionary) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "story_engine.gd _adapt_targets:299")
	for a_v: Variant in def.get("adapt", []):
		var a: Dictionary = a_v
		if a.has("goto"):
			out.append(String(a["goto"]))
		if a.has("end"):
			out.append("end:" + String(a["end"]))
	zzt = LoadTrace.zz(zzt, "story_engine.gd _adapt_targets:305")
	if def.has("orphan"):
		out.append("end:" + String(def["orphan"]))
	zzt = LoadTrace.zz(zzt, "story_engine.gd _adapt_targets:307")
	return out


static func _placeholders(text: String) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "story_engine.gd _placeholders:312")
	var i := text.find("{")
	zzt = LoadTrace.zz(zzt, "story_engine.gd _placeholders:313")
	while i >= 0:
		var j := text.find("}", i)
		if j < 0:
			break
		out.append(text.substr(i + 1, j - i - 1))
		i = text.find("{", j)
	zzt = LoadTrace.zz(zzt, "story_engine.gd _placeholders:319")
	return out


## Every problem with one line definition, as readable strings ([] = sound). Checks the schema, 8-12 stages, three
## or more endings besides refusal, every target known, every stage reachable from the start, every ending reachable,
## no stage that cannot reach an ending, every speaker a role, every anchor known, every placeholder a role or a
## built-in word, adapt rules and clocks well formed, a way to refuse at the lead and to leave later.
## `short`: a pack's story, which may have few stages and one ending; everything else is asked of it too.
static func validate_line(def: Dictionary, short := false) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var errs: Array[String] = []
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:329")
	var id := String(def.get("id", ""))
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:330")
	if String(def.get("schema", "")) != LINE_SCHEMA:
		errs.append("%s: schema is not %s" % [id, LINE_SCHEMA])
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:332")
	if id == "":
		errs.append("?: no id")
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:334")
	for k: String in ["title", "summary", "start", "orphan"]:
		if String(def.get(k, "")) == "":
			errs.append("%s: no %s" % [id, k])
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:337")
	var stages: Dictionary = def.get("stages", {})
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:338")
	var ends: Dictionary = def.get("endings", {})
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:339")
	var roles: Dictionary = def.get("roles", {})
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:340")
	var anc := anchors()
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:341")
	var fewest := PACK_STAGES_MIN if short else STAGES_MIN
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:342")
	if stages.size() < fewest or stages.size() > STAGES_MAX:
		errs.append("%s: %d stages (want %d-%d)" % [id, stages.size(), fewest, STAGES_MAX])
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:344")
	var real_ends := 0
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:345")
	for e: String in ends.keys():
		if not (e in BUILTIN_ENDS):
			real_ends += 1
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:348")
	if real_ends < (1 if short else ENDINGS_MIN):
		errs.append("%s: %d endings (want %d or more)" % [id, real_ends, 1 if short else ENDINGS_MIN])
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:350")
	if not stages.has(String(def.get("start", ""))):
		errs.append("%s: start stage %s missing" % [id, String(def.get("start", ""))])
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:352")
	if not ends.has(String(def.get("orphan", ""))):
		errs.append("%s: orphan ending %s missing" % [id, String(def.get("orphan", ""))])
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:354")
	var known_args: Array[String] = BUILTIN_ARGS.duplicate()
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:355")
	for r: String in roles.keys():
		known_args.append(r)
		var spec: Dictionary = roles[r]
		var rule := String(spec.get("rule", ""))
		if not StoryCast.PERSON_RULES.has(rule) and not StoryCast.PLACE_RULES.has(rule) and not rule.begins_with("figure:") and rule != "past":
			errs.append("%s: role %s has unknown rule %s" % [id, r, rule])
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:361")
	for k: String in (def.get("args", {}) as Dictionary).keys():
		known_args.append(k)
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:363")
	var sets: Array = def.get("sets", [])
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:364")
	if not sets.is_empty():
		known_args.append("good")
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:366")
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
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:376")
	var check_text := func(where: String, t: String) -> void:
		for ph: String in _placeholders(t):
			if not (ph in known_args):
				errs.append("%s: %s uses {%s}, not a role or known word" % [id, where, ph])
			if ph in ["realm", "enemy"] and RegEx.create_from_string("(?i)\\b(the|an?|this|that) \\{%s\\}" % ph).search(t) != null:
				errs.append("%s: %s says an article before {%s}, which brings its own (\"the the\")" % [id, where, ph])
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:382")
	var check_target := func(where: String, t: String) -> void:
		if t.begins_with("end:"):
			var en := t.substr(4)
			if not ends.has(en) and not (en in BUILTIN_ENDS):
				errs.append("%s: %s ends in unknown %s" % [id, where, en])
		elif not stages.has(t):
			errs.append("%s: %s goes to unknown stage %s" % [id, where, t])
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:389")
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
			for k: String in ["text", "good"]:
				if ef.has(k):
					check_text.call(where, String(ef[k]))
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:404")
	var refusable := false
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:405")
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
					if part == "check":
						for k: String in ["won", "lost"]:
							check_text.call("%s choice %s %s" % [where, cid, k], String(p.get(k, "")))
						if String(c.get("result", "")) == "" and (String(p.get("won", "")) == "" or String(p.get("lost", "")) == ""):
							errs.append("%s: %s choice %s: the dice say nothing (a result, or won and lost)" % [id, where, cid])
					if part == "fight" and not roles.has(String(p.get("role", ""))):
						errs.append("%s: %s choice %s fights unknown role" % [id, where, cid])
			if n_targets != 1 and not bool(c.get("stay", false)):
				errs.append("%s: %s choice %s needs exactly one of next/check/fight (or stay)" % [id, where, cid])
			if String(c.get("next", "")) in ["end:refused", "end:left"]:
				can_leave = true
			check_effects.call("%s choice %s" % [where, cid], c.get("effects", []))
		if sid == String(def.get("start", "")):
			refusable = can_leave
		if st.has("along"):
			var al: Dictionary = st["along"] if st["along"] is Dictionary else {}
			for k: String in ["text", "note"]:
				if String(al.get(k, "")) == "":
					errs.append("%s: %s along has no %s" % [id, where, k])
				check_text.call("%s along" % where, String(al.get(k, "")))
			if int(st.get("wait_days", 0)) <= 0 or bool(span(String(st.get("hours", ""))).get("market_day", false)):
				errs.append("%s: %s has an along and nothing to wait for" % [id, where])
		var clock: Dictionary = st.get("clock", {})
		if not clock.is_empty():
			if int(clock.get("days", 0)) <= 0:
				errs.append("%s: %s clock has no days" % [id, where])
			check_target.call("%s clock" % where, String(clock.get("next", "")))
			check_text.call(where, String(clock.get("text", "")))
			check_effects.call("%s clock" % where, clock.get("effects", []))
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:482")
	if not refusable:
		errs.append("%s: the first stage offers no way to refuse (end:refused)" % id)
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:484")
	var lead_spec: Variant = def.get("lead", {})
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:485")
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
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:500")
	for en: String in ends.keys():
		var e: Dictionary = ends[en]
		for k: String in ["title", "text"]:
			if String(e.get(k, "")) == "":
				errs.append("%s: ending %s has no %s" % [id, en, k])
			check_text.call("ending %s" % en, String(e.get(k, "")))
		check_text.call("ending %s" % en, String(e.get("later", "")))
		var af: Dictionary = e.get("after", {})
		if not anc.has(String(af.get("at", ""))) or not roles.has(String(af.get("who", ""))):
			errs.append("%s: ending %s has no after with a known at and who (a word a week later)" % [id, en])
		for k: String in ["title", "body"]:
			if String(af.get(k, "")) == "":
				errs.append("%s: ending %s after has no %s" % [id, en, k])
			check_text.call("ending %s after" % en, String(af.get(k, "")))
		var says: Array = e.get("town", []) if e.get("town") is Array else []
		if says.is_empty() or says.any(func(x: Variant) -> bool: return not (x is String) or String(x) == "" or String(x).length() > 140):
			errs.append("%s: ending %s has no town words, or one over 140 characters (what people say of it)" % [id, en])
		for x: Variant in says:
			check_text.call("ending %s town" % en, String(x))
		var mk: Dictionary = e.get("mark", {})
		if not anc.has(String(mk.get("at", ""))) or not (mk.get("off") is Array) or (mk["off"] as Array).size() != 2 or String(mk.get("prop", "")) == "":
			errs.append("%s: ending %s leaves no mark with a known at, an off and a prop (something to see)" % [id, en])
		for k: String in ["prompt", "title", "look"]:
			if String(mk.get(k, "")) == "":
				errs.append("%s: ending %s mark has no %s" % [id, en, k])
			check_text.call("ending %s mark" % en, String(mk.get(k, "")))
		check_effects.call("ending %s" % en, e.get("effects", []))
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:527")
	var hk: Dictionary = def.get("hook", {}) if def.get("hook") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:528")
	if not bool((def.get("lead", {}) as Dictionary).get("first_hour", false)):      # that one stands at the Flagon's door on the first evening
		if String(hk.get("call", "")) == "" or (String(hk.get("call", "")).length() > 30 and not bool(hk.get("told", false))):
			errs.append("%s: hook has no call, or one over 30 characters (called out when he comes by; the strip holds 48 with the name)" % id)
		if not (hk.get("town") is Array) or (hk["town"] as Array).size() < 2:
			errs.append("%s: hook has not two town words (what people say of the trouble before he has met it)" % id)
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:533")
	check_text.call("hook call", String(hk.get("call", "")))
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:534")
	for x: Variant in hk.get("town", []):
		if String(x).length() > 160:
			errs.append("%s: a hook's town words are over 160 characters" % id)
		check_text.call("hook town", String(x))
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:538")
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
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:559")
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
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_line:599")
	return errs


## Every line and every problem: {ok, lines: n, errors: [..]}. Also catches files that do not parse.
static func validate_all() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	forget()
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_all:605")
	var errs: Array[String] = []
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_all:606")
	var dir := DataRoot.path(LINES_DIR)
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_all:607")
	var da := DirAccess.open(dir)
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_all:608")
	var n := 0
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_all:609")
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
	zzt = LoadTrace.zz(zzt, "story_engine.gd validate_all:621")
	return {"ok": errs.is_empty(), "lines": n, "errors": errs}


# ------------------------------------------------------------------ slots and runs

func _slot(s: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not slots.has(s):
		slots[s] = {"runs": {}, "lead": "", "next_lead_day": -1, "renown": 0, "outbox": [], "you": "", "quiet_until": -1, "asked": false}
	zzt = LoadTrace.zz(zzt, "story_engine.gd _slot:629")
	return slots[s]


func run_of(s: int, line_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (_slot(s)["runs"] as Dictionary).get(line_id, {})


func runs(s: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _slot(s)["runs"]


func active_count(s: int) -> int:
	var zzt := Time.get_ticks_usec()
	var n := 0
	zzt = LoadTrace.zz(zzt, "story_engine.gd active_count:642")
	for r: Dictionary in (_slot(s)["runs"] as Dictionary).values():
		if String(r.get("state", "")) == "active" and is_here(String(r.get("line", ""))):
			n += 1
	zzt = LoadTrace.zz(zzt, "story_engine.gd active_count:645")
	return n


func set_player_name(s: int, nm: String) -> void:
	var zzt := Time.get_ticks_usec()
	_slot(s)["you"] = nm


## The words a run's texts are formatted with: every role's name, the town, the realm, the player, extra args.
func args_of(s: int, run: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var a := {"home": String(names.get("home", "")), "realm": String(names.get("realm", "")), "you": String(_slot(s).get("you", ""))}
	zzt = LoadTrace.zz(zzt, "story_engine.gd args_of:655")
	var def := line(String(run.get("line", "")))
	zzt = LoadTrace.zz(zzt, "story_engine.gd args_of:656")
	for k: String in (def.get("args", {}) as Dictionary).keys():
		a[k] = String((def["args"] as Dictionary)[k])
	zzt = LoadTrace.zz(zzt, "story_engine.gd args_of:658")
	a.merge(set_args(run), true)
	zzt = LoadTrace.zz(zzt, "story_engine.gd args_of:659")
	for r: String in (run.get("cast", {}) as Dictionary).keys():
		a[r] = String(((run["cast"] as Dictionary)[r] as Dictionary).get("name", ""))
	zzt = LoadTrace.zz(zzt, "story_engine.gd args_of:661")
	if a["you"] == "":
		a["you"] = word("you")
	zzt = LoadTrace.zz(zzt, "story_engine.gd args_of:663")
	return a


## The words of the run's own set ({} for a line without sets).
static func set_args(run: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sets: Array = line(String(run.get("line", ""))).get("sets", [])
	zzt = LoadTrace.zz(zzt, "story_engine.gd set_args:669")
	if sets.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "story_engine.gd set_args:671")
	var got: Dictionary = sets[posmod(int(run.get("set", 0)), sets.size())]
	zzt = LoadTrace.zz(zzt, "story_engine.gd set_args:672")
	return (got.get("args", {}) as Dictionary).merged({"good": String(got.get("good", ""))})      # the good's id is no word: a theme leaves it


func fmt(s: int, run: Dictionary, text: String, extra: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	var a := args_of(s, run)
	zzt = LoadTrace.zz(zzt, "story_engine.gd fmt:677")
	a.merge(extra, true)
	zzt = LoadTrace.zz(zzt, "story_engine.gd fmt:678")
	return begin_well(text, a).format(a)


## `text` with each name that opens a sentence written large: "Levy's called. {enemy} wants the road" must not read
## "Levy's called. the Empire wants the road" (realms and places are cast as "the ...").
static func begin_well(text: String, args: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var i := text.find("{")
	zzt = LoadTrace.zz(zzt, "story_engine.gd begin_well:685")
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
	zzt = LoadTrace.zz(zzt, "story_engine.gd begin_well:698")
	return text


# ------------------------------------------------------------------ casting and the world each run watches

func cast_line(snap: Dictionary, line_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var def := line(line_id)
	zzt = LoadTrace.zz(zzt, "story_engine.gd cast_line:705")
	var cast := {}
	zzt = LoadTrace.zz(zzt, "story_engine.gd cast_line:706")
	var taken := {}
	zzt = LoadTrace.zz(zzt, "story_engine.gd cast_line:707")
	var role_ids: Array = (def.get("roles", {}) as Dictionary).keys()
	zzt = LoadTrace.zz(zzt, "story_engine.gd cast_line:708")
	role_ids.sort()
	zzt = LoadTrace.zz(zzt, "story_engine.gd cast_line:709")
	for r: String in role_ids:
		var spec: Dictionary = (def["roles"] as Dictionary)[r]
		var e := StoryCast.cast_role(snap, line_id, r, spec, taken)
		if String(spec.get("rule", "")) == "past":
			e = _past_entry(snap, line_id, r)
		cast[r] = e
		if String(e.get("kind", "")) == "person":
			taken[int(e["ref"])] = true
	zzt = LoadTrace.zz(zzt, "story_engine.gd cast_line:717")
	return cast


## "Your own past": the person the player was, from the creator's chosen life (snap.past).
func _past_entry(snap: Dictionary, line_id: String, role: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var past: Dictionary = snap.get("past", {})
	zzt = LoadTrace.zz(zzt, "story_engine.gd _past_entry:723")
	var key := String(past.get("family", ""))
	zzt = LoadTrace.zz(zzt, "story_engine.gd _past_entry:724")
	var pid := int(past.get("partner_id", 0))
	zzt = LoadTrace.zz(zzt, "story_engine.gd _past_entry:725")
	if (snap.get("missing", {}) as Dictionary).has(pid):
		pid = 0                          # not to be found: somebody else of that life comes
	# play: nobody who rules a realm pulls a traveller aside at a tavern door over an old debt; the life's own figure does
	zzt = LoadTrace.zz(zzt, "story_engine.gd _past_entry:728")
	var rules := (snap.get("realms", []) as Array).any(func(r: Variant) -> bool: return pid != 0 and int((r as Dictionary).get("leader", 0)) == pid)
	zzt = LoadTrace.zz(zzt, "story_engine.gd _past_entry:729")
	if pid != 0 and not rules and StoryCast.alive(snap, pid):
		var pe := StoryCast._person_entry(StoryCast.notable(snap, pid), "past")
		pe["past"] = key
		return pe
	zzt = LoadTrace.zz(zzt, "story_engine.gd _past_entry:733")
	var e := StoryCast.figure(int(snap.get("seed", 0)), line_id, role, "past_" + key if key != "" else "townsfolk")
	zzt = LoadTrace.zz(zzt, "story_engine.gd _past_entry:734")
	e["rule"] = "past"
	zzt = LoadTrace.zz(zzt, "story_engine.gd _past_entry:735")
	e["past"] = key
	zzt = LoadTrace.zz(zzt, "story_engine.gd _past_entry:736")
	return e


func _watch_state(snap: Dictionary, cast: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ours := int(snap.get("realm", 0))
	zzt = LoadTrace.zz(zzt, "story_engine.gd _watch_state:741")
	var enemy := 0
	zzt = LoadTrace.zz(zzt, "story_engine.gd _watch_state:742")
	for e: Dictionary in cast.values():
		if String(e.get("rule", "")) == "enemy_realm":
			enemy = int(e.get("ref", 0))
	zzt = LoadTrace.zz(zzt, "story_engine.gd _watch_state:745")
	var home := StoryCast.settlement(snap, int(snap.get("home", 0)))
	zzt = LoadTrace.zz(zzt, "story_engine.gd _watch_state:746")
	return {"realm": ours, "enemy": enemy, "at_war": StoryCast.at_war(snap, ours, enemy),
		"ruler": int(StoryCast.realm_row(snap, ours).get("leader", 0)), "owner": int(home.get("owner", 0)),
		"fallen": int(home.get("ruined", 0)) != 0}


## Is a line offered in this world? Its "requires" list must all hold (tokens: war, peace, realm, enemy, dungeon...).
static func requires_met(snap: Dictionary, def: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var ours := int(snap.get("realm", 0))
	zzt = LoadTrace.zz(zzt, "story_engine.gd requires_met:754")
	for t_v: Variant in def.get("requires", []):
		match String(t_v):
			"realm":
				if StoryCast.realm_row(snap, ours).is_empty():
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
			_:
				return false
	zzt = LoadTrace.zz(zzt, "story_engine.gd requires_met:770")
	return true


# ------------------------------------------------------------------ the day

## Brings the model up to the snapshot's day. Returns the days stepped (bounded by MAX_CATCHUP_DAYS).
func advance(snap: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	_drop_missing(snap)
	zzt = LoadTrace.zz(zzt, "story_engine.gd advance:778")
	seed_v = int(snap.get("seed", seed_v))
	zzt = LoadTrace.zz(zzt, "story_engine.gd advance:779")
	names = {"home": String(snap.get("home_name", "")), "realm": String(snap.get("realm_name", ""))}
	zzt = LoadTrace.zz(zzt, "story_engine.gd advance:780")
	StoryCast.index(snap)
	zzt = LoadTrace.zz(zzt, "story_engine.gd advance:781")
	var to := int(snap.get("day", 0))
	zzt = LoadTrace.zz(zzt, "story_engine.gd advance:782")
	var prev := now_min
	zzt = LoadTrace.zz(zzt, "story_engine.gd advance:783")
	see_clock(snap)
	zzt = LoadTrace.zz(zzt, "story_engine.gd advance:784")
	if day < 0:
		day = to
		step_day(snap, to)
		return 1
	zzt = LoadTrace.zz(zzt, "story_engine.gd advance:788")
	var n := 0
	zzt = LoadTrace.zz(zzt, "story_engine.gd advance:789")
	var from := maxi(day + 1, to - MAX_CATCHUP_DAYS + 1)
	zzt = LoadTrace.zz(zzt, "story_engine.gd advance:790")
	for d in range(from, to + 1):
		step_day(snap, d)
		n += 1
	zzt = LoadTrace.zz(zzt, "story_engine.gd advance:793")
	day = maxi(day, to)
	zzt = LoadTrace.zz(zzt, "story_engine.gd advance:794")
	_wake(snap, prev)
	zzt = LoadTrace.zz(zzt, "story_engine.gd advance:795")
	return n


## Reads the game clock from a snapshot: the minute of the day from snap.tick on snap.day (a snapshot without a tick
## leaves the clock unknown: every hour fits). A slot that has not begun its first hour begins it now.
func see_clock(snap: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if snap.get("market") is Array:
		market_every = maxi(1, int(snap["market"][0]))
		market_at = posmod(int(snap["market"][1]), market_every)
	zzt = LoadTrace.zz(zzt, "story_engine.gd see_clock:804")
	if not snap.has("tick"):
		return
	zzt = LoadTrace.zz(zzt, "story_engine.gd see_clock:806")
	now_min = int(snap.get("day", 0)) * TICKS_PER_DAY + posmod(int(snap["tick"]), TICKS_PER_DAY)
	zzt = LoadTrace.zz(zzt, "story_engine.gd see_clock:807")
	for s_v: Variant in slots.keys():
		var sl: Dictionary = slots[s_v]
		if int(sl.get("quiet_until", -1)) < 0:
			sl["quiet_until"] = now_min + FIRST_HOUR_MIN


## A lead one of whose people the board has gone missing since is taken back: nobody asks for him who cannot be found. The slots.
func _drop_missing(snap: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "story_engine.gd _drop_missing:816")
	var gone: Dictionary = snap.get("missing", {})
	zzt = LoadTrace.zz(zzt, "story_engine.gd _drop_missing:817")
	for s_v: Variant in slots.keys() if not gone.is_empty() else []:
		var cur := String((slots[s_v] as Dictionary).get("lead", ""))
		var cast: Dictionary = run_of(int(s_v), cur).get("cast", {}) if cur != "" else {}
		if cast.values().any(func(p: Dictionary) -> bool: return String(p.get("kind", "")) == "person" and gone.has(int(p.get("ref", 0)))):
			runs(int(s_v)).erase(cur)
			slots[s_v]["lead"] = ""
			out.append(s_v)
	zzt = LoadTrace.zz(zzt, "story_engine.gd _drop_missing:824")
	return out


## The clock moved within the day (the provider's poll between day rollovers): a slot whose first hour has just ended
## is offered its lead now rather than at the next dawn.
func see_hour(snap: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	for s_v: Variant in _drop_missing(snap):
		StoryCast.index(snap)
		_offer_lead(snap, int(s_v), day)
	zzt = LoadTrace.zz(zzt, "story_engine.gd see_hour:833")
	var prev := now_min
	zzt = LoadTrace.zz(zzt, "story_engine.gd see_hour:834")
	see_clock(snap)
	zzt = LoadTrace.zz(zzt, "story_engine.gd see_hour:835")
	_wake(snap, prev)


func _wake(snap: Dictionary, prev: int) -> void:
	var zzt := Time.get_ticks_usec()
	if day < 0 or now_min < 0:
		return
	zzt = LoadTrace.zz(zzt, "story_engine.gd _wake:841")
	var slot_ids: Array = slots.keys()
	zzt = LoadTrace.zz(zzt, "story_engine.gd _wake:842")
	slot_ids.sort()
	zzt = LoadTrace.zz(zzt, "story_engine.gd _wake:843")
	for s_v: Variant in slot_ids:
		var sl: Dictionary = slots[s_v]
		var q := int(sl.get("quiet_until", -1))
		if bool(sl.get("asked", false)) or q < 0 or prev >= q or now_min < q:
			continue
		StoryCast.index(snap)
		_offer_lead(snap, int(s_v), day)


## The hour of the day (0..24) on the game clock, or -1.0 when unknown.
func hour() -> float:
	var zzt := Time.get_ticks_usec()
	return float(posmod(now_min, TICKS_PER_DAY)) / 60.0 if now_min >= 0 else -1.0


## Is slot s still in its first hour, not having asked? (at game minute `at`; default now)
func quiet(s: int, at := -1) -> bool:
	var zzt := Time.get_ticks_usec()
	var sl := _slot(s)
	zzt = LoadTrace.zz(zzt, "story_engine.gd quiet:860")
	var t := at if at >= 0 else now_min
	zzt = LoadTrace.zz(zzt, "story_engine.gd quiet:861")
	if bool(sl.get("asked", false)) or t < 0:
		return false
	zzt = LoadTrace.zz(zzt, "story_engine.gd quiet:863")
	var q := int(sl.get("quiet_until", -1))
	zzt = LoadTrace.zz(zzt, "story_engine.gd quiet:864")
	return q < 0 or t < q


## The player asked for work ("Anyone need a hand?"): the first hour's quiet is over for this slot, and a lead is
## offered now if none is (asking opts in, so LEAD_GAP_DAYS does not hold it back; MAX_ACTIVE still does). Returns
## the lead's line id ("" when nothing is offered).
func ask(s: int, snap: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var sl := _slot(s)
	zzt = LoadTrace.zz(zzt, "story_engine.gd ask:872")
	sl["asked"] = true
	zzt = LoadTrace.zz(zzt, "story_engine.gd ask:873")
	if snap.is_empty():
		return String(sl.get("lead", ""))
	zzt = LoadTrace.zz(zzt, "story_engine.gd ask:875")
	see_clock(snap)
	zzt = LoadTrace.zz(zzt, "story_engine.gd ask:876")
	StoryCast.index(snap)
	zzt = LoadTrace.zz(zzt, "story_engine.gd ask:877")
	var keep := int(sl.get("next_lead_day", -1))
	zzt = LoadTrace.zz(zzt, "story_engine.gd ask:878")
	sl["next_lead_day"] = mini(keep, maxi(day, 0))
	zzt = LoadTrace.zz(zzt, "story_engine.gd ask:879")
	_offer_lead(snap, s, maxi(day, 0))
	zzt = LoadTrace.zz(zzt, "story_engine.gd ask:880")
	if String(sl.get("lead", "")) == "":
		sl["next_lead_day"] = keep
	zzt = LoadTrace.zz(zzt, "story_engine.gd ask:882")
	return String(sl.get("lead", ""))


## Asked again while the lead named last still stands untouched, she names another instead: that lead goes back among those
## not offered yet (nothing is refused), and comes round again after the others. `_named` and `_passed` are of the evening, not of
## the save: after a load the first question names the standing lead once more.
var _named: Dictionary = {}              # slot -> the lead named last
var _passed: Dictionary = {}             # slot -> [leads named and left aside], until all have been


func ask_again(s: int, snap: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var sl := _slot(s)
	zzt = LoadTrace.zz(zzt, "story_engine.gd ask_again:894")
	var cur := String(sl.get("lead", ""))
	zzt = LoadTrace.zz(zzt, "story_engine.gd ask_again:895")
	if not snap.is_empty() and cur != "" and String(_named.get(s, "")) == cur and String(run_of(s, cur).get("state", "")) == "lead":
		var passed: Array = _passed.get(s, [])
		passed.append(cur)
		_passed[s] = passed
		runs(s).erase(cur)
		sl["lead"] = ""
	zzt = LoadTrace.zz(zzt, "story_engine.gd ask_again:901")
	_named[s] = ask(s, snap)
	zzt = LoadTrace.zz(zzt, "story_engine.gd ask_again:902")
	return String(_named[s])


## The named spans of the day a stage may keep ("hours": "night"): stories.json "hours" {from, to, when}; to < from
## wraps midnight.
static func hours_spans() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return words().get("hours", {})


static func span(span_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sp: Variant = hours_spans().get(span_id, {})
	zzt = LoadTrace.zz(zzt, "story_engine.gd span:913")
	return sp if sp is Dictionary else {}


static func hour_in(span_id: String, h: float) -> bool:
	var zzt := Time.get_ticks_usec()
	var sp := span(span_id)
	zzt = LoadTrace.zz(zzt, "story_engine.gd hour_in:918")
	if sp.is_empty() or h < 0.0:
		return true
	zzt = LoadTrace.zz(zzt, "story_engine.gd hour_in:920")
	var a := float(sp.get("from", 0.0))
	zzt = LoadTrace.zz(zzt, "story_engine.gd hour_in:921")
	var b := float(sp.get("to", 24.0))
	zzt = LoadTrace.zz(zzt, "story_engine.gd hour_in:922")
	return (h >= a and h < b) if a <= b else (h >= a or h < b)


## Game minutes until the stage's hours begin (0 when they fit now, or it keeps none, or the clock is unknown).
func minutes_to_hours(st: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var hk := String(st.get("hours", ""))
	zzt = LoadTrace.zz(zzt, "story_engine.gd minutes_to_hours:928")
	if hk == "" or now_min < 0 or hour_in(hk, hour()):
		return 0
	zzt = LoadTrace.zz(zzt, "story_engine.gd minutes_to_hours:930")
	var a := int(round(float(span(hk).get("from", 0.0)) * 60.0))
	zzt = LoadTrace.zz(zzt, "story_engine.gd minutes_to_hours:931")
	return posmod(a - posmod(now_min, TICKS_PER_DAY), TICKS_PER_DAY)


## Where a stage's meeting is, with its hours: "the mill, after dark".
static func where_of(st: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var w := word("anchors.%s.name" % String(st.get("at", "")))
	zzt = LoadTrace.zz(zzt, "story_engine.gd where_of:937")
	var hk := String(st.get("hours", ""))
	zzt = LoadTrace.zz(zzt, "story_engine.gd where_of:938")
	if hk == "":
		return w
	zzt = LoadTrace.zz(zzt, "story_engine.gd where_of:940")
	return word("where_when", {"where": w, "when": String(span(hk).get("when", hk))})


## One day for every slot: the world's answer first (cast deaths, the town, war and peace), then clocks, then leads.
func step_day(snap: Dictionary, d: int) -> void:
	var zzt := Time.get_ticks_usec()
	day = d
	zzt = LoadTrace.zz(zzt, "story_engine.gd step_day:946")
	var slot_ids: Array = slots.keys()
	zzt = LoadTrace.zz(zzt, "story_engine.gd step_day:947")
	slot_ids.sort()
	zzt = LoadTrace.zz(zzt, "story_engine.gd step_day:948")
	for s_v: Variant in slot_ids:
		var s := int(s_v)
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
			if not (String(run.get("state", "")) in ["lead", "active"]):
				continue
			_watch(snap, s, run, d)
			var alone: Dictionary = (line(lid).get("lead", {}) as Dictionary).get("settles", {}) if _untouched(run) else {}
			if not alone.is_empty() and d >= int(run.get("started", d)) + int(alone["days"]):
				_finish(s, run, String(alone["end"]), d)        # nobody took it up, or only off the board: it came out without the player
			if String(run.get("state", "")) == "active":
				_tick_clock(s, run, d)
		_offer_lead(snap, s, d)


## The ending's "after" block: {at, who, title, body}; {} when the ending has none.
static func after_of(run: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var e: Dictionary = (line(String(run.get("line", ""))).get("endings", {}) as Dictionary).get(String(run.get("ending", "")), {})
	zzt = LoadTrace.zz(zzt, "story_engine.gd after_of:974")
	return e.get("after", {})


## A line that has ended: a week on, one of its cast waits with a word about it (run.after: waiting, met, passed); a
## speaker who has died in between has none. A year on its "later" words go round as talk.
func _step_after(snap: Dictionary, s: int, run: Dictionary, d: int) -> void:
	var zzt := Time.get_ticks_usec()
	var since := d - int(run.get("ended", d))
	zzt = LoadTrace.zz(zzt, "story_engine.gd _step_after:981")
	var how := String(run.get("after", ""))
	zzt = LoadTrace.zz(zzt, "story_engine.gd _step_after:982")
	if how == "" and since >= AFTER_DAYS:
		var who: Dictionary = (run["cast"] as Dictionary).get(String(after_of(run).get("who", "")), {})
		var gone := who.is_empty() or (String(who.get("kind", "")) == "person" and not StoryCast.alive(snap, int(who.get("ref", 0))))
		run["after"] = "passed" if gone or since >= AFTER_DAYS + AFTER_LASTS_DAYS else "waiting"
	elif how == "waiting" and since >= AFTER_DAYS + AFTER_LASTS_DAYS:
		run["after"] = "passed"
	zzt = LoadTrace.zz(zzt, "story_engine.gd _step_after:988")
	if since >= LATER_DAYS and not bool(run.get("later_told", false)):
		run["later_told"] = true
		var en: Dictionary = (line(String(run["line"])).get("endings", {}) as Dictionary).get(String(run.get("ending", "")), {})
		if String(en.get("later", "")) != "":
			_queue(s, run, [{"do": "rumour", "text": String(en["later"])}, {"do": "notice", "text": String(en["later"])}], d)


## The player has heard the word somebody had for them a week after the ending. False when nobody waits.
func meet_after(s: int, line_id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var run := run_of(s, line_id)
	zzt = LoadTrace.zz(zzt, "story_engine.gd meet_after:998")
	if String(run.get("after", "")) != "waiting" or String(run.get("state", "")) != "done":
		return false
	zzt = LoadTrace.zz(zzt, "story_engine.gd meet_after:1000")
	run["after"] = "met"
	zzt = LoadTrace.zz(zzt, "story_engine.gd meet_after:1001")
	return true


# ------------------------------------------------------------------ what the town makes of it

## What somebody of the town says to slot `s` today about a line that has ended: from the day after, for TOWN_DAYS, one line
## a day, each once. `speaker` never speaks of himself, and nobody speaks of one who has died since as if he lived.
## {line, n, text} or {}; town_told() keeps that it was said.
func town_line(s: int, snap: Dictionary, speaker := "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var best := {}
	zzt = LoadTrace.zz(zzt, "story_engine.gd town_line:1011")
	var newest := -1
	zzt = LoadTrace.zz(zzt, "story_engine.gd town_line:1012")
	for lid: String in runs(s).keys():
		var run: Dictionary = runs(s)[lid]
		if int(run.get("town_day", -1)) == day:
			return {}
		var ended := int(run.get("ended", day))
		if String(run.get("state", "")) != "done" or day - ended < 1 or day - ended > TOWN_DAYS or ended <= newest:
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
	zzt = LoadTrace.zz(zzt, "story_engine.gd town_line:1028")
	return best if not best.is_empty() else _hook_line(s, snap, speaker)


## Before he has met the one who asks for him, people of the town talk of the trouble itself ("hook": "town"): so a line comes to
## him in a greeting and not only as a mark on the map. Not in the first hour's quiet.
func _hook_line(s: int, snap: Dictionary, speaker: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for lid: String in runs(s).keys():
		var run: Dictionary = runs(s)[lid]
		if String(run.get("state", "")) != "lead" or quiet(s) or day - int(run.get("started", day)) > HOOK_DAYS:
			continue
		var says: Array = (line(lid).get("hook", {}) as Dictionary).get("town", [])
		for n in range(int(run.get("hook_n", 0)), says.size()):
			var text := fmt(s, run, String(says[n]))
			if (speaker != "" and text.contains(speaker)) or not _still_so(snap, run, {}, String(says[n])):
				continue
			return {"line": lid, "n": n, "text": text, "hook": true}
	zzt = LoadTrace.zz(zzt, "story_engine.gd _hook_line:1044")
	return {}


## What the one who asks for him calls out the first time he comes by ("hook": "call"); "" when it has been called, or for a
## line he has taken up.
func call_line(s: int, line_id: String) -> String:
	var zzt := Time.get_ticks_usec()
	var run := run_of(s, line_id)
	zzt = LoadTrace.zz(zzt, "story_engine.gd call_line:1051")
	if String(run.get("state", "")) != "lead" or bool(run.get("called", false)):
		return ""
	zzt = LoadTrace.zz(zzt, "story_engine.gd call_line:1053")
	return fmt(s, run, String((line(line_id).get("hook", {}) as Dictionary).get("call", "")))


func called(s: int, line_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var run := run_of(s, line_id)
	zzt = LoadTrace.zz(zzt, "story_engine.gd called:1058")
	if not run.is_empty():
		run["called"] = true


func town_told(s: int, t: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var run := run_of(s, String(t.get("line", "")))
	zzt = LoadTrace.zz(zzt, "story_engine.gd town_told:1064")
	if not run.is_empty():
		run["hook_n" if bool(t.get("hook", false)) else "town_n"] = int(t["n"]) + 1
		run["town_day"] = day


## Does everybody `text` names still live, but for those the ending itself killed?
static func _still_so(snap: Dictionary, run: Dictionary, en: Dictionary, text: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var dead := {}
	zzt = LoadTrace.zz(zzt, "story_engine.gd _still_so:1072")
	for ef: Dictionary in en.get("effects", []):
		if String(ef.get("do", "")) == "kill":
			dead[String(ef.get("on", ""))] = true
	zzt = LoadTrace.zz(zzt, "story_engine.gd _still_so:1075")
	for r: Variant in en.get("gone", []):               # the ending came of their death
		dead[String(r)] = true
	zzt = LoadTrace.zz(zzt, "story_engine.gd _still_so:1077")
	for r: String in _placeholders(text):
		var who: Dictionary = (run.get("cast", {}) as Dictionary).get(r, {})
		if String(who.get("kind", "")) == "person" and not dead.has(r) and not StoryCast.alive(snap, int(who.get("ref", 0))):
			return false
	zzt = LoadTrace.zz(zzt, "story_engine.gd _still_so:1081")
	return true


## What the endings have left to be seen, for good: [{line, ending, at, off, prop, prompt, title, look}], the last ending of
## each line (from the shared record, so it stands for everybody and through a save).
func marks_left() -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "story_engine.gd marks_left:1088")
	var seen := {}
	zzt = LoadTrace.zz(zzt, "story_engine.gd marks_left:1089")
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
	zzt = LoadTrace.zz(zzt, "story_engine.gd marks_left:1105")
	return out


## Has a great line slot `s` today: taken up, spoken or ended today, its next meeting due today, or a word about its end?
## (OneVoice: on such a day the town's quarrels and the roads leave him alone.)
func story_day(s: int) -> bool:
	var zzt := Time.get_ticks_usec()
	for run: Dictionary in runs(s).values():
		var h: Array = run.get("history", [])
		match String(run.get("state", "")):
			"active":
				if int(run.get("started", -1)) == day or (not h.is_empty() and int(h[-1][0]) == day) \
						or int(run.get("stage_day", -1)) >= 0 and due_day(run) == day:
					return true
			"done":
				if int(run.get("ended", -1)) == day or (int(run.get("ended", -1)) + AFTER_DAYS == day and String(run.get("after", "")) in ["waiting", "met"]):
					return true
	zzt = LoadTrace.zz(zzt, "story_engine.gd story_day:1121")
	return false


## Ensures a slot exists (the provider calls it for the local slot before the first advance).
func join(s: int) -> void:
	var zzt := Time.get_ticks_usec()
	_slot(s)


func _watch(snap: Dictionary, s: int, run: Dictionary, d: int) -> void:
	var zzt := Time.get_ticks_usec()
	var def := line(String(run["line"]))
	zzt = LoadTrace.zz(zzt, "story_engine.gd _watch:1131")
	var cast: Dictionary = run["cast"]
	zzt = LoadTrace.zz(zzt, "story_engine.gd _watch:1132")
	var events: Array[String] = []
	zzt = LoadTrace.zz(zzt, "story_engine.gd _watch:1133")
	var role_ids: Array = cast.keys()
	zzt = LoadTrace.zz(zzt, "story_engine.gd _watch:1134")
	role_ids.sort()
	zzt = LoadTrace.zz(zzt, "story_engine.gd _watch:1135")
	for r: String in role_ids:
		var e: Dictionary = cast[r]
		if String(e.get("kind", "")) == "person" and not StoryCast.alive(snap, int(e.get("ref", 0))):
			events.append("dead:" + r)
	zzt = LoadTrace.zz(zzt, "story_engine.gd _watch:1139")
	var now := _watch_state(snap, cast)
	zzt = LoadTrace.zz(zzt, "story_engine.gd _watch:1140")
	var was: Dictionary = run.get("world", {})
	zzt = LoadTrace.zz(zzt, "story_engine.gd _watch:1141")
	if (bool(now["fallen"]) and not bool(was.get("fallen", false))) or (int(was.get("owner", 0)) != 0 and int(now["owner"]) != int(was.get("owner", 0))):
		events.append("town_fallen")
	zzt = LoadTrace.zz(zzt, "story_engine.gd _watch:1143")
	if int(now["enemy"]) != 0 and int(now["enemy"]) == int(was.get("enemy", 0)):
		if bool(now["at_war"]) and not bool(was.get("at_war", false)):
			events.append("war")
		elif not bool(now["at_war"]) and bool(was.get("at_war", false)):
			events.append("peace")
	zzt = LoadTrace.zz(zzt, "story_engine.gd _watch:1148")
	if int(was.get("ruler", 0)) != 0 and int(now["ruler"]) != int(was.get("ruler", 0)):
		events.append("ruler_changed")
	zzt = LoadTrace.zz(zzt, "story_engine.gd _watch:1150")
	run["world"] = now
	zzt = LoadTrace.zz(zzt, "story_engine.gd _watch:1151")
	for ev: String in events:
		if not (String(run.get("state", "")) in ["lead", "active"]):
			return
		_answer(snap, s, run, def, ev, d)


## The line's rule for one world event, else the default (a dead cast member is recast by the same rule; if the
## line forbids it or nobody fits, the line ends in its orphan ending).
func _answer(snap: Dictionary, s: int, run: Dictionary, def: Dictionary, ev: String, d: int) -> void:
	var zzt := Time.get_ticks_usec()
	var rule := {}
	zzt = LoadTrace.zz(zzt, "story_engine.gd _answer:1161")
	for a_v: Variant in def.get("adapt", []):
		var a: Dictionary = a_v
		if String(a.get("when", "")) == ev:
			rule = a
			break
	zzt = LoadTrace.zz(zzt, "story_engine.gd _answer:1166")
	var lead := String(run.get("state", "")) == "lead"
	zzt = LoadTrace.zz(zzt, "story_engine.gd _answer:1167")
	if ev.begins_with("dead:"):
		var role := ev.substr(5)
		var old_name := String(((run["cast"] as Dictionary).get(role, {}) as Dictionary).get("name", ""))
		if lead or rule.is_empty() or rule.has("recast"):
			var spec: Dictionary = (def.get("roles", {}) as Dictionary).get(role, {})
			var taken := {}
			for e: Dictionary in (run["cast"] as Dictionary).values():
				if String(e.get("kind", "")) == "person":
					taken[int(e["ref"])] = true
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
			return
	zzt = LoadTrace.zz(zzt, "story_engine.gd _answer:1190")
	if lead:
		# a lead that has not been taken up only re-reads the world
		return
	zzt = LoadTrace.zz(zzt, "story_engine.gd _answer:1193")
	if rule.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "story_engine.gd _answer:1195")
	if rule.has("note"):
		_note(s, run, d, fmt(s, run, String(rule["note"])))
	zzt = LoadTrace.zz(zzt, "story_engine.gd _answer:1197")
	if rule.has("effects"):
		_queue(s, run, rule["effects"], d)
	zzt = LoadTrace.zz(zzt, "story_engine.gd _answer:1199")
	if String(run.get("stage", "")) in (rule.get("not_at", []) as Array):
		return                                   # past the point where it would send him ("not_at": [stages]): it is only told
	zzt = LoadTrace.zz(zzt, "story_engine.gd _answer:1201")
	if rule.has("goto"):
		_enter(s, run, String(rule["goto"]), d)
	elif rule.has("end"):
		_finish(s, run, String(rule["end"]), d)


func _tick_clock(s: int, run: Dictionary, d: int) -> void:
	var zzt := Time.get_ticks_usec()
	var due := int(run.get("clock_due", -1))
	zzt = LoadTrace.zz(zzt, "story_engine.gd _tick_clock:1209")
	if due < 0 or d < due:
		return
	zzt = LoadTrace.zz(zzt, "story_engine.gd _tick_clock:1211")
	var st := stage_of(run)
	zzt = LoadTrace.zz(zzt, "story_engine.gd _tick_clock:1212")
	var clock: Dictionary = st.get("clock", {})
	zzt = LoadTrace.zz(zzt, "story_engine.gd _tick_clock:1213")
	if clock.is_empty():
		run["clock_due"] = -1
		return
	zzt = LoadTrace.zz(zzt, "story_engine.gd _tick_clock:1216")
	_note(s, run, d, fmt(s, run, String(clock.get("text", ""))))
	zzt = LoadTrace.zz(zzt, "story_engine.gd _tick_clock:1217")
	_queue(s, run, clock.get("effects", []), d)
	zzt = LoadTrace.zz(zzt, "story_engine.gd _tick_clock:1218")
	_hist(run, d, String(run["stage"]), "clock")
	zzt = LoadTrace.zz(zzt, "story_engine.gd _tick_clock:1219")
	_go(s, run, String(clock["next"]), d)


func _offer_lead(snap: Dictionary, s: int, d: int) -> void:
	var zzt := Time.get_ticks_usec()
	var sl := _slot(s)
	zzt = LoadTrace.zz(zzt, "story_engine.gd _offer_lead:1224")
	var cur := String(sl.get("lead", ""))
	zzt = LoadTrace.zz(zzt, "story_engine.gd _offer_lead:1225")
	if cur != "" and String(run_of(s, cur).get("state", "")) == "lead":
		return
	zzt = LoadTrace.zz(zzt, "story_engine.gd _offer_lead:1227")
	sl["lead"] = ""
	zzt = LoadTrace.zz(zzt, "story_engine.gd _offer_lead:1228")
	if active_count(s) >= MAX_ACTIVE or d < int(sl.get("next_lead_day", -1)):
		return
	zzt = LoadTrace.zz(zzt, "story_engine.gd _offer_lead:1230")
	var hushed := quiet(s, d * TICKS_PER_DAY + posmod(now_min, TICKS_PER_DAY) if now_min >= 0 else -1)
	zzt = LoadTrace.zz(zzt, "story_engine.gd _offer_lead:1231")
	var best := ""
	zzt = LoadTrace.zz(zzt, "story_engine.gd _offer_lead:1232")
	var best_p := 1 << 30
	zzt = LoadTrace.zz(zzt, "story_engine.gd _offer_lead:1233")
	for lid: String in line_ids():
		if not run_of(s, lid).is_empty() or lid in (_passed.get(s, []) as Array):
			continue
		var def := line(lid)
		if not requires_met(snap, def):
			continue
		if hushed and not bool((def.get("lead", {}) as Dictionary).get("first_hour", false)):
			continue
		var p := int((def.get("lead", {}) as Dictionary).get("priority", 50))
		if p < best_p:
			best_p = p
			best = lid
	zzt = LoadTrace.zz(zzt, "story_engine.gd _offer_lead:1245")
	if best == "" and not (_passed.get(s, []) as Array).is_empty():
		_passed.erase(s)                 # all have been named: the first of them comes round again
		_offer_lead(snap, s, d)
		return
	zzt = LoadTrace.zz(zzt, "story_engine.gd _offer_lead:1249")
	if best == "":
		return
	zzt = LoadTrace.zz(zzt, "story_engine.gd _offer_lead:1251")
	var def := line(best)
	zzt = LoadTrace.zz(zzt, "story_engine.gd _offer_lead:1252")
	var cast := cast_line(snap, best)
	zzt = LoadTrace.zz(zzt, "story_engine.gd _offer_lead:1253")
	var past: Dictionary = snap.get("past", {})
	zzt = LoadTrace.zz(zzt, "story_engine.gd _offer_lead:1254")
	var vars := {"past": String(past.get("preset", "")), "tie": String(past.get("tie", "")), "family": String(past.get("family", ""))}
	zzt = LoadTrace.zz(zzt, "story_engine.gd _offer_lead:1255")
	var run := {"line": best, "state": "lead", "stage": String(def["start"]), "cast": cast, "vars": vars, "started": d, "stage_day": d,
		"set": posmod(RealmRng.hash_string("%d:%s:set" % [seed_v, best]), maxi(1, (def.get("sets", []) as Array).size())),
		"clock_due": -1, "history": [], "ending": "", "notes": [], "world": _watch_state(snap, cast), "seen": d}
	zzt = LoadTrace.zz(zzt, "story_engine.gd _offer_lead:1258")
	runs(s)[best] = run
	zzt = LoadTrace.zz(zzt, "story_engine.gd _offer_lead:1259")
	sl["lead"] = best


# ------------------------------------------------------------------ stages

func stage_of(run: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (line(String(run.get("line", ""))).get("stages", {}) as Dictionary).get(String(run.get("stage", "")), {})


## The day this run's meeting is offered: its wait over, and for a stage whose hours are the market's ("hours": "market") the
## market day from then on. Missed, it is the next one's.
func due_day(run: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var st := stage_of(run)
	zzt = LoadTrace.zz(zzt, "story_engine.gd due_day:1272")
	var d := int(run.get("stage_day", 0)) + int(st.get("wait_days", 0))
	zzt = LoadTrace.zz(zzt, "story_engine.gd due_day:1273")
	var sp := span(String(st.get("hours", "")))
	zzt = LoadTrace.zz(zzt, "story_engine.gd due_day:1274")
	if not bool(sp.get("market_day", false)):
		return d
	zzt = LoadTrace.zz(zzt, "story_engine.gd due_day:1276")
	d = maxi(d, day)
	zzt = LoadTrace.zz(zzt, "story_engine.gd due_day:1277")
	if d == day and hour() >= float(sp.get("to", 24.0)):
		d += 1
	zzt = LoadTrace.zz(zzt, "story_engine.gd due_day:1279")
	return d + posmod(market_at - d, market_every)


## Is this run's current meeting offered today? (active or lead, and its wait is over)
func ready(run: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	if not (String(run.get("state", "")) in ["lead", "active"]):
		return false
	zzt = LoadTrace.zz(zzt, "story_engine.gd ready:1286")
	var st := stage_of(run)
	zzt = LoadTrace.zz(zzt, "story_engine.gd ready:1287")
	if st.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "story_engine.gd ready:1289")
	if day < due_day(run):
		return false
	zzt = LoadTrace.zz(zzt, "story_engine.gd ready:1291")
	return minutes_to_hours(st) == 0


## Game minutes until a run's meeting is offered (its days, then its hours; a day meeting: from the hour he would be there,
## MEET_HOUR), 0 when it is now. What "along" passes.
func minutes_to_meeting(run: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	if now_min < 0 or ready(run):
		return 0
	zzt = LoadTrace.zz(zzt, "story_engine.gd minutes_to_meeting:1299")
	var st := stage_of(run)
	zzt = LoadTrace.zz(zzt, "story_engine.gd minutes_to_meeting:1300")
	var from := MEET_HOUR if String(st.get("hours", "")) == "" else float(span(String(st["hours"])).get("from", MEET_HOUR)) + 0.25
	zzt = LoadTrace.zz(zzt, "story_engine.gd minutes_to_meeting:1301")
	var d := due_day(run)
	zzt = LoadTrace.zz(zzt, "story_engine.gd minutes_to_meeting:1302")
	return maxi(d * TICKS_PER_DAY + int(from * 60.0) - now_min, minutes_to_hours(st))


## The meetings offered to a slot today: [{line, stage, at, who: cast entry, lead}] (one lead at most).
func meetings(s: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "story_engine.gd meetings:1308")
	var ids: Array = runs(s).keys()
	zzt = LoadTrace.zz(zzt, "story_engine.gd meetings:1309")
	ids.sort()
	# what he has agreed to comes first: two at one place share it, and a new asker must not stand before the one he is to meet
	zzt = LoadTrace.zz(zzt, "story_engine.gd meetings:1311")
	ids = ids.filter(func(l: String) -> bool: return String(runs(s)[l].get("state", "")) != "lead") + ids.filter(func(l: String) -> bool: return String(runs(s)[l].get("state", "")) == "lead")
	zzt = LoadTrace.zz(zzt, "story_engine.gd meetings:1312")
	for lid: String in ids:
		var run: Dictionary = runs(s)[lid]
		if not ready(run):
			continue
		if String(run["state"]) == "lead" and quiet(s) and not bool((line(lid).get("lead", {}) as Dictionary).get("first_hour", false)):
			continue
		var st := stage_of(run)
		out.append({"line": lid, "stage": String(run["stage"]), "at": String(st.get("at", "")), "who": (run["cast"] as Dictionary).get(String(st.get("who", "")), {}),
			"role": String(st.get("who", "")), "lead": String(run["state"]) == "lead"})
	zzt = LoadTrace.zz(zzt, "story_engine.gd meetings:1321")
	for lid: String in ids:          # last: a word about something that is over never takes the place of a meeting
		var run: Dictionary = runs(s)[lid]
		if String(run.get("state", "")) == "done" and String(run.get("after", "")) == "waiting":
			var af := after_of(run)
			out.append({"line": lid, "stage": String(run["stage"]), "at": String(af.get("at", "")), "who": (run["cast"] as Dictionary).get(String(af.get("who", "")), {}),
				"role": String(af.get("who", "")), "lead": false, "after": true})
	zzt = LoadTrace.zz(zzt, "story_engine.gd meetings:1327")
	return out


func _enter(s: int, run: Dictionary, sid: String, d: int) -> void:
	var zzt := Time.get_ticks_usec()
	run["stage"] = sid
	zzt = LoadTrace.zz(zzt, "story_engine.gd _enter:1332")
	run["stage_day"] = d
	zzt = LoadTrace.zz(zzt, "story_engine.gd _enter:1333")
	var st := stage_of(run)
	zzt = LoadTrace.zz(zzt, "story_engine.gd _enter:1334")
	var clock: Dictionary = st.get("clock", {})
	zzt = LoadTrace.zz(zzt, "story_engine.gd _enter:1335")
	run["clock_due"] = due_day(run) + int(clock.get("days", 0)) if not clock.is_empty() else -1


func _go(s: int, run: Dictionary, target: String, d: int) -> void:
	var zzt := Time.get_ticks_usec()
	if target.begins_with("end:"):
		var en := target.substr(4)
		if en in BUILTIN_ENDS:
			_close(s, run, en, d, true)
		else:
			_finish(s, run, en, d)
	else:
		_enter(s, run, target, d)


func _hist(run: Dictionary, d: int, stage: String, choice: String) -> void:
	var zzt := Time.get_ticks_usec()
	var h: Array = run["history"]
	zzt = LoadTrace.zz(zzt, "story_engine.gd _hist:1351")
	h.append([d, stage, choice])
	zzt = LoadTrace.zz(zzt, "story_engine.gd _hist:1352")
	if h.size() > MAX_HISTORY:
		h.remove_at(0)


func _note(_s: int, run: Dictionary, d: int, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	if text == "":
		return
	zzt = LoadTrace.zz(zzt, "story_engine.gd _note:1359")
	var n: Array = run["notes"]
	zzt = LoadTrace.zz(zzt, "story_engine.gd _note:1360")
	n.append({"day": d, "text": text})
	zzt = LoadTrace.zz(zzt, "story_engine.gd _note:1361")
	if n.size() > MAX_NOTES:
		n.remove_at(0)


## Effects a clock or the world fired while the player was elsewhere: the provider drains and applies them.
func _queue(s: int, run: Dictionary, effects: Variant, d: int) -> void:
	var zzt := Time.get_ticks_usec()
	if not (effects is Array) or (effects as Array).is_empty():
		return
	zzt = LoadTrace.zz(zzt, "story_engine.gd _queue:1369")
	var world := _apply_pure(s, run, effects)
	zzt = LoadTrace.zz(zzt, "story_engine.gd _queue:1370")
	if not world.is_empty():
		(_slot(s)["outbox"] as Array).append({"line": String(run["line"]), "day": d, "effects": world, "cast": (run["cast"] as Dictionary).duplicate(true)})


func drain(s: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = (_slot(s)["outbox"] as Array).duplicate(true)
	zzt = LoadTrace.zz(zzt, "story_engine.gd drain:1376")
	(_slot(s)["outbox"] as Array).clear()
	zzt = LoadTrace.zz(zzt, "story_engine.gd drain:1377")
	return out


## Applies the effects this model owns and returns the rest (with their role resolved to a cast entry).
func _apply_pure(s: int, run: Dictionary, effects: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "story_engine.gd _apply_pure:1383")
	var lid := String(run.get("line", ""))
	zzt = LoadTrace.zz(zzt, "story_engine.gd _apply_pure:1384")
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
				if ef.has("text"):
					ef["text"] = fmt(s, run, String(ef["text"]))
				out.append(ef)
	zzt = LoadTrace.zz(zzt, "story_engine.gd _apply_pure:1413")
	return out


func _close(s: int, run: Dictionary, how: String, d: int, by_player: bool) -> void:
	var zzt := Time.get_ticks_usec()
	run["state"] = how
	zzt = LoadTrace.zz(zzt, "story_engine.gd _close:1418")
	run["ending"] = how
	zzt = LoadTrace.zz(zzt, "story_engine.gd _close:1419")
	run["clock_due"] = -1
	zzt = LoadTrace.zz(zzt, "story_engine.gd _close:1420")
	run["ended"] = d
	zzt = LoadTrace.zz(zzt, "story_engine.gd _close:1421")
	var sl := _slot(s)
	zzt = LoadTrace.zz(zzt, "story_engine.gd _close:1422")
	if String(sl.get("lead", "")) == String(run["line"]):
		sl["lead"] = ""
	zzt = LoadTrace.zz(zzt, "story_engine.gd _close:1424")
	sl["next_lead_day"] = d + LEAD_GAP_DAYS
	zzt = LoadTrace.zz(zzt, "story_engine.gd _close:1425")
	if by_player:
		_hist(run, d, String(run["stage"]), how)


## The line ends in one of its endings: the ending's effects (marks, mood, songs, and the world effects queued for
## the provider), the shared record, and the next lead after a pause.
func _finish(s: int, run: Dictionary, en: String, d: int) -> void:
	var zzt := Time.get_ticks_usec()
	var def := line(String(run["line"]))
	zzt = LoadTrace.zz(zzt, "story_engine.gd _finish:1433")
	var e: Dictionary = (def.get("endings", {}) as Dictionary).get(en, {})
	zzt = LoadTrace.zz(zzt, "story_engine.gd _finish:1434")
	run["state"] = "done"
	zzt = LoadTrace.zz(zzt, "story_engine.gd _finish:1435")
	run["ending"] = en
	zzt = LoadTrace.zz(zzt, "story_engine.gd _finish:1436")
	run["clock_due"] = -1
	zzt = LoadTrace.zz(zzt, "story_engine.gd _finish:1437")
	run["ended"] = d
	zzt = LoadTrace.zz(zzt, "story_engine.gd _finish:1438")
	_queue(s, run, e.get("effects", []), d)
	zzt = LoadTrace.zz(zzt, "story_engine.gd _finish:1439")
	var nm := {}
	zzt = LoadTrace.zz(zzt, "story_engine.gd _finish:1440")
	for r: String in (run["cast"] as Dictionary).keys():
		nm[r] = String(((run["cast"] as Dictionary)[r] as Dictionary).get("name", ""))
	zzt = LoadTrace.zz(zzt, "story_engine.gd _finish:1442")
	endings.push_front({"line": String(run["line"]), "ending": en, "day": d, "slot": s, "names": nm, "set": int(run.get("set", 0))})
	zzt = LoadTrace.zz(zzt, "story_engine.gd _finish:1443")
	if endings.size() > MAX_ENDINGS:
		endings.resize(MAX_ENDINGS)
	zzt = LoadTrace.zz(zzt, "story_engine.gd _finish:1445")
	marks["%s.ending" % String(run["line"])] = en
	zzt = LoadTrace.zz(zzt, "story_engine.gd _finish:1446")
	var sl := _slot(s)
	zzt = LoadTrace.zz(zzt, "story_engine.gd _finish:1447")
	sl["next_lead_day"] = d + LEAD_GAP_DAYS
	zzt = LoadTrace.zz(zzt, "story_engine.gd _finish:1448")
	if String(sl.get("lead", "")) == String(run["line"]):
		sl["lead"] = ""


# ------------------------------------------------------------------ choices

## Does the slot meet a choice's needs? Returns "" or the reason key (purse, var, alive, dead, renown, mark).
func unmet(s: int, run: Dictionary, c: Dictionary, ctx: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var cost := int(c.get("cost", 0))
	zzt = LoadTrace.zz(zzt, "story_engine.gd unmet:1457")
	if cost > 0 and int(ctx.get("purse", 0)) < cost:  # theme-lint: ok (story data keys, Chronicle role tokens and the UI skin id, not words shown)
		return "purse"  # theme-lint: ok (story data keys, Chronicle role tokens and the UI skin id, not words shown)
	zzt = LoadTrace.zz(zzt, "story_engine.gd unmet:1459")
	var needs: Dictionary = c.get("needs", {})
	zzt = LoadTrace.zz(zzt, "story_engine.gd unmet:1460")
	var vars: Dictionary = run.get("vars", {})
	zzt = LoadTrace.zz(zzt, "story_engine.gd unmet:1461")
	for k: String in (needs.get("var", {}) as Dictionary).keys():
		if vars.get(k, null) != (needs["var"] as Dictionary)[k]:
			return "var"
	zzt = LoadTrace.zz(zzt, "story_engine.gd unmet:1464")
	for k: String in (needs.get("var_min", {}) as Dictionary).keys():
		if int(vars.get(k, 0)) < int((needs["var_min"] as Dictionary)[k]):
			return "var"
	zzt = LoadTrace.zz(zzt, "story_engine.gd unmet:1467")
	for k: String in (needs.get("not_var", {}) as Dictionary).keys():
		if vars.get(k, null) == (needs["not_var"] as Dictionary)[k]:
			return "var"
	zzt = LoadTrace.zz(zzt, "story_engine.gd unmet:1470")
	if needs.has("renown") and int(_slot(s).get("renown", 0)) < int(needs["renown"]):
		return "renown"
	zzt = LoadTrace.zz(zzt, "story_engine.gd unmet:1472")
	for k: String in (needs.get("mark", {}) as Dictionary).keys():
		if marks.get(k, null) != (needs["mark"] as Dictionary)[k]:
			return "mark"
	zzt = LoadTrace.zz(zzt, "story_engine.gd unmet:1475")
	if needs.has("purse") and int(ctx.get("purse", 0)) < int(needs["purse"]):  # theme-lint: ok (story data keys, Chronicle role tokens and the UI skin id, not words shown)
		return "purse"  # theme-lint: ok (story data keys, Chronicle role tokens and the UI skin id, not words shown)
	zzt = LoadTrace.zz(zzt, "story_engine.gd unmet:1477")
	return ""


## The choices a slot sees at the run's current stage: [{id, text, hint, enabled, why, cost}] (hidden ones left out).
func choices_of(s: int, run: Dictionary, ctx: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "story_engine.gd choices_of:1483")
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
	zzt = LoadTrace.zz(zzt, "story_engine.gd choices_of:1496")
	return out


## Whether a choice is a crime or a cruelty: the writer says so (`harm`), or its own deed is a harmful one.
static func harms(c: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	if bool(c.get("harm", false)):
		return true
	zzt = LoadTrace.zz(zzt, "story_engine.gd harms:1503")
	for ef: Variant in (c.get("effects", []) as Array):
		if ef is Dictionary and String((ef as Dictionary).get("do", "")) == "deed" and DeedJudge.is_harmful(StringName(String((ef as Dictionary).get("kind", "")).capitalize())):
			return true
	zzt = LoadTrace.zz(zzt, "story_engine.gd harms:1506")
	return false


## The odds of a check: base + per-var weights, clamped 0.05..0.95.
func odds(run: Dictionary, chk: Dictionary) -> float:
	var zzt := Time.get_ticks_usec()
	var p := float(chk.get("base", 0.5))
	zzt = LoadTrace.zz(zzt, "story_engine.gd odds:1512")
	var vars: Dictionary = run.get("vars", {})
	zzt = LoadTrace.zz(zzt, "story_engine.gd odds:1513")
	for k: String in (chk.get("vars", {}) as Dictionary).keys():
		p += float((chk["vars"] as Dictionary)[k]) * float(vars.get(k, 0))
	zzt = LoadTrace.zz(zzt, "story_engine.gd odds:1515")
	return clampf(p, 0.05, 0.95)


## The player takes a choice at a run's current stage. ctx: {purse}. Returns {ok, why, text, effects (for the
## provider to apply, cost first), next, ending, fight}. A choice the stage does not offer, a run not ready, or an
## unmet need is refused and changes nothing.
func choose(s: int, line_id: String, choice_id: String, ctx: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var run := run_of(s, line_id)
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1523")
	if run.is_empty() or not ready(run):
		return {"ok": false, "why": "not_ready"}
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1525")
	var c := {}
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1526")
	for c_v: Variant in stage_of(run).get("choices", []):
		if String((c_v as Dictionary).get("id", "")) == choice_id:
			c = c_v
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1529")
	if c.is_empty():
		return {"ok": false, "why": "bad_choice"}
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1531")
	var why := unmet(s, run, c, ctx)
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1532")
	if why != "":
		return {"ok": false, "why": why}
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1534")
	var d := day
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1535")
	var stage_id := String(run["stage"])
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1536")
	var lead := String(run["state"]) == "lead"
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1537")
	var target := String(c.get("next", ""))
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1538")
	var res := {"ok": true, "why": "", "line": line_id, "stage": stage_id, "choice": choice_id, "effects": [], "fight": {}}
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1539")
	if lead and target != "end:refused" and not bool(c.get("stay", false)):
		run["state"] = "active"
		run["started"] = d
		var sl := _slot(s)
		if String(sl.get("lead", "")) == line_id:
			sl["lead"] = ""
		sl["next_lead_day"] = d + LEAD_GAP_DAYS
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1546")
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
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1556")
	if c.has("fight"):
		var f: Dictionary = (c["fight"] as Dictionary).duplicate(true)
		f["cast"] = ((run["cast"] as Dictionary).get(String(f.get("role", "")), {}) as Dictionary).duplicate()
		run["fight"] = {"choice": choice_id, "stage": stage_id, "win": String(f["win"]), "lose": String(f["lose"])}
		res["fight"] = f
		target = ""
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1562")
	var effs: Array = []
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1563")
	if int(c.get("cost", 0)) > 0:
		effs.append({"do": "purse", "by": -int(c["cost"])})  # theme-lint: ok (story data keys, Chronicle role tokens and the UI skin id, not words shown)
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1565")
	effs.append_array(c.get("effects", []))
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1566")
	(run["vars"] as Dictionary).merge(c.get("set", {}), true)
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1567")
	res["effects"] = _apply_pure(s, run, effs)
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1568")
	res["text"] = fmt(s, run, String(c.get("result", "")), {"cost": int(c.get("cost", 0))})
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1569")
	if c.has("check"):                    # which way it went is said there and then
		var fell := fmt(s, run, String((c["check"] as Dictionary).get("won" if bool(res["won"]) else "lost", "")))
		res["text"] = " ".join([String(res["text"]), fell].filter(func(x: String) -> bool: return x != ""))
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1572")
	_hist(run, d, stage_id, choice_id)
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1573")
	if target != "" and not bool(c.get("stay", false)):
		_go(s, run, target, d)
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1575")
	res["next"] = target
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1576")
	res["state"] = String(run["state"])
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1577")
	res["ending"] = String(run.get("ending", ""))
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1578")
	if String(run["state"]) == "done":
		res["effects"].append_array(drain_line(s, line_id))
	zzt = LoadTrace.zz(zzt, "story_engine.gd choose:1580")
	return res


## The fight a choice started was won or lost: the run moves on.
func fight_over(s: int, line_id: String, won: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var run := run_of(s, line_id)
	zzt = LoadTrace.zz(zzt, "story_engine.gd fight_over:1586")
	var f: Dictionary = run.get("fight", {})
	zzt = LoadTrace.zz(zzt, "story_engine.gd fight_over:1587")
	if run.is_empty() or f.is_empty():
		return {"ok": false, "why": "no_fight"}
	zzt = LoadTrace.zz(zzt, "story_engine.gd fight_over:1589")
	run.erase("fight")
	zzt = LoadTrace.zz(zzt, "story_engine.gd fight_over:1590")
	_hist(run, day, String(f["stage"]), "won" if won else "lost")
	zzt = LoadTrace.zz(zzt, "story_engine.gd fight_over:1591")
	_go(s, run, String(f["win"] if won else f["lose"]), day)
	zzt = LoadTrace.zz(zzt, "story_engine.gd fight_over:1592")
	var effs := drain_line(s, line_id) if String(run["state"]) == "done" else []
	zzt = LoadTrace.zz(zzt, "story_engine.gd fight_over:1593")
	return {"ok": true, "won": won, "state": String(run["state"]), "ending": String(run.get("ending", "")), "effects": effs}


## Takes the queued world effects of one line out of the outbox (an ending reached by a choice is applied at once).
func drain_line(s: int, line_id: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var keep: Array = []
	zzt = LoadTrace.zz(zzt, "story_engine.gd drain_line:1599")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "story_engine.gd drain_line:1600")
	for o: Dictionary in (_slot(s)["outbox"] as Array):
		if String(o.get("line", "")) == line_id:
			out.append_array(o.get("effects", []))
		else:
			keep.append(o)
	zzt = LoadTrace.zz(zzt, "story_engine.gd drain_line:1605")
	_slot(s)["outbox"] = keep
	zzt = LoadTrace.zz(zzt, "story_engine.gd drain_line:1606")
	return out


## The player puts a line down (the journal's "leave this"): it closes as "left"; nothing nags.
func leave(s: int, line_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var run := run_of(s, line_id)
	zzt = LoadTrace.zz(zzt, "story_engine.gd leave:1612")
	if run.is_empty() or not (String(run.get("state", "")) in ["lead", "active"]):
		return {"ok": false, "why": "not_open"}
	zzt = LoadTrace.zz(zzt, "story_engine.gd leave:1614")
	_close(s, run, "refused" if String(run["state"]) == "lead" else "left", day, true)
	zzt = LoadTrace.zz(zzt, "story_engine.gd leave:1615")
	return {"ok": true, "state": String(run["state"])}


# ------------------------------------------------------------------ the town's own matter: the board and the talk

## The leads and open lines of a slot that hang on the notice board (lead.notice): [{line, title, offer, objective, days, taken}].
func board(s: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "story_engine.gd board:1623")
	var ids: Array = runs(s).keys()
	zzt = LoadTrace.zz(zzt, "story_engine.gd board:1624")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "story_engine.gd board:1625")
	for lid: String in ids:
		var run: Dictionary = runs(s)[lid]
		var lead: Dictionary = line(lid).get("lead", {})
		var nt: Dictionary = lead.get("notice", {})
		if nt.is_empty() or not (String(run.get("state", "")) in ["lead", "active"]):
			continue
		var by := int(run.get("started", day)) + int((lead.get("settles", {}) as Dictionary).get("days", 0))
		if not _untouched(run):
			by = int(run.get("clock_due", -1)) if int(run.get("clock_due", -1)) >= 0 else day
		out.append({"line": lid, "title": fmt(s, run, String(nt["title"])), "offer": fmt(s, run, String(nt["text"])), "objective": fmt(s, run, String(nt["objective"])),
			"days": maxi(0, by - day), "taken": String(run["state"]) == "active"})
	zzt = LoadTrace.zz(zzt, "story_engine.gd board:1636")
	return out


## A lead, or a line taken off the board whose first meeting has not been had yet.
static func _untouched(run: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return String(run.get("state", "")) == "lead" or (String(run.get("state", "")) == "active" and String(run.get("stage", "")) == String(line(String(run["line"])).get("start", "")))


## The player takes a posted lead off the board: the line is open and its first meeting still to come. False when none waits.
func take_up(s: int, line_id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var run := run_of(s, line_id)
	zzt = LoadTrace.zz(zzt, "story_engine.gd take_up:1647")
	if String(run.get("state", "")) != "lead" or ((line(line_id).get("lead", {}) as Dictionary).get("notice", {}) as Dictionary).is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "story_engine.gd take_up:1649")
	run["state"] = "active"
	zzt = LoadTrace.zz(zzt, "story_engine.gd take_up:1650")
	run["started"] = day
	zzt = LoadTrace.zz(zzt, "story_engine.gd take_up:1651")
	var sl := _slot(s)
	zzt = LoadTrace.zz(zzt, "story_engine.gd take_up:1652")
	if String(sl.get("lead", "")) == line_id:
		sl["lead"] = ""
	zzt = LoadTrace.zz(zzt, "story_engine.gd take_up:1654")
	sl["next_lead_day"] = day + LEAD_GAP_DAYS
	zzt = LoadTrace.zz(zzt, "story_engine.gd take_up:1655")
	_hist(run, day, String(run["stage"]), "board")
	zzt = LoadTrace.zz(zzt, "story_engine.gd take_up:1656")
	_enter(s, run, String(run["stage"]), day)
	zzt = LoadTrace.zz(zzt, "story_engine.gd take_up:1657")
	return true


## What the whole town knows of a matter of its own (a line with "town_talk"): {quarrel: open | settled, quarrel_a, quarrel_b,
## quarrel_over, quarrel_end}, the first slot's that has one; {} without one, and TALK_DAYS after it was settled.
func town_facts() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var slot_ids: Array = slots.keys()
	zzt = LoadTrace.zz(zzt, "story_engine.gd town_facts:1664")
	slot_ids.sort()
	zzt = LoadTrace.zz(zzt, "story_engine.gd town_facts:1665")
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
	zzt = LoadTrace.zz(zzt, "story_engine.gd town_facts:1677")
	return {}


# ------------------------------------------------------------------ the journal

## One entry per line the slot has met: {line, title, who, where, why, state, stage, clock_days, ending, ending_text,
## notes}. Who and where are the current meeting's; why is the stage's journal line.
func journal(s: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "story_engine.gd journal:1686")
	var ids: Array = runs(s).keys()
	zzt = LoadTrace.zz(zzt, "story_engine.gd journal:1687")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "story_engine.gd journal:1688")
	for lid: String in ids:
		var run: Dictionary = runs(s)[lid]
		var def := line(lid)
		if def.is_empty():
			if String(run["state"]) == "active":
				out.append({"line": lid, "title": lid, "state": "asleep", "stage": String(run["stage"]), "who": "", "where": "", "why": word("asleep"), "clock_days": -1})
			continue
		var st := stage_of(run)
		var who: Dictionary = (run["cast"] as Dictionary).get(String(st.get("who", "")), {})
		var e := {"line": lid, "title": String(def.get("title", lid)), "state": String(run["state"]), "stage": String(run["stage"]),
			"act": int(st.get("act", 1)), "who": String(who.get("name", "")), "where": where_of(st), "hours": String(st.get("hours", "")),
			"why": fmt(s, run, String(st.get("journal", ""))), "clock_days": maxi(0, int(run.get("clock_due", -1)) - day) if int(run.get("clock_due", -1)) >= 0 else -1,
			"waiting_days": maxi(0, due_day(run) - day), "ending": String(run.get("ending", "")), "notes": (run.get("notes", []) as Array).duplicate(true)}
		var en: Dictionary = (def.get("endings", {}) as Dictionary).get(String(run.get("ending", "")), {})
		if not en.is_empty():
			e["ending_title"] = fmt(s, run, String(en.get("title", "")))
			e["ending_text"] = fmt(s, run, String(en.get("text", "")))
		out.append(e)
	zzt = LoadTrace.zz(zzt, "story_engine.gd journal:1706")
	return out


## What the world looks like after the stories (the bots' "a year later" and the doc): marks, mood, price, songs.
func world_report() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"marks": marks.duplicate(true), "mood": mood, "price_bp": price_bp, "good_bp": good_bp.duplicate(), "songs": songs.size(), "endings": endings.size()}


# ------------------------------------------------------------------ save (LAIR, mixed; docs/SAVES.md)

func save_chunk_tag() -> String:
	var zzt := Time.get_ticks_usec()
	return "LAIR"


func save_chunk_scope() -> String:
	var zzt := Time.get_ticks_usec()
	return "mixed"


func on_join_slot(slot_i: int, _person_id: int = 0, _tick: int = 0) -> void:
	var zzt := Time.get_ticks_usec()
	_slot(slot_i)


func on_leave_slot(slot_i: int) -> void:
	var zzt := Time.get_ticks_usec()
	slots.erase(slot_i)


func save_shared_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return RealmRng.encode_json_safe({"schema_version": SCHEMA_VERSION, "day": day, "seed": seed_v, "marks": marks.duplicate(true),
		"endings": endings.duplicate(true), "songs": songs.duplicate(true), "mood": mood, "price_bp": price_bp, "good_bp": good_bp.duplicate(), "names": names.duplicate(), "now_min": now_min}, false)


func load_shared_dict(d_in: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var dec: Dictionary = RealmRng.decode_json_safe_checked(d_in) if d_in is Dictionary else {"ok": false}
	zzt = LoadTrace.zz(zzt, "story_engine.gd load_shared_dict:1739")
	var d: Variant = dec["value"] if bool(dec.get("ok", false)) else (d_in if d_in is Dictionary else null)
	zzt = LoadTrace.zz(zzt, "story_engine.gd load_shared_dict:1740")
	if not (d is Dictionary) or int((d as Dictionary).get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "LAIR.stories: bad schema"}
	zzt = LoadTrace.zz(zzt, "story_engine.gd load_shared_dict:1742")
	var dd: Dictionary = d
	zzt = LoadTrace.zz(zzt, "story_engine.gd load_shared_dict:1743")
	day = int(dd.get("day", -1))
	zzt = LoadTrace.zz(zzt, "story_engine.gd load_shared_dict:1744")
	seed_v = int(dd.get("seed", 0))
	zzt = LoadTrace.zz(zzt, "story_engine.gd load_shared_dict:1745")
	marks = (dd.get("marks", {}) as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "story_engine.gd load_shared_dict:1746")
	endings = (dd.get("endings", []) as Array).duplicate(true)
	zzt = LoadTrace.zz(zzt, "story_engine.gd load_shared_dict:1747")
	for e: Variant in endings:
		if e is Dictionary:
			(e as Dictionary)["day"] = int((e as Dictionary).get("day", 0))
			(e as Dictionary)["slot"] = int((e as Dictionary).get("slot", 0))
			if (e as Dictionary).has("set"):
				e["set"] = int(e["set"])
	zzt = LoadTrace.zz(zzt, "story_engine.gd load_shared_dict:1753")
	songs = (dd.get("songs", []) as Array).duplicate(true)
	zzt = LoadTrace.zz(zzt, "story_engine.gd load_shared_dict:1754")
	for sg: Variant in songs:
		if sg is Dictionary:
			(sg as Dictionary)["day"] = int((sg as Dictionary).get("day", 0))
	zzt = LoadTrace.zz(zzt, "story_engine.gd load_shared_dict:1757")
	mood = clampi(int(dd.get("mood", 0)), -MOOD_CAP, MOOD_CAP)
	zzt = LoadTrace.zz(zzt, "story_engine.gd load_shared_dict:1758")
	price_bp = clampi(int(dd.get("price_bp", 0)), -PRICE_CAP_BP, PRICE_CAP_BP)
	zzt = LoadTrace.zz(zzt, "story_engine.gd load_shared_dict:1759")
	good_bp = {}
	zzt = LoadTrace.zz(zzt, "story_engine.gd load_shared_dict:1760")
	for g: Variant in (dd.get("good_bp", {}) as Dictionary):         # absent in an older save: no good has a price of its own
		good_bp[String(g)] = clampi(int(dd["good_bp"][g]), -PRICE_CAP_BP, PRICE_CAP_BP)
	zzt = LoadTrace.zz(zzt, "story_engine.gd load_shared_dict:1762")
	names = (dd.get("names", {}) as Dictionary).duplicate()
	zzt = LoadTrace.zz(zzt, "story_engine.gd load_shared_dict:1763")
	now_min = int(dd.get("now_min", -1))
	zzt = LoadTrace.zz(zzt, "story_engine.gd load_shared_dict:1764")
	return {"ok": true, "error": ""}


func to_dict(slot_i: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if slot_i < 0 or not slots.has(slot_i):
		return {}
	zzt = LoadTrace.zz(zzt, "story_engine.gd to_dict:1770")
	var sl: Dictionary = slots[slot_i]
	zzt = LoadTrace.zz(zzt, "story_engine.gd to_dict:1771")
	return RealmRng.encode_json_safe({"schema_version": SCHEMA_VERSION, "runs": (sl["runs"] as Dictionary).duplicate(true), "lead": String(sl["lead"]),
		"next_lead_day": int(sl["next_lead_day"]), "renown": int(sl["renown"]), "outbox": (sl["outbox"] as Array).duplicate(true), "you": String(sl.get("you", "")),
		"quiet_until": int(sl.get("quiet_until", -1)), "asked": bool(sl.get("asked", false))}, false)


const _RUN_INTS: Array[String] = ["started", "stage_day", "clock_due", "ended", "seen", "town_n", "town_day", "hook_n", "set"]


func from_dict(slot_v: Variant, d_in: Variant = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (slot_v is int):
		return {"ok": false, "error": "LAIR.stories needs a slot"}
	zzt = LoadTrace.zz(zzt, "story_engine.gd from_dict:1782")
	var s := int(slot_v)
	zzt = LoadTrace.zz(zzt, "story_engine.gd from_dict:1783")
	if not (d_in is Dictionary):
		return {"ok": false, "error": "LAIR[%d].stories is not a Dictionary" % s}
	zzt = LoadTrace.zz(zzt, "story_engine.gd from_dict:1785")
	if (d_in as Dictionary).is_empty():
		slots.erase(s)
		return {"ok": true, "error": ""}
	zzt = LoadTrace.zz(zzt, "story_engine.gd from_dict:1788")
	var dec: Dictionary = RealmRng.decode_json_safe_checked(d_in)
	zzt = LoadTrace.zz(zzt, "story_engine.gd from_dict:1789")
	var dd: Dictionary = dec["value"] if bool(dec.get("ok", false)) and dec["value"] is Dictionary else d_in
	zzt = LoadTrace.zz(zzt, "story_engine.gd from_dict:1790")
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "LAIR[%d].stories: bad schema" % s}
	zzt = LoadTrace.zz(zzt, "story_engine.gd from_dict:1792")
	var rs := {}
	zzt = LoadTrace.zz(zzt, "story_engine.gd from_dict:1793")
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
		for role: Variant in (r.get("cast", {}) as Dictionary).keys():
			var ce: Dictionary = (r["cast"] as Dictionary)[role]
			ce["ref"] = int(ce.get("ref", 0))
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
	zzt = LoadTrace.zz(zzt, "story_engine.gd from_dict:1821")
	var ob: Array = (dd.get("outbox", []) as Array).duplicate(true)
	zzt = LoadTrace.zz(zzt, "story_engine.gd from_dict:1822")
	for o: Variant in ob:
		(o as Dictionary)["day"] = int((o as Dictionary).get("day", 0))
	zzt = LoadTrace.zz(zzt, "story_engine.gd from_dict:1824")
	slots[s] = {"runs": rs, "lead": String(dd.get("lead", "")), "next_lead_day": int(dd.get("next_lead_day", -1)),
		"renown": int(dd.get("renown", 0)), "outbox": ob, "you": String(dd.get("you", "")),
		"quiet_until": int(dd.get("quiet_until", 0)), "asked": bool(dd.get("asked", false))}   # a save before the first-hour rule: no quiet
	zzt = LoadTrace.zz(zzt, "story_engine.gd from_dict:1827")
	return {"ok": true, "error": ""}


## A digest of the whole state (determinism and save checks).
func digest() -> String:
	var zzt := Time.get_ticks_usec()
	var ps: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "story_engine.gd digest:1833")
	for s: Variant in slots.keys():
		ps[str(s)] = to_dict(int(s))
	zzt = LoadTrace.zz(zzt, "story_engine.gd digest:1835")
	return RealmRng.canonical_json({"w": save_shared_dict(), "s": ps}).sha256_text()
