class_name PlotLife
extends RefCounted
## Cloud U: the realm's own plot as people in the walked town (spec G080; docs/cloud/u/PLOT.md). A ValleyLife provider ("plots") over
## PlotThread (who has spoken to the slot and what comes next) and PlotDesk (what the Chronicle lets the slot do, at the Chronicle's odds):
##   OFFER   one of the plot walks up and is heard with the interact key: a card says against whom, why (what its leader holds against the
##           ruler, from the Chronicle's own memory), what is asked, gained and risked; join, take time, say nothing, or call the watch
##   TASK    somebody the plot needs stands by the notice board: go to him and talk, with or without a gift
##   MEET    after dark the plotters wait by the wayfarers' stone: give the word, win one more first, or walk away
##   BLOW    two hours after midnight; in the morning somebody brings the end of it. A player in a plot that comes out is sentenced as the
##           Chronicle says: a year in prison, banishment and a price; one it hangs lives on without a name (FATE)
##   WARN    a player who rules is warned by a loyal head or a repentant plotter, and decides what becomes of the leader
## A FITTING MOMENT (quiet): no card, no fight, no siege, no host or herald on the road, not below ground, for QUIET_S seconds.
## SAVE    PlotThread keeps the thread; no body is saved: after a load whoever still has an errand sets out again.
## MULTIPLAYER_READY: the bodies and cards are the local slot's; every rule is per slot. No draws here.

const NAME := "plots"
const SPAWN_MPS := 1.7
const WALK_MPS := 1.4
const STOP_M := 1.9
const REACH_M := 3.0
const LATE_MIN := 180
const QUIET_S := 5.0
const REPATH_S := 1.5
const LOOK_S := 0.5
const GIFT_LEAST := 50
const OUT_M := 90.0
const BOARD_OFF := Vector3(5.5, 0.0, 4.0)
const STONE_OFF := Vector3(3.0, 0.0, 3.0)

var bodies: Array[WarMessenger.Person] = []      # kind: offer | warn | news | task | meet
var said: Array = []                             # tests: {tick, kind, text} everything told here, newest last
var _st: Dictionary = {}                         # PlotDesk.state at the last look
var _people: Array = []                          # Chronicle.plot_people then
var _rows: Dictionary = {}                       # person id -> Chronicle.get_notables' row, kept for the hour
var _tick := -1
var _sat := false                                # in the lock-up at the last frame
var _town := 0
var _loads := -1
var _look_t := 0.0
var _quiet := 0.0
var _born := 0                                   # the tick the one on his way set out
var _walk_t := 0.0
var _ids := 0
var _view: RoadLifeView = null
var _card: InteractionCardPresenter = null
var _kind := ""
var _slot := 0


static func of(lv: Node) -> PlotLife:
	var _qt := ValleyLife.QB()
	var _qr: PlotLife = of_q116(lv)
	ValleyLife.QE("plot_life.of", _qt)
	return _qr


static func of_q116(lv: Node) -> PlotLife:
	var vl := ValleyLife.of(lv)
	return vl.provider(NAME) as PlotLife if vl != null else null


