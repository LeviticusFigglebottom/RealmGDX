class_name SkFoeActs
extends RefCounted
## Cloud SK acts (docs/cloud/sk/ACTS.md): what the weapon trees' acts do to one of the open world's fighters. Every
## function takes ValleyCombatEncounters and the fighter's own record (the one its brain, body and loot read), so the
## foe answers by the rules he already has: no second fighter, no second health. Each act has its own refractory time
## on the record, so none can be repeated into a lock. No RNG, nothing saved (a fight is not).

const BLIND_S := 1.5
const BLIND_AGAIN_S := 8.0
const KICK_AGAIN_S := 4.0
const KICK_REEL_S := 0.9
const KICK_BACK_M := 1.1
const PIN_S := 2.5
const PIN_AGAIN_S := 10.0
const BRACE_AGAIN_S := 3.0
const BRACE_REEL_S := 0.6
## A man with nothing in his hand: his fists' reach and the share of his weapon's harm they do.
const BARE_REACH_M := 1.05
const BARE_HARM := 0.4

const MEN: Array[String] = ["bandit", "soldier", "chief", "duelist"]


static func rec(enc: ValleyCombatEncounters, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return enc._targets_by_id.get(id, {}) as Dictionary if enc != null else {}


## A man on his feet whom the hero may fight now (a sparring partner only while the bout is on; nobody of his own side).
static func man(f: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return not f.is_empty() and bool(f.get("alive", false)) and bool(f.get("present", true)) and not bool(f.get("friendly", false)) \
		and MEN.has(String(f.get("kind", ""))) and (String(f["kind"]) != "duelist" or bool(f.get("spar_active", false)))


static func reeling(f: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return String(f.get("state", "")) == "staggered" and float(f.get("stagger_t", 0.0)) > 0.0


static func _ready_again(enc: ValleyCombatEncounters, f: Dictionary, what: String, wait_s: float) -> bool:
	var zzt := Time.get_ticks_usec()
	if enc.sim_time - float(f.get("sk_%s_at" % what, -1000.0)) < wait_s:
		return false
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd _ready_again:41")
	f["sk_%s_at" % what] = enc.sim_time
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd _ready_again:42")
	return true


## Counted each tick by ValleyCombatEncounters._tick_humanoid_fighter. True while he cannot see to strike.
static func tick(f: Dictionary, dt: float) -> bool:
	var zzt := Time.get_ticks_usec()
	if float(f.get("pin_t", 0.0)) > 0.0:
		f["pin_t"] = float(f["pin_t"]) - dt
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd tick:49")
	if float(f.get("blind_t", 0.0)) <= 0.0:
		return false
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd tick:51")
	f["blind_t"] = float(f["blind_t"]) - dt
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd tick:52")
	return true


static func pinned(f: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return float(f.get("pin_t", 0.0)) > 0.0


static func blind(f: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return float(f.get("blind_t", 0.0)) > 0.0


## Dirt in his eyes: the blow he was winding up is lost, his guard comes down, and he begins none for BLIND_S.
static func throw_dirt(enc: ValleyCombatEncounters, f: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	if not man(f) or not _ready_again(enc, f, "blind", BLIND_AGAIN_S):
		return false
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd throw_dirt:67")
	f["blind_t"] = BLIND_S
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd throw_dirt:68")
	f["blocking"] = false
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd throw_dirt:69")
	if String(f["state"]) == "windup":
		enc._release_tokens(String(f["id"]))
		f["state"] = "chase"
		f["state_t"] = 0.0
		var body := f.get("actor", null) as EncounterActor
		if body != null and is_instance_valid(body):
			body.fsm.revive()
			body.spec = {}
			body.anim.hit_react(Vector3(0.0, 0.0, -0.3), 0.5)
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd throw_dirt:78")
	return true


## A boot into a man who is reeling: he goes back KICK_BACK_M and is a while longer finding his feet. Once a reel.
static func kick(enc: ValleyCombatEncounters, f: Dictionary, dir: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	if not man(f) or not reeling(f) or not _ready_again(enc, f, "kick", KICK_AGAIN_S):
		return false
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd kick:85")
	enc._stagger_target(f, maxf(float(f["stagger_t"]), KICK_REEL_S))
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd kick:86")
	enc.nudge_target(String(f["id"]), Vector3(dir.x, 0.0, dir.z).normalized() * KICK_BACK_M)
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd kick:87")
	return true


static func armed(f: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return man(f) and not bool(f.get("disarmed", false)) and String(f.get("archetype", "")) != "unarmed" and not f.has("caster")


## His weapon leaves his hand: he fights on with his fists (BARE_REACH_M, BARE_HARM) and his body has no weapon to be
## searched for. Returns {ok, base, tier} of the weapon he had. A sparring partner without his sword has lost the bout
## (his own yielding rule), and keeps the sword.
static func disarm(enc: ValleyCombatEncounters, f: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not armed(f):
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd disarm:100")
	if String(f["kind"]) == "duelist":
		f["hp"] = float(f["max_hp"]) * ValleyCombatEncounters.SPAR_YIELD_HP_RATIO
		enc._apply_damage_to_target(f, {"raw_damage": 1.0, "source": "sk_act", "poise_damage": 0.0})
		return {"ok": true, "yielded": true}
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd disarm:104")
	var out := {"ok": true, "yielded": false, "tier": String(f.get("material_tier", "iron")), "foe_no": int(f.get("foe_no", 0)),
		"base": ItemSources.foe_weapon(String(f["archetype"]), int(f.get("foe_no", 0)), enc.world_seed)}
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd disarm:106")
	f["disarmed"] = true
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd disarm:107")
	f["ranged"] = false
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd disarm:108")
	f["reach_m"] = BARE_REACH_M
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd disarm:109")
	f["guard_break"] = false
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd disarm:110")
	if f.get("trail") is WeaponTrailVfx:
		(f["trail"] as WeaponTrailVfx).queue_free()
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd disarm:112")
	f["trail"] = null
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd disarm:113")
	f["weapon_node"] = null
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd disarm:114")
	var body := f.get("actor", null) as EncounterActor
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd disarm:115")
	if body != null and is_instance_valid(body):
		body.set_family(&"")
		body.set_weapon_stance(&"fists")
		body.archetype = "unarmed"
		CombatProfiles.bind(body.fsm, "unarmed", &"tp", true)
		body.base_table = body.fsm.tuning
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd disarm:121")
	if f.has("brain_ready"):
		enc._brain_select_attack(f, "")
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd disarm:123")
	return out


## The attack a disarmed man has just picked, made one he can still throw (ValleyCombatEncounters._brain_select_attack).
static func bare_hands(f: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if not bool(f.get("disarmed", false)) or String(f.get("attack_id", "")) in ["kick", "buckler_bash"]:
		return
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd bare_hands:130")
	f["attack_id"] = "strike"
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd bare_hands:131")
	f["attack_token"] = "melee"
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd bare_hands:132")
	f["attack_heavy"] = false
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd bare_hands:133")
	f["guard_break"] = false
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd bare_hands:134")
	f["windup_sec"] = clampf(float(f["windup_sec"]), CombatProfiles.telegraph_min_sec(), 0.6)
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd bare_hands:135")
	f["attack_damage"] = snappedf(float(f.get("base_damage", f["attack_damage"])) * BARE_HARM, 0.1)
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd bare_hands:136")
	f["attack_poise"] = float(f.get("base_poise", f["attack_poise"])) * BARE_HARM


## The shield on his arm is split: he raises no guard with it again and it is no loot. (A sparring partner fetches
## another for the next bout: `mend`.)
static func split_shield(f: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var had := String(f.get("shield_kind", ""))
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd split_shield:143")
	if had == "" or not man(f):
		return false
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd split_shield:145")
	f["shield_was"] = had
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd split_shield:146")
	f["shield_kind"] = ""
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd split_shield:147")
	f["blocking"] = false
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd split_shield:148")
	var n: Variant = f.get("shield_node", null)
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd split_shield:149")
	if n is Node3D and is_instance_valid(n):
		(n as Node3D).visible = false
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd split_shield:151")
	return true


static func mend(f: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if String(f.get("shield_was", "")) == "":
		return
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd mend:157")
	f["shield_kind"] = f["shield_was"]
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd mend:158")
	f.erase("shield_was")
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd mend:159")
	var n: Variant = f.get("shield_node", null)
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd mend:160")
	if n is Node3D and is_instance_valid(n):
		(n as Node3D).visible = true


## An arrow through the foot, into the ground: he stands where he is for PIN_S. He still strikes and guards.
static func pin(enc: ValleyCombatEncounters, f: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	if not man(f) or bool(f.get("blocking", false)) or not _ready_again(enc, f, "pin", PIN_AGAIN_S):
		return false
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd pin:168")
	f["pin_t"] = PIN_S
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd pin:169")
	return true


## The body a missile's report struck: by its collider's mark, else the nearest (as register_projectile_hit has it).
static func struck_by(enc: ValleyCombatEncounters, hit: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c: Variant = hit.get("collider", null)
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd struck_by:175")
	if c is Node and is_instance_valid(c):
		var f := rec(enc, String((c as Node).get_meta(&"combat_target_id", "")))
		if not f.is_empty():
			return f
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd struck_by:179")
	var best := {}
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd struck_by:180")
	var best_d := 1.45
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd struck_by:181")
	for t_v: Variant in enc._all_targets():
		var t: Dictionary = t_v
		var d := ((t["pos"] as Vector3) + Vector3(0.0, float(t.get("height", 1.3)) * 0.52, 0.0)).distance_to(hit.get("position", Vector3.INF) as Vector3)
		if bool(t.get("alive", false)) and d < best_d:
			best_d = d
			best = t
	zzt = LoadTrace.zz(zzt, "sk_foe_acts.gd struck_by:187")
	return best
