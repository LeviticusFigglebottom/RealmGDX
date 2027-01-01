class_name ValleyFirstHour
extends Node
## Cloud Z, QA audit 1 item 7: the first hour of a journey. One goal on screen, and one pacing gate for the notices
## that are not the player's business this minute (data/ui/first_hour.json; test_z_first_hour.gd).
##
## The goal line: ValleyHUD.set_goal with the step the player is on: the meeting of a great line he has taken up, once its day
## and hour have come (ValleyStories.due_goal: somebody stands there and waits), else the guided road's current objective
## (ValleyOrientation.goal_line), else the pinned quest's, else the first active quest's, else what there is to do where he stands (free_goal.gd).
##
## The gate: everything that reaches the screen is counted here (the feedback line through ValleyHUD.shown_hook, the
## notice bar through NoticeToastBar.gate, the prompt's and the goal's names by a look each frame). A notice that is
## not urgent waits while the last `window_min` played minutes already showed `ambient_notices_per_window` notices of
## any kind, or one was let out less than `min_gap_min` ago, or, in the first `first_hour_min`, while its new proper
## names would take the window's over `ambient_names_per_window` (the rest of the audit's notices_per_window and
## names_per_window is left for what the player does and whom he meets himself); kinds held until the first morning
## wait for it, kinds with a `per_day` cap wait for the next day. Urgent ones (danger, the result of the
## player's own act: everything said through ValleyHUD.show_toast directly, and the feed's deeds
## and urgent_feed_keys) pass, and count. Ambient words go through `ValleyFirstHour.tell(valley, text, kind)`.
## New systems: on the guided road's first hour a new system (companions, pets, the barrel's stage, the sellswords, land...)
## comes up at most once in `new_systems.gap_min` played minutes (`may_meet`): until then its words are not on the HUD and
## the key does not answer for it, as for anything out of reach.
## Until Marta's welcome only one of them comes up at all (`one_before_welcome`). What he has met is in the guided road's save.
## Waiting notices older than `drop_after_min`, or past `queue_max`, are let go (the board, journal and rumours keep
## them). Per valley (one local slot); no singletons but the planted-fault switch; no RNG; nothing saved here: the
## journey's start (the guided road's offered tick) and what he has met are in the guided road's own save.

const NODE_NAME := "ValleyFirstHour"
const DATA_REL := "ui/first_hour.json"
const NoticeBarT := preload("res://ui/notice_toast_bar.gd")
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const _QuestGoal := preload("res://quests/quest_goal.gd")
const FreeGoal := preload("res://scenes/valley/free_goal.gd")
const GOAL_EVERY_S := 0.5
const AimSound := preload("res://audio/aim_sound.gd")
## Tests only (test_z_first_hour --planted): true lets every notice through at once, as before cloud Z.
static var planted_no_pacing := false
static var planted_no_crown := false      # the same for crown_goal (test_war_small_matter --planted)
static var planted_in_a_fight := false      # tests only: it is told in the middle of one
static var _rules: Dictionary = {}
static var _common: Dictionary = {}

var host: Node = null
var start_min := -1
var shown: Array = []             # [minute] of each notice on screen (both channels, urgent ones too)
var name_log: Array = []          # [minute] of each new proper name on screen
var ambient_log: Array = []       # [minute] of the last paced (not urgent) notices shown
var names_seen := {}              # name -> minute first on screen
var queue: Array = []             # [{text, kind, duration, at}] feedback-line notices waiting
var waiting := {}                 # notice-bar seq -> minute it first waited
var day_counts := {}              # "kind:day" -> notices of that kind shown that day
var held := 0                     # notices that had to wait at least once
var dropped := 0                  # notices let go unshown
var _last_prompt := ""
var _goal_t := 0.0
var _bar_ref: WeakRef = null
var _hud_ref: WeakRef = null
var _start_known := false
var arrived_at := -1              # the minute the player last came into a settlement (cloud CT: a quiet arrival)
var shown_since_arrival := 0      # notices on screen since then and on the last stretch of the way, of any kind
var _in_town := ""
var aim_sound := AimSound.new()    # the goal line's one soft sound: done, or changed (audio/aim_sound.gd)
var goal_led := ""                # the matter the goal line speaks of: a quest's id, a word given's key, "" what anybody can do
var _aim_log: WeakRef = null


static func of(valley: Node) -> ValleyFirstHour:
	var n := valley.get_node_or_null(NODE_NAME)
	if n is ValleyFirstHour:
		return n as ValleyFirstHour
	var o := ValleyFirstHour.new()
	o.name = NODE_NAME
	o.host = valley
	valley.add_child(o)
	return o


static func rules() -> Dictionary:
	if _rules.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_REL)
		_rules = raw as Dictionary if raw is Dictionary else {}
	return _rules


static func _r(key: String, dflt: Variant) -> Variant:
	return rules().get(key, dflt)


## The one door for a notice that is not the player's own act (news, a proclamation, the market's talk): shown now if
## the gate allows, else it waits its turn. Falls back to the feedback line when the valley has no gate.
static func tell(valley: Node, text: String, kind: String, duration := 3.5) -> void:
	if valley == null or text.strip_edges() == "":
		return
	var fh := valley.get_node_or_null(NODE_NAME) as ValleyFirstHour
	if fh != null:
		fh.offer(text, kind, duration)
		return
	var h: Variant = valley.get(&"hud")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", text, duration)


