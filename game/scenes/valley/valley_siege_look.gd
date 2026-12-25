class_name ValleySiegeLook
extends Node
## What a besieged town looks like and how its people act (lane N, play review item 26: "a besieged town still has its
## bunting up, its market open and nobody on the road looking afraid; only the camp says siege").
##
## The siege itself is ValleySiege's (lane W): the Chronicle's `besieged` settlement, or the dev entry `force`, kept in
## the TRVL chunk. This node only reads it, every 0.2 s, and draws and moves what follows from it, so nothing new is
## saved: after a load the town is drawn from the same record again.
##
##   BUNTING  the square's flag lines are taken down (CraftCellPatch.hide_site on their sites in the town chunk); put
##            back up when the siege lifts.
##   MARKET   while ValleySiege.market_shut (the siege, no truce): the square's five stalls are packed away (the
##            striped stall hidden, a bare table with the stock crated beside it in its place), their keepers stay
##            indoors (town_acts rule `siege_shut`), a shut stall says why, and the Market page refuses (W's
##            market_closed_reason). A truce opens it all again.
##   PEOPLE   the town feels the siege (TownPressure "siege": moods, the town's talk and barks), most stay indoors
##            (town_acts "siege"), and whoever is out hurries (ValleyResidents.hurry).
##   WATCH    two of the town's watch with spears and a barrier stand at the town's edge on the road toward the camp.
##   MARKS    when the PC lane's TownMarks record exists at runtime (global class lookup), the state is also set there
##            (`set_town(sid, &"besieged", on, day, {by = "valley_siege"})`) and a besieged state another lane set there is
##            read as a siege too. Without it everything above works the same.
##
## Hooks (one line each): ValleySiege.tick -> step(); ValleyDeeds.update_town_pressure -> row_for / reasons_for;
## ValleyDeedsPresenter.closed_stall_line and LivingValley.interact_candidates -> stalls_shut; ValleyResidents reads
## its `hurry`, set from the town's reasons. Dev console (debug builds, the ` key): `siege` lays siege now (the nearest
## enemy host, ValleySiege.force; at peace, the nearest host of any other realm), `siege lift` lifts it.

const NODE_NAME := "ValleySiegeLook"
const KIND := &"besieged"
const BY := "valley_siege"
## The square's flag lines (ValleySitePlan; bunting_64 was cleared for walking and is not built).
const BUNTING := ["bunting_61", "bunting_62", "bunting_63", "bunting_64", "bunting_65"]
## The square's stalls (ValleySitePlan).
const STALLS := ["stall_a", "stall_b", "stall_c", "stall_d", "stall_e"]
## cloud PR: a small town whose roads are walked by night (HungryNight's rules, SMALL_TOWN people or fewer) has more stalls
## than trade: these three, which nobody of the town ever keeps, stand bare all year.
const BARE := ["stall_c", "stall_d", "stall_e"]
const SMALL_TOWN := 800
## The town_acts reason a shut market adds (belorgard_residents.json: the stall keepers and the road's traders indoors).
const SHUT_TOKEN := "siege_shut"
## Where the watch stands: this far from the town's middle toward the camp (the first spot clear of buildings).
const WATCH_DIST := [30.0, 28.0, 33.0, 26.0, 36.0, 24.0]

var host: Node = null
var on := false                     # what is drawn now
var shut := false
var bare: Array = []                # the stalls given up for good (bare_stalls)
var _bare_t := 0
## What stands now, for tests and the PC's pictures: {bunting: [ids hidden], stalls: [ids packed], shutters: [{site,
## pos}], watch: [{id, pos, yaw}], gate: Vector3}.
var look: Dictionary = {}
var patches: Array = []
var _people: StandIns = null
var _first := true
var _console := false
static var _marks_looked := false
static var _marks_script: Script = null


# ------------------------------------------------------------------ what the town is (static: deeds, presenter, valley)

static func of(p_host: Node) -> ValleySiegeLook:
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd of:64")
	if n is ValleySiegeLook:
		return n as ValleySiegeLook
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd of:66")
	var l := ValleySiegeLook.new()
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd of:67")
	l.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd of:68")
	l.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd of:69")
	p_host.add_child(l)
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd of:70")
	return l


