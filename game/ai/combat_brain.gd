class_name CombatBrain
extends RefCounted
## The valley's hostile rules from data/ai/combat_enemies.json (AI spec 5): every attack's wind-up, active and
## recover time with the 0.40 s telegraph floor applied, the attack patterns, the ALERT beat before a first attack,
## the turn rate through a wind-up, the attack-token pool, the leash and the morale rules.
##
## valley_combat_encounters.gd keeps its dictionary fighters (hit points, armour, loot, the sparring rules the tests
## cover) and asks this class what each enemy does and how long it takes. The full port onto RigActor + ActionFSM +
## HitSweeper named in the data file is not done: the valley fighters are not RigActors, and making them so means
## touching the Gear track's rig and combat files. Decision D-17 in AI_BEHAVIOR_AUDIT_SPEC.md.

const FALLBACK_FLOOR_S := 0.40

var doc: Dictionary = {}
var floor_s := FALLBACK_FLOOR_S
var world_seed := 1
var _attacks: Dictionary = {}      # enemy id -> {attack id -> resolved attack}
var _enemies: Dictionary = {}      # enemy id -> data row
## Fighters that fight by another enemy's row (lane M battle soldiers: "battle_b_03" -> "bandit_skirmisher").
var aliases: Dictionary = {}


func _rid(enemy_id: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _rid_q11(enemy_id)
	ValleyLife.QE("combat_brain._rid", _qt)
	return _qr


func _rid_q11(enemy_id: String) -> String:
	return String(aliases.get(enemy_id, enemy_id))


func _init(p_world_seed: int = 1) -> void:
	world_seed = p_world_seed
	doc = AiData.load_doc("combat_enemies")
	var tg: Dictionary = doc.get("telegraph", {}) as Dictionary
	floor_s = maxf(FALLBACK_FLOOR_S, float(tg.get("windup_floor_s", FALLBACK_FLOOR_S)))
	var shared: Dictionary = doc.get("shared_attacks", {}) as Dictionary
	for e_v: Variant in (doc.get("enemies", []) as Array):
		var e := e_v as Dictionary
		var id := String(e["id"])
		_enemies[id] = e
		var rows: Variant = e.get("attacks", [])
		if rows is String:
			rows = shared.get(String(rows), [])
		var by_id: Dictionary = {}
		for a_v: Variant in (rows as Array):
			var a := (a_v as Dictionary).duplicate(true)
			a["raw_windup_s"] = float(a.get("windup_s", floor_s))
			# The floor is applied here, when specs load: no attack in the valley can start faster than this.
			a["windup_s"] = maxf(float(a.get("windup_s", floor_s)), floor_s)
			a["active_s"] = float(a.get("active_s", 0.15))
			a["recover_s"] = float(a.get("recover_s", 0.6))
			by_id[String(a["id"])] = a
		_attacks[id] = by_id


func has_enemy(enemy_id: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = has_enemy_q11(enemy_id)
	ValleyLife.QE("combat_brain.has_enemy", _qt)
	return _qr


func has_enemy_q11(enemy_id: String) -> bool:
	return _enemies.has(_rid(enemy_id))


func enemy(enemy_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = enemy_q11(enemy_id)
	ValleyLife.QE("combat_brain.enemy", _qt)
	return _qr


func enemy_q11(enemy_id: String) -> Dictionary:
	return _enemies.get(_rid(enemy_id), {}) as Dictionary


func behaviour(enemy_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = behaviour_q11(enemy_id)
	ValleyLife.QE("combat_brain.behaviour", _qt)
	return _qr


func behaviour_q11(enemy_id: String) -> Dictionary:
	return enemy(enemy_id).get("behaviour", {}) as Dictionary


func pattern(enemy_id: String) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = pattern_q11(enemy_id)
	ValleyLife.QE("combat_brain.pattern", _qt)
	return _qr


func pattern_q11(enemy_id: String) -> Array:
	return enemy(enemy_id).get("pattern", []) as Array


func attack(enemy_id: String, attack_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = attack_q11(enemy_id, attack_id)
	ValleyLife.QE("combat_brain.attack", _qt)
	return _qr


func attack_q11(enemy_id: String, attack_id: String) -> Dictionary:
	return (_attacks.get(_rid(enemy_id), {}) as Dictionary).get(attack_id, {}) as Dictionary


func has_attack(enemy_id: String, attack_id: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = has_attack_q11(enemy_id, attack_id)
	ValleyLife.QE("combat_brain.has_attack", _qt)
	return _qr


func has_attack_q11(enemy_id: String, attack_id: String) -> bool:
	return (_attacks.get(_rid(enemy_id), {}) as Dictionary).has(attack_id)


## Every attack an enemy in the valley can make: [{enemy, attack, raw_windup_s, windup_s, active_s, recover_s}].
func all_attacks() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = all_attacks_q11()
	ValleyLife.QE("combat_brain.all_attacks", _qt)
	return _qr


func all_attacks_q11() -> Array:
	var out: Array = []
	for id: String in _attacks.keys():
		for aid: String in (_attacks[id] as Dictionary).keys():
			var a: Dictionary = _attacks[id][aid]
			out.append({"enemy": id, "attack": aid, "raw_windup_s": float(a["raw_windup_s"]), "windup_s": float(a["windup_s"]),
				"active_s": float(a["active_s"]), "recover_s": float(a["recover_s"])})
	return out


## The attack that follows `last` in an enemy's pattern ("" starts it). `blocks_in_row`: the player's blocks in a
## row against this enemy (the skirmisher answers two with a buckler bash).
func next_attack(enemy_id: String, last: String, blocks_in_row: int = 0) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = next_attack_q11(enemy_id, last, blocks_in_row)
	ValleyLife.QE("combat_brain.next_attack", _qt)
	return _qr


func next_attack_q11(enemy_id: String, last: String, blocks_in_row: int = 0) -> Dictionary:
	var by_id: Dictionary = _attacks.get(_rid(enemy_id), {}) as Dictionary
	if by_id.is_empty():
		return {}
	if blocks_in_row >= 2 and by_id.has("buckler_bash") and last != "buckler_bash":
		return by_id["buckler_bash"] as Dictionary
	var pat := pattern(enemy_id)
	if pat.is_empty():
		return by_id[by_id.keys()[0]] as Dictionary
	var i := pat.find(last)
	var nxt := String(pat[(i + 1) % pat.size()]) if i >= 0 else String(pat[0])
	return by_id.get(nxt, by_id[by_id.keys()[0]]) as Dictionary


## True when `attack_id` is the first half of a pair the enemy finishes without giving up its token.
func chains_into_next(enemy_id: String, attack_id: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = chains_into_next_q11(enemy_id, attack_id)
	ValleyLife.QE("combat_brain.chains_into_next", _qt)
	return _qr


func chains_into_next_q11(enemy_id: String, attack_id: String) -> bool:
	var pat := pattern(enemy_id)
	var i := pat.find(attack_id)
	if i < 0 or i + 1 >= pat.size():
		return false
	var nxt := attack(enemy_id, String(pat[i + 1]))
	return String(nxt.get("only_after", "")) == attack_id


# ------------------------------------------------------------------ telegraph

## How far into its raised pose a wind-up is at `t` seconds: ease-out, half way by 0.2 s (spec 5.3), then it holds,
## so the player sees the weapon go up at once and reads the direction while it hangs.
func pose_weight(t: float, windup_s: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = pose_weight_q11(t, windup_s)
	ValleyLife.QE("combat_brain.pose_weight", _qt)
	return _qr


func pose_weight_q11(t: float, windup_s: float) -> float:
	var tg: Dictionary = doc.get("telegraph", {}) as Dictionary
	var half_by := float(tg.get("pose_half_peak_by_s", 0.2))
	# Quadratic ease-out is at one half after 0.2929 of its ramp.
	var ramp := minf(half_by / 0.2929, maxf(0.1, windup_s * 0.85))
	var x := clampf(t / ramp, 0.0, 1.0)
	return 1.0 - (1.0 - x) * (1.0 - x)


func commit_frac() -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = commit_frac_q11()
	ValleyLife.QE("combat_brain.commit_frac", _qt)
	return _qr


func commit_frac_q11() -> float:
	return float((doc.get("telegraph", {}) as Dictionary).get("commit_at_windup_frac", 0.6))


## Radians per second an enemy may turn: free before the commit point, slow after it, none while the blow lands.
func turn_rate(state: String, t: float, windup_s: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = turn_rate_q11(state, t, windup_s)
	ValleyLife.QE("combat_brain.turn_rate", _qt)
	return _qr


func turn_rate_q11(state: String, t: float, windup_s: float) -> float:
	var tg: Dictionary = doc.get("telegraph", {}) as Dictionary
	if state == "active":
		return float(tg.get("turn_rad_s_active", 0.0))
	if state == "windup":
		if t >= windup_s * commit_frac():
			return float(tg.get("turn_rad_s_after_commit", 1.5))
		return float(tg.get("turn_rad_s_before_commit", 6.0))
	return 8.0


# ------------------------------------------------------------------ states

func alert_time(entity_id: int, n: int = 0) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = alert_time_q11(entity_id, n)
	ValleyLife.QE("combat_brain.alert_time", _qt)
	return _qr


func alert_time_q11(entity_id: int, n: int = 0) -> float:
	var r: Array = (doc.get("states", {}) as Dictionary).get("alert_s", [0.6, 1.2]) as Array
	return RealmRng.draw_float_range(world_seed, entity_id, RealmRng.STREAM_MON_HUNT, 1, n, float(r[0]), float(r[1]))


func wake_delay(entity_id: int, n: int = 0) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = wake_delay_q11(entity_id, n)
	ValleyLife.QE("combat_brain.wake_delay", _qt)
	return _qr


func wake_delay_q11(entity_id: int, n: int = 0) -> float:
	var r: Array = (doc.get("states", {}) as Dictionary).get("group_wake_delay_s", [0.2, 0.8]) as Array
	return RealmRng.draw_float_range(world_seed, entity_id, RealmRng.STREAM_MON_HUNT, 2, n, float(r[0]), float(r[1]))


func stagger_min_s() -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = stagger_min_s_q11()
	ValleyLife.QE("combat_brain.stagger_min_s", _qt)
	return _qr


func stagger_min_s_q11() -> float:
	return float((doc.get("states", {}) as Dictionary).get("stagger_min_s", 1.2))


func separation_m() -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = separation_m_q11()
	ValleyLife.QE("combat_brain.separation_m", _qt)
	return _qr


func separation_m_q11() -> float:
	return float((doc.get("states", {}) as Dictionary).get("separation_m", 0.9))


func leash(kind: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = leash_q11(kind)
	ValleyLife.QE("combat_brain.leash", _qt)
	return _qr


func leash_q11(kind: String) -> Dictionary:
	return (doc.get("leash", {}) as Dictionary).get(kind, {}) as Dictionary


func morale() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = morale_q11()
	ValleyLife.QE("combat_brain.morale", _qt)
	return _qr


func morale_q11() -> Dictionary:
	return doc.get("bandit_morale", {}) as Dictionary


func pack(pack_id: String = "deepwood") -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = pack_q11(pack_id)
	ValleyLife.QE("combat_brain.pack", _qt)
	return _qr


func pack_q11(pack_id: String = "deepwood") -> Dictionary:
	return (doc.get("wolf_packs", {}) as Dictionary).get(pack_id, {}) as Dictionary


func ring_wait_m() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = ring_wait_m_q11()
	ValleyLife.QE("combat_brain.ring_wait_m", _qt)
	return _qr


func ring_wait_m_q11() -> Array:
	return (doc.get("tokens", {}) as Dictionary).get("ring_wait_radius_m", [2.5, 4.5]) as Array


func new_token_pool(difficulty: String = "normal") -> TokenPool:
	var _qt := ValleyLife.QB()
	var _qr: TokenPool = new_token_pool_q11(difficulty)
	ValleyLife.QE("combat_brain.new_token_pool", _qt)
	return _qr


func new_token_pool_q11(difficulty: String = "normal") -> TokenPool:
	return TokenPool.new(doc.get("tokens", {}) as Dictionary, difficulty)


## One pool per target player slot (spec 5.6): a few enemies may hold a melee token, only one of them may be in
## wind-up or active at a time, and the next may not start until a short gap after the last blow ended.
class TokenPool extends RefCounted:
	var melee_cap := 3
	var ranged_cap := 2
	var lunge_cap := 1
	var max_swinging := 1
	var gap_s := 0.35
	var holders: Dictionary = {}      # enemy id -> kind
	var swinging: Dictionary = {}     # enemy id -> true while in wind-up or active
	var last_swing_end_s := -100.0
	var peak_swinging := 0
	var grants := 0
	var refusals := 0
	var stepping := ""                # P3: the one melee fighter leaving the ring to strike ...
	var stepping_since := 0.0         # ... since when (a step in that never arrives gives its turn up)
	const STEP_IN_S := 2.2

	func _init(cfg: Dictionary, difficulty: String) -> void:
		melee_cap = int((cfg.get("melee_by_difficulty", {}) as Dictionary).get(difficulty, 3))
		ranged_cap = int(cfg.get("ranged", 2))
		lunge_cap = int(cfg.get("lunge_tokens_per_pack", 1))
		max_swinging = int(cfg.get("max_in_windup_or_active_per_target", 1))
		gap_s = float(cfg.get("gap_between_enemies_s", 0.35))

	func _held(kind: String) -> int:
		var n := 0
		for k: String in holders.keys():
			if String(holders[k]) == kind:
				n += 1
		return n

	## Asks to begin a wind-up now. Ranged shots take a ranged token but do not wait on the melee swing limit:
	## an arrow is drawn in the open for a full second and is dodged sideways, not blocked in rhythm.
	func request(id: String, kind: String, now_s: float) -> bool:
		if not holders.has(id):
			var cap := melee_cap if kind == "melee" else (ranged_cap if kind == "ranged" else lunge_cap)
			if _held(kind) >= cap:
				refusals += 1
				return false
		if kind != "ranged":
			if swinging.size() >= max_swinging and not swinging.has(id):
				refusals += 1
				return false
			if now_s < last_swing_end_s + gap_s and not swinging.has(id):
				refusals += 1
				return false
			swinging[id] = true
			peak_swinging = maxi(peak_swinging, swinging.size())
		holders[id] = kind
		grants += 1
		return true

	## P3: whose turn it is to leave the ring. One melee fighter at a time steps in to strike; the rest hold their
	## distance, so each reads as a figure of its own and a blow always comes from the one who is moving.
	func may_step_in(id: String, now_s: float) -> bool:
		if holders.has(id) or stepping == id:
			return true
		if swinging.size() >= max_swinging:
			return false
		if stepping != "" and now_s - stepping_since < STEP_IN_S:
			return false
		stepping = id
		stepping_since = now_s
		return true

	## The blow ended (active is over): others may start after the gap.
	func swing_ended(id: String, now_s: float) -> void:
		if swinging.has(id):
			swinging.erase(id)
			last_swing_end_s = now_s
			if stepping == id:
				stepping = ""

	## Recover ended, staggered, or left the fight: the token goes back.
	func release(id: String, now_s: float) -> void:
		swing_ended(id, now_s)
		holders.erase(id)
		if stepping == id:
			stepping = ""

	func holds(id: String) -> bool:
		return holders.has(id)

	func clear() -> void:
		holders.clear()
		swinging.clear()
		stepping = ""
