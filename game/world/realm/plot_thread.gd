class_name PlotThread
extends RefCounted
## Cloud U: how far a player slot is drawn into the realm's own plot (spec G080; docs/cloud/u/PLOT.md). The plot, its people, its odds and
## its end are the Chronicle's (SIM_CONTRACT §20.12) and nothing here changes them: this is only who has spoken to the slot, what was asked
## and what comes next. The rules are pure functions of the Chronicle's state (tests call them); PlotLife gives them bodies and cards.
##
## Stages of a slot's thread:
##   ""        nothing stirs that he knows of
##   offer     one of the plot is on his way to the player (or will come from `due` on); `asked` times he has already spoken
##   warn      the slot rules here: somebody loyal, or a plotter who repents, is on his way to warn him
##   task      joined: somebody at court is to be won, and stands in the town from `due` until `until`
##   meet      the plotters wait by the wayfarers' stone after dark, from `due` on
##   strike    the word is given: the blow falls at `due`
##   idle      in the plot, and nothing is asked of him: its leader keeps his own hour
##   news      the plot is over: somebody brings the end of it (`news`), from `due` on
##
## Bounds (docs/VISION.md 2.1): no plot, no thread: none is made up here. One plot comes to a slot once, never in the journey's first
## GRACE_H hours, at most one in REST_DAYS, on a daily chance that rises with the slot's standing; whoever is not heard comes again on
## MISSES days at most, then never. At most TASKS people are to be won, then the leader goes on alone.
## GameSession subsystem `plot_thread` (PLYR, per slot). MULTIPLAYER_READY: per slot. Draws: one a day on POL_Plot, keyed by slot and plot.

const SUB_NAME := "plot_thread"
const META := &"plot_thread_log"
const SCHEMA_VERSION := 1
const DAY := 1440
const GRACE_H := 18
const REST_DAYS := 30
const MISSES := 3
const TASKS := 4
const WANT_WON := 2                 # after this many the plotters meet, whether the leader dares yet or not
const FROM_H := 9                   # people come to a door between these hours
const TO_H := 21
const DARK_FROM_H := 21
const DARK_TO_H := 4
const STRIKE_H := 2
const WARNS := 0.35                 # one at court who would tell the ruler of a plot at least so surely comes to warn him
const WATCH_DAYS := 7               # a ruler who has them watched is told again after this many days
const KEEP := 16
const DRAW_COME := 0x504C            # "PL"
const STAGES: Array[String] = ["", "offer", "warn", "task", "meet", "strike", "idle", "news"]
const INTS: Array[String] = ["plot", "by", "target", "due", "until", "asked", "misses", "won", "tries", "rest", "since", "ev", "realm"]

var _slots: Dictionary = {}
var loads := 0                      # counts from_dict: PlotLife drops its bodies and cards of before


static func register(session: Object) -> PlotThread:
	if session == null:
		return null
	var cur: PlotThread = session.get_meta(META) as PlotThread if session.has_meta(META) else null
	if cur == null:
		cur = PlotThread.new()
		session.set_meta(META, cur)
	var gs: Variant = session.get(&"game_session")
	if gs is Object and gs != null and (gs as Object).call(&"get_subsystem", SUB_NAME) != cur:
		(gs as Object).call(&"register_subsystem", SUB_NAME, cur)
	return cur


static func of(session: Object) -> PlotThread:
	return register(session)


static func blank() -> Dictionary:
	var d := {"stage": "", "member": false, "done": [], "asked_of": [], "tried": {}, "news": {}}
	for k: String in INTS:
		d[k] = 0
	return d


func slot(s: int) -> Dictionary:
	if not _slots.has(s):
		_slots[s] = blank()
	return _slots[s]


# ------------------------------------------------------------------ the rules

static func hour_of(tick: int) -> int:
	return posmod(tick, DAY) / 60


## The first tick from `from` on whose hour lies in [h0, h1) (over midnight when h1 < h0).
static func next_in(from: int, h0: int, h1: int) -> int:
	if in_hours(from, h0, h1):
		return from
	var at := from - posmod(from, DAY) + h0 * 60
	return at if at >= from else at + DAY


static func in_hours(tick: int, h0: int, h1: int) -> bool:
	var h := hour_of(tick)
	return h >= h0 and h < h1 if h0 <= h1 else h >= h0 or h < h1


## The morning after `tick`, when people are about.
static func tomorrow(tick: int) -> int:
	return tick - posmod(tick, DAY) + DAY + FROM_H * 60


## The chance a day that the plot thinks of the slot: a stranger seldom, a lord soon.
static func come_chance(standing: float) -> float:
	return clampf(0.35 + 0.2 * (standing - 1.0), 0.35, 0.8)