# ------------------------------------------------------------------ the clock

## The minute the player sees: the Chronicle's tick (it moves in whole hours) refined by the sky clock.
func now_min() -> int:
	var s: Variant = host.get(&"session") if host != null else null
	var c := int((s as Object).call(&"_current_chronicle_tick")) if s != null and (s as Object).has_method(&"_current_chronicle_tick") else 0
	var rig: Variant = host.get(&"atmosphere_rig") if host != null else null
	if not (rig is AtmosphereRig) or not is_instance_valid(rig):
		return c
	var d := posmod(int((rig as AtmosphereRig).get_hour() * 60.0) - posmod(c, 1440), 1440)
	if d > 720:
		d -= 1440
	return c + d


func played_min() -> int:
	return now_min() - start_min if start_min >= 0 else 0


## The journey's first minute: the tick the guided road was offered (a New Journey offers it on its first frame, and
## the save keeps it), -1 while there is no line yet.
func _line_start() -> int:
	var o := host.get_node_or_null("ValleyOrientation") as ValleyOrientation
	var l: OrientationLine = o.line() if o != null else null
	if l != null and l.has_slot(int(host.get(&"local_slot"))):
		return int(l.state(int(host.get(&"local_slot"))).get("offered_tick", -1))
	return -1


## The journey's first morning (05:00 of the day after it began): what is held for it waits until then.
func morning_min() -> int:
	return (int(start_min / 1440) + 1) * 1440 + 5 * 60


func first_morning() -> bool:
	return now_min() >= morning_min()


## A waiting notice of `kind` that first waited at minute `since` is stale (let go): its age counts from the moment it
## could first have been shown (the first morning, for the kinds held for it).
func _stale(kind: String, since: int) -> bool:
	var ripe := maxi(since, morning_min()) if kind in (_r("hold_until_first_morning", []) as Array) else since
	return now_min() - ripe > int(_r("drop_after_min", 90))


## Whether the towns' talk of who is on the roads may reach him as a notice yet: a newcomer who is being shown the valley
## hears none of it on his first evening; everybody else none in his first `road_news.after_real_min` minutes at the
## keyboard (they pass at the clock's own rate).
func road_news_open() -> bool:
	if shown_round or _resumed():
		return first_morning()
	var wait := float((_r("road_news", {}) as Dictionary).get("after_real_min", 10.0))
	return float(played_min()) >= wait * RoadLifeMix.time_scale()


# ------------------------------------------------------------------ names

static func _common_words() -> Dictionary:
	if _common.is_empty():
		var rx := RegEx.create_from_string("\\b[a-z][a-z']{2,}\\b")
		var srcs: Array[String] = ["res://ui/strings/en_ui.json"]
		for f: String in DirAccess.get_files_at(DataRoot.path("dialogue")):
			if f.ends_with(".json"):
				srcs.append(DataRoot.path("dialogue").path_join(f))
		for p: String in srcs:
			if FileAccess.file_exists(p):
				for m: RegExMatch in rx.search_all(FileAccess.get_file_as_string(p)):
					_common[m.get_string()] = true
		_common["__loaded"] = true
	return _common


## The proper names in `text`: capitalised words not at the start of a sentence, or at one but never seen in lower
## case in the player strings and dialogue ("Vespera" is a name; "Look" and "The" are not).
static func names_in(text: String) -> Array:
	var out: Array = []
	var common := _common_words()
	var rx := RegEx.create_from_string("[A-Z][a-z']{2,}")
	for m: RegExMatch in rx.search_all(text):
		var s := m.get_start()
		if s > 0 and text.substr(s - 1, 1).is_valid_identifier():
			continue
		var w := m.get_string().trim_suffix("'s").trim_suffix("'")
		var before := text.substr(0, s).strip_edges()
		var initial := before == "" or before.right(1) in [".", "!", "?", ":", "]", "'", "\"", "|", "—", "-", "◆", "("]
		if initial and common.has(w.to_lower()):
			continue
		if w.length() >= 3 and not out.has(w):
			out.append(w)
	return out


var _names_cache := {}           # text -> names_in(text): the gate asks about a waiting notice every frame


func _new_names(text: String) -> Array:
	if not _names_cache.has(text):
		if _names_cache.size() > 256:
			_names_cache.clear()
		_names_cache[text] = names_in(text)
	return (_names_cache[text] as Array).filter(func(w: String) -> bool: return not names_seen.has(w))


func _learn(text: String) -> void:
	var now := now_min()
	for w: String in _new_names(text):
		names_seen[w] = now
		name_log.append(now)


static func _in_window(log: Array, now: int, span: int) -> int:
	var n := 0
	for m: int in log:
		if now - m < span:
			n += 1
	return n


# ------------------------------------------------------------------ the gate

