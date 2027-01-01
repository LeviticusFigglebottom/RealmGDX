extends SceneTree
## Lane c-config gate: the journey's quest knobs reach the valley's M5 director. ValleyQuestBoard.ensure_density now
## applies the journey's overrides (JourneyKnobs.apply_director) to the SituationDensityDirector and its beat engine;
## before, both read only the catalog defaults. One valley session is booted; for each knob a fresh board builds the
## director exactly as the live valley does, with the knob set alone, and the M5 clock runs DAYS days. The work posted
## in Belorgard and its neighbours (kinds, states, clock stages, twists, complications, dark jobs) and the director's
## nudges must differ from the same days under the defaults.
##   godot --headless --path game --script res://tests/config_live/test_config_live_quests.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const DAYS := 14
## A moot (someone else settles the trouble) can only happen when a deadline runs out, so quests.moot_enabled is
## watched over a longer stretch: the first fortnight's deadlines all fell on draws that would have failed anyway.
## A complication is a chance at each trouble, and a fortnight brings only half a dozen of them: it gets the same.
## Dark work is held back while little is open (max_dark_share), so a fortnight's two or three may be none with either value: likewise.
const LONG_DAYS := {"quests.moot_enabled": 40, "quests.complication_rate": 40, "content.dark_events": 40}

const CASES := {
	"quests.density": 3.0,
	"quests.director_strength": "off",
	"content.dark_events": 0.0,
	"quests.moot_enabled": false,
	"quests.clock_speed": 3.0,
	"quests.twist_rate": 1.0,
	"quests.complication_rate": 2.0,
	"quests.opening_hook": false,
	"quests.arrival_director_days": 5,
}


func _initialize() -> void:
	var u = U.new("config_live_quests")
	var schema: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DataRoot.schema_path()))
	var defs := {}
	for kd: Dictionary in schema.get("knobs", []):
		defs[String(kd["key"])] = kd
	var s := ValleySession.new()
	var boot := s.boot({"seed": 5, "player_slots": [0], "jump_in_year": 2})
	u.check(bool(boot.get("ok", false)), "the valley session boots", boot.get("error", ""))
	if not bool(boot.get("ok", false)):
		quit(u.finish())
		return
	var base := _run(s, {})
	print("default: ", base.substr(0, 200))
	# Plumbing: the board's director carries the journey's values.
	s.game_session.config_overrides = {"quests.density": 2.5, "quests.director_strength": "insistent", "quests.opening_hook": false}
	var bd := ValleyQuestBoard.new(s)
	var d: Object = bd.ensure_density()
	u.check(d != null and is_equal_approx(float(d.density_knob), 2.5) and String(d.director_strength_name) == "insistent" and not bool(d.opening_hook),
		"the valley's director takes the journey's density, strength and opening hook", [d.density_knob, d.director_strength_name, d.opening_hook] if d != null else [])
	for k: String in CASES:
		var kd: Dictionary = defs.get(k, {})
		var days := int(LONG_DAYS.get(k, DAYS))
		var ref := base if days == DAYS else _run(s, {}, days)
		var got := _run(s, {k: CASES[k]}, days)
		u.check(String(kd.get("reach", "")) == "live" and got != ref, "%s: %s against %s changes the valley's quests over %d days" % [k, str(CASES[k]), str(kd.get("default")), days],
			got.substr(0, 160))
	_strengths(u, s)
	s.game_session.config_overrides = {}
	quit(u.finish())


## Each of the four strengths is another town for a man who does the work (he ends one open piece every third day): the stronger, the
## fewer days with nothing on the board at home. Planted: with every old notice counted and one patience for all, as it was, normal and
## insistent are the same town.
func _strengths(u: Object, s: ValleySession) -> void:
	var rows := {}
	var empty := {}
	for planted: bool in [false, true]:
		SituationDensityDirector.planted_all_news = planted
		for st: String in ["off", "gentle", "normal", "insistent"]:
			var got := _works(s, st)
			rows[[planted, st]] = got[0]
			empty[[planted, st]] = got[1]
	SituationDensityDirector.planted_all_news = false
	var now := ["off", "gentle", "normal", "insistent"].map(func(st: String) -> int: return int(empty[[false, st]]))
	var texts := {}
	for st: String in ["off", "gentle", "normal", "insistent"]:
		texts[rows[[false, st]]] = true
	u.check(texts.size() == 4 and now[0] > now[2] and now[2] > now[3] and now[1] >= now[3], "quests.director_strength: four strengths, four towns; the stronger, the fewer empty days", now)
	u.check(rows[[true, "normal"]] == rows[[true, "insistent"]], "planted: as it was, normal and insistent are one", ["off", "gentle", "normal", "insistent"].map(func(st: String) -> int: return int(empty[[true, st]])))


func _works(s: ValleySession, strength: String) -> Array:
	s.game_session.config_overrides = {"quests.director_strength": strength}
	var bd := ValleyQuestBoard.new(s)
	var d: Object = bd.ensure_density()
	d.join_player(0, int(s.active_settlement_id), "")
	var none := 0
	for i in 60:
		d.step_day()
		var open: Array = d.beat_engine.get_quests_by_state("active")
		if i % 3 == 2 and not open.is_empty():
			d.resolve_quest_moot(String(open[0]["quest_id"]), "him", "ended")
			open = d.beat_engine.get_quests_by_state("active")
		none += int(open.is_empty())
	return [str(d.beat_engine.get_all_quests().map(func(q: Dictionary) -> Array: return [q["situation_kind"], q["materialized_tick"]])), none]


## The work a fresh valley director posts over `days` days under `ov` (the live path: ValleyQuestBoard.ensure_density):
## each quest's kind, state, clock stage, beat, twist, the complication that has broken out (if any) and when, darkness, start,
## and who settled it.
func _run(s: ValleySession, ov: Dictionary, days: int = DAYS) -> String:
	s.game_session.config_overrides = ov.duplicate(true)
	var bd := ValleyQuestBoard.new(s)
	var d: Object = bd.ensure_density()
	if d == null:
		return "no director"
	d.join_player(0, int(s.active_settlement_id), "")
	var nudges := 0
	var spawned := 0
	for i in days:
		var r: Dictionary = d.step_day()
		spawned += int(r.get("spawned", r.get("spawned_today", 0)))
	nudges = int(d._total_nudges)
	var rows: Array = []
	for q: Dictionary in d.beat_engine.get_all_quests():
		var clock: Dictionary = q.get("clock", {}) if q.get("clock") is Dictionary else {}
		rows.append([String(q.get("situation_kind", "")), String(q.get("state", "")), String(clock.get("stage", "")),
			int(q.get("current_beat_idx", 0)), String(q.get("twist_template_id", "")), (q.get("complications", []) as Array).size() if q.get("complications") is Array else 0,
			bool(q.get("is_dark", false)), int(q.get("materialized_tick", 0)),
			str((q.get("active_complication", {}) as Dictionary).get("kind", ""), "@", (q.get("active_complication", {}) as Dictionary).get("surfaced_tick", -1)) if q.get("active_complication") is Dictionary else "",
			String((q.get("resolution", {}) as Dictionary).get("category", "")) if q.get("resolution") is Dictionary else ""])
	return "%d quests, %d nudges, %d spawned: %s" % [rows.size(), nudges, spawned, str(rows)]
