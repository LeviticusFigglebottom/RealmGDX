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
	var _qt := ValleyLife.QB()
	var _qr: ValleySiegeLook = of_q90(p_host)
	ValleyLife.QE("valley_siege_look.of", _qt)
	return _qr


static func of_q90(p_host: Node) -> ValleySiegeLook:
	var n := p_host.get_node_or_null(NODE_NAME)
	if n is ValleySiegeLook:
		return n as ValleySiegeLook
	var l := ValleySiegeLook.new()
	l.name = NODE_NAME
	l.host = p_host
	p_host.add_child(l)
	return l


static func _sid(session: Object) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _sid_q90(session)
	ValleyLife.QE("valley_siege_look._sid", _qt)
	return _qr


static func _sid_q90(session: Object) -> int:
	var v: Variant = session.get(&"active_settlement_id") if session != null else null
	return int(v) if v != null else 0


## ValleySiege's own siege of the town the player is in.
static func _own(session: Object) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _own_q90(session)
	ValleyLife.QE("valley_siege_look._own", _qt)
	return _qr


static func _own_q90(session: Object) -> bool:
	if session == null:
		return false
	var st := ValleySiege.state_of(session)
	return st != null and not st.siege.is_empty() and int(st.siege.get("sid", 0)) == _sid(session)


## The walked town is besieged: ValleySiege says so, or another lane marked it so in TownMarks.
static func besieged(session: Object) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = besieged_q90(session)
	ValleyLife.QE("valley_siege_look.besieged", _qt)
	return _qr


static func besieged_q90(session: Object) -> bool:
	if _own(session):
		return true
	var m := marks(session)
	if m == null:
		return false
	var ts: Dictionary = m.call(&"town_state", _sid(session), KIND)   # signal_fit: ok TownMarks is another lane's class, looked up by name: without it marks() is null and this never runs
	return not ts.is_empty() and String((ts.get("data", {}) as Dictionary).get("by", "")) != BY


## The square's stalls are shut: besieged and no truce (ValleySiege.market_shut) or another lane's siege.
static func stalls_shut(session: Object) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = stalls_shut_q90(session)
	ValleyLife.QE("valley_siege_look.stalls_shut", _qt)
	return _qr


static func stalls_shut_q90(session: Object) -> bool:
	if not besieged(session):
		return false
	return ValleySiege.market_shut(session) if _own(session) else true


## The stalls this town has given up (cloud PR), [] in every other.
static func bare_stalls(session: Object) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = bare_stalls_q90(session)
	ValleyLife.QE("valley_siege_look.bare_stalls", _qt)
	return _qr


static func bare_stalls_q90(session: Object) -> Array:
	if session == null or HungryNight.kinds_for(HungryNight.JK.overrides_of(session)).is_empty():
		return []
	var ch: Variant = session.get(&"chronicle")
	if not (ch is Object) or not is_instance_valid(ch) or not (ch as Object).has_method(&"get_settlements"):
		return []
	for t: Variant in (ch as Object).call(&"get_settlements"):
		if t is Dictionary and int((t as Dictionary).get("id", 0)) == _sid(session):
			return BARE.duplicate() if int((t as Dictionary).get("population", 0)) <= SMALL_TOWN else []
	return []