## Whether a notice that is not urgent may show now.
func may_show(text: String, kind: String) -> bool:
	if planted_no_pacing:
		return true
	var h := _hud()
	if h != null and h.in_the_thick() and not planted_in_a_fight:
		return false                 # nobody asks for him while blades are out: it is told after
	var now := now_min()
	if kind in (_r("hold_until_first_morning", []) as Array) and not first_morning():
		return false
	var per_day: Dictionary = _r("per_day", {}) as Dictionary
	if per_day.has(kind) and int(day_counts.get("%s:%d" % [kind, int(now / 1440)], 0)) >= int(per_day[kind]):
		return false
	var span := int(_r("window_min", 10))
	if _in_window(shown, now, span) >= int(_r("ambient_notices_per_window", 3)):
		return false
	if arriving() and shown_since_arrival >= int((_r("arrival", {}) as Dictionary).get("ambient_notices", 1)):
		return false
	if not ambient_log.is_empty() and now - int(ambient_log[-1]) < int(_r("min_gap_min", 2)):
		return false
	if played_min() < int(_r("first_hour_min", 60)):
		if _in_window(name_log, now, span) + _new_names(text).size() > int(_r("ambient_names_per_window", 4)):
			return false
	return true


## True for the first `arrival.window_min` minutes in a settlement: its ambient notices are fewer (`arrival.
## ambient_notices`), so that with one urgent notice an arrival shows two; the rest wait, or go by untold.
func arriving() -> bool:
	return arrived_at >= 0 and now_min() - arrived_at < int((_r("arrival", {}) as Dictionary).get("window_min", 10))


## Notes the settlement the player stands in or at the edge of (its radius and `arrival.edge_m`): coming into another
## one than before starts an arrival. With no country (no settlement records) there is none.
func _watch_arrival() -> void:
	var d := SettlementServices.design_of(host)
	var pa: Variant = host.get(&"player_actor")
	if d == null or not (pa is Node3D) or not is_instance_valid(pa):
		return
	var at := (pa as Node3D).global_position
	var edge := float((_r("arrival", {}) as Dictionary).get("edge_m", 60.0))
	var here := ""
	for r: Dictionary in (d.get(&"settlement_recs") as Array):
		if Vector2(at.x, at.z).distance_to(r["pos"] as Vector2) <= float(r.get("radius", 0.0)) + edge:
			here = String(r.get("id", ""))
			break
	if here != "" and here != _in_town:
		arrived_at = now_min()
		shown_since_arrival = _in_window(shown, arrived_at, int((_r("arrival", {}) as Dictionary).get("lookback_min", 20)))
	_in_town = here


## A notice reached the screen: counted, its names learnt, its kind's day count taken.
func note_shown(text: String, kind := "") -> void:
	var now := now_min()
	shown.append(now)
	shown_since_arrival += 1
	_learn(text)
	if kind != "":
		ambient_log.append(now)
		if ambient_log.size() > 8:
			ambient_log.pop_front()
		var k := "%s:%d" % [kind, int(now / 1440)]
		day_counts[k] = int(day_counts.get(k, 0)) + 1
	var span := int(_r("window_min", 10))
	while not shown.is_empty() and now - int(shown[0]) >= span * 6:
		shown.pop_front()
	while not name_log.is_empty() and now - int(name_log[0]) >= span * 6:
		name_log.pop_front()


## A feedback-line notice: shown now, or queued.
func offer(text: String, kind: String, duration := 3.5) -> void:
	if not ThemeTown.offers("notice:" + kind):
		return                       # B5: the active theme's town does not speak of this
	if (kind != "afar" or not _not_yet(kind)) and may_show(text, kind):
		_show(text, kind, duration)
		return
	held += 1
	queue.append({"text": text, "kind": kind, "duration": duration, "at": now_min()})
	while queue.size() > int(_r("queue_max", 6)):
		queue.pop_front()
		dropped += 1


var _pending_kind := ""


func _show(text: String, kind: String, duration: float) -> void:
	var h := _hud()
	if h == null:
		return
	_pending_kind = kind
	h.show_toast(text, duration)          # its shown_hook counts it (with the kind)
	_pending_kind = ""


func _on_line_shown(text: String) -> void:
	note_shown(text, _pending_kind)


## NoticeToastBar.gate: urgent feed notices (the player's deeds, danger) show; the rest are paced.
func feed_gate(item: Dictionary) -> int:
	var key := String(item.get("entry_key", ""))
	var text := String(item.get("text", ""))
	var urgent := key.begins_with("deed.") or key in (_r("urgent_feed_keys", []) as Array) \
			or float(item.get("importance", 0.0)) >= float(_r("urgent_importance", 0.95))
	var kind := String((_r("feed_kinds", {}) as Dictionary).get(key.trim_prefix("event."), "news"))
	var seq := int(item.get("seq", 0))
	if not ThemeTown.offers("notice:" + kind):
		return NoticeBarT.GATE_DROP
	if not urgent and kind == "news" and OneVoice.held(host):      # word of people and towns he has never heard of: the board has it
		dropped += 1
		return NoticeBarT.GATE_DROP
	if urgent or may_show(text, kind):
		waiting.erase(seq)
		note_shown(text, "" if urgent else kind)
		return NoticeBarT.GATE_SHOW
	if not waiting.has(seq):
		waiting[seq] = now_min()
		held += 1
	if _stale(kind, int(waiting[seq])) or _older_waiting(seq) >= int(_r("queue_max", 6)):
		waiting.erase(seq)
		dropped += 1
		return NoticeBarT.GATE_DROP
	return NoticeBarT.GATE_WAIT


