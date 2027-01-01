class_name FriendsAtMouth
extends RefCounted
## Who walks with him waits at a mouth, and says so. (They were made unseen while he was below, and stood there again without a word.)
## At the mouth one of them says that they wait. Below, those who follow him sit or stand beside it, where anybody can see them, and nothing
## touches them there. When he comes up they get to their feet, and one of them has a word for how it went: the lord dead, he hurt, a long
## time gone, or only that he is back. Out by another mouth, they come round to him first. Who was told to hold elsewhere holds there.
## The words are companion_life.json's (lines: mouth_wait, mouth_wet, mouth_back, mouth_hurt, mouth_long, mouth_lord), each by who he is.
##
## ValleyWarBand.tick asks `holds`; ValleyLife ticks the words. Nothing of it is saved: a journey loaded below has them beside its mouth.

const SAY_M := 7.0                     # of the mouth, he and the friend both
const NEAR_M := 45.0                   # who is further off when he goes down stands where he stood
const ROUND_M := 9.0                   # come round to him from another mouth
const HURT := 0.45
const LONG_TICKS := 90                 # game minutes
const WORD_S := 0.5
const RISE_S := 1.6                    # after that he is on his feet
const LET_S := 2.4                     # and after that he follows
const GIVE_UP_S := 60.0
const SIDE_M := 2.1

static var planted_unseen := false     # the rows' planted fault: as it was

var below := false
var spots := {}                        # the body's key -> [Vector3, yaw, sits]
var up_t := -1.0                       # since he came up; -1 when that is over
var kind := ""                         # the word owed
var said: Array = []                   # [[companion id, kind, line]], the last few (tests)
var _in_tick := 0
var _lord_stood := false
var _site := ""
var _lord_key := ""
var _wait_said := ""                   # the mouth it was said at
var _look := 0.0


static func of(lv: Node) -> FriendsAtMouth:
	var vl := ValleyLife.of(lv)
	return vl.provider("friends_at_mouth") as FriendsAtMouth if vl != null else null


## The war band's step: true while its people are held at the mouth (below, and for a breath after he is up).
func holds(wb: ValleyWarBand, is_below: bool, dt: float) -> bool:
	var lv := wb.host
	if lv == null or planted_unseen:
		below = is_below
		return is_below
	if is_below and not below:
		_down(wb)
	elif below and not is_below:
		_up(wb)
	below = is_below
	if not below and up_t < 0.0:
		return false
	var veil: Variant = lv.get(&"loading_veil")
	if not below and not (veil is Object and is_instance_valid(veil) and (veil as Object).has_method(&"is_up") and bool((veil as Object).call(&"is_up"))):
		up_t += dt
	var held := below or (up_t < LET_S and kind != "round")
	if held:
		for key: String in spots.keys():
			var a := (wb.bodies.get(key, {}) as Dictionary).get("actor") as EncounterActor
			if a == null or not is_instance_valid(a):
				spots.erase(key)
				continue
			a.sitting = &"sit_ground" if bool(spots[key][2]) and (below or up_t < RISE_S) else &""
			a.stand_tick(dt)
	elif not spots.is_empty():
		_let_go(wb)
	return held


func _down(wb: ValleyWarBand) -> void:
	var lv := wb.host
	spots.clear()
	up_t = -1.0
	kind = ""
	_in_tick = _ticks(lv)
	_note_lord(lv)
	var b := wb.band()
	var slot := wb.local_slot()
	if b == null or b.order_of(slot) == "hold":
		return
	var w := lv.get(&"world") as ValleyWorld
	var out := SettlementEntrances.bound_for(lv)
	if out.is_empty() and w != null and not bool(lv.get(&"_restoring")):
		out = w.barrow_way_up()
	if not out.has("pos") or w == null:
		return
	var at: Vector3 = out["pos"]
	var yaw := float(out.get("yaw", 0.0))
	var wet := LineMemory.moment_of(lv)
	var n := 0
	for m: Dictionary in b.living(slot):
		var key := "%d:%s" % [slot, String(m["id"])]
		var bd: Dictionary = wb.bodies.get(key, {})
		if not bd.is_empty() and ValleyWarBand._flat(bd["pos"], at) > NEAR_M:
			continue
		var p := _seat(wb, w, at, yaw, n)
		if not p.is_finite():
			continue
		var face := atan2(at.x - p.x, at.z - p.z)
		if bd.is_empty():                              # (a journey loaded below)
			wb._spawn_body(slot, m, p, face)
			bd = wb.bodies.get(key, {})
		var a := bd.get("actor") as EncounterActor
		if a == null or not is_instance_valid(a) or a.is_down():
			continue
		bd["pos"] = p
		bd["yaw"] = face
		bd["target_id"] = ""
		a.targets = []
		a.place(p, face)
		a.at_peace(true, true)
		spots[key] = [p, face, not ("rain" in wet or "snow" in wet) and String(m["id"]).hash() % 3 != 0]
		n += 1


