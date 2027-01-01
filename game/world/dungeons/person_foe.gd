class_name PersonFoe
extends RefCounted
## A human foe on the people's own figure (CrowdRig: the villagers' sculpted body, face and hands, one draw call), dressed
## by data/monsters/people.json, armed from the armoury and moved by the people's RigAnimator. The bestiary's rules know
## nothing of it: DungeonBestiary tells it each frame which clip and moment the body is in, and it shows that moment as a
## person would. Near only (NEAR_M): further off, while a figure is still being cut, or where the sculptor is not to be had
## (headless, no extension), the band's creature-kit crowd draws him, one call for them all.

const REL := "monsters/people.json"
const HandLineT := preload("res://creatures/hand_line.gd")
const NEAR_M := 38.0                  # he is a person inside this ...
const FAR_M := 44.0                   # ... and one of the crowd outside this
const BUILD_M := 60.0                 # his figure is asked for inside this, let go outside DROP_M
const DROP_M := 95.0
const FINE_M := 22.0                  # posed every frame inside this, ten times a second outside
const COIL := 0.86                    # how far into the swing's wind-up the held rear has come
const DIRS: Array[StringName] = [&"right", &"left", &"overhead"]

static var _doc: Dictionary = {}
static var _style: RigStyle = null
static var _warm: CrowdRigFactory = null
static var _tasks: Array[int] = []

var rig: CrowdRig = null
var anim: RigAnimator = null
var fsm: ActionFSM = null
var row: Dictionary = {}
var shown := false
var _parent: Node3D = null
var _got: Array = [null]               # the worker's answer
var _task := -1
var _clip := ""
var _swing := -1
var _accum := 0.0
var _at := Vector3.INF                    # where he stood when he was last posed
var _hands := 1
var line: HandLineT = null               # the chain or rope that hangs from the fists (`line` in the row)
var _act_s := 0.0                         # seconds in the clip he is in


static func rows() -> Dictionary:
	if _doc.is_empty():
		var v: Variant = DataRoot.load_json(REL)
		_doc = (v as Dictionary).get("species", {}) if v is Dictionary else {}
	return _doc


## The clips a dead one of this look may still show instead of falling (as `ends` in a creature's own file).
static func ends(species: String, look: String) -> Array:
	return ((rows().get(species, {}) as Dictionary).get(look, {}) as Dictionary).get("ends", []) as Array


## An act of his own (PersonActs) he is in now, [clip, phase], or [] for what the bestiary has him do: what his hall has him show
## (`rec.show`, LordEvent._show), or a stroke that is one (`tell`), from its sign through its blow to its end. `windup` its sign, s.
const ACT_ENDS_S := 0.75
static func act_of(rec: Dictionary, now: float, windup: float) -> Array:
	var sh := rec.get("show", {}) as Dictionary
	var clip := String(sh.get("clip", ""))
	if PersonActs.has(clip) and (bool(rec.get("alive", true)) or bool(sh.get("dead", false))):
		var t := now - float(sh.get("from", now))
		var s := float(sh.get("s", 0.0))
		return [clip, clampf(t / s, 0.0, 1.0) if s > 0.0 else 0.5 * clampf(t / 0.4, 0.0, 1.0)]      # held: in its middle
	clip = String(rec.get("tell", ""))
	if not bool(rec.get("alive", true)) or not PersonActs.has(clip):
		return []
	var hold := float(rec.get("hold_t", 0.0))
	if hold > 0.0:
		rec["act_struck"] = now + hold
		return [clip, PersonActs.LANDS * clampf(1.0 - hold / maxf(windup, 0.05), 0.0, 1.0)]
	var since := now - float(rec.get("act_struck", -INF))
	if since > ACT_ENDS_S or String(rec.get("reel_kind", "")) == "staggered" and float(rec.get("reel_t", 0.0)) > 0.0:
		return []
	return [clip, lerpf(PersonActs.LANDS, 1.0, clampf(since / ACT_ENDS_S, 0.0, 1.0))]


## Is this species drawn as people here and now?
static func has(species: String) -> bool:
	return FigureModel.usable() and rows().has(species)


