class_name CombatFeelHooks
extends RefCounted
## P3 combat-feel: the thin adapter between the fight and how it feels. The live game (living_valley.gd) calls
## the entry points below at the moments a blow is decided; each asks CombatImpactFeel (data/combat/impact_feel.json)
## for numbers and applies them to the host's hit-stop clock, the player's camera (kick, shake, FOV punch), the
## feedback VFX, the SoundBank (layered whoosh and impact) and the target bar (a word, not a number).
##
## Entry points (the hook table in docs/prod/combat-feel/README.md; P2's rig hooks repoint to these):
##   on_swing_start(archetype, heavy, at)      the hero's blow leaves (P2 "strike frame")    -> whoosh layers
##   riposte_context(row)                      before the hero's blow resolves: is it a riposte?
##   on_player_hit(hit_info, ctx)              the hero's blow is resolved (P2 "contact")      -> everything
##   on_enemy_windup(row) / on_enemy_strike(row)  an enemy's wind-up starts / its blow leaves    -> tell, whoosh
##   on_enemy_blow(event_info)                 an enemy's blow on the hero is resolved (hit, block, guard break, parry)
##   tick(dt, rows)                            every combat frame: openings, knockback slides
## Per player slot: one hooks object per local player (the host owns it); no singletons, no RNG.

const MAX_LOG := 512

var host: Node = null                 # LivingValley (duck-typed: player_actor, player_ctrl, combat_feedback_vfx, audio_bridge, hud, aim_hud, _hitstop_t)
var slot := 0
var log: Array[Dictionary] = []       # every resolved event with its feel (the fight-log tool reads it)
var clock := 0.0
var enabled := true

var _openings: Dictionary = {}        # target id -> {t0, total}
var _knocks: Array[Dictionary] = []   # {id, dir, left, speed}
var _prev_state: Dictionary = {}      # target id -> last state seen (wind-up and strike edges)
var _riposte_until := 0.0             # clock time the hero's parry riposte window closes
var _riposte_on := ""                 # whom the parry opened (the window is for that attacker only)
## cloud SK: the length of the last parry's riposte window (the rule's, plus the tree's riposte_window_add_s).
var last_riposte_window_s := 0.0
var _anim_ids: Dictionary = {}        # target id -> true once its body's P2 `anim_event` drives the tell and whoosh
var _rows_by_id: Dictionary = {}      # target id -> the last candidate row (for anim_event lookups)


func bind(p_host: Node, p_slot: int) -> CombatFeelHooks:
	host = p_host
	slot = p_slot
	return self


func _prop(n: String) -> Variant:
	return host.get(n) if host != null and is_instance_valid(host) else null


func reduced_motion() -> bool:
	var pc: Variant = _prop("player_ctrl")
	return pc != null and is_instance_valid(pc) and bool(pc.get("motion_reduction"))


## gameplay.gore of this player: "off", "low" or "full" (what each shows: data/combat/gore.json).
func gore_level() -> String:
	var ps := _prop("prefs_store") as ClientPrefsStore
	var g := String(ps.get_pref(slot, "gameplay.gore")) if ps != null else "low"
	RigActor.gore = g if g in ["off", "low", "full"] else "low"
	return RigActor.gore


func _hit_stop_scale() -> float:
	var pa: Variant = _prop("player_actor")
	if pa != null and is_instance_valid(pa):
		var cfg: Variant = pa.get("config")
		if cfg is Dictionary:
			return float((cfg as Dictionary).get("combat.hit_stop", 1.0))
	return 1.0


func _note(row: Dictionary) -> void:
	row["t"] = snappedf(clock, 0.001)
	log.append(row)
	if log.size() > MAX_LOG:
		log.remove_at(0)


# ---------------------------------------------------------------------------------------------- the hero's blow

