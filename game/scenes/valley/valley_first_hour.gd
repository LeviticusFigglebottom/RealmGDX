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
const _QuestGoal := preload("res://quests/quest_goal.gd")
const FreeGoal := preload("res://scenes/valley/free_goal.gd")
const GOAL_EVERY_S := 0.5
## Tests only (test_z_first_hour --planted): true lets every notice through at once, as before cloud Z.
static var planted_no_pacing := false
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


static func of(valley: Node) -> ValleyFirstHour:
	var zzt := Time.get_ticks_usec()
	var n := valley.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd of:61")
	if n is ValleyFirstHour:
		return n as ValleyFirstHour
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd of:63")
	var o := ValleyFirstHour.new()
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd of:64")
	o.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd of:65")
	o.host = valley
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd of:66")
	valley.add_child(o)
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd of:67")
	return o


static func rules() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _rules.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_REL)
		_rules = raw as Dictionary if raw is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd rules:74")
	return _rules


static func _r(key: String, dflt: Variant) -> Variant:
	var zzt := Time.get_ticks_usec()
	return rules().get(key, dflt)


## The one door for a notice that is not the player's own act (news, a proclamation, the market's talk): shown now if
## the gate allows, else it waits its turn. Falls back to the feedback line when the valley has no gate.
static func tell(valley: Node, text: String, kind: String, duration := 3.5) -> void:
	var zzt := Time.get_ticks_usec()
	if valley == null or text.strip_edges() == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd tell:86")
	var fh := valley.get_node_or_null(NODE_NAME) as ValleyFirstHour
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd tell:87")
	if fh != null:
		fh.offer(text, kind, duration)
		return
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd tell:90")
	var h: Variant = valley.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd tell:91")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", text, duration)


# ------------------------------------------------------------------ the clock

## The minute the player sees: the Chronicle's tick (it moves in whole hours) refined by the sky clock.
func now_min() -> int:
	var zzt := Time.get_ticks_usec()
	var s: Variant = host.get(&"session") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd now_min:100")
	var c := int((s as Object).call(&"_current_chronicle_tick")) if s != null and (s as Object).has_method(&"_current_chronicle_tick") else 0
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd now_min:101")
	var rig: Variant = host.get(&"atmosphere_rig") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd now_min:102")
	if not (rig is AtmosphereRig) or not is_instance_valid(rig):
		return c
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd now_min:104")
	var d := posmod(int((rig as AtmosphereRig).get_hour() * 60.0) - posmod(c, 1440), 1440)
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd now_min:105")
	if d > 720:
		d -= 1440
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd now_min:107")
	return c + d


func played_min() -> int:
	var zzt := Time.get_ticks_usec()
	return now_min() - start_min if start_min >= 0 else 0


## The journey's first minute: the tick the guided road was offered (a New Journey offers it on its first frame, and
## the save keeps it), -1 while there is no line yet.
func _line_start() -> int:
	var zzt := Time.get_ticks_usec()
	var o := host.get_node_or_null("ValleyOrientation") as ValleyOrientation
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _line_start:118")
	var l: OrientationLine = o.line() if o != null else null
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _line_start:119")
	if l != null and l.has_slot(int(host.get(&"local_slot"))):
		return int(l.state(int(host.get(&"local_slot"))).get("offered_tick", -1))
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _line_start:121")
	return -1


## The journey's first morning (05:00 of the day after it began): what is held for it waits until then.
func morning_min() -> int:
	var zzt := Time.get_ticks_usec()
	return (int(start_min / 1440) + 1) * 1440 + 5 * 60


func first_morning() -> bool:
	var zzt := Time.get_ticks_usec()
	return now_min() >= morning_min()