## Somebody of the plot is on his way to the player, or speaks with him: no other messenger sets out (WarMessenger.afoot, _next).
static func afoot(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = afoot_q116(lv)
	ValleyLife.QE("plot_life.afoot", _qt)
	return _qr


static func afoot_q116(lv: Node) -> bool:
	if lv == null or not lv.has_meta(ValleyLife.META):
		return false
	var L := of(lv)
	return L != null and (L.card_kind() != "" or L.bodies.any(func(p: WarMessenger.Person) -> bool: return p.state in ["coming", "here"]))


static func thread(lv: Node) -> PlotThread:
	var _qt := ValleyLife.QB()
	var _qr: PlotThread = thread_q116(lv)
	ValleyLife.QE("plot_life.thread", _qt)
	return _qr


static func thread_q116(lv: Node) -> PlotThread:
	return PlotThread.of(lv.get(&"session"))


static func _desk(lv: Node) -> PlotDesk:
	var _qt := ValleyLife.QB()
	var _qr: PlotDesk = _desk_q116(lv)
	ValleyLife.QE("plot_life._desk", _qt)
	return _qr


static func _desk_q116(lv: Node) -> PlotDesk:
	var s: Object = lv.get(&"session")
	return s.call(&"plot_desk") as PlotDesk if s != null and s.get(&"chronicle") != null else null


static func _ch(lv: Node) -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _ch_q116(lv)
	ValleyLife.QE("plot_life._ch", _qt)
	return _qr


static func _ch_q116(lv: Node) -> Object:
	return (lv.get(&"session") as Object).get(&"chronicle") as Object


static func _now(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _now_q116(lv)
	ValleyLife.QE("plot_life._now", _qt)
	return _qr


static func _now_q116(lv: Node) -> int:
	return int(_ch(lv).call(&"get_tick"))


static func W(key: String, v: Dictionary = {}) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = W_q116(key, v)
	ValleyLife.QE("plot_life.W", _qt)
	return _qr


static func W_q116(key: String, v: Dictionary = {}) -> String:
	var d: Dictionary = ThemeData.cached_json("realm/plot_words.json")
	return VoiceWords.fill(String((d.get("words", {}) as Dictionary).get(key, key)), v)


## A chance as people say it: "35 of a hundred", "none of a hundred".
static func pct(x: float) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = pct_q116(x)
	ValleyLife.QE("plot_life.pct", _qt)
	return _qr


static func pct_q116(x: float) -> String:
	var n := int(round(clampf(x, 0.0, 1.0) * 100.0))
	return str(n) if n > 0 else "none"


static func role_words(role: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = role_words_q116(role)
	ValleyLife.QE("plot_life.role_words", _qt)
	return _qr


static func role_words_q116(role: String) -> String:
	var k := "role." + role
	var t := W(k)
	return t if t != k else W("role.none")


# ------------------------------------------------------------------ the frame

func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q116(lv, dt)
	ValleyLife.QE("plot_life.on_valley_tick", _qt)


func on_valley_tick_q116(lv: Node, dt: float) -> void:
	var desk := _desk(lv)
	if desk == null or not _ch(lv).has_method(&"plot_people"):
		return
	var th := thread(lv)
	if th.loads != _loads:
		_after_load(lv, th)
	var lw := ValleyLaw.of(lv.get(&"session"))
	var sits := lw != null and lw.serving(_local(lv))
	if _sat and not sits:                         # the guard has let him out: the Chronicle hears of it now, not in an hour
		_tick = -1
	_sat = sits
	_quiet = _quiet + dt if quiet(lv) else 0.0
	_look_t -= dt
	var now := _now(lv)
	if now != _tick or _look_t <= 0.0:
		_look_t = LOOK_S
		if now != _tick:
			_tick = now
			look(lv)
		_sync_bodies(lv)
		_watch_border(lv)
	for p: WarMessenger.Person in bodies.duplicate():
		_walk(lv, p, dt)
	_draw(lv, dt)
	if th.slot(_local(lv)).stage == "news" and String((th.slot(_local(lv)).news as Dictionary).get("fate", "")) != "" and _quiet >= QUIET_S:
		open(lv, "fate")                          # the watch does not wait to be spoken to


static func _local(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _local_q116(lv)
	ValleyLife.QE("plot_life._local", _qt)
	return _qr


static func _local_q116(lv: Node) -> int:
	return int(lv.get(&"local_slot"))


func _after_load(lv: Node, th: PlotThread) -> void:
	var _qt := ValleyLife.QB()
	_after_load_q116(lv, th)
	ValleyLife.QE("plot_life._after_load", _qt)


func _after_load_q116(lv: Node, th: PlotThread) -> void:
	_loads = th.loads
	bodies.clear()
	_tick = -1
	if card_kind() != "":
		_close(lv)
	if _view != null and is_instance_valid(_view):
		_view.queue_free()
	_view = null


## Whether somebody may walk up and speak now.
func quiet(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = quiet_q116(lv)
	ValleyLife.QE("plot_life.quiet", _qt)
	return _qr


func quiet_q116(lv: Node) -> bool:
	if card_kind() != "" or bool(lv.get(&"_in_dungeon")) or (lv.has_method(&"_is_any_modal_open") and bool(lv.call(&"_is_any_modal_open"))):
		return false
	var a := lv.get(&"player_actor") as RigActor
	if a == null or not a.is_inside_tree() or a.is_down():
		return false
	var s := _local(lv)
	var ce: Variant = lv.get(&"combat_encounters")
	if ce is Object and is_instance_valid(ce) and (ce as Object).has_method(&"is_player_in_combat") and bool((ce as Object).call(&"is_player_in_combat", s)):
		return false
	var lw := ValleyLaw.of(lv.get(&"session"))
	if (lw != null and lw.serving(s)) or ValleyBattle.of(lv).is_active():
		return false
	if ValleyMatters.runner_out(lv) or (not afoot(lv) and WarMessenger.afoot(lv, s)):      # one messenger at a time
		return false
	var c := ValleyWarCampaign.of(lv)
	if not (c.slot_state(s)["march"] as Dictionary).is_empty() or not (ServiceLog.of(lv.get(&"session")).slot(s).call as Dictionary).is_empty():
		return false
	return c.messenger != null and c.messenger.ring() == 0 and c.messenger.walker() == null and c.pending().is_empty()


## Once a Chronicle step: what has become of the plot, and what comes next.
func look(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	look_q116(lv)
	ValleyLife.QE("plot_life.look", _qt)


func look_q116(lv: Node) -> void:
	var s := _local(lv)
	var th := thread(lv)
	var t := th.slot(s)
	_tick = _now(lv)
	_rows = {}
	var now := _tick
	th.began(s, now)
	if String(t.stage) == "strike" and now >= int(t.due):
		_blow(lv, s, t, now)
	var before := _st
	_st = _desk(lv).state(s)
	_people = _ch(lv).call(&"plot_people", _desk(lv).person_of(s)) if int(_st.get("plot", 0)) != 0 else []
	if int(t.plot) != 0 and int(_st.get("plot", 0)) != int(t.plot) and String(t.stage) != "news":
		_plot_over(lv, s, t, before, now)
	elif bool(_st.get("in_plot", false)) and not bool(t.member) and String(t.stage) != "news":      # by the table's page: his fate is his all the same
		t["plot"] = int(_st.plot)
		t["member"] = true
		t["stage"] = "idle"
	elif bool(t.member) and int(t.plot) != 0 and not bool(_st.get("in_plot", false)):
		th.over(s, now)
	_doom(lv, s, t, before)
	if int(_st.get("plot", 0)) != 0 and int(_st.plot) == int(t.plot):
		t["ev"] = int(_ch(lv).call(&"event_count"))
		t["realm"] = int(_st.get("realm", 0))
	if PlotThread.comes(t, _st, now, int((lv.get(&"session") as Object).get(&"world_seed")), s):
		_someone(lv, s, th, now)
	match String(t.stage):
		"task":
			if now >= int(t.until):
				_say(lv, W("task.late", {"name": _name(lv, int(t.target))}))
				th.approached(s, false)
				_next(lv, s, now)
		"meet":
			if now > int(t.due) + 6 * 60 and not PlotThread.in_hours(now, PlotThread.DARK_FROM_H, PlotThread.DARK_TO_H):
				t["misses"] = int(t.misses) + 1
				if int(t.misses) >= PlotThread.MISSES:
					t["stage"] = "idle"
				else:
					th.meet_again(s, now)
					_say(lv, W("meet.missed"))
	_journal(lv, s, t)


## Who comes: the plot's own man to a subject, a warning to a ruler (nobody, when nobody would warn him).
func _someone(lv: Node, s: int, th: PlotThread, now: int) -> void:
	var _qt := ValleyLife.QB()
	_someone_q116(lv, s, th, now)
	ValleyLife.QE("plot_life._someone", _qt)


func _someone_q116(lv: Node, s: int, th: PlotThread, now: int) -> void:
	var plot := int(_st.plot)
	var who := {}
	var there := LostPeople.without(_ch(lv), _people, "person")
	if bool(_st.get("is_ruler", false)):
		who = PlotThread.warner(there, LostPeople.without(_ch(lv), _ch(lv).call(&"plot_targets", _desk(lv).person_of(s), 4, 0), "person"))
	else:
		who = PlotThread.speaker(there, int((lv.get(&"session") as Object).get(&"active_settlement_id")))
	if not who.is_empty():
		th.send(s, "warn" if bool(_st.is_ruler) else "offer", plot, int(who.person), now)
		var t := th.slot(s)
		t["ev"] = int(_ch(lv).call(&"event_count"))
		t["realm"] = int(_st.get("realm", 0))


## A sentence that runs: out of the cell the Chronicle lets him go too; hanged there, he is told; banished no longer, the price is lifted.
func _doom(lv: Node, s: int, t: Dictionary, before: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_doom_q116(lv, s, t, before)
	ValleyLife.QE("plot_life._doom", _qt)


func _doom_q116(lv: Node, s: int, t: Dictionary, before: Dictionary) -> void:
	if String(t.stage) == "news":
		return
	var lw := ValleyLaw.of(lv.get(&"session"))
	if not bool(_st.get("alive", true)):
		if lw.serving(s):
			lw.release(s, true)
			_sat = false
		thread(lv).ended(s, _tick, {"outcome": "gone", "fate": "rope", "member": true, "vars": {}})
		return
	var kind := String(_st.get("sentence", ""))
	if kind == "prison" and not _sat and _desk(lv).served(s):
		_say(lv, W("fate.prison.done"))
		_st = _desk(lv).state(s)
	elif kind in ["prison", "gallows"] and not _sat:  # judged, and never led away
		_serve(lv, s, kind, {"ruler": String(_st.get("sentence_ruler_name", ""))})
	elif kind == "" and String(before.get("sentence", "")) == "exile":
		_lift(lv, s)
		_say(lv, W("border.over"))
	elif kind == "" and _sat and String(before.get("sentence", "")) != "":      # a new ruler has opened the prisons
		ValleyLawLife.of(lv)._check_release(lv, true)


func _blow(lv: Node, s: int, t: Dictionary, now: int) -> void:
	var _qt := ValleyLife.QB()
	_blow_q116(lv, s, t, now)
	ValleyLife.QE("plot_life._blow", _qt)


func _blow_q116(lv: Node, s: int, t: Dictionary, now: int) -> void:
	var r := _desk(lv).issue(s, "strike", {"quiet": true})
	_tick = _now(lv)
	if not bool(r.get("ok", false)):                 # its leader thinks better of it
		thread(lv).meet_again(s, now)
		_say(lv, W("meet.missed"))
		t["misses"] = 0


## The plot is over: how, and what of the slot. Read from the Chronicle's events since it was last seen open.
func _plot_over(lv: Node, s: int, t: Dictionary, before: Dictionary, now: int) -> void:
	var _qt := ValleyLife.QB()
	_plot_over_q116(lv, s, t, before, now)
	ValleyLife.QE("plot_life._plot_over", _qt)


func _plot_over_q116(lv: Node, s: int, t: Dictionary, before: Dictionary, now: int) -> void:
	var me := _desk(lv).person_of(s)
	var realm := int(t.realm)
	var leader := int(before.get("leader", 0))
	var member := bool(t.member)
	var v := {"leader": String(before.get("leader_name", "")), "ruler": String(before.get("ruler_name", "")), "realm": String(before.get("realm_name", "")),
		"old": String(before.get("ruler_name", "")), "seat": "", "how": ""}
	var out := {"outcome": "gone", "fate": "", "judged": "none", "price": 0, "plot": int(t.plot)}
	var seen := {}
	for e: Dictionary in _ch(lv).call(&"events_since", int(t.ev), 0.0, false):
		seen[int(e.get("id", 0))] = true
		var kind := String(DirectiveDesk._event_kind_name(int(e.get("kind", 0))))
		var who: Array = Array(e.get("actors", [])).map(func(a: Variant) -> int: return ValleyWarCampaign._actor_id(a))
		var first: int = who[0] if not who.is_empty() else 0
		var line := ValleyWarCampaign._sentence(DirectiveDesk._body(String(e.get("text", "")), int(e.get("tick", 0))))
		match kind:
			"PlotRevealed":
				if first == realm:
					out["outcome"] = {1: "exposed", 3: "crushed", 4: "taken"}.get(int(e.get("subkind", 0)), "out")
					v["how"] = line
			"Succession":
				if who.has(realm) and int(e.get("subkind", 0)) == 1:
					out["outcome"] = "coup"
					v["how"] = line
			"Revolt":
				if who.has(realm) or who.has(leader):
					out["outcome"] = "revolt"
			"Execution":
				if first == me and me != 0:
					out["fate"] = "rope"
				elif first == leader:
					out["judged"] = "executed"
			"Exile":
				if first == me and me != 0:
					out["fate"] = "exile"
				elif first == leader:
					out["judged"] = "exile"
			"Verdict":
				if first == me and me != 0:
					out["fate"] = "gallows" if int(e.get("subkind", 0)) == 2 else "prison"
			"BountyPosted":
				if first == me and me != 0:
					out["price"] = int(e.get("payload0", 0))
	if String(out.outcome) == "coup":
		v["seat"] = String(_desk(lv).state(s).get("ruler_name", ""))
		if member and String(out.fate) == "":
			out["paid"] = PlotDesk.reward_cp(before)
	elif String(out.outcome) == "exposed":
		out["paid"] = PlotDesk.reward_cp(before)
	if String(out.fate) != "" and String(out.fate) != "rope":
		out["took"] = _half(lv, s)
		if int(out.price) > 0:
			_desk(lv).post_price(s, int(out.price), now)
	var o := String(out.outcome)
	out["vars"] = v
	out["place"] = _desk(lv)._place_name(realm)
	out["member"] = member
	out["by"] = _name(lv, int(t.by)) if int(t.by) != 0 else String(v.leader)
	out["role"] = _role(lv, int(t.by))
	var last := _desk(lv).last_result(s)              # his own act at the map table has told him already
	var by_page := not bool(last.get("quiet", true)) and int(last.get("event_id", 0)) != 0 and seen.has(int(last.event_id))
	if o == "coup":
		_town_talk(lv, s, W("board.coup", v), now)
	elif o in ["crushed", "exposed", "out"]:
		_town_talk(lv, s, W("board.out", v), now)
	_journal_over(lv, s, int(t.plot), now)
	var tells := String(out.fate) != "" or o == "exposed" or (o in ["coup", "crushed", "out", "revolt", "gone"] and (member or o == "coup") and not by_page)
	thread(lv).ended(s, now, out if tells and o != "taken" and not bool(before.get("is_ruler", false)) else {})
	if o == "exposed":                                # the ruler's thanks come the next day
		t["due"] = PlotThread.tomorrow(now)


## Half of what he carries goes to the realm with the rest (sentence_plotter): copper pennies.
func _half(lv: Node, s: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _half_q116(lv, s)
	ValleyLife.QE("plot_life._half", _qt)
	return _qr


func _half_q116(lv: Node, s: int) -> int:
	var mn := ValleyManor.of(lv.get(&"session"))
	var cp := mn.purse_of(s) / 2 if mn != null else 0
	return cp if cp > 0 and mn.purse_move(s, -cp) else 0


## What the town says afterwards: the notice board, and the talk the journal keeps.
func _town_talk(lv: Node, s: int, text: String, now: int) -> void:
	var _qt := ValleyLife.QB()
	_town_talk_q116(lv, s, text, now)
	ValleyLife.QE("plot_life._town_talk", _qt)


func _town_talk_q116(lv: Node, s: int, text: String, now: int) -> void:
	var rw := (lv.get(&"session") as Object).get(&"realm_watch") as RealmWatch
	if rw == null:
		return
	rw._post_board("plot|%d" % now, "realm", W("journal.over"), text, now)
	rw._rumour(s, "plot_end_%d" % now, text, int((lv.get(&"session") as Object).get(&"active_settlement_id")), now)
	said.append({"tick": now, "kind": "town", "text": text})


## What the plot asks next of the slot.
func _next(lv: Node, s: int, now: int, first := false) -> void:
	var _qt := ValleyLife.QB()
	_next_q116(lv, s, now, first)
	ValleyLife.QE("plot_life._next", _qt)


func _next_q116(lv: Node, s: int, now: int, first := false) -> void:
	var th := thread(lv)
	var t := th.slot(s)
	_st = _desk(lv).state(s)
	if not bool(_st.get("in_plot", false)):
		return
	var asked: Array = t.get("asked_of", [])
	var rows: Array = _ch(lv).call(&"plot_targets", _desk(lv).person_of(s), 4, 0)
	th.next_step(s, now, bool(_st.get("dares", false)), PlotThread.pick_target(rows, asked), first)
	match String(t.stage):
		"task":
			t["asked_of"] = asked + [int(t.target)]
			_say(lv, W("task.told" if int(t.due) <= now else "task.told_later", {"name": _name(lv, int(t.target))}))
		"meet":
			_say(lv, W("meet.told"))
		"idle":
			_say(lv, W("idle.told", _vars()))
	_journal(lv, s, t)


# ------------------------------------------------------------------ names and words

func _name(lv: Node, pid: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _name_q116(lv, pid)
	ValleyLife.QE("plot_life._name", _qt)
	return _qr


func _name_q116(lv: Node, pid: int) -> String:
	return String(_row(lv, pid).get("name", W("role.none")))


func _role(lv: Node, pid: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _role_q116(lv, pid)
	ValleyLife.QE("plot_life._role", _qt)
	return _qr


func _role_q116(lv: Node, pid: int) -> String:
	return String(_row(lv, pid).get("role", "none"))


func _row(lv: Node, pid: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _row_q116(lv, pid)
	ValleyLife.QE("plot_life._row", _qt)
	return _qr


func _row_q116(lv: Node, pid: int) -> Dictionary:
	for p: Dictionary in _people:
		if int(p.person) == pid:
			return p
	if pid != 0 and not _rows.has(pid):
		for n: Dictionary in _ch(lv).call(&"get_notables", 0):
			if int(n.get("id", 0)) == pid:
				_rows[pid] = n
	return _rows.get(pid, {})


func _vars(extra: Dictionary = {}) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _vars_q116(extra)
	ValleyLife.QE("plot_life._vars", _qt)
	return _qr


func _vars_q116(extra: Dictionary = {}) -> Dictionary:
	var v := {"leader": String(_st.get("leader_name", "")), "ruler": String(_st.get("ruler_name", "")), "realm": String(_st.get("realm_name", "")),
		"count": str(int(_st.get("members", 0))), "odds": pct(float(_st.get("strike", 0.0))), "leak": pct(float(_st.get("leak", 0.0))),
		"sum": VoiceWords.money(int(_st.get("reward", 0)) * int(_st.get("cp_per_unit", 10)))}
	v.merge(extra, true)
	return v


## Why its leader wants the ruler gone: the two heaviest things the Chronicle has them hold against the ruler, what kind of person they are,
## and what is rotten in the realm. Never a guess.
static func reasons(leader: Dictionary, st: Dictionary) -> Array[String]:
	var _qt := ValleyLife.QB()
	var _qr: Array[String] = reasons_q116(leader, st)
	ValleyLife.QE("plot_life.reasons", _qt)
	return _qr


static func reasons_q116(leader: Dictionary, st: Dictionary) -> Array[String]:
	var v := {"leader": String(st.get("leader_name", "")), "ruler": String(st.get("ruler_name", "")), "realm": String(st.get("realm_name", ""))}
	var out: Array[String] = []
	for e: Dictionary in leader.get("why", []) as Array:
		var k := "why.kind." + String(DirectiveDesk._event_kind_name(int(e.kind)))
		v["place"] = String(e.get("place_name", ""))
		v["what"] = ValleyWarCampaign._sentence(DirectiveDesk._body(String(e.text), int(e.tick)))
		var line := W(k, v)
		if line == k:
			line = W("why.event", v)
		if not out.has(line) and out.size() < 2:
			out.append(line)
			v["leader"] = String(v.leader).get_slice(" ", 0)      # named in full once
	var names: Array[String] = ["bold", "kind", "honest", "greedy", "pious", "ambitious", "", "hot"]      # core_tokens.h Trait
	var tr: Array = Array(leader.get("traits", []))
	var best := -1
	for i in mini(tr.size(), names.size()):
		if names[i] != "" and int(tr[i]) >= 25 and (best < 0 or int(tr[i]) > int(tr[best])):
			best = i
	if best >= 0 or out.is_empty():
		out.append(W("why.temper." + (names[best] if best >= 0 else "plain"), v))
	if float(st.get("legitimacy", 1.0)) < 0.5:
		out.append(W("why.claim", v))
	if float(st.get("cohesion", 1.0)) < 0.5:
		out.append(W("why.split", v))
	return out


func _leader_row() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _leader_row_q116()
	ValleyLife.QE("plot_life._leader_row", _qt)
	return _qr


func _leader_row_q116() -> Dictionary:
	return _people[0] if not _people.is_empty() else {}


static func _fact(k: String, text: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _fact_q116(k, text)
	ValleyLife.QE("plot_life._fact", _qt)
	return _qr


static func _fact_q116(k: String, text: String) -> Dictionary:
	return {"k": W("fact." + k), "v": text}


static func _choice(id: String, text: String, hint: String, on := true) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _choice_q116(id, text, hint, on)
	ValleyLife.QE("plot_life._choice", _qt)
	return _qr


static func _choice_q116(id: String, text: String, hint: String, on := true) -> Dictionary:
	return {"id": id, "text": text, "hint": hint, "enabled": on}


# ------------------------------------------------------------------ the cards

## The card of `kind` as it would be shown now, {} when there is nothing to say.
func spec(lv: Node, kind: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = spec_q116(lv, kind)
	ValleyLife.QE("plot_life.spec", _qt)
	return _qr


func spec_q116(lv: Node, kind: String) -> Dictionary:
	var s := _local(lv)
	var t := thread(lv).slot(s)
	if kind == "border":
		_st = _desk(lv).state(s)
	var by := {"name": _name(lv, int(t.by)), "role": role_words(_role(lv, int(t.by)))}
	var v := _vars(by)
	var alone := int(_st.get("members", 0)) < 2
	var again := int(t.asked) > 0
	var out := {"title": W(kind + ".title", v), "subtitle": W(kind + ".sub", v), "body": "", "facts": [], "choices": [], "show_hints": true, "realm_material": W("card_material")}
	match kind:
		"offer":
			out["body"] = W("offer.body_again" if again else ("offer.body_alone" if alone else "offer.body"), v)
			out["facts"] = [_fact("whom", W("fact.whom_v", v)), _fact("why", " ".join(PackedStringArray(reasons(_leader_row(), _st)))), _fact("ask", W("fact.ask_v", v)),
				_fact("gain", W("fact.gain_v", v)), _fact("risk", W("fact.risk." + String(_st.get("fate", "gallows")), v)), _fact("odds", W("fact.odds_v", v))]
			out["choices"] = [_choice("join", W("join"), W("join.hint"))]
			if not again:
				out.choices.append(_choice("time", W("time"), W("time.hint", v)))
			out.choices.append(_choice("silent", W("silent"), W("silent.hint")))
			out.choices.append(_choice("expose", W("expose"), W("expose.hint", v)))
		"warn":
			var w := "again" if again else ("loyal" if not _people.any(func(p: Dictionary) -> bool: return int(p.person) == int(t.by)) else "repents")
			out["body"] = W("warn.body_" + w + ("_alone" if alone and w != "repents" else ""), v)
			out["facts"] = [_fact("why", " ".join(PackedStringArray(reasons(_leader_row(), _st)))), _fact("odds", W("warn.odds_v", v)), _fact("ask", W("warn.ask_v", v))]
			out["choices"] = [_choice("hang", W("warn.hang", v), W("warn.hang.hint")), _choice("exile", W("warn.exile", v), W("warn.exile.hint", v)), _choice("watch", W("warn.watch"), W("warn.watch.hint"))]
		"task":
			_task_card(lv, s, t, out)
		"meet":
			var dares := bool(_st.get("dares", false))
			var more := int(t.tries) < PlotThread.TASKS
			out["subtitle"] = W("meet.sub", v)
			out["body"] = W("meet.body" if dares else "meet.body_not_yet", v)
			out["choices"] = [_choice("tonight", W("meet.tonight"), W("meet.tonight.hint" if dares else "meet.tonight.not_yet", v), dares),
				_choice("more", W("meet.more"), W("meet.more.hint" if more else "meet.more.none"), more), _choice("leave", W("meet.leave"), W("meet.leave.hint")),
				_choice("expose", W("expose"), W("expose.hint", v))]
		"news", "fate":
			_news_card(t.news, kind, out)
		"border":
			_border_card(lv, s, out)
	return out


func _task_card(lv: Node, s: int, t: Dictionary, out: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_task_card_q116(lv, s, t, out)
	ValleyLife.QE("plot_life._task_card", _qt)


func _task_card_q116(lv: Node, s: int, t: Dictionary, out: Dictionary) -> void:
	var pid := int(t.target)
	var gift := gift_of(lv, s)
	var plain := _odds_of(lv, s, pid, 4, 0)
	var paid := _odds_of(lv, s, pid, 5, maxi(gift, GIFT_LEAST))
	var row := _row(lv, pid)
	var v := _vars({"name": String(row.get("name", "")), "role": role_words(String(row.get("role", ""))), "accept": pct(float(plain.get("accept", 0.0))), "tell": pct(float(plain.get("tell", 0.0))),
		"sum": VoiceWords.money(maxi(gift, GIFT_LEAST))})
	var a := float(plain.get("accept", 0.0))
	out["title"] = W("task.title", v)
	out["subtitle"] = W("task.sub", v)
	out["body"] = W("task.warm" if a >= 0.5 else ("task.plain" if a >= 0.2 else "task.cold"), v) + " " + W("task.ruler_well" if float(plain.get("tell", 0.0)) >= 0.3 else "task.ruler_ill", v)
	out["facts"] = [{"k": W("task.odds"), "v": W("task.odds_v", v)}]
	out["choices"] = [_choice("persuade", W("task.persuade"), W("task.persuade.hint", v), bool(plain.get("ok", false))),
		_choice("gift", W("task.gift", v), W("task.gift.hint", {"accept": pct(float(paid.get("accept", 0.0)))}) if gift > 0 else W("task.gift.poor"), gift > 0 and bool(paid.get("ok", false))),
		_choice("not_now", W("task.not_now"), W("task.not_now.hint"))]


## What he can put in a hand: half his purse in tens, PlotDesk.GIFT_CP at most, nothing under GIFT_LEAST.
static func gift_of(lv: Node, s: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = gift_of_q116(lv, s)
	ValleyLife.QE("plot_life.gift_of", _qt)
	return _qr


static func gift_of_q116(lv: Node, s: int) -> int:
	var mn := ValleyManor.of(lv.get(&"session"))
	var half := (mn.purse_of(s) / 20) * 10 if mn != null else 0
	return mini(half, PlotDesk.GIFT_CP) if half >= GIFT_LEAST else 0


func _odds_of(lv: Node, s: int, pid: int, action: int, amount: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _odds_of_q116(lv, s, pid, action, amount)
	ValleyLife.QE("plot_life._odds_of", _qt)
	return _qr


func _odds_of_q116(lv: Node, s: int, pid: int, action: int, amount: int) -> Dictionary:
	for r: Dictionary in _ch(lv).call(&"plot_targets", _desk(lv).person_of(s), action, amount):
		if int(r.person) == pid:
			return r
	return {}


func _news_card(n: Dictionary, kind: String, out: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_news_card_q116(n, kind, out)
	ValleyLife.QE("plot_life._news_card", _qt)


func _news_card_q116(n: Dictionary, kind: String, out: Dictionary) -> void:
	var o := String(n.get("outcome", ""))
	var v: Dictionary = (n.get("vars", {}) as Dictionary).duplicate()
	v.merge({"sum": VoiceWords.money(int(n.get("paid", 0))), "price": VoiceWords.money(int(n.get("price", 0)) * 10), "place": String(n.get("place", "")), "name": String(n.get("by", "")),
		"role": role_words(String(n.get("role", ""))), "judged": W("judged." + String(n.get("judged", "none")), v)}, true)
	if kind == "fate":
		var f := String(n.get("fate", ""))
		out["title"] = W("fate.title" if f != "rope" else "fate.rope.title")
		out["subtitle"] = ""
		out["body"] = (W("fate.body", v) + " " if String((n.get("vars", {}) as Dictionary).get("how", "")) != "" else "") + W("fate." + f, v)
		out["choices"] = [_choice("go", W("fate.%s.go" % f), "")]
		return
	out["subtitle"] = W("news.sub", v)
	if o == "exposed":
		out["title"] = W("news.title.thanks")
		out["subtitle"] = ""
		out["body"] = W("news.thanks", v)
	elif o == "coup":
		out["title"] = W("news.title.coup")
		out["body"] = W("news.coup" if bool(n.get("member", false)) else "news.coup_heard", v)
	else:
		out["title"] = W("news.title." + ("out" if o == "crushed" else o))
		out["body"] = W("news.gone" if o == "gone" else ("news.revolt" if o == "revolt" else "news.out"), v)
	out["choices"] = [_choice("close", W("news.close"), "")]


func open(lv: Node, kind: String) -> void:
	var _qt := ValleyLife.QB()
	open_q116(lv, kind)
	ValleyLife.QE("plot_life.open", _qt)


func open_q116(lv: Node, kind: String) -> void:
	_st = _desk(lv).state(_local(lv))
	var sp := spec(lv, kind)
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "PlotCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice.bind(weakref(lv)))
		_card.dismissed.connect(_on_dismissed.bind(weakref(lv)))
	_kind = kind
	_slot = _local(lv)
	if kind == "offer":
		_desk(lv).hear(_slot)                    # heard is heard: from here he may join it or give it up
	var orch: Variant = lv.get(&"hud_orchestrator")
	_card.bind(orch if orch != null and is_instance_valid(orch) else null, _slot)
	_card.present(sp)
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func card_kind() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = card_kind_q116()
	ValleyLife.QE("plot_life.card_kind", _qt)
	return _qr


func card_kind_q116() -> String:
	return _kind if _card != null and is_instance_valid(_card) and _card.is_open() else ""


func _close(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_close_q116(lv)
	ValleyLife.QE("plot_life._close", _qt)


func _close_q116(lv: Node) -> void:
	_kind = ""
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func _on_choice(id: String, ref: WeakRef) -> void:
	var _qt := ValleyLife.QB()
	_on_choice_q116(id, ref)
	ValleyLife.QE("plot_life._on_choice", _qt)


func _on_choice_q116(id: String, ref: WeakRef) -> void:
	var lv: Node = ref.get_ref() as Node
	var kind := _kind
	if lv == null or kind == "":
		return
	_close(lv)
	answer(lv, _slot, kind, id)


## A card closed without a word: to an offer that is "give me time", then "no"; to a warning, "not yet"; news is news either way.
func _on_dismissed(ref: WeakRef) -> void:
	var _qt := ValleyLife.QB()
	_on_dismissed_q116(ref)
	ValleyLife.QE("plot_life._on_dismissed", _qt)


func _on_dismissed_q116(ref: WeakRef) -> void:
	var lv: Node = ref.get_ref() as Node
	var kind := _kind
	_kind = ""
	if lv == null or kind == "":
		return
	if kind == "offer":
		answer(lv, _slot, kind, "time" if int(thread(lv).slot(_slot).asked) == 0 else "silent")
	elif kind == "warn":
		answer(lv, _slot, kind, "watch")
	elif kind in ["news", "fate", "border"]:
		answer(lv, _slot, kind, "go")
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


## The player's answer. Every act on the plot is PlotDesk's command to the Chronicle.
func answer(lv: Node, s: int, kind: String, id: String) -> void:
	var _qt := ValleyLife.QB()
	answer_q116(lv, s, kind, id)
	ValleyLife.QE("plot_life.answer", _qt)


func answer_q116(lv: Node, s: int, kind: String, id: String) -> void:
	var th := thread(lv)
	var t := th.slot(s)
	var desk := _desk(lv)
	var now := _now(lv)
	var v := _vars({"name": _name(lv, int(t.by if kind != "task" else t.target))})
	match "%s:%s" % [kind, id]:
		"offer:join":
			var r := desk.issue(s, "join", {"quiet": true})
			if not bool(r.get("ok", false)):
				_say(lv, String(r.get("reason_text", "")))
				return
			_done_speaking("offer")
			th.joined(s, now)
			_say(lv, W("said.join"))
			_next(lv, s, _now(lv), true)
		"offer:time":
			th.wait(s, now)
			_done_speaking("offer")
			_say(lv, W("said.time"))
		"offer:silent":
			th.over(s, now)
			_done_speaking("offer")
			_say(lv, W("said.silent"))
		"offer:expose", "meet:expose":
			var r2 := desk.issue(s, "expose", {"quiet": true})
			_say(lv, String(r2.get("text", r2.get("reason_text", ""))))
			_done_speaking("")
			look(lv)
		"warn:hang", "warn:exile":
			var r3 := desk.issue(s, "expose", {"quiet": true, "hang": id == "hang"})
			_done_speaking("warn")
			_say(lv, W("warn.done." + ("executed" if id == "hang" else "exile"), v) if bool(r3.get("ok", false)) else String(r3.get("reason_text", "")))
			_town_talk(lv, s, W("warn.done." + ("executed" if id == "hang" else "exile"), v), now)
			th.over(s, now)
			t["plot"] = 0
		"warn:watch":
			t["asked"] = int(t.asked) + 1
			t["misses"] = 0
			t["due"] = PlotThread.tomorrow(now) + PlotThread.WATCH_DAYS * PlotThread.DAY
			_done_speaking("warn")
			_say(lv, W("warn.said.watch"))
		"task:persuade", "task:gift":
			var gift := gift_of(lv, s)
			var r4 := desk.issue(s, ("win_pay:%d" if id == "gift" else "win_persuade:%d") % int(t.target), {"quiet": true, "amount_cp": gift})
			var o := String(r4.get("outcome", ""))
			if not bool(r4.get("ok", false)):
				_say(lv, String(r4.get("reason_text", "")))
				return
			_done_speaking("task")
			th.approached(s, o == "won")
			_say(lv, W("task.won" if o == "won" else "task.refused", v))
			if o != "betrayed":
				_next(lv, s, _now(lv))
			look(lv)
		"task:not_now":
			_say(lv, W("task.no_word", v))
		"border:go":
			desk.pay(s, -(_purse_of(lv, s) / 10))
			_put_out(lv)
			_say(lv, W("fate.exile.done"))
		"border:pardon":
			var bv := _border_vars(_st, now)
			if bool(desk.way_out(s, "pardon", 0, int(_st.get("pardon_cp", 0))).ok):
				_lift(lv, s)
				_st = desk.state(s)
				_say(lv, W("border.said.pardon", bv))
		"meet:tonight":
			th.word_given(s, now)
			_done_speaking("meet")
			_say(lv, W("meet.said"))
			_journal(lv, s, t)
		"meet:more":
			_done_speaking("meet")
			t["won"] = 0
			_next_target(lv, s, now)
		"meet:leave":
			desk.issue(s, "leave", {"quiet": true})
			th.over(s, now)
			_done_speaking("meet")
			_say(lv, W("meet.left"))
			_journal_over(lv, s, int(t.plot), now)
		_:
			if kind in ["news", "fate"]:
				var f := String((t.news as Dictionary).get("fate", ""))
				var told: Dictionary = (t.news as Dictionary).get("vars", {})
				desk.pay(s, int((t.news as Dictionary).get("paid", 0)))
				th.over(s, now)
				_done_speaking("news")
				_serve(lv, s, f, told)


## "Let me win one more": whoever is left, whether the leader would dare tonight or not.
func _next_target(lv: Node, s: int, now: int) -> void:
	var _qt := ValleyLife.QB()
	_next_target_q116(lv, s, now)
	ValleyLife.QE("plot_life._next_target", _qt)


func _next_target_q116(lv: Node, s: int, now: int) -> void:
	var t := thread(lv).slot(s)
	var rows: Array = _ch(lv).call(&"plot_targets", _desk(lv).person_of(s), 4, 0)
	var who := PlotThread.pick_target(rows, t.get("asked_of", []))
	thread(lv).next_step(s, now, false, who)
	if String(t.stage) == "task":
		t["asked_of"] = (t.get("asked_of", []) as Array) + [int(t.target)]
		_say(lv, W("task.told_later", {"name": _name(lv, int(t.target))}))
	else:
		_say(lv, W("idle.told", _vars()))
	_journal(lv, s, t)


# ------------------------------------------------------------------ the sentence in the walked world

const CELL_H := 48                               # ValleyLaw.SENTENCE_MAX_H: what the coin taken leaves of the year
const OUT_OF_TOWN_M := 45.0

## What the Chronicle has already done to the slot's person, done to the one who walks: two days in the watch's lock-up, with its own
## guard, card and release (ValleyLawLife), and the Chronicle frees him when the guard does (look); the banished is walked out onto the
## road, with the price on the one wanted record; the hanged lives on as nobody.
func _serve(lv: Node, s: int, fate: String, v: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_serve_q116(lv, s, fate, v)
	ValleyLife.QE("plot_life._serve", _qt)


func _serve_q116(lv: Node, s: int, fate: String, v: Dictionary) -> void:
	match fate:
		"prison", "gallows":
			var life := ValleyLawLife.of(lv)
			ValleyLaw.of(lv.get(&"session")).start_sentence(s, CELL_H, W("fate.%s.reason" % fate, v))
			_sat = true
			life._place_in_cell(lv)
			life.open_cell(lv)
		"exile":
			_put_out(lv)
			_say(lv, W("fate.exile.done"))
		"rope":
			nameless(lv, s)


const CELL_PREFIX := "plot_"
const TAKES_MIN := {"plead": 120, "friend": 360, "escape": 60}

## The guard's card of the lock-up (ValleyLawLife.open_cell) for one who sits there as a plotter: the sentence, and its ways out with the
## Chronicle's odds and prices.
static func on_cell_card(lv: Node, s: int, spec: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	on_cell_card_q116(lv, s, spec)
	ValleyLife.QE("plot_life.on_cell_card", _qt)


static func on_cell_card_q116(lv: Node, s: int, spec: Dictionary) -> void:
	var desk := _desk(lv)
	if desk == null or not _ch(lv).has_method(&"plot_friends"):
		return
	var st := desk.state(s)
	var kind := String(st.get("sentence", ""))
	if kind != "prison" and kind != "gallows":
		return
	var left := maxi(0, int(st.sentence_due) - _now(lv))
	var v := {"ruler": String(st.sentence_ruler_name), "hours": VoiceWords.count(ceili(float(left + PlotThread.DAY - posmod(int(st.sentence_due), PlotThread.DAY)) / 60.0), "hour"),
		"sum": VoiceWords.money(int(st.ransom_cp))}
	(spec.facts as Array).push_front({"k": W("cell.sentence"), "v": W("cell." + kind, v)})
	var rows: Array = spec.choices
	if kind == "prison":
		var rich := _purse_of(lv, s) >= int(st.ransom_cp)
		rows.append(_choice(CELL_PREFIX + "ransom", W("cell.ransom", v), W("cell.ransom.hint") if rich else W("cell.poor"), rich))
	else:
		rows.pop_back()                               # "sit out the rest": there is no rest to sit out
		v["odds"] = pct(float(st.plea))
		rows.append(_choice(CELL_PREFIX + "plead", W("cell.plead"), W("cell.plead.done" if bool(st.tried_plea) else "cell.plead.hint", v), not bool(st.tried_plea)))
	var fr: Array = _ch(lv).call(&"plot_friends", desk.person_of(s))
	if int(st.friends_asked) >= 3 or fr.is_empty():
		rows.append(_choice(CELL_PREFIX + "friend", W("cell.friend.none"), W("cell.friend.done" if int(st.friends_asked) >= 3 else "cell.friend.none.hint"), false))
	else:
		v["name"] = String(fr[0].name)
		v["odds"] = pct(float(fr[0].heard))
		rows.append(_choice("%sfriend:%d" % [CELL_PREFIX, int(fr[0].person)], W("cell.friend", v), W("cell.friend.hint", v)))
	v["odds"] = pct(float(st.escape))
	v["cost"] = W("cell.escape.cost." + kind)
	rows.append(_choice(CELL_PREFIX + "escape", W("cell.escape"), W("cell.escape.done" if bool(st.tried_escape) else "cell.escape.hint", v), not bool(st.tried_escape)))
	if kind == "gallows":
		rows.append(_choice(CELL_PREFIX + "rope", W("cell.rope"), W("cell.rope.hint")))


static func _purse_of(lv: Node, s: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _purse_of_q116(lv, s)
	ValleyLife.QE("plot_life._purse_of", _qt)
	return _qr


static func _purse_of_q116(lv: Node, s: int) -> int:
	var mn := ValleyManor.of(lv.get(&"session"))
	return mn.purse_of(s) if mn != null else 0


## A way out taken from the guard's card.
func cell_answer(lv: Node, s: int, id: String) -> void:
	var _qt := ValleyLife.QB()
	cell_answer_q116(lv, s, id)
	ValleyLife.QE("plot_life.cell_answer", _qt)


func cell_answer_q116(lv: Node, s: int, id: String) -> void:
	var desk := _desk(lv)
	var life := ValleyLawLife.of(lv)
	var lw := ValleyLaw.of(lv.get(&"session"))
	var act := id.trim_prefix(CELL_PREFIX).get_slice(":", 0)
	var who := id.get_slice(":", 1).to_int() if id.contains(":") else 0
	var st := desk.state(s)
	var v := {"ruler": String(st.get("sentence_ruler_name", "")), "name": _name(lv, who)}
	if act == "rope":
		for _i in 49:
			if not bool(desk.state(s).get("alive", false)) or String(desk.state(s).get("sentence", "")) != "gallows":
				break
			ValleyLawLife.pass_minutes(lv, 60)
		_tick = -1
		return
	if TAKES_MIN.has(act):
		ValleyLawLife.pass_minutes(lv, int(TAKES_MIN[act]))
	var r := desk.way_out(s, act, who, int(st.ransom_cp) if act == "ransom" else 0)
	var now: Dictionary = r.after
	var kind := String(now.get("sentence", ""))
	_st = now
	if not bool(r.ok):
		life.open_cell(lv)
		return
	match act:
		"ransom", "friend":
			if kind == "":
				_sat = false
				life._check_release(lv, true)
				_say(lv, W("cell.said." + act, v))
				return
			_say(lv, W("cell.said.friend_no", v))
		"plead":
			desk.pay(s, -_purse_of(lv, s))
			_say(lv, W("cell.said.plead" if kind == "prison" else "cell.said.plead_no", v))
			if kind == "prison":
				lw.release(s, true)
				_serve(lv, s, "prison", v)
				return
		"escape":
			if kind == "exile":
				lw.break_out(s, (life.places(lv).cell as Vector3))
				_sat = false
				desk.post_price(s, 150 * roundi(float(now.get("standing", 1.0))), _now(lv))      # kBountyPerStanding
				_put_out(lv)
				_say(lv, W("cell.said.escape"))
				return
			_half(lv, s)
			lw.caught_at_bars(s, 12 if kind == "prison" else 0, 6)
			_say(lv, W("cell.said.escape_no"))
	life.open_cell(lv)


# ------------------------------------------------------------------ the border: banished, and seen in the town

const TOWN_M := 75.0
var _border_told := false
var _guard := ""

func _watch_border(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_watch_border_q116(lv)
	ValleyLife.QE("plot_life._watch_border", _qt)


func _watch_border_q116(lv: Node) -> void:
	if String(_st.get("sentence", "")) != "exile" or bool(lv.get(&"_in_dungeon")):
		_border_told = false
		return
	var a := lv.get(&"player_actor") as Node3D
	if a == null or Vector2(a.global_position.x, a.global_position.z).length() > TOWN_M:
		_border_told = false
		return
	if not _border_told:
		_border_told = true
		_say(lv, W("border.near"))
	var law := RealmLawLife.of(lv)
	if card_kind() != "" or law == null or law._busy_but_for_warrant(lv, _local(lv)) or ValleyLaw.of(lv.get(&"session")).disguised(_local(lv)):
		return
	var g := law._guard_near(lv)
	if not g.is_empty():
		_guard = String(g.name)
		open(lv, "border")


## A guard has a banished man by the collar: the border's card, not the arrest's. False when he is not banished.
static func stopped(lv: Node, guard: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = stopped_q116(lv, guard)
	ValleyLife.QE("plot_life.stopped", _qt)
	return _qr


static func stopped_q116(lv: Node, guard: String) -> bool:
	var me := of(lv)
	if me == null or String(me._st.get("sentence", "")) != "exile":
		return false
	if me.card_kind() == "":
		me._guard = guard
		me.open(lv, "border")
	return true


func _border_vars(st: Dictionary, now: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _border_vars_q116(st, now)
	ValleyLife.QE("plot_life._border_vars", _qt)
	return _qr


func _border_vars_q116(st: Dictionary, now: int) -> Dictionary:
	return {"guard": _guard, "ruler": String(st.get("sentence_ruler_name", "")), "realm": String(st.get("sentence_realm_name", "")), "sum": VoiceWords.money(int(st.get("pardon_cp", 0))),
		"days": VoiceWords.count(maxi(1, ceili(float(int(st.get("sentence_due", 0)) - now) / float(PlotThread.DAY))), "day")}


## The price is off his head: every charge is answered; what he broke out of is forgiven, and the watch gives back what it kept.
static func _lift(lv: Node, s: int) -> void:
	var _qt := ValleyLife.QB()
	_lift_q116(lv, s)
	ValleyLife.QE("plot_life._lift", _qt)


static func _lift_q116(lv: Node, s: int) -> void:
	var lw := ValleyLaw.of(lv.get(&"session"))
	lw.answer_all(s)
	if lw.owed_hours(s) > 0:
		lw.start_sentence(s, 0, "")
		lw.release(s, true)


func _border_card(lv: Node, s: int, out: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_border_card_q116(lv, s, out)
	ValleyLife.QE("plot_life._border_card", _qt)


func _border_card_q116(lv: Node, s: int, out: Dictionary) -> void:
	var v := _border_vars(_st, _now(lv))
	var rich := _purse_of(lv, s) >= int(_st.get("pardon_cp", 0))
	out["title"] = W("border.title")
	out["subtitle"] = W("border.sub", v)
	out["body"] = W("border.body", v)
	out["facts"] = [{"k": W("border.ends"), "v": W("border.ends_v", v)}]
	out["choices"] = [_choice("go", W("border.go"), W("border.go.hint")), _choice("pardon", W("border.pardon", v), W("border.pardon.hint", v) if rich else W("cell.poor"), rich)]


func _put_out(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_put_out_q116(lv)
	ValleyLife.QE("plot_life._put_out", _qt)


func _put_out_q116(lv: Node) -> void:
	var a := lv.get(&"player_actor") as Node3D
	var m := ValleyWarCampaign.of(lv).messenger
	if a == null or m == null:
		return
	var road := m._road_in()
	var off := Vector3(road.x, 0.0, road.z).normalized() * OUT_OF_TOWN_M
	var at := road + off
	while off.length() > 5.0 and not m._stands(at):       # a river or a slope there: less far
		off *= 0.8
		at = road + off
	(lv.get(&"world") as Object).call(&"teleport_player", a, m._on_ground(WalkRound.outside3(at)) + Vector3(0.0, 0.1, 0.0))


## Hanged in the Chronicle, alive in the ditch: the slot takes up a new life there with no name, no friends and no office. (Defeat is never
## death here: ValleyDefeat; with an heir, "Ironman saves" hands the road on instead, as any death does.)
func nameless(lv: Node, s: int) -> void:
	var _qt := ValleyLife.QB()
	nameless_q116(lv, s)
	ValleyLife.QE("plot_life.nameless", _qt)


func nameless_q116(lv: Node, s: int) -> void:
	var fam := ValleyFamily.of(lv)
	var gs: Object = (lv.get(&"session") as Object).get(&"game_session")
	if bool(gs.get(&"ironman")) and not fam.heir_of(s).is_empty():
		fam.hand_on(s, "death")
	var ch := _ch(lv)
	var qd: Object = (lv.get(&"session") as Object).get(&"quest_director")
	var home := int((lv.get(&"session") as Object).get(&"active_settlement_id"))
	ch.call(&"player_leave", s, _desk(lv)._chronicle_seq(s))
	ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 60)              # a command arrives at the next step, an hour at most
	var row: Dictionary = qd.call(&"ensure_player_joined", ch, s, home, 0)
	ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 60)
	row = qd.call(&"ensure_player_joined", ch, s, home, 0)
	var seat: Dictionary = (gs.get(&"slots") as PlayerSlots).row(s)
	if int(row.get("person", 0)) != 0 and not seat.is_empty():
		seat["person"] = int(row.person)             # the commands he gives are the new life's
	var a := lv.get(&"player_actor") as Node3D
	var m := ValleyWarCampaign.of(lv).messenger
	if a != null and m != null:
		(lv.get(&"world") as Object).call(&"teleport_player", a, m._on_ground(WalkRound.outside3(m._road_in() + STONE_OFF)) + Vector3(0.0, 0.1, 0.0))


# ------------------------------------------------------------------ the journal

func _journal(lv: Node, s: int, t: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_journal_q116(lv, s, t)
	ValleyLife.QE("plot_life._journal", _qt)


func _journal_q116(lv: Node, s: int, t: Dictionary) -> void:
	var ql: Object = (lv.get(&"session") as Object).get(&"quest_log")
	if ql == null or int(t.plot) == 0:
		return
	var line := ""
	match String(t.stage):
		"offer":
			line = W("journal.time", {"name": _name(lv, int(t.by))}) if int(t.asked) > 0 else ""
		"task", "meet", "strike":
			line = W("journal." + String(t.stage), {"name": _name(lv, int(t.target))})
		"idle":
			line = W("journal.idle", _vars()) if int(t.by) != 0 else ""
	if line == "":
		return
	var qid := "plot:%d" % (int(t.plot) & 0xFFFFFF)
	var acc: Dictionary = (ql.call(&"ensure_slot", s) as Dictionary).get("accepted", {})
	if not acc.has(qid):
		ql.call(&"accept_quest", s, {"quest_id": qid, "state": "active", "state_token": "open", "quest_kind": "story", "settlement_id": int((lv.get(&"session") as Object).get(&"active_settlement_id")),
			"giver_name": _name(lv, int(t.by)), "player_linked": true, "surfaces": {"title": W("journal.title", _vars()), "objective": line, "journal_full": line}, "clock": {}}, _tick)
		ql.call(&"pin_quest", s, qid)
	elif String((acc[qid] as Dictionary).get("status", "")) == "active":
		(acc[qid] as Dictionary)["objective"] = line


func _journal_over(lv: Node, s: int, plot: int, now: int) -> void:
	var _qt := ValleyLife.QB()
	_journal_over_q116(lv, s, plot, now)
	ValleyLife.QE("plot_life._journal_over", _qt)


func _journal_over_q116(lv: Node, s: int, plot: int, now: int) -> void:
	var ql: Object = (lv.get(&"session") as Object).get(&"quest_log")
	var qid := "plot:%d" % (plot & 0xFFFFFF)
	if ql != null and ((ql.call(&"ensure_slot", s) as Dictionary).get("accepted", {}) as Dictionary).has(qid):
		ql.call(&"complete_quest", s, qid, now, W("journal.over"))


func _say(lv: Node, text: String) -> void:
	var _qt := ValleyLife.QB()
	_say_q116(lv, text)
	ValleyLife.QE("plot_life._say", _qt)


func _say_q116(lv: Node, text: String) -> void:
	if text == "":
		return
	said.append({"tick": _now(lv), "kind": "line", "text": text})
	if said.size() > 60:
		said.pop_front()
	var h: Variant = lv.get(&"hud")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", text)


# ------------------------------------------------------------------ the bodies

func _body(kind: String) -> WarMessenger.Person:
	var _qt := ValleyLife.QB()
	var _qr: WarMessenger.Person = _body_q116(kind)
	ValleyLife.QE("plot_life._body", _qt)
	return _qr


func _body_q116(kind: String) -> WarMessenger.Person:
	for p: WarMessenger.Person in bodies:
		if p.kind == kind and p.state != "leaving":
			return p
	return null


## Whoever of `kind` ("" for all) spoke goes home.
func _done_speaking(kind: String) -> void:
	var _qt := ValleyLife.QB()
	_done_speaking_q116(kind)
	ValleyLife.QE("plot_life._done_speaking", _qt)


func _done_speaking_q116(kind: String) -> void:
	for p: WarMessenger.Person in bodies:
		if kind == "" or p.kind == kind:
			p.turn_to("leaving")


func _new_body(kind: String, pid: int, at: Vector3, state: String) -> WarMessenger.Person:
	var _qt := ValleyLife.QB()
	var _qr: WarMessenger.Person = _new_body_q116(kind, pid, at, state)
	ValleyLife.QE("plot_life._new_body", _qt)
	return _qr


func _new_body_q116(kind: String, pid: int, at: Vector3, state: String) -> WarMessenger.Person:
	var p := WarMessenger.Person.new()
	_ids += 1
	p.id = _ids
	p.kind = kind
	p.key = str(pid)
	p.pos = at
	p.state = state
	bodies.append(p)
	return p


## Who should be in the town now, twice a second.
func _sync_bodies(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_sync_bodies_q116(lv)
	ValleyLife.QE("plot_life._sync_bodies", _qt)


func _sync_bodies_q116(lv: Node) -> void:
	var s := _local(lv)
	var th := thread(lv)
	var t := th.slot(s)
	var m := ValleyWarCampaign.of(lv).messenger
	var town := int((lv.get(&"session") as Object).get(&"active_settlement_id"))
	if m == null or town != _town:
		_town = town
		bodies.clear()
		return
	var stage := String(t.stage)
	if stage in ["offer", "warn"] and LostPeople.is_lost(_ch(lv), int(t.by)):        # missing himself: another day
		stage = ""
	var walks := stage in ["offer", "warn"] or (stage == "news" and String((t.news as Dictionary).get("fate", "")) == "")
	for p: WarMessenger.Person in bodies:
		if p.state != "leaving" and p.kind != stage:
			p.turn_to("leaving")
	if walks:
		var w := _body(stage)
		if w == null:
			if _tick >= int(t.due) and PlotThread.in_hours(_tick, PlotThread.FROM_H, PlotThread.TO_H) and _quiet >= QUIET_S:
				var at := m._way_in()
				if at != Vector3.INF:
					_new_body(stage, int(t.by), at, "coming")
					_born = _tick
					ValleyWarCampaign.of(lv)._caption(W("near." + stage))
		elif ValleyBattle.of(lv).is_active() or m.ring() != 0:
			w.turn_to("leaving")                  # another day
			t["due"] = PlotThread.tomorrow(_tick)
		elif _tick - _born >= LATE_MIN and card_kind() == "":
			w.turn_to("leaving")
			_say(lv, W("said.gone", {"name": _name(lv, int(t.by))}) if stage != "news" else "")
			var was: Dictionary = t.news
			th.missed(s, _tick)
			if stage == "news" and String(t.stage) == "":        # nobody could tell him: the board does
				var out := {}
				_desk(lv).pay(s, int(was.get("paid", 0)))
				_news_card(was, "news", out)
				_town_talk(lv, s, String(out.body), _tick)
	elif stage == "task" and _body("task") == null and not LostPeople.is_lost(_ch(lv), int(t.target)) and _tick >= int(t.due) and _tick < int(t.until) and PlotThread.in_hours(_tick, PlotThread.FROM_H, PlotThread.TO_H):
		_stand(lv, "task", int(t.target), ValleyDeeds.NOTICE_BOARD_POS + BOARD_OFF, ValleyDeeds.NOTICE_BOARD_POS)
	elif stage == "meet" and _body("meet") == null and _tick >= int(t.due) and PlotThread.in_hours(_tick, PlotThread.DARK_FROM_H, PlotThread.DARK_TO_H):
		var road := m._road_in()
		var i := 0
		for p2: Dictionary in LostPeople.without(_ch(lv), _people, "person"):
			if i < 3 and not bool(p2.player):
				_stand(lv, "meet", int(p2.person), road + STONE_OFF + Vector3(1.4, 0.0, 0.0).rotated(Vector3.UP, TAU * i / 3.0), road + STONE_OFF)
				i += 1
	var still := _body(stage)
	if still != null and still.state == "waiting" and not PlotThread.in_hours(_tick, PlotThread.DARK_FROM_H if stage == "meet" else PlotThread.FROM_H, PlotThread.DARK_TO_H if stage == "meet" else PlotThread.TO_H):
		_done_speaking(stage)


func _stand(lv: Node, kind: String, pid: int, at: Vector3, face: Vector3) -> void:
	var _qt := ValleyLife.QB()
	_stand_q116(lv, kind, pid, at, face)
	ValleyLife.QE("plot_life._stand", _qt)


func _stand_q116(lv: Node, kind: String, pid: int, at: Vector3, face: Vector3) -> void:
	var m := ValleyWarCampaign.of(lv).messenger
	var taken: Array[Vector2] = []
	for p: WarMessenger.Person in bodies:
		taken.append(Vector2(p.pos.x, p.pos.z))
	var free := WalkRound.room(Vector2(at.x, at.z), taken, 1.0)
	var b := _new_body(kind, pid, m._on_ground(Vector3(free.x, at.y, free.y)), "waiting")
	b.yaw = atan2(face.x - b.pos.x, face.z - b.pos.z)


func _walk(lv: Node, p: WarMessenger.Person, dt: float) -> void:
	var _qt := ValleyLife.QB()
	_walk_q116(lv, p, dt)
	ValleyLife.QE("plot_life._walk", _qt)


func _walk_q116(lv: Node, p: WarMessenger.Person, dt: float) -> void:
	var a := lv.get(&"player_actor") as Node3D
	var m := ValleyWarCampaign.of(lv).messenger
	if a == null or m == null or p.state == "waiting" or card_kind() != "":
		return
	p.t += dt
	p.path_t -= dt
	var goal := a.global_position if p.state != "leaving" else m._road_in()
	var here := Vector2(p.pos.x, p.pos.z)
	var d := here.distance_to(Vector2(goal.x, goal.z))
	if p.state == "leaving":
		if d < 2.0 or p.pos.distance_to(a.global_position) > OUT_M or p.t > WarMessenger.STUCK_S or m._may_vanish(p):
			bodies.erase(p)
			return
	elif d <= STOP_M:
		if p.state != "here":
			p.turn_to("here")
			ValleyWarCampaign.of(lv)._caption(W("here." + p.kind))
		p.yaw = lerp_angle(p.yaw, atan2(goal.x - p.pos.x, goal.z - p.pos.z), minf(1.0, dt * 8.0))
		return
	elif p.state == "here":
		if d <= REACH_M:
			return
		p.turn_to("coming")
	if p.path_t <= 0.0 or p.path.is_empty():
		p.path = WalkRound.nav().find_path(here, Vector2(goal.x, goal.z))
		p.path_t = REPATH_S
	while p.path.size() > 1 and here.distance_to(p.path[0]) < 0.6:
		p.path.remove_at(0)
	if p.path.is_empty():
		return
	var to := p.path[0] - here
	var step := to.limit_length((SPAWN_MPS if p.state == "coming" and d >= 5.0 else WALK_MPS) * dt)
	p.yaw = lerp_angle(p.yaw, atan2(to.x, to.y), minf(1.0, dt * 8.0))
	p.pos = m._on_ground(Vector3(p.pos.x + step.x, p.pos.y, p.pos.z + step.y))


## Their bodies: parties of one, by the road's own view, as WarMessenger's are.
func _draw(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	_draw_q116(lv, dt)
	ValleyLife.QE("plot_life._draw", _qt)


func _draw_q116(lv: Node, dt: float) -> void:
	if not StandIns.shown():
		return
	var m := ValleyWarCampaign.of(lv).messenger
	if _view == null or not is_instance_valid(_view):
		var ad := lv.get(&"ai_director") as AiDirector
		if bodies.is_empty() or m == null or ad == null or ad.rigs == null:
			return
		var w: Variant = lv.get(&"world")
		_view = RoadLifeView.new()
		ad.add_child(_view)
		_view.setup(ad.rigs, {"world_seed": ad.world_seed, "culture": String(w.get(&"culture_id")) if w != null else "hearthfolk", "npc_mat": w.get(&"_npc_mat") if w != null else null,
			"npc_glow": w.get(&"_npc_glow") if w != null else null, "ground": func(x: float, z: float) -> float: return m._on_ground(Vector3(x, 0.0, z)).y})
	var rows: Array = []
	for p: WarMessenger.Person in bodies:
		var role := _role(lv, p.key.to_int())
		rows.append({"sid": "plotter%d" % p.id, "id": 95000 + (p.key.to_int() & 0xFFFF), "kind": "courier", "role": role if role not in ["none", "ruler"] else "merchant", "prop": "", "people": 1,
			"pos": p.pos, "yaw": p.yaw, "state": "halt" if p.state == "here" else ("shelter" if p.state == "waiting" else "moving"), "speed_mps": WALK_MPS, "night": false, "lantern": false})
	var a := lv.get(&"player_actor") as Node3D
	_view.update(dt, rows, a.global_position if a != null else Vector3.ZERO, m._facing())


# ------------------------------------------------------------------ the interact key

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q116(lv, pos, _fwd)
	ValleyLife.QE("plot_life.interact_candidates", _qt)
	return _qr


func interact_candidates_q116(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var out: Array = []
	if card_kind() != "":
		return out
	for p: WarMessenger.Person in bodies:
		if p.state in ["here", "coming", "waiting"] and p.pos.distance_to(pos) <= REACH_M + 1.0:
			out.append({"id": "plot%d" % p.id, "pos": Vector3(p.pos.x, pos.y, p.pos.z), "reach": REACH_M, "fixed": false, "bias_deg": 200.0, "plot_kind": p.kind, "person": p.key.to_int()})
	return out


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q116(lv, t)
	ValleyLife.QE("plot_life.interact_prompt", _qt)
	return _qr


func interact_prompt_q116(lv: Node, t: Dictionary) -> String:
	return "[@interact] " + W("prompt." + String(t.get("plot_kind", "")), {"name": _name(lv, int(t.get("person", 0)))})


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q116(lv, t)
	ValleyLife.QE("plot_life.use_interact_target", _qt)
	return _qr


func use_interact_target_q116(lv: Node, t: Dictionary) -> bool:
	var kind := String(t.get("plot_kind", ""))
	if kind == "" or _body(kind) == null:
		return false
	open(lv, kind)
	return true