func _older_waiting(seq: int) -> int:
	var n := 0
	for s: int in waiting:
		if s > seq:
			n += 1
	return n


# ------------------------------------------------------------------ one new system at a time

var met := {}                     # system -> played minute it was first offered, and the one in it as "system#who"
const STILL_MPS := 0.3            # slower than this he stands
var _still_at := Vector2.INF
var _still_s := 0.0
var shown_round := false          # he began as a newcomer (ValleyOrientation._apply_journey_road)


## Only the first hour of a player being shown the valley is paced; one who set the road aside goes his own way.
func pacing_systems() -> bool:
	if planted_no_pacing or not (shown_round or _resumed()) or not _start_known or played_min() >= int(_r("first_hour_min", 60)):
		return false
	var o := host.get_node_or_null("ValleyOrientation") as ValleyOrientation
	var l: OrientationLine = o.line() if o != null else null
	var slot := int(host.get(&"local_slot"))
	return l != null and l.is_active(slot) and not l.offer_pending(slot)


## A journey loaded in its first hour: he had asked to be shown the valley, and whatever he had met by then stays met (both
## were kept in this node alone, so a quick load let everything come up at once).
func _resumed() -> bool:
	var o := host.get_node_or_null("ValleyOrientation") as ValleyOrientation
	var l: OrientationLine = o.line() if o != null else null
	var slot := int(host.get(&"local_slot"))
	if l == null or not l.is_active(slot) or l.offer_pending(slot):
		return false
	shown_round = true
	met = l.first_met(slot)
	return true


## Whether Marta has welcomed him, or his first evening is behind him another way.
func _welcomed() -> bool:
	var o := host.get_node_or_null("ValleyOrientation") as ValleyOrientation
	var l: OrientationLine = o.line() if o != null else null
	return l == null or l.is_welcomed(int(host.get(&"local_slot")))


## The one of its system a candidate is ("" where the system is one thing): two companions are two people to meet.
static func who_of(c: Dictionary) -> String:
	return String(c.get("cid", ""))


## The system an interact candidate belongs to ("" for the town itself, which is never held).
static func system_of(c: Dictionary) -> String:
	var k := String(c.get("kind", ""))
	if k == ValleyLife.KIND:
		k = "life:" + String(c.get("provider", ""))
	elif k == "rehost":
		k = "rehost:" + String((c.get("rec", {}) as Dictionary).get("kind", ""))
	return String(((_r("new_systems", {}) as Dictionary).get("of", {}) as Dictionary).get(k, ""))


## Whether `system` may come up now: met before, or no other new one within the gap. Until Marta has welcomed him only the
## first of them all does, and of two companions only the first one met (QA's V198: five stand on the way to the Flagon).
func may_meet(system: String, who := "") -> bool:
	if system == "" or not pacing_systems():
		return true
	var ns: Dictionary = _r("new_systems", {})
	var key := system if who == "" else system + "#" + who
	if met.has(key) or (met.has(system) and (who == "" or _welcomed())):
		return true
	var systems := met.keys().filter(func(k: String) -> bool: return not k.begins_with("hint:"))
	if not systems.is_empty() and bool(ns.get("one_before_welcome", false)) and not _welcomed():
		return false
	var gap := int(ns.get("gap_min", 10))
	var now := played_min()
	for s: String in systems:
		if now - int(met[s]) < gap:
			return false
	return true


## `system` has come up (its words are on the HUD).
func meet(system: String, who := "") -> void:
	if system == "" or not pacing_systems():
		return
	var key := system if who == "" else system + "#" + who
	if met.has(key):
		return
	met[key] = played_min()
	if not met.has(system):
		met[system] = met[key]
	var o := host.get_node_or_null("ValleyOrientation") as ValleyOrientation
	if o != null and o.line() != null:
		o.line().set_first_met(int(host.get(&"local_slot")), met)


## The person the followed quest leads to goes before anyone beside them: "Spar with Ser Aldric" is what the card asks,
## so the key does not offer his neighbour. {} when nobody is asked for, or they are out of reach or behind him, or he looks straight
## at a thing and past them (the bed at the bar's end could not be asked for while Marta stood by it and the goal spoke of her).
func _who_the_goal_asks_for(rule: InteractPick, cands: Array, pos: Vector3, fwd: Vector3) -> Dictionary:
	if host == null or cands.size() < 2:                # nobody to go before
		return {}
	var g := _QuestGoal.goal(host, int(host.get(&"local_slot")))
	if not bool(g.get("person", false)):
		return {}
	var at: Vector3 = g["pos"]
	var theirs := cands.filter(func(c: Dictionary) -> bool:
		var p: Vector3 = c["pos"]
		return Vector2(p.x - at.x, p.z - at.z).length() < 0.5)
	var she := InteractPick.choose(theirs, pos, fwd)
	if she.is_empty():
		return {}
	var seen := InteractPick.choose(cands, pos, fwd)
	if bool(seen.get("fixed", false)) and float(seen["angle_deg"]) <= InteractPick.LOOK_DEG and float(she["angle_deg"]) > InteractPick.LOOK_DEG and not planted_goal_over_look:
		return {}                                  # he looks straight at a thing beside them: that is what he wants
	return rule.pick(theirs, pos, fwd)