## A waiting notice of `kind` that first waited at minute `since` is stale (let go): its age counts from the moment it
## could first have been shown (the first morning, for the kinds held for it).
func _stale(kind: String, since: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var ripe := maxi(since, morning_min()) if kind in (_r("hold_until_first_morning", []) as Array) else since
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _stale:137")
	return now_min() - ripe > int(_r("drop_after_min", 90))


# ------------------------------------------------------------------ names

static func _common_words() -> Dictionary:
	var zzt := Time.get_ticks_usec()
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
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _common_words:154")
	return _common


## The proper names in `text`: capitalised words not at the start of a sentence, or at one but never seen in lower
## case in the player strings and dialogue ("Vespera" is a name; "Look" and "The" are not).
static func names_in(text: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd names_in:161")
	var common := _common_words()
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd names_in:162")
	var rx := RegEx.create_from_string("[A-Z][a-z']{2,}")
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd names_in:163")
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
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd names_in:174")
	return out


var _names_cache := {}           # text -> names_in(text): the gate asks about a waiting notice every frame


func _new_names(text: String) -> Array:
	var zzt := Time.get_ticks_usec()
	if not _names_cache.has(text):
		if _names_cache.size() > 256:
			_names_cache.clear()
		_names_cache[text] = names_in(text)
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _new_names:185")
	return (_names_cache[text] as Array).filter(func(w: String) -> bool: return not names_seen.has(w))


func _learn(text: String) -> void:
	var zzt := Time.get_ticks_usec()
	var now := now_min()
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _learn:190")
	for w: String in _new_names(text):
		names_seen[w] = now
		name_log.append(now)


static func _in_window(log: Array, now: int, span: int) -> int:
	var zzt := Time.get_ticks_usec()
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _in_window:197")
	for m: int in log:
		if now - m < span:
			n += 1
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _in_window:200")
	return n


# ------------------------------------------------------------------ the gate

## Whether a notice that is not urgent may show now.
func may_show(text: String, kind: String) -> bool:
	var zzt := Time.get_ticks_usec()
	if planted_no_pacing:
		return true
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd may_show:209")
	var now := now_min()
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd may_show:210")
	if kind in (_r("hold_until_first_morning", []) as Array) and not first_morning():
		return false
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd may_show:212")
	var per_day: Dictionary = _r("per_day", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd may_show:213")
	if per_day.has(kind) and int(day_counts.get("%s:%d" % [kind, int(now / 1440)], 0)) >= int(per_day[kind]):
		return false
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd may_show:215")
	var span := int(_r("window_min", 10))
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd may_show:216")
	if _in_window(shown, now, span) >= int(_r("ambient_notices_per_window", 3)):
		return false
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd may_show:218")
	if arriving() and shown_since_arrival >= int((_r("arrival", {}) as Dictionary).get("ambient_notices", 1)):
		return false
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd may_show:220")
	if not ambient_log.is_empty() and now - int(ambient_log[-1]) < int(_r("min_gap_min", 2)):
		return false
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd may_show:222")
	if played_min() < int(_r("first_hour_min", 60)):
		if _in_window(name_log, now, span) + _new_names(text).size() > int(_r("ambient_names_per_window", 4)):
			return false
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd may_show:225")
	return true


## True for the first `arrival.window_min` minutes in a settlement: its ambient notices are fewer (`arrival.
## ambient_notices`), so that with one urgent notice an arrival shows two; the rest wait, or go by untold.
func arriving() -> bool:
	var zzt := Time.get_ticks_usec()
	return arrived_at >= 0 and now_min() - arrived_at < int((_r("arrival", {}) as Dictionary).get("window_min", 10))


## Notes the settlement the player stands in or at the edge of (its radius and `arrival.edge_m`): coming into another
## one than before starts an arrival. With no country (no settlement records) there is none.
func _watch_arrival() -> void:
	var zzt := Time.get_ticks_usec()
	var d := SettlementServices.design_of(host)
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _watch_arrival:238")
	var pa: Variant = host.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _watch_arrival:239")
	if d == null or not (pa is Node3D) or not is_instance_valid(pa):
		return
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _watch_arrival:241")
	var at := (pa as Node3D).global_position
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _watch_arrival:242")
	var edge := float((_r("arrival", {}) as Dictionary).get("edge_m", 60.0))
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _watch_arrival:243")
	var here := ""
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _watch_arrival:244")
	for r: Dictionary in (d.get(&"settlement_recs") as Array):
		if Vector2(at.x, at.z).distance_to(r["pos"] as Vector2) <= float(r.get("radius", 0.0)) + edge:
			here = String(r.get("id", ""))
			break
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _watch_arrival:248")
	if here != "" and here != _in_town:
		arrived_at = now_min()
		shown_since_arrival = _in_window(shown, arrived_at, int((_r("arrival", {}) as Dictionary).get("lookback_min", 20)))
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _watch_arrival:251")
	_in_town = here


## A notice reached the screen: counted, its names learnt, its kind's day count taken.
func note_shown(text: String, kind := "") -> void:
	var zzt := Time.get_ticks_usec()
	var now := now_min()
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd note_shown:257")
	shown.append(now)
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd note_shown:258")
	shown_since_arrival += 1
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd note_shown:259")
	_learn(text)
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd note_shown:260")
	if kind != "":
		ambient_log.append(now)
		if ambient_log.size() > 8:
			ambient_log.pop_front()
		var k := "%s:%d" % [kind, int(now / 1440)]
		day_counts[k] = int(day_counts.get(k, 0)) + 1
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd note_shown:266")
	var span := int(_r("window_min", 10))
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd note_shown:267")
	while not shown.is_empty() and now - int(shown[0]) >= span * 6:
		shown.pop_front()
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd note_shown:269")
	while not name_log.is_empty() and now - int(name_log[0]) >= span * 6:
		name_log.pop_front()


## A feedback-line notice: shown now, or queued.
func offer(text: String, kind: String, duration := 3.5) -> void:
	var zzt := Time.get_ticks_usec()
	if not ThemeTown.offers("notice:" + kind):
		return                       # B5: the active theme's town does not speak of this
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd offer:277")
	if may_show(text, kind):
		_show(text, kind, duration)
		return
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd offer:280")
	held += 1
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd offer:281")
	queue.append({"text": text, "kind": kind, "duration": duration, "at": now_min()})
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd offer:282")
	while queue.size() > int(_r("queue_max", 6)):
		queue.pop_front()
		dropped += 1


var _pending_kind := ""


func _show(text: String, kind: String, duration: float) -> void:
	var zzt := Time.get_ticks_usec()
	var h := _hud()
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _show:292")
	if h == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _show:294")
	_pending_kind = kind
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _show:295")
	h.show_toast(text, duration)          # its shown_hook counts it (with the kind)
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _show:296")
	_pending_kind = ""


func _on_line_shown(text: String) -> void:
	var zzt := Time.get_ticks_usec()
	note_shown(text, _pending_kind)


## NoticeToastBar.gate: urgent feed notices (the player's deeds, danger) show; the rest are paced.
func feed_gate(item: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var key := String(item.get("entry_key", ""))
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd feed_gate:306")
	var text := String(item.get("text", ""))
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd feed_gate:307")
	var urgent := key.begins_with("deed.") or key in (_r("urgent_feed_keys", []) as Array) \
			or float(item.get("importance", 0.0)) >= float(_r("urgent_importance", 0.95))
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd feed_gate:309")
	var kind := String((_r("feed_kinds", {}) as Dictionary).get(key.trim_prefix("event."), "news"))
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd feed_gate:310")
	var seq := int(item.get("seq", 0))
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd feed_gate:311")
	if not ThemeTown.offers("notice:" + kind):
		return NoticeBarT.GATE_DROP
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd feed_gate:313")
	if urgent or may_show(text, kind):
		waiting.erase(seq)
		note_shown(text, "" if urgent else kind)
		return NoticeBarT.GATE_SHOW
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd feed_gate:317")
	if not waiting.has(seq):
		waiting[seq] = now_min()
		held += 1
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd feed_gate:320")
	if _stale(kind, int(waiting[seq])) or _older_waiting(seq) >= int(_r("queue_max", 6)):
		waiting.erase(seq)
		dropped += 1
		return NoticeBarT.GATE_DROP
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd feed_gate:324")
	return NoticeBarT.GATE_WAIT


func _older_waiting(seq: int) -> int:
	var zzt := Time.get_ticks_usec()
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _older_waiting:329")
	for s: int in waiting:
		if s > seq:
			n += 1
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _older_waiting:332")
	return n


# ------------------------------------------------------------------ one new system at a time

var met := {}                     # system -> played minute it was first offered, and the one in it as "system#who"
const STILL_MPS := 0.3            # slower than this he stands
var _still_at := Vector2.INF
var _still_s := 0.0
var shown_round := false          # he asked to be shown the valley (ValleyOrientation.choose "begin")


## Only the first hour of a player being shown the valley is paced; one who set the road aside goes his own way.
func pacing_systems() -> bool:
	var zzt := Time.get_ticks_usec()
	if planted_no_pacing or not (shown_round or _resumed()) or not _start_known or played_min() >= int(_r("first_hour_min", 60)):
		return false
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd pacing_systems:348")
	var o := host.get_node_or_null("ValleyOrientation") as ValleyOrientation
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd pacing_systems:349")
	var l: OrientationLine = o.line() if o != null else null
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd pacing_systems:350")
	var slot := int(host.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd pacing_systems:351")
	return l != null and l.is_active(slot) and not l.offer_pending(slot)


## A journey loaded in its first hour: he had asked to be shown the valley, and whatever he had met by then stays met (both
## were kept in this node alone, so a quick load let everything come up at once).
func _resumed() -> bool:
	var zzt := Time.get_ticks_usec()
	var o := host.get_node_or_null("ValleyOrientation") as ValleyOrientation
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _resumed:358")
	var l: OrientationLine = o.line() if o != null else null
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _resumed:359")
	var slot := int(host.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _resumed:360")
	if l == null or not l.is_active(slot) or l.offer_pending(slot):
		return false
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _resumed:362")
	shown_round = true
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _resumed:363")
	met = l.first_met(slot)
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _resumed:364")
	return true


## Whether Marta has welcomed him, or his first evening is behind him another way.
func _welcomed() -> bool:
	var zzt := Time.get_ticks_usec()
	var o := host.get_node_or_null("ValleyOrientation") as ValleyOrientation
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _welcomed:370")
	var l: OrientationLine = o.line() if o != null else null
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _welcomed:371")
	return l == null or l.is_welcomed(int(host.get(&"local_slot")))


## The one of its system a candidate is ("" where the system is one thing): two companions are two people to meet.
static func who_of(c: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return String(c.get("cid", ""))


## The system an interact candidate belongs to ("" for the town itself, which is never held).
static func system_of(c: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var k := String(c.get("kind", ""))
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd system_of:382")
	if k == ValleyLife.KIND:
		k = "life:" + String(c.get("provider", ""))
	elif k == "rehost":
		k = "rehost:" + String((c.get("rec", {}) as Dictionary).get("kind", ""))
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd system_of:386")
	return String(((_r("new_systems", {}) as Dictionary).get("of", {}) as Dictionary).get(k, ""))


## Whether `system` may come up now: met before, or no other new one within the gap. Until Marta has welcomed him only the
## first of them all does, and of two companions only the first one met (QA's V198: five stand on the way to the Flagon).
func may_meet(system: String, who := "") -> bool:
	var zzt := Time.get_ticks_usec()
	if system == "" or not pacing_systems():
		return true
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd may_meet:394")
	var ns: Dictionary = _r("new_systems", {})
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd may_meet:395")
	var key := system if who == "" else system + "#" + who
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd may_meet:396")
	if met.has(key) or (met.has(system) and (who == "" or _welcomed())):
		return true
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd may_meet:398")
	if not met.is_empty() and bool(ns.get("one_before_welcome", false)) and not _welcomed():
		return false
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd may_meet:400")
	var gap := int(ns.get("gap_min", 10))
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd may_meet:401")
	var now := played_min()
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd may_meet:402")
	for s: String in met:
		if now - int(met[s]) < gap:
			return false
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd may_meet:405")
	return true


## `system` has come up (its words are on the HUD).
func meet(system: String, who := "") -> void:
	var zzt := Time.get_ticks_usec()
	if system == "" or not pacing_systems():
		return
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd meet:412")
	var key := system if who == "" else system + "#" + who
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd meet:413")
	if met.has(key):
		return
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd meet:415")
	met[key] = played_min()
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd meet:416")
	if not met.has(system):
		met[system] = met[key]
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd meet:418")
	var o := host.get_node_or_null("ValleyOrientation") as ValleyOrientation
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd meet:419")
	if o != null and o.line() != null:
		o.line().set_first_met(int(host.get(&"local_slot")), met)


## The person the followed quest leads to goes before anyone beside them: "Spar with Ser Aldric" is what the card asks,
## so the key does not offer his neighbour. {} when nobody is asked for, or they are out of reach or behind him.
func _who_the_goal_asks_for(rule: InteractPick, cands: Array, pos: Vector3, fwd: Vector3) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if host == null or cands.size() < 2:                # nobody to go before
		return {}
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _who_the_goal_asks_for:428")
	var g := _QuestGoal.goal(host, int(host.get(&"local_slot")))
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _who_the_goal_asks_for:429")
	if not bool(g.get("person", false)):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _who_the_goal_asks_for:431")
	var at: Vector3 = g["pos"]
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _who_the_goal_asks_for:432")
	var theirs := cands.filter(func(c: Dictionary) -> bool:
		var p: Vector3 = c["pos"]
		return Vector2(p.x - at.x, p.z - at.z).length() < 0.5)
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _who_the_goal_asks_for:435")
	return rule.pick(theirs, pos, fwd) if not InteractPick.choose(theirs, pos, fwd).is_empty() else {}


## He has stopped: whoever he stands before answers, paced or not. The pacing keeps people quiet whom he walks past; one he
## goes up to and stops at must never stand there dumb (test_fix_companions FC1: three of six had no words at all).
func stands_before_one() -> bool:
	var zzt := Time.get_ticks_usec()
	return _still_s >= float((_r("new_systems", {}) as Dictionary).get("stands_s", 0.6))


## How long he has stood where he is (a turn on the spot is standing).
func _watch_standing(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var a := host.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _watch_standing:447")
	if a == null or not a.is_inside_tree():
		return
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _watch_standing:449")
	var at := Vector2(a.global_position.x, a.global_position.z)
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _watch_standing:450")
	_still_s = _still_s + dt if at.distance_to(_still_at) <= STILL_MPS * dt else 0.0
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _watch_standing:451")
	_still_at = at


## LivingValley.interact_target: the pick among what may come up now.
func pick(rule: InteractPick, cands: Array, pos: Vector3, fwd: Vector3) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var asked := _who_the_goal_asks_for(rule, cands, pos, fwd)
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd pick:457")
	if not asked.is_empty():
		meet(system_of(asked), who_of(asked))
		return asked
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd pick:460")
	if not pacing_systems():
		return rule.pick(cands, pos, fwd)
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd pick:462")
	var stands := stands_before_one()
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd pick:463")
	var t := rule.pick(cands.filter(func(c: Dictionary) -> bool:
		return stands and who_of(c) != "" or may_meet(system_of(c), who_of(c))), pos, fwd)
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd pick:465")
	meet(system_of(t), who_of(t))
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd pick:466")
	return t


# ------------------------------------------------------------------ wiring and the frame

func _hud() -> ValleyHUD:
	var zzt := Time.get_ticks_usec()
	var h: Variant = host.get(&"hud") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _hud:473")
	return h as ValleyHUD if h is ValleyHUD and is_instance_valid(h) else null


## Wires the HUD's feedback line and the orchestrator's notice bar (LivingValley._bind_hud_orchestrator and each
## frame: a rebuilt HUD is wired again).
func bind() -> void:
	var zzt := Time.get_ticks_usec()
	if not _start_known and host != null and host.get(&"session") != null:
		var t := _line_start()
		if t > 0:
			start_min = t
			_start_known = true
		elif start_min < 0:
			start_min = now_min()
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd bind:486")
	var h := _hud()
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd bind:487")
	if h != null and (_hud_ref == null or _hud_ref.get_ref() != h):
		_hud_ref = weakref(h)
		h.shown_hook = Callable(self, &"_on_line_shown")
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd bind:490")
	var orch: Variant = host.get(&"hud_orchestrator") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd bind:491")
	var bar: Variant = (orch as Object).get(&"notice_toast_bar") if orch != null and is_instance_valid(orch) else null
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd bind:492")
	if bar is NoticeToastBar and is_instance_valid(bar) and (_bar_ref == null or _bar_ref.get_ref() != bar):
		_bar_ref = weakref(bar)
		(bar as NoticeToastBar).gate = Callable(self, &"feed_gate")


## The one-line hook in LivingValley._process.
func tick(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if host == null or host.get(&"session") == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd tick:501")
	_watch_standing(dt)
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd tick:502")
	bind()
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd tick:503")
	var h := _hud()
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd tick:504")
	if h == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd tick:506")
	var pr := h.prompt_text() if h.is_prompt_visible() else ""
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd tick:507")
	if pr != _last_prompt:
		_last_prompt = pr
		_learn(pr)
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd tick:510")
	_goal_t -= dt
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd tick:511")
	if _goal_t > 0.0:
		return
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd tick:513")
	_goal_t = GOAL_EVERY_S
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd tick:514")
	_watch_arrival()
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd tick:515")
	h.set_goal_on_card(_card_tells_goal() or ValleyKeyGate.fight_on(host) == &"boss" or _goal_is_above())
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd tick:516")
	var g := goal()
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd tick:517")
	if g != h.goal_text():
		_learn(g)
		h.set_goal(g)
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd tick:520")
	_release()


## Lets out the first waiting feedback-line notice the gate allows now; lets go the stale ones.
func _release() -> void:
	var zzt := Time.get_ticks_usec()
	for i in range(queue.size() - 1, -1, -1):
		if _stale(String((queue[i] as Dictionary)["kind"]), int((queue[i] as Dictionary)["at"])):
			queue.remove_at(i)
			dropped += 1
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _release:529")
	for i in queue.size():
		var q: Dictionary = queue[i]
		if may_show(String(q.text), String(q.kind)):
			queue.remove_at(i)
			_show(String(q.text), String(q.kind), float(q.duration))
			return


## The corner card is open on the very step the goal line would name.
func _card_tells_goal() -> bool:
	var zzt := Time.get_ticks_usec()
	var orch: Variant = host.get(&"hud_orchestrator")
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _card_tells_goal:540")
	var ov: Variant = (orch as Object).get(&"onboarding_overlay") if is_instance_valid(orch) else null
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _card_tells_goal:541")
	var slot := int(host.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _card_tells_goal:542")
	if not is_instance_valid(ov) or bool((ov as Object).get(&"compact_quest")) or not (ov as Object).call(&"has_quest_beat", slot) or not (ov as Object).call(&"is_effectively_visible", slot):
		return false
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _card_tells_goal:544")
	return String(_QuestGoal.tracked(host, slot).get("quest_kind", "")) == OrientationLine.QUEST_KIND


## Below ground a goal above it has no line: it is told again when he is out (the compass shows the way out).
func _goal_is_above() -> bool:
	var zzt := Time.get_ticks_usec()
	if not bool(host.get(&"_in_dungeon")):
		return false
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _goal_is_above:551")
	var g := _QuestGoal.goal(host, int(host.get(&"local_slot")))
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd _goal_is_above:552")
	return g.is_empty() or String(g["way"]) == "out"


## The goal line: a great line's meeting that is due, else the quest he tracks in the journal, the guided road's step in its own words; else the road's step,
## else the first active quest, else what anyone can do in town. The compass follows the same choice (QuestGoal.tracked).
func goal() -> String:
	var zzt := Time.get_ticks_usec()
	var life := ValleyLife.of(host)
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd goal:559")
	var tlife: Object = life.provider("townlife") if life != null else null
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd goal:560")
	var g := ValleyStories.due_goal(host)                              # somebody stands there and waits (cloud MQ)
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd goal:561")
	if g == "" and tlife != null:
		g = TownDuty.goal(tlife, host)                                  # the work he has just been given (cloud PR)
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd goal:563")
	var o := host.get_node_or_null("ValleyOrientation") as ValleyOrientation
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd goal:564")
	var followed := _QuestGoal.tracked(host, int(host.get(&"local_slot")))
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd goal:565")
	if g == "" and o != null and (followed.is_empty() or String(followed.get("quest_kind", "")) == OrientationLine.QUEST_KIND):
		g = o.goal_line()
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd goal:567")
	if g == "":
		g = TownKin.goal(host)      # a word given to the one of his past who called him (cloud PR)
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd goal:569")
	var s: Variant = host.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd goal:570")
	var ql: Variant = (s as Object).get(&"quest_log") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd goal:571")
	var slot := int(host.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd goal:572")
	if g == "" and ql is PlayerQuestLog and (ql as PlayerQuestLog).has_slot(slot):
		var pin := (ql as PlayerQuestLog).get_pinned_quest_id(slot)
		for e: Dictionary in (ql as PlayerQuestLog).get_entries(slot, "active"):
			var obj := String(e.get("objective", "")).strip_edges()
			if obj == "":
				obj = String(e.get("title", "")).strip_edges()
			if obj != "" and (g == "" or String(e.get("quest_id", "")) == pin):
				g = obj
		var abed := _QuestGoal.sleeps(host, slot) if g != "" else ""      # lane N: the mark leads to a door behind which somebody sleeps
		if abed != "":
			g = abed
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd goal:583")
	if g == "":
		g = ThemeLife.goal_for(host, slot)      # B5: the theme's own first days (ThemeLife), "" for the default theme
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd goal:585")
	if g == "":
		g = war_goal(host, slot)
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd goal:587")
	if g == "" and tlife != null:
		g = TownDuty.goal(tlife, host, true)                             # else: who has work for him today
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd goal:589")
	if g == "":
		# A merchant has work of his own (cloud PR): his shop, not the notice board.
		var vl := ValleyLife.of(host)
		var shop := TownOwn.start_shop(vl.provider("townlife"), host) if vl != null else {}
		g = UiPanelModel.shared_strings().tr_key("hud.goal.shop", {"shop": String(shop["name"])}) if not shop.is_empty() else String(FreeGoal.read(host)["words"])
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd goal:594")
	return whole(g, int((_r("goal", {}) as Dictionary).get("max_chars", 96)))


## As many whole sentences of `g` as `cap` letters hold, and never less than the first one: a goal is not cut in the middle of a
## sentence (QA audit 9); the plate grows with it.
static func whole(g: String, cap: int) -> String:
	var zzt := Time.get_ticks_usec()
	if g.length() <= cap:
		return g
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd whole:602")
	var out := ""
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd whole:603")
	for i in g.length():
		if i == g.length() - 1 or (g[i + 1] == " " and (g[i] in ".!?" or (g[i] in "\"”" and i > 0 and g[i - 1] in ".!?"))):
			if out != "" and i + 1 > cap:
				break
			out = g.left(i + 1)
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd whole:608")
	return out


## "A Land at War" (experiences.json `begins`: at_war): until he has put his hand to a roll the goal is the man who calls for hands
## (QA V10: the board and the Flagon it named know of no war). "" in every other journey, and where no banner is at war.
static func war_goal(p_host: Node, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var s: Variant = p_host.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd war_goal:615")
	var j: Variant = (s as Object).get(&"journey") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd war_goal:616")
	var ex: Variant = (j as Dictionary).get("experience", {}) if j is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd war_goal:617")
	if not (ex is Dictionary) or String(JourneyExperiences.find(String((ex as Dictionary).get("id", ""))).get("begins", "")) != "at_war":
		return ""
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd war_goal:619")
	var sv := ValleyService.of(p_host)
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd war_goal:620")
	var calling := sv.banners().filter(func(b: Dictionary) -> bool: return ValleyService.calls_to(b) != "")
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd war_goal:621")
	if String(sv.state(slot).get("status", "")) != "" or calling.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd war_goal:623")
	var b0: Dictionary = calling[0]         # which war: named (QA AUDIT_6 no. 5), in the short names people use, to stay on one line
	zzt = LoadTrace.zz(zzt, "valley_first_hour.gd war_goal:624")
	return UiPanelModel.shared_strings().tr_key("hud.goal.war", {"who": sv.serjeant_name(), "realm": short_realm(String(b0.get("name", ""))), "foe": short_realm(String(b0.get("enemy_name", "")))})


## "the Holy See of Torimund" -> "Torimund"; a name without "of" stays whole.
static func short_realm(full: String) -> String:
	var zzt := Time.get_ticks_usec()
	return full.get_slice(" of ", 1) if full.contains(" of ") else full