## The `n`th place beside the mouth: to its left and right by turns, where a man stands dry and about as high as the step.
func _seat(wb: ValleyWarBand, w: ValleyWorld, at: Vector3, yaw: float, n: int) -> Vector3:
	var f := Vector3(sin(yaw), 0.0, cos(yaw))
	var r := Vector3(f.z, 0.0, -f.x)
	for go in 5:
		for side: float in ([1.0, -1.0] if n % 2 == 0 else [-1.0, 1.0]):
			var p := at + r * side * (SIDE_M + 0.35 * go) + f * (0.9 + 1.5 * float(n / 2) + 1.1 * go)
			p.y = wb._ground(p.x, p.z, at.y)
			if absf(p.y - at.y) < 1.1 and not (w.query_water_y(p) > p.y + 0.1) and not spots.values().any(func(s: Array) -> bool: return ValleyWarBand._flat(s[0], p) < 1.1):
				return p
	return Vector3.INF


func _up(wb: ValleyWarBand) -> void:
	var lv := wb.host
	var a := lv.get(&"player_actor") as RigActor
	up_t = 0.0
	kind = "back"
	if _lord_stood and not _lord_stands(lv):
		kind = "lord"
	elif a != null and a.vitals != null and a.vitals.hp < a.vitals.max_hp * HURT:
		kind = "hurt"
	elif _ticks(lv) - _in_tick >= LONG_TICKS and _in_tick > 0:
		kind = "long"
	var far := INF
	for s: Array in spots.values():
		far = minf(far, ValleyWarBand._flat(s[0], a.global_position) if a != null else INF)
	if far > NEAR_M * 0.5:
		_let_go(wb)                                    # another mouth: they come round


func _let_go(wb: ValleyWarBand) -> void:
	for key: String in spots:
		var a := (wb.bodies.get(key, {}) as Dictionary).get("actor") as EncounterActor
		if a != null and is_instance_valid(a):
			a.sitting = &""
	spots.clear()


## ValleyLife's tick: the words.
func on_valley_tick(lv: Node, dt: float) -> void:
	if planted_unseen:
		return
	if up_t >= 0.0 and not below:
		if kind == "" or up_t > GIVE_UP_S:
			up_t = -1.0 if up_t >= LET_S else up_t
			return
		if up_t >= WORD_S and _speak(lv, "mouth_" + kind, ROUND_M):
			kind = ""
		return
	_look -= dt
	if _look > 0.0 or bool(lv.get(&"_in_dungeon")):
		return
	_look = 0.3
	var a := lv.get(&"player_actor") as Node3D
	if a == null:
		return
	var e := SettlementEntrances.nearest(SettlementEntrances.entrances_of(lv), a.global_position, SAY_M)
	if e.is_empty():
		if _wait_said != "" and SettlementEntrances.nearest(SettlementEntrances.entrances_of(lv), a.global_position, SAY_M * 4.0).is_empty():
			_wait_said = ""                            # gone from there: at the next one, or here again, it is said anew
		return
	var wet := LineMemory.moment_of(lv)
	if _wait_said != String(e["id"]) and _speak(lv, "mouth_wet" if "rain" in wet or "snow" in wet else "mouth_wait", SAY_M * 2.0):
		_wait_said = String(e["id"])


## One of his companions who is near says it. False while nobody is near enough, or there is a fight.
func _speak(lv: Node, sit: String, reach: float) -> bool:
	var vl := ValleyLife.of(lv)
	var life := vl.provider("companions") as ValleyCompanionLife if vl != null else null
	var a := lv.get(&"player_actor") as Node3D
	if life == null or a == null or life._band(lv) == null or life._band(lv).order_of(int(lv.get(&"local_slot"))) == "hold":
		return false
	var slot := int(lv.get(&"local_slot"))
	var who := ""
	var best := reach
	for m: Dictionary in life.party(lv).get_party(slot):
		var body := life._body_actor(lv, slot, String(m["companion_id"]))
		if body != null and not body.is_down() and body.global_position.distance_to(a.global_position) < best:
			best = body.global_position.distance_to(a.global_position)
			who = String(m["companion_id"])
	if who == "":
		return false
	var line := life.companion_line(lv, who, sit)
	if line == "":
		return true
	var nm := String(life._member(lv, who).get("name", ""))
	said.append([who, sit, line])
	said = said.slice(-12)
	life._say(lv, slot, who, nm, "mouth", String(life.doc.get("reaction_toast", '%s: "%s"')) % [nm, line], life._body_actor(lv, slot, who), line)
	return true


static func _ticks(lv: Node) -> int:
	var ch: Variant = (lv.get(&"session") as Object).get(&"chronicle") if lv.get(&"session") != null else null
	return int((ch as Object).call(&"get_tick")) if ch != null else 0


func _note_lord(lv: Node) -> void:
	_site = ""
	_lord_key = ""
	_lord_stood = false
	var w := lv.get(&"world") as ValleyWorld
	var s := int(SettlementEntrances.bound_for(lv).get("slot", 0))
	if w == null or w.site_dungeons == null or s <= 0:
		return
	var plan: Dictionary = (w.site_dungeons.slots.get(s, {}) as Dictionary).get("plan", {})
	if plan.is_empty() or DbBossBook.boss_pack(plan).is_empty():
		return
	_site = String(plan.get("site_id", ""))
	_lord_key = SiteDungeonSave.pack_key(DbBossBook.boss_pack(plan))
	_lord_stood = _lord_stands(lv)


func _lord_stands(lv: Node) -> bool:
	var sv: Variant = (lv.get(&"session") as Object).get(&"site_dungeons")
	return _lord_key != "" and sv is SiteDungeonSave and not ((sv as SiteDungeonSave).site_state(_site).get("packs_slain", []) as Array).has(_lord_key)