## `look`: the coat's name (MonsterLook). Starts nothing until the player is near (tick).
static func make(parent: Node3D, species: String, look: String, uid: int, world_seed: int) -> PersonFoe:
	var r: Dictionary = (rows().get(species, {}) as Dictionary).get(look, {})
	if r.is_empty():
		return null
	var p := PersonFoe.new()
	p.row = r
	p._parent = parent
	# `person.seed` in his row: one certain person, the same wherever he is met; else another in every place
	p._got = [null, int((r.get("person", {}) as Dictionary).get("seed", absi(world_seed * 7919 + uid * 104729 + look.hash()) & 0x3fffffff))]
	return p


## Asks for the figure, takes it, or lets it go, by how far the nearest player is. True: he is to be drawn as a person.
func near(metres: float) -> bool:
	if metres > DROP_M:
		if rig != null:
			_free_rig()
		return false
	if rig == null and metres < BUILD_M:
		if _task < 0:
			if _got[0] == null:
				_ask()
			else:
				_raise()
		elif _done() and _got[0] != null:
			_raise()
	shown = rig != null and metres < (FAR_M if shown else NEAR_M)
	if rig != null and rig.visible != shown:
		rig.visible = shown
	return shown


func _ask() -> void:
	if _style == null:
		_style = ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	warm_up()
	_reap()
	if not _tasks.is_empty():
		return                                        # one at a time: a band is cut over a few frames, not in one
	FigureModel.settle_at_the_end(settle)
	var got := _got
	var r := row
	_task = WorkerThreadPool.add_task(func() -> void: got[0] = _describe(r, int(got[1])), false, "PersonFoe")
	_tasks.append(_task)


## Fills on the main thread what the description code fills lazily.
static func warm_up() -> void:
	if _warm == null:
		_warm = CrowdRigFactory.new(false)


## Whether his worker has ended. Until then its answer is not even looked at; nobody ever waits for it in play.
func _done() -> bool:
	if _tasks.has(_task):
		if not WorkerThreadPool.is_task_completed(_task):
			return false
		WorkerThreadPool.wait_for_task_completion(_task)
		_tasks.erase(_task)
	_task = -1
	return true


## Collects the workers that have ended, whose askers may be gone: the pool wants that.
static func _reap() -> void:
	for i in range(_tasks.size() - 1, -1, -1):
		if WorkerThreadPool.is_task_completed(_tasks[i]):
			WorkerThreadPool.wait_for_task_completion(_tasks[i])
			_tasks.remove_at(i)


## Waits for whoever is still being made (the end of the game, tests).
static func settle() -> void:
	for t: int in _tasks:
		WorkerThreadPool.wait_for_task_completion(t)
	_tasks.clear()


## How many workers are still at somebody (tests).
static func working() -> int:
	_reap()
	return _tasks.size()


## Worker: who he is, what he wears, and his body (`full`: with the near one at once).
static func _describe(r: Dictionary, seed_v: int, full := false) -> Dictionary:
	var who: Dictionary = r.get("person", {})
	var look := NpcAssembler.look_for({
		person_seed = seed_v, lineage_seed = seed_v / 3 + 1, culture = StringName(String(who.get("culture", "hearthfolk"))),
		role = StringName(String(who.get("role", "commoner"))), gear_kit = &"working", wealth = StringName(String(who.get("wealth", "common"))),
		sex = StringName(String(who.get("sex", "m"))), age_band = StringName(String(who.get("age_band", "adult"))),
	}, {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "low"})
	var acc := look.accessories
	for k: StringName in [&"over", &"apron", &"back", &"chest", &"hat", &"veil", &"collar", &"belt_items", &"face_items"]:
		acc.erase(k)                                  # a trade's things are not his
	acc[&"garb"] = &"tunic"
	for k: String in (r.get("acc", {}) as Dictionary):
		var v: Variant = r.acc[k]
		acc[StringName(k)] = StringName(v as String) if v is String else v
	var wear: Dictionary = r.get("wear", {})           # what hangs on him: back (FigureGear._back), belt (a list, _belt_item)
	if wear.has("back"):
		acc[&"back"] = StringName(String(wear["back"]))
	if wear.has("belt"):
		var belt: Array[StringName] = []
		for it: Variant in wear["belt"]:
			belt.append(StringName(String(it)))
		acc[&"belt_items"] = belt
	var face: Dictionary = (look.face.get(&"sculpt", {}) as Dictionary).duplicate()
	face.merge(r.get("sculpt", {}) as Dictionary, true)
	look.face[&"sculpt"] = face
	var desc := NpcAssembler.build_rig_desc(look)
	desc["kit_def"] = r["kit"]
	var m := FigureModel.make(desc, full)
	if is_instance_valid(m):
		desc["figure_model"] = m
		desc["coarse"] = CrowdRig.coarse_of(desc)
	else:
		desc["no_figure"] = true
	return {"desc": desc, "ok": is_instance_valid(m)}


