class_name JourneyForecast
extends VBoxContainer
## The forecast of New Journey (docs/GAME_PLAN.md 5.4 item 2): twenty years of the realm as the rules now stand, run
## apart in its own Chronicle on a worker, and told in words: how many realms are left, wars and towns that change hands,
## who goes hungry, and a warning when the realm would stand still or fall apart.
## Put on a page it does the rest itself: it waits until the rules, the seed and the realm rest for REST_S, says that it is
## looking ahead, and lets go of the run as soon as they change again, the page is hidden or it leaves the tree.
## The run touches nothing of the menu's: it has its own world, and the journey that then begins is grown afresh.

const Words := preload("res://ui/kit/screen_words.gd")
const RuleAdvice := preload("res://scenes/menu/rule_advice.gd")
const YEARS := 20
const REST_S := 0.7
const LOOK_S := 0.25
const KEEP := 12                       # forecasts remembered, so a page built anew does not run again

# The bounds of docs/VISION.md 4.2, over twenty years.
const COLLAPSE_PEOPLE := 0.5           # no collapse: at least half the people are left
const HUNGRY_SHARE := 0.25             # a quarter of all town-years in famine is a realm that starves
const STILL_TURNS := 5                 # fewer turns of power than this (wars, risings, fallen realms, towns taken): it stands still
                                       # (the six realms as they come have 9 or more, three seeds each)

signal advice_taken                    # a clashing rule was set right by the button here
signal reckoned(ok: bool, report: String)      # the realm is made and its rules weighed (the years come after)

static var _known: Dictionary = {}     # what was asked -> result
static var _running := 0               # workers at it now (tests)

var schema_config: M6SchemaConfig = null
var prologue: Callable = Callable()    # () -> int: the years before the journey's first day
var advice := true                     # rules the player set that clash are told here too, with a button that sets them right
var state := ""                        # "" | waiting | running | told | none
var result: Dictionary = {}
var _asked := 0
var _rest := 0.0
var _look := 0.0
var _job: Job = null
var _head: Label
var _body: Label
var _clashes: VBoxContainer
var _weighed := false                  # the clashes of what is asked now are told


## One run: made on the main thread, worked on a worker, read once `done`.
class Job extends RefCounted:
	var preset_path := ""
	var schema_path := ""
	var world_seed := 1
	var sets: Dictionary = {}
	var before := 0
	var years := YEARS
	var asked := 0
	var cancelled := false
	var done := false
	var year := 0
	var out: Dictionary = {}
	var weighed := false               # `ok` and `report` stand (they are written before it)
	var ok := false
	var report := ""                   # the Chronicle's rule report
	var task := -1
	var chronicle: Object = null       # its own, made for it and let go with it

	func run() -> void:
		var t0: int = Time.get_ticks_msec()
		var ch: Object = chronicle
		if not cancelled:
			ok = bool(ch.call(&"create_with", preset_path, world_seed, schema_path, sets))
			report = String(ch.call(&"get_rule_report"))
			weighed = true
			if ok:
				_years(ch)
			else:
				out = {"ok": false, "error": String(ch.call(&"get_error"))}
			out["report"] = report
		ch = null
		chronicle = null
		out["ms"] = Time.get_ticks_msec() - t0
		done = true
		JourneyForecast._gone.call_deferred(self)

	func _years(ch: Object) -> void:
		for _i: int in before:
			if cancelled:
				return
			ch.call(&"run_years", 1)
		var start: Dictionary = ch.call(&"get_summary")
		var owner: Dictionary = {}
		var towns: Array = ch.call(&"get_settlements")
		for t: Dictionary in towns:
			owner[int(t["id"])] = int(t["owner"])
		var first_event: int = int(ch.call(&"event_count"))
		var hungry: int = 0
		var town_years: int = 0
		var taken: int = 0
		while year < years:
			if cancelled:
				return
			ch.call(&"run_years", 1)
			year += 1
			towns = ch.call(&"get_settlements")
			for t: Dictionary in towns:
				var id: int = int(t["id"])
				var own: int = int(t["owner"])
				town_years += 1
				if bool(t["famine"]):
					hungry += 1
				if owner.has(id) and int(owner[id]) != own:
					taken += 1
				owner[id] = own
		var end: Dictionary = ch.call(&"get_summary")
		var wars: int = 0
		var falls: int = 0
		var events: Array = ch.call(&"events_since", first_event, 0.0, false)
		for e: Dictionary in events:
			var kind: StringName = PeopleEnums.EVENT_KINDS[int(e["kind"])]
			if kind == &"WarDeclared" or kind == &"Revolt":
				wars += 1
			elif kind == &"RealmFell":
				falls += 1
		out = {"ok": true, "years": years, "realms_from": int(start["realms"]), "realms": int(end["realms"]),
			"people_from": int(start["population"]), "people": int(end["population"]), "towns": towns.size(),
			"wars": wars, "falls": falls, "taken": taken, "events": events.size(),
			"hungry_share": float(hungry) / float(maxi(town_years, 1))}


static func make(p_schema: M6SchemaConfig, p_prologue: Callable) -> JourneyForecast:
	var f := JourneyForecast.new()
	f.name = "RealmForecast"
	f.schema_config = p_schema
	f.prologue = p_prologue
	return f


static func _gone(job: Job) -> void:
	WorkerThreadPool.wait_for_task_completion(job.task)     # it is at its last line: nothing is waited for
	_running -= 1
	if not job.cancelled:
		if _known.size() >= KEEP:
			_known.erase(_known.keys()[0])
		_known[job.asked] = job.out