static func _sid(session: Object) -> int:
	var zzt := Time.get_ticks_usec()
	var v: Variant = session.get(&"active_settlement_id") if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _sid:75")
	return int(v) if v != null else 0


## ValleySiege's own siege of the town the player is in.
static func _own(session: Object) -> bool:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _own:82")
	var st := ValleySiege.state_of(session)
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _own:83")
	return st != null and not st.siege.is_empty() and int(st.siege.get("sid", 0)) == _sid(session)


## The walked town is besieged: ValleySiege says so, or another lane marked it so in TownMarks.
static func besieged(session: Object) -> bool:
	var zzt := Time.get_ticks_usec()
	if _own(session):
		return true
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd besieged:90")
	var m := marks(session)
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd besieged:91")
	if m == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd besieged:93")
	var ts: Dictionary = m.call(&"town_state", _sid(session), KIND)   # signal_fit: ok TownMarks is another lane's class, looked up by name: without it marks() is null and this never runs
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd besieged:94")
	return not ts.is_empty() and String((ts.get("data", {}) as Dictionary).get("by", "")) != BY


## The square's stalls are shut: besieged and no truce (ValleySiege.market_shut) or another lane's siege.
static func stalls_shut(session: Object) -> bool:
	var zzt := Time.get_ticks_usec()
	if not besieged(session):
		return false
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd stalls_shut:101")
	return ValleySiege.market_shut(session) if _own(session) else true


## The stalls this town has given up (cloud PR), [] in every other.
static func bare_stalls(session: Object) -> Array:
	var zzt := Time.get_ticks_usec()
	if session == null or HungryNight.kinds_for(HungryNight.JK.overrides_of(session)).is_empty():
		return []
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd bare_stalls:108")
	var ch: Variant = session.get(&"chronicle")
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd bare_stalls:109")
	if not (ch is Object) or not is_instance_valid(ch) or not (ch as Object).has_method(&"get_settlements"):
		return []
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd bare_stalls:111")
	for t: Variant in (ch as Object).call(&"get_settlements"):
		if t is Dictionary and int((t as Dictionary).get("id", 0)) == _sid(session):
			return BARE.duplicate() if int((t as Dictionary).get("population", 0)) <= SMALL_TOWN else []
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd bare_stalls:114")
	return []