## The hero's swing leaves: the whoosh for its weight (P2: wind-up end / strike frame).
func on_swing_start(archetype: String, heavy: bool, at: Vector3, weapon_id := "") -> Array:
	var weight := CombatImpactFeel.archetype_weight(archetype, weapon_id)
	var layers := CombatImpactFeel.whoosh(weight, heavy)
	_play(layers, at)
	_note({"ev": "swing", "archetype": archetype, "heavy": heavy, "weight": weight, "audio": _cues(layers)})
	return layers


## Before the hero's blow on `row` (a lock-on candidate) resolves: is it a riposte, and by how much does it hit?
## A riposte is a blow on an enemy that is reeling (staggered: parried, guard broken or poise broken), or any blow
## inside the hero's own parry riposte window.
func riposte_context(row: Dictionary) -> Dictionary:
	var rule := CombatImpactFeel.riposte_rule()
	var reeling := String(row.get("state", "")) == "staggered" and bool(rule.get("on_staggered_target", true))
	var parry_window := clock < _riposte_until and String(row.get("id", "")) == _riposte_on
	var on := not row.is_empty() and (reeling or parry_window)
	return {
		"riposte": on,
		"reeling": reeling,
		"damage_mult": float(rule.get("damage_mult", 1.75)) if on else 1.0,
		"poise_mult": float(rule.get("poise_mult", 2.0)) if on else 1.0,
	}