static var planted_goal_over_look := false        # tests only: as it was, whoever the goal names has the key wherever he looks


## He has stopped: whoever he stands before answers, paced or not. The pacing keeps people quiet whom he walks past; one he
## goes up to and stops at must never stand there dumb (test_fix_companions FC1: three of six had no words at all).
func stands_before_one() -> bool:
	return _still_s >= float((_r("new_systems", {}) as Dictionary).get("stands_s", 0.6))


## How long he has stood where he is (a turn on the spot is standing).
func _watch_standing(dt: float) -> void:
	var a := host.get(&"player_actor") as Node3D
	if a == null or not a.is_inside_tree():
		return
	var at := Vector2(a.global_position.x, a.global_position.z)
	_still_s = _still_s + dt if at.distance_to(_still_at) <= STILL_MPS * dt else 0.0
	_still_at = at


static var planted_dumb_doors := false        # tests only: as it was, a door he had not met yet had no word however long he stood before it

## A fixed thing he has stopped before and looks straight at has its word too: nobody could go into the town hall in his first hour.
func _looks_at_it(c: Dictionary, pos: Vector3, fwd: Vector3) -> bool:
	return bool(c.get("fixed", false)) and not planted_dumb_doors and float(InteractPick.choose([c], pos, fwd).get("angle_deg", 180.0)) <= InteractPick.LOOK_DEG


## LivingValley.interact_target: the pick among what may come up now.
func pick(rule: InteractPick, cands: Array, pos: Vector3, fwd: Vector3) -> Dictionary:
	var asked := _who_the_goal_asks_for(rule, cands, pos, fwd)
	if not asked.is_empty():
		meet(system_of(asked), who_of(asked))
		return asked
	if not pacing_systems():
		return rule.pick(cands, pos, fwd)
	var stands := stands_before_one()
	var t := rule.pick(cands.filter(func(c: Dictionary) -> bool:
		return stands and (who_of(c) != "" or _looks_at_it(c, pos, fwd)) or may_meet(system_of(c), who_of(c))), pos, fwd)
	meet(system_of(t), who_of(t))
	return t


# ------------------------------------------------------------------ wiring and the frame

func _hud() -> ValleyHUD:
	var h: Variant = host.get(&"hud") if host != null else null
	return h as ValleyHUD if h is ValleyHUD and is_instance_valid(h) else null


## Wires the HUD's feedback line and the orchestrator's notice bar (LivingValley._bind_hud_orchestrator and each
## frame: a rebuilt HUD is wired again).
func bind() -> void:
	if not _start_known and host != null and host.get(&"session") != null:
		var t := _line_start()
		if t > 0:
			start_min = t
			_start_known = true
		elif start_min < 0:
			start_min = now_min()
	var vs := host.get(&"session") as ValleySession if host != null else null
	if vs != null and vs.quest_board != null:
		vs.quest_board.errand_book().sky = now_min
	var h := _hud()
	if h != null and (_hud_ref == null or _hud_ref.get_ref() != h):
		_hud_ref = weakref(h)
		h.shown_hook = Callable(self, &"_on_line_shown")
	var orch: Variant = host.get(&"hud_orchestrator") if host != null else null
	var bar: Variant = (orch as Object).get(&"notice_toast_bar") if orch != null and is_instance_valid(orch) else null
	if bar is NoticeToastBar and is_instance_valid(bar) and (_bar_ref == null or _bar_ref.get_ref() != bar):
		_bar_ref = weakref(bar)
		(bar as NoticeToastBar).gate = Callable(self, &"feed_gate")
		(bar as NoticeToastBar).fall_told.connect(func(who: String) -> void:
			var hud := host.get(&"hud") as ValleyHUD if is_instance_valid(host) else null
			if hud != null:
				hud.fall_told(who))
	_bind_aim(vs, orch)


## The goal line's sound hangs on this journey's journal and on the journal's card, whose sounds and its own are one hand's.
func _bind_aim(vs: ValleySession, orch: Variant) -> void:
	var ql := vs.quest_log if vs != null else null
	if ql != null and (_aim_log == null or _aim_log.get_ref() != ql):
		_aim_log = weakref(ql)
		aim_sound.forget()
		ql.aim_turned.connect(_on_aim_turned)
	var wo := orch as WorldHudOrchestrator if is_instance_valid(orch) else null
	if wo != null and wo.task_card != null and wo.task_card.chime != _chime_card:
		wo.task_card.chime = _chime_card
		aim_sound.play = func(action: StringName) -> void:
			if is_instance_valid(wo):
				wo.play_ui_foley(action)


func _on_aim_turned(slot: int, qid: String, done: bool) -> void:
	if slot == int(host.get(&"local_slot")):
		aim_sound.turned(qid, done)


## A card comes up. One that says no more than "it goes on" has no sound when an aim has sounded just now.
func _chime_card() -> void:
	var wo := host.get(&"hud_orchestrator") as WorldHudOrchestrator
	if wo == null or (wo.task_card.current().get("kind", &"") == &"moved" and not aim_sound.may_sound()):
		return
	wo.chime_task()
	aim_sound.told()