## Whether the plot in `st` (PlotDesk.state) sends somebody to this slot today (not one whose people have left the realm). `began`: the tick the slot was first looked at.
static func comes(t: Dictionary, st: Dictionary, now: int, seed_val: int, s: int) -> bool:
	var plot := int(st.get("plot", 0))
	if plot == 0 or int(st.get("members", 0)) <= 0 or String(t.stage) != "" or bool(st.get("in_plot", false)) or bool(st.get("captive", false)) or (t.done as Array).has(plot):
		return false
	if now - int(t.since) < GRACE_H * 60 or now < int(t.rest) or not in_hours(now, FROM_H, TO_H):
		return false
	return RealmRng.draw_chance(seed_val, s + 1, RealmRng.STREAM_POL_PLOT, DRAW_COME ^ plot, now / DAY, come_chance(float(st.get("standing", 1.0))))


## Who of the plot's people (Chronicle.plot_people, the leader first) speaks to a stranger: not its leader when there is another; of
## the others one who lives in the slot's town, then whoever thinks best of the slot.
static func speaker(people: Array, town: int) -> Dictionary:
	var best := {}
	for p: Dictionary in people:
		if bool(p.get("player", false)):
			continue
		if best.is_empty() or _speaks(p, town) > _speaks(best, town):
			best = p
	return best


static func _speaks(p: Dictionary, town: int) -> int:
	return (0 if bool(p.get("leader", false)) else 4000) + (2000 if int(p.get("residence", 0)) == town else 0) + int(p.get("my_opinion", 0))


## Who warns a ruler: a plotter whose heart is not in it (he thinks no worse than -250 of the ruler, or is loyal by nature), else one of
## `court` (the realm's people who are in no plot, Chronicle.plot_targets) who would tell him anyway, the surest first. {} when nobody would.
static func warner(people: Array, court: Array) -> Dictionary:
	var best := {}
	for p: Dictionary in people:
		if bool(p.get("leader", false)) or bool(p.get("player", false)):
			continue
		if int(p.get("ruler_opinion", 0)) >= -250 or (int(Array(p.get("traits", [0, 0, 0, 0, 0, 0, 0, 0]))[6]) >= 40):
			if best.is_empty() or int(p.ruler_opinion) > int(best.ruler_opinion):
				best = p
	if not best.is_empty():
		return {"person": int(best.person), "name": String(best.name), "role": String(best.role), "repents": true}
	for c: Dictionary in court:
		if float(c.get("tell", 0.0)) >= WARNS and (best.is_empty() or float(c.tell) > float(best.tell)):
			best = c
	return {} if best.is_empty() else {"person": int(best.person), "name": String(best.name), "role": String(best.role), "repents": false}


## Whom the plot wants won next, of Chronicle.plot_targets' rows: whoever adds most for the least danger, not the ruler's kin, nobody asked before.
static func pick_target(rows: Array, asked: Array) -> Dictionary:
	var best := {}
	for r: Dictionary in rows:
		if not bool(r.get("ok", false)) or bool(r.get("kin", false)) or asked.has(int(r.person)):
			continue
		if best.is_empty() or _worth(r) > _worth(best):
			best = r
	return best


static func _worth(r: Dictionary) -> float:
	return float(r.get("accept", 0.0)) - 0.5 * (1.0 - float(r.get("accept", 0.0))) * float(r.get("tell", 0.0)) + (0.1 if int(r.get("office", 0)) != 0 else 0.0)


# ------------------------------------------------------------------ what happens to a thread (each leaves the slot's state whole)

## Whether somebody has told the slot of this plot.
func knows(s: int, plot: int) -> bool:
	var t := slot(s)
	return plot != 0 and ((t.done as Array).has(plot) or (int(t.plot) == plot and (bool(t.member) or int(t.asked) > 0)))


## One try a person a day: whoever was asked to join or to stand today is not pressed again before tomorrow.
func tried_today(s: int, pid: int, now: int) -> bool:
	return int((slot(s).tried as Dictionary).get(pid, -1)) == now / DAY


func note_try(s: int, pid: int, now: int) -> void:
	var d: Dictionary = slot(s).tried
	for k: int in d.keys():
		if int(d[k]) != now / DAY:
			d.erase(k)
	d[pid] = now / DAY


func began(s: int, now: int) -> void:
	var t := slot(s)
	if int(t.since) == 0:
		t["since"] = maxi(1, now)


func send(s: int, stage: String, plot: int, by: int, now: int) -> void:
	var t := slot(s)
	t["stage"] = stage
	t["plot"] = plot
	t["by"] = by
	t["due"] = now
	t["asked"] = 0
	t["misses"] = 0


## Nobody heard him today: he comes again tomorrow, MISSES times at most.
func missed(s: int, now: int) -> void:
	var t := slot(s)
	t["misses"] = int(t.misses) + 1
	if int(t.misses) >= MISSES:
		over(s, now)
	else:
		t["due"] = tomorrow(now)


## "Give me time": the same one asks again tomorrow; there is no third time.
func wait(s: int, now: int) -> void:
	var t := slot(s)
	t["asked"] = int(t.asked) + 1
	t["due"] = maxi(tomorrow(now), now + 12 * 60)


func joined(s: int, now: int) -> void:
	var t := slot(s)
	t["member"] = true
	t["stage"] = "idle"
	t["won"] = 0
	t["tries"] = 0
	t["asked"] = 0
	t["due"] = now