## The hero's blow is resolved (`hit_info` from apply_player_melee_hit / register_projectile_hit, the combat_hit
## signal). Returns the resolved feel. `ctx`: {archetype, heavy, riposte, dir}.
func on_player_hit(hit_info: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	if not enabled or not bool(hit_info.get("hit", true)):
		return {}
	var source := String(hit_info.get("source", "melee"))
	var arch := String(ctx.get("archetype", "recurve_bow" if source == "arrow" else ("spell_staff" if source == "spell_bolt" else "arming_sword")))
	var kind := "hit_dealt"
	if bool(hit_info.get("guard_broken", false)):
		kind = "guard_break_dealt"
	elif bool(hit_info.get("blocked", false)):
		kind = "blocked_by_enemy"
	var max_hp := maxf(1.0, float(hit_info.get("max_hp", 100.0)))
	var ev := {
		"kind": kind,
		"weight": CombatImpactFeel.archetype_weight(arch, String(ctx.get("weapon_id", ""))),
		"heavy": bool(ctx.get("heavy", false)),
		"riposte": bool(ctx.get("riposte", false)) and kind == "hit_dealt",
		"kill": bool(hit_info.get("defeated", false)) or bool(hit_info.get("spar_yielded", false)),
		"crit": bool(hit_info.get("is_headshot", false)),
		"staggered": bool(hit_info.get("staggered", false)),
		"material": String(hit_info.get("impact_material", "flesh")),
		"foe": String(hit_info.get("target_kind", "")) + " " + String(hit_info.get("target_id", "")),
		"damage_frac": float(hit_info.get("damage", 0.0)) / max_hp,
		"reduced_motion": reduced_motion(),
		"hit_stop_scale": _hit_stop_scale(),
	}
	var feel := CombatImpactFeel.resolve(ev)
	var vfx_doc: Dictionary = CombatImpactFeel.doc().get("vfx", {})
	var wid := String(ctx.get("weapon_id", ""))
	var metal := source != "spell_bolt" and not arch in (vfx_doc.get("not_metal", []) as Array) and not wid in (vfx_doc.get("not_metal", []) as Array)
	if not metal and String((feel.vfx as Dictionary).get("class", "")) == "sparks":
		(feel.vfx as Dictionary)["class"] = "dust"
	var edge := metal and source == "melee" and not arch in (vfx_doc.get("no_edge", []) as Array) and not wid in (vfx_doc.get("no_edge", []) as Array)
	var tid := String(hit_info.get("target_id", ""))
	var at: Vector3 = hit_info.get("spark_pos", Vector3.ZERO)
	var dir: Vector3 = ctx.get("dir", hit_info.get("hit_dir", Vector3.FORWARD))
	dir.y = 0.0
	dir = dir.normalized() if dir.length_squared() > 1e-6 else Vector3.FORWARD
	_apply_hitstop(float(feel.hitstop_s))
	# The view rides the hero's blow: up a little, and toward the side the swing travels.
	var yaw_sign := float(ctx.get("swing_side", 0.0))
	_apply_camera(float(feel.kick_deg), float(feel.kick_deg) * 0.45 * yaw_sign, float(feel.shake), float(feel.fov_punch))
	_spawn_vfx(feel, at, tid, ctx.get("swing_dir", Vector3.UP * 0.5 - dir) as Vector3, dir)      # (an arrow, a bolt: back the way it came)
	if edge and in_the_dark():
		_glint(vfx_doc.get("glint", {}) as Dictionary)
	_play(feel.audio, at)
	if float(feel.knock_m) > 0.0 and tid != "" and not bool(ev.kill):
		_knock(tid, dir, float(feel.knock_m))
	if bool(ev.riposte):
		_riposte_until = 0.0
		_cut_stagger(tid)
	elif bool(ev.staggered) and kind != "blocked_by_enemy":
		var rule := CombatImpactFeel.stagger_rule()
		_open(tid, float(rule.get("guard_break_s" if kind == "guard_break_dealt" else "poise_break_s", 1.1)))
	_show_word(String(hit_info.get("target_name", "")), float(hit_info.get("hp", 0.0)) / max_hp, String(feel.word))
	_note({"ev": "player_hit", "target": tid, "kind": kind, "weight": ev.weight, "heavy": ev.heavy, "riposte": ev.riposte,
		"kill": ev.kill, "staggered": ev.staggered, "material": ev.material, "damage": float(hit_info.get("damage", 0.0)),
		"hp": float(hit_info.get("hp", 0.0)), "hitstop_ms": roundi(float(feel.hitstop_s) * 1000.0), "kick_deg": feel.kick_deg,
		"shake": feel.shake, "fov_punch": feel.fov_punch, "knock_m": feel.knock_m, "vfx": (feel.vfx as Dictionary).get("class", ""),
		"burst": float((feel.vfx as Dictionary).get("burst", 1.0)),
		"audio": _cues(feel.audio), "word": feel.word})
	return feel


# ---------------------------------------------------------------------------------------------- the enemy's blow

## An enemy's wind-up starts: its tell (sound) for the attack it is about to make.
func on_enemy_windup(row: Dictionary) -> void:
	var at: Vector3 = row.get("feet", row.get("pos", Vector3.ZERO))
	var heavy := bool(row.get("heavy", false))
	var tell := _tell_for(row)
	_play(tell, at)
	_note({"ev": "enemy_windup", "id": String(row.get("id", "")), "heavy": heavy, "windup_s": float(row.get("windup_sec", 0.0)),
		"audio": _cues(tell)})


## An enemy's blow leaves (wind-up over): its whoosh.
func on_enemy_strike(row: Dictionary) -> void:
	var at: Vector3 = row.get("feet", row.get("pos", Vector3.ZERO))
	var weight := CombatImpactFeel.enemy_weight(String(row.get("id", row.get("kind", ""))))
	var layers := CombatImpactFeel.whoosh(weight, bool(row.get("heavy", false)))
	_play(layers, at)
	_note({"ev": "enemy_strike", "id": String(row.get("id", "")), "weight": weight})


## An enemy's blow on the hero is resolved (`event_info` from enemy_attack_resolved / parry_triggered).
## `at` is where the host wants the sparks (on the hero's guard side).
func on_enemy_blow(event_info: Dictionary, at: Vector3, shield_material := "metal") -> Dictionary:
	if not enabled:
		return {}
	var res := String(event_info.get("result", ""))
	var kind := ""
	match res:
		"hit", "downed", "killed":
			kind = "hit_taken"
		"blocked":
			kind = "player_blocked"
		"guard_broken", "guard_break":
			kind = "player_guard_broken"
		"parry", "parried":
			kind = "parry"
	if kind == "":
		return {}
	var attacker := String(event_info.get("attacker_id", ""))
	var weight := CombatImpactFeel.enemy_weight(attacker if attacker != "" else String(event_info.get("species", "")))
	var counter := kind == "hit_taken" and bool(event_info.get("counter", false))   # caught mid-swing
	var ev := {
		"kind": kind, "weight": weight,
		"heavy": counter or String(event_info.get("attack_id", "")) in ["overhead_chop"],
		"material": shield_material if kind != "hit_taken" else "leather",
		"reduced_motion": reduced_motion(), "hit_stop_scale": _hit_stop_scale(),
	}
	var feel := CombatImpactFeel.resolve(ev)
	_apply_hitstop(float(feel.hitstop_s))
	_apply_camera(float(feel.kick_deg), 0.0, float(feel.shake), float(feel.fov_punch))
	var vfx: Variant = _prop("combat_feedback_vfx")
	var vfx_ok := vfx != null and is_instance_valid(vfx)
	if kind == "parry":
		var rule := CombatImpactFeel.riposte_rule()
		# cloud SK: <family>.riposte_window_add_s (the weapon in hand's tree) holds the door open longer.
		var sk_add := SkWeaponFx.fx(host, slot, ".riposte_window_add_s")
		last_riposte_window_s = float(rule.get("riposte_window_s", 1.25)) + sk_add
		_riposte_until = clock + last_riposte_window_s
		_riposte_on = attacker
		_open(attacker, float(rule.get("opening_s", 1.25)) + sk_add)
		if vfx_ok:
			var vd: Dictionary = CombatImpactFeel.doc().get("vfx", {})
			var rr: Dictionary = vd.get("riposte_ring", {})
			vfx.call("spawn_ring", at, float(rr.get("radius_m", 0.5)), Color.html(String(rr.get("color", "#ffe7a8"))),
				int(rr.get("cubes", 8)), float(rr.get("life_s", 0.35)), "parry:" + attacker)
		_show_word(String(event_info.get("attacker_name", "")), -1.0, String(feel.word))
	elif kind == "hit_taken" and vfx_ok:
		var cls := "dust"
		vfx.call("spawn_impact", at, _toward_camera(at), cls, CombatImpactFeel.splinters(cls, "low"),
			float((feel.vfx as Dictionary).get("scale", 1.0)), Vector3.ZERO, attacker)
	if counter:
		_show_word(String(event_info.get("attacker_name", "")), -1.0,
			String((CombatImpactFeel.doc().get("words", {}) as Dictionary).get("counter", "Caught mid-swing!")))
	_play(feel.audio, at)
	_note({"ev": "enemy_blow", "attacker": attacker, "result": res, "kind": kind, "weight": weight, "counter": counter,
		"damage": float(event_info.get("damage_applied", event_info.get("damage", 0.0))),
		"hitstop_ms": roundi(float(feel.hitstop_s) * 1000.0), "kick_deg": feel.kick_deg, "shake": feel.shake,
		"fov_punch": feel.fov_punch, "audio": _cues(feel.audio)})
	return feel


# ---------------------------------------------------------------------------------------------- every frame

## Every combat frame with the host's lock-on rows: wind-up and strike edges, the opening markers over reeling
## enemies, and the knockback slides. `frozen` is the hit-stop (nothing slides while the frame is held).
func tick(dt: float, rows: Array, frozen := false) -> void:
	clock += dt
	var vfx: Variant = _prop("combat_feedback_vfx")
	var vfx_ok := vfx != null and is_instance_valid(vfx)
	var seen: Dictionary = {}
	for r_v: Variant in rows:
		if not (r_v is Dictionary):
			continue
		var r: Dictionary = r_v
		var id := String(r.get("id", ""))
		if id == "" or not bool(r.get("valid", false)):
			continue
		seen[id] = true
		_rows_by_id[id] = r
		if not _anim_ids.has(id):
			_bind_anim(r, id)
		var st := String(r.get("state", ""))
		var was := String(_prev_state.get(id, ""))
		if st != was and bool(r.get("hostile", true)):
			# The tell and the whoosh come from P2's rig timing hooks when the body has them; the state edges stand in.
			if st == "windup" and not _anim_ids.has(id):
				on_enemy_windup(r)
			elif st == "active" and was == "windup" and not _anim_ids.has(id):
				on_enemy_strike(r)
			elif st == "staggered" and not _openings.has(id):
				_open(id, maxf(float(r.get("stagger_t", 0.0)), 0.6))
		_prev_state[id] = st
		if _openings.has(id):
			var o: Dictionary = _openings[id]
			var left := float(o.total) - (clock - float(o.t0))
			if st != "staggered" and clock - float(o.t0) > 0.1:
				left = 0.0
			if left <= 0.0:
				_openings.erase(id)
			elif vfx_ok:
				var feet: Vector3 = r.get("feet", r.get("pos", Vector3.ZERO))
				vfx.call("set_opening", id, feet, float(r.get("height", 1.6)), left / maxf(float(o.total), 0.01))
	for id_v: Variant in _openings.keys():
		if not seen.has(id_v):
			_openings.erase(id_v)
	if not frozen:
		_step_knocks(dt)


## P2 combat-anim: a RigActor emits `anim_event(kind, info)` (windup_start, strike, follow_through, ...;
## docs/prod/combat-anim/README.md). When an enemy's body has it, its wind-up tell and strike whoosh are timed by the
## rig instead of by the candidate state edges.
func _bind_anim(r: Dictionary, id: String) -> void:
	var n: Variant = r.get("node", null)
	if not (n is Object) or not is_instance_valid(n) or not (n as Object).has_signal(&"anim_event"):
		return
	var cb := _on_anim_event.bind(id)
	if not (n as Object).is_connected(&"anim_event", cb):
		(n as Object).connect(&"anim_event", cb)
	_anim_ids[id] = true


func _on_anim_event(kind: StringName, _info: Dictionary, id: String) -> void:
	var r: Dictionary = _rows_by_id.get(id, {})
	if r.is_empty() or not bool(r.get("hostile", true)):
		return
	match kind:
		&"windup_start":
			on_enemy_windup(r)
		&"strike":
			on_enemy_strike(r)


func has_opening(id: String) -> bool:
	return _openings.has(id)


func riposte_window_open() -> bool:
	return clock < _riposte_until


# ---------------------------------------------------------------------------------------------- helpers

func _apply_hitstop(s: float) -> void:
	if s <= 0.0 or host == null or not is_instance_valid(host):
		return
	var cur := float(host.get("_hitstop_t"))
	var hs := maxf(cur, s)
	host.set("_hitstop_t", hs)
	var pa: Variant = _prop("player_actor")
	if pa != null and is_instance_valid(pa):
		var fsm: Variant = pa.get("fsm")
		if fsm != null:
			fsm.set("hitstop", maxf(float(fsm.get("hitstop")), hs))


func _apply_camera(kick_deg: float, yaw_deg: float, shake: float, fov_punch: float) -> void:
	var pc: Variant = _prop("player_ctrl")
	if pc == null or not is_instance_valid(pc):
		return
	if absf(kick_deg) > 0.0 or absf(yaw_deg) > 0.0:
		if pc.has_method(&"add_kick"):
			pc.call(&"add_kick", kick_deg, yaw_deg)
	if shake > 0.0:
		pc.call(&"add_shake", shake)
	if fov_punch > 0.0 and pc.has_method(&"add_fov_punch"):
		pc.call(&"add_fov_punch", fov_punch)


func _spawn_vfx(feel: Dictionary, at: Vector3, tid: String, swing_dir: Vector3, knock_dir: Vector3) -> void:
	var vfx: Variant = _prop("combat_feedback_vfx")
	if vfx == null or not is_instance_valid(vfx):
		return
	var v: Dictionary = feel.vfx
	var vd: Dictionary = CombatImpactFeel.doc().get("vfx", {})
	var cls := String(v.get("class", "flash"))
	var src := "player:" + tid
	if String(feel.get("kind", "")) == "blocked_by_enemy":
		vfx.call("spawn_block_spark", at, _toward_camera(at), cls == "chips", src)
		return
	var sd := swing_dir
	if sd.length_squared() < 1e-6:
		sd = Vector3.RIGHT
	var gore := gore_level()
	var spec := CombatImpactFeel.splinters(cls, gore)
	if cls == "spray" and gore == "off":
		cls = "dust"                       # bloodless: a scuff of cloth
	var row: Dictionary = _rows_by_id.get(tid, {})
	var feet: Vector3 = row.get("feet", row.get("pos", at - Vector3(0.0, 1.0, 0.0)))
	vfx.call("spawn_impact", at, _toward_camera(at), cls, spec, float(v.get("scale", 1.0)), sd, src, feet.y)
	if float(v.get("burst", 1.0)) > 1.0:
		vfx.call("spawn_heavy_burst", at, _toward_camera(at), cls, spec, float(v.get("burst", 1.0)), sd, src, feet.y)
	var hd: Dictionary = vd.get("heel_dust", {})
	if float(feel.get("knock_m", 0.0)) >= float(hd.get("min_knock_m", INF)):
		vfx.call("spawn_heel_dust", feet, knock_dir, hd, src)
	if String(feel.get("kind", "")) != "blocked_by_enemy":
		var target_node := _target_node(tid)
		var body: Variant = target_node.get(&"anim") if target_node != null else null
		if body is RigAnimator:
			# A person shows the blow with his body: he turns with the blade, and nothing brightens on his face.
			var inv := (target_node as Node3D).global_transform.basis.inverse()
			(body as RigAnimator).hit_turn(inv * sd, inv * knock_dir, 1.1 if float(v.get("burst", 1.0)) > 1.0 else 0.7)
		elif target_node != null:
			vfx.call("flash_target", target_node, 0.12 if String(feel.get("word", "")) == "Riposte!" else 0.07)


## Under the ground, or by night.
func in_the_dark() -> bool:
	if host == null or not is_instance_valid(host):
		return false
	if _prop("_in_dungeon") == true:
		return true
	var rig: Variant = _prop("atmosphere_rig")
	if rig == null or not is_instance_valid(rig) or not (rig as Object).has_method(&"get_hour"):
		return false
	var g: Dictionary = (CombatImpactFeel.doc().get("vfx", {}) as Dictionary).get("glint", {})
	var h := float((rig as Object).call(&"get_hour"))
	return h >= float(g.get("from_hour", 20.0)) or h < float(g.get("to_hour", 6.0))


func _glint(spec: Dictionary) -> void:
	var vfx: Variant = _prop("combat_feedback_vfx")
	var a: Variant = _prop("player_actor")
	if vfx == null or not is_instance_valid(vfx) or not (a is RigActor) or not is_instance_valid(a):
		return
	var seg := (a as RigActor).weapon_segment()
	vfx.call("spawn_glint", seg[0], seg[1], spec)


func _target_node(tid: String) -> Node:
	if tid == "" or host == null:
		return null
	var foes: Variant = host.call(&"_melee_foes") if host.has_method(&"_melee_foes") else null
	if foes == null:
		return null
	for row_v: Variant in foes.call(&"get_lock_on_candidates", slot, false):
		if row_v is Dictionary and String((row_v as Dictionary).get("id", "")) == tid:
			var tn: Variant = (row_v as Dictionary).get("node", null)
			return tn as Node if tn is Node and is_instance_valid(tn) else null
	return null


func _toward_camera(at: Vector3) -> Vector3:
	if host != null and host.has_method(&"_toward_camera"):
		return host.call(&"_toward_camera", at)
	return Vector3.UP


func _play(layers: Array, at: Vector3) -> void:
	var ab: Variant = _prop("audio_bridge")
	if ab == null or not is_instance_valid(ab) or layers.is_empty() or not ab.has_method(&"play_layer"):
		return
	var was_m := AudioServer.is_bus_mute(0)
	for l_v: Variant in layers:
		var l: Dictionary = l_v
		ab.call(&"play_layer", StringName(String(l.get("cue", ""))), at, slot, float(l.get("pitch", 1.0)), float(l.get("vol_db", 0.0)))
	if was_m or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)


