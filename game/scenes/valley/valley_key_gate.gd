class_name ValleyKeyGate
extends RefCounted
## Cloud Z: one press of the interact key, one owner. LivingValley.interact_candidates() is the one list the key
## and the HUD prompt use, but several systems read the key in their own _unhandled_input (the war band's muster,
## the siege lines, the sellswords' captain, the muster field, lane N's family, homestead, boats and horses). They
## run before the valley's own handler (children first) and took the key whenever the player was in their reach,
## even with something of the valley's nearer and in view (the drill-master at the muster post, the ferry at the
## boat post, Hilda at the Flagon's dice table: test_z_belorgard_fit FIT6).
##
## A system that reads the key itself asks `yields(host, my_distance_m)` first: true when the valley's own pick
## (what its interact key would use now) is nearer to the player than this system's thing, so the press and the
## prompt go to the valley. The pick is worked out once per frame and shared (it is the whole candidate list).
## MULTIPLAYER_READY: the host's local player only, as every caller already is.

const META := &"z_key_gate_pick"

## Tests only (test_z_belorgard_fit FIT7, the planted fault): true turns the gate off, as before cloud Z.
static var planted_off := false


# ------------------------------------------------------------------ in a fight
## One rule for every fight (lead: "Talk to Ser Aldric" stood on the screen all through the bout with him, a dart plate and a
## brazier all through the Warden's): while it runs the world offers nothing to use, in no words, and the key uses nothing;
## the moment it is over everything is offered again. What belongs to the fight stays: a boss's other answers, what lies at
## his feet, what is an answer to these very foes (`in_fight`: the torch against what walks by night), and outside a bout every door, gate, gate's lever, stair and mouth (a door must never look locked because a wolf
## is near), his horse and his boat.
const FIGHT_M := 6.0                      # a foe awake to him this near (a boss: BOSS_M) is a fight
const BOSS_M := 16.0
const FIGHT_KEEPS: Array[String] = ["horses", "boats"]
const FIGHT_WAYS: Array[String] = ["flagon_door", "dungeon_mouth"]
const FIGHT_FEET := "gear_heap"
const FIGHT_META := &"z_key_gate_fight"
## Tests only (test_fight_prompts, the planted fault): the world offers its things in a fight as well, as it did.
static var planted_fight_talks := false


## The fight he is in: &"bout", &"boss", &"foes" or &"" (none). Worked out once a frame.
static func fight_on(host: Object) -> StringName:
	var _qt := ValleyLife.QB()
	var _qr: StringName = fight_on_q78(host)
	ValleyLife.QE("valley_key_gate.fight_on", _qt)
	return _qr


static func fight_on_q78(host: Object) -> StringName:
	if planted_fight_talks or host == null or not is_instance_valid(host):
		return &""
	var frame := Engine.get_process_frames()
	var c: Variant = host.get_meta(FIGHT_META, null) if host.has_meta(FIGHT_META) else null
	if c is Array and int((c as Array)[0]) == frame and frame > 0:
		return (c as Array)[1]
	var f := _fight_now(host)
	host.set_meta(FIGHT_META, [frame, f])
	return f


static func _fight_now(host: Object) -> StringName:
	var _qt := ValleyLife.QB()
	var _qr: StringName = _fight_now_q78(host)
	ValleyLife.QE("valley_key_gate._fight_now", _qt)
	return _qr


static func _fight_now_q78(host: Object) -> StringName:
	var ce := host.get(&"combat_encounters") as ValleyCombatEncounters
	if ce != null and is_instance_valid(ce) and ce.bout_on():
		return &"bout"
	if host is LivingValley and ValleyCaptive.holds(host as Node):
		return &""                              # tied to their post he fights nobody, and the rope is all there is to try (cloud X)
	var a := host.get(&"player_actor") as Node3D
	var pc := host.get(&"player_ctrl") as PlayerController
	if a == null or not a.is_inside_tree() or pc == null or not is_instance_valid(pc) or pc.lock == null:
		return &""
	var out := &""
	for r: Dictionary in pc.lock.candidates(a.get_tree()):
		if not bool(r.get("valid", false)) or not bool(r.get("aggro", false)) or not bool(r.get("hostile", true)):
			continue
		var p: Vector3 = r.get("feet", r.get("pos", r["point"]))
		var d := p.distance_to(a.global_position)
		if bool(r.get("boss", false)) and d <= BOSS_M:
			return &"boss"
		if d <= FIGHT_M and out == &"" and int(r.get("target_slot", 0)) >= 0 and not _walled_off(a, r["point"]):
			out = &"foes"
	return out


