class_name SiegeCommand
extends RefCounted
## A siege somebody can stand in (cloud U; docs/cloud/u/SIEGE.md): what the ruler of either realm can do each day at the
## siege lines of the walked town, and the storm fought by the player with his men. ValleySiege owns one of these and
## keeps the camp, the shortage and the four answers a passer-by has; this script adds the two rulers' own answers:
##
##   HOST (the besieging realm's ruler, in his camp)
##     storm   the walls, by the ladders or, once the engines have made one, by the breach. Fought in two parts: the line
##             before the wall, then the climb: the player goes up himself (the interact key at the ladder's foot, within
##             climb_s) with the men who are left, against those who hold the top. Won: a third of the siege and a breach.
##     press   a day of engines and hunger. After breach_days of them a breach opens. The town may come out at the camp
##             (sally_chance, a counter draw), with a warning: stand and meet them that day, or they burn the engines.
##     parley  the gates are asked for: opened once half the siege is done, refused in plain words before.
##   TOWN (the besieged realm's ruler, in his town)
##     wall    the walls held against the day's assault: a won fight costs the besiegers an eighth of their work.
##     sally   out at their camp, against more men: won, it burns the engines and a third of their work, and with no more
##             than that done raises the siege.
##             than that done, and the host beaten back here once before, raises the siege.
##     terms   what they will take to go: the Chronicle's own terms of peace, on the same card.
##
## One of these a day (plus meeting a sally). `rest` passes the time to the next morning. Every result goes to the
## Chronicle's own siege (RealmBattle.siege_day -> OP_P_BATTLE, phase BP_SIEGE); the town falls, or the peace comes, by
## the Chronicle alone. Draws: RealmRng counter draws only. MULTIPLAYER_READY: the slot is named on every call.

const ACT_STORM := 0            # core_tokens.h SiegeAct
const ACT_SALLY := 1
const ACT_PRESS := 2
const ACT_MEND := 3
const ACT_YIELD := 4
const DAY := 1440

var vs: ValleySiege = null
var climb: Dictionary = {}      # {} or {slot, t, left, foes, n, lost, by}: the ladder is free, the player has not gone up yet
var _t := 0.0


func _init(p_vs: ValleySiege = null) -> void:
	var zzt := Time.get_ticks_usec()
	vs = p_vs


static func cfg(key: String, dflt: float) -> float:
	var zzt := Time.get_ticks_usec()
	return float((ValleySiege.doc().get("command", {}) as Dictionary).get(key, dflt))