## What a run says of the realm: collapse, hungry, still or lively.
static func verdict(r: Dictionary) -> String:
	if not bool(r.get("ok", false)):
		return "none"
	if int(r.people) < int(r.people_from) * COLLAPSE_PEOPLE:
		return "collapse"
	if float(r.hungry_share) >= HUNGRY_SHARE:
		return "hungry"
	if int(r.wars) + int(r.falls) + int(r.taken) < STILL_TURNS or int(r.realms) <= 1:
		return "still"
	return "lively"


static func told(r: Dictionary) -> String:
	var parts := PackedStringArray()
	parts.append(Words.w("menu.forecast.realms_same" if int(r.realms) == int(r.realms_from) else "menu.forecast.realms", {"n": int(r.realms), "m": int(r.realms_from)}))
	parts.append(Words.w("menu.forecast.turns", {"wars": int(r.wars), "towns": int(r.taken)}))
	parts.append(Words.w("menu.forecast.people", {"n": _thousands(int(r.people)), "m": _thousands(int(r.people_from))}))
	var share := float(r.hungry_share)
	parts.append(Words.w("menu.forecast.fed" if share < 0.01 else "menu.forecast.hunger", {"pct": maxi(1, roundi(share * 100.0))}))
	return " ".join(parts)


static func _thousands(n: int) -> String:
	return String.num_int64(n) if n < 1000 else "%d,%03d" % [n / 1000, n % 1000] if n < 1000000 else "%d,%03d,%03d" % [n / 1000000, n / 1000 % 1000, n % 1000]


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(&"separation", 2)
	_head = _line("ForecastVerdict", &"SectionLabel")
	_body = _line("ForecastWords", &"SubtitleLabel")
	_clashes = VBoxContainer.new()
	_clashes.name = "RuleClashes"
	add_child(_clashes)
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			_let_go())


## The rules that clash (RuleAdvice), once the player has set any: what cannot grow, what goes ill together, what was
## lowered to fit, and a size above the tried one.
func _tell_clashes(ok: bool, report: String) -> void:
	_weighed = true
	reckoned.emit(ok, report)
	_clear_clashes()
	var own: Dictionary = schema_config.get_user_overrides()
	if not advice or own.is_empty():
		return
	var hits: Array = M6SchemaConfig.parse_rule_report(report)["hits"]
	for hit: Dictionary in RuleAdvice.sorted(hits):
		if String(hit["severity"]) != "info":
			_clashes.add_child(RuleAdvice.row(schema_config, hit, _label(&""), _advice_taken))


func _clear_clashes() -> void:
	for c: Node in _clashes.get_children():
		_clashes.remove_child(c)
		c.queue_free()


func _advice_taken() -> void:
	var next: Control = self                     # the button goes: a pad player is not left standing nowhere
	for _i in 12:
		next = next.find_next_valid_focus()
		if next == null or not is_ancestor_of(next):
			break
	if next != null and not is_ancestor_of(next):
		next.grab_focus()
	advice_taken.emit()


func _line(nm: String, variation: StringName) -> Label:
	var l := _label(variation)
	l.name = nm
	add_child(l)
	return l


func _label(variation: StringName) -> Label:
	var l := Label.new()
	l.theme_type_variation = variation
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size = Vector2(240, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _exit_tree() -> void:
	_let_go()


## The run is no longer wanted: its worker stops at the year it is in.
func _let_go() -> void:
	if _job != null:
		_job.cancelled = true
		_job = null
	_asked = 0


func _process(dt: float) -> void:
	if schema_config == null or not is_visible_in_tree():
		return
	_look += dt
	if _look < LOOK_S:
		return
	_rest += _look
	_look = 0.0
	var before := int(prologue.call()) if prologue.is_valid() else 0
	var ask := hash([schema_config.active_preset_id, schema_config.active_seed, schema_config.get_user_overrides(), before])
	if ask != _asked:
		_let_go()
		_asked = ask
		_rest = 0.0
		_weighed = false
		_clear_clashes()
		_say("waiting", {})
	if _known.has(ask):
		if state != "told" and state != "none":
			_say("none" if verdict(_known[ask]) == "none" else "told", _known[ask])
	elif _job == null:
		if _rest >= REST_S:
			_start(before)
	else:
		if _job.weighed and not _weighed:
			_tell_clashes(_job.ok, _job.report)
		_body.text = Words.w("menu.forecast.looking", {"n": _job.year, "of": YEARS})


func _start(before: int) -> void:
	if not ClassDB.class_exists(&"Chronicle"):
		_say("none", {})
		return
	var j := Job.new()
	j.preset_path = String(schema_config.get_preset_path(schema_config.active_preset_id))
	j.world_seed = int(schema_config.active_seed)
	var tell := CultureRegistry.told(String(schema_config.active_preset_id), schema_config.build_chronicle_sets(), String(schema_config.schema_path))
	j.schema_path = String(tell["schema"])
	j.sets = tell["sets"]
	j.before = before
	j.asked = _asked
	j.chronicle = ClassDB.instantiate(&"Chronicle")
	j.chronicle.call(&"set_threads", 2)
	_job = j
	_running += 1
	_say("running", {})
	j.task = WorkerThreadPool.add_task(j.run, false, "JourneyForecast")


func _say(p_state: String, r: Dictionary) -> void:
	state = p_state
	result = r
	if r.has("report") and not _weighed:
		_tell_clashes(bool(r["ok"]), String(r["report"]))
	if p_state == "told":
		_job = null
		var v := verdict(r)
		_head.text = Words.w("menu.forecast.verdict_" + v)
		_body.text = told(r)
	elif p_state == "none":
		_job = null
		_head.text = Words.w("menu.forecast.none")
		_body.text = ""
	else:
		_head.text = Words.w("menu.forecast.title")
		_body.text = Words.w("menu.forecast.looking", {"n": 0, "of": YEARS})


func words() -> String:
	return (_head.text + " " + _body.text).strip_edges()