func _raise() -> void:
	var g: Dictionary = _got[0]
	if not bool(g["ok"]) or not is_instance_valid(_parent):
		return
	rig = CrowdRig.from_desc(g["desc"] as Dictionary, RigBake.material(), null)
	rig.name = "Person"
	rig.visible = false
	_parent.add_child(rig)
	_got[0] = null
	fsm = ActionFSM.new(_style)
	anim = RigAnimator.new(_style, fsm)
	anim.leg_k = rig.leg_k
	anim.hips_rest = (rig.rest[&"hips"] as Vector3).y
	anim.on_floor = true
	var arch := String(row["weapon"])
	var tier := String(row["tier"])
	var shield := String(row.get("shield", ""))
	var mv := WeaponLoadoutController.get_moveset_profile(arch, "", shield != "", tier)
	_hands = int(mv.get("hands", 1))
	var fam: StringName = &"heavy" if _hands >= 2 else &"blade"
	fsm.family = fam
	anim.family = fam
	var w := WeaponKit.make_archetype(arch, tier)
	if w != null:
		rig.hold(&"weapon_r", w)
	if shield != "":
		var sh := WeaponKit.make_shield(shield, tier)
		if sh != null:
			rig.hold(&"weapon_l", sh)
			anim.buckler = shield == "buckler"
	elif row.has("off"):
		var off := AiProps.make_prop(StringName(String(row["off"])))
		if off != null:
			rig.hold(&"weapon_l", off)
	if row.get("line", false):
		line = HandLineT.new()
		rig.add_child(line)
	anim.set_weapon_stance(StringName(String(mv.get("stance_id", "blade_1h"))))
	_clip = ""