static func _cues(layers: Array) -> String:
	var out := PackedStringArray()
	for l_v: Variant in layers:
		out.append(String((l_v as Dictionary).get("cue", "")))
	return "+".join(out)


func _tell_for(row: Dictionary) -> Array:
	var tells: Dictionary = (CombatImpactFeel.doc().get("audio", {}) as Dictionary).get("telegraph_tell", {})
	var key := "heavy" if bool(row.get("heavy", false)) else "light"
	var out := CombatImpactFeel._layers(tells.get(key, []))
	var by_kind: Dictionary = tells.get("by_kind", {})
	var kind := String(row.get("kind", ""))
	if by_kind.has(kind) and not out.is_empty():
		(out[0] as Dictionary)["cue"] = String(by_kind[kind])
		(out[0] as Dictionary)["pitch"] = 0.85 if key == "heavy" else 1.0
	return out


func _show_word(target_name: String, hp_ratio: float, word: String) -> void:
	var hud: Variant = _prop("hud")
	if hud == null or not is_instance_valid(hud) or word == "":
		return
	var aim: Variant = _prop("aim_hud")
	var pc: Variant = _prop("player_ctrl")
	var locked := pc != null and is_instance_valid(pc) and bool(pc.call(&"is_locked"))
	if locked and aim != null and is_instance_valid(aim) and hp_ratio >= 0.0:
		if bool(aim.call(&"set_lock_target", true, target_name, hp_ratio, -1.0, word)):
			host.set("_target_bar_t", 0.9)          # the word holds a moment before the bar's own line returns
			return
	if hp_ratio >= 0.0:
		hud.call(&"show_combat_target", target_name, hp_ratio, word, 2.4)
	else:
		hud.call(&"show_combat_target", target_name, 1.0, word, 2.0)