## The next thing the plot asks of a member: somebody to win, the meeting, or nothing more. `dares`: the leader would strike now.
func next_step(s: int, now: int, dares: bool, target: Dictionary, first := false) -> void:
	var t := slot(s)
	t["target"] = 0
	if (dares and int(t.won) > 0) or int(t.won) >= WANT_WON or (target.is_empty() and dares):
		t["stage"] = "meet"
		t["due"] = next_in(now + 60, DARK_FROM_H, DARK_TO_H)
		t["misses"] = 0
	elif int(t.tries) >= TASKS or target.is_empty():
		t["stage"] = "idle"
	else:
		t["stage"] = "task"
		t["target"] = int(target.person)
		t["due"] = now if first and in_hours(now, FROM_H, TO_H - 1) else tomorrow(now)
		t["until"] = int(t.due) - posmod(int(t.due), DAY) + DAY * 2 + TO_H * 60


func approached(s: int, won: bool) -> void:
	var t := slot(s)
	t["tries"] = int(t.tries) + 1
	t["won"] = int(t.won) + (1 if won else 0)


func word_given(s: int, now: int) -> void:
	var t := slot(s)
	t["stage"] = "strike"
	t["due"] = next_in(now + 60, STRIKE_H, STRIKE_H + 1)


## Another night: the leader would not, or the player asked for time.
func meet_again(s: int, now: int) -> void:
	var t := slot(s)
	t["stage"] = "meet"
	t["due"] = next_in(now + 12 * 60, DARK_FROM_H, DARK_TO_H)


## The plot is over. `news` {outcome, text, fate, ...} is told by somebody who comes from `due` on; {} tells nobody.
func ended(s: int, now: int, news: Dictionary) -> void:
	var t := slot(s)
	over(s, now)
	t["plot"] = 0
	if not news.is_empty():
		t["stage"] = "news"
		t["news"] = news
		t["due"] = now if String(news.get("fate", "")) != "" else next_in(now, FROM_H, TO_H)


## Nothing more of this plot comes to the slot.
func over(s: int, now: int) -> void:
	var t := slot(s)
	var done: Array = t.done
	if int(t.plot) != 0 and not done.has(int(t.plot)):
		done.append(int(t.plot))
		while done.size() > KEEP:
			done.pop_front()
	for k: String in ["by", "target", "due", "until", "asked", "misses", "won", "tries"]:
		t[k] = 0
	t["stage"] = ""
	t["member"] = false
	t["asked_of"] = []
	t["news"] = {}
	t["rest"] = now + REST_DAYS * DAY


# ------------------------------------------------------------------ GameSession subsystem (PLYR, per slot)

func save_chunk_tag() -> String:
	return "PLYR"


func save_chunk_scope() -> String:
	return "slot"


func on_join_slot(_s: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(s: int) -> void:
	_slots.erase(s)


## Ids are 64-bit entity ids: written as decimal strings, so no JSON reader can round them.
func to_dict(s: int = -1) -> Dictionary:
	if s < 0 or not _slots.has(s) or _slots[s] == blank():
		return {}
	var t: Dictionary = _slots[s]
	var out := {"schema_version": SCHEMA_VERSION, "stage": String(t.stage), "member": bool(t.member),
		"done": (t.done as Array).map(func(x: Variant) -> String: return str(int(x))), "asked_of": (t.asked_of as Array).map(func(x: Variant) -> String: return str(int(x))), "tried": {}, "news": (t.news as Dictionary).duplicate(true)}
	for pid: int in t.tried:
		(out.tried as Dictionary)[str(pid)] = int(t.tried[pid])
	for k: String in INTS:
		out[k] = str(int(t[k]))
	return out


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	if not (s is int):
		return {"ok": false, "error": "PLYR.plot_thread needs a slot"}
	var si := int(s)
	loads += 1
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].plot_thread is not a Dictionary" % si}
	var dd: Dictionary = d
	if dd.is_empty():
		_slots.erase(si)
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not STAGES.has(String(dd.get("stage", "?"))) or not (dd.get("news") is Dictionary) or not (dd.get("done") is Array):
		return {"ok": false, "error": "PLYR[%d].plot_thread: bad schema" % si}
	var t := blank()
	t["stage"] = String(dd.stage)
	t["member"] = bool(dd.get("member", false))
	t["done"] = (dd.done as Array).slice(0, KEEP).map(func(x: Variant) -> int: return str(x).to_int())
	var ao: Variant = dd.get("asked_of", [])
	t["asked_of"] = (ao as Array).slice(0, KEEP).map(func(x: Variant) -> int: return str(x).to_int()) if ao is Array else []
	if dd.get("tried") is Dictionary:
		for k: Variant in (dd.tried as Dictionary):
			(t.tried as Dictionary)[str(k).to_int()] = int(dd.tried[k])
	var n: Dictionary = dd.news
	for k: Variant in n:
		(t.news as Dictionary)[String(k)] = int(n[k]) if n[k] is float else n[k]
	for k: String in INTS:
		t[k] = str(dd.get(k, "0")).to_int()
	_slots[si] = t
	return {"ok": true, "error": ""}