func _hear_aim(h: ValleyHUD) -> void:
	var l := OrientationLine.of(host.get(&"session") as Object)
	var step := l.current_step_id(int(host.get(&"local_slot"))) if l != null and goal_led.begins_with(OrientationLine.QUEST_PREFIX) else ""
	var wo := host.get(&"hud_orchestrator") as WorldHudOrchestrator
	var card_due := wo != null and wo.task_card != null and wo.task_card.waiting() > 0
	aim_sound.look(GOAL_EVERY_S, goal_led, step, h.is_goal_visible() and not card_due and not bool(host.call(&"_task_card_waits")))


## The one-line hook in LivingValley._process.
func tick(dt: float) -> void:
	if host == null or host.get(&"session") == null:
		return
	_watch_standing(dt)
	bind()
	var h := _hud()
	if h == null:
		return
	var pr := h.prompt_text() if h.is_prompt_visible() else ""
	if pr != _last_prompt:
		_last_prompt = pr
		_learn(pr)
	_goal_t -= dt
	if _goal_t > 0.0:
		return
	_goal_t = GOAL_EVERY_S
	_watch_arrival()
	var g := goal()
	h.set_goal_on_card(_card_tells_goal() or _task_is_told(g) or ValleyKeyGate.fight_on(host) == &"boss" or _goal_is_above())
	if g != h.goal_text():
		_learn(g)
		h.set_goal(g)
	_hear_aim(h)
	_release()
	_hurt_hint(h)


## The first time he comes out of a fight badly hurt, once in a journey: what mends him, by what he really carries.
const HURT_SHARE := 0.35
const HURT_KEY := "hint:hurt"


func _hurt_hint(h: ValleyHUD) -> void:
	var sess := host.get(&"session") as ValleySession
	var log: PlayerQuestLog = sess.quest_log if sess != null else null
	var slot := int(host.get(&"local_slot"))
	if log == null or log.was_hinted(slot, HURT_KEY) or h.in_the_thick() or not h.visible:
		return
	var a: Variant = host.get(&"player_actor")
	if not (a is RigActor) or not is_instance_valid(a) or (a as RigActor).vitals == null:
		return
	var v := (a as RigActor).vitals
	if v.hp <= 0.0 or v.hp > v.max_hp * HURT_SHARE:
		return
	log.note_hinted(slot, HURT_KEY)
	var line := hurt_words(PlayerGear.of(sess, slot))
	h.show_toast(line, 8.0)
	h.note_hint(line)


## What of his mends most and where it is: on the quick bar by its key, in the pack by the pack's; with nothing, who does it.
static func hurt_words(gear: PlayerGear) -> String:
	if gear != null:
		var c := QuickBar.first_use(gear, true)
		var on_bar := gear.item(int(gear.quick(c).get("item_id", 0))) if c > 0 else null
		if _mends(on_bar):
			return ScreenWords.w("valley.first_hour.hurt_on_the_bar", {"thing": GearCatalog.title(on_bar).to_lower(), "key": "[@%s]" % QuickBar.action_of(c)})
		for it: ItemModel in gear.ledger.list_items(gear.slot):
			if _mends(it):
				return ScreenWords.w("valley.first_hour.hurt_in_the_pack", {"thing": GearCatalog.title(it).to_lower()})
	return ScreenWords.w("valley.first_hour.hurt_with_nothing")


static func _mends(it: ItemModel) -> bool:
	return it != null and GearCatalog.use_of(it) in ["bind", "drink"] and float(GearCatalog.thing_row(it.base_id).get("heal", 0.0)) > 0.0


## Lets out the first waiting feedback-line notice the gate allows now; lets go the stale ones.
## A great line's word, said before the first line had begun and waiting here since, keeps waiting until the line is his no more.
## A word from afar ("afar": who would ride with him now) also waits on the day he brought Wilkin home while somebody calls him: one
## caller a day.
func _not_yet(kind: String) -> bool:
	var e := StoryEngine.of(host.get(&"session") as Object) if kind in ["story", "afar"] and host.get(&"session") != null else null
	var slot := int(host.get(&"local_slot"))
	if e == null or kind == "story" or e.held(slot):
		return e != null and e.held(slot)
	var l := OrientationLine.of(host.get(&"session") as Object)
	var since := l.free_for(slot) if l != null else -1
	return since >= 0 and since < OrientationLine.HOME_DAY_MIN and ValleyStories.calling(host) != ""


## His step has just changed: the line follows in the same frame. The old aim stood for a moment beside the word of the new one.
func look_now() -> void:
	_goal_t = 0.0
	tick(0.0)


func _release() -> void:
	for i in range(queue.size() - 1, -1, -1):
		if _not_yet(String((queue[i] as Dictionary)["kind"])):
			(queue[i] as Dictionary)["at"] = now_min()
		elif _stale(String((queue[i] as Dictionary)["kind"]), int((queue[i] as Dictionary)["at"])):
			queue.remove_at(i)
			dropped += 1
	for i in queue.size():
		var q: Dictionary = queue[i]
		if not _not_yet(String(q.kind)) and may_show(String(q.text), String(q.kind)):
			queue.remove_at(i)
			_show(String(q.text), String(q.kind), float(q.duration))
			return