## This moment of him. `clip`, `phase` as the crowd would play them, `lands` the phase the blow lands at; `swing` counts
## his blows; `from` where a blow on him came from (world direction, may be zero).
func show(xf: Transform3D, clip: String, phase: float, lands: float, dt: float, mps: float, swing: int, from: Vector3, metres: float) -> void:
	rig.transform = xf
	var k := float(row.get("scale", 1.0))
	rig.scale = xf.basis.get_scale() * k
	var told := StringName(clip.trim_suffix("2") if clip != "reassemble" else clip)
	if PersonActs.has(told):                                  # where the act has carried him, posed anew or not
		rig.transform = PersonActs.placed(rig.transform, told, clampf(phase, 0.0, 1.0))
	_accum += dt
	if metres > FINE_M and _accum < 0.1 and clip == _clip:
		return
	var step := minf(_accum, 0.25)
	_accum = 0.0
	var heavy := clip.ends_with("2") or clip.ends_with("_2h")
	var base := clip.trim_suffix("2") if clip != "reassemble" else clip
	var was := _clip
	_clip = clip
	_act_s = _act_s + step if was == clip else 0.0
	anim.speed = mps / maxf(k, 0.1) if base in ["walk", "run", "wades"] else 0.0
	anim.local_vel = _way(xf, step) * anim.speed
	anim.heading = atan2(xf.basis.z.x, xf.basis.z.z)       # he steps round where he stands (RigAnimator._turn_round)
	anim.sprint_blend = 1.0 if base == "run" else 0.0
	anim.sit = &"sit_ground" if base in ["rest", "feed"] else (&"sit" if base == "sits" or base == "gets_up" and phase < 0.18 else &"")
	anim.ready = not (base in ["rest", "feed", "stand", "walk", "sits", "hangs", "pulled_up", "lets_go"] or base == "gets_up" and phase < 0.8) or was in ["rear", "rear2", "strike", "strike2"]
	match base:
		"rear", "strike":
			if swing != _swing or heavy != fsm.heavy:      # (a false stroke turns into the other in the middle of it)
				_swing = swing
				fsm.swing_id += 1
				fsm.dir = &"overhead" if heavy else DIRS[posmod(swing, 2)]
				var want := StringName("%s_%s" % [fsm.family, fsm.dir])
				fsm.clip = want if not _style.clip(want).is_empty() else StringName("%s_right" % fsm.family)
			fsm.heavy = heavy
			anim.telegraph = true
			anim.telegraph_heavy = heavy
			var c := _style.clip(fsm.clip)
			var w := float(c.get("windup", 0.2))
			var act: Array = c.get("active", [w, w + 0.1])
			var hit := lerpf(w, float(act[1]), 0.5)
			var len := float(c.get("length", float(act[1]) + 0.3))
			if base == "rear":
				fsm.clip_t = w * COIL * clampf(phase, 0.0, 1.0)
				fsm.state = ActionFSM.State.WINDUP
			else:
				fsm.clip_t = lerpf(w * COIL, hit, phase / lands) if phase < lands else lerpf(hit, len, (phase - lands) / (1.0 - lands))
				fsm.state = ActionFSM.State.WINDUP if fsm.clip_t < w else (ActionFSM.State.ACTIVE if fsm.clip_t < float(act[1]) else ActionFSM.State.RECOVER)
			fsm.state_t = fsm.clip_t
		"dead":
			if fsm.state != ActionFSM.State.DEAD:
				fsm.state = ActionFSM.State.DEAD
				fsm.clip = &"death"
				fsm.clip_t = 0.0
				var d := (xf.basis.inverse() * from) if from != Vector3.ZERO else Vector3(0, 0, -1)
				anim.begin_death(d, 1.0 if posmod(_swing, 2) == 0 else 0.6)
				FallRoom.turn(anim, rig)
				if was == "":                          # he was dead before he was drawn: he lies there already
					for i in 40:
						anim.evaluate(0.05)
			fsm.clip_t += step
		_:
			if fsm.state == ActionFSM.State.DEAD:
				anim.reset_death()
			fsm.state = ActionFSM.State.IDLE
			fsm.clip = &""
			fsm.heavy = false
			anim.telegraph = false
			if base == "hurt" and was != clip:
				var l := xf.basis.inverse() * from if from != Vector3.ZERO else Vector3(0, 0, -1)
				anim.hit_react(l, 0.8)
	var pose := anim.evaluate(step)
	if PersonActs.has(base):
		var ph := clampf(phase, 0.0, 1.0)
		PersonActs.lay(pose, StringName(base), ph, _act_s)
	rig.set_pose(pose)
	rig.set_thrust_grip(anim.thrust_grip)
	if line != null:
		line.follow(rig, clip, phase)


## The way he goes against his own front: who backs off from somebody steps backwards. Forward where he has not moved.
func _way(xf: Transform3D, s: float) -> Vector3:
	var went := xf.origin - _at
	_at = xf.origin
	went.y = 0.0
	if s <= 0.0 or not went.is_finite() or went.length() > 1.5 or went.length() < 0.15 * s:
		return Vector3.BACK
	return (xf.basis.orthonormalized().inverse() * went).normalized()


## The figure's render layers follow the crowd's (a level's bodies are drawn with the rooms).
func set_layers(bits: int) -> void:
	if rig != null:
		for sk in rig.skins:
			if is_instance_valid(sk):
				sk.layers |= bits


func _free_rig() -> void:
	if rig != null and is_instance_valid(rig):
		rig.queue_free()
	rig = null
	line = null
	anim = null
	fsm = null
	shown = false


## The bestiary goes: nothing of him is left. A worker still at him is let go, not waited for (a body takes 50 to 200 ms):
## his answer falls into an array nobody holds any more, and the task is collected when the next one asks (_reap).
func free_all() -> void:
	_task = -1
	_got = [null, _got[1]]
	if rig != null and is_instance_valid(rig):
		rig.free()
	rig = null
	line = null
	shown = false