## Whether the stall whose front is `at` stands bare.
static func bare_at(p_host: Node, at: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	var l := p_host.get_node_or_null(NODE_NAME) as ValleySiegeLook if p_host != null else null
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd bare_at:120")
	if l == null or l.bare.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd bare_at:122")
	return (l.look.get("shutters", []) as Array).any(func(r: Dictionary) -> bool:
		return String(r["site"]) in l.bare and Vector2((r["pos"] as Vector3).x - at.x, (r["pos"] as Vector3).z - at.z).length() < 4.0)


## ValleyDeeds.update_town_pressure: the Chronicle's row as the town feels it (a forced siege is a siege too).
static func row_for(session: Object, row: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if bool(row.get("besieged", false)) or not besieged(session):
		return row
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd row_for:130")
	var r := row.duplicate()
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd row_for:131")
	r["besieged"] = true
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd row_for:132")
	return r


## ValleyDeeds.update_town_pressure: the reason tokens the people act on (a shut market keeps its keepers in).
static func reasons_for(session: Object, reasons: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	if not stalls_shut(session) or SHUT_TOKEN in reasons:
		return reasons
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd reasons_for:139")
	var out := reasons.duplicate()
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd reasons_for:140")
	out.push_front(SHUT_TOKEN)
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd reasons_for:141")
	return out


## The PC lane's TownMarks for this session, when that class exists in this build and is registered; else null.
static func marks(session: Object) -> Object:
	var zzt := Time.get_ticks_usec()
	if not _marks_looked:
		_marks_looked = true
		for c: Dictionary in ProjectSettings.get_global_class_list():
			if String(c.get("class", "")) == "TownMarks":
				_marks_script = load(String(c.get("path", ""))) as Script
				break
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd marks:152")
	if _marks_script == null or session == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd marks:154")
	var m: Variant = _marks_script.call(&"of", session)
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd marks:155")
	return m as Object if m is Object else null


static func word(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String(((ValleySiege.doc().get("look", {}) as Dictionary).get("words", {}) as Dictionary).get(key, ""))


# ------------------------------------------------------------------ the node

func _session() -> Object:
	var zzt := Time.get_ticks_usec()
	var s: Variant = host.get(&"session") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _session:166")
	return s as Object if s != null and is_instance_valid(s) else null


func _overworld() -> Node:
	var zzt := Time.get_ticks_usec()
	var w: Variant = host.get(&"world") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _overworld:171")
	if w == null or not is_instance_valid(w):
		return null
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _overworld:173")
	var ow: Variant = (w as Object).get(&"overworld")
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _overworld:174")
	return ow as Node if ow != null and is_instance_valid(ow) else null


## The town chunk's patches in flight move on each frame (worker threads; a short swap on the main thread).
func _process(_dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_poll_patches()


func _poll_patches() -> bool:
	var zzt := Time.get_ticks_usec()
	var busy := false
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _poll_patches:184")
	for p: CraftCellPatch in patches:
		if not p.poll():
			busy = true
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _poll_patches:187")
	if not busy:
		patches.clear()
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _poll_patches:189")
	return busy


## ValleySiege.tick (every 0.2 s): checks the town against the siege and starts what must change.
func step() -> void:
	var zzt := Time.get_ticks_usec()
	_register_console()
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd step:195")
	var busy := _poll_patches()
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd step:196")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd step:197")
	if s == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd step:199")
	var want := besieged(s)
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd step:200")
	var want_shut := stalls_shut(s)
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd step:201")
	_bare_t -= 1
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd step:202")
	var want_bare := bare
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd step:203")
	if _bare_t <= 0:                       # who lives here changes by the month: asked every ten seconds
		_bare_t = 50
		want_bare = bare_stalls(s)
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd step:206")
	if _first or want != on or want_shut != shut or want_bare != bare:
		bare = want_bare
		var changed := not _first or want
		_first = false
		on = want
		shut = want_shut
		if changed:
			_tell_people(s)
			_mark(s)
		_place_watch()
		_place_shutters()
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd step:217")
	if not busy:
		_sync_sites()


## The craft sites drawn as the siege wants them (again after a load or a rebuilt valley).
func _sync_sites() -> void:
	var zzt := Time.get_ticks_usec()
	var ow := _overworld()
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _sync_sites:224")
	if ow == null or not (ow.get(&"dress") is Dictionary):
		return
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _sync_sites:226")
	var hidden: Array = []
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _sync_sites:227")
	var packed: Array = []
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _sync_sites:228")
	for id: String in BUNTING + STALLS:
		if CraftCellPatch.site_index(ow, id) < 0:
			continue
		var hide := (on or not bare.is_empty()) if id in BUNTING else (shut or id in bare)
		var now := CraftCellPatch.site_state(ow, id)
		if hide and now != "hidden":
			patches.append(CraftCellPatch.hide_site(ow, id, true))
		elif not hide and now == "hidden":
			patches.append(CraftCellPatch.restore_site(ow, id))
		if hide:
			(hidden if id in BUNTING else packed).append(id)
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _sync_sites:239")
	look["bunting"] = hidden
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _sync_sites:240")
	look["stalls"] = packed


## The people are told at once (not only at the next Chronicle hour): moods, the town's story, who stays in.
func _tell_people(s: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var dd: Variant = s.get(&"deeds")
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _tell_people:246")
	if dd != null and is_instance_valid(dd) and (dd as Object).get(&"store") != null:
		(dd as Object).call(&"update_town_pressure")


func _mark(s: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var m := marks(s)
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _mark:252")
	if m == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _mark:254")
	var st := ValleySiege.state_of(s)
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _mark:255")
	var data := {"by": BY, "besieger_realm": int(st.siege.get("besieger_realm", 0)), "since_tick": int(st.siege.get("since_tick", 0))} if on else {}
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _mark:256")
	var day := int(st.siege.get("since_tick", 0)) / 1440 if on else 0
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _mark:257")
	if on and _own(s):
		m.call(&"set_town", _sid(s), KIND, true, day, data)   # signal_fit: ok TownMarks is another lane's class, looked up by name: without it marks() is null and this never runs
	elif not on:
		var ts: Dictionary = m.call(&"town_state", _sid(s), KIND)   # signal_fit: ok TownMarks is another lane's class, looked up by name: without it marks() is null and this never runs
		if not ts.is_empty() and String((ts.get("data", {}) as Dictionary).get("by", "")) == BY:
			m.call(&"set_town", _sid(s), KIND, false)   # signal_fit: ok TownMarks is another lane's class, looked up by name: without it marks() is null and this never runs


func _holder() -> StandIns:
	var zzt := Time.get_ticks_usec()
	if _people == null or not is_instance_valid(_people):
		_people = StandIns.make(host, "SiegeLookPeople")
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _holder:268")
	return _people


func _ground(p: Vector3) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return StandIns.low_ground(host.get(&"world") if host != null else null, p)


## The watch at the town's edge on the road toward the camp: two spearmen facing it and a barrier.
func _place_watch() -> void:
	var zzt := Time.get_ticks_usec()
	var h := _holder()
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _place_watch:278")
	for i in 2:
		h.drop_person("watch_%d" % i)
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _place_watch:280")
	for c: Node in h.get_children():
		if c.has_meta(&"siege_watch"):
			c.queue_free()
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _place_watch:283")
	look["watch"] = []
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _place_watch:284")
	look.erase("gate")
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _place_watch:285")
	if not on:
		return
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _place_watch:287")
	var vs := ValleySiege.of(host)
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _place_watch:288")
	var d := vs.dir()
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _place_watch:289")
	var side := Vector3(d.z, 0.0, -d.x)
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _place_watch:290")
	var nav: Variant = null
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _place_watch:291")
	var ai: Variant = host.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _place_watch:292")
	if ai != null and is_instance_valid(ai):
		nav = (ai as Object).get(&"nav")
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _place_watch:294")
	var gate := vs.middle() + d * vs.out_m(float(WATCH_DIST[0]), d)
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _place_watch:295")
	for dist: float in WATCH_DIST:
		var p := vs.middle() + d * vs.out_m(dist, d)
		if nav == null or int((nav as Object).call(&"box_index_at", Vector2(p.x, p.z), 2.2)) < 0:
			gate = p
			break
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _place_watch:300")
	gate = _ground(gate)
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _place_watch:301")
	look["gate"] = gate
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _place_watch:302")
	var face := atan2(d.x, d.z)
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _place_watch:303")
	for i in 2:
		var at := _ground(gate + side * (1.8 if i == 0 else -1.8))
		h.person("watch_%d" % i, {"role": &"guard", "gear_kit": &"watch", "wealth": &"common"}, at, face, &"idle_look", &"spear")
		(look["watch"] as Array).append({"id": "watch_%d" % i, "pos": at, "yaw": face})
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _place_watch:307")
	var bar := h.prop("patrol_barrier", _ground(gate + d * 1.4), face, true)
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _place_watch:308")
	if bar != null:
		bar.set_meta(&"siege_watch", true)


## A packed-away stall: a bare table where the counter stood and its stock crated beside it.
func _place_shutters() -> void:
	var zzt := Time.get_ticks_usec()
	var h := _holder()
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _place_shutters:315")
	for c: Node in h.get_children():
		if c.has_meta(&"siege_shutter"):
			c.queue_free()
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _place_shutters:318")
	look["shutters"] = []
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _place_shutters:319")
	var ow := _overworld()
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _place_shutters:320")
	if (not shut and bare.is_empty()) or ow == null or not (ow.get(&"dress") is Dictionary):
		return
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _place_shutters:322")
	var dress: Dictionary = ow.get(&"dress")
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _place_shutters:323")
	for id: String in STALLS:
		if not shut and not id in bare:
			continue
		var si := CraftCellPatch.site_index(ow, id)
		if si < 0:
			continue
		var xf: Transform3D = (dress["xf"] as Array)[si]
		var yaw := xf.basis.get_euler().y
		(look["shutters"] as Array).append({"site": id, "pos": xf.origin})
		var left: Array = [["table", Vector3(0.0, 0.0, 0.0), 0.0], ["crate", Vector3(1.9, 0.0, -0.6), 0.3], ["crate", Vector3(1.9, 0.0, 0.5), -0.2],
				["sack", Vector3(-1.9, 0.0, -0.4), 0.0]]
		for r: Array in left if shut else left.slice(0, 1):      # packed for a siege; given up, only the board is left
			var mi := h.prop(String(r[0]), xf * (r[1] as Vector3), yaw + float(r[2]), true)
			if mi != null:
				mi.set_meta(&"siege_shutter", true)


# ------------------------------------------------------------------ the dev console (debug builds)

func _register_console() -> void:
	var zzt := Time.get_ticks_usec()
	if _console:
		return
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _register_console:345")
	var o: Variant = host.get(&"hud_orchestrator") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _register_console:346")
	if o == null or not is_instance_valid(o):
		return
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _register_console:348")
	var dc: Variant = (o as Object).get(&"dev_console")
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _register_console:349")
	if dc == null or not is_instance_valid(dc):
		return
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _register_console:351")
	_console = true
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _register_console:352")
	(dc as Object).call(&"register_command", "siege", "siege [lift]", word("console_help"), _console_siege)


func _console_siege(args: Array[String], _c: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var vs := ValleySiege.of(host)
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _console_siege:357")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _console_siege:358")
	if s == null:
		return {"ok": false, "error": "no session"}
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _console_siege:360")
	if not args.is_empty() and args[0].to_lower() == "lift":
		if not vs.is_besieged():
			return {"ok": false, "error": word("console_none")}
		vs.lift(s)
		step()
		return {"ok": true, "lines": [word("console_lifted")]}
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _console_siege:366")
	if vs.is_besieged():
		return {"ok": false, "error": word("console_already")}
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _console_siege:368")
	var r := vs.force()
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _console_siege:369")
	if not bool(r.get("ok", false)):
		r = _force_any(vs, s)          # a tester's world at peace: the nearest host of any other realm
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _console_siege:371")
	if not bool(r.get("ok", false)):
		return {"ok": false, "error": word("console_no_host")}
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _console_siege:373")
	step()
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _console_siege:374")
	return {"ok": true, "lines": [word("console_laid") % int(r.get("army", 0))]}


## The console's fallback when the town's realm has no enemy in the field: the nearest host of any other realm lays
## siege (as ValleySiege.force, forced; the Chronicle is not told). Returns {ok, army}.
func _force_any(vs: ValleySiege, s: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid := _sid(s)
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _force_any:381")
	var me: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _force_any:382")
	for st_v: Variant in s.chronicle.call(&"get_settlements"):
		if int((st_v as Dictionary).id) == sid:
			me = st_v
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _force_any:385")
	var best := {}
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _force_any:386")
	var bd := INF
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _force_any:387")
	for p_v: Variant in s.chronicle.call(&"get_parties"):
		var p: Dictionary = p_v
		if String(p.get("kind", "")) != "army" or int(p.get("owner", 0)) == int(me.get("owner", 0)):
			continue
		var d := Vector2(float(int(p.x) - int(me.get("x", 0))), float(int(p.z) - int(me.get("z", 0)))).length()
		if d < bd:
			bd = d
			best = p
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _force_any:395")
	if best.is_empty():
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _force_any:397")
	vs.begin(s, sid, int(best.id), int(best.owner), int(me.get("owner", 0)),
		Vector2(float(int(best.x) - int(me.get("x", 0))), float(int(best.z) - int(me.get("z", 0)))), true)
	zzt = LoadTrace.zz(zzt, "valley_siege_look.gd _force_any:399")
	return {"ok": true, "army": int(best.id)}