## The corner card is open on the very step the goal line would name.
## While the journal's pop-up tells his aim, the line beside it would say it twice: it waits until the card is gone. A pop-up of
## another task, one without an aim, or one that waited so long that he is already further on, takes no aim from him (CG12, OT8:
## whatever was written into the journal, his aim went out for twelve seconds).
func _task_is_told(aim: String) -> bool:
	var orch: Variant = host.get(&"hud_orchestrator")
	var o := host.get_node_or_null("ValleyOrientation") as ValleyOrientation
	return aim.strip_edges() != "" and (orch is WorldHudOrchestrator and (orch as WorldHudOrchestrator).task_card != null and (orch as WorldHudOrchestrator).task_card.tells(aim.strip_edges())
		or o != null and o.will_tell(aim.strip_edges()))


func _card_tells_goal() -> bool:
	var orch: Variant = host.get(&"hud_orchestrator")
	var ov: Variant = (orch as Object).get(&"onboarding_overlay") if is_instance_valid(orch) else null
	var slot := int(host.get(&"local_slot"))
	if not is_instance_valid(ov) or bool((ov as Object).get(&"compact_quest")) or not (ov as Object).call(&"has_quest_beat", slot) or not (ov as Object).call(&"is_effectively_visible", slot):
		return false
	return String(_QuestGoal.tracked(host, slot).get("quest_kind", "")) == OrientationLine.QUEST_KIND


static var planted_no_way_home := false      # tests: as it was

## Below ground a goal above it has no line: it is told again when he is out (the compass shows the way out).
func _goal_is_above() -> bool:
	if not bool(host.get(&"_in_dungeon")):
		return false
	var slot := int(host.get(&"local_slot"))
	var l := OrientationLine.of(host.get(&"session") as Object)
	if not planted_no_way_home and l != null and l.current_step_id(slot) == "home" and String(_QuestGoal.tracked(host, slot).get("quest_kind", "")) == OrientationLine.QUEST_KIND:
		return false                    # the boy runs, and nothing else says what is next: his line stood empty all the way up
	var g := _QuestGoal.goal(host, int(host.get(&"local_slot")))
	return g.is_empty() or String(g["way"]) == "out"


## The goal line: a great line's meeting that is due, else the quest he tracks in the journal, the guided road's step in its own words; else the road's step,
## else the first active quest, else what anyone can do in town. The compass follows the same choice (QuestGoal.tracked).
func goal() -> String:
	var life := ValleyLife.of(host)
	var tlife: Object = life.provider("townlife") if life != null else null
	var g := ValleyStories.due_goal(host)                              # somebody stands there and waits (cloud MQ)
	goal_led = ValleyStories.due_quest(host, int(host.get(&"local_slot"))) if g != "" else ""
	if g == "":
		g = WordGiven.goal(host)                                        # the cart he walks beside (cloud W)
		goal_led = "word:beside" if g != "" else ""
	var word := _QuestGoal.given(host, int(host.get(&"local_slot"))) if g == "" else {}      # his master's work of today, or the caller of his past (cloud PR): the compass leads there too
	if String(word.get("key", "")) in ["given:duty", "given:own_life"]:
		g = String(word["line"])
		goal_led = "given:duty"
	var o := host.get_node_or_null("ValleyOrientation") as ValleyOrientation
	var followed := _QuestGoal.tracked(host, int(host.get(&"local_slot")))
	var first := o.line() if o != null else null
	if g == "" and o != null and (first == null or not first.rests(int(host.get(&"local_slot"))) or not followed.is_empty()) and (followed.is_empty() or String(followed.get("quest_kind", "")) == OrientationLine.QUEST_KIND):
		g = o.goal_line()
		goal_led = String(followed.get("quest_id", "")) if g != "" else ""
	if g == "":
		g = String(word.get("line", ""))
		goal_led = String(word.get("key", "")) if g != "" else ""
	var s: Variant = host.get(&"session")
	var ql: Variant = (s as Object).get(&"quest_log") if s != null else null
	var slot := int(host.get(&"local_slot"))
	if g == "" and ql is PlayerQuestLog and (ql as PlayerQuestLog).has_slot(slot):
		var pin := (ql as PlayerQuestLog).get_pinned_quest_id(slot)
		for e: Dictionary in (ql as PlayerQuestLog).get_entries(slot, "active"):
			if _QuestGoal.resting_first(host, slot, e):
				continue
			var obj := String(e.get("objective", "")).strip_edges()
			var qid := String(e.get("quest_id", ""))
			if ValleyErrands.is_errand_quest(qid) and (s as Object).get(&"quest_board") is ValleyQuestBoard:
				var now := ((s as Object).get(&"quest_board") as ValleyQuestBoard).errand_book().line_now(slot, qid.trim_prefix(ValleyErrands.ERRAND_PREFIX))
				obj = _QuestGoal.Where.said(host, slot, qid.trim_prefix(ValleyErrands.ERRAND_PREFIX), now if now != "" else obj)
			if obj == "":
				obj = String(e.get("title", "")).strip_edges()
			if obj != "" and (g == "" or String(e.get("quest_id", "")) == pin):
				g = obj
				goal_led = qid
		var abed := _QuestGoal.sleeps(host, slot) if g != "" else ""      # lane N: the mark leads to a door behind which somebody sleeps
		if abed != "":
			g = abed
	if g == "":
		var l := OrientationLine.of(s as Object)
		var since := l.free_for(slot) if l != null else -1
		if since >= 0 and since < OrientationLine.HOME_DAY_MIN and not OrientationLine.planted_all_at_once:
			if since < OrientationLine.JUST_HOME_MIN and l.home_for(slot) >= 0 and ValleyOrientation.in_the_flagon(host):
				return ""                                                # Marta's thanks have the room to themselves
			g = ValleyStories.calling(host)                            # who asks for him then is his one matter: the aim names nothing else
	if g == "":
		g = ThemeLife.goal_for(host, slot)      # B5: the theme's own first days (ThemeLife), "" for the default theme
	if g == "":
		g = war_goal(host, slot)
	if g == "" and tlife != null:
		g = TownDuty.goal(tlife, host, true)                             # else: who has work for him today
	if g == "":
		# A merchant has work of his own (cloud PR): his shop, not the notice board.
		var vl := ValleyLife.of(host)
		var shop := TownOwn.start_shop(vl.provider("townlife"), host) if vl != null else {}
		g = UiPanelModel.shared_strings().tr_key("hud.goal.shop", {"shop": String(shop["name"])}) if not shop.is_empty() else ("" if o != null and not o.takeover_info().is_empty() else String(FreeGoal.read(host)["words"]))      # "find work" is a stranger's: whoever lives here has a life
	return whole(g, int((_r("goal", {}) as Dictionary).get("max_chars", 96)))