func _open(id: String, total: float) -> void:
	if id == "":
		return
	_openings[id] = {"t0": clock, "total": maxf(total, 0.2)}


## A riposte is the payoff for an opening, not the start of a stun-lock: the target stops reeling soon after.
func _cut_stagger(id: String) -> void:
	_openings.erase(id)
	var foes: Variant = host.call(&"_melee_foes") if host != null and host.has_method(&"_melee_foes") else null
	if foes != null and foes.has_method(&"cut_stagger"):
		foes.call(&"cut_stagger", id, 0.3)


func _knock(id: String, dir: Vector3, metres: float) -> void:
	var kb: Dictionary = CombatImpactFeel.doc().get("knockback_m", {})
	var secs := float(kb.get("knock_ms", 160)) / 1000.0
	_knocks.append({"id": id, "dir": dir, "left": metres, "speed": metres / maxf(secs, 0.02)})


func _step_knocks(dt: float) -> void:
	if _knocks.is_empty():
		return
	var foes: Variant = host.call(&"_melee_foes") if host != null and host.has_method(&"_melee_foes") else null
	var kept: Array[Dictionary] = []
	for k: Dictionary in _knocks:
		var d := minf(float(k.left), float(k.speed) * dt)
		if foes != null and foes.has_method(&"nudge_target"):
			foes.call(&"nudge_target", String(k.id), (k.dir as Vector3) * d)
		k.left = float(k.left) - d
		if float(k.left) > 0.001:
			kept.append(k)
	_knocks = kept