## Whether the stall whose front is `at` stands bare.
static func bare_at(p_host: Node, at: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = bare_at_q90(p_host, at)
	ValleyLife.QE("valley_siege_look.bare_at", _qt)
	return _qr


static func bare_at_q90(p_host: Node, at: Vector3) -> bool:
	var l := p_host.get_node_or_null(NODE_NAME) as ValleySiegeLook if p_host != null else null
	if l == null or l.bare.is_empty():
		return false
	return (l.look.get("shutters", []) as Array).any(func(r: Dictionary) -> bool:
		return String(r["site"]) in l.bare and Vector2((r["pos"] as Vector3).x - at.x, (r["pos"] as Vector3).z - at.z).length() < 4.0)


## ValleyDeeds.update_town_pressure: the Chronicle's row as the town feels it (a forced siege is a siege too).
static func row_for(session: Object, row: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = row_for_q90(session, row)
	ValleyLife.QE("valley_siege_look.row_for", _qt)
	return _qr


static func row_for_q90(session: Object, row: Dictionary) -> Dictionary:
	if bool(row.get("besieged", false)) or not besieged(session):
		return row
	var r := row.duplicate()
	r["besieged"] = true
	return r


## ValleyDeeds.update_town_pressure: the reason tokens the people act on (a shut market keeps its keepers in).
static func reasons_for(session: Object, reasons: Array) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = reasons_for_q90(session, reasons)
	ValleyLife.QE("valley_siege_look.reasons_for", _qt)
	return _qr


static func reasons_for_q90(session: Object, reasons: Array) -> Array:
	if not stalls_shut(session) or SHUT_TOKEN in reasons:
		return reasons
	var out := reasons.duplicate()
	out.push_front(SHUT_TOKEN)
	return out


## The PC lane's TownMarks for this session, when that class exists in this build and is registered; else null.
static func marks(session: Object) -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = marks_q90(session)
	ValleyLife.QE("valley_siege_look.marks", _qt)
	return _qr


static func marks_q90(session: Object) -> Object:
	if not _marks_looked:
		_marks_looked = true
		for c: Dictionary in ProjectSettings.get_global_class_list():
			if String(c.get("class", "")) == "TownMarks":
				_marks_script = load(String(c.get("path", ""))) as Script
				break
	if _marks_script == null or session == null:
		return null
	var m: Variant = _marks_script.call(&"of", session)
	return m as Object if m is Object else null


static func word(key: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = word_q90(key)
	ValleyLife.QE("valley_siege_look.word", _qt)
	return _qr


static func word_q90(key: String) -> String:
	return String(((ValleySiege.doc().get("look", {}) as Dictionary).get("words", {}) as Dictionary).get(key, ""))


# ------------------------------------------------------------------ the node

func _session() -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _session_q90()
	ValleyLife.QE("valley_siege_look._session", _qt)
	return _qr


func _session_q90() -> Object:
	var s: Variant = host.get(&"session") if host != null else null
	return s as Object if s != null and is_instance_valid(s) else null


func _overworld() -> Node:
	var _qt := ValleyLife.QB()
	var _qr: Node = _overworld_q90()
	ValleyLife.QE("valley_siege_look._overworld", _qt)
	return _qr


func _overworld_q90() -> Node:
	var w: Variant = host.get(&"world") if host != null else null
	if w == null or not is_instance_valid(w):
		return null
	var ow: Variant = (w as Object).get(&"overworld")
	return ow as Node if ow != null and is_instance_valid(ow) else null


## The town chunk's patches in flight move on each frame (worker threads; a short swap on the main thread).
func _process(_dt: float) -> void:
	var _qt := ValleyLife.QB()
	_process_q90(_dt)
	ValleyLife.QE("valley_siege_look._process", _qt)


func _process_q90(_dt: float) -> void:
	_poll_patches()


func _poll_patches() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _poll_patches_q90()
	ValleyLife.QE("valley_siege_look._poll_patches", _qt)
	return _qr


func _poll_patches_q90() -> bool:
	var busy := false
	for p: CraftCellPatch in patches:
		if not p.poll():
			busy = true
	if not busy:
		patches.clear()
	return busy


## ValleySiege.tick (every 0.2 s): checks the town against the siege and starts what must change.
func step() -> void:
	var _qt := ValleyLife.QB()
	step_q90()
	ValleyLife.QE("valley_siege_look.step", _qt)


func step_q90() -> void:
	_register_console()
	var busy := _poll_patches()
	var s := _session()
	if s == null:
		return
	var want := besieged(s)
	var want_shut := stalls_shut(s)
	_bare_t -= 1
	var want_bare := bare
	if _bare_t <= 0:                       # who lives here changes by the month: asked every ten seconds
		_bare_t = 50
		want_bare = bare_stalls(s)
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
	if not busy:
		_sync_sites()


## The craft sites drawn as the siege wants them (again after a load or a rebuilt valley).
func _sync_sites() -> void:
	var _qt := ValleyLife.QB()
	_sync_sites_q90()
	ValleyLife.QE("valley_siege_look._sync_sites", _qt)


func _sync_sites_q90() -> void:
	var ow := _overworld()
	if ow == null or not (ow.get(&"dress") is Dictionary):
		return
	var hidden: Array = []
	var packed: Array = []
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
	look["bunting"] = hidden
	look["stalls"] = packed


## The people are told at once (not only at the next Chronicle hour): moods, the town's story, who stays in.
func _tell_people(s: Object) -> void:
	var _qt := ValleyLife.QB()
	_tell_people_q90(s)
	ValleyLife.QE("valley_siege_look._tell_people", _qt)


func _tell_people_q90(s: Object) -> void:
	var dd: Variant = s.get(&"deeds")
	if dd != null and is_instance_valid(dd) and (dd as Object).get(&"store") != null:
		(dd as Object).call(&"update_town_pressure")


func _mark(s: Object) -> void:
	var _qt := ValleyLife.QB()
	_mark_q90(s)
	ValleyLife.QE("valley_siege_look._mark", _qt)


func _mark_q90(s: Object) -> void:
	var m := marks(s)
	if m == null:
		return
	var st := ValleySiege.state_of(s)
	var data := {"by": BY, "besieger_realm": int(st.siege.get("besieger_realm", 0)), "since_tick": int(st.siege.get("since_tick", 0))} if on else {}
	var day := int(st.siege.get("since_tick", 0)) / 1440 if on else 0
	if on and _own(s):
		m.call(&"set_town", _sid(s), KIND, true, day, data)   # signal_fit: ok TownMarks is another lane's class, looked up by name: without it marks() is null and this never runs
	elif not on:
		var ts: Dictionary = m.call(&"town_state", _sid(s), KIND)   # signal_fit: ok TownMarks is another lane's class, looked up by name: without it marks() is null and this never runs
		if not ts.is_empty() and String((ts.get("data", {}) as Dictionary).get("by", "")) == BY:
			m.call(&"set_town", _sid(s), KIND, false)   # signal_fit: ok TownMarks is another lane's class, looked up by name: without it marks() is null and this never runs


func _holder() -> StandIns:
	var _qt := ValleyLife.QB()
	var _qr: StandIns = _holder_q90()
	ValleyLife.QE("valley_siege_look._holder", _qt)
	return _qr


func _holder_q90() -> StandIns:
	if _people == null or not is_instance_valid(_people):
		_people = StandIns.make(host, "SiegeLookPeople")
	return _people


func _ground(p: Vector3) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _ground_q90(p)
	ValleyLife.QE("valley_siege_look._ground", _qt)
	return _qr


func _ground_q90(p: Vector3) -> Vector3:
	return StandIns.low_ground(host.get(&"world") if host != null else null, p)


## The watch at the town's edge on the road toward the camp: two spearmen facing it and a barrier.
func _place_watch() -> void:
	var _qt := ValleyLife.QB()
	_place_watch_q90()
	ValleyLife.QE("valley_siege_look._place_watch", _qt)


func _place_watch_q90() -> void:
	var h := _holder()
	for i in 2:
		h.drop_person("watch_%d" % i)
	for c: Node in h.get_children():
		if c.has_meta(&"siege_watch"):
			c.queue_free()
	look["watch"] = []
	look.erase("gate")
	if not on:
		return
	var vs := ValleySiege.of(host)
	var d := vs.dir()
	var side := Vector3(d.z, 0.0, -d.x)
	var nav: Variant = null
	var ai: Variant = host.get(&"ai_director")
	if ai != null and is_instance_valid(ai):
		nav = (ai as Object).get(&"nav")
	var gate := vs.middle() + d * vs.out_m(float(WATCH_DIST[0]), d)
	for dist: float in WATCH_DIST:
		var p := vs.middle() + d * vs.out_m(dist, d)
		if nav == null or int((nav as Object).call(&"box_index_at", Vector2(p.x, p.z), 2.2)) < 0:
			gate = p
			break
	gate = _ground(gate)
	look["gate"] = gate
	var face := atan2(d.x, d.z)
	for i in 2:
		var at := _ground(gate + side * (1.8 if i == 0 else -1.8))
		h.person("watch_%d" % i, {"role": &"guard", "gear_kit": &"watch", "wealth": &"common"}, at, face, &"idle_look", &"spear")
		(look["watch"] as Array).append({"id": "watch_%d" % i, "pos": at, "yaw": face})
	var bar := h.prop("patrol_barrier", _ground(gate + d * 1.4), face, true)
	if bar != null:
		bar.set_meta(&"siege_watch", true)


## A packed-away stall: a bare table where the counter stood and its stock crated beside it.
func _place_shutters() -> void:
	var _qt := ValleyLife.QB()
	_place_shutters_q90()
	ValleyLife.QE("valley_siege_look._place_shutters", _qt)


func _place_shutters_q90() -> void:
	var h := _holder()
	for c: Node in h.get_children():
		if c.has_meta(&"siege_shutter"):
			c.queue_free()
	look["shutters"] = []
	var ow := _overworld()
	if (not shut and bare.is_empty()) or ow == null or not (ow.get(&"dress") is Dictionary):
		return
	var dress: Dictionary = ow.get(&"dress")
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
	var _qt := ValleyLife.QB()
	_register_console_q90()
	ValleyLife.QE("valley_siege_look._register_console", _qt)


func _register_console_q90() -> void:
	if _console:
		return
	var o: Variant = host.get(&"hud_orchestrator") if host != null else null
	if o == null or not is_instance_valid(o):
		return
	var dc: Variant = (o as Object).get(&"dev_console")
	if dc == null or not is_instance_valid(dc):
		return
	_console = true
	(dc as Object).call(&"register_command", "siege", "siege [lift]", word("console_help"), _console_siege)


func _console_siege(args: Array[String], _c: Object) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _console_siege_q90(args, _c)
	ValleyLife.QE("valley_siege_look._console_siege", _qt)
	return _qr


func _console_siege_q90(args: Array[String], _c: Object) -> Dictionary:
	var vs := ValleySiege.of(host)
	var s := _session()
	if s == null:
		return {"ok": false, "error": "no session"}
	if not args.is_empty() and args[0].to_lower() == "lift":
		if not vs.is_besieged():
			return {"ok": false, "error": word("console_none")}
		vs.lift(s)
		step()
		return {"ok": true, "lines": [word("console_lifted")]}
	if vs.is_besieged():
		return {"ok": false, "error": word("console_already")}
	var r := vs.force()
	if not bool(r.get("ok", false)):
		r = _force_any(vs, s)          # a tester's world at peace: the nearest host of any other realm
	if not bool(r.get("ok", false)):
		return {"ok": false, "error": word("console_no_host")}
	step()
	return {"ok": true, "lines": [word("console_laid") % int(r.get("army", 0))]}


## The console's fallback when the town's realm has no enemy in the field: the nearest host of any other realm lays
## siege (as ValleySiege.force, forced; the Chronicle is not told). Returns {ok, army}.
func _force_any(vs: ValleySiege, s: Object) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _force_any_q90(vs, s)
	ValleyLife.QE("valley_siege_look._force_any", _qt)
	return _qr


func _force_any_q90(vs: ValleySiege, s: Object) -> Dictionary:
	var sid := _sid(s)
	var me: Dictionary = {}
	for st_v: Variant in s.chronicle.call(&"get_settlements"):
		if int((st_v as Dictionary).id) == sid:
			me = st_v
	var best := {}
	var bd := INF
	for p_v: Variant in s.chronicle.call(&"get_parties"):
		var p: Dictionary = p_v
		if String(p.get("kind", "")) != "army" or int(p.get("owner", 0)) == int(me.get("owner", 0)):
			continue
		var d := Vector2(float(int(p.x) - int(me.get("x", 0))), float(int(p.z) - int(me.get("z", 0)))).length()
		if d < bd:
			bd = d
			best = p
	if best.is_empty():
		return {"ok": false}
	vs.begin(s, sid, int(best.id), int(best.owner), int(me.get("owner", 0)),
		Vector2(float(int(best.x) - int(me.get("x", 0))), float(int(best.z) - int(me.get("z", 0)))), true)
	return {"ok": true, "army": int(best.id)}