## As many whole sentences of `g` as `cap` letters hold, and never less than the first one: a goal is not cut in the middle of a
## sentence (QA audit 9); the plate grows with it.
static func whole(g: String, cap: int) -> String:
	if g.length() <= cap:
		return g
	var out := ""
	for i in g.length():
		if i == g.length() - 1 or (g[i + 1] == " " and (g[i] in ".!?" or (g[i] in "\"”" and i > 0 and g[i - 1] in ".!?"))):
			if out != "" and i + 1 > cap:
				break
			out = g.left(i + 1)
	return out


## "A Land at War" (experiences.json `begins`: at_war): until he has put his hand to a roll the goal is the man who calls for hands
## (QA V10: the board and the Flagon it named know of no war). The war and the man stand in one sentence: with long names only the
## first has room (`whole`), and then the line said that there is a war and not what to do. "" in every other journey, and where no banner is at war.
static func war_goal(p_host: Node, slot: int) -> String:
	var crown := crown_goal(p_host, slot)
	if crown != "":
		return crown
	var s: Variant = p_host.get(&"session")
	var j: Variant = (s as Object).get(&"journey") if s != null else null
	var ex: Variant = (j as Dictionary).get("experience", {}) if j is Dictionary else {}
	if not (ex is Dictionary) or String(JourneyExperiences.find(String((ex as Dictionary).get("id", ""))).get("begins", "")) != "at_war":
		return ""
	var sv := ValleyService.of(p_host)
	var calling := sv.banners().filter(func(b: Dictionary) -> bool: return ValleyService.calls_to(b) != "")
	if String(sv.state(slot).get("status", "")) != "" or calling.is_empty():
		return ""
	var b0: Dictionary = calling[0]         # which war: named (QA AUDIT_6 no. 5), in the short names people use, to stay on one line
	return UiPanelModel.shared_strings().tr_key("hud.goal.war", {"who": sv.serjeant_name(), "foe": short_realm(String(b0.get("enemy_name", ""))), "in_town": AwayTown.in_home_town(p_host, slot)})


## A ruler at war: the war is his errand before any village's (docs/cloud/w/WAR_PLAYED.md: the line spoke of a cart in Bramaewick from
## the herald to the peace). Until the hosts march, the hour and where he says that he comes too; after it, where he reads how it stands.
static func crown_goal(p_host: Node, slot: int) -> String:
	if planted_no_crown:
		return ""
	var c := p_host.get_node_or_null(ValleyWarCampaign.NODE_NAME) as ValleyWarCampaign
	var desk := c._desk() if c != null else null
	if desk == null or not desk.is_ruler(slot):
		return ""
	if c.queued().any(func(q: Dictionary) -> bool: return String(q.kind) == "brought"):
		return ""                                     # their herald is still on the road with it
	var wars: Array = desk.wars(slot)
	if wars.is_empty():
		return ""
	var w: Dictionary = wars[0]
	var foe := short_realm(String(w.get("realm_name", "")))
	var marches := int(w.get("march_tick", 0))
	var key := "hud.goal.war_stands"
	if c._now() < marches:
		key = "hud.goal.war_pledged" if int(ValleyBattle.of(p_host).marching.get(slot, 0)) != 0 else "hud.goal.war_march"
	return UiPanelModel.shared_strings().tr_key(key, {"foe": foe, "when": ValleyWarCampaign.when(marches, c._now())})


## "the Holy See of Torimund" -> "Torimund"; a name without "of" stays whole.
static func short_realm(full: String) -> String:
	return full.get_slice(" of ", 1) if full.contains(" of ") else full