## A wall stands between them: someone awake in the next room is no fight yet, and the player could not know why the key is dead.
static func _walled_off(a: Node3D, p: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _walled_off_q78(a, p)
	ValleyLife.QE("valley_key_gate._walled_off", _qt)
	return _qr


static func _walled_off_q78(a: Node3D, p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a.global_position + Vector3.UP * 1.4, p, 1)
	if a is CollisionObject3D:
		q.exclude = [(a as CollisionObject3D).get_rid()]
	var hit := a.get_world_3d().direct_space_state.intersect_ray(q)
	return not hit.is_empty() and (hit["position"] as Vector3).distance_to(p) > 0.8


## May `t` (an InteractPick candidate) be used in the fight he is in?
static func fight_keeps(host: Object, t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = fight_keeps_q78(host, t)
	ValleyLife.QE("valley_key_gate.fight_keeps", _qt)
	return _qr


static func fight_keeps_q78(host: Object, t: Dictionary) -> bool:
	var f := fight_on(host)
	var kind := String(t.get("kind", ""))
	return f == &"" or kind == FIGHT_FEET or (f != &"bout" and bool(t.get("in_fight", false))) or (f != &"bout" and kind in FIGHT_WAYS)


## Below ground: may mission point `id` ({kind, ..}) be used in a fight? Doors and their locks, and what works a gate.
static func fight_keeps_point(id: String, mp: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = fight_keeps_point_q78(id, mp)
	ValleyLife.QE("valley_key_gate.fight_keeps_point", _qt)
	return _qr


static func fight_keeps_point_q78(id: String, mp: Dictionary) -> bool:
	var what := id.get_slice(":", 0)
	return what in ["lock", "oneway"] or what == "key" and String(mp.get("kind", "key")) != "key"


## The valley's pick this frame ({} when nothing), cached on the host for the frame.
static func valley_pick(host: Object) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = valley_pick_q78(host)
	ValleyLife.QE("valley_key_gate.valley_pick", _qt)
	return _qr


static func valley_pick_q78(host: Object) -> Dictionary:
	if host == null or not is_instance_valid(host) or not host.has_method(&"interact_target"):
		return {}
	var frame := Engine.get_process_frames()
	var a: Node3D = host.get(&"player_actor") as Node3D
	var at: Vector3 = a.global_position if a != null else Vector3.ZERO
	var yaw: float = float(a.get(&"face_yaw")) if a != null else 0.0
	var c: Variant = host.get_meta(META, null) if host.has_meta(META) else null
	if c is Array and int((c as Array)[0]) == frame and (c as Array)[2] == at and float((c as Array)[3]) == yaw:
		return (c as Array)[1]
	var t: Dictionary = host.call(&"interact_target")
	host.set_meta(META, [frame, t, at, yaw])
	return t


## The flat distance from the host's player to the valley's pick (INF when there is none).
static func pick_distance(host: Object) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = pick_distance_q78(host)
	ValleyLife.QE("valley_key_gate.pick_distance", _qt)
	return _qr


static func pick_distance_q78(host: Object) -> float:
	var t := valley_pick(host)
	if t.is_empty() or float(t.get("bias_deg", 0.0)) <= -InteractPick.PRIORITY_DEG:
		return INF     # nothing, or a last resort (a drink where one wades, a shut stall): whatever else answers goes first
	var a: Node3D = host.get(&"player_actor") as Node3D
	if a == null or not (t.get("pos", null) is Vector3):
		return INF
	var p: Vector3 = t["pos"]
	return Vector2(a.global_position.x - p.x, a.global_position.z - p.z).length()


## True when the valley's own pick is nearer than `my_distance_m`: leave the key and the prompt to it.
## `system` is the asker's name for the first hour's pacing (ValleyFirstHour.may_meet): while a new system may not come
## up yet it yields too. Ask only when the player is in reach of it: not yielding is what counts as having met it.
## `of_the_fight`: this thing belongs to a fight (the siege lines, with foes about by their nature): only a bout silences it.
static func yields(host: Object, my_distance_m: float, system := "", of_the_fight := false) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = yields_q78(host, my_distance_m, system, of_the_fight)
	ValleyLife.QE("valley_key_gate.yields", _qt)
	return _qr


static func yields_q78(host: Object, my_distance_m: float, system := "", of_the_fight := false) -> bool:
	if planted_off:
		return false
	if not ThemeTown.offers("key:" + system):
		return true                  # B5: the active theme's town does not offer this system
	var fight := fight_on(host)
	if fight != &"" and (fight == &"bout" or not of_the_fight and system not in FIGHT_KEEPS):
		return true                               # nobody's words and nobody's key, until it is over
	if pick_distance(host) < my_distance_m:
		return true
	var fh := (host as Node).get_node_or_null(ValleyFirstHour.NODE_NAME) as ValleyFirstHour if host is Node else null
	if fh == null or system == "":
		return false
	if not fh.may_meet(system):
		return true
	fh.meet(system)
	return false


# ------------------------------------------------------------------ the words of the systems that read the key

## The one way those systems put their words on the HUD, called every frame from their own look (QA audit 2 #13: they
## used to look five times a second, so for a few frames E acted under no words, or the words of the spot just left
## stood over nothing). `txt` is what the key would do now ("" for nothing), `last` the words this system put up last,
## `owned` whether they are still its own. Returns the new `owned`. Words another system has put up meanwhile are left
## alone, and nothing is drawn again while nothing changed.
static func put_words(host: Object, txt: String, last: String, owned: bool) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = put_words_q78(host, txt, last, owned)
	ValleyLife.QE("valley_key_gate.put_words", _qt)
	return _qr


static func put_words_q78(host: Object, txt: String, last: String, owned: bool) -> bool:
	var h: Variant = host.get(&"hud") if host != null else null
	if h == null or not is_instance_valid(h) or not (h as Object).has_method(&"show_prompt"):
		return owned
	var o := h as Object
	var up := String(o.call(&"prompt_text")) if o.has_method(&"prompt_text") else ""
	var manual := bool(o.call(&"prompt_is_manual")) if o.has_method(&"prompt_is_manual") else owned
	if txt != "":
		if up != txt or not manual:
			o.call(&"show_prompt", txt)
		return true
	if owned and manual and (up == last or up == ""):
		o.call(&"clear_prompt")
	return false