static func words(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return ValleySiege.words(key)


# ------------------------------------------------------------------ which side

## "host" for the ruler of the besieging realm, "town" for the ruler of the town's, "" for anyone else.
func side(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var s := vs._session()
	zzt = LoadTrace.zz(zzt, "siege_command.gd side:54")
	var st := vs.state()
	zzt = LoadTrace.zz(zzt, "siege_command.gd side:55")
	if s == null or st == null or st.siege.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "siege_command.gd side:57")
	var me := ValleyBattle.of(vs.host).realm_battle().person_of(slot)
	zzt = LoadTrace.zz(zzt, "siege_command.gd side:58")
	if me == 0:
		return ""
	zzt = LoadTrace.zz(zzt, "siege_command.gd side:60")
	for r: Dictionary in s.chronicle.call(&"get_realms"):
		if int(r.get("leader", 0)) != me or not bool(r.get("alive", false)):
			continue
		if int(r.id) == int(st.siege.besieger_realm):
			return "host"
		if int(r.id) == int(st.siege.realm):
			return "town"
	zzt = LoadTrace.zz(zzt, "siege_command.gd side:67")
	return ""


func _row() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return vs.town_row(vs._session(), int(vs.state().siege.get("sid", 0)))


## How far the Chronicle's siege is, 0 to 1.
func progress() -> float:
	var zzt := Time.get_ticks_usec()
	return float(_row().get("siege_progress", 0.0))


## The hands that hold the walls: the garrison, and a townsman in twenty-five with a bill.
func defenders() -> int:
	var zzt := Time.get_ticks_usec()
	var r := _row()
	zzt = LoadTrace.zz(zzt, "siege_command.gd defenders:82")
	return int(r.get("garrison", 0)) + 20 + int(r.get("population", 0)) / 25


func _today() -> int:
	var zzt := Time.get_ticks_usec()
	return ValleySiege._tick_of(vs._session()) / DAY


func _acted() -> bool:
	var zzt := Time.get_ticks_usec()
	return int(vs.state().siege.get("assault_day", -1)) == _today()


func sally_due() -> bool:
	var zzt := Time.get_ticks_usec()
	return int(vs.state().siege.get("sally_day", -1)) == _today()


# ------------------------------------------------------------------ the card

func facts(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var ours := vs._troops(vs._session())
	zzt = LoadTrace.zz(zzt, "siege_command.gd facts:101")
	var mine := side(slot) == "host"
	zzt = LoadTrace.zz(zzt, "siege_command.gd facts:102")
	return [{"k": words("fact.host" if mine else "fact.their_host"), "v": words("men") % ours}, {"k": words("fact.town" if mine else "fact.our_town"), "v": words("men") % defenders()},
		{"k": words("fact.done"), "v": words("done") % roundi(progress() * 100.0)}, {"k": words("fact.breaches"), "v": str(int(vs.state().siege.get("breaches", 0)))}]


func body(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var st := vs.state()
	zzt = LoadTrace.zz(zzt, "siege_command.gd body:108")
	var key := "body.host" if side(slot) == "host" else "body.town"
	zzt = LoadTrace.zz(zzt, "siege_command.gd body:109")
	var out := words(key) % [ValleySiege.days(vs._session()) + int(st.siege.get("relief_days", 0)) + 1]
	zzt = LoadTrace.zz(zzt, "siege_command.gd body:110")
	if sally_due():
		out += " " + words("sally_due")
	zzt = LoadTrace.zz(zzt, "siege_command.gd body:112")
	return out


func choices(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "siege_command.gd choices:117")
	var st := vs.state()
	zzt = LoadTrace.zz(zzt, "siege_command.gd choices:118")
	var busy := ValleyBattle.of(vs.host).is_active() or not climb.is_empty()
	zzt = LoadTrace.zz(zzt, "siege_command.gd choices:119")
	var free := not _acted() and not busy
	zzt = LoadTrace.zz(zzt, "siege_command.gd choices:120")
	var spent := "" if free else words("once_a_day")
	zzt = LoadTrace.zz(zzt, "siege_command.gd choices:121")
	var breaches := int(st.siege.get("breaches", 0))
	zzt = LoadTrace.zz(zzt, "siege_command.gd choices:122")
	if side(slot) == "host":
		if sally_due():
			out.append({"id": "meet", "text": words("meet"), "hint": words("meet.hint"), "enabled": not busy})
		var n := storm_sizes(breaches > 0)
		out.append({"id": "storm", "text": words("storm.breach" if breaches > 0 else "storm.ladders"),
			"hint": words("storm.hint") % [int(n[0]), int(n[1])] if free else spent, "enabled": free})
		var left := maxi(1, int(cfg("breach_days", 2.0)) - int(st.siege.get("works", 0)))
		out.append({"id": "press", "text": words("press"), "hint": (words("press.hint") % left if breaches < int(ValleySiege.doc().get("max_breaches", 3)) else words("press.hint_open")) if free else spent, "enabled": free})
		var half := progress() >= 0.5
		out.append({"id": "parley", "text": words("parley"), "hint": words("parley.hint" if half else "parley.not_yet") % ([] if half else [roundi(progress() * 100.0)]), "enabled": half and not busy})
		out.append({"id": "rest", "text": words("rest.camp"), "hint": words("rest.hint"), "enabled": not busy})
		var home := _home_name(slot)
		if home != "":
			out.append({"id": "home", "text": words("home") % home, "hint": words("home.hint"), "enabled": not busy})
	else:
		var w := wall_sizes()
		out.append({"id": "wall", "text": words("wall"), "hint": words("wall.hint") % [int(w[0]), int(w[1])] if free else spent, "enabled": free})
		var y := sally_sizes()
		out.append({"id": "sally", "text": words("sally"), "hint": words("sally.hint") % [int(y[0]), int(y[1])] if free else spent, "enabled": free})
		var cost := int(cfg("mend_cp", 40.0))
		out.append({"id": "mend", "text": words("mend") % cost, "hint": words("mend.hint") if free else spent, "enabled": free and vs._coin(slot) >= cost})
		for o: Dictionary in _terms(slot):
			out.append({"id": String(o.id), "text": String(o.label), "hint": words("terms.hint"), "enabled": not busy})
		out.append({"id": "rest", "text": words("rest.town"), "hint": words("rest.hint"), "enabled": not busy})
	zzt = LoadTrace.zz(zzt, "siege_command.gd choices:146")
	out.append({"id": "leave", "text": words("leave"), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "siege_command.gd choices:147")
	return out


## The terms the enemy takes now (DirectiveDesk), only those that end this siege's war.
func _terms(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var s := vs._session()
	zzt = LoadTrace.zz(zzt, "siege_command.gd _terms:153")
	var desk := s.call(&"directive_desk") as DirectiveDesk if s.has_method(&"directive_desk") else null
	zzt = LoadTrace.zz(zzt, "siege_command.gd _terms:154")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "siege_command.gd _terms:155")
	if desk == null:
		return out
	zzt = LoadTrace.zz(zzt, "siege_command.gd _terms:157")
	var foe := vs._realm_name(s, int(vs.state().siege.besieger_realm))
	zzt = LoadTrace.zz(zzt, "siege_command.gd _terms:158")
	for o: Dictionary in desk.terms_options(slot):
		if bool(o.get("enabled", false)) and String(o.get("realm_name", "")) == foe:
			out.append(o)
	zzt = LoadTrace.zz(zzt, "siege_command.gd _terms:161")
	return out


func choose(slot: int, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var open := false
	zzt = LoadTrace.zz(zzt, "siege_command.gd choose:166")
	for c: Dictionary in choices(slot):
		open = open or (String(c.id) == id and bool(c.enabled))
	zzt = LoadTrace.zz(zzt, "siege_command.gd choose:168")
	if not open:
		return {"ok": false, "error": "not offered", "line": words("once_a_day")}
	zzt = LoadTrace.zz(zzt, "siege_command.gd choose:170")
	match id:
		"storm":
			return _storm(slot)
		"press":
			return _press(slot)
		"parley":
			return _parley(slot)
		"meet":
			return _fight(slot, ACT_SALLY, false)
		"wall":
			return _fight(slot, ACT_STORM, true)
		"sally":
			return _fight(slot, ACT_SALLY, true)
		"mend":
			return _mend(slot)
		"rest":
			return _rest(slot)
		"home":
			ValleyWarCampaign.of(vs.host).ride.call_deferred(slot, _home(slot))
			return {"ok": true, "gone": true}
	zzt = LoadTrace.zz(zzt, "siege_command.gd choose:190")
	if id.begins_with("terms_"):
		var r := (vs._session().call(&"directive_desk") as DirectiveDesk).issue(slot, id)
		r["line"] = String(r.get("text", "")) if bool(r.get("ok", false)) else String(r.get("reason_text", ""))
		return r
	zzt = LoadTrace.zz(zzt, "siege_command.gd choose:194")
	return {"ok": false}


# ------------------------------------------------------------------ how many stand in the line

## [the player's side, the other side]: a slice of the two forces by their numbers, the walls counted for the town, never
## more uneven than the bounds in the data, so that a fight at a wall can be won and lost.
func _sizes(host_men: float, town_men: float, host_first: bool) -> Array:
	var zzt := Time.get_ticks_usec()
	var n := clampi(roundi((host_men + town_men) / cfg("men_per_soldier", 12.0)), int(cfg("field_min", 10.0)), int(cfg("field_max", 18.0)))
	zzt = LoadTrace.zz(zzt, "siege_command.gd _sizes:203")
	var share := clampf(host_men / maxf(1.0, host_men + town_men), cfg("share_min", 0.4), cfg("share_max", 0.6))
	zzt = LoadTrace.zz(zzt, "siege_command.gd _sizes:204")
	var h := clampi(roundi(float(n) * share), 2, n - 2)
	zzt = LoadTrace.zz(zzt, "siege_command.gd _sizes:205")
	return [h, n - h] if host_first else [n - h, h]


func storm_sizes(breach: bool) -> Array:
	var zzt := Time.get_ticks_usec()
	return _sizes(float(vs._troops(vs._session())), float(defenders()) * cfg("breach_worth" if breach else "wall_worth", 1.2 if breach else 2.0), true)


func wall_sizes() -> Array:
	var zzt := Time.get_ticks_usec()
	return _sizes(float(vs._troops(vs._session())), float(defenders()) * cfg("breach_worth" if int(vs.state().siege.get("breaches", 0)) > 0 else "wall_worth", 2.0), false)


func sally_sizes() -> Array:
	var zzt := Time.get_ticks_usec()
	return _sizes(float(vs._troops(vs._session())), float(defenders()), false)


# ------------------------------------------------------------------ the fights

func _names(with_town: bool) -> Array:
	var zzt := Time.get_ticks_usec()
	var s := vs._session()
	zzt = LoadTrace.zz(zzt, "siege_command.gd _names:224")
	var town := words("militia") % String(s.call(&"settlement_name", int(vs.state().siege.sid)))
	zzt = LoadTrace.zz(zzt, "siege_command.gd _names:225")
	var foe := vs._realm_name(s, int(vs.state().siege.besieger_realm))
	zzt = LoadTrace.zz(zzt, "siege_command.gd _names:226")
	return [town, foe] if with_town else [foe, town]


func _open(slot: int, n: Array, with_town: bool, center: Vector3, dir: Vector3, on_battle_over: Callable, text: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sg: Dictionary = vs.state().siege
	zzt = LoadTrace.zz(zzt, "siege_command.gd _open:231")
	var realms := [int(sg.realm), int(sg.besieger_realm)] if with_town else [int(sg.besieger_realm), int(sg.realm)]
	zzt = LoadTrace.zz(zzt, "siege_command.gd _open:232")
	center.y = vs._ground(center.x, center.z)
	zzt = LoadTrace.zz(zzt, "siege_command.gd _open:233")
	var vb := ValleyBattle.of(vs.host)
	zzt = LoadTrace.zz(zzt, "siege_command.gd _open:234")
	if not vb.is_active():
		vb.clear_field()                      # the men of a fight just ended leave the ground
	zzt = LoadTrace.zz(zzt, "siege_command.gd _open:236")
	var r := vb.open_local(slot, {"why": "siege", "names": _names(with_town), "n": n, "realms": realms, "center": center, "dir": dir, "on_battle_over": on_battle_over, "open_text": text})
	zzt = LoadTrace.zz(zzt, "siege_command.gd _open:237")
	r["fight"] = bool(r.get("ok", false))
	zzt = LoadTrace.zz(zzt, "siege_command.gd _open:238")
	return r


func _mark_day() -> void:
	var zzt := Time.get_ticks_usec()
	vs.state().siege["assault_day"] = _today()


## The walls held, or a sally: one line against another. `with_town`: the player stands with the town.
func _fight(slot: int, act: int, with_town: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var meeting := act == ACT_SALLY and not with_town
	zzt = LoadTrace.zz(zzt, "siege_command.gd _fight:248")
	var n := wall_sizes() if act == ACT_STORM else sally_sizes()
	zzt = LoadTrace.zz(zzt, "siege_command.gd _fight:249")
	if meeting:
		n = [n[1], n[0]]
	else:
		_mark_day()
	zzt = LoadTrace.zz(zzt, "siege_command.gd _fight:253")
	var at := vs.wall_pos() + vs.dir() * 9.0 if act == ACT_STORM else vs.camp_pos() - vs.dir() * 16.0
	zzt = LoadTrace.zz(zzt, "siege_command.gd _fight:254")
	var r := _open(slot, n, with_town, at, vs.dir() if with_town else -vs.dir(), _on_fought.bind(slot, act, with_town),
		words("open.wall" if act == ACT_STORM else ("open.meet" if meeting else "open.sally")))
	zzt = LoadTrace.zz(zzt, "siege_command.gd _fight:256")
	return r


func _on_fought(outcome: int, lost: Array, b: Dictionary, slot: int, act: int, with_town: bool) -> String:
	var zzt := Time.get_ticks_usec()
	if vs.state().siege.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "siege_command.gd _on_fought:262")
	var won := outcome == RealmBattle.OUT_OURS
	zzt = LoadTrace.zz(zzt, "siege_command.gd _on_fought:263")
	if act == ACT_SALLY and not with_town:
		vs.state().siege["sally_day"] = -1
	zzt = LoadTrace.zz(zzt, "siege_command.gd _on_fought:265")
	return _settle(slot, act, outcome, with_town, b.n, lost, won)


## A fight's end: into the Chronicle, onto the camp and the walls, and into words.
func _settle(slot: int, act: int, outcome: int, with_town: bool, n: Array, lost: Array, won: bool) -> String:
	var zzt := Time.get_ticks_usec()
	var s := vs._session()
	zzt = LoadTrace.zz(zzt, "siege_command.gd _settle:271")
	var sg: Dictionary = vs.state().siege
	zzt = LoadTrace.zz(zzt, "siege_command.gd _settle:272")
	var before := progress()
	zzt = LoadTrace.zz(zzt, "siege_command.gd _settle:273")
	var sid := int(sg.sid)
	zzt = LoadTrace.zz(zzt, "siege_command.gd _settle:274")
	var r := ValleyBattle.of(vs.host).realm_battle().siege_day(slot, int(sg.besieger), sid, act, outcome, with_town, RealmBattle.pack_counts(int(n[0]), int(lost[0]), int(n[1]), int(lost[1])))
	zzt = LoadTrace.zz(zzt, "siege_command.gd _settle:275")
	var host_won := won != with_town
	zzt = LoadTrace.zz(zzt, "siege_command.gd _settle:276")
	var top := int(ValleySiege.doc().get("max_breaches", 3))
	zzt = LoadTrace.zz(zzt, "siege_command.gd _settle:277")
	if outcome != RealmBattle.OUT_UNDECIDED:
		if act == ACT_STORM and host_won:
			sg["breaches"] = mini(top, int(sg.get("breaches", 0)) + 1)
		elif act == ACT_STORM:
			sg["relief_days"] = int(sg.get("relief_days", 0)) + 1
		elif not host_won:
			sg["works"] = 0
			sg["engines_out_until"] = ValleySiege._tick_of(s) + 2 * DAY
	zzt = LoadTrace.zz(zzt, "siege_command.gd _settle:285")
	(s as Object).call(&"sync_all")
	zzt = LoadTrace.zz(zzt, "siege_command.gd _settle:286")
	vs._last_tick = -1                        # the Chronicle may have raised the siege: looked at on the next frame
	zzt = LoadTrace.zz(zzt, "siege_command.gd _settle:287")
	var now := float(vs.town_row(s, sid).get("siege_progress", 0.0))
	zzt = LoadTrace.zz(zzt, "siege_command.gd _settle:288")
	var raised := int(vs.town_row(s, sid).get("besieger", 0)) == 0
	zzt = LoadTrace.zz(zzt, "siege_command.gd _settle:289")
	var key := ("storm" if act == ACT_STORM else "sally") + (".undecided" if outcome == RealmBattle.OUT_UNDECIDED else (".town" if not host_won else ".host"))
	zzt = LoadTrace.zz(zzt, "siege_command.gd _settle:290")
	var line := words("end." + key)
	zzt = LoadTrace.zz(zzt, "siege_command.gd _settle:291")
	line += " " + (words("end.raised") if raised else words("end.done") % [roundi(before * 100.0), roundi(now * 100.0)])
	zzt = LoadTrace.zz(zzt, "siege_command.gd _settle:292")
	if outcome != RealmBattle.OUT_UNDECIDED and not host_won and not raised and now < 1.0 / 3.0 and bool(r.get("ok", false)):
		line += " " + words("end.shaken")
	zzt = LoadTrace.zz(zzt, "siege_command.gd _settle:294")
	if not bool(r.get("ok", false)):
		line = words("end.unsent") % String(r.get("reason", ""))
	zzt = LoadTrace.zz(zzt, "siege_command.gd _settle:296")
	vs._say(line, slot == vs.local_slot())
	zzt = LoadTrace.zz(zzt, "siege_command.gd _settle:297")
	return line


# ------------------------------------------------------------------ the storm: the line, then the climb

func _storm(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_mark_day()
	zzt = LoadTrace.zz(zzt, "siege_command.gd _storm:304")
	var breach := int(vs.state().siege.get("breaches", 0)) > 0
	zzt = LoadTrace.zz(zzt, "siege_command.gd _storm:305")
	var n := storm_sizes(breach)
	zzt = LoadTrace.zz(zzt, "siege_command.gd _storm:306")
	var top := clampi(roundi(float(n[1]) * cfg("top_share", 0.4)), 2, int(n[1]) - 1)
	zzt = LoadTrace.zz(zzt, "siege_command.gd _storm:307")
	vs.state().siege["ladders"] = 1
	zzt = LoadTrace.zz(zzt, "siege_command.gd _storm:308")
	return _open(slot, [int(n[0]), int(n[1]) - top], false, vs.wall_pos() + vs.dir() * 9.0, -vs.dir(), _on_line_broken.bind(slot, top, breach),
		words("open.storm_breach" if breach else "open.storm"))


func _on_line_broken(outcome: int, lost: Array, b: Dictionary, slot: int, top: int, breach: bool) -> String:
	var zzt := Time.get_ticks_usec()
	if vs.state().siege.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "siege_command.gd _on_line_broken:315")
	if outcome != RealmBattle.OUT_OURS:
		return _settle(slot, ACT_STORM, outcome, false, [int(b.n[0]), int(b.n[1]) + top], lost, false)
	zzt = LoadTrace.zz(zzt, "siege_command.gd _on_line_broken:317")
	climb = {"slot": slot, "t": _t, "left": maxi(1, int(b.n[0]) - int(lost[0])), "top": top, "n": [int(b.n[0]), int(b.n[1]) + top], "lost": lost.duplicate(), "breach": breach}
	zzt = LoadTrace.zz(zzt, "siege_command.gd _on_line_broken:318")
	var line := words("climb.free_breach" if breach else "climb.free")
	zzt = LoadTrace.zz(zzt, "siege_command.gd _on_line_broken:319")
	vs._say(line, slot == vs.local_slot())
	zzt = LoadTrace.zz(zzt, "siege_command.gd _on_line_broken:320")
	return line


func climb_pos() -> Vector3:
	var zzt := Time.get_ticks_usec()
	var p := vs.wall_pos() + vs.dir() * 2.0
	zzt = LoadTrace.zz(zzt, "siege_command.gd climb_pos:325")
	p.y = vs._ground(p.x, p.z)
	zzt = LoadTrace.zz(zzt, "siege_command.gd climb_pos:326")
	return p


func climb_prompt() -> String:
	var zzt := Time.get_ticks_usec()
	return words("climb.prompt_breach" if bool(climb.get("breach", false)) else "climb.prompt")


func near_climb() -> bool:
	var zzt := Time.get_ticks_usec()
	var a := vs._leader()
	zzt = LoadTrace.zz(zzt, "siege_command.gd near_climb:335")
	return not climb.is_empty() and a != null and Vector2(a.global_position.x - climb_pos().x, a.global_position.z - climb_pos().z).length() <= cfg("climb_reach_m", 3.0)


## The interact key at the ladder's foot, or before the breach: the player goes first, and the fight goes on inside.
func go_up() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := climb
	zzt = LoadTrace.zz(zzt, "siege_command.gd go_up:341")
	climb = {}
	zzt = LoadTrace.zz(zzt, "siege_command.gd go_up:342")
	var slot := int(c.slot)
	zzt = LoadTrace.zz(zzt, "siege_command.gd go_up:343")
	var inside := vs.wall_pos() - vs.dir() * 4.0
	zzt = LoadTrace.zz(zzt, "siege_command.gd go_up:344")
	inside.y = vs._ground(inside.x, inside.z) + 0.1
	zzt = LoadTrace.zz(zzt, "siege_command.gd go_up:345")
	var w: Variant = vs.host.get(&"world")
	zzt = LoadTrace.zz(zzt, "siege_command.gd go_up:346")
	var a := vs._leader()
	zzt = LoadTrace.zz(zzt, "siege_command.gd go_up:347")
	if w != null and a is RigActor:
		(w as Object).call(&"teleport_player", a as RigActor, inside)
	zzt = LoadTrace.zz(zzt, "siege_command.gd go_up:349")
	return _open(slot, [int(c.left), int(c.top)], false, vs.wall_pos() - vs.dir() * 11.0, -vs.dir(), _on_top.bind(slot, c), words("climb.up_breach" if bool(c.breach) else "climb.up"))


func _on_top(outcome: int, lost: Array, _b: Dictionary, slot: int, c: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if vs.state().siege.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "siege_command.gd _on_top:355")
	return _settle(slot, ACT_STORM, outcome, false, c.n, [int(c.lost[0]) + int(lost[0]), int(c.lost[1]) + int(lost[1])], outcome == RealmBattle.OUT_OURS)


func tick(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_t += dt
	zzt = LoadTrace.zz(zzt, "siege_command.gd tick:360")
	if climb.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "siege_command.gd tick:362")
	if vs.state().siege.is_empty():
		climb = {}
	elif _t - float(climb.t) > cfg("climb_s", 90.0):
		var c := climb
		climb = {}
		vs._say(words("climb.late"), int(c.slot) == vs.local_slot())
		_settle(int(c.slot), ACT_STORM, RealmBattle.OUT_THEIRS, false, c.n, c.lost, false)


# ------------------------------------------------------------------ the days without a fight

func _day_act(slot: int, act: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sg: Dictionary = vs.state().siege
	zzt = LoadTrace.zz(zzt, "siege_command.gd _day_act:375")
	return ValleyBattle.of(vs.host).realm_battle().siege_day(slot, int(sg.besieger), int(sg.sid), act, RealmBattle.OUT_OURS, act == ACT_MEND, 0)


func _press(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := vs._session()
	zzt = LoadTrace.zz(zzt, "siege_command.gd _press:380")
	var sg: Dictionary = vs.state().siege
	zzt = LoadTrace.zz(zzt, "siege_command.gd _press:381")
	var r := _day_act(slot, ACT_PRESS)
	zzt = LoadTrace.zz(zzt, "siege_command.gd _press:382")
	if not bool(r.get("ok", false)):
		return {"ok": false, "line": words("end.unsent") % String(r.get("reason", ""))}
	zzt = LoadTrace.zz(zzt, "siege_command.gd _press:384")
	_mark_day()
	zzt = LoadTrace.zz(zzt, "siege_command.gd _press:385")
	var line := words("press.done")
	zzt = LoadTrace.zz(zzt, "siege_command.gd _press:386")
	if ValleySiege._tick_of(s) >= int(sg.get("engines_out_until", 0)):
		sg["works"] = int(sg.get("works", 0)) + 1
		if int(sg.works) >= int(cfg("breach_days", 2.0)) and int(sg.get("breaches", 0)) < int(ValleySiege.doc().get("max_breaches", 3)):
			sg["works"] = 0
			sg["breaches"] = int(sg.get("breaches", 0)) + 1
			line = words("press.breach")
	else:
		line = words("press.no_engines")
	zzt = LoadTrace.zz(zzt, "siege_command.gd _press:394")
	var sd: Variant = s.get(&"world_seed")
	zzt = LoadTrace.zz(zzt, "siege_command.gd _press:395")
	if RealmRng.draw_chance(int(sd) if sd != null else 1, 7101 + int(sg.sid), RealmRng.STREAM_POL_WAR, _today(), 1, cfg("sally_chance", 0.4)):
		sg["sally_day"] = _today() + 1
		line += " " + words("press.sally")
	zzt = LoadTrace.zz(zzt, "siege_command.gd _press:398")
	(s as Object).call(&"sync_all")
	zzt = LoadTrace.zz(zzt, "siege_command.gd _press:399")
	vs._say(line, slot == vs.local_slot())
	zzt = LoadTrace.zz(zzt, "siege_command.gd _press:400")
	return {"ok": true, "line": line}


func _parley(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r := _day_act(slot, ACT_YIELD)
	zzt = LoadTrace.zz(zzt, "siege_command.gd _parley:405")
	var line := words("parley.yes") if bool(r.get("ok", false)) else words("parley.no")
	zzt = LoadTrace.zz(zzt, "siege_command.gd _parley:406")
	vs._last_tick = -1
	zzt = LoadTrace.zz(zzt, "siege_command.gd _parley:407")
	vs._say(line, slot == vs.local_slot())
	zzt = LoadTrace.zz(zzt, "siege_command.gd _parley:408")
	return {"ok": bool(r.get("ok", false)), "line": line}


func _mend(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r := _day_act(slot, ACT_MEND)
	zzt = LoadTrace.zz(zzt, "siege_command.gd _mend:413")
	if not bool(r.get("ok", false)):
		return {"ok": false, "line": words("end.unsent") % String(r.get("reason", ""))}
	zzt = LoadTrace.zz(zzt, "siege_command.gd _mend:415")
	vs._pay(slot, -int(cfg("mend_cp", 40.0)))
	zzt = LoadTrace.zz(zzt, "siege_command.gd _mend:416")
	_mark_day()
	zzt = LoadTrace.zz(zzt, "siege_command.gd _mend:417")
	var sg: Dictionary = vs.state().siege
	zzt = LoadTrace.zz(zzt, "siege_command.gd _mend:418")
	sg["relief_days"] = int(sg.get("relief_days", 0)) + 1
	zzt = LoadTrace.zz(zzt, "siege_command.gd _mend:419")
	(vs._session() as Object).call(&"sync_all")
	zzt = LoadTrace.zz(zzt, "siege_command.gd _mend:420")
	var line := words("mend.done")
	zzt = LoadTrace.zz(zzt, "siege_command.gd _mend:421")
	vs._say(line, slot == vs.local_slot())
	zzt = LoadTrace.zz(zzt, "siege_command.gd _mend:422")
	return {"ok": true, "line": line}


## To the next morning. A sally nobody met burns the engines: said on waking.
func _rest(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := vs._session()
	zzt = LoadTrace.zz(zzt, "siege_command.gd _rest:428")
	var clock: Variant = vs.host.get(&"living_clock")
	zzt = LoadTrace.zz(zzt, "siege_command.gd _rest:429")
	if not (clock is LivingClock) or not is_instance_valid(clock):
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "siege_command.gd _rest:431")
	var line := ""
	zzt = LoadTrace.zz(zzt, "siege_command.gd _rest:432")
	if side(slot) == "host" and sally_due():
		vs.state().siege["sally_day"] = -1
		line = _settle(slot, ACT_SALLY, RealmBattle.OUT_THEIRS, false, [10, 1], [1, 0], false)
	zzt = LoadTrace.zz(zzt, "siege_command.gd _rest:435")
	var now := ValleySiege._tick_of(s)
	zzt = LoadTrace.zz(zzt, "siege_command.gd _rest:436")
	var to := (now / DAY) * DAY + 7 * 60
	zzt = LoadTrace.zz(zzt, "siege_command.gd _rest:437")
	if to <= now:
		to += DAY
	zzt = LoadTrace.zz(zzt, "siege_command.gd _rest:439")
	ValleyOrientation.pass_minutes(vs.host, to - now)
	zzt = LoadTrace.zz(zzt, "siege_command.gd _rest:440")
	(s as Object).call(&"sync_all")
	zzt = LoadTrace.zz(zzt, "siege_command.gd _rest:441")
	vs._last_tick = -1
	zzt = LoadTrace.zz(zzt, "siege_command.gd _rest:442")
	var woke := words("rest.woke") if not vs.state().siege.is_empty() else ""
	zzt = LoadTrace.zz(zzt, "siege_command.gd _rest:443")
	return {"ok": true, "line": (line + " " + woke).strip_edges()}


# ------------------------------------------------------------------ the way home

func _home(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := vs._session()
	zzt = LoadTrace.zz(zzt, "siege_command.gd _home:450")
	var me := ValleyBattle.of(vs.host).realm_battle().person_of(slot)
	zzt = LoadTrace.zz(zzt, "siege_command.gd _home:451")
	for r: Dictionary in s.chronicle.call(&"get_realms"):
		if int(r.get("leader", 0)) == me and bool(r.get("alive", false)):
			return int(r.get("capital", 0)) if int(r.get("capital", 0)) != int(s.get(&"active_settlement_id")) else 0
	zzt = LoadTrace.zz(zzt, "siege_command.gd _home:454")
	return 0


func _home_name(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var sid := _home(slot)
	zzt = LoadTrace.zz(zzt, "siege_command.gd _home_name:459")
	return String(vs._session().call(&"settlement_name", sid)) if sid != 0 else ""
